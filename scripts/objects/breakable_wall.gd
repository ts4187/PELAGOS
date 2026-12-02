extends StaticBody2D

## Hidden breakable memory wall (Zone 3 / Pulse Echo).
## Glows with cyan-violet ECG crack lines within 260px when pulse_echo is unlocked.
## Breaks after 3 melee hits (ranged bullets ignored) and persists in GameState.broken_walls.

signal wall_broken(wall_id: String)

const MAX_HITS := 3
const DETECT_RADIUS := 260.0

@export var wall_id: String = "ch03_04_secret_wall"
@export var wall_size: Vector2 = Vector2(48.0, 144.0)

var hits_remaining: int = MAX_HITS
var is_broken: bool = false
var is_glowing: bool = false

var _anim_time: float = 0.0
var _hit_flash: float = 0.0
var _shards: Array[Dictionary] = []
var _ripple_t: float = -1.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if collision_shape and collision_shape.shape is RectangleShape2D:
		collision_shape.shape = collision_shape.shape.duplicate()
		(collision_shape.shape as RectangleShape2D).size = wall_size
	if GameState.is_wall_broken(wall_id):
		is_broken = true
		collision_layer = 0
		collision_mask = 0
		visible = false


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_update_shards(delta)

	if _ripple_t >= 0.0:
		_ripple_t += delta
		if _ripple_t >= 0.35:
			_ripple_t = -1.0

	if is_broken:
		queue_redraw()
		if _shards.is_empty() and _ripple_t < 0.0:
			visible = false
		return

	# Check pulse_echo proximity glow (<= 260px)
	is_glowing = false
	if bool(GameState.abilities.get("pulse_echo", false)):
		var player := _find_player()
		if player != null and player.global_position.distance_to(global_position) <= DETECT_RADIUS:
			is_glowing = true

	queue_redraw()


func _find_player() -> Node2D:
	var p := get_parent()
	if p:
		return p.get_node_or_null("Player") as Node2D
	return null


func apply_ranged_damage(_amount: float) -> void:
	# Breakable walls require melee slashes (3 hits)
	pass


func apply_damage(_amount: float, _is_heavy: bool) -> void:
	if is_broken:
		return
	hits_remaining = maxi(0, hits_remaining - 1)
	_hit_flash = 0.10
	HitFeel.trigger_shake(2.5, 0.07)

	if hits_remaining <= 0:
		_break_wall()
	else:
		var count := 6 if hits_remaining == 2 else 10
		_spawn_shards(count, 160.0)


func _break_wall() -> void:
	is_broken = true
	is_glowing = false
	collision_layer = 0
	collision_mask = 0
	_ripple_t = 0.0
	_spawn_shards(18, 240.0)
	HitFeel.trigger_shake(5.0, 0.16)
	GameState.mark_wall_broken(wall_id)
	wall_broken.emit(wall_id)


func _spawn_shards(count: int, speed: float) -> void:
	for i in range(count):
		var a := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2(randf_range(-16.0, 16.0), randf_range(-50.0, 50.0)),
			"vel": Vector2.from_angle(a) * randf_range(speed * 0.45, speed),
			"life": 0.32,
			"max_life": 0.32,
			"len": randf_range(8.0, 18.0),
		})


func _update_shards(delta: float) -> void:
	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		s["life"] -= delta
		s["pos"] += s["vel"] * delta
		s["vel"] *= 0.90
		if s["life"] <= 0.0:
			_shards.remove_at(i)


func _draw() -> void:
	if not is_broken:
		var half := wall_size * 0.5
		var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color(0.031, 0.027, 0.071, 0.98)
		draw_rect(Rect2(-half, wall_size), body_col)

		# Subtle 1px seam when idle; glowing cyan-violet ECG crack when pulse_echo detects within 260px or damaged
		var dmg_stage := MAX_HITS - hits_remaining
		var show_crack := is_glowing or dmg_stage > 0
		if show_crack:
			var pulse := 0.72 + 0.28 * sin(_anim_time * TAU * 1.1)
			var w_mult := 1.0 + float(dmg_stage) * 0.7
			var crack := PackedVector2Array([
				Vector2(-4, -half.y + 12),
				Vector2(6, -half.y * 0.4),
				Vector2(-8, 0),
				Vector2(9, half.y * 0.35),
				Vector2(-3, half.y - 12),
			])
			draw_polyline(crack, Color(0.545, 0.420, 1.0, 0.50 * pulse), 5.0 * w_mult, true)
			draw_polyline(crack, Color(0.612, 0.969, 1.0, 0.96 * pulse), 2.0 * w_mult, true)
		else:
			draw_line(Vector2(0, -half.y + 10), Vector2(0, half.y - 10), Color(0.612, 0.969, 1.0, 0.16), 1.0, true)

	if _ripple_t >= 0.0:
		var p := clampf(_ripple_t / 0.35, 0.0, 1.0)
		draw_arc(Vector2.ZERO, lerpf(12.0, 74.0, p), 0.0, TAU, 28, Color(0.612, 0.969, 1.0, 0.85 * (1.0 - p)), 2.2, true)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(0.910, 1.0, 1.0, 0.95 * a), 2.5 * a, true)
