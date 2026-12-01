extends Area2D

## Luminous white-core + neon-rim projectile for both player light shots and enemy bullet-hell.

@export var velocity: Vector2 = Vector2.RIGHT * 540.0
@export var damage: float = 12.0
@export var radius: float = 7.0
@export var rim_color: Color = Color(0.98, 0.45, 0.42, 1.0)
@export var is_player_bullet: bool = false
@export var lifetime: float = 4.0

var _age: float = 0.0
var _trail: Array[Vector2] = []


func setup(pos: Vector2, vel: Vector2, dmg: float, rad: float, color: Color, from_player: bool) -> void:
	global_position = pos
	velocity = vel
	damage = dmg
	radius = rad
	rim_color = color
	is_player_bullet = from_player
	collision_layer = 8 if from_player else 16
	collision_mask = (1 | 4) if from_player else (1 | 2)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	_trail.push_front(global_position)
	if _trail.size() > 6:
		_trail.pop_back()
	global_position += velocity * delta
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if is_player_bullet:
		if body.has_method("apply_damage"):
			body.apply_damage(damage, false)
		queue_free()
	else:
		if body.has_method("apply_player_damage"):
			if body.apply_player_damage(1):
				queue_free()
		else:
			queue_free()


func _on_area_entered(area: Area2D) -> void:
	if is_player_bullet and area.has_method("apply_damage"):
		area.apply_damage(damage, false)
		queue_free()


func _draw() -> void:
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
