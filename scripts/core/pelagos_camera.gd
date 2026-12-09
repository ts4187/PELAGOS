extends Camera2D
class_name PelagosCamera

## Frame-rate-independent PELAGOS camera rig (camera-systems skill):
## - Strict integer 2x pixel grid zoom (Vector2(2.0, 2.0), 640x360 native viewport)
## - Exponential smoothing: alpha = 1.0 - exp(-FOLLOW_RATE * dt)
## - Box deadzone + eased horizontal look-ahead
## - Room-bounds clamping, instant reset_smoothing_at(), and zero-shake accessibility guard

const FIXED_ZOOM := Vector2(2.0, 2.0)
const FOLLOW_RATE := 7.5
const LOOK_AHEAD_DIST := 42.0
const LOOK_AHEAD_RATE := 4.5
const DEADZONE_HALF := Vector2(36.0, 22.0)
const VERTICAL_LEAD := 8.0

var room_width_px: int = 1280
var room_height_px: int = 720
var bottom_limit_px: int = 720
var _deadzone_anchor: Vector2 = Vector2(640.0, 360.0)
var _look_ahead_x: float = 0.0
var _initialized: bool = false


func _ready() -> void:
	zoom = FIXED_ZOOM
	ignore_rotation = true


func configure_room(p_room_width: int, p_room_height: int, p_bottom_limit: int) -> void:
	zoom = FIXED_ZOOM
	room_width_px = maxi(640, p_room_width)
	room_height_px = maxi(360, p_room_height)
	bottom_limit_px = clampi(p_bottom_limit, 360, room_height_px)
	limit_left = 0
	limit_top = 0
	limit_right = room_width_px
	limit_bottom = bottom_limit_px
	limit_smoothed = false
	position_smoothing_enabled = false


func _get_clamped_pos(raw_pos: Vector2) -> Vector2:
	var half_w := 640.0 / maxf(1.0, zoom.x)
	var half_h := 360.0 / maxf(1.0, zoom.y)
	var max_x := maxf(half_w, float(room_width_px) - half_w)
	var max_y := maxf(half_h, float(bottom_limit_px) - half_h)
	return Vector2(
		clampf(raw_pos.x, half_w, max_x),
		clampf(raw_pos.y, half_h, max_y)
	)


func snap_to_target(target_pos: Vector2, facing_dir: float = 1.0) -> void:
	zoom = FIXED_ZOOM
	_deadzone_anchor = Vector2(target_pos.x, target_pos.y + VERTICAL_LEAD)
	var dir: float = 1.0 if facing_dir >= 0.0 else -1.0
	_look_ahead_x = dir * (LOOK_AHEAD_DIST * 0.5)
	_initialized = true
	global_position = _get_clamped_pos(_deadzone_anchor + Vector2(_look_ahead_x, 0.0))
	reset_smoothing()


func follow_target(target_pos: Vector2, facing_dir: float, delta: float, velocity_x: float = 0.0) -> void:
	zoom = FIXED_ZOOM
	var lead_target := Vector2(target_pos.x, target_pos.y + VERTICAL_LEAD)
	if not _initialized:
		snap_to_target(target_pos, facing_dir)
		return

	# Step-invariant box deadzone anchor: only updates when target leaves deadzone box
	if lead_target.x > _deadzone_anchor.x + DEADZONE_HALF.x:
		_deadzone_anchor.x = lead_target.x - DEADZONE_HALF.x
	elif lead_target.x < _deadzone_anchor.x - DEADZONE_HALF.x:
		_deadzone_anchor.x = lead_target.x + DEADZONE_HALF.x

	if lead_target.y > _deadzone_anchor.y + DEADZONE_HALF.y:
		_deadzone_anchor.y = lead_target.y - DEADZONE_HALF.y
	elif lead_target.y < _deadzone_anchor.y - DEADZONE_HALF.y:
		_deadzone_anchor.y = lead_target.y + DEADZONE_HALF.y

	var dt := clampf(delta, 0.0, 0.1)
	var active_dir := signf(velocity_x) if absf(velocity_x) > 15.0 else (1.0 if facing_dir >= 0.0 else -1.0)
	var target_ahead: float = active_dir * LOOK_AHEAD_DIST
	var ahead_alpha: float = 1.0 - exp(-LOOK_AHEAD_RATE * dt)
	_look_ahead_x = lerpf(_look_ahead_x, target_ahead, ahead_alpha)

	var desired := _get_clamped_pos(_deadzone_anchor + Vector2(_look_ahead_x, 0.0))
	var follow_alpha := 1.0 - exp(-FOLLOW_RATE * dt)
	global_position = _get_clamped_pos(global_position.lerp(desired, follow_alpha))


func set_additive_shake(shake_vec: Vector2) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		var gs := tree.root.get_node_or_null("GameState")
		if gs and float(gs.get("shake_scale")) <= 0.0:
			offset = Vector2.ZERO
			return
		var hf := tree.root.get_node_or_null("HitFeel")
		if hf and float(hf.get("shake_scale")) <= 0.0:
			offset = Vector2.ZERO
			return
	offset = shake_vec
