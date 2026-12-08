extends Node

## Unified screen-shake, hitstop, slow-motion, and gamepad vibration controller.
## Respects accessibility shake_scale (0.0 / 0.5 / 1.0) and vibration toggle.

signal damage_vignette_requested(strength: float, duration: float)
signal shake_scale_changed(new_scale: float)

var shake_scale: float = 1.0
var vibration_enabled: bool = true

var _camera: Camera2D = null
var _shake_intensity: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration: float = 0.001
var _kick_offset: Vector2 = Vector2.ZERO

var _hitstop_end_msec: int = 0
var _hitstop_cooldown_msec: int = 0

var _slowmo_start_msec: int = 0
var _slowmo_end_msec: int = 0
var _slowmo_min_scale: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func register_camera(cam: Camera2D) -> void:
	_camera = cam


func cycle_shake_scale() -> void:
	if is_equal_approx(shake_scale, 1.0):
		shake_scale = 0.5
	elif is_equal_approx(shake_scale, 0.5):
		shake_scale = 0.0
	else:
		shake_scale = 1.0
	shake_scale_changed.emit(shake_scale)


func clear_shake() -> void:
	_shake_intensity = 0.0
	_shake_time_left = 0.0
	_kick_offset = Vector2.ZERO
	if is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO


func trigger_shake(intensity: float, duration_sec: float, kick: Vector2 = Vector2.ZERO) -> void:
	if shake_scale <= 0.0:
		clear_shake()
		return
	var scaled_intensity := intensity * shake_scale
	if scaled_intensity >= _shake_intensity or _shake_time_left <= 0.0:
		_shake_intensity = scaled_intensity
		_shake_duration = maxf(0.01, duration_sec)
		_shake_time_left = _shake_duration
	if kick.length() > _kick_offset.length():
		_kick_offset = kick * shake_scale


func trigger_hitstop(duration_ms: int, cooldown_ms: int = 90) -> void:
	var now := Time.get_ticks_msec()
	if now < _hitstop_cooldown_msec:
		return
	_hitstop_end_msec = maxi(_hitstop_end_msec, now + duration_ms)
	_hitstop_cooldown_msec = now + duration_ms + cooldown_ms


func trigger_slowmo(min_scale: float, duration_ms: int) -> void:
	var now := Time.get_ticks_msec()
	_slowmo_start_msec = now
	_slowmo_end_msec = now + maxi(100, duration_ms)
	_slowmo_min_scale = clampf(min_scale, 0.12, 1.0)


func trigger_vibration(weak: float, strong: float, duration_sec: float) -> void:
	if not vibration_enabled:
		return
	for device_id in Input.get_connected_joypads():
		Input.start_joy_vibration(device_id, weak, strong, duration_sec)


func trigger_player_hit() -> void:
	trigger_shake(7.0, 0.20, Vector2(-5.0, 0.0))
	trigger_hitstop(80, 140)
	trigger_vibration(0.35, 0.6, 0.09)
	damage_vignette_requested.emit(0.75, 0.28)


func trigger_boss_defeat() -> void:
	trigger_shake(10.0, 0.38)
	trigger_slowmo(0.35, 700)
	trigger_vibration(0.5, 0.9, 0.25)


func trigger_player_death() -> void:
	trigger_shake(8.0, 0.24)
	trigger_slowmo(0.25, 650)
	trigger_vibration(0.25, 0.5, 0.18)


func reset_effects() -> void:
	_shake_intensity = 0.0
	_shake_time_left = 0.0
	_kick_offset = Vector2.ZERO
	_hitstop_end_msec = 0
	_slowmo_end_msec = 0
	Engine.time_scale = 1.0
	if is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	var target_scale := 1.0

	if now < _hitstop_end_msec:
		target_scale = 0.02
	elif now < _slowmo_end_msec and _slowmo_end_msec > _slowmo_start_msec:
		var p := clampf(float(now - _slowmo_start_msec) / float(_slowmo_end_msec - _slowmo_start_msec), 0.0, 1.0)
		target_scale = _slowmo_min_scale + (1.0 - _slowmo_min_scale) * (p * p)

	Engine.time_scale = target_scale

	var unscaled_dt := delta / maxf(0.02, Engine.time_scale)
	if is_instance_valid(_camera):
		if shake_scale <= 0.0:
			_shake_intensity = 0.0
			_shake_time_left = 0.0
			_kick_offset = Vector2.ZERO
			_camera.offset = Vector2.ZERO
		elif _shake_time_left > 0.0:
			_shake_time_left = maxf(0.0, _shake_time_left - unscaled_dt)
			var ratio := _shake_time_left / _shake_duration
			var mag := _shake_intensity * ratio
			var jitter := Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
			_camera.offset = jitter + _kick_offset
		else:
			_camera.offset = _kick_offset
		if shake_scale > 0.0:
			_kick_offset = _kick_offset.lerp(Vector2.ZERO, minf(1.0, unscaled_dt * 18.0))
