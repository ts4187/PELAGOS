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

# 실제 플레이 세이브 보호: 테스트는 save_slot_1.json·settings.json을 마음대로 쓰고 지우므로,
# "가짜 집"(임시 폴더)을 만들어 그 안에서만 Godot을 돌리고 끝나면 통째로 치운다.
# macOS Godot의 user://는 XDG_DATA_HOME을 무시하고 HOME만 따르므로 HOME까지 꼭 바꿔야 한다.
# (위의 Godot 실행 파일 찾기는 진짜 HOME이 필요하므로 반드시 그 다음에 바꾼다.)
TEST_HOME="$(mktemp -d "${TMPDIR:-/tmp}/pelagos_test_home.XXXXXX")"
trap 'rm -rf "$TEST_HOME"' EXIT
export HOME="$TEST_HOME"
export XDG_DATA_HOME="$TEST_HOME/.local/share"
export XDG_CONFIG_HOME="$TEST_HOME/.config"
export XDG_CACHE_HOME="$TEST_HOME/.cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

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
# 7-14: 봇이 수백 초를 놀아야 하므로 실제 시간을 기다리지 않고 1프레임=1/60초로 빠르게 돌린다
"$BIN" --headless --audio-driver Dummy --fixed-fps 60 --path "$ROOT_DIR" --script res://tests/verify_phase7_14_zone1_replay.gd
