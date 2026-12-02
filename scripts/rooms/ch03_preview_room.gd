extends "res://scripts/rooms/ch01_room_base.gd"

## Chapter 3 Neon ECG Preview Room (Concept Art C).
## Midnight indigo fog, 3 hospital windows, real-time cyan-violet P-Q-R-S-T ECG waveform lane,
## protagonist amber chest core, and 3.0s cycle -> 0.80s magenta telegraph -> 4 pooled neon bullets.

const ECG_BASE_Y := 468.0
const ECG_PERIOD_PX := 210.0
const ECG_SCROLL_NORMAL := 95.0
const ECG_SCROLL_ALERT := 138.0
const CYCLE_INTERVAL := 3.0
const TELEGRAPH_DURATION := 0.80

var _ecg_scroll: float = 0.0
var _cycle_timer: float = 2.2
var _telegraph_timer: float = 0.0


func _ready() -> void:
	chapter_number = 3
	if room_id == "ch01_01" or room_id == "":
		room_id = "ch03_preview"
	super._ready()


func _process(delta: float) -> void:
	var scroll_spd := ECG_SCROLL_ALERT if _telegraph_timer > 0.0 else ECG_SCROLL_NORMAL
	_ecg_scroll = fmod(_ecg_scroll + scroll_spd * delta, ECG_PERIOD_PX)

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_fire_ecg_barrage()
			_cycle_timer = CYCLE_INTERVAL
	else:
		_cycle_timer -= delta
		if _cycle_timer <= 0.0:
			_telegraph_timer = TELEGRAPH_DURATION

	super._process(delta)


func _fire_ecg_barrage() -> void:
	var pal: Dictionary = ChapterTheme.get_palette(3)
	var magenta: Color = pal.get("bullet_primary", Color("FF2E97"))
	var cyan: Color = pal.get("bullet_secondary", Color("4DF4FF"))
	HitFeel.trigger_shake(4.0, 0.14)
	var cam_right := camera.global_position.x + 570.0 if is_instance_valid(camera) else float(room_width) - 70.0
	var spawn_x := clampf(cam_right, 640.0, float(room_width) - 70.0)
	for i in range(4):
		var y := 482.0 + float(i) * 26.0
		var rim := magenta if i % 2 == 0 else cyan
		BulletPool.spawn(Vector2(spawn_x - float(i) * 24.0, y), Vector2(-420.0, 0.0), 1.0, 8.0, rim, false)


func _sample_ecg_offset(phase: float) -> float:
	# Normalized 0.0..1.0 P-Q-R-S-T waveform from 8챕터 팔레트 및 3장 ECG 가이드.md
	if phase < 0.14:
		return 0.0
	elif phase < 0.18:
		return lerpf(0.0, -8.0, (phase - 0.14) / 0.04)
	elif phase < 0.24:
		return lerpf(-8.0, 0.0, (phase - 0.18) / 0.06)
	elif phase < 0.28:
		return lerpf(0.0, 10.0, (phase - 0.24) / 0.04)
	elif phase < 0.34:
		return lerpf(10.0, -46.0, (phase - 0.28) / 0.06)
	elif phase < 0.40:
		return lerpf(-46.0, 26.0, (phase - 0.34) / 0.06)
	elif phase < 0.46:
		return lerpf(26.0, 0.0, (phase - 0.40) / 0.06)
	elif phase < 0.54:
		return lerpf(0.0, -12.0, (phase - 0.46) / 0.08)
	elif phase < 0.62:
		return lerpf(-12.0, 0.0, (phase - 0.54) / 0.08)
	return 0.0


func _draw() -> void:
	super._draw()

	var pal: Dictionary = ChapterTheme.get_palette(3)
	var ecg_core: Color = pal.get("lane_core", Color("9CF7FF"))
	var ecg_glow: Color = pal.get("lane_glow", Color("8B6BFF"))

	# Real-time P-Q-R-S-T ECG waveform across the corridor (y = 468)
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= float(room_width):
		var phase := fposmod(x + _ecg_scroll, ECG_PERIOD_PX) / ECG_PERIOD_PX
		pts.append(Vector2(x, ECG_BASE_Y + _sample_ecg_offset(phase)))
		x += 6.0

	if pts.size() >= 2:
		draw_polyline(pts, Color(ecg_glow.r, ecg_glow.g, ecg_glow.b, 0.42), 6.0, true)
		draw_polyline(pts, Color(ecg_core.r, ecg_core.g, ecg_core.b, 0.96), 2.2, true)

	# 0.80s lower neon magenta telegraph band (y = 468..585)
	if _telegraph_timer > 0.0:
		var p := 1.0 - (_telegraph_timer / TELEGRAPH_DURATION)
		var is_flash := _telegraph_timer <= 0.10
		var fill_a := 0.60 if is_flash else (0.12 + 0.32 * p * p)
		var fill_col := Color(1.0, 0.88, 0.95, fill_a) if is_flash else Color(1.0, 0.180, 0.592, fill_a)
		draw_rect(Rect2(0.0, ECG_BASE_Y, float(room_width), 585.0 - ECG_BASE_Y), fill_col)
		draw_line(Vector2(0.0, ECG_BASE_Y), Vector2(float(room_width), ECG_BASE_Y), Color(1.0, 0.878, 0.949, 0.92), 2.0, true)
		draw_line(Vector2(0.0, 585.0), Vector2(float(room_width), 585.0), Color(1.0, 0.878, 0.949, 0.92), 2.0, true)
