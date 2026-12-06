#!/usr/bin/env python3
"""
PELAGOS P0 Pixel Art Post-Processor & Quality Gate (Win / macOS / Linux)

Dependency: Pillow only (tools/requirements.txt)

Modes:
  - process : Quantize raw Blender/art renders to the PELAGOS palette, enforce
              strict binary alpha (0 or 255), optional Ordered Bayer 4x4
              dithering (for deep-sea light shafts / gradients), optional 1px
              ink outline, and strict per-category color caps.
  - check   : Audit PNG assets against PELAGOS P0 pixel art quality gates
              (0% semi-transparent pixels, per-category color caps, optional
              isolated-pixel noise cap and 1px ink outline diagnostics).
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import sys
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Sequence, Tuple

from PIL import Image

if hasattr(sys.stdout, "reconfigure"):
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass

RGB = Tuple[int, int, int]

DEFAULT_PALETTE_REL = Path("art_src/palettes/pelagos_master.gpl")
DEFAULT_OUTLINE_HEX = "#040608"

CATEGORY_MAX_COLORS: Dict[str, int] = {
    "character": 24,
    "enemy": 24,
    "weapon": 24,
    "boss": 28,
    "background": 32,
    "prop": 32,
    "tile": 32,
    "vfx": 24,
    "ui": 24,
}

OUTLINE_DEFAULT_CATEGORIES = {"character", "enemy", "weapon", "boss"}

# 4x4 Ordered Bayer matrix normalized to [-0.5, +0.5)
BAYER_4X4: Tuple[Tuple[float, ...], ...] = (
    (0 / 16 - 0.5, 8 / 16 - 0.5, 2 / 16 - 0.5, 10 / 16 - 0.5),
    (12 / 16 - 0.5, 4 / 16 - 0.5, 14 / 16 - 0.5, 6 / 16 - 0.5),
    (3 / 16 - 0.5, 11 / 16 - 0.5, 1 / 16 - 0.5, 9 / 16 - 0.5),
    (15 / 16 - 0.5, 7 / 16 - 0.5, 13 / 16 - 0.5, 5 / 16 - 0.5),
)


@dataclass
class CheckResult:
    path: str
    category: str
    width: int
    height: int
    colors: int
    max_colors: int
    semi_alpha_pixels: int
    opaque_pixels: int
    isolated_ratio: float
    outline_dark_ratio: Optional[float]
    passed: bool
    errors: List[str]


def parse_hex_color(value: str) -> RGB:
    cleaned = value.strip().lstrip("#")
    if len(cleaned) != 6:
        raise ValueError(f"Expected 6-digit hex color (e.g. #040608), got: {value}")
    return (int(cleaned[0:2], 16), int(cleaned[2:4], 16), int(cleaned[4:6], 16))


def parse_size(value: str) -> Tuple[int, int]:
    parts = value.lower().split("x")
    if len(parts) != 2:
        raise ValueError(f"Expected WxH size (e.g. 64x64), got: {value}")
    w, h = int(parts[0]), int(parts[1])
    if w <= 0 or h <= 0:
        raise ValueError(f"Size must be positive, got: {value}")
    return w, h


def load_gpl_palette(palette_path: Path) -> List[RGB]:
    if not palette_path.is_file():
        raise FileNotFoundError(f"Palette file not found: {palette_path}")
    colors: List[RGB] = []
    seen = set()
    with palette_path.open("r", encoding="utf-8") as fh:
        for raw_line in fh:
            line = raw_line.strip()
            if (
                not line
                or line.startswith("#")
                or line.startswith("GIMP")
                or line.startswith("Name:")
                or line.startswith("Columns:")
            ):
                continue
            parts = line.split()
            if len(parts) >= 3:
                try:
                    rgb = (int(parts[0]), int(parts[1]), int(parts[2]))
                except ValueError:
                    continue
                if all(0 <= c <= 255 for c in rgb) and rgb not in seen:
                    seen.add(rgb)
                    colors.append(rgb)
    if not colors:
        raise ValueError(f"No valid RGB colors found in palette: {palette_path}")
    return colors


def infer_category(path: Path) -> str:
    posix = path.as_posix().lower()
    parts = [p.lower() for p in path.parts]
    name = path.name.lower()

    if any("boss" in p for p in parts) or "boss" in name:
        return "boss"
    if any(k in parts for k in ("backgrounds", "background", "bg")):
        return "background"
    if any("prop" in p for p in parts):
        return "prop"
    if any(k in parts for k in ("tiles", "tile")):
        return "tile"
    if any(k in parts for k in ("vfx", "fx")):
        return "vfx"
    if any(k in parts for k in ("ui", "hud", "gothic_hud", "charms")):
        return "ui"
    if "weapon" in name or any("weapon" in p for p in parts):
        return "weapon"
    if any("enem" in p for p in parts) or "rival" in name:
        return "enemy"
    if any("player" in p for p in parts) or "cloak" in name or "lantern" in name:
        return "character"
    if "title" in name or "_far" in name or "_mid" in name:
        return "background"
    return "character"


def rel_display(path: Path, root: Path) -> str:
    try:
        return path.resolve().relative_to(root.resolve()).as_posix()
    except ValueError:
        return path.as_posix()


def collect_png_files(
    targets: Sequence[Path],
    root: Path,
    excludes: Sequence[str],
) -> List[Path]:
    found: List[Path] = []
    seen = set()
    for target in targets:
        if not target.exists():
            raise FileNotFoundError(f"Target path does not exist: {target}")
        candidates: Iterable[Path]
        if target.is_file():
            candidates = [target] if target.suffix.lower() == ".png" else []
        else:
            candidates = sorted(p for p in target.rglob("*") if p.is_file() and p.suffix.lower() == ".png")
        for p in candidates:
            rel = rel_display(p, root)
            if any(fnmatch.fnmatch(rel, pat) or fnmatch.fnmatch(p.name, pat) for pat in excludes):
                continue
            key = p.resolve()
            if key not in seen:
                seen.add(key)
                found.append(p)
    return sorted(found, key=lambda p: rel_display(p, root))


def nearest_palette_color(rgb: RGB, palette: Sequence[RGB], cache: Dict[RGB, RGB]) -> RGB:
    cached = cache.get(rgb)
    if cached is not None:
        return cached
    r, g, b = rgb
    best = palette[0]
    best_dist = 1 << 30
    # Perceptual weighted squared Euclidean distance (Redmean approximation)
    for pr, pg, pb in palette:
        dr = r - pr
        dg = g - pg
        db = b - pb
        dist = 2 * dr * dr + 4 * dg * dg + 3 * db * db
        if dist < best_dist:
            best_dist = dist
            best = (pr, pg, pb)
            if dist == 0:
                break
    cache[rgb] = best
    return best


def clamp_byte(v: float) -> int:
    if v < 0:
        return 0
    if v > 255:
        return 255
    return int(round(v))


def apply_1px_outline(img: Image.Image, outline_rgb: RGB) -> Image.Image:
    """Add a crisp 1px binary-alpha ink outline around opaque silhouettes."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()

    for y in range(h):
        for x in range(w):
            if src[x, y][3] != 0:
                continue
            has_opaque_neighbor = False
            if x > 0 and src[x - 1, y][3] == 255:
                has_opaque_neighbor = True
            elif x + 1 < w and src[x + 1, y][3] == 255:
                has_opaque_neighbor = True
            elif y > 0 and src[x, y - 1][3] == 255:
                has_opaque_neighbor = True
            elif y + 1 < h and src[x, y + 1][3] == 255:
                has_opaque_neighbor = True
            if has_opaque_neighbor:
                dst[x, y] = (outline_rgb[0], outline_rgb[1], outline_rgb[2], 255)
    return out


def process_image(
    src_path: Path,
    dst_path: Path,
    palette: Sequence[RGB],
    category: str,
    max_colors: int,
    alpha_threshold: int,
    dither_mode: str,
    dither_strength: float,
    enable_outline: bool,
    outline_rgb: RGB,
    resize: Optional[Tuple[int, int]],
) -> CheckResult:
    img = Image.open(src_path).convert("RGBA")
    if resize is not None:
        img = img.resize(resize, Image.Resampling.NEAREST)

    w, h = img.size
    px = img.load()

    # Ensure outline color is included if outline is enabled
    active_palette = list(palette)
    if enable_outline and outline_rgb not in active_palette:
        active_palette.insert(0, outline_rgb)

    cache: Dict[RGB, RGB] = {}
    out_img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out_px = out_img.load()
    color_counts: Dict[RGB, int] = {}

    use_bayer = dither_mode == "bayer4"

    for y in range(h):
        bayer_row = BAYER_4X4[y & 3]
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < alpha_threshold:
                out_px[x, y] = (0, 0, 0, 0)
                continue
            if use_bayer:
                offset = bayer_row[x & 3] * dither_strength
                sample = (
                    clamp_byte(r + offset),
                    clamp_byte(g + offset),
                    clamp_byte(b + offset),
                )
            else:
                sample = (r, g, b)
            mapped = nearest_palette_color(sample, active_palette, cache)
            out_px[x, y] = (mapped[0], mapped[1], mapped[2], 255)
            color_counts[mapped] = color_counts.get(mapped, 0) + 1

    if enable_outline:
        out_img = apply_1px_outline(out_img, outline_rgb)
        # Re-count after outline application
        out_px = out_img.load()
        color_counts = {}
        for y in range(h):
            for x in range(w):
                r, g, b, a = out_px[x, y]
                if a == 255:
                    rgb = (r, g, b)
                    color_counts[rgb] = color_counts.get(rgb, 0) + 1

    # Strictly enforce max_colors cap if palette had more entries than max_colors
    if len(color_counts) > max_colors:
        sorted_colors = sorted(color_counts.items(), key=lambda kv: kv[1], reverse=True)
        kept: List[RGB] = []
        if enable_outline and outline_rgb in color_counts:
            kept.append(outline_rgb)
        for rgb, _ in sorted_colors:
            if rgb not in kept:
                kept.append(rgb)
            if len(kept) >= max_colors:
                break
        remap_cache: Dict[RGB, RGB] = {}
        for y in range(h):
            for x in range(w):
                r, g, b, a = out_px[x, y]
                if a == 255:
                    rgb = (r, g, b)
                    if rgb not in kept:
                        nr, ng, nb = nearest_palette_color(rgb, kept, remap_cache)
                        out_px[x, y] = (nr, ng, nb, 255)

    dst_path.parent.mkdir(parents=True, exist_ok=True)
    out_img.save(dst_path, format="PNG", optimize=True)

    return check_image(
        dst_path,
        root=Path.cwd(),
        category_override=category,
        max_colors_override=max_colors,
        max_iso=None,
        check_outline=False,
    )


def check_image(
    path: Path,
    root: Path,
    category_override: str = "auto",
    max_colors_override: Optional[int] = None,
    max_iso: Optional[float] = None,
    check_outline: bool = False,
) -> CheckResult:
    img = Image.open(path).convert("RGBA")
    w, h = img.size
    px = img.load()

    category = infer_category(path) if category_override == "auto" else category_override
    max_colors = (
        max_colors_override
        if max_colors_override is not None
        else CATEGORY_MAX_COLORS.get(category, 24)
    )

    semi_alpha = 0
    opaque_pixels = 0
    unique_colors = set()
    isolated_count = 0

    boundary_pixels = 0
    dark_boundary_pixels = 0

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if a < 255:
                semi_alpha += 1
                continue
            opaque_pixels += 1
            rgb = (r, g, b)
            unique_colors.add(rgb)

            # Check 4-connected neighbors for isolated pixel noise & silhouette boundary
            same_neighbor = False
            touches_transparent = False

            if x > 0:
                nr, ng, nb, na = px[x - 1, y]
                if na == 255 and (nr, ng, nb) == rgb:
                    same_neighbor = True
                elif na == 0:
                    touches_transparent = True
            else:
                touches_transparent = True

            if x + 1 < w:
                nr, ng, nb, na = px[x + 1, y]
                if na == 255 and (nr, ng, nb) == rgb:
                    same_neighbor = True
                elif na == 0:
                    touches_transparent = True
            else:
                touches_transparent = True

            if y > 0:
                nr, ng, nb, na = px[x, y - 1]
                if na == 255 and (nr, ng, nb) == rgb:
                    same_neighbor = True
                elif na == 0:
                    touches_transparent = True
            else:
                touches_transparent = True

            if y + 1 < h:
                nr, ng, nb, na = px[x, y + 1]
                if na == 255 and (nr, ng, nb) == rgb:
                    same_neighbor = True
                elif na == 0:
                    touches_transparent = True
            else:
                touches_transparent = True

            if not same_neighbor:
                isolated_count += 1

            if check_outline and category in OUTLINE_DEFAULT_CATEGORIES and touches_transparent:
                boundary_pixels += 1
                luma = 0.299 * r + 0.587 * g + 0.114 * b
                if luma <= 55.0:
                    dark_boundary_pixels += 1

    iso_ratio = (isolated_count / opaque_pixels * 100.0) if opaque_pixels > 0 else 0.0
    outline_dark_ratio: Optional[float] = None
    if check_outline and category in OUTLINE_DEFAULT_CATEGORIES and boundary_pixels > 0:
        outline_dark_ratio = dark_boundary_pixels / boundary_pixels * 100.0

    errors: List[str] = []
    if semi_alpha > 0:
        errors.append(f"semi_alpha={semi_alpha} (must be 0)")
    if len(unique_colors) > max_colors:
        errors.append(f"colors={len(unique_colors)} > cap={max_colors} ({category})")
    if max_iso is not None and iso_ratio > max_iso:
        errors.append(f"isolated={iso_ratio:.1f}% > cap={max_iso:.1f}%")
    if outline_dark_ratio is not None and outline_dark_ratio < 50.0:
        errors.append(f"outline_dark_ratio={outline_dark_ratio:.1f}% < 50.0%")

    return CheckResult(
        path=rel_display(path, root),
        category=category,
        width=w,
        height=h,
        colors=len(unique_colors),
        max_colors=max_colors,
        semi_alpha_pixels=semi_alpha,
        opaque_pixels=opaque_pixels,
        isolated_ratio=round(iso_ratio, 2),
        outline_dark_ratio=round(outline_dark_ratio, 2) if outline_dark_ratio is not None else None,
        passed=(len(errors) == 0),
        errors=errors,
    )


def cmd_process(args: argparse.Namespace) -> int:
    root = Path.cwd()
    palette_path = Path(args.palette)
    if not palette_path.is_absolute():
        palette_path = root / palette_path
    palette = load_gpl_palette(palette_path)
    outline_rgb = parse_hex_color(args.outline_color)
    resize = parse_size(args.resize) if args.resize else None

    in_path = Path(args.input)
    out_path = Path(args.output)

    if in_path.is_file():
        files = [(in_path, out_path if out_path.suffix.lower() == ".png" else out_path / in_path.name)]
    elif in_path.is_dir():
        pngs = collect_png_files([in_path], root, args.exclude or [])
        files = [(p, out_path / p.relative_to(in_path)) for p in pngs]
    else:
        print(f"[ERROR] Input path not found: {in_path}", file=sys.stderr)
        return 2

    if not files:
        print("[WARN] No PNG files found to process.")
        return 0

    failures = 0
    for src, dst in files:
        category = infer_category(src) if args.category == "auto" else args.category
        max_colors = (
            args.max_colors
            if args.max_colors is not None
            else CATEGORY_MAX_COLORS.get(category, 24)
        )
        if args.outline is True:
            enable_outline = True
        elif args.outline is False:
            enable_outline = False
        else:
            enable_outline = category in OUTLINE_DEFAULT_CATEGORIES

        res = process_image(
            src_path=src,
            dst_path=dst,
            palette=palette,
            category=category,
            max_colors=max_colors,
            alpha_threshold=args.alpha_threshold,
            dither_mode=args.dither,
            dither_strength=args.dither_strength,
            enable_outline=enable_outline,
            outline_rgb=outline_rgb,
            resize=resize,
        )
        status = "OK" if res.passed else "FAIL"
        print(
            f"[{status}] {rel_display(src, root)} -> {rel_display(dst, root)} | "
            f"{res.width}x{res.height} | cat={res.category} | "
            f"colors={res.colors}/{res.max_colors} | semi={res.semi_alpha_pixels} | "
            f"iso={res.isolated_ratio:.1f}% | outline={'on' if enable_outline else 'off'} | "
            f"dither={args.dither}"
        )
        if not res.passed:
            failures += 1
            for err in res.errors:
                print(f"       - {err}")

    print(f"\nProcessed {len(files)} file(s), failures={failures}")
    return 1 if failures else 0


def cmd_check(args: argparse.Namespace) -> int:
    root = Path.cwd()
    targets = [Path(p) for p in args.paths]
    try:
        files = collect_png_files(targets, root, args.exclude or [])
    except FileNotFoundError as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 2

    if not files:
        print("[WARN] No PNG files found to check.")
        return 0

    results: List[CheckResult] = []
    for p in files:
        results.append(
            check_image(
                path=p,
                root=root,
                category_override=args.category,
                max_colors_override=args.max_colors,
                max_iso=args.max_iso,
                check_outline=args.check_outline,
            )
        )

    failed = [r for r in results if not r.passed]

    if args.json:
        payload = {
            "total": len(results),
            "passed": len(results) - len(failed),
            "failed": len(failed),
            "results": [asdict(r) for r in results],
        }
        print(json.dumps(payload, ensure_ascii=False, indent=2))
    else:
        print(
            f"PELAGOS P0 Pixel Gate — Checked {len(results)} PNG(s) "
            f"(PASS: {len(results) - len(failed)}, FAIL: {len(failed)})"
        )
        print("-" * 100)
        for r in results:
            if args.only_failures and r.passed:
                continue
            tag = "PASS" if r.passed else "FAIL"
            extra = ""
            if r.outline_dark_ratio is not None:
                extra = f" | outline_dark={r.outline_dark_ratio:.1f}%"
            line = (
                f"[{tag}] {r.path:<52} "
                f"{r.width:>4}x{r.height:<4} "
                f"cat={r.category:<10} "
                f"colors={r.colors:>3}/{r.max_colors:<2} "
                f"semi={r.semi_alpha_pixels:<5} "
                f"iso={r.isolated_ratio:>5.1f}%{extra}"
            )
            print(line)
            for err in r.errors:
                print(f"       -> {err}")
        print("-" * 100)
        print(f"TOTAL_FILES={len(results)} TOTAL_FAILS={len(failed)}")

    return 1 if failed else 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="PELAGOS P0 Pixel Art Post-Processor & Quality Gate (Pillow-only)"
    )
    sub = parser.add_subparsers(dest="command", required=True)

    # process mode
    p_proc = sub.add_parser("process", help="Post-process raw renders to PELAGOS P0 pixel art")
    p_proc.add_argument("--input", "-i", required=True, help="Input PNG file or directory")
    p_proc.add_argument("--output", "-o", required=True, help="Output PNG file or directory")
    p_proc.add_argument(
        "--palette",
        default=str(DEFAULT_PALETTE_REL),
        help="Path to GIMP .gpl palette (default: art_src/palettes/pelagos_master.gpl)",
    )
    p_proc.add_argument(
        "--category",
        default="auto",
        choices=["auto", *CATEGORY_MAX_COLORS.keys()],
        help="Asset category for color cap and default outline behavior",
    )
    p_proc.add_argument("--max-colors", type=int, default=None, help="Explicit max color cap")
    p_proc.add_argument(
        "--alpha-threshold",
        type=int,
        default=128,
        help="Binary alpha threshold [1..255] (default: 128 -> 0 or 255)",
    )
    p_proc.add_argument(
        "--dither",
        choices=["none", "bayer4"],
        default="none",
        help="Dithering mode (use bayer4 for sea light shafts / gradients)",
    )
    p_proc.add_argument(
        "--dither-strength",
        type=float,
        default=24.0,
        help="Ordered Bayer 4x4 dither amplitude in RGB units (default: 24.0)",
    )
    outline_group = p_proc.add_mutually_exclusive_group()
    outline_group.add_argument(
        "--outline",
        dest="outline",
        action="store_true",
        default=None,
        help="Force 1px ink outline ON",
    )
    outline_group.add_argument(
        "--no-outline",
        dest="outline",
        action="store_false",
        help="Force 1px ink outline OFF (recommended for backgrounds/props)",
    )
    p_proc.add_argument(
        "--outline-color",
        default=DEFAULT_OUTLINE_HEX,
        help=f"1px outline hex color (default: {DEFAULT_OUTLINE_HEX})",
    )
    p_proc.add_argument(
        "--resize",
        default=None,
        help="Optional integer Nearest resize WxH (e.g. 64x64)",
    )
    p_proc.add_argument(
        "--exclude",
        action="append",
        default=[],
        help="Glob pattern to exclude when input is a directory",
    )
    p_proc.set_defaults(func=cmd_process)

    # check mode
    p_chk = sub.add_parser("check", help="Validate PNG assets against PELAGOS P0 gates")
    p_chk.add_argument(
        "paths",
        nargs="+",
        help="One or more PNG files or directories to audit",
    )
    p_chk.add_argument(
        "--category",
        default="auto",
        choices=["auto", *CATEGORY_MAX_COLORS.keys()],
        help="Asset category (default: auto-detected from relative path)",
    )
    p_chk.add_argument("--max-colors", type=int, default=None, help="Override max color cap")
    p_chk.add_argument(
        "--max-iso",
        type=float,
        default=None,
        help="Fail if isolated-pixel ratio exceeds this percentage (e.g. 18.0)",
    )
    p_chk.add_argument(
        "--check-outline",
        action="store_true",
        help="Check dark 1px silhouette outline presence for characters/enemies/weapons/bosses",
    )
    p_chk.add_argument(
        "--exclude",
        action="append",
        default=[],
        help="Glob pattern to exclude (repeatable)",
    )
    p_chk.add_argument(
        "--only-failures",
        action="store_true",
        help="Print only failing files in text output",
    )
    p_chk.add_argument("--json", action="store_true", help="Emit JSON report")
    p_chk.set_defaults(func=cmd_check)

    return parser


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return int(args.func(args))


if __name__ == "__main__":
    raise SystemExit(main())
