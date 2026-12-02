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
static var _spark_tex: Texture2D = null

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
	if _spark_tex == null:
		_spark_tex = load("res://assets/vfx/impact_spark.png") as Texture2D
	if _comet_sprite == null:
		_comet_sprite = Sprite2D.new()
		_comet_sprite.name = "CometSprite"
		_comet_sprite.texture = _comet_tex
		_comet_sprite.offset = Vector2(-12.0, 0.0)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_comet_sprite.material = mat
		add_child(_comet_sprite)
	if _echo_sprite == null:
		_echo_sprite = Sprite2D.new()
		_echo_sprite.name = "EchoSprite"
		_echo_sprite.texture = _comet_tex
		_echo_sprite.offset = Vector2(-16.0, 0.0)
		var emat := CanvasItemMaterial.new()
		emat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_echo_sprite.material = emat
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
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	monitoring = true
	monitorable = true
	visible = true
	set_physics_process(true)
	_sync_comet_visual()
	queue_redraw()


func _sync_comet_visual() -> void:
	if _comet_sprite == null:
		return
	var ang := velocity.angle() if velocity.length_squared() > 0.01 else 0.0
	var base_scale := clampf(radius / 6.0, 0.75, 1.8)
	var boost_mult := 1.35 if is_echo_boosted else 1.0
	_comet_sprite.visible = is_active and _comet_tex != null
	_comet_sprite.rotation = ang
	_comet_sprite.scale = Vector2(0.75, 0.55) * base_scale * boost_mult
	_comet_sprite.modulate = Color(rim_color.r * 1.15, rim_color.g * 1.15, rim_color.b * 1.15, 0.92)

	if _echo_sprite != null:
		_echo_sprite.visible = is_active and is_echo_boosted and _comet_tex != null
		_echo_sprite.rotation = ang
		_echo_sprite.scale = Vector2(0.95, 0.75) * base_scale * 1.35
		_echo_sprite.modulate = Color(1.0, 0.90, 0.52, 0.78)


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
	var host := get_tree().current_scene if get_tree() else null
	if host == null:
		host = get_parent()
	if host == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position
	burst.z_index = 20
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 6
	burst.lifetime = 0.22
	burst.direction = -velocity.normalized() if velocity.length_squared() > 0.01 else Vector2.UP
	burst.spread = 70.0
	burst.initial_velocity_min = 65.0
	burst.initial_velocity_max = 175.0
	burst.gravity = Vector2(0.0, 120.0)
	burst.scale_amount_min = 0.14 if is_echo_boosted else 0.10
	burst.scale_amount_max = 0.26 if is_echo_boosted else 0.18
	burst.color = Color(1.0, 0.92, 0.58, 0.95) if is_echo_boosted else Color(rim_color.r, rim_color.g, rim_color.b, 0.95)
	if _spark_tex != null:
		burst.texture = _spark_tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	burst.material = mat
	burst.emitting = true
	host.call_deferred("add_child", burst)
	burst.finished.connect(burst.queue_free)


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
	queue_redraw()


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
	# Fluid soft tail (double gold-cyan tail when echo_shot boosted)
	for i in range(1, _trail.size()):
		var t := 1.0 - float(i) / float(_trail.size())
		var p1 := to_local(_trail[i - 1])
		var p2 := to_local(_trail[i])
		var c := rim_color
		c.a = 0.44 * t
		var width_mult := 1.85 if is_echo_boosted else 1.4
		draw_line(p1, p2, c, radius * width_mult * t, true)
		if is_echo_boosted:
			var cyan_tail := Color(0.62, 0.96, 0.97, 0.42 * t)
			draw_line(p1 + Vector2(0.0, 2.0), p2 + Vector2(0.0, 2.0), cyan_tail, radius * 0.95 * t, true)

	# Outer neon glow + rim + crisp white core (always >= 4.5:1 readability)
	var visual_r := radius * (1.22 if is_echo_boosted else 1.0)
	var glow := rim_color
	glow.a = 0.30
	draw_circle(Vector2.ZERO, visual_r * 1.9, glow)
	draw_circle(Vector2.ZERO, visual_r * 1.18, rim_color)
	draw_circle(Vector2.ZERO, visual_r * 0.72, Color.WHITE)
