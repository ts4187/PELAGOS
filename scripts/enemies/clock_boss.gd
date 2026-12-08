extends StaticBody2D

## Chapter 2 Boss ("쉬어도 남는 피로") — 2-Phase Stopped Clock Boss.
## Total HP 640 (Phase 2 <= 320). All projectiles use BulletPool.spawn.

signal phase_changed(new_phase: int)
signal boss_defeated(defeat_position: Vector2)
signal boss_attack_fired(kind: String)

const PHASE2_HP_THRESHOLD := 320.0

@export var max_hp: float = 640.0
@export var player_path: NodePath

var boss_name: String = ""
var hp: float = 640.0
var phase: int = 1
var is_defeated: bool = false
var cinematic_paused: bool = false

var _pattern_index: int = 0
var _pattern_timer: float = 1.4
var _phase_stagger_timer: float = 0.0
var _telegraph_kind: String = ""  # "sweep", "double_sweep", "pendulum", "dual_pendulum", "second", "ring"
var _telegraph_timer: float = 0.0
var _telegraph_duration: float = 0.80
var _pendulum_xs: Array[float] = []
var _aim_dir: Vector2 = Vector2.LEFT

var _hit_flash: float = 0.0
var _anim_time: float = 0.0
var _ripples: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _boss_sprite: Sprite2D = null
var _hands_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()


func _ready() -> void:
	var ch2 := GameState.get_chapter(2)
	boss_name = str(ch2.get("boss_name", "쉬어도 남는 피로"))
	hp = max_hp
	phase = 1
	_boss_sprite = Sprite2D.new()
	_boss_sprite.name = "GothicBossSprite"
	_boss_sprite.texture = load("res://assets/sprites/bosses_gothic/clock_boss_body.png") as Texture2D
	_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boss_sprite.z_index = 4
	GothicEnemyVisual.apply_white_flash_shader(_boss_sprite)
	add_child(_boss_sprite)

	var mirror := Sprite2D.new()
	mirror.name = "BossMirrorSprite"
	mirror.texture = _boss_sprite.texture
	mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mirror.position = Vector2(0.0, 178.0)
	mirror.scale = Vector2(1.0, -0.65)
	mirror.modulate = Color(0.62, 0.72, 0.78, 0.30)
	mirror.z_index = -2
	mirror.z_as_relative = false
	_boss_sprite.add_child(mirror)

	_hands_sprite = Sprite2D.new()
	_hands_sprite.name = "ClockHandsSprite"
	_hands_sprite.texture = load("res://assets/sprites/bosses_gothic/clock_hands.png") as Texture2D
	_hands_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hands_sprite.position = Vector2(0.0, -34.0)
	_hands_sprite.z_index = 5
	GothicEnemyVisual.apply_white_flash_shader(_hands_sprite)
	add_child(_hands_sprite)

	GameState.boss_phase_changed.emit(1)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_juice.step(delta)
	_update_vfx(delta)

	if _boss_sprite:
		_boss_sprite.visible = not is_defeated
		_boss_sprite.scale = _juice.current_scale
		_boss_sprite.rotation = _juice.current_rot
		_boss_sprite.position = Vector2(_juice.get_recoil_px(), _juice.sample_float_bob(_anim_time, 2.0, 3.0))
		GothicEnemyVisual.set_flash_amount(_boss_sprite, 1.0 if _hit_flash > 0.0 else 0.0)
		_boss_sprite.modulate = Color(1.0, 0.88, 0.72, 1.0) if (phase >= 2 and _hit_flash <= 0.0) else Color.WHITE
	if _hands_sprite:
		_hands_sprite.visible = not is_defeated
		GothicEnemyVisual.set_flash_amount(_hands_sprite, 1.0 if _hit_flash > 0.0 else 0.0)
		_hands_sprite.rotation += delta * (-1.8 if phase >= 2 else 0.75)

	if is_defeated or cinematic_paused:
		queue_redraw()
		return

	if _phase_stagger_timer > 0.0:
		_phase_stagger_timer -= delta
		queue_redraw()
		return

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_execute_telegraphed_attack()
	else:
		_pattern_timer -= delta
		if _pattern_timer <= 0.0:
			_run_next_pattern()

	queue_redraw()


func _run_next_pattern() -> void:
	var p := _pattern_index % 3
	_pattern_index += 1
	var player := _get_player()
	var px := player.global_position.x if player else 420.0

	if phase == 1:
		match p:
			0:
				_telegraph_kind = "sweep"
				_telegraph_duration = 0.80
				_telegraph_timer = _telegraph_duration
				_pattern_timer = 1.9
			1:
				_telegraph_kind = "pendulum"
				_telegraph_duration = 0.75
				_telegraph_timer = _telegraph_duration
				_pendulum_xs = [clampf(px, 160.0, 860.0)]
				_pattern_timer = 1.85
			2:
				_telegraph_kind = "second"
				_telegraph_duration = 0.65
				_telegraph_timer = _telegraph_duration
				_aim_dir = _compute_aim_dir()
				_pattern_timer = 1.8
	else:
		match p:
			0:
				_telegraph_kind = "double_sweep"
				_telegraph_duration = 0.80
				_telegraph_timer = _telegraph_duration
				_pattern_timer = 1.8
			1:
				_telegraph_kind = "dual_pendulum"
				_telegraph_duration = 0.75
				_telegraph_timer = _telegraph_duration
				var x1 := clampf(px, 180.0, 820.0)
				var x2 := clampf(x1 + (240.0 if x1 < 500.0 else -240.0), 140.0, 880.0)
				_pendulum_xs = [x1, x2]
				_pattern_timer = 1.9
			2:
				_telegraph_kind = "ring"
				_telegraph_duration = 0.75
				_telegraph_timer = _telegraph_duration
				_pattern_timer = 1.95


func _execute_telegraphed_attack() -> void:
	var amber := Color("F5A64A")
	var ice := Color("64B5F6")
	match _telegraph_kind:
		"sweep":
			for i in range(8):
				var ang := PI + lerpf(-0.65, 0.65, float(i) / 7.0)
				BulletPool.spawn(global_position + Vector2(-40, -10), Vector2.from_angle(ang) * 300.0, 1.0, 8.0, amber, false)
		"double_sweep":
			for i in range(8):
				var ang := PI + lerpf(-0.72, 0.72, float(i) / 7.0)
				BulletPool.spawn(global_position + Vector2(-40, -25), Vector2.from_angle(ang) * 300.0, 1.0, 8.0, amber, false)
				BulletPool.spawn(global_position + Vector2(-40, 25), Vector2.from_angle(ang + 0.08) * 320.0, 1.0, 7.5, ice, false)
		"pendulum", "dual_pendulum":
			HitFeel.trigger_shake(6.0, 0.18)
			for tx in _pendulum_xs:
				for dir_x in [-1.0, 1.0]:
					BulletPool.spawn(Vector2(tx, 562.0), Vector2(dir_x * 320.0, 0.0), 1.0, 8.0, amber, false)
					BulletPool.spawn(Vector2(tx, 540.0), Vector2(dir_x * 260.0, -70.0), 1.0, 7.0, ice, false)
		"second":
			for i in range(-1, 2):
				var dir := _aim_dir.rotated(float(i) * 0.14)
				BulletPool.spawn(global_position + Vector2(-50, -10), dir * 360.0, 1.0, 7.5, amber, false)
		"ring":
			var player := _get_player()
			var center := player.global_position if player else Vector2(420.0, 520.0)
			for i in range(10):
				var ang := float(i) * (TAU / 10.0)
				var spawn_pos := center + Vector2.from_angle(ang) * 260.0
				var vel := (center - spawn_pos).normalized() * 250.0
				BulletPool.spawn(spawn_pos, vel, 1.0, 7.5, ice if i % 2 == 0 else amber, false, 2.2)
	_telegraph_kind = ""
	_pendulum_xs.clear()


func _compute_aim_dir() -> Vector2:
	var player := _get_player()
	var target := player.global_position if player else Vector2(280.0, 520.0)
	var d := (target - (global_position + Vector2(-50, -10))).normalized()
	return d if d != Vector2.ZERO else Vector2.LEFT


func _get_player() -> Node2D:
	return get_node_or_null(player_path) as Node2D


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_defeated:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.09
	_juice.trigger_recoil(2.0, 18.0)
	_spawn_hit_vfx(is_heavy)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)
	if is_heavy:
		HitFeel.trigger_shake(5.0, 0.12)
		HitFeel.trigger_hitstop(70, 180)
	if phase == 1 and hp > 0.0 and hp <= PHASE2_HP_THRESHOLD:
		_enter_phase_2()
	if hp <= 0.0:
		_on_defeated()


func _enter_phase_2() -> void:
	phase = 2
	_phase_stagger_timer = 0.50
	_telegraph_timer = 0.0
	_telegraph_kind = ""
	_pattern_index = 0
	_pattern_timer = 0.40
	HitFeel.trigger_shake(7.0, 0.25)
	HitFeel.trigger_vibration(0.4, 0.7, 0.14)
	_spawn_ripple(Vector2.ZERO, 190.0)
	_spawn_ripple(Vector2.ZERO, 120.0)
	GameState.boss_phase_changed.emit(2)
	phase_changed.emit(2)


func _on_defeated() -> void:
	is_defeated = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	BulletPool.clear_active()
	HitFeel.trigger_boss_defeat()
	GameState.mark_boss_defeated("ch_02_clock")
	GameState.boss_stats_changed.emit(boss_name, 0.0, max_hp, false)
	for i in range(28):
		_spawn_shard(Vector2(randf_range(-60, 60), randf_range(-80, 80)), 260.0)
	_spawn_ripple(Vector2.ZERO, 240.0)
	_spawn_ripple(Vector2.ZERO, 160.0)
	boss_defeated.emit(global_position)


func _spawn_hit_vfx(is_heavy: bool) -> void:
	for i in range(10 if is_heavy else 5):
		_spawn_shard(Vector2(-40, randf_range(-40, 40)), 210.0 if is_heavy else 150.0)
	_spawn_ripple(Vector2(-40, 0), 110.0 if is_heavy else 70.0)


func _spawn_ripple(local_pos: Vector2, max_r: float) -> void:
	if _ripples.size() >= 16:
		_ripples.pop_front()
	_ripples.append({"pos": local_pos, "r": 10.0, "max_r": max_r, "life": 0.36, "max_life": 0.36})


func _spawn_shard(local_pos: Vector2, speed: float) -> void:
	if _shards.size() >= 64:
		_shards.pop_front()
	var a := randf_range(0.0, TAU)
	_shards.append({
		"pos": local_pos,
		"vel": Vector2.from_angle(a) * randf_range(speed * 0.45, speed),
		"life": 0.28,
		"max_life": 0.28,
		"len": randf_range(10.0, 22.0),
	})


func _update_vfx(delta: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		var rp := _ripples[i]
		rp["life"] -= delta
		rp["r"] = lerpf(10.0, rp["max_r"], 1.0 - maxf(0.0, rp["life"] / rp["max_life"]))
		if rp["life"] <= 0.0:
			_ripples.remove_at(i)
	for i in range(_shards.size() - 1, -1, -1):
		var sh := _shards[i]
		sh["life"] -= delta
		sh["pos"] += sh["vel"] * delta
		sh["vel"] *= 0.90
		if sh["life"] <= 0.0:
			_shards.remove_at(i)


func _draw() -> void:
	if _telegraph_timer > 0.0 and not is_defeated:
		var p := 1.0 - (_telegraph_timer / maxf(0.01, _telegraph_duration))
		if _telegraph_kind == "pendulum" or _telegraph_kind == "dual_pendulum":
			for tx in _pendulum_xs:
				var lx := tx - global_position.x
				draw_rect(Rect2(lx - 55.0, -450.0, 110.0, 585.0 - global_position.y + 450.0), Color(0.961, 0.651, 0.290, 0.14 + 0.30 * p))
				draw_line(Vector2(lx - 55.0, -450.0), Vector2(lx - 55.0, 130.0), Color(1.0, 0.941, 0.831, 0.85), 2.0, true)
				draw_line(Vector2(lx + 55.0, -450.0), Vector2(lx + 55.0, 130.0), Color(1.0, 0.941, 0.831, 0.85), 2.0, true)
		elif _telegraph_kind == "second":
			draw_line(Vector2(-50, -10), Vector2(-50, -10) + _aim_dir * 960.0, Color(0.961, 0.651, 0.290, 0.35 + 0.50 * p), 3.0, true)
		else:
			draw_arc(Vector2.ZERO, lerpf(110.0, 160.0, p), PI - 0.8, PI + 0.8, 24, Color(0.961, 0.651, 0.290, 0.25 + 0.55 * p), 6.0, true)

	if not is_defeated and (_boss_sprite == null or _boss_sprite.texture == null):
		var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color("060A10")
		var swing_amp := deg_to_rad(18.0 if phase == 2 else 6.0)
		var pend_angle := sin(_anim_time * (4.2 if phase == 2 else 1.8)) * swing_amp
		var pend_tip := Vector2(sin(pend_angle) * 112.0, 96.0)
		draw_line(Vector2.ZERO, pend_tip, body_col, 6.0, true)
		draw_circle(pend_tip, 18.0, body_col)
		draw_arc(pend_tip, 18.0, 0.0, TAU, 20, Color("F5A64A"), 2.0, true)

		# Cracked stopped clock disc (radius 90px)
		draw_circle(Vector2.ZERO, 90.0, body_col)
		draw_arc(Vector2.ZERO, 90.0, PI * 0.5, PI * 1.5, 24, Color("8CC8F5"), 2.8, true)
		draw_arc(Vector2.ZERO, 90.0, -PI * 0.5, PI * 0.5, 24, Color("F5A64A"), 3.6 if phase == 2 else 2.5, true)
		# Frozen clock hands (11:55)
		draw_line(Vector2.ZERO, Vector2(-18, -56), Color("8CC8F5"), 4.0, true)
		draw_line(Vector2.ZERO, Vector2(-42, -32), Color("F5A64A"), 3.0, true)
		draw_circle(Vector2.ZERO, 7.0, Color.WHITE)

	for rp in _ripples:
		var a := clampf(rp["life"] / rp["max_life"], 0.0, 1.0)
		draw_arc(rp["pos"], rp["r"], 0.0, TAU, 32, Color(0.549, 0.784, 0.961, 0.75 * a), 2.2, true)
	for sh in _shards:
		var a := clampf(sh["life"] / sh["max_life"], 0.0, 1.0)
		var d: Vector2 = sh["vel"].normalized()
		draw_line(sh["pos"], sh["pos"] - d * sh["len"] * a, Color(0.961, 0.651, 0.290, 0.95 * a), 3.0 * a, true)
