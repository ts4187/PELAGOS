extends CharacterBody2D

## New Enemy 1: High-speed linear charger ("재촉하는 생각" / "스쳐 가는 수치").
## HP 42, detect 340px -> 0.45s straight beam telegraph -> 440 px/s dash (0.40s) -> 0.70s cooldown.

const MAX_HP := 42.0
const DETECT_RANGE := 340.0
const TELEGRAPH_TIME := 0.45
const DASH_SPEED := 440.0
const DASH_TIME := 0.40
const WAIT_TIME := 0.70
const ENERGY_REWARD := 12.0

enum State { IDLE, TELEGRAPH, DASH, WAIT }

@export var chapter_index: int = 2

var hp: float = MAX_HP
var is_dead: bool = false
var _state: State = State.IDLE
var _timer: float = 0.0
var _dir: int = -1
var _hit_flash: float = 0.0
var _stun_timer: float = 0.0
var _telegraph_glint_played: bool = false
var _anim_time: float = 0.0
var _origin_y: float = 0.0
var _shards: Array[Dictionary] = []
var _gothic_sprite: Sprite2D = null

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin_y = global_position.y
	hp = MAX_HP
	contact_area.body_entered.connect(_on_contact_body_entered)
	_gothic_sprite = GothicEnemyVisual.attach_sprite(self, "res://assets/sprites/enemies_gothic/clock_fencer_sheet.png", 80, Vector2.ZERO)


func apply_stun(duration: float) -> void:
	if is_dead:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_state = State.WAIT
	_timer = maxf(_timer, duration)
	velocity = Vector2.ZERO


func is_stunned() -> bool:
	return _stun_timer > 0.0


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	_update_shards(delta)

	if is_dead:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 5, 0, _dir < 0, false, false, true)
		queue_redraw()
		if _shards.is_empty():
			queue_free()
		return

	if _stun_timer > 0.0:
		velocity = Vector2.ZERO
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 4, int(_anim_time * 6.0), _dir < 0, _hit_flash > 0.0, true, false)
		queue_redraw()
		return

	var player := _find_player()
	match _state:
		State.IDLE:
			velocity = Vector2.ZERO
			global_position.y = _origin_y + sin(_anim_time * TAU * 1.6) * 3.0
			if player != null and not player.is_dead:
				var dx := player.global_position.x - global_position.x
				var dy := absf(player.global_position.y - global_position.y)
				if absf(dx) <= DETECT_RANGE and dy <= 110.0:
					_dir = 1 if dx >= 0.0 else -1
					_state = State.TELEGRAPH
					_timer = TELEGRAPH_TIME
					_telegraph_glint_played = false
		State.TELEGRAPH:
			velocity = Vector2.ZERO
			_timer -= delta
			if not _telegraph_glint_played and _timer <= 0.16:
				_telegraph_glint_played = true
				GothicEnemyVisual.play_sfx("enemy_telegraph_flash", 0.05, -2.0)
			if _timer <= 0.0:
				_state = State.DASH
				_timer = DASH_TIME
				velocity = Vector2(float(_dir) * DASH_SPEED, 0.0)
		State.DASH:
			velocity = Vector2(float(_dir) * DASH_SPEED, 0.0)
			_timer -= delta
			if _timer <= 0.0 or is_on_wall():
				_state = State.WAIT
				_timer = WAIT_TIME
				velocity = Vector2.ZERO
		State.WAIT:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_state = State.IDLE

	move_and_slide()
	var row := 2 if _state == State.TELEGRAPH else (3 if _state == State.DASH else 0)
	GothicEnemyVisual.update_sprite(_gothic_sprite, 80, row, int(_anim_time * 8.0), _dir < 0, _hit_flash > 0.0, false, false)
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


func apply_damage(amount: float, _is_heavy: bool) -> void:
	if is_dead:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.08
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(2.2, 0.07)
	EnemyDeathFx.trigger_death_sequence(self, Vector2.ZERO, Color("F5A64A") if chapter_index == 2 else Color("4DF4FF"), 4)
	for i in range(12):
		var a := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.from_angle(a) * randf_range(90.0, 220.0),
			"life": 0.28,
			"max_life": 0.28,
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
	var pal: Dictionary = ChapterTheme.get_palette(chapter_index) if is_instance_valid(ChapterTheme) else {}
	var accent: Color = pal.get("bullet_primary", Color("F5A64A")) if chapter_index == 2 else pal.get("bullet_secondary", Color("4DF4FF"))

	if not is_dead:
		# 0.45s straight beam telegraph (360px ahead)
		if _state == State.TELEGRAPH:
			var end_pt := Vector2(float(_dir) * 360.0, 0.0)
			var is_flash := _timer <= 0.08
			if is_flash:
				draw_line(Vector2.ZERO, end_pt, Color.WHITE, 4.0, true)
			else:
				draw_line(Vector2.ZERO, end_pt, Color(accent.r, accent.g, accent.b, 0.80), 2.2, true)
				draw_line(Vector2.ZERO, end_pt, Color(1.0, 1.0, 1.0, 0.85), 1.0, true)

		var f := float(_dir)
		var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color(0.031, 0.027, 0.071, 1.0)
		# Sharp arrowhead needle silhouette (38x28px)
		var poly := PackedVector2Array([
			Vector2(19 * f, 0),
			Vector2(-12 * f, -14),
			Vector2(-19 * f, 0),
			Vector2(-12 * f, 14),
		])
		draw_colored_polygon(poly, body_col)
		draw_polyline(PackedVector2Array([poly[1], poly[0], poly[3]]), accent, 2.0, true)
		# 3 trailing speed lines
		for k in [-8.0, 0.0, 8.0]:
			draw_line(Vector2(-18 * f, k), Vector2(-34 * f, k), Color(accent.r, accent.g, accent.b, 0.45), 1.5, true)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(accent.r, accent.g, accent.b, 0.95 * a), 2.4 * a, true)
