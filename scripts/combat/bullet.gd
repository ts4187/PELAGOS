extends Area2D

## Luminous white-core + neon-rim projectile for both player light shots and enemy bullet-hell.
## Designed for reuse via BulletPool (zero runtime instantiate/queue_free churn).

@export var velocity: Vector2 = Vector2.RIGHT * 540.0
@export var damage: float = 12.0
@export var radius: float = 7.0
@export var rim_color: Color = Color(0.98, 0.45, 0.42, 1.0)
@export var is_player_bullet: bool = false
@export var lifetime: float = 4.0

var is_active: bool = false
var is_echo_boosted: bool = false
var _age: float = 0.0
var _trail: Array[Vector2] = []
var _pooled: bool = false
var _comet_sprite: Sprite2D = null
var _echo_sprite: Sprite2D = null

# ── 음표탄 (7-3 B-1, 공명 조율로 받아칠 수 있는 유일한 탄) ──
var is_note: bool = false
var note_ring_time: float = 0.6
var _note_ring_t: float = 0.0
var _note_reflected: bool = false
var _note_source_id: int = 0   # 음표를 쏜 보스 (받아쳤을 때 돌아갈 곳)

static var _comet_tex: Texture2D = null
static var _impact_layer: ImpactPixelLayer = null

const IMPACT_ECHO_COLOR := Color("FFD27D")  # 마스터 팔레트 Warm Core Amber

const NOTE_BASE_RADIUS := 8.0                 # 보스 보통 탄 반지름
const NOTE_RADIUS := NOTE_BASE_RADIUS * 1.5   # 음표탄은 보통 탄의 1.5배
const NOTE_RING_START_MULT := 2.6             # 고리가 처음엔 알맹이의 2.6배에서 시작해 알맹이까지 오므라듦
const NOTE_INK := Color("040A10")
const NOTE_RING_COLOR := Color("7FD6E8")      # 옥색 고리 ("받아쳐!")
const NOTE_GOLD := Color("FFD27D")            # 받아친 뒤 금빛
const NOTE_BROKEN_COLOR := Color("9AA4AA")    # 깨진 음표 조각
const PARRY_DAMAGE := 40.0                    # 받아친 음표가 보스에게 주는 피해 (인계서 §3-1)
const PARRY_REFLECT_SPEED := 620.0
const PARRY_REFLECT_LIFETIME := 2.5
const PARRY_HOMING_TURN := 7.0                # 초당 회전 (라디안). 쏜 보스 쪽으로 휘어 돌아감

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if _collision_shape and _collision_shape.shape:
		_collision_shape.shape = _collision_shape.shape.duplicate()
	_ensure_visual_nodes()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if not is_active:
		_apply_inactive_state()


func _ensure_visual_nodes() -> void:
	if _comet_tex == null:
		_comet_tex = load("res://assets/vfx/bullet_comet.png") as Texture2D
	if _comet_sprite == null:
		_comet_sprite = Sprite2D.new()
		_comet_sprite.name = "CometSprite"
		_comet_sprite.texture = _comet_tex
		_comet_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_comet_sprite.offset = Vector2(-10.0, 0.0)
		# 자식은 기본적으로 부모의 _draw()보다 위에 그려져 순백 코어를 덮으므로, 한 단계 아래로 내립니다.
		_comet_sprite.z_index = -1
		add_child(_comet_sprite)
	if _echo_sprite == null:
		_echo_sprite = Sprite2D.new()
		_echo_sprite.name = "EchoSprite"
		_echo_sprite.texture = _comet_tex
		_echo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_echo_sprite.offset = Vector2(-14.0, 0.0)
		_echo_sprite.z_index = -2  # 에코 꼬리는 혜성보다도 아래
		_echo_sprite.visible = false
		add_child(_echo_sprite)


func set_pooled(pooled: bool) -> void:
	_pooled = pooled


func setup(pos: Vector2, vel: Vector2, dmg: float, rad: float, color: Color, from_player: bool, max_lifetime: float = 4.0, echo_boosted: bool = false) -> void:
	activate(pos, vel, dmg, rad, color, from_player, max_lifetime, echo_boosted)


func activate(pos: Vector2, vel: Vector2, dmg: float, rad: float, color: Color, from_player: bool, max_lifetime: float = 4.0, echo_boosted: bool = false) -> void:
	_ensure_visual_nodes()
	_reset_note_state()
	global_position = pos
	velocity = vel
	damage = dmg
	radius = rad
	rim_color = color
	is_player_bullet = from_player
	is_echo_boosted = echo_boosted
	lifetime = max_lifetime
	_age = 0.0
	_trail.clear()
	is_active = true

	if _collision_shape and _collision_shape.shape is CircleShape2D:
		(_collision_shape.shape as CircleShape2D).radius = rad

	collision_layer = 8 if from_player else 16
	collision_mask = (1 | 4) if from_player else (1 | 2)
	# 물리 콜백 도중에 스폰돼도 안전하도록 지연 호출로만 켭니다.
	# 지연 호출은 다음 물리 계산 전에 처리되므로 충돌 판정이 늦어지지 않습니다.
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	visible = true
	set_physics_process(true)
	_sync_comet_visual()
	queue_redraw()


func _sync_comet_visual() -> void:
	if _comet_sprite == null:
		return
	var ang := velocity.angle() if velocity.length_squared() > 0.01 else 0.0
	_comet_sprite.visible = is_active and _comet_tex != null
	_comet_sprite.rotation = ang
	_comet_sprite.scale = Vector2.ONE
	_comet_sprite.modulate = Color(rim_color.r, rim_color.g, rim_color.b, 1.0)

	if _echo_sprite != null:
		_echo_sprite.visible = is_active and is_echo_boosted and _comet_tex != null
		_echo_sprite.rotation = ang
		_echo_sprite.scale = Vector2.ONE
		_echo_sprite.modulate = Color(1.0, 0.90, 0.52, 1.0)


func deactivate() -> void:
	is_active = false
	is_echo_boosted = false
	_reset_note_state()
	_apply_inactive_state()


func _reset_note_state() -> void:
	is_note = false
	note_ring_time = 0.6
	_note_ring_t = 0.0
	_note_reflected = false
	_note_source_id = 0


func _apply_inactive_state() -> void:
	_age = 0.0
	_trail.clear()
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	visible = false
	if _comet_sprite:
		_comet_sprite.visible = false
	if _echo_sprite:
		_echo_sprite.visible = false
	set_physics_process(false)


func _spawn_impact_burst() -> void:
	# 충돌마다 노드를 만들지 않고, 공용 레이어 1개에 "파편 묶음"만 추가합니다.
	if not is_instance_valid(BulletPool) or not BulletPool.is_inside_tree():
		return
	if not is_instance_valid(_impact_layer):
		_impact_layer = ImpactPixelLayer.new()
		_impact_layer.name = "ImpactPixelLayer"
		BulletPool.add_child(_impact_layer)
	var back_dir := -velocity.normalized() if velocity.length_squared() > 0.01 else Vector2.UP
	var chip_color := IMPACT_ECHO_COLOR if is_echo_boosted else Color(rim_color.r, rim_color.g, rim_color.b, 1.0)
	_impact_layer.add_burst(global_position, back_dir, chip_color, is_echo_boosted)


func _release_self() -> void:
	if not is_active:
		return
	if _pooled and is_instance_valid(BulletPool):
		BulletPool.release(self)
	else:
		deactivate()
		queue_free()


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	_age += delta
	if _age >= lifetime:
		_release_self()
		return
	_trail.push_front(global_position)
	if _trail.size() > 6:
		_trail.pop_back()
	if is_note:
		_step_note(delta)
	global_position += velocity * delta
	if _comet_sprite and velocity.length_squared() > 0.01:
		var ang := velocity.angle()
		_comet_sprite.rotation = ang
		if _echo_sprite and _echo_sprite.visible:
			_echo_sprite.rotation = ang
	# 모양·색은 activate()에서 한 번만 정해지므로 매 프레임 다시 그리지 않습니다. (이동은 엔진이 처리)


# ──────────────────────────────────────────────
# 음표탄 (7-3 B-1)
# ──────────────────────────────────────────────

## 보통 탄으로 꺼낸 뒤 음표탄으로 바꿉니다. (BulletPool.spawn_note가 부름)
func make_note(ring_time: float, source: Node = null) -> void:
	is_note = true
	note_ring_time = maxf(0.05, ring_time)
	_note_ring_t = 0.0
	_note_reflected = false
	_note_source_id = source.get_instance_id() if source != null else 0
	radius = NOTE_RADIUS
	if _collision_shape and _collision_shape.shape is CircleShape2D:
		(_collision_shape.shape as CircleShape2D).radius = NOTE_RADIUS
	# 음표탄은 "둥근" 물방울이어야 하므로 뾰족한 혜성 꼬리를 숨깁니다.
	if _comet_sprite:
		_comet_sprite.visible = false
	if _echo_sprite:
		_echo_sprite.visible = false
	queue_redraw()


## 고리가 알맹이까지 다 오므라들었는지. 다 오므라든 뒤에만 받아칠 수 있습니다.
func is_ring_closed() -> bool:
	return is_note and _note_ring_t >= note_ring_time


## 받아친 음표인지 (금빛으로 돌아가는 중)
func is_reflected_note() -> bool:
	return is_note and _note_reflected


## 지금 고리 반지름 (알맹이 반지름까지 줄어듦)
func get_note_ring_radius() -> float:
	var p := clampf(_note_ring_t / maxf(0.001, note_ring_time), 0.0, 1.0)
	return lerpf(NOTE_RADIUS * NOTE_RING_START_MULT, NOTE_RADIUS, p)


## 음표를 쏜 보스 (없거나 이미 사라졌으면 null)
func get_note_source() -> Node2D:
	if _note_source_id == 0:
		return null
	var o := instance_from_id(_note_source_id)
	if o == null or not is_instance_valid(o) or not (o is Node2D):
		return null
	return o as Node2D


func _step_note(delta: float) -> void:
	if not _note_reflected:
		_note_ring_t = minf(note_ring_time, _note_ring_t + delta)
	else:
		# 받아친 음표는 쏜 보스의 몸 가운데로 휘어 돌아갑니다.
		var src := get_note_source()
		if src != null and not bool(src.get("is_defeated")):
			var target := _get_source_center(src)
			var want := (target - global_position).angle()
			var cur := velocity.angle()
			var turn := clampf(wrapf(want - cur, -PI, PI), -PARRY_HOMING_TURN * delta, PARRY_HOMING_TURN * delta)
			velocity = Vector2.from_angle(cur + turn) * velocity.length()
	queue_redraw()


static func _get_source_center(src: Node2D) -> Vector2:
	if src.has_method("get_parry_target_position"):
		return src.call("get_parry_target_position")
	var shape := src.get_node_or_null("CollisionShape2D") as Node2D
	return shape.global_position if shape != null else src.global_position


## 공명 조율 성공: 금빛 탄으로 바꿔 반대로 날려 보냅니다. 보스에게 닿으면 피해 40.
## dir은 플레이어가 벤 방향입니다. 쏜 보스가 살아 있으면 그 보스 쪽으로 날아가고, 없으면 dir로 날아갑니다.
func reflect_from_parry(dir: Vector2) -> void:
	if not is_active:
		return
	var out_dir := dir.normalized() if dir.length_squared() > 0.001 else -velocity.normalized()
	var src := get_note_source()
	if src != null and not bool(src.get("is_defeated")):
		var to_src := _get_source_center(src) - global_position
		if to_src.length_squared() > 1.0:
			out_dir = to_src.normalized()
	is_note = true
	_note_reflected = true
	_note_ring_t = note_ring_time
	is_player_bullet = true
	damage = PARRY_DAMAGE
	rim_color = NOTE_GOLD
	velocity = out_dir * PARRY_REFLECT_SPEED
	lifetime = PARRY_REFLECT_LIFETIME
	_age = 0.0
	collision_layer = 8
	collision_mask = 1 | 4
	queue_redraw()


## 헛침: 받아칠 때를 놓친 음표가 회색 조각으로 깨져 사라집니다. 보상 없음.
func shatter_note() -> void:
	if not is_active:
		return
	if is_instance_valid(BulletPool) and BulletPool.is_inside_tree():
		if not is_instance_valid(_impact_layer):
			_impact_layer = ImpactPixelLayer.new()
			_impact_layer.name = "ImpactPixelLayer"
			BulletPool.add_child(_impact_layer)
		var back_dir := -velocity.normalized() if velocity.length_squared() > 0.01 else Vector2.UP
		_impact_layer.add_burst(global_position, back_dir, NOTE_BROKEN_COLOR, true)
	_release_self()


func _on_body_entered(body: Node) -> void:
	if not is_active:
		return
	if is_player_bullet:
		if body.has_method("apply_ranged_damage"):
			body.apply_ranged_damage(damage)
		elif body.has_method("apply_damage"):
			body.apply_damage(damage, false)
		_spawn_impact_burst()
		_release_self()
	else:
		if body.has_method("apply_player_damage"):
			if body.apply_player_damage(1):
				_spawn_impact_burst()
				_release_self()
		else:
			_spawn_impact_burst()
			_release_self()


func _on_area_entered(area: Area2D) -> void:
	if not is_active:
		return
	if is_player_bullet and area.has_method("apply_damage"):
		area.apply_damage(damage, false)
		_spawn_impact_burst()
		_release_self()


func _draw() -> void:
	if not is_active:
		return
	if is_note:
		_draw_note()
		return
	# 가독성 원칙: 외곽선 → 테두리 → 순백 코어 순서로 그립니다. 혜성 꼬리(z_index < 0)는 항상 이 아래에 있습니다.
	# Hard-pixel high-contrast bullet (1px #040608 ink outline + opaque rim_color + pure white core, 0% translucent glow)
	var visual_r := roundf(clampf(radius * (1.15 if is_echo_boosted else 1.0), 4.0, 12.0))
	var ink := Color("040608")
	var opaque_rim := Color(rim_color.r, rim_color.g, rim_color.b, 1.0)
	var core_r := maxf(2.0, roundf(visual_r * 0.55))

	# Stepped pixel octagon for crisp hard-pixel silhouette at 1x scale (zero AA/translucent halo)
	var outer_r := visual_r + 1.0
	draw_rect(Rect2(-outer_r, -outer_r + 2.0, outer_r * 2.0, (outer_r - 2.0) * 2.0), ink)
	draw_rect(Rect2(-outer_r + 2.0, -outer_r, (outer_r - 2.0) * 2.0, outer_r * 2.0), ink)

	draw_rect(Rect2(-visual_r, -visual_r + 1.0, visual_r * 2.0, (visual_r - 1.0) * 2.0), opaque_rim)
	draw_rect(Rect2(-visual_r + 1.0, -visual_r, (visual_r - 1.0) * 2.0, visual_r * 2.0), opaque_rim)

	draw_rect(Rect2(-core_r, -core_r + 1.0, core_r * 2.0, (core_r - 1.0) * 2.0), Color.WHITE)
	draw_rect(Rect2(-core_r + 1.0, -core_r, (core_r - 1.0) * 2.0, core_r * 2.0), Color.WHITE)


## 음표탄 그림: 잉크 테두리 + 순백 알맹이 + 둘레의 옥색 고리(오므라듦). 받아친 뒤에는 금빛.
func _draw_note() -> void:
	var core_r := NOTE_RADIUS
	if _note_reflected:
		draw_circle(Vector2.ZERO, core_r + 2.0, NOTE_INK)
		draw_circle(Vector2.ZERO, core_r, NOTE_GOLD)
		draw_circle(Vector2.ZERO, core_r * 0.55, Color.WHITE)
		draw_arc(Vector2.ZERO, core_r + 5.0, 0.0, TAU, 28, NOTE_GOLD, 2.0, true)
		return
	var ring_r := get_note_ring_radius()
	# 고리 (잉크 바탕 위 옥색) — 알맹이에 닿으면 알맹이 테와 겹쳐 하나가 됨
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, NOTE_INK, 4.5, true)
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, NOTE_RING_COLOR, 2.5, true)
	# 알맹이
	draw_circle(Vector2.ZERO, core_r + 2.0, NOTE_INK)
	draw_circle(Vector2.ZERO, core_r, Color.WHITE)
	if is_ring_closed():
		# 다 오므라든 순간부터 알맹이 테가 옥색으로 빛남 = "지금 쳐!"
		draw_arc(Vector2.ZERO, core_r - 1.0, 0.0, TAU, 28, NOTE_RING_COLOR, 2.0, true)


## 모든 탄환이 함께 쓰는 충돌 파편 레이어.
## 정수 좌표·정수 크기의 불투명 사각 픽셀만 그려 믹셀 0%·반투명 0%를 지킵니다.
class ImpactPixelLayer extends Node2D:
	const MAX_BURSTS := 24          # 동시에 보이는 묶음 상한 (넘치면 가장 오래된 것부터 교체)
	const CHIPS_PER_BURST := 6
	const BURST_LIFETIME := 0.22
	const CHIP_GRAVITY := 120.0
	const CORE_COLOR := Color("F4FCFD")

	var _bursts: Array[Dictionary] = []

	func _init() -> void:
		top_level = true
		z_index = 20
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_process(false)

	func add_burst(pos: Vector2, dir: Vector2, color: Color, is_big: bool) -> void:
		if _bursts.size() >= MAX_BURSTS:
			_bursts.pop_front()
		var chips := PackedVector2Array()
		for _i in range(CHIPS_PER_BURST):
			chips.append(dir.rotated(deg_to_rad(randf_range(-70.0, 70.0))) * randf_range(65.0, 175.0))
		_bursts.append({"pos": pos, "chips": chips, "color": color, "size": 3 if is_big else 2, "age": 0.0})
		set_process(true)
		queue_redraw()

	func get_burst_count() -> int:
		return _bursts.size()

	func _process(delta: float) -> void:
		for i in range(_bursts.size() - 1, -1, -1):
			_bursts[i]["age"] += delta
			if _bursts[i]["age"] >= BURST_LIFETIME:
				_bursts.remove_at(i)
		if _bursts.is_empty():
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		for burst in _bursts:
			var age: float = burst["age"]
			# 투명하게 흐려지는 대신, 수명 절반이 지나면 크기를 1px 줄여 사라지는 느낌을 냅니다.
			var px: int = int(burst["size"]) - (1 if age > BURST_LIFETIME * 0.5 else 0)
			var fall := Vector2(0.0, 0.5 * CHIP_GRAVITY * age * age)
			var chips: PackedVector2Array = burst["chips"]
			for i in range(chips.size()):
				var at: Vector2 = (burst["pos"] + chips[i] * age + fall).round()
				draw_rect(Rect2(at, Vector2(px, px)), CORE_COLOR if i % 3 == 0 else burst["color"])
