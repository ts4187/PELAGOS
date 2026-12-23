extends Node2D

## Base controller for all Chapter 1, 2, and 3 rooms (Zones 1-3, 16 rooms + Ch03PreviewRoom).
## - P1-1 Fix: Moves opaque SkyGradient into ParallaxBackground (layer=-10, motion_scale=0)
##   so all 4 parallax layers render visibly without being covered by Node2D._draw().
## - Supports horizontal & vertical (belfry) camera limits, WebGL2-safe UV WaterReflection,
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
const PELAGOS_CAMERA_SCRIPT := preload("res://scripts/core/pelagos_camera.gd")
# PelagosCamera.FIXED_ZOOM과 같은 값이어야 한다 (Phase 7-12: 놀이 화면 1.3배, 보이는 넓이 약 985x554)
const EXPLORE_CAMERA_ZOOM := Vector2(1.3, 1.3)
const BOSS_CAMERA_ZOOM := Vector2(1.3, 1.3)
# Phase 7-12: 보스방에서 카메라 목표를 주인공과 보스의 가운데 쪽으로 당긴다
const BOSS_FRAME_PULL := 0.5          # 0 = 주인공만, 0.5 = 둘의 가운데
const BOSS_FRAME_PLAYER_KEEP := 280.0 # 목표가 주인공에게서 가로로 이만큼까지만 멀어진다
var BASE_CAMERA_ZOOM: Vector2 = EXPLORE_CAMERA_ZOOM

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

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")
const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")

var _world_env: WorldEnvironment
var _parallax_bg: ParallaxBackground
var _mist_draw_node: Node2D = null
var _mist_redraw_accum: float = 0.0
var _water_reflection_mat: ShaderMaterial = null
var _post_fx_layer: CanvasLayer = null
var _post_fx_rect: ColorRect = null
var _post_fx_mat: ShaderMaterial = null
var _cinematic_story: CanvasLayer = null
var _boss_cinematic: BossCinematic = null
var _rain_particles: CPUParticles2D = null
var _gothic_props_root: Node2D = null
var _gothic_tiles_root: Node2D = null
var _first_platform_rect: Rect2 = Rect2()
var _platform_chain_specs: Array[Dictionary] = []
var _glass_tablet: Node2D = null
var _tablet_prompt: Label = null
var _tablet_layer: CanvasLayer = null
var _tablet_panel: Control = null
var _tablet_open: bool = false
var _near_tablet: bool = false
var _rival_coralia: Node2D = null
var _rival_sprite: Sprite2D = null
var _rival_mirror: Sprite2D = null
var _rival_layer: CanvasLayer = null
var _rival_panel: Control = null
var _rival_dialogue_shown: bool = false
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
var _was_transitioning: bool = false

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
	BASE_CAMERA_ZOOM = BOSS_CAMERA_ZOOM if is_boss_room else EXPLORE_CAMERA_ZOOM

	_setup_world_environment()
	_setup_parallax_layers()
	_setup_gothic_tiles()
	_setup_gothic_props()
	_setup_glass_tablet()
	_setup_rival_coralia()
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

	# Phase 5-1: Hollow Knight-style quiet top-left Zone Banner (never locks player input)
	if show_chapter_intro:
		var intro_id := "ch%02d_intro" % chapter_number
		GameState.mark_cutscene_seen(intro_id)
		if int(GameState.last_banner_chapter) != chapter_number:
			var zinfo: Dictionary = GameState.get_pelagos_zone(chapter_number)
			var z_name := str(zinfo.get("name", "균열된 유리 회랑"))
			var z_depth := str(zinfo.get("depth_subtitle", "수심 120m"))
			GameState.zone_banner_requested.emit(z_name, z_depth)
			GameState.last_banner_chapter = chapter_number
		GameState.chapter_intro_shown = true


func _get_floor_y() -> float:
	return float(room_height) - 135.0


## 비석이 선 바닥 윗면 y. 방 안 높낮이가 있는 방(7-14)은 PELAGOS 방 스크립트가 따로 정한다.
func _get_tablet_floor_y() -> float:
	return _get_floor_y()


func _setup_world_environment() -> void:
	var pal: Dictionary = ChapterTheme.get_palette(chapter_number) if is_instance_valid(ChapterTheme) else {}
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_normalized = false
	# Dark Gothic Tone: suppress neon overglow (<= 0.35 in exploration)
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
	# Phase 4-1.8b P0-4 Fix: Lock motion_scale.y = 1.0 & scroll_ignore_camera_zoom = false
	# and align texture floor line (y=316) directly to floor_y (position.y = floor_y - 316.0)
	# so bright gothic windows (y=180..316) fill 100% of the 320x180 viewport above floor_y with 0px black void.
	# Upper abyss backdrop behind ParallaxBackground (layer=-11) so climbing never exposes void
	var sky_layer := CanvasLayer.new()
	sky_layer.name = "SkyBackdropLayer"
	sky_layer.layer = -11
	var sky_rect := ColorRect.new()
	sky_rect.name = "UpperAbyssRect"
	sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_rect.color = sky_top_color.darkened(0.45)
	sky_layer.add_child(sky_rect)
	add_child(sky_layer)

	_parallax_bg = ParallaxBackground.new()
	_parallax_bg.name = "ParallaxBackground"
	_parallax_bg.layer = -10
	_parallax_bg.scroll_ignore_camera_zoom = false
	add_child(_parallax_bg)

	var floor_y := _get_floor_y()
	var bg_y := floor_y - 316.0
	var tile_w := maxf(640.0, float(room_width))

	var ch_clamped := clampi(chapter_number, 1, 3)
	var far_tex := load("res://assets/backgrounds/ch%02d_far.png" % ch_clamped) as Texture2D
	var mid_tex := load("res://assets/backgrounds/ch%02d_mid.png" % ch_clamped) as Texture2D

	# Layer 1: Seamless Far Panorama (640x360 @ scale=1.0, horizontal parallax 0.18, vertical world-locked 1.0)
	var far_layer := ParallaxLayer.new()
	far_layer.name = "FarArchWindows"
	far_layer.motion_scale = Vector2(0.18, 1.0)
	far_layer.motion_mirroring = Vector2(640.0, 0.0)
	var far_spr := Sprite2D.new()
	far_spr.name = "FarBackdrop"
	far_spr.texture = far_tex
	far_spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	far_spr.centered = false
	far_spr.region_enabled = true
	far_spr.region_rect = Rect2(0.0, 0.0, tile_w, 360.0)
	far_spr.scale = Vector2.ONE
	far_spr.position = Vector2(0.0, bg_y)
	far_spr.z_index = -25
	far_layer.add_child(far_spr)
	_parallax_bg.add_child(far_layer)

	# Layer 2: Seamless Mid Gothic Arch Corridor (640x360 @ scale=1.0, horizontal parallax 0.48, vertical world-locked 1.0)
	var mid_layer := ParallaxLayer.new()
	mid_layer.name = "MidPoolStructure"
	mid_layer.motion_scale = Vector2(0.48, 1.0)
	mid_layer.motion_mirroring = Vector2(640.0, 0.0)
	var mid_spr := Sprite2D.new()
	mid_spr.name = "MidCorridor"
	mid_spr.texture = mid_tex
	mid_spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mid_spr.centered = false
	mid_spr.region_enabled = true
	mid_spr.region_rect = Rect2(0.0, 0.0, tile_w, 360.0)
	mid_spr.scale = Vector2.ONE
	mid_spr.position = Vector2(0.0, bg_y)
	mid_spr.z_index = -15
	mid_layer.add_child(mid_spr)
	_parallax_bg.add_child(mid_layer)

	# Layer 3: Master-mockup diagonal dithered window light beams & floor mist dot band (pure 1x1px dots, 0% blur)
	var mist_layer := ParallaxLayer.new()
	mist_layer.name = "WaterMist"
	mist_layer.motion_scale = Vector2(0.65, 1.0)
	var mist_draw := Node2D.new()
	mist_draw.name = "Visual"
	mist_draw.draw.connect(_draw_parallax_mist.bind(mist_draw))
	mist_layer.add_child(mist_draw)
	_parallax_bg.add_child(mist_layer)
	_mist_draw_node = mist_draw
	mist_draw.queue_redraw()


func _draw_parallax_mist(node: Node2D) -> void:
	var w := int(room_width)
	var floor_y := int(_get_floor_y())
	var y_top := floor_y - 122

	if chapter_number == 1:
		# Zone 1 (균열된 유리 회랑): Single-layer diagonal dithered beam (168px spacing, crisp 1x1 dots)
		var beam_col := Color(0.784, 0.925, 0.902, 0.42)
		var bx := 32
		while bx < w:
			for yy in range(y_top, floor_y, 2):
				var dy := yy - y_top
				var start_x := bx + int(float(dy) * 0.42)
				for dx in range(0, 32, 2):
					var xx := start_x + dx
					if xx >= 0 and xx < w and ((xx + yy) % 4) == 0:
						node.draw_rect(Rect2(float(xx), float(yy), 1.0, 1.0), beam_col)
			bx += 168
	elif chapter_number == 2:
		# Zone 2 (발광 산호 정원): Floating bioluminescent coral & teal 2x2px spore dots (0 diagonal rays)
		var spore_teal := Color(0.549, 0.949, 0.894, 0.56)
		var spore_coral := Color(0.910, 0.490, 0.420, 0.50)
		var drift_x := int(_lane_time * 3.0)
		var drift_y := int(_lane_time * 2.0)
		for i in range(0, 44):
			var sx := (i * 73 + 29 + drift_x * (1 if i % 2 == 0 else -1)) % maxi(1, w)
			if sx < 0:
				sx += w
			var sy := y_top + 6 + ((i * 41 - drift_y) % 108)
			if sy < y_top:
				sy += 108
			var col := spore_teal if (i % 3 != 0) else spore_coral
			node.draw_rect(Rect2(float(sx), float(sy), 2.0, 2.0), col)
	else:
		# Zone 3 (거대 고래 뼈 묘지): Faint sunken lighthouse rays (220px spacing)
		var abyss_beam := Color(0.72, 0.84, 0.94, 0.24)
		var bx := 48
		while bx < w:
			for yy in range(y_top, floor_y, 2):
				var dy := yy - y_top
				var start_x := bx + int(float(dy) * 0.40)
				for dx in range(0, 28, 2):
					var xx := start_x + dx
					if xx >= 0 and xx < w and ((xx + yy) % 4) == 0:
						node.draw_rect(Rect2(float(xx), float(yy), 1.0, 1.0), abyss_beam)
			bx += 220

	# Floor mist dot band (floor_y - 12 .. floor_y, gentle animated 1x1px dot pattern)
	var mist_col := Color(0.459, 0.659, 0.682, 0.45)
	if chapter_number == 2:
		mist_col = Color(0.325, 0.722, 0.706, 0.42)
	elif chapter_number == 3:
		mist_col = Color(0.482, 0.596, 0.741, 0.42)
	var phase := int(_lane_time * 6.0)
	for yy in range(floor_y - 12, floor_y, 2):
		for xx in range(0, w, 2):
			if ((xx + yy + phase) % 6) == 0:
				node.draw_rect(Rect2(float(xx), float(yy), 1.0, 1.0), mist_col)


func _setup_gothic_tiles() -> void:
	_gothic_tiles_root = Node2D.new()
	_gothic_tiles_root.name = "GothicTiles"
	add_child(_gothic_tiles_root)

	var floor_y := _get_floor_y()
	var ch_clamped := clampi(chapter_number, 1, 3)
	var floor_tex := load("res://assets/tiles/floor_ch%02d.png" % ch_clamped) as Texture2D
	var plat_tex := load("res://assets/tiles/platform_stone.png") as Texture2D
	var arch_tex := load("res://assets/tiles/foreground_arch.png") as Texture2D
	var spike_tex := load("res://assets/tiles/pogo_spike.png") as Texture2D

	# Continuous tiled gothic stone floor aligned to floor_y (z_index = 0; Ch1 lower water region is transparent)
	if floor_tex:
		var floor_spr := Sprite2D.new()
		floor_spr.name = "GothicStoneFloor"
		floor_spr.texture = floor_tex
		floor_spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		floor_spr.centered = false
		floor_spr.region_enabled = true
		floor_spr.region_rect = Rect2(0.0, 0.0, float(room_width), 64.0)
		floor_spr.position = Vector2(0.0, floor_y - 2.0)
		floor_spr.scale = Vector2.ONE
		floor_spr.z_index = 0
		_gothic_tiles_root.add_child(floor_spr)

	_first_platform_rect = Rect2()
	_platform_chain_specs.clear()

	# Replace all Platform*, WallBlock*, and pogoable spikes with crisp pixel sprites (scale=1.0, 0% mixel)
	for child in get_children():
		if plat_tex and child is StaticBody2D and (child.name.begins_with("Platform") or child.name.begins_with("WallBlock")):
			var plat := child as StaticBody2D
			var cs := plat.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if cs and cs.shape is RectangleShape2D:
				var sz := (cs.shape as RectangleShape2D).size
				var spr := Sprite2D.new()
				spr.name = "Tile_%s" % plat.name
				spr.texture = plat_tex
				spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
				spr.centered = false
				spr.region_enabled = true
				var top_left := plat.position - Vector2(sz.x * 0.5, sz.y * 0.5)
				if child.name.begins_with("Platform"):
					var plat_h := clampf(maxf(28.0, sz.y), 24.0, 48.0)
					spr.region_rect = Rect2(0.0, 0.0, sz.x, plat_h)
					var prect := Rect2(top_left.x, top_left.y, sz.x, sz.y)
					if _first_platform_rect.size.x <= 0.0 or (prect.position.y > _first_platform_rect.position.y and (floor_y - prect.position.y) <= 120.0):
						_first_platform_rect = prect
					var left_x := floorf(top_left.x + 10.0)
					var right_x := floorf(top_left.x + sz.x - 10.0)
					var top_y := floorf(top_left.y)
					var ceil_y := floorf(minf(top_y - 180.0, floor_y - 260.0))
					_platform_chain_specs.append({"x": left_x, "top_y": top_y, "ceil_y": ceil_y})
					if right_x - left_x >= 16.0:
						_platform_chain_specs.append({"x": right_x, "top_y": top_y, "ceil_y": ceil_y})
				else:
					spr.region_rect = Rect2(0.0, 0.0, sz.x, maxf(24.0, sz.y))
				spr.position = top_left
				spr.scale = Vector2.ONE
				spr.z_index = 3
				_gothic_tiles_root.add_child(spr)
		elif spike_tex and child is StaticBody2D and child.is_in_group("pogoable"):
			if child.get_node_or_null("PogoSpikeSprite") == null:
				var sp := Sprite2D.new()
				sp.name = "PogoSpikeSprite"
				sp.texture = spike_tex
				sp.scale = Vector2.ONE
				sp.position = Vector2(0.0, 8.0)
				sp.z_index = 4
				child.add_child(sp)

	if not _platform_chain_specs.is_empty():
		var chains := Node2D.new()
		chains.name = "PlatformHangingChains"
		chains.z_index = 2
		chains.draw.connect(_draw_platform_chains.bind(chains))
		_gothic_tiles_root.add_child(chains)
		chains.queue_redraw()

	# Phase 4-1.8: Edge-only Foreground Stone Arch Frames (scale=1.0, x<=16 and x>=room_width-16, center 100% open)
	if arch_tex:
		var left_arch := Sprite2D.new()
		left_arch.name = "ForegroundArchLeft"
		left_arch.texture = arch_tex
		left_arch.centered = false
		left_arch.scale = Vector2.ONE
		left_arch.position = Vector2(0.0, floor_y - 240.0)
		left_arch.z_index = 40
		_gothic_tiles_root.add_child(left_arch)

		var right_arch := Sprite2D.new()
		right_arch.name = "ForegroundArchRight"
		right_arch.texture = arch_tex
		right_arch.centered = false
		right_arch.flip_h = true
		right_arch.offset = Vector2(-160.0, 0.0)
		right_arch.scale = Vector2.ONE
		right_arch.position = Vector2(float(room_width), floor_y - 240.0)
		right_arch.z_index = 40
		_gothic_tiles_root.add_child(right_arch)


func _draw_platform_chains(node: Node2D) -> void:
	var outline_col := Color(0.035, 0.059, 0.086, 1.0)
	var iron_col := Color(0.180, 0.267, 0.322, 1.0)
	var brass_col := Color(0.710, 0.537, 0.275, 1.0)
	var brass_hi := Color(0.941, 0.792, 0.478, 1.0)
	for spec in _platform_chain_specs:
		var cx := float(spec["x"])
		var top_y := float(spec["top_y"])
		var ceil_y := float(spec["ceil_y"])
		var y := int(ceil_y)
		var end_y := int(top_y)
		var idx := 0
		while y < end_y:
			if (idx % 2) == 0:
				node.draw_rect(Rect2(cx - 2.0, float(y), 4.0, 4.0), outline_col)
				node.draw_rect(Rect2(cx - 1.0, float(y + 1), 2.0, 2.0), brass_col if (idx % 4 == 0) else iron_col)
			else:
				node.draw_rect(Rect2(cx - 1.0, float(y), 2.0, 4.0), outline_col)
				node.draw_rect(Rect2(cx, float(y + 1), 1.0, 2.0), iron_col)
			y += 4
			idx += 1
		# Brass anchor lug bolted into platform upper edge
		node.draw_rect(Rect2(cx - 2.0, top_y - 2.0, 4.0, 4.0), outline_col)
		node.draw_rect(Rect2(cx - 1.0, top_y - 1.0, 2.0, 2.0), brass_hi)


func _setup_gothic_props() -> void:
	_gothic_props_root = Node2D.new()
	_gothic_props_root.name = "GothicProps"
	add_child(_gothic_props_root)

	var floor_y := _get_floor_y()
	var w := float(room_width)
	var prop_specs: Array[Dictionary] = []

	if chapter_number == 1:
		prop_specs = [
			{"tex": "starting_block", "x": 140.0, "y": floor_y - 24.0, "z": 2, "mod": Color(0.92, 0.94, 0.96, 0.96)},
			{"tex": "folded_towel", "x": w * 0.68, "y": floor_y - 16.0, "z": 2, "mod": Color(0.90, 0.88, 0.82, 0.92)},
		]
		# Snap pool_ladder flush against first reachable platform right edge (omit in platformless rooms)
		if _first_platform_rect.size.x > 0.0 and (floor_y - _first_platform_rect.position.y) <= 120.0:
			var ladder_x := clampf(_first_platform_rect.end.x - 16.0, 64.0, w - 64.0)
			prop_specs.append({"tex": "pool_ladder", "x": ladder_x, "y": floor_y - 48.0, "z": 2, "mod": Color(0.92, 0.94, 0.96, 0.96)})
	elif chapter_number == 2:
		# All Ch2 props strictly grounded on floor_y (zero floating wall_clock/giant_gear)
		prop_specs = [
			{"tex": "candelabra", "x": 180.0, "y": floor_y - 47.0, "z": 2, "mod": Color(0.95, 0.86, 0.72, 0.92)},
			{"tex": "starting_block", "x": w * 0.36, "y": floor_y - 24.0, "z": 2, "mod": Color(0.86, 0.90, 0.92, 0.92)},
			{"tex": "folded_towel", "x": w * 0.64, "y": floor_y - 16.0, "z": 2, "mod": Color(0.88, 0.86, 0.84, 0.92)},
			{"tex": "empty_chair", "x": w * 0.80, "y": floor_y - 31.0, "z": 2, "mod": Color(0.84, 0.84, 0.86, 0.88)},
		]
	else:
		prop_specs = [
			{"tex": "iv_stand", "x": 190.0, "y": floor_y - 64.0, "z": 2, "mod": Color(0.82, 0.86, 0.92, 0.88)},
			{"tex": "ecg_monitor", "x": w * 0.38, "y": floor_y - 32.0, "z": 2, "mod": Color(0.86, 0.88, 0.94, 0.90)},
			{"tex": "ward_curtain", "x": w * 0.62, "y": floor_y - 71.0, "z": 1, "mod": Color(0.76, 0.78, 0.86, 0.78)},
			{"tex": "chart_stand", "x": w * 0.80, "y": floor_y - 40.0, "z": 2, "mod": Color(0.84, 0.86, 0.90, 0.88)},
		]

	# Phase 4-1.8: stone_arch removed to guarantee zero overlap with top-left gothic glass HUD
	for spec in prop_specs:
		var path := "res://assets/props_gothic/%s.png" % str(spec["tex"])
		var tex := load(path) as Texture2D
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.name = str(spec["tex"])
		spr.texture = tex
		spr.scale = Vector2.ONE
		spr.position = Vector2(float(spec["x"]), float(spec["y"]))
		spr.z_index = int(spec["z"])
		spr.modulate = spec["mod"]
		_gothic_props_root.add_child(spr)


func _setup_glass_tablet() -> void:
	if room_id not in ["ch01_01", "ch02_01", "ch03_01"]:
		return
	var floor_y := _get_floor_y()
	var tablet_x := 300.0
	var root_node := Node2D.new()
	root_node.name = "GlassTablet"
	root_node.position = Vector2(tablet_x, floor_y - 24.0)
	root_node.z_index = 2
	add_child(root_node)
	_glass_tablet = root_node

	var tex := load("res://assets/props_gothic/glass_tablet.png") as Texture2D
	if tex:
		var spr := Sprite2D.new()
		spr.name = "Sprite2D"
		spr.texture = tex
		spr.scale = Vector2.ONE
		root_node.add_child(spr)

	var prompt := Label.new()
	prompt.name = "TabletPrompt"
	prompt.text = "[↑ / E] 조사"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.position = Vector2(-50.0, -40.0)
	prompt.size = Vector2(100.0, 20.0)
	prompt.add_theme_font_override("font", FONT_REGULAR)
	prompt.add_theme_font_size_override("font_size", 10)
	prompt.add_theme_color_override("font_color", Color(0.549, 0.949, 0.894, 1.0))
	prompt.visible = false
	prompt.modulate.a = 0.0
	root_node.add_child(prompt)
	_tablet_prompt = prompt

	_tablet_layer = CanvasLayer.new()
	_tablet_layer.name = "TabletUiLayer"
	_tablet_layer.layer = 98
	add_child(_tablet_layer)

	var panel := Control.new()
	panel.name = "TabletPanel"
	panel.position = Vector2(310.0, 86.0)
	panel.size = Vector2(660.0, 146.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	panel.draw.connect(_on_tablet_panel_draw.bind(panel))
	_tablet_layer.add_child(panel)
	_tablet_panel = panel


func _on_tablet_panel_draw(panel: Control) -> void:
	var r := Rect2(Vector2.ZERO, panel.size)
	panel.draw_rect(r, Color(0.020, 0.055, 0.082, 0.86))
	panel.draw_rect(r, Color(0.325, 0.659, 0.643, 0.85), false, 1.5)
	var zinfo: Dictionary = GameState.get_pelagos_zone(chapter_number)
	var title := str(zinfo.get("tablet_title", "— 균열 난 유리 비석 —"))
	var lines: Array = zinfo.get("tablet_lines", ["고래가 노래를 멈춘 날, 유리 하늘에 첫 금이 갔다.", "고래의 숨결을 품은 자여, 세 봉인을 넘어 심연으로 내려가라."])
	panel.draw_string(FONT_REGULAR, Vector2(0.0, 34.0), title, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 15, Color(0.549, 0.949, 0.894, 0.95))
	var ly := 72.0
	for ln in lines:
		panel.draw_string(FONT_SERIF, Vector2(24.0, ly), str(ln), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x - 48.0, 20, Color(0.94, 0.98, 0.97, 0.96))
		ly += 34.0


func open_glass_tablet() -> void:
	if _tablet_panel == null:
		return
	_tablet_open = true
	_tablet_panel.visible = true
	_tablet_panel.queue_redraw()


func close_glass_tablet() -> void:
	_tablet_open = false
	if _tablet_panel:
		_tablet_panel.visible = false


func is_tablet_open() -> bool:
	return _tablet_open


func _setup_rival_coralia() -> void:
	if room_id != "ch02_01":
		return
	var floor_y := _get_floor_y()
	var rival_x := 490.0
	var root_node := Node2D.new()
	root_node.name = "RivalCoralia"
	root_node.position = Vector2(rival_x, floor_y - 37.0)
	root_node.z_index = 4
	add_child(root_node)
	_rival_coralia = root_node

	var tex := load("res://assets/sprites/enemies_gothic/rival_coralia_sheet.png") as Texture2D
	if tex:
		var mirror := Sprite2D.new()
		mirror.name = "MirrorSprite"
		mirror.texture = tex
		mirror.region_enabled = true
		mirror.region_rect = Rect2(0, 0, 80, 80)
		mirror.flip_h = true
		mirror.position = Vector2(0.0, 62.0)
		mirror.scale = Vector2(1.0, -0.55)
		mirror.modulate = Color(0.45, 0.72, 0.78, 0.25)
		mirror.z_index = -6
		root_node.add_child(mirror)
		_rival_mirror = mirror

		var spr := Sprite2D.new()
		spr.name = "Sprite2D"
		spr.texture = tex
		spr.region_enabled = true
		spr.region_rect = Rect2(0, 0, 80, 80)
		spr.flip_h = true
		spr.scale = Vector2.ONE
		root_node.add_child(spr)
		_rival_sprite = spr

	var aura := Node2D.new()
	aura.name = "RivalLanternAura"
	aura.z_index = 3
	aura.draw.connect(_draw_rival_lantern_aura.bind(aura))
	root_node.add_child(aura)

	_rival_layer = CanvasLayer.new()
	_rival_layer.name = "RivalUiLayer"
	_rival_layer.layer = 97
	add_child(_rival_layer)

	var rpanel := Control.new()
	rpanel.name = "RivalDialoguePanel"
	rpanel.position = Vector2(280.0, 68.0)
	rpanel.size = Vector2(720.0, 108.0)
	rpanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rpanel.visible = false
	rpanel.draw.connect(_on_rival_panel_draw.bind(rpanel))
	_rival_layer.add_child(rpanel)
	_rival_panel = rpanel


func _draw_rival_lantern_aura(aura: Node2D) -> void:
	var lx := floorf(-14.0)
	var ly := floorf(12.0)
	var pearl_col := Color(0.549, 0.949, 0.894, 0.28)
	var r_sq := 22 * 22
	var dense_sq := int(float(r_sq) * 0.30)
	for dy in range(-22, 23, 2):
		for dx in range(-22, 23, 2):
			var d2 := dx * dx + dy * dy
			if d2 <= r_sq and (d2 < dense_sq or (((dx + dy) & 2) == 0)):
				aura.draw_rect(Rect2(lx + float(dx), ly + float(dy), 1.0, 1.0), pearl_col)


func _on_rival_panel_draw(rpanel: Control) -> void:
	var r := Rect2(Vector2.ZERO, rpanel.size)
	rpanel.draw_rect(r, Color(0.020, 0.055, 0.082, 0.84))
	rpanel.draw_rect(r, Color(0.325, 0.659, 0.643, 0.85), false, 1.5)
	var enc: Dictionary = GameState.get_pelagos_rival_encounter("coralia_first")
	var speaker := str(enc.get("speaker", "산호의 정령 · 코랄리아 (라이벌)"))
	var line := str(enc.get("line", "\"꺼져가는 공명의 빛을 품고 어디까지 내려가려는가, 작은 나그네여.\""))
	rpanel.draw_string(FONT_REGULAR, Vector2(0.0, 34.0), speaker, HORIZONTAL_ALIGNMENT_CENTER, rpanel.size.x, 15, Color(0.910, 0.490, 0.420, 0.96))
	rpanel.draw_string(FONT_SERIF, Vector2(20.0, 74.0), line, HORIZONTAL_ALIGNMENT_CENTER, rpanel.size.x - 40.0, 20, Color(0.94, 0.98, 0.97, 0.96))


func is_rival_dialogue_visible() -> bool:
	return _rival_panel != null and _rival_panel.visible


func _setup_water_reflection() -> void:
	# Phase 4-1.8: WebGL2-safe Z-layered Water Reflection (NO BackBufferCopy, NO hint_screen_texture)
	# Z-order: WaterBackdrop (-5) < MirrorSprite (-2) < WaterReflection shimmer (-1) < floor_ch0X (0)
	var floor_y := _get_floor_y()
	var backdrop_col := Color("051118")
	var water_tint := Color(0.086, 0.141, 0.157, 1.0)
	var surface_col := Color("8CA49E")
	var tint_str := 0.56
	var alpha_top := 0.24

	if chapter_number == 2:
		backdrop_col = Color("07080D")
		water_tint = Color(0.067, 0.078, 0.106, 1.0)
		surface_col = Color("8C7242")
		tint_str = 0.64
		alpha_top = 0.22
	elif chapter_number == 3:
		backdrop_col = Color("0A0810")
		water_tint = Color(0.086, 0.071, 0.118, 1.0)
		surface_col = Color("9E9688")
		tint_str = 0.66
		alpha_top = 0.22

	var backdrop := ColorRect.new()
	backdrop.name = "WaterBackdrop"
	backdrop.z_index = -5
	backdrop.position = Vector2(0.0, floor_y)
	backdrop.size = Vector2(float(room_width), 140.0)
	backdrop.color = backdrop_col
	add_child(backdrop)

	var reflection := ColorRect.new()
	reflection.name = "WaterReflection"
	reflection.z_index = -1
	reflection.position = Vector2(0.0, floor_y + 14.0)
	reflection.size = Vector2(float(room_width), 126.0)
	reflection.color = Color(water_tint.r, water_tint.g, water_tint.b, 0.35)
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("tint_color", water_tint)
	mat.set_shader_parameter("surface_line_color", surface_col)
	mat.set_shader_parameter("tint_strength", tint_str)
	mat.set_shader_parameter("reflection_alpha_top", alpha_top)
	mat.set_shader_parameter("reflection_alpha_bottom", 0.52)
	if chapter_number == 3:
		mat.set_shader_parameter("wave_amp_x", 0.0028)
	elif chapter_number == 1 and is_boss_room:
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

	_post_fx_rect = ColorRect.new()
	_post_fx_rect.name = "DeathMonoRect"
	_post_fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_fx_rect.visible = false
	_post_fx_mat = ShaderMaterial.new()
	_post_fx_mat.shader = DEATH_MONO_SHADER
	_post_fx_mat.set_shader_parameter("saturation", 1.0)
	_post_fx_mat.set_shader_parameter("chroma_offset", 0.0)
	_post_fx_mat.set_shader_parameter("vignette_strength", 0.0)
	_post_fx_rect.material = _post_fx_mat
	_post_fx_layer.add_child(_post_fx_rect)


## 구 벤치 창(BenchOverlay)을 쓰는 방인지 여부. PELAGOS 방은 BenchMenu를 쓰므로 false로 바꾼다.
func _uses_legacy_bench_overlay() -> bool:
	return true


func _setup_overlays() -> void:
	_memory_overlay = MEMORY_OVERLAY_SCENE.instantiate()
	add_child(_memory_overlay)
	_memory_overlay.overlay_closed.connect(_sync_modal_pause)

	_settings_overlay = SETTINGS_OVERLAY_SCENE.instantiate()
	add_child(_settings_overlay)
	_settings_overlay.overlay_closed.connect(_sync_modal_pause)

	if _uses_legacy_bench_overlay():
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
	if camera != null and not (camera is PelagosCamera):
		camera.set_script(PELAGOS_CAMERA_SCRIPT)
	HitFeel.register_camera(camera)
	camera.zoom = BASE_CAMERA_ZOOM
	RoomManager.setup_camera_limits(camera, room_width, room_height)
	var bottom_lim := _get_camera_bottom_limit()
	camera.limit_bottom = bottom_lim
	if camera is PelagosCamera:
		var pcam := camera as PelagosCamera
		pcam.configure_room(room_width, room_height, bottom_lim)
		pcam.snap_to_target(_get_camera_follow_target(), float(player.facing))
	else:
		var half_w := 640.0 / BASE_CAMERA_ZOOM.x
		var half_h := 360.0 / BASE_CAMERA_ZOOM.y
		var cx := clampf(player.global_position.x, half_w, maxf(half_w, float(room_width) - half_w))
		var cy := clampf(player.global_position.y + 8.0, half_h, maxf(half_h, float(bottom_lim) - half_h))
		camera.global_position = Vector2(cx, cy)


## 카메라가 내려갈 수 있는 가장 낮은 y. 기본은 바닥 + 44px이다.
func _get_camera_bottom_limit() -> int:
	# 하단 한계가 화면 높이(720 / 배율)보다 작으면 카메라가 위로 밀려 방 위쪽 빈 공간이 드러나므로 최소 한 화면 높이를 보장한다
	var view_h := int(ceilf(720.0 / BASE_CAMERA_ZOOM.y))
	return mini(room_height, maxi(int(_get_floor_y() + 44.0), view_h))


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
			_bench_prompt.visible = false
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


# Phase 7-12: 카메라가 따라갈 목표. 탐험 방은 주인공 위치 그대로, 보스방은 보스 쪽으로 가로만 당긴다.
# 보스가 없거나 쓰러졌으면(is_defeated == true) 주인공 위치로 돌아간다.
# is_defeated가 없는 옛 보스는 get()이 null을 돌려주므로 bool()로 바꾸지 않고 == true로 비교한다.
func _get_camera_follow_target() -> Vector2:
	var p := player.global_position
	if not is_boss_room:
		return p
	var boss := _find_boss_node() as Node2D
	if boss == null or not is_instance_valid(boss) or boss.get("is_defeated") == true:
		return p
	var mid_x := lerpf(p.x, boss.global_position.x, BOSS_FRAME_PULL)
	var x := clampf(mid_x, p.x - BOSS_FRAME_PLAYER_KEEP, p.x + BOSS_FRAME_PLAYER_KEEP)
	return Vector2(x, p.y)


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
	if _post_fx_rect:
		_post_fx_rect.visible = _is_death_sequence or allow_chroma


func _on_shake_scale_changed(_new_scale: float) -> void:
	_refresh_chroma_aberration()


func _on_boss_defeat_cinematic_finished(clear_cutscene_id: String, ch_num: int) -> void:
	if not GameState.is_cutscene_seen(clear_cutscene_id):
		GameState.mark_cutscene_seen(clear_cutscene_id)
		if _boss_cinematic:
			_boss_cinematic.play_seal_vision(ch_num, player, camera)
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
	var bench_open: bool = _bench_overlay != null and _bench_overlay.is_open
	return _memory_overlay.is_open or _settings_overlay.is_open or bench_open or _map_overlay.is_open or demo_open


func _sync_modal_pause() -> void:
	var any_open := is_any_modal_open()
	get_tree().paused = any_open
	if is_instance_valid(player):
		var boss_cine_playing := _boss_cinematic != null and _boss_cinematic.is_playing()
		var story_open := _cinematic_story != null and bool(_cinematic_story.get("is_open"))
		player.input_locked = any_open or boss_cine_playing or story_open or RoomManager.is_transitioning()
	_refresh_interact_prompt()


func _refresh_interact_prompt() -> void:
	if _hud == null or not _hud.has_method("set_interact_prompt"):
		return
	var hide_prompt := is_any_modal_open() or _tablet_open or _is_death_sequence or RoomManager.is_transitioning()
	if not hide_prompt and _boss_cinematic != null and _boss_cinematic.is_playing():
		hide_prompt = true
	if hide_prompt:
		_hud.call("set_interact_prompt", "", false)
		return
	if _near_bench:
		_hud.call("set_interact_prompt", "[E / ↑] 심해 벤치", true)
	elif _near_tablet:
		_hud.call("set_interact_prompt", "[↑ / E] 유리 비석 조사", true)
	else:
		_hud.call("set_interact_prompt", "", false)


func _on_memory_overlay_requested(chapter_index: int, page_index: int) -> void:
	if is_any_modal_open():
		return
	if _memory_overlay.open_page(chapter_index, page_index):
		_sync_modal_pause()


func _on_bench_interact_requested(bench_room_id: String) -> void:
	if is_any_modal_open() or _bench_overlay == null:
		return
	_bench_overlay.open_bench(bench_room_id)
	_sync_modal_pause()


func _on_player_died() -> void:
	_is_death_sequence = true
	_lane_flatline = true
	_respawn_timer = 1.4
	if _post_fx_rect:
		_post_fx_rect.visible = true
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
	# 사망 연출에서도 BASE_CAMERA_ZOOM(1.0)을 그대로 유지한다 (배율 트윈 없음)


func reset_death_visuals() -> void:
	_is_death_sequence = false
	_lane_flatline = false
	_respawn_timer = 0.0
	if is_instance_valid(camera):
		camera.zoom = BASE_CAMERA_ZOOM
		if camera is PelagosCamera and is_instance_valid(player):
			(camera as PelagosCamera).snap_to_target(_get_camera_follow_target(), float(player.facing))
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
	_mist_redraw_accum += delta
	if _mist_draw_node != null and _mist_redraw_accum >= 0.16:
		_mist_redraw_accum = 0.0
		_mist_draw_node.queue_redraw()

	var now_trans := RoomManager.is_transitioning()
	if _was_transitioning and not now_trans:
		_sync_modal_pause()
	_was_transitioning = now_trans

	if is_boss_room and chapter_number == 2:
		_gear_angle -= delta * (1.2 if _boss_phase >= 2 else 0.55)
	if _ecg_spike > 0.0:
		_ecg_spike = maxf(0.0, _ecg_spike - delta * 2.4)

	if is_instance_valid(player) and is_instance_valid(camera) and (_boss_cinematic == null or not _boss_cinematic.is_playing()):
		if camera is PelagosCamera:
			(camera as PelagosCamera).follow_target(_get_camera_follow_target(), float(player.facing), delta, player.velocity.x)
		else:
			var half_w := 640.0 / maxf(1.0, camera.zoom.x)
			var half_h := 360.0 / maxf(1.0, camera.zoom.y)
			var max_y := maxf(half_h, float(camera.limit_bottom) - half_h)
			var target_x := clampf(player.global_position.x, half_w, maxf(half_w, float(room_width) - half_w))
			var target_y := clampf(player.global_position.y + 8.0, half_h, max_y)
			var alpha := 1.0 - exp(-7.5 * delta)
			camera.global_position.x = lerpf(camera.global_position.x, target_x, alpha)
			camera.global_position.y = lerpf(camera.global_position.y, target_y, alpha)

	if _glass_tablet != null and is_instance_valid(player):
		var dx := absf(player.global_position.x - _glass_tablet.position.x)
		var dy := absf(player.global_position.y - _get_tablet_floor_y())
		_near_tablet = dx <= 48.0 and dy <= 76.0
		if _tablet_prompt:
			_tablet_prompt.visible = false
		if _tablet_open and dx > 68.0:
			close_glass_tablet()

	if _rival_coralia != null:
		var rcol := int(_lane_time * 5.0) % 4
		if _rival_sprite:
			_rival_sprite.region_rect = Rect2(rcol * 80, 0, 80, 80)
		if _rival_mirror:
			_rival_mirror.region_rect = Rect2(rcol * 80, 0, 80, 80)
		if is_instance_valid(player) and _rival_panel != null:
			var rdx := absf(player.global_position.x - _rival_coralia.position.x)
			if rdx <= 92.0:
				_rival_dialogue_shown = true
				_rival_panel.visible = not is_any_modal_open()
			elif _rival_dialogue_shown and rdx > 136.0:
				_rival_panel.visible = false

	if _bench_prompt != null:
		_bench_prompt.visible = false
		_bench_prompt_alpha = 0.0
	_refresh_interact_prompt()

	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			reset_death_visuals()
			RoomManager.respawn_player()

	queue_redraw()


## 지도·설정을 지금 열어도 되는지 확인한다. 사망·방 전환·보스 연출·스토리 컷 중에는 열지 않는다.
func _can_open_world_modal() -> bool:
	if is_any_modal_open() or RoomManager.is_transitioning():
		return false
	if _is_death_sequence or (is_instance_valid(player) and player.is_dead):
		return false
	if _boss_cinematic != null and _boss_cinematic.is_playing():
		return false
	if _cinematic_story != null and bool(_cinematic_story.get("is_open")):
		return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _tablet_open and (event.is_action_pressed("pause") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")):
		close_glass_tablet()
		get_viewport().set_input_as_handled()
		return
	if _near_tablet and not is_any_modal_open():
		var key_ev := event as InputEventKey
		var pressed_e: bool = key_ev != null and key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_E
		if event.is_action_pressed("move_up") or pressed_e:
			if _tablet_open:
				close_glass_tablet()
			else:
				open_glass_tablet()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("toggle_shake"):
		HitFeel.cycle_shake_scale()
	elif event.is_action_pressed("toggle_map"):
		if _can_open_world_modal():
			_map_overlay.open_map()
			_sync_modal_pause()
	elif event.is_action_pressed("pause"):
		if _can_open_world_modal():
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
	var gothic_edge := Color("8CA49E") if chapter_number == 1 else (Color("8C7242") if chapter_number == 2 else Color("9E9688"))

	# Ch2 Boss reactive background: reverse-rotating brass clock gears
	if is_boss_room and chapter_number == 2:
		var gear_col := Color(0.68, 0.56, 0.36, 0.16 if _boss_phase < 2 else 0.28)
		_draw_reverse_clock_gear(Vector2(w * 0.5, floor_y - 230.0), 155.0, 12, gear_col)
		_draw_reverse_clock_gear(Vector2(w * 0.22, floor_y - 160.0), 82.0, 8, gear_col)

	# WaterBackdrop (z=-5) renders the deep abyssal water base so MirrorSprite (z=-2) stays clearly visible.

	# Non-neon floor accent (death flatline or Ch3 Boss reactive ECG only; regular rooms use floor_ch0X.png)
	if _lane_flatline:
		draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(0.84, 0.86, 0.88, 0.72), 1.8, true)
	elif chapter_number == 3 and is_boss_room:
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
		var ecg_col := Color(0.82, 0.34, 0.52, 0.85) if (_boss_phase >= 2 or _ecg_spike > 0.2) else Color(gothic_edge.r, gothic_edge.g, gothic_edge.b, 0.65)
		draw_polyline(pts, ecg_col, 2.2, true)

	# Draw gothic memory window bench (platforms & pogo spikes use crisp pixel sprites in GothicTiles)
	for child in get_children():
		if child is Area2D and child.name == "BenchArea":
			var bp: Vector2 = (child as Area2D).position
			draw_rect(Rect2(bp.x - 32.0, bp.y, 64.0, 6.0), Color(0.72, 0.60, 0.42, 0.96))
			draw_line(Vector2(bp.x - 24.0, bp.y + 6.0), Vector2(bp.x - 24.0, floor_y), Color(0.32, 0.34, 0.38, 0.92), 3.5)
			draw_line(Vector2(bp.x + 24.0, bp.y + 6.0), Vector2(bp.x + 24.0, floor_y), Color(0.32, 0.34, 0.38, 0.92), 3.5)
			draw_circle(Vector2(bp.x, bp.y - 22.0), 18.0, Color(0.91, 0.66, 0.32, 0.16))

	if _barrier_active:
		draw_rect(Rect2(0.0, 0.0, 20.0, floor_y), Color(gothic_edge.r, gothic_edge.g, gothic_edge.b, 0.22))
		draw_line(Vector2(20.0, 0.0), Vector2(20.0, floor_y), Color(0.86, 0.88, 0.86, 0.78), 2.4, true)

	if left_target_room != "" and not _barrier_active:
		draw_rect(Rect2(0.0, floor_y - 165.0, 14.0, 165.0), Color(gothic_edge.r, gothic_edge.g, gothic_edge.b, 0.12))
	if right_target_room != "" and not _right_exit_locked:
		draw_rect(Rect2(w - 14.0, floor_y - 165.0, 14.0, 165.0), Color(gothic_edge.r, gothic_edge.g, gothic_edge.b, 0.12))
