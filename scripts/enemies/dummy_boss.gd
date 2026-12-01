extends StaticBody2D

## Chapter 1 Prototype Boss ("끝없이 밀려오는 물결") — Phase 1 Graybox.
## Giant silhouette wave with 3 bullet-hell patterns, 0.8s translucent light-beam telegraph,
## luminous shard + water ripple hit feedback, and slow-mo defeat.

const BULLET_SCENE := preload("res://scenes/combat/Bullet.tscn")

@export var boss_name: String = "끝없이 밀려오는 물결"
@export var max_hp: float = 420.0
@export var player_path: NodePath

var hp: float = 420.0
var is_defeated: bool = false

var _pattern_index: int = 0
var _pattern_timer: float = 1.6
var _telegraph_timer: float = 0.0
var _telegraph_duration: float = 0.8
var _telegraph_y: float = 0.0
var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0

# Pooled impact visuals (ripple rings + luminous shards)
var _ripples: Array[Dictionary] = []
var _shards: Array[Dictionary] = []


func _ready() -> void:
	hp = max_hp
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_update_vfx(delta)

	if is_defeated:
		queue_redraw()
		return

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_fire_lane_surge(_telegraph_y)
	else:
		_pattern_timer -= delta
		if _pattern_timer <= 0.0:
			_run_next_pattern()

	queue_redraw()


func _run_next_pattern() -> void:
	var p := _pattern_index % 3
	_pattern_index += 1

	match p:
		0:
			_fire_fan_spread()
			_pattern_timer = 1.85
		1:
			# 0.8s translucent light-beam telegraph before lane surge (within 0.6~1.0s rule)
			_telegraph_duration = 0.8
			_telegraph_timer = _telegraph_duration
			var player := get_node_or_null(player_path) as Node2D
			_telegraph_y = player.global_position.y if player else global_position.y + 40.0
			_pattern_timer = 1.7
		2:
			_fire_aimed_volley()
			_pattern_timer = 1.9


func _fire_fan_spread() -> void:
	var count := 7
	var base_angle := PI
	for i in range(count):
		var offset := lerpf(-0.52, 0.52, float(i) / float(count - 1))
		var dir := Vector2.from_angle(base_angle + offset)
		_spawn_enemy_bullet(global_position + Vector2(-70.0, -30.0), dir * 290.0, Color(0.98, 0.44, 0.40, 1.0))


func _fire_lane_surge(target_y: float) -> void:
	HitFeel.trigger_shake(8.5, 0.24)
	HitFeel.trigger_hitstop(45, 140)
	HitFeel.trigger_vibration(0.45, 0.8, 0.12)
	for i in range(6):
		var spawn_pos := Vector2(global_position.x - 50.0 - i * 28.0, target_y + randf_range(-18.0, 18.0))
		_spawn_enemy_bullet(spawn_pos, Vector2(-460.0, 0.0), Color(0.45, 0.94, 0.96, 1.0))


func _fire_aimed_volley() -> void:
	var player := get_node_or_null(player_path) as Node2D
	var target_pos := player.global_position if player else Vector2(260.0, 520.0)
	var base_dir := (target_pos - (global_position + Vector2(-60.0, -20.0))).normalized()
	for i in range(-1, 2):
		var dir := base_dir.rotated(i * 0.16)
		_spawn_enemy_bullet(global_position + Vector2(-60.0, -20.0), dir * 350.0, Color(0.98, 0.44, 0.40, 1.0))


func _spawn_enemy_bullet(pos: Vector2, vel: Vector2, rim_color: Color) -> void:
	var b := BULLET_SCENE.instantiate()
	b.setup(pos, vel, 1.0, 8.0, rim_color, false)
	get_tree().current_scene.add_child(b)


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_defeated:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash_timer = 0.09
	_spawn_hit_vfx(is_heavy)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)

	if is_heavy:
		HitFeel.trigger_shake(5.0, 0.12)
		HitFeel.trigger_hitstop(70, 180)
		HitFeel.trigger_vibration(0.25, 0.35, 0.05)

	if hp <= 0.0:
		_on_defeated()


func _on_defeated() -> void:
	is_defeated = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	HitFeel.trigger_boss_defeat()
	GameState.boss_stats_changed.emit(boss_name, 0.0, max_hp, false)
	GameState.state_banner_changed.emit("끝없이 밀려오는 물결을 건넜습니다", "기억 능력 「물결 대시」 확인 · R 키로 재도전", true)
	for i in range(28):
		_spawn_shard(Vector2(randf_range(-60, 40), randf_range(-90, 80)), 260.0)
	_spawn_ripple(Vector2(-20, 0), 220.0)
	_spawn_ripple(Vector2(-20, 0), 150.0)


func _spawn_hit_vfx(is_heavy: bool) -> void:
	var count := 10 if is_heavy else 5
	for i in range(count):
		_spawn_shard(Vector2(-45, randf_range(-35, 35)), 210.0 if is_heavy else 150.0)
	_spawn_ripple(Vector2(-45, 0), 110.0 if is_heavy else 70.0)


func _spawn_ripple(local_pos: Vector2, max_r: float) -> void:
	if _ripples.size() >= 16:
		_ripples.pop_front()
	_ripples.append({"pos": local_pos, "r": 10.0, "max_r": max_r, "life": 0.36, "max_life": 0.36})


func _spawn_shard(local_pos: Vector2, speed: float) -> void:
	if _shards.size() >= 64:
		_shards.pop_front()
	var angle := randf_range(0.0, TAU)
	_shards.append({
		"pos": local_pos,
		"vel": Vector2.from_angle(angle) * randf_range(speed * 0.45, speed),
		"life": 0.28,
		"max_life": 0.28,
		"len": randf_range(10.0, 22.0),
	})


func _update_vfx(delta: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		var rp := _ripples[i]
		rp["life"] -= delta
		var p := 1.0 - maxf(0.0, rp["life"] / rp["max_life"])
		rp["r"] = lerpf(10.0, rp["max_r"], p)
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
	# 0.8s translucent light-beam danger telegraph across the lane
	if _telegraph_timer > 0.0 and not is_defeated:
		var p := 1.0 - (_telegraph_timer / _telegraph_duration)
		var local_y := _telegraph_y - global_position.y
		var band_h := lerpf(56.0, 26.0, p)
		var beam_color := Color(0.55, 0.96, 0.98, 0.12 + 0.28 * p)
		draw_rect(Rect2(-1180.0, local_y - band_h * 0.5, 1150.0, band_h), beam_color)
		draw_line(Vector2(-1180.0, local_y - band_h * 0.5), Vector2(-30.0, local_y - band_h * 0.5), Color(0.75, 0.99, 1.0, 0.85), 2.0, true)
		draw_line(Vector2(-1180.0, local_y + band_h * 0.5), Vector2(-30.0, local_y + band_h * 0.5), Color(0.75, 0.99, 1.0, 0.85), 2.0, true)

	# Giant monumental wave silhouette
	if not is_defeated:
		var sway := sin(_anim_time * 2.2) * 8.0
		var body_col := Color(0.88, 0.98, 1.0, 1.0) if _hit_flash_timer > 0.0 else Color(0.03, 0.05, 0.08, 0.96)
		var wave_pts := PackedVector2Array([
			Vector2(-115, 130),
			Vector2(-60 + sway * 0.5, 55),
			Vector2(-45 + sway, -30),
			Vector2(-95 + sway, -110),
			Vector2(-35 + sway, -155),
			Vector2(55, -140),
			Vector2(115, -50),
			Vector2(120, 130),
		])
		draw_colored_polygon(wave_pts, body_col)
		# Luminous cyan-white crest outline
		var rim := PackedVector2Array([
			wave_pts[0], wave_pts[1], wave_pts[2], wave_pts[3], wave_pts[4], wave_pts[5]
		])
		draw_polyline(rim, Color(0.68, 0.96, 0.98, 0.9), 3.0, true)

	# Concentric water ripple rings
	for rp in _ripples:
		var a := clampf(rp["life"] / rp["max_life"], 0.0, 1.0)
		draw_arc(rp["pos"], rp["r"], 0.0, TAU, 36, Color(0.75, 0.98, 1.0, 0.72 * a), 2.2, true)

	# Luminous hit shards
	for sh in _shards:
		var a := clampf(sh["life"] / sh["max_life"], 0.0, 1.0)
		var dir: Vector2 = sh["vel"].normalized()
		var p0: Vector2 = sh["pos"]
		var p1: Vector2 = p0 - dir * sh["len"] * a
		draw_line(p0, p1, Color(0.95, 0.99, 1.0, 0.95 * a), 3.0 * a, true)
