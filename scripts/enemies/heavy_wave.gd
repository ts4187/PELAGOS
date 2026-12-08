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
var _stun_timer: float = 0.0
var _shield_shatter_timer: float = 0.0
var _anim_time: float = 0.0
var _ripples: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _gothic_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin_x = global_position.x
	var mult := 1.0 if chapter_index <= 1 else (1.15 if chapter_index == 2 else 1.30)
	hp = MAX_HP * mult
	contact_area.body_entered.connect(_on_contact_body_entered)
	_gothic_sprite = GothicEnemyVisual.attach_sprite(self, "res://assets/sprites/enemies_gothic/wave_knight_sheet.png", 96, Vector2(0.0, -40.0))


func shatter_shield(duration: float = 1.5) -> void:
	_shield_shatter_timer = maxf(_shield_shatter_timer, duration)
	_stagger_timer = maxf(_stagger_timer, 0.35)
	_ripples.append({"pos": Vector2(_dir * 20.0, -28.0), "r": 10.0, "max_r": 54.0, "life": 0.30, "max_life": 0.30})


func is_shield_shattered() -> bool:
	return _shield_shatter_timer > 0.0


func apply_stun(duration: float) -> void:
	if is_dead:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_stagger_timer = maxf(_stagger_timer, duration)


func is_stunned() -> bool:
	return _stun_timer > 0.0


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_armor_flash = maxf(0.0, _armor_flash - delta)
	_stagger_timer = maxf(0.0, _stagger_timer - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	_shield_shatter_timer = maxf(0.0, _shield_shatter_timer - delta)
	_juice.step(delta)
	_update_vfx(delta)

	if is_dead:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 96, 5, 0, _dir < 0, false, false, true)
		queue_redraw()
		if _shards.is_empty() and _ripples.is_empty():
			queue_free()
		return

	if not is_on_floor():
		velocity.y = minf(680.0, velocity.y + GRAVITY * delta)

	if _stagger_timer > 0.0 or _stun_timer > 0.0:
		velocity.x = 0.0
	else:
		velocity.x = _dir * MOVE_SPEED
		if absf(global_position.x - _origin_x) >= patrol_span:
			_dir = -1 if global_position.x > _origin_x else 1

	move_and_slide()
	if is_on_wall():
		_dir *= -1

	var row := 4 if (_stun_timer > 0.0 or _shield_shatter_timer > 0.0) else 1
	GothicEnemyVisual.update_sprite(_gothic_sprite, 96, row, int(_anim_time * 6.0), _dir < 0, _hit_flash > 0.0, _stun_timer > 0.0, false, _anim_time)
	GothicEnemyVisual.apply_juice_to_sprite(_gothic_sprite, Vector2(0.0, -40.0), _juice, 0.0, _anim_time)
	queue_redraw()


func _find_player() -> CharacterBody2D:
	var p := get_parent()
	if p:
		var node := p.get_node_or_null("Player")
		if node is CharacterBody2D:
			return node
	return null


func _on_contact_body_entered(body: Node) -> void:
	if is_dead:
		return
	if body.has_method("apply_player_damage"):
		body.apply_player_damage(1)


func apply_ranged_damage(amount: float) -> void:
	if is_dead:
		return
	var mult := 1.0 if _shield_shatter_timer > 0.0 else RANGED_ARMOR_MULT
	var dealt := amount * mult
	hp = maxf(0.0, hp - dealt)
	_armor_flash = 0.12
	_stagger_timer = 0.08
	if _shield_shatter_timer <= 0.0:
		GothicEnemyVisual.play_sfx("wpn_armor_clink", 0.06, -2.0)
	for i in range(4):
		var a := randf_range(-1.2, 1.2) + (PI if _dir < 0 else 0.0)
		_shards.append({
			"pos": Vector2(_dir * 26.0, -24.0),
			"vel": Vector2.from_angle(a) * randf_range(90.0, 170.0),
			"life": 0.20,
			"max_life": 0.20,
			"len": 9.0,
			"color": Color(0.95, 0.86, 0.62, 1.0),
		})
	if hp <= 0.0:
		_die()


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_dead:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.06
	GothicEnemyVisual.apply_hit_juice(_juice, float(-_dir))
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
			"color": Color(0.95, 0.86, 0.62, 1.0),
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
		# Phase 4-1.8 Task 5: High-visibility floating downward chevron (▼) above WaveKnight helmet
		var player := _find_player()
		var player_airborne := player != null and not player.is_on_floor()
		GothicEnemyVisual.draw_pogo_chevron_signifier(self, Vector2(0.0, -86.0), _anim_time, player_airborne)
		if _shield_shatter_timer > 0.0:
			draw_arc(Vector2(_dir * 18.0, -28.0), 16.0, -1.0, 1.0, 12, Color(0.96, 0.72, 0.36, 0.75), 2.0, true)
		if _stun_timer > 0.0:
			draw_arc(Vector2(0.0, -64.0), 12.0, 0.0, TAU, 16, Color(0.96, 0.80, 0.42, 0.85), 1.8, true)

	for rp in _ripples:
		var a := clampf(rp["life"] / rp["max_life"], 0.0, 1.0)
		draw_arc(rp["pos"], rp["r"], 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.85 * a), 2.2, true)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		var c: Color = s["color"]
		c.a = 0.95 * a
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, c, 2.5 * a, true)
