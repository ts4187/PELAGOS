extends CharacterBody2D

## Chapter 1 Enemy 2: "무거운 파도" (Heavy Wave)
## Front-armored pogo-teaching tank: HP 96, advance 55 px/s.
## Frontal ranged shots take 50% reduced damage (5.5); downward pogo ignores armor (full 24).

const MAX_HP := 96.0
const MOVE_SPEED := 55.0
const GRAVITY := 1480.0
const RANGED_ARMOR_MULT := 0.5
const ENERGY_REWARD := 18.0

@export var patrol_span: float = 120.0
@export var chapter_index: int = 1

var hp: float = MAX_HP
var is_dead: bool = false
var _dir: int = -1
var _origin_x: float = 0.0
var _hit_flash: float = 0.0
var _armor_flash: float = 0.0
var _stagger_timer: float = 0.0
var _anim_time: float = 0.0
var _ripples: Array[Dictionary] = []
var _shards: Array[Dictionary] = []

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin_x = global_position.x
	var mult := 1.0 if chapter_index <= 1 else (1.15 if chapter_index == 2 else 1.30)
	hp = MAX_HP * mult
	contact_area.body_entered.connect(_on_contact_body_entered)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_armor_flash = maxf(0.0, _armor_flash - delta)
	_stagger_timer = maxf(0.0, _stagger_timer - delta)
	_update_vfx(delta)

	if is_dead:
		queue_redraw()
		if _shards.is_empty() and _ripples.is_empty():
			queue_free()
		return

	if not is_on_floor():
		velocity.y = minf(680.0, velocity.y + GRAVITY * delta)

	if _stagger_timer > 0.0:
		velocity.x = 0.0
	else:
		velocity.x = _dir * MOVE_SPEED
		if absf(global_position.x - _origin_x) >= patrol_span:
			_dir = -1 if global_position.x > _origin_x else 1

	move_and_slide()
	if is_on_wall():
		_dir *= -1

	queue_redraw()


func _on_contact_body_entered(body: Node) -> void:
	if is_dead:
		return
	if body.has_method("apply_player_damage"):
		body.apply_player_damage(1)


func apply_ranged_damage(amount: float) -> void:
	if is_dead:
		return
	var reduced := amount * RANGED_ARMOR_MULT
	hp = maxf(0.0, hp - reduced)
	_armor_flash = 0.12
	_stagger_timer = 0.08
	for i in range(4):
		var a := randf_range(-1.2, 1.2) + (PI if _dir < 0 else 0.0)
		_shards.append({
			"pos": Vector2(_dir * 26.0, -24.0),
			"vel": Vector2.from_angle(a) * randf_range(90.0, 170.0),
			"life": 0.20,
			"max_life": 0.20,
			"len": 9.0,
			"color": Color(0.451, 0.941, 0.961, 1.0),
		})
	if hp <= 0.0:
		_die()


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_dead:
		return
	# Downward pogo (is_heavy == true) bypasses front armor completely
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.10
	if is_heavy:
		_ripples.append({"pos": Vector2(0, -48), "r": 8.0, "max_r": 42.0, "life": 0.28, "max_life": 0.28})
		HitFeel.trigger_hitstop(45, 100)
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(3.5, 0.10)
	EnemyDeathFx.trigger_death_sequence(self, Vector2(0.0, -24.0), Color("9EF5F8"), 5)
	_ripples.append({"pos": Vector2(0, -24), "r": 10.0, "max_r": 48.0, "life": 0.34, "max_life": 0.34})
	for i in range(14):
		var angle := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2(0, -24),
			"vel": Vector2.from_angle(angle) * randf_range(90.0, 220.0),
			"life": 0.32,
			"max_life": 0.32,
			"len": randf_range(9.0, 18.0),
			"color": Color(0.620, 0.961, 0.973, 1.0),
		})


func _update_vfx(delta: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		var rp := _ripples[i]
		rp["life"] -= delta
		var p := 1.0 - maxf(0.0, rp["life"] / rp["max_life"])
		rp["r"] = lerpf(8.0, rp["max_r"], p)
		if rp["life"] <= 0.0:
			_ripples.remove_at(i)

	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		s["life"] -= delta
		s["pos"] += s["vel"] * delta
		s["vel"] *= 0.90
		if s["life"] <= 0.0:
			_shards.remove_at(i)


func _draw() -> void:
	if not is_dead:
		var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color(0.031, 0.055, 0.078, 1.0)
		var f := float(_dir)
		# Curled heavy wave shell silhouette (64x54px)
		var poly := PackedVector2Array([
			Vector2(-30 * f, 0),
			Vector2(-26 * f, -30),
			Vector2(-8 * f, -50),
			Vector2(18 * f, -52),
			Vector2(32 * f, -34),
			Vector2(28 * f, 0),
		])
		draw_colored_polygon(poly, body_col)

		# Front armor ridge line
		var armor_col := Color(0.451, 0.941, 0.961, 0.95) if _armor_flash > 0.0 else Color(0.173, 0.275, 0.314, 0.95)
		draw_polyline(PackedVector2Array([poly[3], poly[4], poly[5]]), armor_col, 2.2, true)

		# Bright top pogo weak-point rimlight (#9EF5F8 + #FFFFFF)
		var top_rim := PackedVector2Array([Vector2(-22 * f, -42), Vector2(-4 * f, -52), Vector2(18 * f, -52)])
		draw_polyline(top_rim, Color(0.620, 0.961, 0.973, 0.95), 4.0, true)
		draw_polyline(top_rim, Color(1.0, 1.0, 1.0, 0.95), 1.8, true)

	for rp in _ripples:
		var a := clampf(rp["life"] / rp["max_life"], 0.0, 1.0)
		draw_arc(rp["pos"], rp["r"], 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.85 * a), 2.2, true)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		var c: Color = s["color"]
		c.a = 0.95 * a
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, c, 2.5 * a, true)
