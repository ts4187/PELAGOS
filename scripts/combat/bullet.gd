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
var _age: float = 0.0
var _trail: Array[Vector2] = []
var _pooled: bool = false

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if _collision_shape and _collision_shape.shape:
		_collision_shape.shape = _collision_shape.shape.duplicate()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if not is_active:
		_apply_inactive_state()


func set_pooled(pooled: bool) -> void:
	_pooled = pooled


func setup(pos: Vector2, vel: Vector2, dmg: float, rad: float, color: Color, from_player: bool, max_lifetime: float = 4.0) -> void:
	activate(pos, vel, dmg, rad, color, from_player, max_lifetime)


func activate(pos: Vector2, vel: Vector2, dmg: float, rad: float, color: Color, from_player: bool, max_lifetime: float = 4.0) -> void:
	global_position = pos
	velocity = vel
	damage = dmg
	radius = rad
	rim_color = color
	is_player_bullet = from_player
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
	queue_redraw()


func deactivate() -> void:
	is_active = false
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
	set_physics_process(false)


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
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if not is_active:
		return
	if is_player_bullet:
		if body.has_method("apply_ranged_damage"):
			body.apply_ranged_damage(damage)
		elif body.has_method("apply_damage"):
			body.apply_damage(damage, false)
		_release_self()
	else:
		if body.has_method("apply_player_damage"):
			if body.apply_player_damage(1):
				_release_self()
		else:
			_release_self()


func _on_area_entered(area: Area2D) -> void:
	if not is_active:
		return
	if is_player_bullet and area.has_method("apply_damage"):
		area.apply_damage(damage, false)
		_release_self()


func _draw() -> void:
	if not is_active:
		return
	# Soft tail
	for i in range(1, _trail.size()):
		var t := 1.0 - float(i) / float(_trail.size())
		var p1 := to_local(_trail[i - 1])
		var p2 := to_local(_trail[i])
		var c := rim_color
		c.a = 0.42 * t
		draw_line(p1, p2, c, radius * 1.4 * t, true)

	# Outer neon glow + rim + crisp white core (always >= 4.5:1 readability)
	var glow := rim_color
	glow.a = 0.28
	draw_circle(Vector2.ZERO, radius * 1.9, glow)
	draw_circle(Vector2.ZERO, radius * 1.18, rim_color)
	draw_circle(Vector2.ZERO, radius * 0.72, Color.WHITE)
