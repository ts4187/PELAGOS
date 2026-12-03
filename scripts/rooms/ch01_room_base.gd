extends Node2D

## Base controller for all Chapter 1, 2, and 3 rooms (Zones 1-3, 16 rooms + Ch03PreviewRoom).
## - P1-1 Fix: Moves opaque SkyGradient into ParallaxBackground (layer=-10, motion_scale=0)
##   so all 4 parallax layers render visibly without being covered by Node2D._draw().
## - Supports horizontal & vertical (belfry) camera limits, BackBufferCopy WaterReflection,
##   chapter-specific lanes (Ch1 water, Ch2 clock ticks, Ch3 ECG), unified modal pause,
##   and generalized boss rooms (ch_01_wave / ch_02_clock / ch_03_signal).

const MEMORY_OVERLAY_SCENE := preload("res://scenes/ui/MemoryOverlay.tscn")
const SETTINGS_OVERLAY_SCENE := preload("res://scenes/ui/SettingsOverlay.tscn")
const BENCH_OVERLAY_SCENE := preload("res://scenes/ui/BenchOverlay.tscn")
const MAP_OVERLAY_SCENE := preload("res://scenes/ui/MapOverlay.tscn")
const CINEMATIC_STORY_SCENE := preload("res://scenes/ui/CinematicStoryOverlay.tscn")
const FRAGMENT_SCENE := preload("res://scenes/objects/MemoryFragment.tscn")
const WATER_SHADER := preload("res://scripts/rooms/water_reflection.gdshader")
const DEATH_MONO_SHADER := preload("res://scripts/vfx/death_monochrome.gdshader")
const BASE_CAMERA_ZOOM := Vector2(1.75, 1.75)

@export var room_id: String = "ch01_01"
@export var chapter_number: int = 1
@export var room_width: int = 1280
@export var room_height: int = 720
@export var sky_top_color: Color = Color(0.224, 0.373, 0.408, 1.0)
@export var sky_mid_color: Color = Color(0.337, 0.498, 0.522, 1.0)
@export var sky_horizon_color: Color = Color(0.592, 0.769, 0.757, 1.0)
@export var god_ray_count: int = 3
@export var god_ray_alpha: float = 0.20
@export var is_boss_room: bool = false
@export var boss_id: String = "ch_01_wave"
@export var show_chapter_intro: bool = false
@export var left_target_room: String = ""
@export var left_target_spawn: String = "FromRight"
@export var right_target_room: String = ""
@export var right_target_spawn: String = "FromLeft"
@export var secret_target_room: String = ""
@export var secret_target_spawn: String = "FromLeft"
@export var secret_wall_id: String = ""

var _world_env: WorldEnvironment
var _parallax_bg: ParallaxBackground
var _water_reflection_mat: ShaderMaterial = null
var _post_fx_layer: CanvasLayer = null
var _post_fx_mat: ShaderMaterial = null
var _cinematic_story: CanvasLayer = null
var _boss_cinematic: BossCinematic = null
var _rain_particles: CPUParticles2D = null
var _gothic_props_root: Node2D = null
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
var _lane_time: float = 0.0
var _lane_flatline: bool = false
var _is_death_sequence: bool = false
var _boss_phase: int = 1
var _gear_angle: float = 0.0
var _ecg_spike: float = 0.0
var _boss_ray_dim: float = 1.0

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
	_setup_gothic_props()
	_setup_water_reflection()
	_setup_post_fx()
	_setup_overlays()
	_place_player_at_spawn()
	_setup_camera()
	_connect_room_triggers()
	_setup_boss_room_if_needed()

	player.player_died.connect(_on_player_died)
	player.bench_interact_requested.connect(_on_bench_interact_requested)
	if not HitFeel.shake_scale_changed.is_connected(_on_shake_scale_changed):
		HitFeel.shake_scale_changed.connect(_on_shake_scale_changed)

	# 4-1.5C P1-1 Fix: Trigger per-chapter intro cutscene using cutscenes_seen[intro_id] (works for Ch1, Ch2, Ch3)
	if show_chapter_intro:
		var intro_id := "ch%02d_intro" % chapter_number
		if _cinematic_story and not GameState.is_cutscene_seen(intro_id):
			if _cinematic_story.call("play_cutscene", intro_id, chapter_number, false):
				_sync_modal_pause()
			var ch := GameState.get_chapter(chapter_number)
			if not ch.is_empty():
				GameState.chapter_intro_requested.emit(str(ch.get("title", "")), str(ch.get("beat", "")))
		GameState.chapter_intro_shown = true


func _get_floor_y() -> float:
	return float(room_height) - 135.0


func _setup_world_environment() -> void:
	var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_normalized = false
	# 4-1.6 Dark Gothic Tone: suppress neon overglow (<= 0.35 in exploration)
	env.glow_intensity = minf(0.32, float(pal.get("glow_intensity", 0.32)))
	env.glow_strength = 0.72
	env.glow_bloom = 0.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = maxf(1.02, float(pal.get("glow_hdr_threshold", 1.02)))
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
	# P1-1 Fix: SkyGradient is the bottom-most ParallaxLayer inside ParallaxBackground (layer=-10)
	# so FarArchWindows(0.15), SunGodRays(0.22), MidPoolStructure(0.45), WaterMist(0.65) are 100% visible.
	_parallax_bg = ParallaxBackground.new()
	_parallax_bg.name = "ParallaxBackground"
	_parallax_bg.layer = -10
	add_child(_parallax_bg)

	var layer_specs: Array[Dictionary] = [
		{"name": "SkyGradient", "scale": Vector2.ZERO, "kind": "sky"},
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
	var h := float(room_height)
	var floor_y := _get_floor_y()
	var step := w / float(maxi(1, god_ray_count + 1))

	match kind:
		"sky":
			node.draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), sky_top_color)
			node.draw_rect(Rect2(0.0, 190.0, 1280.0, 240.0), Color(sky_mid_color.r, sky_mid_color.g, sky_mid_color.b, 0.72))
			node.draw_rect(Rect2(0.0, 390.0, 1280.0, 330.0), Color(sky_horizon_color.r, sky_horizon_color.g, sky_horizon_color.b, 0.52))
		"windows":
			if chapter_number == 2:
				# Large stopped clock disc (diameter 360px, hands frozen at 11:55) + corridor windows
				var clock_c := Vector2(w * 0.45, floor_y - 250.0)
				node.draw_circle(clock_c, 180.0, Color(0.082, 0.125, 0.188, 0.65))
				node.draw_arc(clock_c, 180.0, 0.0, TAU, 48, Color(0.549, 0.784, 0.961, 0.25), 2.0, true)
				node.draw_line(clock_c, clock_c + Vector2(-24.0, -110.0), Color(0.549, 0.784, 0.961, 0.32), 4.0, true)
				node.draw_line(clock_c, clock_c + Vector2(-80.0, -60.0), Color(0.961, 0.651, 0.290, 0.30), 3.0, true)
				for i in range(god_ray_count):
					var wx := step * float(i + 1) - 48.0
					node.draw_rect(Rect2(wx, floor_y - 450.0, 72.0, 240.0), Color(0.863, 0.933, 1.0, 0.12))
			elif chapter_number == 3:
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
			if chapter_number == 1:
				for i in range(god_ray_count):
					var wx := step * float(i + 1) - 60.0
					var ray := PackedVector2Array([
						Vector2(wx, 345.0),
						Vector2(wx + 96.0, 345.0),
						Vector2(wx + 290.0, floor_y),
						Vector2(wx + 165.0, floor_y),
					])
					node.draw_colored_polygon(ray, Color(0.973, 0.965, 0.882, god_ray_alpha * _boss_ray_dim))
			elif chapter_number == 2 and god_ray_alpha > 0.01:
				for i in range(god_ray_count):
					var wx := step * float(i + 1) - 48.0
					var ray := PackedVector2Array([
						Vector2(wx, floor_y - 210.0),
						Vector2(wx + 72.0, floor_y - 210.0),
						Vector2(wx + 170.0, floor_y),
						Vector2(wx + 60.0, floor_y),
					])
					node.draw_colored_polygon(ray, Color(0.863, 0.933, 1.0, god_ray_alpha))
		"mid":
			var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
			var mid_col: Color = pal.get("silhouette_mid", Color(0.082, 0.161, 0.188, 1.0))
			mid_col.a = 0.55
			var px := 120.0
			while px < w:
				node.draw_rect(Rect2(px, floor_y - 220.0, 22.0, 220.0), mid_col)
				px += 340.0
			node.draw_rect(Rect2(0.0, floor_y - 140.0, w, 10.0), mid_col)
		"mist":
			var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
			var fog_col: Color = pal.get("fog", Color(0.592, 0.769, 0.757, 1.0))
			fog_col.a = 0.28 if chapter_number == 3 else (0.24 if chapter_number == 2 else 0.15)
			node.draw_rect(Rect2(0.0, floor_y - 135.0, w, 135.0), fog_col)
			if h > 720.0:
				node.draw_rect(Rect2(0.0, 0.0, w, floor_y - 135.0), Color(fog_col.r, fog_col.g, fog_col.b, fog_col.a * 0.35))


func _setup_gothic_props() -> void:
	_gothic_props_root = Node2D.new()
	_gothic_props_root.name = "GothicProps"
	add_child(_gothic_props_root)

	var floor_y := _get_floor_y()
	var w := float(room_width)
	var prop_specs: Array[Dictionary] = []

	if chapter_number == 1:
		prop_specs = [
			{"tex": "starting_block", "x": 140.0, "y": floor_y - 24.0, "z": 2, "mod": Color(0.88, 0.90, 0.92, 0.92)},
			{"tex": "pool_ladder", "x": w * 0.42, "y": floor_y - 48.0, "z": 2, "mod": Color(0.84, 0.88, 0.92, 0.88)},
			{"tex": "folded_towel", "x": w * 0.68, "y": floor_y - 16.0, "z": 2, "mod": Color(0.90, 0.88, 0.82, 0.90)},
		]
	elif chapter_number == 2:
		prop_specs = [
			{"tex": "candelabra", "x": 180.0, "y": floor_y - 48.0, "z": 2, "mod": Color(0.95, 0.86, 0.72, 0.92)},
			{"tex": "wall_clock", "x": w * 0.35, "y": floor_y - 160.0, "z": 1, "mod": Color(0.82, 0.85, 0.90, 0.82)},
			{"tex": "giant_gear", "x": w * 0.64, "y": floor_y - 120.0, "z": 1, "mod": Color(0.75, 0.78, 0.84, 0.65)},
			{"tex": "empty_chair", "x": w * 0.78, "y": floor_y - 32.0, "z": 2, "mod": Color(0.84, 0.84, 0.86, 0.88)},
		]
	else:
		prop_specs = [
			{"tex": "iv_stand", "x": 190.0, "y": floor_y - 64.0, "z": 2, "mod": Color(0.82, 0.86, 0.92, 0.88)},
			{"tex": "ecg_monitor", "x": w * 0.38, "y": floor_y - 32.0, "z": 2, "mod": Color(0.86, 0.88, 0.94, 0.90)},
			{"tex": "ward_curtain", "x": w * 0.62, "y": floor_y - 72.0, "z": 1, "mod": Color(0.76, 0.78, 0.86, 0.78)},
			{"tex": "chart_stand", "x": w * 0.80, "y": floor_y - 40.0, "z": 2, "mod": Color(0.84, 0.86, 0.90, 0.88)},
		]

	# Dark foreground gothic stone arches framing room edges
	prop_specs.append({"tex": "stone_arch", "x": 64.0, "y": floor_y - 96.0, "z": 12, "mod": Color(0.18, 0.20, 0.24, 0.88)})
	prop_specs.append({"tex": "stone_arch", "x": w - 64.0, "y": floor_y - 96.0, "z": 12, "mod": Color(0.18, 0.20, 0.24, 0.88)})

	for spec in prop_specs:
		var path := "res://assets/props_gothic/%s.png" % str(spec["tex"])
		var tex := load(path) as Texture2D
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.name = str(spec["tex"])
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.position = Vector2(float(spec["x"]), float(spec["y"]))
		spr.z_index = int(spec["z"])
		spr.modulate = spec["mod"]
		_gothic_props_root.add_child(spr)


func _setup_water_reflection() -> void:
	var floor_y := _get_floor_y()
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
	reflection.position = Vector2(0.0, floor_y)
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
	elif chapter_number == 1 and is_boss_room:
		# Ch1 boss reactive background: 2x water wave amplitude + dimmed sun rays
		mat.set_shader_parameter("wave_amp_x", 0.009)
		_boss_ray_dim = 0.45
	_water_reflection_mat = mat
	reflection.material = mat
	add_child(reflection)


func _setup_post_fx() -> void:
	_post_fx_layer = CanvasLayer.new()
	_post_fx_layer.name = "PostFxLayer"
	_post_fx_layer.layer = 95
	add_child(_post_fx_layer)

	var fx_rect := ColorRect.new()
	fx_rect.name = "DeathMonoRect"
	fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_fx_mat = ShaderMaterial.new()
	_post_fx_mat.shader = DEATH_MONO_SHADER
	_post_fx_mat.set_shader_parameter("saturation", 1.0)
	_post_fx_mat.set_shader_parameter("chroma_offset", 0.0)
	_post_fx_mat.set_shader_parameter("vignette_strength", 0.0)
	fx_rect.material = _post_fx_mat
	_post_fx_layer.add_child(fx_rect)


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

	_cinematic_story = CINEMATIC_STORY_SCENE.instantiate()
	add_child(_cinematic_story)
	_cinematic_story.overlay_closed.connect(_sync_modal_pause)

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
	if is_instance_valid(HitFeel) and HitFeel.shake_scale_changed.is_connected(_on_shake_scale_changed):
		HitFeel.shake_scale_changed.disconnect(_on_shake_scale_changed)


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
	camera.zoom = BASE_CAMERA_ZOOM
	RoomManager.setup_camera_limits(camera, room_width, room_height)
	var half_w := 640.0 / BASE_CAMERA_ZOOM.x
	var half_h := 360.0 / BASE_CAMERA_ZOOM.y
	var cx := clampf(player.global_position.x, half_w, maxf(half_w, float(room_width) - half_w))
	var cy := clampf(player.global_position.y, half_h, maxf(half_h, float(room_height) - half_h))
	camera.global_position = Vector2(cx, cy)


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

	var secret_exit := get_node_or_null("SecretExit") as Area2D
	if secret_exit != null and secret_target_room != "":
		secret_exit.body_entered.connect(func(body: Node) -> void:
			if body == player:
				if secret_wall_id != "" and not GameState.is_wall_broken(secret_wall_id):
					return
				RoomManager.change_room(secret_target_room, secret_target_spawn)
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


func _find_boss_node() -> Node:
	for bname in ["WaveBoss", "ClockBoss", "SignalBoss"]:
		var b := get_node_or_null(bname)
		if b != null:
			return b
	return null


func _get_boss_reward_ability() -> Dictionary:
	match boss_id:
		"ch_02_clock":
			return {"key": "air_leap", "type": 3, "p2_glow": 0.86}
		"ch_03_signal":
			return {"key": "pulse_echo", "type": 4, "p2_glow": 0.96}
		_:
			return {"key": "wave_dash", "type": 1, "p2_glow": 0.78}


func _setup_boss_room_if_needed() -> void:
	if not is_boss_room:
		return
	var boss := _find_boss_node()
	var barrier := get_node_or_null("LeftBarrier") as StaticBody2D
	var reward := _get_boss_reward_ability()
	var ability_key: String = str(reward["key"])
	var orb_type: int = int(reward["type"])
	var p2_glow: float = float(reward["p2_glow"])

	_boss_cinematic = BossCinematic.new()
	_boss_cinematic.name = "BossCinematic"
	add_child(_boss_cinematic)
	_boss_cinematic.defeat_cinematic_finished.connect(_on_boss_defeat_cinematic_finished)

	if GameState.is_boss_defeated(boss_id):
		if boss:
			boss.queue_free()
		_set_barrier_active(barrier, false)
		_right_exit_locked = false
		if not bool(GameState.abilities.get(ability_key, false)):
			_spawn_ability_orb(Vector2(920.0, _get_floor_y() - 45.0), orb_type)
	else:
		_set_barrier_active(barrier, true)
		_right_exit_locked = true
		if boss:
			var b_name := str(boss.get("boss_name")) if boss.get("boss_name") != null else ""
			_boss_cinematic.play_intro(boss_id, b_name, chapter_number, boss as Node2D, player, camera)
			if boss.has_signal("boss_attack_fired"):
				boss.boss_attack_fired.connect(_on_boss_attack_fired)
			boss.phase_changed.connect(func(new_phase: int) -> void:
				_boss_phase = new_phase
				if new_phase >= 2:
					if _world_env and _world_env.environment:
						_world_env.environment.glow_intensity = p2_glow
					_activate_boss_reactive_phase2()
					if _boss_cinematic:
						_boss_cinematic.play_phase2(chapter_number, boss as Node2D, camera)
			)
			boss.boss_defeated.connect(func(defeat_pos: Vector2) -> void:
				_set_barrier_active(barrier, false)
				_right_exit_locked = false
				_spawn_ability_orb(Vector2(920.0, _get_floor_y() - 45.0), orb_type)
				if boss_id == "ch_02_clock":
					GameState.unlock_lantern("brass_clock_lantern", false)
					GameState.unlock_cloak("corridor_coat", false)
				elif boss_id == "ch_03_signal":
					GameState.unlock_lantern("moon_ward_lantern", false)
					GameState.unlock_cloak("mist_mantle", false)
				_deactivate_boss_reactive_fx()
				if _boss_cinematic:
					_boss_cinematic.play_defeat(boss_id, chapter_number, defeat_pos, player, camera)
			)


func _on_boss_attack_fired(_kind: String) -> void:
	if chapter_number == 3 and is_boss_room:
		_ecg_spike = 1.0


func _activate_boss_reactive_phase2() -> void:
	if chapter_number == 1 and is_boss_room:
		if _rain_particles == null:
			_rain_particles = CPUParticles2D.new()
			_rain_particles.name = "BossRainParticles"
			_rain_particles.position = Vector2(float(room_width) * 0.5, -20.0)
			_rain_particles.z_index = 14
			_rain_particles.amount = 36
			_rain_particles.lifetime = 0.85
			_rain_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			_rain_particles.emission_rect_extents = Vector2(float(room_width) * 0.55, 10.0)
			_rain_particles.direction = Vector2(-0.18, 1.0)
			_rain_particles.spread = 4.0
			_rain_particles.gravity = Vector2(0.0, 520.0)
			_rain_particles.initial_velocity_min = 420.0
			_rain_particles.initial_velocity_max = 580.0
			_rain_particles.scale_amount_min = 1.5
			_rain_particles.scale_amount_max = 2.8
			_rain_particles.color = Color(0.74, 0.94, 0.98, 0.42)
			add_child(_rain_particles)
		_rain_particles.emitting = true
		if _water_reflection_mat:
			_water_reflection_mat.set_shader_parameter("wave_amp_x", 0.012)
	elif chapter_number == 3 and is_boss_room:
		_refresh_chroma_aberration()


func _deactivate_boss_reactive_fx() -> void:
	_boss_phase = 1
	if _rain_particles:
		_rain_particles.emitting = false
	_refresh_chroma_aberration()


func _refresh_chroma_aberration() -> void:
	if _post_fx_mat == null:
		return
	var allow_chroma := chapter_number == 3 and is_boss_room and _boss_phase >= 2 and not _is_death_sequence and HitFeel.shake_scale > 0.0
	_post_fx_mat.set_shader_parameter("chroma_offset", 0.0045 if allow_chroma else 0.0)


func _on_shake_scale_changed(_new_scale: float) -> void:
	_refresh_chroma_aberration()


func _on_boss_defeat_cinematic_finished(clear_cutscene_id: String, ch_num: int) -> void:
	if _cinematic_story and not GameState.is_cutscene_seen(clear_cutscene_id):
		if _cinematic_story.call("play_cutscene", clear_cutscene_id, ch_num, true):
			_sync_modal_pause()


func _set_barrier_active(barrier: StaticBody2D, active: bool) -> void:
	_barrier_active = active
	if barrier == null:
		return
	barrier.collision_layer = 1 if active else 0
	barrier.visible = active


func _spawn_ability_orb(pos: Vector2, frag_type: int) -> void:
	var orb := FRAGMENT_SCENE.instantiate()
	orb.fragment_type = frag_type
	orb.global_position = pos
	add_child(orb)


func is_any_modal_open() -> bool:
	var demo_open := _hud != null and _hud.has_method("is_demo_open") and bool(_hud.is_demo_open())
	return _memory_overlay.is_open or _settings_overlay.is_open or _bench_overlay.is_open or _map_overlay.is_open or demo_open


func _sync_modal_pause() -> void:
	var any_open := is_any_modal_open()
	get_tree().paused = any_open
	if is_instance_valid(player):
		var boss_cine_playing := _boss_cinematic != null and _boss_cinematic.is_playing()
		var story_open := _cinematic_story != null and bool(_cinematic_story.get("is_open"))
		player.input_locked = any_open or boss_cine_playing or story_open or RoomManager.is_transitioning()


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
	_is_death_sequence = true
	_lane_flatline = true
	_respawn_timer = 1.4
	if _post_fx_mat:
		_post_fx_mat.set_shader_parameter("chroma_offset", 0.0)
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			if _post_fx_mat:
				_post_fx_mat.set_shader_parameter("saturation", v)
		, 1.0, 0.08, 0.45)
		tw.parallel().tween_method(func(v: float) -> void:
			if _post_fx_mat:
				_post_fx_mat.set_shader_parameter("vignette_strength", v)
		, 0.0, 0.45, 0.45)
	if is_instance_valid(camera):
		var ztw := create_tween()
		ztw.tween_property(camera, "zoom", BASE_CAMERA_ZOOM * 1.20, 0.45).set_trans(Tween.TRANS_SINE)


func reset_death_visuals() -> void:
	_is_death_sequence = false
	_lane_flatline = false
	_respawn_timer = 0.0
	if is_instance_valid(camera):
		camera.zoom = BASE_CAMERA_ZOOM
	if _post_fx_mat:
		_post_fx_mat.set_shader_parameter("saturation", 1.0)
		_post_fx_mat.set_shader_parameter("vignette_strength", 0.0)
	_refresh_chroma_aberration()


func get_post_fx_saturation() -> float:
	if _post_fx_mat == null:
		return 1.0
	return float(_post_fx_mat.get_shader_parameter("saturation"))


func get_post_fx_chroma_offset() -> float:
	if _post_fx_mat == null:
		return 0.0
	return float(_post_fx_mat.get_shader_parameter("chroma_offset"))


func _process(delta: float) -> void:
	_lane_time += delta
	if is_boss_room and chapter_number == 2:
		_gear_angle -= delta * (1.2 if _boss_phase >= 2 else 0.55)
	if _ecg_spike > 0.0:
		_ecg_spike = maxf(0.0, _ecg_spike - delta * 2.4)

	if is_instance_valid(player) and is_instance_valid(camera):
		var half_w := 640.0 / maxf(1.0, camera.zoom.x)
		var half_h := 360.0 / maxf(1.0, camera.zoom.y)
		var target_x := clampf(player.global_position.x, half_w, maxf(half_w, float(room_width) - half_w))
		var target_y := clampf(player.global_position.y, half_h, maxf(half_h, float(room_height) - half_h))
		camera.global_position.x = lerpf(camera.global_position.x, target_x, minf(1.0, delta * 9.0))
		camera.global_position.y = lerpf(camera.global_position.y, target_y, minf(1.0, delta * 9.0))

	if _bench_prompt != null:
		var target_a := 1.0 if _near_bench else 0.0
		_bench_prompt_alpha = move_toward(_bench_prompt_alpha, target_a, 6.0 * delta)
		_bench_prompt.modulate.a = _bench_prompt_alpha

	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			reset_death_visuals()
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
			reset_death_visuals()
			RoomManager.respawn_player()


func _draw_reverse_clock_gear(center: Vector2, radius: float, teeth: int, col: Color) -> void:
	draw_arc(center, radius, 0.0, TAU, 36, col, 2.2, true)
	draw_arc(center, radius * 0.52, 0.0, TAU, 24, col, 1.5, true)
	for i in range(teeth):
		var a := _gear_angle + float(i) * (TAU / float(teeth))
		var p0 := center + Vector2.from_angle(a) * (radius - 2.0)
		var p1 := center + Vector2.from_angle(a) * (radius + 14.0)
		draw_line(p0, p1, col, 4.5, true)


func _draw() -> void:
	var w := float(room_width)
	var floor_y := _get_floor_y()
	var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
	var lane_core: Color = pal.get("lane_core", Color(0.620, 0.961, 0.973, 1.0))
	var lane_glow: Color = pal.get("lane_glow", Color(0.518, 0.773, 0.749, 1.0))
	var sil_col: Color = pal.get("silhouette", Color(0.031, 0.055, 0.078, 1.0))

	# Ch2 Boss reactive background: reverse-rotating clock gears + Phase 2 clock-tick vignette
	if is_boss_room and chapter_number == 2:
		var gear_col := Color(0.549, 0.784, 0.961, 0.16 if _boss_phase < 2 else 0.28)
		_draw_reverse_clock_gear(Vector2(w * 0.5, floor_y - 230.0), 155.0, 12, gear_col)
		_draw_reverse_clock_gear(Vector2(w * 0.22, floor_y - 160.0), 82.0, 8, gear_col)
		if _boss_phase >= 2:
			var vig_c := Vector2(w * 0.5, floor_y - 220.0)
			for i in range(24):
				var ang := float(i) * (TAU / 24.0) - _gear_angle * 0.5
				var p0 := vig_c + Vector2.from_angle(ang) * 430.0
				var p1 := vig_c + Vector2.from_angle(ang) * 465.0
				draw_line(p0, p1, Color(0.961, 0.651, 0.290, 0.24), 2.0, true)

	# Deep floor/water base below floor_y (no opaque sky rect here — SkyGradient lives in ParallaxBackground!)
	draw_rect(Rect2(0.0, floor_y, w, 135.0), Color(sil_col.r, sil_col.g, sil_col.b, 0.94))

	# Chapter-specific luminous lane at floor_y (flattens to lifeless flatline on player death!)
	if _lane_flatline:
		draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(0.88, 0.92, 0.94, 0.85), 2.0, true)
	elif chapter_number == 2:
		# Broken clock tick lane (48px major ticks / 16px minor ticks, 0.6Hz blink)
		var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(_lane_time * TAU * 0.6))
		draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(lane_core.r, lane_core.g, lane_core.b, 0.85 * pulse), 2.4, true)
		var tx := 0.0
		while tx <= w:
			var is_major := int(tx) % 48 == 0
			var th := 16.0 if is_major else 8.0
			draw_line(Vector2(tx, floor_y - th * 0.5), Vector2(tx, floor_y + th * 0.5), Color(lane_core.r, lane_core.g, lane_core.b, 0.75 * pulse), 1.6, true)
			tx += 16.0
	elif chapter_number == 3 and is_boss_room:
		# Ch3 Boss attack-reactive ECG floor lane
		var pts := PackedVector2Array()
		var segs := 64
		var spike_amp := 26.0 * _ecg_spike + (6.0 if _boss_phase >= 2 else 2.5)
		for i in range(segs + 1):
			var fx := (float(i) / float(segs)) * w
			var phase := fmod(fx * 0.014 - _lane_time * 3.2, 1.0)
			if phase < 0.0:
				phase += 1.0
			var dy := 0.0
			if phase > 0.34 and phase < 0.42:
				dy = -spike_amp * sin(((phase - 0.34) / 0.08) * PI)
			elif phase >= 0.42 and phase < 0.47:
				dy = spike_amp * 0.45 * sin(((phase - 0.42) / 0.05) * PI)
			pts.append(Vector2(fx, floor_y + dy))
		var ecg_col := Color("FF2E97") if (_boss_phase >= 2 or _ecg_spike > 0.2) else lane_core
		draw_polyline(pts, ecg_col, 2.8, true)
	else:
		draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(lane_core.r, lane_core.g, lane_core.b, 0.96), 2.8, true)
		draw_line(Vector2(0.0, floor_y + 2.0), Vector2(w, floor_y + 2.0), Color(lane_glow.r, lane_glow.g, lane_glow.b, 0.35), 9.0, true)

	# Draw solid platforms, walls, pogo pillars, and bench visually
	for child in get_children():
		if child is StaticBody2D and (child.name.begins_with("Platform") or child.name.begins_with("WallBlock")):
			var plat := child as StaticBody2D
			var cs := plat.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if cs and cs.shape is RectangleShape2D:
				var sz := (cs.shape as RectangleShape2D).size
				var tl: Vector2 = plat.position - sz * 0.5
				draw_rect(Rect2(tl, sz), Color(sil_col.r, sil_col.g, sil_col.b, 0.96))
				draw_line(tl, tl + Vector2(sz.x, 0.0), Color(lane_core.r, lane_core.g, lane_core.b, 0.85), 2.0, true)
		elif child is StaticBody2D and child.is_in_group("pogoable"):
			var p: Vector2 = (child as StaticBody2D).position
			var tri := PackedVector2Array([
				Vector2(p.x - 11.0, p.y + 32.0),
				Vector2(p.x, p.y - 32.0),
				Vector2(p.x + 11.0, p.y + 32.0),
			])
			draw_colored_polygon(tri, Color(0.980, 0.439, 0.400, 0.92))
			draw_polyline(tri, Color(1.0, 1.0, 1.0, 0.7), 1.4, true)
		elif child is Area2D and child.name == "BenchArea":
			var bp: Vector2 = (child as Area2D).position
			draw_rect(Rect2(bp.x - 32.0, bp.y, 64.0, 6.0), Color(0.92, 0.88, 0.72, 0.92))
			draw_line(Vector2(bp.x - 24.0, bp.y + 6.0), Vector2(bp.x - 24.0, floor_y), Color(0.75, 0.80, 0.85, 0.85), 3.0)
			draw_line(Vector2(bp.x + 24.0, bp.y + 6.0), Vector2(bp.x + 24.0, floor_y), Color(0.75, 0.80, 0.85, 0.85), 3.0)
			draw_circle(Vector2(bp.x, bp.y - 20.0), 16.0, Color(0.973, 0.965, 0.882, 0.20))

	if _barrier_active:
		draw_rect(Rect2(0.0, 0.0, 22.0, floor_y), Color(lane_core.r, lane_core.g, lane_core.b, 0.24))
		draw_line(Vector2(22.0, 0.0), Vector2(22.0, floor_y), Color(0.910, 1.0, 1.0, 0.92), 3.0, true)

	if left_target_room != "" and not _barrier_active:
		draw_rect(Rect2(0.0, floor_y - 165.0, 18.0, 165.0), Color(lane_core.r, lane_core.g, lane_core.b, 0.16))
	if right_target_room != "" and not _right_exit_locked:
		draw_rect(Rect2(w - 18.0, floor_y - 165.0, 18.0, 165.0), Color(lane_core.r, lane_core.g, lane_core.b, 0.16))
