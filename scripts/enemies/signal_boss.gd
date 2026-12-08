extends StaticBody2D

## Chapter 3 Boss ("아직 이름 없는 신호") — 2-Phase Neon Signal Boss.
## Total HP 760 (Phase 2 <= 380). All projectiles use BulletPool.spawn.

signal phase_changed(new_phase: int)
signal boss_defeated(defeat_position: Vector2)
signal boss_attack_fired(kind: String)

const PHASE2_HP_THRESHOLD := 380.0

@export var max_hp: float = 760.0
@export var player_path: NodePath

var boss_name: String = ""
var hp: float = 760.0
var phase: int = 1
var is_defeated: bool = false
var cinematic_paused: bool = false

var _pattern_index: int = 0
var _pattern_timer: float = 1.4
var _phase_stagger_timer: float = 0.0
var _followup_ring_timer: float = 0.0
var _telegraph_kind: String = ""  # "ring", "cross_ring", "ecg", "dual_ecg", "track", "teleport"
var _telegraph_timer: float = 0.0
var _telegraph_duration: float = 0.80
var _teleport_target_x: float = 1040.0
var _aim_dir: Vector2 = Vector2.LEFT

var _hit_flash: float = 0.0
var _anim_time: float = 0.0
var _ripples: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _boss_sprite: Sprite2D = null
var _rings_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()


func _ready() -> void:
	var ch3 := GameState.get_chapter(3)
	boss_name = str(ch3.get("boss_name", "아직 이름 없는 신호"))
	hp = max_hp
	phase = 1
	_boss_sprite = Sprite2D.new()
	_boss_sprite.name = "GothicBossSprite"
	_boss_sprite.texture = load("res://assets/sprites/bosses_gothic/signal_boss_body.png") as Texture2D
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
	mirror.modulate = Color(0.64, 0.62, 0.76, 0.30)
	mirror.z_index = -2
	mirror.z_as_relative = false
	_boss_sprite.add_child(mirror)

	_rings_sprite = Sprite2D.new()
	_rings_sprite.name = "SignalRingsSprite"
	_rings_sprite.texture = load("res://assets/sprites/bosses_gothic/signal_rings.png") as Texture2D
	_rings_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rings_sprite.position = Vector2(0.0, -68.0)
	_rings_sprite.z_index = 3
	GothicEnemyVisual.apply_white_flash_shader(_rings_sprite)
	add_child(_rings_sprite)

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
		_boss_sprite.position = Vector2(_juice.get_recoil_px(), _juice.sample_float_bob(_anim_time, 3.0, 2.6))
		GothicEnemyVisual.set_flash_amount(_boss_sprite, 1.0 if _hit_flash > 0.0 else 0.0)
		_boss_sprite.modulate = Color(1.0, 0.80, 0.90, 1.0) if (phase >= 2 and _hit_flash <= 0.0) else Color.WHITE
	if _rings_sprite:
		_rings_sprite.visible = not is_defeated
		GothicEnemyVisual.set_flash_amount(_rings_sprite, 1.0 if _hit_flash > 0.0 else 0.0)
		_rings_sprite.rotation += delta * (1.4 if phase >= 2 else 0.5)
		var pulse := 1.0 + sin(_anim_time * 4.0) * 0.06
		_rings_sprite.scale = Vector2(pulse, pulse)

	if is_defeated or cinematic_paused:
		queue_redraw()
		return

	if _phase_stagger_timer > 0.0:
		_phase_stagger_timer -= delta
		queue_redraw()
		return

	if _followup_ring_timer > 0.0:
		_followup_ring_timer -= delta
		if _followup_ring_timer <= 0.0:
			_spawn_ring(10, 290.0, Color("4DF4FF"), 0.16)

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

	if phase == 1:
		match p:
			0:
				_telegraph_kind = "ring"
				_telegraph_duration = 0.80
				_telegraph_timer = _telegraph_duration
				_pattern_timer = 1.9
			1:
				_telegraph_kind = "ecg"
				_telegraph_duration = 0.85
				_telegraph_timer = _telegraph_duration
				_pattern_timer = 1.85
			2:
				_telegraph_kind = "track"
				_telegraph_duration = 0.65
				_telegraph_timer = _telegraph_duration
				_aim_dir = _compute_aim_dir()
				_pattern_timer = 1.8
	else:
		match p:
			0:
				_telegraph_kind = "cross_ring"
				_telegraph_duration = 0.75
				_telegraph_timer = _telegraph_duration
				_pattern_timer = 1.85
			1:
				_telegraph_kind = "dual_ecg"
				_telegraph_duration = 0.85
				_telegraph_timer = _telegraph_duration
				_pattern_timer = 1.9
			2:
				_telegraph_kind = "teleport"
				_telegraph_duration = 0.70
				_telegraph_timer = _telegraph_duration
				_teleport_target_x = 240.0 if global_position.x > 640.0 else 1040.0
				_pattern_timer = 1.65


func _execute_telegraphed_attack() -> void:
	boss_attack_fired.emit(_telegraph_kind)
	var magenta := Color("FF2E97")
	var cyan := Color("4DF4FF")
	match _telegraph_kind:
		"ring":
			_spawn_ring(10, 290.0, magenta, 0.0)
			_followup_ring_timer = 0.42
		"cross_ring":
			_spawn_ring(10, 290.0, magenta, 0.0)
			_followup_ring_timer = 0.36
		"ecg":
			HitFeel.trigger_shake(7.0, 0.20)
			var dir_x := -1.0 if global_position.x >= 640.0 else 1.0
			for i in range(6):
				var y := 478.0 + float(i % 3) * 34.0
				BulletPool.spawn(Vector2(global_position.x + dir_x * (45.0 + float(i) * 24.0), y), Vector2(dir_x * 420.0, 0.0), 1.0, 8.0, magenta if i % 2 == 0 else cyan, false)
		"dual_ecg":
			HitFeel.trigger_shake(8.0, 0.22)
			var dir_x := -1.0 if global_position.x >= 640.0 else 1.0
			for y_base in [375.0, 520.0]:
				for i in range(5):
					BulletPool.spawn(Vector2(global_position.x + dir_x * (40.0 + float(i) * 28.0), y_base + randf_range(-10.0, 10.0)), Vector2(dir_x * 430.0, 0.0), 1.0, 8.0, magenta if y_base > 450.0 else cyan, false)
		"track":
			for i in range(4):
				var off := lerpf(-0.21, 0.21, float(i) / 3.0)
				BulletPool.spawn(global_position + Vector2(0, -40), _aim_dir.rotated(off) * 370.0, 1.0, 7.5, magenta if i % 2 == 0 else cyan, false)
		"teleport":
			_spawn_ripple(Vector2.ZERO, 120.0)
			global_position.x = _teleport_target_x
			_spawn_ripple(Vector2.ZERO, 140.0)
			_spawn_ring(8, 280.0, cyan, 0.0)
	_telegraph_kind = ""


func _spawn_ring(count: int, speed: float, rim: Color, angle_offset: float) -> void:
	for i in range(count):
		var a := float(i) * (TAU / float(count)) + angle_offset
		BulletPool.spawn(global_position + Vector2(0, -40), Vector2.from_angle(a) * speed, 1.0, 7.5, rim, false)


func _compute_aim_dir() -> Vector2:
	var player := _get_player()
	var target := player.global_position if player else Vector2(300.0, 520.0)
	var d := (target - (global_position + Vector2(0, -40))).normalized()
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
	_followup_ring_timer = 0.0
	_pattern_index = 0
	_pattern_timer = 0.40
	HitFeel.trigger_shake(7.5, 0.26)
	HitFeel.trigger_vibration(0.45, 0.8, 0.15)
	_spawn_ripple(Vector2(0, -30), 210.0)
	_spawn_ripple(Vector2(0, -30), 130.0)
	GameState.boss_phase_changed.emit(2)
	phase_changed.emit(2)


func _on_defeated() -> void:
	is_defeated = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	_followup_ring_timer = 0.0
	BulletPool.clear_active()
	HitFeel.trigger_boss_defeat()
	GameState.mark_boss_defeated("ch_03_signal")
	GameState.boss_stats_changed.emit(boss_name, 0.0, max_hp, false)
	for i in range(28):
		_spawn_shard(Vector2(randf_range(-60, 60), randf_range(-100, 90)), 270.0)
	_spawn_ripple(Vector2.ZERO, 250.0)
	_spawn_ripple(Vector2.ZERO, 170.0)
	boss_defeated.emit(global_position)


func _spawn_hit_vfx(is_heavy: bool) -> void:
	for i in range(10 if is_heavy else 5):
		_spawn_shard(Vector2(0, randf_range(-50, 40)), 210.0 if is_heavy else 150.0)
	_spawn_ripple(Vector2(0, -20), 110.0 if is_heavy else 70.0)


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
		if _telegraph_kind == "ecg" or _telegraph_kind == "dual_ecg":
			var ys: Array[float] = [468.0] if _telegraph_kind == "ecg" else [350.0, 485.0]
			for ty in ys:
				var ly := ty - global_position.y
				draw_rect(Rect2(-1200.0, ly, 2400.0, 96.0), Color(1.0, 0.180, 0.592, 0.12 + 0.32 * p))
				draw_line(Vector2(-1200.0, ly), Vector2(1200.0, ly), Color(1.0, 0.878, 0.949, 0.90), 2.0, true)
		elif _telegraph_kind == "track":
			draw_line(Vector2(0, -40), Vector2(0, -40) + _aim_dir * 980.0, Color(1.0, 0.180, 0.592, 0.35 + 0.55 * p), 3.0, true)
		elif _telegraph_kind == "teleport":
			var lx := _teleport_target_x - global_position.x
			draw_rect(Rect2(lx - 44.0, -240.0, 88.0, 360.0), Color(0.302, 0.957, 1.0, 0.14 + 0.34 * p))
		else:
			draw_arc(Vector2(0, -40), lerpf(110.0, 44.0, p), 0.0, TAU, 32, Color(1.0, 0.180, 0.592, 0.30 + 0.60 * p), 4.0, true)

	if not is_defeated and (_boss_sprite == null or _boss_sprite.texture == null):
		var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color("080712")
		var pulse := 1.0 + sin(_anim_time * (10.0 if phase == 2 else 5.0)) * 0.08
		# Concentric signal rings above head (3 rings in P1, 4 in P2)
		var ring_count := 4 if phase == 2 else 3
		for i in range(ring_count):
			var r := (44.0 + float(i) * 24.0) * pulse
			var col := Color("FF2E97") if i % 2 == 1 else Color("C882FF")
			draw_arc(Vector2(0, -76), r, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.72), 2.4, true)

		# Monumental cloaked figure silhouette (168x248px)
		var cloak := PackedVector2Array([
			Vector2(-74, 118),
			Vector2(-52, -40),
			Vector2(-28, -96),
			Vector2(0, -116),
			Vector2(28, -96),
			Vector2(52, -40),
			Vector2(74, 118),
		])
		draw_colored_polygon(cloak, body_col)
		draw_polyline(cloak, Color("FF2E97"), 3.2 if phase == 2 else 2.2, true)
		# Inner magenta waveform contour
		var contour := PackedVector2Array([Vector2(-32, -20), Vector2(-12, -48), Vector2(8, 12), Vector2(30, -24)])
		draw_polyline(contour, Color(1.0, 0.180, 0.592, 0.85), 2.2, true)

	for rp in _ripples:
		var a := clampf(rp["life"] / rp["max_life"], 0.0, 1.0)
		draw_arc(rp["pos"], rp["r"], 0.0, TAU, 32, Color(1.0, 0.180, 0.592, 0.78 * a), 2.2, true)
	for sh in _shards:
		var a := clampf(sh["life"] / sh["max_life"], 0.0, 1.0)
		var d: Vector2 = sh["vel"].normalized()
		draw_line(sh["pos"], sh["pos"] - d * sh["len"] * a, Color(0.612, 0.969, 1.0, 0.95 * a), 3.0 * a, true)
