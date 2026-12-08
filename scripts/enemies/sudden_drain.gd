extends CharacterBody2D

## Chapter 1 Enemy 3: "예고 없는 소모" (Sudden Drain)
## Airborne ranged floater: HP 36, sine hover, 2.2s cycle -> 0.65s coral aim beam -> 2 pooled bullets (300 px/s).

const MAX_HP := 36.0
const FIRE_CYCLE := 2.2
const TELEGRAPH_TIME := 0.65
const BULLET_SPEED := 300.0
const ENERGY_REWARD := 12.0

@export var chapter_index: int = 1

var hp: float = MAX_HP
var is_dead: bool = false
var _origin: Vector2 = Vector2.ZERO
var _anim_time: float = 0.0
var _cycle_timer: float = 1.4
var _telegraph_timer: float = 0.0
var _aim_dir: Vector2 = Vector2.LEFT
var _hit_flash: float = 0.0
var _stun_timer: float = 0.0
var _telegraph_glint_played: bool = false
var _death_ring_t: float = 0.0
var _shards: Array[Dictionary] = []
var _gothic_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin = global_position
	var mult := 1.0 if chapter_index <= 1 else (1.15 if chapter_index == 2 else 1.30)
	hp = MAX_HP * mult
	contact_area.body_entered.connect(_on_contact_body_entered)
	_gothic_sprite = GothicEnemyVisual.attach_sprite(self, "res://assets/sprites/enemies_gothic/lantern_priest_sheet.png", 80, Vector2.ZERO)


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
		_death_ring_t += delta
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 5, 0, _aim_dir.x < 0.0, false, false, true)
		queue_redraw()
		if _death_ring_t >= 0.30 and _shards.is_empty():
			queue_free()
		return

	if _stun_timer > 0.0:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 4, int(_anim_time * 6.0), _aim_dir.x < 0.0, _hit_flash > 0.0, true, false)
		queue_redraw()
		return

	# Sine-wave hover (±5px, 1.8Hz)
	global_position.y = _origin.y + sin(_anim_time * TAU * 1.8) * 5.0

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if not _telegraph_glint_played and _telegraph_timer <= 0.16:
			_telegraph_glint_played = true
			GothicEnemyVisual.play_sfx("enemy_telegraph_flash", 0.05, -2.0)
		if _telegraph_timer <= 0.0:
			_fire_volley()
			_cycle_timer = FIRE_CYCLE
	else:
		_cycle_timer -= delta
		if _cycle_timer <= 0.0:
			_start_telegraph()

	var row := 2 if _telegraph_timer > 0.0 else 0
	var windup_p := (1.0 - (_telegraph_timer / TELEGRAPH_TIME)) if _telegraph_timer > 0.0 else 0.0
	GothicEnemyVisual.update_sprite(_gothic_sprite, 80, row, int(_anim_time * 7.0), _aim_dir.x < 0.0, _hit_flash > 0.0, false, false, _anim_time)
	GothicEnemyVisual.apply_juice_to_sprite(_gothic_sprite, Vector2.ZERO, _juice, windup_p, _anim_time)
	queue_redraw()


func _start_telegraph() -> void:
	var player := _find_player()
	if player != null and not player.is_dead:
		_aim_dir = (player.global_position - global_position).normalized()
		if _aim_dir == Vector2.ZERO:
			_aim_dir = Vector2.LEFT
	else:
		_aim_dir = Vector2.LEFT
	_telegraph_timer = TELEGRAPH_TIME
	_telegraph_glint_played = false


func _fire_volley() -> void:
	var pal: Dictionary = ChapterTheme.get_palette(chapter_index) if is_instance_valid(ChapterTheme) else {}
	var rim: Color = pal.get("bullet_primary", Color(0.980, 0.439, 0.400, 1.0))
	for offset_angle in [-0.10, 0.10]:
		var dir := _aim_dir.rotated(offset_angle)
		BulletPool.spawn(global_position + dir * 14.0, dir * BULLET_SPEED, 1.0, 7.0, rim, false)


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
	_hit_flash = 0.06
	GothicEnemyVisual.apply_hit_juice(_juice, -signf(_aim_dir.x) if absf(_aim_dir.x) > 0.01 else 1.0)
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(2.0, 0.07)
	EnemyDeathFx.trigger_death_sequence(self, Vector2.ZERO, Color("FA7066"), 3)
	for i in range(10):
		var angle := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.from_angle(angle) * randf_range(70.0, 190.0),
			"life": 0.28,
			"max_life": 0.28,
			"len": randf_range(7.0, 14.0),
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
		if _telegraph_timer > 0.0:
			var p := 1.0 - (_telegraph_timer / TELEGRAPH_TIME)
			GothicEnemyVisual.draw_windup_telegraph(self, _aim_dir * 14.0, _aim_dir, 260.0, p, _anim_time)
		if _gothic_sprite == null or _gothic_sprite.texture == null:
			var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color(0.031, 0.055, 0.078, 1.0)
			draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, body_col, 5.0, true)
			draw_circle(Vector2(0, -14), 4.0, body_col)
			draw_circle(Vector2.ZERO, 4.5, Color(0.980, 0.439, 0.400, 0.95))
			draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
	else:
		var p := clampf(_death_ring_t / 0.22, 0.0, 1.0)
		if p < 1.0:
			draw_arc(Vector2.ZERO, lerpf(14.0, 38.0, p), 0.0, TAU, 24, Color(0.980, 0.439, 0.400, 0.8 * (1.0 - p)), 2.5, true)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(0.980, 0.439, 0.400, 0.95 * a), 2.2 * a, true)
