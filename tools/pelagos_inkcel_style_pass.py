#!/usr/bin/env python3
"""PELAGOS 2D 잉크·셀 화풍 통일 후처리 도구 (B-중 하드 셀·잉크 공식 CLI).

사용법:
    uv run --with pillow --with numpy --with scipy python3 tools/pelagos_inkcel_style_pass.py \\
        <입력.png> <출력.png> --preset hardcel [--grid 192x192]

규격 기준: 기획/7-4 PELAGOS 등장인물 7인 2.0 외형 및 스프라이트 교체/기획서.md §3-4
- 결정론적(고정 시드) 처리로 누가 실행해도 동일한 결과를 보장합니다.
- --grid WxH 지정 시 시트의 각 셀을 독립 처리하여 셀 간 외곽선 번짐을 막고 feet_y를 보존합니다.
"""

from __future__ import annotations

import argparse
import os
import sys
from typing import Dict, Optional, Tuple

import numpy as np
from PIL import Image
from scipy import ndimage


# 확정 프리셋: B-중 하드 셀·잉크 (2026-12-16 디렉터 확정)
PRESETS: Dict[str, Dict[str, float]] = {
    "hardcel": {
        "bil_s": 2.4,
        "bil_r": 26.0,
        "bil_it": 2,
        "cel_levels": 5,
        "cel_sharp": 10.0,
        "cel_str": 0.72,
        "shadow_cool": 0.35,
        "desat": 0.10,
        "ink_boost": 0.62,
        "outline_px": 1.6,
        "outline_alpha": 0.95,
        "rim_str": 0.26,
        "grain": 4.2,
        "hard_alpha_thresh": 125.0,
    },
}

# 공식 잉크 외곽선 색 (#040A10) 및 심해 암청/청록 기준 색
INK_COLOR = np.array([4.0, 10.0, 16.0], dtype=np.float32)
DEEP_SHADOW_COLOR = np.array([10.0, 26.0, 42.0], dtype=np.float32)
RIM_CYAN_COLOR = np.array([110.0, 232.0, 224.0], dtype=np.float32)


def _edge_preserving_smooth(
    rgb: np.ndarray, mask: np.ndarray, sigma_s: float, sigma_r: float, iterations: int
) -> np.ndarray:
    """에지(잉크선)를 보존하면서 면 내부 에어브러시 얼룩만 평탄화하는 근사 바이래터럴 필터."""
    cur = rgb.astype(np.float32).copy()
    radius = max(1, int(round(sigma_s)))
    ys, xs = np.mgrid[-radius : radius + 1, -radius : radius + 1]
    spatial_w = np.exp(-(xs * xs + ys * ys) / (2.0 * sigma_s * sigma_s)).astype(np.float32)
    inv_2sr2 = 1.0 / (2.0 * sigma_r * sigma_r)
    h, w, _ = cur.shape

    for _ in range(int(iterations)):
        pad_c = np.pad(cur, ((radius, radius), (radius, radius), (0, 0)), mode="edge")
        pad_m = np.pad(mask.astype(np.float32), ((radius, radius), (radius, radius)), mode="constant")
        num = np.zeros_like(cur, dtype=np.float32)
        den = np.zeros((h, w, 1), dtype=np.float32)
        for dy in range(-radius, radius + 1):
            for dx in range(-radius, radius + 1):
                sw = spatial_w[dy + radius, dx + radius]
                nb = pad_c[radius + dy : radius + dy + h, radius + dx : radius + dx + w]
                nb_m = pad_m[radius + dy : radius + dy + h, radius + dx : radius + dx + w][..., None]
                diff = nb - cur
                dist2 = np.sum(diff * diff, axis=2, keepdims=True) / 3.0
                rw = np.exp(-dist2 * inv_2sr2)
                wt = sw * rw * nb_m
                num += nb * wt
                den += wt
        out = np.where(den > 1e-5, num / np.maximum(den, 1e-5), cur)
        cur = np.where(mask[..., None], out, cur)
    return cur


def _quantize_cel_luma(luma: np.ndarray, levels: int, sharp: float) -> np.ndarray:
    """부드러운 명암을 계단형 하드 셀 톤으로 양자화합니다."""
    x = np.clip(luma / 255.0, 0.0, 1.0) * float(levels - 1)
    base = np.floor(x)
    frac = x - base
    # 시그모이드 계단으로 또렷한 셀 경계 형성
    step = 1.0 / (1.0 + np.exp(-sharp * (frac - 0.5)))
    q = (base + step) / float(levels - 1)
    return np.clip(q * 255.0, 0.0, 255.0)


def process_cell(rgba: np.ndarray, params: Dict[str, float], seed: int = 42) -> np.ndarray:
    """단일 셀(또는 단일 프롭) RGBA 배열에 B-중 하드 셀·잉크 8단계를 적용합니다."""
    h, w, _ = rgba.shape
    alpha_in = rgba[..., 3].astype(np.float32)
    mask = alpha_in >= float(params["hard_alpha_thresh"])

    if not np.any(mask):
        return np.zeros((h, w, 4), dtype=np.uint8)

    # 원래 발바닥(최하단 불투명 y) 기록 — 외곽선 팽창으로 발바닥 기준선이 밀리지 않게 보존
    ys_nonempty = np.where(np.any(mask, axis=1))[0]
    orig_bottom_y = int(ys_nonempty[-1])

    rgb_orig = rgba[..., :3].astype(np.float32)

    # ① 평탄화 (바이래터럴)
    smooth = _edge_preserving_smooth(
        rgb_orig,
        mask,
        sigma_s=float(params["bil_s"]),
        sigma_r=float(params["bil_r"]),
        iterations=int(params["bil_it"]),
    )

    # ② 하드 셀 명암 계단
    luma = 0.299 * smooth[..., 0] + 0.587 * smooth[..., 1] + 0.114 * smooth[..., 2]
    cel_luma = _quantize_cel_luma(luma, int(params["cel_levels"]), float(params["cel_sharp"]))
    blended_luma = luma * (1.0 - float(params["cel_str"])) + cel_luma * float(params["cel_str"])
    ratio = np.where(luma > 1.0, blended_luma / np.maximum(luma, 1.0), 1.0)
    ratio = np.clip(ratio, 0.35, 1.65)
    cel_rgb = np.clip(smooth * ratio[..., None], 0.0, 255.0)

    # ③ 심해 색온도 (그림자 암청 이동 + 미세 채도 정돈)
    luma_n = np.clip(blended_luma / 255.0, 0.0, 1.0)
    shadow_w = np.clip((0.55 - luma_n) / 0.55, 0.0, 1.0) * float(params["shadow_cool"])
    cooled = cel_rgb * (1.0 - shadow_w[..., None]) + DEEP_SHADOW_COLOR * shadow_w[..., None]
    gray = (0.299 * cooled[..., 0] + 0.587 * cooled[..., 1] + 0.114 * cooled[..., 2])[..., None]
    cooled = cooled * (1.0 - float(params["desat"])) + gray * float(params["desat"])

    # ④ 안쪽 잉크선 보존 및 강화
    orig_luma = 0.299 * rgb_orig[..., 0] + 0.587 * rgb_orig[..., 1] + 0.114 * rgb_orig[..., 2]
    dark_ink = np.clip((68.0 - orig_luma) / 68.0, 0.0, 1.0)
    gx = ndimage.sobel(orig_luma, axis=1)
    gy = ndimage.sobel(orig_luma, axis=0)
    grad = np.hypot(gx, gy)
    edge_ink = np.clip((grad - 45.0) / 140.0, 0.0, 1.0) * np.clip((120.0 - orig_luma) / 120.0, 0.0, 1.0)
    inner_ink = np.clip(np.maximum(dark_ink, edge_ink * 0.85) * float(params["ink_boost"]), 0.0, 0.92)
    inked = cooled * (1.0 - inner_ink[..., None]) + INK_COLOR * inner_ink[..., None]

    # ⑥ 위쪽 청록 림라이트 (외곽 바로 안쪽 상단 경계)
    dist_in = ndimage.distance_transform_edt(mask)
    eroded_up = np.zeros_like(mask)
    eroded_up[1:, :] = mask[:-1, :]
    top_facing = mask & (~eroded_up)
    top_band = ndimage.binary_dilation(top_facing, iterations=1) & mask & (dist_in <= 2.2)
    # 이미 어두운 잉크선 위에는 림라이트를 약하게 적용
    rim_w = top_band.astype(np.float32) * float(params["rim_str"]) * (1.0 - inner_ink * 0.75)
    rimmed = inked * (1.0 - rim_w[..., None]) + RIM_CYAN_COLOR * rim_w[..., None]

    # ⑦ 결정론적 잉크·종이 미세 결(그레인)
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, float(params["grain"]), size=(h, w, 1)).astype(np.float32)
    grained = np.clip(rimmed + noise * (1.0 - inner_ink[..., None] * 0.6), 0.0, 255.0)

    # ⑤ 바깥 균일 #040A10 외곽선 (발바닥 y 아래로는 넘치지 않도록 클램핑)
    dist_out = ndimage.distance_transform_edt(~mask)
    outline_px = float(params["outline_px"])
    outer_ring = (~mask) & (dist_out <= outline_px)
    if orig_bottom_y < h - 1:
        outer_ring[orig_bottom_y + 1 :, :] = False

    # 안쪽 0.6px 경계에도 외곽선 안정화(누끼 할로 0%)
    inner_edge = mask & (dist_in <= 1.05)
    inner_edge_w = inner_edge.astype(np.float32) * float(params["outline_alpha"]) * 0.72
    final_inner = grained * (1.0 - inner_edge_w[..., None]) + INK_COLOR * inner_edge_w[..., None]

    # ⑧ 하드 알파 (0 또는 255 이진 알파만 출력)
    out_mask = mask | outer_ring
    out_rgb = np.zeros((h, w, 3), dtype=np.float32)
    out_rgb[mask] = final_inner[mask]
    out_rgb[outer_ring] = INK_COLOR

    out_rgba = np.zeros((h, w, 4), dtype=np.uint8)
    out_rgba[..., :3] = np.clip(np.round(out_rgb), 0, 255).astype(np.uint8)
    out_rgba[..., 3] = np.where(out_mask, 255, 0).astype(np.uint8)
    return out_rgba


def parse_grid(grid_str: Optional[str]) -> Optional[Tuple[int, int]]:
    if not grid_str:
        return None
    parts = grid_str.lower().split("x")
    if len(parts) != 2:
        raise ValueError(f"--grid 형식은 WxH 이어야 합니다 (예: 192x192): {grid_str}")
    cw, ch = int(parts[0]), int(parts[1])
    if cw <= 0 or ch <= 0:
        raise ValueError(f"--grid 값은 양수여야 합니다: {grid_str}")
    return cw, ch


def run(input_path: str, output_path: str, preset_name: str, grid: Optional[Tuple[int, int]]) -> None:
    if preset_name not in PRESETS:
        raise ValueError(f"지원하지 않는 프리셋입니다: {preset_name} (가능: {', '.join(PRESETS)})")
    params = PRESETS[preset_name]

    img = Image.open(input_path).convert("RGBA")
    arr = np.array(img, dtype=np.uint8)
    h, w, _ = arr.shape

    if grid is None:
        out = process_cell(arr, params, seed=42)
    else:
        cw, ch = grid
        if w % cw != 0 or h % ch != 0:
            raise ValueError(
                f"이미지 크기({w}x{h})가 --grid {cw}x{ch}로 나누어 떨어지지 않습니다."
            )
        out = np.zeros_like(arr)
        cols = w // cw
        rows = h // ch
        for r in range(rows):
            for c in range(cols):
                y0, y1 = r * ch, (r + 1) * ch
                x0, x1 = c * cw, (c + 1) * cw
                # 모든 셀에 동일 고정 시드(42)를 사용해 프레임 간 그레인 출렁임(Boiling)을 원천 차단
                out[y0:y1, x0:x1] = process_cell(arr[y0:y1, x0:x1], params, seed=42)

    out_dir = os.path.dirname(os.path.abspath(output_path))
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)
    Image.fromarray(out, mode="RGBA").save(output_path, format="PNG")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="PELAGOS 2D 잉크·셀 화풍 통일 후처리 (B-중 하드 셀·잉크)"
    )
    parser.add_argument("input", help="입력 PNG 경로")
    parser.add_argument("output", help="출력 PNG 경로")
    parser.add_argument(
        "--preset",
        default="hardcel",
        choices=sorted(PRESETS.keys()),
        help="화풍 프리셋 (확정 기본값: hardcel)",
    )
    parser.add_argument(
        "--grid",
        default=None,
        help="스프라이트 시트 셀 크기 (예: 192x192, 320x320). 미지정 시 단일 이미지 처리",
    )
    args = parser.parse_args()
    grid = parse_grid(args.grid)
    run(args.input, args.output, args.preset, grid)
    return 0


if __name__ == "__main__":
    sys.exit(main())
