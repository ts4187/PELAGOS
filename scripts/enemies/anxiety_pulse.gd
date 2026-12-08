extends CharacterBody2D

## New Enemy 2: 8-way circular pulse floater ("기력의 급락" / "불안의 파동").
## HP 54, detect 220px or 2.8s cycle -> 0.75s expanding circular telegraph -> 8 pooled bullets (270 px/s).

const MAX_HP := 54.0
const DETECT_RANGE := 220.0
const FIRE_CYCLE := 2.8
const TELEGRAPH_TIME := 0.75
const BULLET_SPEED := 270.0
const ENERGY_REWARD := 14.0

@export var chapter_index: int = 3

var hp: float = MAX_HP
var is_dead: bool = false
var _origin: Vector2 = Vector2.ZERO
var _anim_time: float = 0.0
var _cycle_timer: float = 1.6
var _telegraph_timer: float = 0.0
var _hit_flash: float = 0.0
var _stun_timer: float = 0.0
var _telegraph_glint_played: bool = false
var _shards: Array[Dictionary] = []
var _gothic_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin = global_position
	hp = MAX_HP
	contact_area.body_entered.connect(_on_contact_body_entered)
	_gothic_sprite = GothicEnemyVisual.attach_sprite(self, "res://assets/sprites/enemies_gothic/pulse_choir_sheet.png", 80, Vector2.ZERO)


func apply_stun(duration: float) -> void:
	if is_dead:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_telegraph_timer = 0.0


func is_stunned() -> bool:
	return _stun_timer > 0.0


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	_juice.step(delta)
	_update_shards(delta)

	if is_dead:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 5, 0, false, false, false, true)
		queue_redraw()
		if _shards.is_empty():
			queue_free()
		return

	if _stun_timer > 0.0:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 4, int(_anim_time * 6.0), false, _hit_flash > 0.0, true, false)
		queue_redraw()
		return

	global_position.y = _origin.y + sin(_anim_time * TAU * 1.4) * 4.0

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if not _telegraph_glint_played and _telegraph_timer <= 0.16:
			_telegraph_glint_played = true
			GothicEnemyVisual.play_sfx("enemy_telegraph_flash", 0.05, -2.0)
		if _telegraph_timer <= 0.0:
			_fire_8way_pulse()
			_cycle_timer = FIRE_CYCLE
	else:
		_cycle_timer -= delta
		var player := _find_player()
		var near: bool = player != null and not bool(player.get("is_dead")) and player.global_position.distance_to(global_position) <= DETECT_RANGE
		if _cycle_timer <= 0.0 or (near and _cycle_timer <= 1.4):
			_telegraph_timer = TELEGRAPH_TIME
			_telegraph_glint_played = false

	var row := 2 if _telegraph_timer > 0.0 else 0
	var windup_p := (1.0 - (_telegraph_timer / TELEGRAPH_TIME)) if _telegraph_timer > 0.0 else 0.0
	GothicEnemyVisual.update_sprite(_gothic_sprite, 80, row, int(_anim_time * 7.0), false, _hit_flash > 0.0, false, false, _anim_time)
	GothicEnemyVisual.apply_juice_to_sprite(_gothic_sprite, Vector2.ZERO, _juice, windup_p, _anim_time)
	queue_redraw()


func _fire_8way_pulse() -> void:
	var pal: Dictionary = ChapterTheme.get_palette(chapter_index) if is_instance_valid(ChapterTheme) else {}
	var rim: Color = pal.get("bullet_primary", Color("FF2E97"))
	for i in range(8):
		var dir := Vector2.from_angle(float(i) * (TAU / 8.0))
		BulletPool.spawn(global_position + dir * 16.0, dir * BULLET_SPEED, 1.0, 7.0, rim, false)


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
	_hit_flash = 0.06
	GothicEnemyVisual.apply_hit_juice(_juice, 1.0)
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(2.5, 0.08)
	EnemyDeathFx.trigger_death_sequence(self, Vector2.ZERO, Color("FF2E97"), 4)
	for i in range(14):
		var a := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.from_angle(a) * randf_range(80.0, 210.0),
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
	var pal: Dictionary = ChapterTheme.get_palette(chapter_index) if is_instance_valid(ChapterTheme) else {}
	var accent: Color = pal.get("bullet_primary", Color("FF2E97"))

	if not is_dead:
		if _telegraph_timer > 0.0:
			var p := 1.0 - (_telegraph_timer / TELEGRAPH_TIME)
			var r := lerpf(24.0, 74.0, p)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.90, 0.78, 0.78), 1.8, false)
			GothicEnemyVisual.draw_windup_telegraph(self, Vector2.ZERO, Vector2.RIGHT, 0.0, p, _anim_time)

		if _gothic_sprite == null or _gothic_sprite.texture == null:
			var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color(0.031, 0.027, 0.071, 1.0)
			draw_circle(Vector2.ZERO, 20.0, body_col)
			draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 28, accent, 2.2, true)
			draw_circle(Vector2.ZERO, 5.0, accent)
			draw_circle(Vector2.ZERO, 2.4, Color.WHITE)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(accent.r, accent.g, accent.b, 0.95 * a), 2.4 * a, true)
