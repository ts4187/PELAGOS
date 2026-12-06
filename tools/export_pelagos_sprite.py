#!/usr/bin/env python3
"""
PELAGOS Blender 4.x Headless Orthographic 3D->2D Sprite Exporter

Usage:
  blender --background art_src/blend/pilgrim.blend \
    --python tools/export_pelagos_sprite.py -- \
    --output art_src/raw_renders/pilgrim \
    --collections Body,Weapon \
    --bones Hand_R \
    --resolution 64x64 \
    --frame-start 1 --frame-end 6

Key PELAGOS P0 Render Guarantees:
  - Orthographic camera (ORTHO) with pixel-accurate framing
  - Render Filter Size = 0.01 (minimizes anti-aliasing blur before P0 quantization)
  - Color Management View Transform = 'Standard', Look = 'None'
  - Transparent film (RGBA 8-bit PNG)
  - Collection layer isolation (e.g. Body / Weapon rendered separately)
  - Per-frame bone pivot projection to 2D top-left pixel coordinates (pivot.json)
  - Zero machine-specific absolute paths written to pivot.json
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple

try:
    import bpy
    from bpy_extras.object_utils import world_to_camera_view
except ImportError as exc:  # pragma: no cover - executed outside Blender
    print(
        "[ERROR] This script must be run inside Blender 4.x:\n"
        "  blender --background <model.blend> --python tools/export_pelagos_sprite.py -- [options]",
        file=sys.stderr,
    )
    raise SystemExit(2) from exc


def parse_cli_args(argv: Sequence[str]) -> argparse.Namespace:
    if "--" in argv:
        script_args = list(argv[argv.index("--") + 1 :])
    else:
        script_args = []

    parser = argparse.ArgumentParser(
        description="PELAGOS Blender 4.x Headless Orthographic Sprite Exporter"
    )
    parser.add_argument(
        "--output",
        "-o",
        required=True,
        help="Output directory for raw PNG frames and pivot.json (e.g. art_src/raw_renders/pilgrim)",
    )
    parser.add_argument(
        "--collections",
        default="Body,Weapon",
        help="Comma-separated collection names to isolate & render separately (use 'ALL' for full scene)",
    )
    parser.add_argument(
        "--bones",
        default="Hand_R",
        help="Comma-separated armature bone names to export into pivot.json",
    )
    parser.add_argument(
        "--armature",
        default="",
        help="Target Armature object name (auto-detects first Armature if omitted)",
    )
    parser.add_argument(
        "--camera",
        default="",
        help="Target Camera object name (uses scene active camera if omitted)",
    )
    parser.add_argument(
        "--ortho-scale",
        type=float,
        default=None,
        help="Optional override for camera.data.ortho_scale",
    )
    parser.add_argument(
        "--resolution",
        default="64x64",
        help="Output pixel resolution WxH per frame (default: 64x64)",
    )
    parser.add_argument("--frame-start", type=int, default=None, help="First frame to render")
    parser.add_argument("--frame-end", type=int, default=None, help="Last frame to render")
    parser.add_argument("--frame-step", type=int, default=1, help="Frame step interval")
    parser.add_argument("--action", default="", help="Optional Blender Action name to assign")
    parser.add_argument(
        "--engine",
        choices=["EEVEE", "CYCLES", "WORKBENCH"],
        default="EEVEE",
        help="Render engine preference (EEVEE auto-selects BLENDER_EEVEE_NEXT on Blender 4.2+)",
    )
    parser.add_argument(
        "--samples",
        type=int,
        default=1,
        help="Render sample count (default: 1 for crisp hard edges)",
    )
    parser.add_argument(
        "--prefix",
        default="",
        help="Optional filename prefix (defaults to .blend stem)",
    )
    parser.add_argument(
        "--postprocess-python",
        default="",
        help="Optional path to .venv python to run tools/p0_pixel_gate.py process after render",
    )
    parser.add_argument(
        "--postprocess-output",
        default="",
        help="Output directory for P0 post-processed PNGs when --postprocess-python is set",
    )
    parser.add_argument(
        "--category",
        default="character",
        help="Asset category passed to p0_pixel_gate.py process (default: character)",
    )
    return parser.parse_args(script_args)


def parse_resolution(value: str) -> Tuple[int, int]:
    parts = value.lower().split("x")
    if len(parts) != 2:
        raise ValueError(f"Invalid --resolution '{value}', expected WxH (e.g. 64x64)")
    w, h = int(parts[0]), int(parts[1])
    if w <= 0 or h <= 0:
        raise ValueError(f"Resolution must be positive, got {value}")
    return w, h


def resolve_render_engine(scene: bpy.types.Scene, preferred: str) -> str:
    enum_items = [
        item.identifier for item in scene.render.bl_rna.properties["engine"].enum_items
    ]
    if preferred == "EEVEE":
        for candidate in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "BLENDER_WORKBENCH"):
            if candidate in enum_items:
                return candidate
    elif preferred == "CYCLES" and "CYCLES" in enum_items:
        return "CYCLES"
    elif preferred == "WORKBENCH" and "BLENDER_WORKBENCH" in enum_items:
        return "BLENDER_WORKBENCH"
    return enum_items[0]


def configure_pelagos_render(
    scene: bpy.types.Scene,
    camera: bpy.types.Object,
    width: int,
    height: int,
    engine_pref: str,
    samples: int,
    ortho_scale: Optional[float],
) -> None:
    scene.camera = camera
    if camera.data.type != "ORTHO":
        camera.data.type = "ORTHO"
    if ortho_scale is not None:
        camera.data.ortho_scale = ortho_scale

    scene.render.engine = resolve_render_engine(scene, engine_pref)
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.pixel_aspect_x = 1.0
    scene.render.pixel_aspect_y = 1.0

    # Critical P0 pixel-art render settings: eliminate anti-aliasing & color drift
    scene.render.filter_size = 0.01
    scene.render.film_transparent = True
    scene.render.use_motion_blur = False

    if hasattr(scene, "eevee"):
        if hasattr(scene.eevee, "taa_render_samples"):
            scene.eevee.taa_render_samples = max(1, samples)
        if hasattr(scene.eevee, "use_taa_reprojection"):
            scene.eevee.use_taa_reprojection = False
    if hasattr(scene, "cycles"):
        scene.cycles.samples = max(1, samples)
        if hasattr(scene.cycles, "use_denoising"):
            scene.cycles.use_denoising = False
        if hasattr(scene.cycles, "pixel_filter_type"):
            scene.cycles.pixel_filter_type = "BOX"
        if hasattr(scene.cycles, "filter_width"):
            scene.cycles.filter_width = 0.01

    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    scene.view_settings.gamma = 1.0

    img = scene.render.image_settings
    img.file_format = "PNG"
    img.color_mode = "RGBA"
    img.color_depth = "8"
    img.compression = 15


def find_armature(armature_name: str) -> Optional[bpy.types.Object]:
    if armature_name:
        obj = bpy.data.objects.get(armature_name)
        if obj and obj.type == "ARMATURE":
            return obj
        raise ValueError(f"Armature '{armature_name}' not found.")
    for obj in bpy.data.objects:
        if obj.type == "ARMATURE":
            return obj
    return None


def find_camera(scene: bpy.types.Scene, camera_name: str) -> bpy.types.Object:
    if camera_name:
        obj = bpy.data.objects.get(camera_name)
        if obj and obj.type == "CAMERA":
            return obj
        raise ValueError(f"Camera '{camera_name}' not found.")
    if scene.camera and scene.camera.type == "CAMERA":
        return scene.camera
    for obj in bpy.data.objects:
        if obj.type == "CAMERA":
            return obj
    raise ValueError("No camera found in Blender scene.")


def sample_bone_pivots(
    scene: bpy.types.Scene,
    camera: bpy.types.Object,
    armature: Optional[bpy.types.Object],
    bone_names: Sequence[str],
    width: int,
    height: int,
) -> Dict[str, Dict[str, object]]:
    if armature is None or not bone_names:
        return {}
    result: Dict[str, Dict[str, object]] = {}
    depsgraph = bpy.context.evaluated_depsgraph_get()
    arm_eval = armature.evaluated_get(depsgraph)

    for bone_name in bone_names:
        pose_bone = arm_eval.pose.bones.get(bone_name)
        if pose_bone is None:
            continue
        world_pos = arm_eval.matrix_world @ pose_bone.head
        ndc = world_to_camera_view(scene, camera, world_pos)
        # Convert Blender bottom-left normalized coords to Godot top-left pixel coords
        px_x = float(ndc.x) * width
        px_y = (1.0 - float(ndc.y)) * height
        result[bone_name] = {
            "x": int(round(px_x)),
            "y": int(round(px_y)),
            "x_float": round(px_x, 3),
            "y_float": round(px_y, 3),
            "depth": round(float(ndc.z), 5),
        }
    return result


def get_layer_collections(names: Sequence[str]) -> List[Optional[bpy.types.Collection]]:
    if not names or (len(names) == 1 and names[0].upper() == "ALL"):
        return [None]
    resolved: List[Optional[bpy.types.Collection]] = []
    for name in names:
        col = bpy.data.collections.get(name)
        if col is not None:
            resolved.append(col)
        else:
            print(f"[WARN] Collection '{name}' not found in scene; skipping.")
    if not resolved:
        print("[WARN] None of the requested collections existed; rendering full scene.")
        return [None]
    return resolved


def main() -> int:
    args = parse_cli_args(sys.argv)
    scene = bpy.context.scene
    width, height = parse_resolution(args.resolution)

    camera = find_camera(scene, args.camera)
    armature = find_armature(args.armature)

    if args.action and armature is not None:
        action = bpy.data.actions.get(args.action)
        if action is None:
            raise ValueError(f"Action '{args.action}' not found.")
        if armature.animation_data is None:
            armature.animation_data_create()
        armature.animation_data.action = action

    configure_pelagos_render(
        scene=scene,
        camera=camera,
        width=width,
        height=height,
        engine_pref=args.engine,
        samples=args.samples,
        ortho_scale=args.ortho_scale,
    )

    frame_start = args.frame_start if args.frame_start is not None else scene.frame_start
    frame_end = args.frame_end if args.frame_end is not None else scene.frame_end
    frame_step = max(1, args.frame_step)
    frames = list(range(frame_start, frame_end + 1, frame_step))

    req_collections = [c.strip() for c in args.collections.split(",") if c.strip()]
    target_collections = get_layer_collections(req_collections)
    bone_names = [b.strip() for b in args.bones.split(",") if b.strip()]

    out_dir = Path(args.output)
    out_dir.mkdir(parents=True, exist_ok=True)
    blend_name = Path(bpy.data.filepath).stem if bpy.data.filepath else "sprite"
    prefix = args.prefix or blend_name

    # Snapshot original collection render visibility so we restore cleanly
    managed_cols = [c for c in target_collections if c is not None]
    orig_hide_render = {c.name: c.hide_render for c in managed_cols}

    pivot_data: Dict[str, object] = {
        "source_blend": f"{blend_name}.blend",
        "action": args.action or (
            armature.animation_data.action.name
            if armature and armature.animation_data and armature.animation_data.action
            else ""
        ),
        "resolution": {"width": width, "height": height},
        "origin": "top_left",
        "render_settings": {
            "engine": scene.render.engine,
            "filter_size": scene.render.filter_size,
            "view_transform": scene.view_settings.view_transform,
            "camera_type": camera.data.type,
            "ortho_scale": round(float(camera.data.ortho_scale), 5),
        },
        "layers": [c.name if c is not None else "All" for c in target_collections],
        "frames": [],
    }

    try:
        for frame in frames:
            scene.frame_set(frame)
            bpy.context.view_layer.update()

            frame_entry: Dict[str, object] = {
                "frame": frame,
                "files": {},
                "pivots": sample_bone_pivots(
                    scene=scene,
                    camera=camera,
                    armature=armature,
                    bone_names=bone_names,
                    width=width,
                    height=height,
                ),
            }

            for col in target_collections:
                layer_name = col.name if col is not None else "All"
                if managed_cols:
                    for mc in managed_cols:
                        mc.hide_render = mc != col

                layer_dir = out_dir / layer_name.lower()
                layer_dir.mkdir(parents=True, exist_ok=True)
                filename = f"{prefix}_{layer_name.lower()}_f{frame:04d}.png"
                filepath = layer_dir / filename
                scene.render.filepath = str(filepath.resolve())
                bpy.ops.render.render(write_still=True)

                frame_entry["files"][layer_name] = f"{layer_name.lower()}/{filename}"

            pivot_data["frames"].append(frame_entry)
    finally:
        for mc in managed_cols:
            mc.hide_render = orig_hide_render[mc.name]

    pivot_path = out_dir / "pivot.json"
    pivot_path.write_text(
        json.dumps(pivot_data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"[OK] Rendered {len(frames)} frame(s) across {len(target_collections)} layer(s).")
    print(f"[OK] Wrote pivot metadata: {pivot_path}")

    if args.postprocess_python and args.postprocess_output:
        gate_script = Path(__file__).resolve().parent / "p0_pixel_gate.py"
        cmd = [
            args.postprocess_python,
            str(gate_script),
            "process",
            "--input",
            str(out_dir),
            "--output",
            args.postprocess_output,
            "--category",
            args.category,
        ]
        print(f"[INFO] Running P0 post-processor: {' '.join(cmd)}")
        subprocess.run(cmd, check=True)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
