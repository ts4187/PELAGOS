extends Camera2D
class_name PelagosCamera

## PELAGOS 프레임 독립 2D 잉크·셀 카메라 리그 (Phase 7-1 전환):
## - 1280x720 화면에 놀이 화면 1.3x 확대 (Phase 7-12, 보이는 넓이 약 985x554)
## - 지수 스무딩: alpha = 1.0 - exp(-FOLLOW_RATE * dt)
## - 박스 데드존 + 감속 수평 룩어헤드
## - 방 경계 클램프, 즉시 스냅(reset_smoothing), shake_scale=0% 완전 차단 가드

const FIXED_ZOOM := Vector2(1.3, 1.3)
const FOLLOW_RATE := 7.5
const LOOK_AHEAD_DIST := 64.0
const LOOK_AHEAD_RATE := 4.5
const DEADZONE_HALF := Vector2(54.0, 32.0)
const VERTICAL_LEAD := 10.0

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
	var half_w := 640.0 / maxf(0.5, zoom.x)
	var half_h := 360.0 / maxf(0.5, zoom.y)
	var clamped_x: float
	if float(room_width_px) <= half_w * 2.0:
		clamped_x = float(room_width_px) * 0.5
	else:
		clamped_x = clampf(raw_pos.x, half_w, float(room_width_px) - half_w)
	var clamped_y: float
	if float(bottom_limit_px) <= half_h * 2.0:
		clamped_y = float(bottom_limit_px) * 0.5
	else:
		clamped_y = clampf(raw_pos.y, half_h, float(bottom_limit_px) - half_h)
	return Vector2(clamped_x, clamped_y)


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
