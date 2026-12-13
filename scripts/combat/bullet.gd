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

static var _comet_tex: Texture2D = null
static var _impact_layer: ImpactPixelLayer = null

const IMPACT_ECHO_COLOR := Color("FFD27D")  # 마스터 팔레트 Warm Core Amber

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
	_apply_inactive_state()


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
	global_position += velocity * delta
	if _comet_sprite and velocity.length_squared() > 0.01:
		var ang := velocity.angle()
		_comet_sprite.rotation = ang
		if _echo_sprite and _echo_sprite.visible:
			_echo_sprite.rotation = ang
	# 모양·색은 activate()에서 한 번만 정해지므로 매 프레임 다시 그리지 않습니다. (이동은 엔진이 처리)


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
