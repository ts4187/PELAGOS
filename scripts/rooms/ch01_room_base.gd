extends Node2D

## Base controller for all Chapter 1 & Preview rooms.
## Handles WorldEnvironment 2D Glow, multi-layer parallax backdrop (P2-2),
## actor-capturing BackBufferCopy WaterReflection (P2-1), unified modal pause (P1-1/P1-2),
## Memory/Settings/Bench/Map overlays, room exits, and boss room lock/unlock.

const MEMORY_OVERLAY_SCENE := preload("res://scenes/ui/MemoryOverlay.tscn")
const SETTINGS_OVERLAY_SCENE := preload("res://scenes/ui/SettingsOverlay.tscn")
const BENCH_OVERLAY_SCENE := preload("res://scenes/ui/BenchOverlay.tscn")
const MAP_OVERLAY_SCENE := preload("res://scenes/ui/MapOverlay.tscn")
const FRAGMENT_SCENE := preload("res://scenes/objects/MemoryFragment.tscn")
const WATER_SHADER := preload("res://scripts/rooms/water_reflection.gdshader")

@export var room_id: String = "ch01_01"
@export var chapter_number: int = 1
@export var room_width: int = 1280
@export var sky_top_color: Color = Color(0.224, 0.373, 0.408, 1.0)
@export var sky_mid_color: Color = Color(0.337, 0.498, 0.522, 1.0)
@export var sky_horizon_color: Color = Color(0.592, 0.769, 0.757, 1.0)
@export var god_ray_count: int = 3
@export var god_ray_alpha: float = 0.20
@export var is_boss_room: bool = false
@export var show_chapter_intro: bool = false
@export var left_target_room: String = ""
@export var left_target_spawn: String = "FromRight"
@export var right_target_room: String = ""
@export var right_target_spawn: String = "FromLeft"

var _world_env: WorldEnvironment
var _parallax_bg: ParallaxBackground
var _memory_overlay: CanvasLayer
var _settings_overlay: CanvasLayer
var _bench_overlay: CanvasLayer
var _map_overlay: CanvasLayer
var _hud: CanvasLayer
var _bench_prompt: Label
var _near_bench: bool = false
var _bench_prompt_alpha: float = 0.0
var _respawn_timer: float = 0.0
var _barrier_active: bool = false
var _right_exit_locked: bool = false

@onready var camera: Camera2D = $Camera2D
@onready var player: CharacterBody2D = $Player


func _ready() -> void:
	get_tree().paused = false
	BulletPool.clear_active()
	HitFeel.reset_effects()
	if is_instance_valid(ChapterTheme):
		ChapterTheme.set_current_chapter(chapter_number)
	GameState.current_room_id = room_id
	GameState.mark_room_visited(room_id)

	_setup_world_environment()
	_setup_parallax_layers()
	_setup_water_reflection()
	_setup_overlays()
	_place_player_at_spawn()
	_setup_camera()
	_connect_room_triggers()
	_setup_boss_room_if_needed()

	player.player_died.connect(_on_player_died)
	player.bench_interact_requested.connect(_on_bench_interact_requested)

	if show_chapter_intro and not GameState.chapter_intro_shown:
		GameState.chapter_intro_shown = true
		var ch1 := GameState.get_chapter(1)
		if not ch1.is_empty():
			GameState.chapter_intro_requested.emit(str(ch1.get("title", "")), str(ch1.get("beat", "")))


func _setup_world_environment() -> void:
	var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = float(pal.get("glow_intensity", 0.65))
	env.glow_strength = 0.95
	env.glow_bloom = 0.10
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = float(pal.get("glow_hdr_threshold", 0.92))
	env.glow_hdr_scale = 1.6
	env.glow_hdr_luminance_cap = 3.0
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.8)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.45)
	env.set_glow_level(4, 0.15)
	env.set_glow_level(5, 0.0)
	env.set_glow_level(6, 0.0)
	_world_env.environment = env
	add_child(_world_env)


func _setup_parallax_layers() -> void:
	# Multi-layer ParallaxBackground (P2-2): FarArchWindows(0.15), SunGodRays(0.22), MidPoolStructure(0.45), WaterMist(0.65)
	_parallax_bg = ParallaxBackground.new()
	_parallax_bg.name = "ParallaxBackground"
	_parallax_bg.layer = -10
	add_child(_parallax_bg)

	var layer_specs: Array[Dictionary] = [
		{"name": "FarArchWindows", "scale": Vector2(0.15, 0.05), "kind": "windows"},
		{"name": "SunGodRays", "scale": Vector2(0.22, 0.08), "kind": "rays"},
		{"name": "MidPoolStructure", "scale": Vector2(0.45, 0.15), "kind": "mid"},
		{"name": "WaterMist", "scale": Vector2(0.65, 0.20), "kind": "mist"},
	]
	for spec in layer_specs:
		var pl := ParallaxLayer.new()
		pl.name = str(spec["name"])
		pl.motion_scale = spec["scale"]
		var draw_node := Node2D.new()
		draw_node.name = "Visual"
		var kind: String = str(spec["kind"])
		draw_node.draw.connect(_draw_parallax_kind.bind(draw_node, kind))
		pl.add_child(draw_node)
		_parallax_bg.add_child(pl)
		draw_node.queue_redraw()


func _draw_parallax_kind(node: Node2D, kind: String) -> void:
	var w := float(room_width)
	var step := w / float(maxi(1, god_ray_count + 1))
	match kind:
		"windows":
			if chapter_number == 3:
				# 3 Hospital windows (164x258px at x = 300 / 640 / 980, y = 136)
				for wx in [218.0, 558.0, 898.0]:
					node.draw_rect(Rect2(wx, 136.0, 164.0, 258.0), Color(0.427, 0.443, 0.580, 0.36))
					node.draw_rect(Rect2(wx + 80.0, 136.0, 4.0, 258.0), Color(0.071, 0.063, 0.141, 0.90))
					node.draw_rect(Rect2(wx, 260.0, 164.0, 4.0), Color(0.071, 0.063, 0.141, 0.85))
			else:
				for i in range(god_ray_count):
					var wx := step * float(i + 1) - 60.0
					node.draw_rect(Rect2(wx, 85.0, 96.0, 260.0), Color(0.973, 0.965, 0.882, 0.18))
		"rays":
			if chapter_number != 3:
				for i in range(god_ray_count):
					var wx := step * float(i + 1) - 60.0
					var ray := PackedVector2Array([
						Vector2(wx, 345.0),
						Vector2(wx + 96.0, 345.0),
						Vector2(wx + 290.0, 585.0),
						Vector2(wx + 165.0, 585.0),
					])
					node.draw_colored_polygon(ray, Color(0.973, 0.965, 0.882, god_ray_alpha))
		"mid":
			var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
			var mid_col: Color = pal.get("silhouette_mid", Color(0.082, 0.161, 0.188, 1.0))
			mid_col.a = 0.45
			var px := 120.0
			while px < w:
				node.draw_rect(Rect2(px, 380.0, 22.0, 205.0), mid_col)
				px += 340.0
			node.draw_rect(Rect2(0.0, 442.0, w, 10.0), mid_col)
		"mist":
			var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
			var fog_col: Color = pal.get("fog", Color(0.592, 0.769, 0.757, 1.0))
			fog_col.a = 0.24 if chapter_number == 3 else 0.15
			node.draw_rect(Rect2(0.0, 460.0, w, 125.0), fog_col)


func _setup_water_reflection() -> void:
	# BackBufferCopy + WaterReflection at z_index = 6..7 so Actors (z_index = 5) reflect in floor water (P2-1)
	var bbc := BackBufferCopy.new()
	bbc.name = "WaterBackBufferCopy"
	bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	bbc.z_index = 6
	add_child(bbc)

	var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
	var water_tint: Color = pal.get("water_tint", Color(0.102, 0.224, 0.243, 1.0))
	var lane_core: Color = pal.get("lane_core", Color(0.620, 0.961, 0.973, 1.0))

	var reflection := ColorRect.new()
	reflection.name = "WaterReflection"
	reflection.z_index = 7
	reflection.position = Vector2(0.0, 585.0)
	reflection.size = Vector2(float(room_width), 135.0)
	reflection.color = Color(water_tint.r, water_tint.g, water_tint.b, 0.55)
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("tint_color", water_tint)
	mat.set_shader_parameter("surface_line_color", lane_core)
	if chapter_number == 3:
		mat.set_shader_parameter("tint_strength", 0.65)
		mat.set_shader_parameter("reflection_alpha_top", 0.36)
		mat.set_shader_parameter("wave_amp_x", 0.0028)
	reflection.material = mat
	add_child(reflection)


func _setup_overlays() -> void:
	_memory_overlay = MEMORY_OVERLAY_SCENE.instantiate()
	add_child(_memory_overlay)
	_memory_overlay.overlay_closed.connect(_sync_modal_pause)

	_settings_overlay = SETTINGS_OVERLAY_SCENE.instantiate()
	add_child(_settings_overlay)
	_settings_overlay.overlay_closed.connect(_sync_modal_pause)

	_bench_overlay = BENCH_OVERLAY_SCENE.instantiate()
	add_child(_bench_overlay)
	_bench_overlay.overlay_closed.connect(_sync_modal_pause)

	_map_overlay = MAP_OVERLAY_SCENE.instantiate()
	add_child(_map_overlay)
	_map_overlay.overlay_closed.connect(_sync_modal_pause)

	_hud = get_node_or_null("MinimalHud") as CanvasLayer
	if _hud and _hud.has_signal("demo_prompt_state_changed"):
		_hud.demo_prompt_state_changed.connect(func(_open: bool) -> void:
			_sync_modal_pause()
		)

	if not GameState.memory_overlay_requested.is_connected(_on_memory_overlay_requested):
		GameState.memory_overlay_requested.connect(_on_memory_overlay_requested)


func _exit_tree() -> void:
	if is_instance_valid(GameState) and GameState.memory_overlay_requested.is_connected(_on_memory_overlay_requested):
		GameState.memory_overlay_requested.disconnect(_on_memory_overlay_requested)


func _place_player_at_spawn() -> void:
	var spawns := get_node_or_null("Spawns")
	if spawns == null:
		return
	var target := spawns.get_node_or_null(RoomManager.pending_spawn_name) as Node2D
	if target == null:
		target = spawns.get_node_or_null("DefaultSpawn") as Node2D
	if target != null:
		player.global_position = target.global_position


func _setup_camera() -> void:
	HitFeel.register_camera(camera)
	RoomManager.setup_camera_limits(camera, room_width, 720)
	camera.global_position = Vector2(clampf(player.global_position.x, 640.0, maxf(640.0, float(room_width) - 640.0)), 360.0)


func _connect_room_triggers() -> void:
	var left_exit := get_node_or_null("LeftExit") as Area2D
	if left_exit != null and left_target_room != "":
		left_exit.body_entered.connect(func(body: Node) -> void:
			if body == player and not _barrier_active:
				RoomManager.change_room(left_target_room, left_target_spawn)
		)

	var right_exit := get_node_or_null("RightExit") as Area2D
	if right_exit != null and right_target_room != "":
		right_exit.body_entered.connect(func(body: Node) -> void:
			if body == player and not _right_exit_locked:
				RoomManager.change_room(right_target_room, right_target_spawn)
		)

	var bench_area := get_node_or_null("BenchArea") as Area2D
	if bench_area != null:
		_bench_prompt = bench_area.get_node_or_null("PromptLabel") as Label
		if _bench_prompt:
			_bench_prompt.modulate.a = 0.0
		bench_area.body_entered.connect(func(body: Node) -> void:
			if body == player:
				_near_bench = true
				player.set_near_bench(true, room_id)
		)
		bench_area.body_exited.connect(func(body: Node) -> void:
			if body == player:
				_near_bench = false
				player.set_near_bench(false)
		)

	var hazard := get_node_or_null("HazardWater") as Area2D
	if hazard != null:
		hazard.body_entered.connect(func(body: Node) -> void:
			if body == player and not player.is_dead:
				player.apply_player_damage(1)
				if not player.is_dead:
					var safe_spawn := get_node_or_null("Spawns/SafeSpawn") as Node2D
					if safe_spawn:
						player.global_position = safe_spawn.global_position
						player.velocity = Vector2.ZERO
		)


func _setup_boss_room_if_needed() -> void:
	if not is_boss_room:
		return
	var boss := get_node_or_null("WaveBoss")
	var barrier := get_node_or_null("LeftBarrier") as StaticBody2D
	if GameState.is_boss_defeated("ch_01_wave"):
		if boss:
			boss.queue_free()
		_set_barrier_active(barrier, false)
		_right_exit_locked = false
		if not bool(GameState.abilities.get("wave_dash", false)):
			_spawn_wave_dash_orb(Vector2(920.0, 540.0))
	else:
		_set_barrier_active(barrier, true)
		_right_exit_locked = true
		if boss:
			boss.phase_changed.connect(func(new_phase: int) -> void:
				if _world_env and _world_env.environment and new_phase >= 2:
					_world_env.environment.glow_intensity = 0.78
			)
			boss.boss_defeated.connect(func(_pos: Vector2) -> void:
				_set_barrier_active(barrier, false)
				_right_exit_locked = false
				_spawn_wave_dash_orb(Vector2(920.0, 540.0))
			)


func _set_barrier_active(barrier: StaticBody2D, active: bool) -> void:
	_barrier_active = active
	if barrier == null:
		return
	barrier.collision_layer = 1 if active else 0
	barrier.visible = active


func _spawn_wave_dash_orb(pos: Vector2) -> void:
	var orb := FRAGMENT_SCENE.instantiate()
	orb.fragment_type = 1  # ABILITY_WAVE_DASH
	orb.global_position = pos
	add_child(orb)


func is_any_modal_open() -> bool:
	var demo_open := _hud != null and _hud.has_method("is_demo_open") and bool(_hud.is_demo_open())
	return _memory_overlay.is_open or _settings_overlay.is_open or _bench_overlay.is_open or _map_overlay.is_open or demo_open


func _sync_modal_pause() -> void:
	var any_open := is_any_modal_open()
	get_tree().paused = any_open
	if is_instance_valid(player):
		player.input_locked = any_open or RoomManager.is_transitioning()


func _on_memory_overlay_requested(chapter_index: int, page_index: int) -> void:
	if is_any_modal_open():
		return
	if _memory_overlay.open_page(chapter_index, page_index):
		_sync_modal_pause()


func _on_bench_interact_requested(bench_room_id: String) -> void:
	if is_any_modal_open():
		return
	_bench_overlay.open_bench(bench_room_id)
	_sync_modal_pause()


func _on_player_died() -> void:
	_respawn_timer = 1.4


func _process(delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(camera):
		var target_x := clampf(player.global_position.x, 640.0, maxf(640.0, float(room_width) - 640.0))
		camera.global_position.x = lerpf(camera.global_position.x, target_x, minf(1.0, delta * 9.0))
		camera.global_position.y = 360.0

	if _bench_prompt != null:
		var target_a := 1.0 if _near_bench else 0.0
		_bench_prompt_alpha = move_toward(_bench_prompt_alpha, target_a, 6.0 * delta)
		_bench_prompt.modulate.a = _bench_prompt_alpha

	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			RoomManager.respawn_player()

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_shake"):
		HitFeel.cycle_shake_scale()
	elif event.is_action_pressed("toggle_map"):
		if not is_any_modal_open():
			_map_overlay.open_map()
			_sync_modal_pause()
	elif event.is_action_pressed("pause"):
		if not is_any_modal_open():
			_settings_overlay.open_settings()
			_sync_modal_pause()
	elif event.is_action_pressed("restart_arena"):
		if player.is_dead:
			_respawn_timer = 0.0
			RoomManager.respawn_player()


func _draw() -> void:
	var w := float(room_width)
	var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
	var lane_core: Color = pal.get("lane_core", Color(0.620, 0.961, 0.973, 1.0))
	var lane_glow: Color = pal.get("lane_glow", Color(0.518, 0.773, 0.749, 1.0))
	var sil_col: Color = pal.get("silhouette", Color(0.031, 0.055, 0.078, 1.0))

	# Sky / atmosphere gradient
	draw_rect(Rect2(0, 0, w, 720), sky_top_color)
	draw_rect(Rect2(0, 190, w, 240), Color(sky_mid_color.r, sky_mid_color.g, sky_mid_color.b, 0.72))
	draw_rect(Rect2(0, 390, w, 195), Color(sky_horizon_color.r, sky_horizon_color.g, sky_horizon_color.b, 0.52))

	# Deep water zone below y = 585
	draw_rect(Rect2(0, 585, w, 135), Color(sil_col.r, sil_col.g, sil_col.b, 0.94))

	# Luminous horizontal lane line (y = 585)
	draw_line(Vector2(0, 585), Vector2(w, 585), Color(lane_core.r, lane_core.g, lane_core.b, 0.96), 2.8, true)
	draw_line(Vector2(0, 587), Vector2(w, 587), Color(lane_glow.r, lane_glow.g, lane_glow.b, 0.35), 9.0, true)

	# Draw solid platforms, pogo pillars, and bench visually
	for child in get_children():
		if child is StaticBody2D and child.name.begins_with("Platform"):
			var plat := child as StaticBody2D
			var cs := plat.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if cs and cs.shape is RectangleShape2D:
				var sz := (cs.shape as RectangleShape2D).size
				var tl: Vector2 = plat.position - sz * 0.5
				draw_rect(Rect2(tl, sz), Color(sil_col.r, sil_col.g, sil_col.b, 0.96))
				draw_line(tl, tl + Vector2(sz.x, 0), Color(lane_core.r, lane_core.g, lane_core.b, 0.85), 2.0, true)
		elif child is StaticBody2D and child.is_in_group("pogoable"):
			var p: Vector2 = (child as StaticBody2D).position
			var tri := PackedVector2Array([
				Vector2(p.x - 11, p.y + 32),
				Vector2(p.x, p.y - 32),
				Vector2(p.x + 11, p.y + 32),
			])
			draw_colored_polygon(tri, Color(0.980, 0.439, 0.400, 0.92))
			draw_polyline(tri, Color(1.0, 1.0, 1.0, 0.7), 1.4, true)
		elif child is Area2D and child.name == "BenchArea":
			var bp: Vector2 = (child as Area2D).position
			draw_rect(Rect2(bp.x - 32, bp.y, 64, 6), Color(0.92, 0.88, 0.72, 0.92))
			draw_line(Vector2(bp.x - 24, bp.y + 6), Vector2(bp.x - 24, 585), Color(0.75, 0.80, 0.85, 0.85), 3.0)
			draw_line(Vector2(bp.x + 24, bp.y + 6), Vector2(bp.x + 24, 585), Color(0.75, 0.80, 0.85, 0.85), 3.0)
			draw_circle(Vector2(bp.x, bp.y - 20), 16.0, Color(0.973, 0.965, 0.882, 0.20))

	# Boss room left luminous barrier when locked
	if _barrier_active:
		draw_rect(Rect2(0, 0, 22, 585), Color(lane_core.r, lane_core.g, lane_core.b, 0.24))
		draw_line(Vector2(22, 0), Vector2(22, 585), Color(0.910, 1.0, 1.0, 0.92), 3.0, true)

	# Exit light pillars hint
	if left_target_room != "" and not _barrier_active:
		draw_rect(Rect2(0, 420, 18, 165), Color(lane_core.r, lane_core.g, lane_core.b, 0.14))
	if right_target_room != "" and not _right_exit_locked:
		var exit_col := Color(1.0, 0.180, 0.592, 0.22) if right_target_room == "ch03_preview" else Color(lane_core.r, lane_core.g, lane_core.b, 0.14)
		draw_rect(Rect2(w - 18, 420, 18, 165), exit_col)
