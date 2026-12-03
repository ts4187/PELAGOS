extends CharacterBody2D

## Chapter 1 Enemy 1: "피로의 그림자" (Fatigue Shadow)
## Ground melee rusher: HP 48, patrol 95 px/s, detect 260px -> 0.40s telegraph -> 0.35s rush at 220 px/s.

const MAX_HP := 48.0
const PATROL_SPEED := 95.0
const RUSH_SPEED := 220.0
const DETECT_RANGE := 260.0
const TELEGRAPH_TIME := 0.40
const RUSH_TIME := 0.35
const RECOVER_TIME := 0.45
const GRAVITY := 1480.0
const ENERGY_REWARD := 10.0

enum State { PATROL, TELEGRAPH, RUSH, RECOVER }

@export var patrol_span: float = 140.0
@export var chapter_index: int = 1

var hp: float = MAX_HP
var is_dead: bool = false
var _state: State = State.PATROL
var _state_timer: float = 0.0
var _dir: int = -1
var _origin_x: float = 0.0
var _hit_flash: float = 0.0
var _anim_time: float = 0.0
var _afterimages: Array[Vector2] = []
var _afterimage_timer: float = 0.0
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
	_update_shards(delta)

	if is_dead:
		queue_redraw()
		if _shards.is_empty():
			queue_free()
		return

	if not is_on_floor():
		velocity.y = minf(680.0, velocity.y + GRAVITY * delta)

	var player := _find_player()

	match _state:
		State.PATROL:
			velocity.x = _dir * PATROL_SPEED
			if absf(global_position.x - _origin_x) >= patrol_span:
				_dir = -1 if global_position.x > _origin_x else 1
			if player != null and not player.is_dead:
				var dx := player.global_position.x - global_position.x
				var dy := absf(player.global_position.y - global_position.y)
				if absf(dx) <= DETECT_RANGE and dy <= 90.0:
					_dir = 1 if dx >= 0.0 else -1
					_state = State.TELEGRAPH
					_state_timer = TELEGRAPH_TIME
					velocity.x = 0.0
		State.TELEGRAPH:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.RUSH
				_state_timer = RUSH_TIME
				velocity.x = _dir * RUSH_SPEED
		State.RUSH:
			velocity.x = _dir * RUSH_SPEED
			_state_timer -= delta
			if _state_timer <= 0.0 or is_on_wall():
				_state = State.RECOVER
				_state_timer = RECOVER_TIME
				velocity.x = 0.0
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL

	move_and_slide()
	if is_on_wall() and _state == State.PATROL:
		_dir *= -1

	_afterimage_timer += delta
	if _afterimage_timer >= 0.06 and absf(velocity.x) > 20.0:
		_afterimage_timer = 0.0
		_afterimages.push_front(global_position)
		if _afterimages.size() > 3:
			_afterimages.pop_back()

	queue_redraw()


func _find_player() -> CharacterBody2D:
	var parent := get_parent()
	if parent:
		var p := parent.get_node_or_null("Player")
		if p is CharacterBody2D:
			return p
	return null


func _on_contact_body_entered(body: Node) -> void:
	if is_dead:
		return
	if body.has_method("apply_player_damage"):
		body.apply_player_damage(1)


func apply_damage(amount: float, _is_heavy: bool) -> void:
	if is_dead:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.08
	velocity.x = -_dir * 90.0
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(2.0, 0.07)
	EnemyDeathFx.trigger_death_sequence(self, Vector2(0.0, -18.0), Color("9EF5F8"), 3)
	for i in range(12):
		var angle := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2(0, -16),
			"vel": Vector2.from_angle(angle) * randf_range(80.0, 210.0),
			"life": 0.30,
			"max_life": 0.30,
			"len": randf_range(8.0, 16.0),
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
	if not is_dead:
		# Trailing shadow afterimages
		var alphas: Array[float] = [0.35, 0.20, 0.08]
		for i in range(_afterimages.size()):
			var local_p := to_local(_afterimages[i])
			var alpha: float = alphas[mini(i, 2)]
			draw_circle(local_p + Vector2(0, -16), 13.0, Color(0.082, 0.161, 0.188, alpha))

		# Telegraph crouch back 6px
		var crouch_x := -float(_dir) * 6.0 if _state == State.TELEGRAPH else 0.0
		var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color(0.031, 0.055, 0.078, 1.0)
		var lean := float(_dir) * 6.0
		var poly := PackedVector2Array([
			Vector2(-15 + crouch_x, 0),
			Vector2(-12 + crouch_x - lean * 0.4, -26),
			Vector2(2 + crouch_x + lean, -42),
			Vector2(16 + crouch_x + lean * 0.8, -22),
			Vector2(14 + crouch_x, 0),
		])
		draw_colored_polygon(poly, body_col)

		# Coral warning outline during 0.40s rush telegraph
		if _state == State.TELEGRAPH:
			var front := PackedVector2Array([poly[2], poly[3], poly[4]])
			draw_polyline(front, Color(0.980, 0.439, 0.400, 0.95), 2.8, true)

	# Death luminous shards (12)
	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(0.620, 0.961, 0.973, 0.95 * a), 2.5 * a, true)
