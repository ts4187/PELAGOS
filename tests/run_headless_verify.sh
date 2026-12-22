#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -n "${GODOT_BIN:-}" ]]; then
  BIN="$GODOT_BIN"
elif command -v godot4 >/dev/null 2>&1; then
  BIN="$(command -v godot4)"
elif command -v godot >/dev/null 2>&1; then
  BIN="$(command -v godot)"
elif [[ -x "$HOME/.local/bin/Godot_v4.3-stable_linux.x86_64" ]]; then
  BIN="$HOME/.local/bin/Godot_v4.3-stable_linux.x86_64"
else
  echo "Error: Godot 4 binary not found. Set GODOT_BIN=/path/to/godot" >&2
  exit 1
fi

if [[ ! -d "$ROOT_DIR/.godot/imported" || ! -f "$ROOT_DIR/assets/fonts/GowunBatang-Regular.ttf.import" || ! -f "$ROOT_DIR/assets/inkcel/player/player_idle_4f.png.import" || ! -f "$ROOT_DIR/assets/inkcel/ui/title_pelagos_bg.png.import" || ! -f "$ROOT_DIR/assets/inkcel/backgrounds/z00_harbor_far.png.import" || ! -f "$ROOT_DIR/assets/inkcel/npcs/npc_orphe_idle_4f.png.import" || ! -f "$ROOT_DIR/assets/tiles/pogo_spike.png.import" ]]; then
  "$BIN" --headless --audio-driver Dummy --import --path "$ROOT_DIR" >/dev/null 2>&1 || true
fi

"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase1.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase3_core.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase4_zones23.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase4_15a_visuals.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase4_15c_cinematics.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase4_16_renewal.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase4_17_polish.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase5_1_pelagos.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase5_2_combat_fsm.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase5_2c_animation_juice.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase5_2b_map_and_combat.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase5_4_level_graph_and_metrics.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase7_5_recheck.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase7_6_pixel_purge.gd
"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase7_12_zoom_framing.gd
