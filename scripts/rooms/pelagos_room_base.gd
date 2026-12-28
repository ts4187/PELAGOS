extends "res://scripts/rooms/ch01_room_base.gd"

## PELAGOS Phase 5-2b / 5-3 Room Base (4-Zone 16-Room Non-Linear Ant-Nest: z00_01 ~ z05_04).
## Phase 7-1: z00 등대 항구와 z01 유리 회랑은 2D 잉크·셀(1280x720, zoom=1.0, Linear) 에셋으로 조립한다.
## 나머지 구역은 교체 전까지 구 픽셀 배경을 2배로 키워 화면을 채운다.
## Inherits scale=1.0 world assets, hanging chain platforms,
## WebGL2-safe water reflection, and non-blocking AreaBanner.
## Adds:
## - 4-zone deep-sea backgrounds (z00_harbor, ch01, z04_kelp, z05_jellyfish)
## - ZERO legacy hospital/pool props; grounded deep-sea props & memory_shrine_pedestal
## - Silksong BenchMenu (bench_deep_sea.png) & ★ Final Seal Door (final_seal_door.png)
## - 4-way non-linear exits, 2 one-way shortcut levers, Tide Dash Gate, NPCs & Glass Tablets
## - Boss wiring for Nautilarch (z01_05), Coralia (z04_04), and Pelagia ✦1st Seal (z05_04)

const BENCH_MENU_SCENE := preload("res://scenes/ui/BenchMenu.tscn")
const SAFE_GROUND_TRACKER := preload("res://scripts/rooms/safe_ground_tracker.gd")
# 아래 출구 구멍의 기본 반폭. 방마다 다르면 bottom_well_width로 정한다
const WELL_HALF_WIDTH := 56.0

# "ink"는 2D 잉크·셀 시트 경로. "ink"가 있는 NPC는 잉크셀만 쓰고 도트로 돌아가지 않는다 (7-6 D-1).
# 7-4 3단계부터 브론도 잉크셀이라 지금은 모든 NPC가 "ink"만 쓴다. 아래 _setup_pelagos_npc의 구 픽셀 경로("base")를 타는 NPC는 없다.
const NPC_ASSET_MAP := {
	"orphe": {"ink": "res://assets/inkcel/npcs/npc_orphe_idle_4f.png"},
	"kyle_hub": {"ink": "res://assets/inkcel/npcs/npc_kyle_idle_4f.png"},
	"kyle_canyon": {"ink": "res://assets/inkcel/npcs/npc_kyle_idle_4f.png"},
	"cornel": {"ink": "res://assets/inkcel/npcs/npc_cornel_idle_4f.png"},
	"bron": {"ink": "res://assets/inkcel/npcs/npc_bron_idle_4f.png"},
	"serena": {"ink": "res://assets/inkcel/npcs/npc_serena_idle_4f.png"},
}

# === 2D 잉크·셀 구역(z00 항구, z01 유리 회랑) 에셋 ===
const INKCEL_ZONE_BG := {
	"z00": ["res://assets/inkcel/backgrounds/z00_harbor_far.png", "res://assets/inkcel/backgrounds/z00_harbor_mid.png"],
	"z01": ["res://assets/inkcel/backgrounds/z01_corridor_far.png", "res://assets/inkcel/backgrounds/z01_corridor_mid.png"],
}
# === 방 하나에만 따로 그린 3층 잉크 배경 (7-7 Maaot 시험: z04_01 발광 안개 온실) ===
# 원경(far)·중경(mid)·근경(near)을 Parallax2D 3장으로 깐다. 중경 그림에 바닥·덩굴 발판·우물 구멍이 이미 그려져 있다.
# flower_foot: 꽃 한 칸(128x128) 안에서 줄기 밑동이 닿는 점. 이 점을 바닥 윗면(y=585)에 맞춘다.
# z04_01은 이제 씬 파일(Z04Room01Gate.tscn)에 InkFar·InkMid·InkNear·EditableProps를 직접 배치해 에디터에서 옮긴다.
# 아래 값은 씬에서 InkFar 노드를 지웠을 때만 쓰는 예비 경로다.
const INKCEL_ROOM_LAYERS := {
	"z04_01": {
		"far": "res://assets/inkcel/backgrounds/maaot_pilot/z04_01_far.png",
		"mid": "res://assets/inkcel/backgrounds/maaot_pilot/z04_01_mid.png",
		"near": "res://assets/inkcel/backgrounds/maaot_pilot/z04_01_near.png",
		"flower": "res://assets/inkcel/backgrounds/maaot_pilot/z04_blue_flower_8f.png",
		"flower_frames": 8,
		"flower_fps": 7.0,
		"flower_foot": Vector2(120.0, 126.0),
		"flower_xs": [240.0, 820.0, 1180.0],
	},
}
# 아직 구 픽셀 배경을 쓰는 구역의 위쪽에 더해 줄 은은한 심해 빛 색
const LEGACY_ZONE_GLOW := {
	"z04": Color("12403F"),
	"z05": Color("1A2C52"),
	"z08": Color("22305A"),
	"z11": Color("45201A"),
	"z09": Color("1D3350"),
	"z13": Color("122B4A"),
}
const INKCEL_BENCH := "res://assets/inkcel/props/bench_deep_sea.png"
const INKCEL_ARCHIVE := "res://assets/inkcel/props/harbor_glass_archive.png"
const INKCEL_TABLET := "res://assets/inkcel/props/glass_tablet.png"
const INKCEL_WELL_FRAME := "res://assets/inkcel/props/harbor_well_frame.png"
const INKCEL_LEVER := "res://assets/inkcel/props/shortcut_lever.png"
const INKCEL_SEAL_DOOR := "res://assets/inkcel/props/final_seal_door.png"
const INKCEL_VIEW := Vector2(1280.0, 720.0)
const INKCEL_NPC_FRAME := 192
const INKCEL_NPC_COLS := 4
# 스프라이트 중심에서 바닥에 닿는 줄까지의 거리(px). 중심 Y = 바닥 윗면 - 이 값
const INKCEL_NPC_FOOT := 80.0
const INKCEL_BENCH_FOOT := 60.0
const INKCEL_ARCHIVE_FOOT := 92.0
const INKCEL_TABLET_FOOT := 68.0
const INKCEL_WELL_FRAME_FOOT := 60.0
const INKCEL_LEVER_FOOT := 52.0
const INKCEL_SEAL_DOOR_FOOT := 116.0
# 발판은 중경 그림의 돌바닥 앞면(y 602~646)을 잘라 쓴다
const INKCEL_LEDGE_SRC_Y := 602.0
const INKCEL_LEDGE_H := 44.0
# 우물 뒤쪽에 남겨 두는 돌바닥 폭. 우물 프레임 기둥이 이 위에 선다
const INKCEL_WELL_BACK_LIP := 12.0
const NPC_TALK_RANGE := 68.0
# === 7-14 1차 회색 지형판 임시 색 (2차에서 그림으로 바꾼다) ===
const BLOCKOUT_GROUND := Color("6F8791")
const BLOCKOUT_LEDGE := Color("3E8E8A")
const BLOCKOUT_BACK := Color("1D4653")

const FORBIDDEN_LEGACY_PROPS := [
	"ecg_monitor",
	"iv_stand",
	"ward_curtain",
	"folded_towel",
	"chart_stand",
	"starting_block",
	"pool_ladder",
	"empty_chair",
	"wall_clock",
	"giant_gear",
]

@export var pelagos_zone_key: String = "z00"
@export var top_target_room: String = ""
@export var top_target_spawn: String = "FromBottom"
@export var bottom_target_room: String = ""
@export var bottom_target_spawn: String = "FromTop"
@export var top_shortcut_id: String = ""
@export var left_shortcut_id: String = ""
@export var right_shortcut_id: String = ""
@export var bottom_shortcut_id: String = ""
@export var shortcut_lever_id: String = ""
@export var shortcut_lever_pos: Vector2 = Vector2.ZERO
@export var tablet_id: String = ""
@export var tablet_x: float = 340.0
@export var npc_id: String = ""
@export var npc_x: float = 280.0
@export var second_npc_id: String = ""
@export var second_npc_x: float = 0.0
@export var glass_archive_x: float = -1.0
@export var has_final_seal_door: bool = false
@export var final_seal_door_x: float = 780.0
@export var has_dash_gate: bool = false
@export var dash_gate_x: float = 520.0
@export var has_thermal_vent: bool = false
@export var thermal_vent_xs: Array[float] = []
@export var thermal_vent_height: float = 290.0
@export var has_whale_rib_arch: bool = false
@export var has_truth_mural: bool = false
@export var truth_mural_x: float = 640.0
@export var has_ending_altar: bool = false
@export var ending_altar_x: float = 1140.0
@export_group("방 안 높낮이 (7-14)")
## 아래 값은 모두 바닥 윗면 y(px). -1이면 쓰지 않는다: main_floor_y는 "방 높이 - 135", 물건들은 main_floor_y를 따른다.
@export var main_floor_y: float = -1.0
@export var tablet_floor_y: float = -1.0
@export var npc_floor_y: float = -1.0
@export var second_npc_floor_y: float = -1.0
@export var glass_archive_floor_y: float = -1.0
@export var bench_floor_y: float = -1.0
@export var fragment_floor_y: float = -1.0
@export var final_seal_door_floor_y: float = -1.0
## 카메라 아래 한계 y(px). 0이면 예전 규칙(바닥 + 44)을 쓴다.
@export var camera_bottom_y: int = 0
## 아래 출구 구멍의 폭(px). 잠긴 문(BottomShaftGate)도 이 폭으로 막는다.
@export var bottom_well_width: float = WELL_HALF_WIDTH * 2.0
## 켜면 땅·발판·배경을 단색 임시 도형으로 그린다 (1차 회색 지형판).
@export var gray_blockout: bool = false

var _bench_menu: CanvasLayer = null
var _late_features: PelagosLateFeatures = null
var _final_seal_door: Node2D = null
var _seal_glyph_node: Node2D = null
var _dash_gate_body: StaticBody2D = null
var _bottom_shaft_gate: StaticBody2D = null
var _lever_node: Node2D = null
var _near_lever: bool = false
var _npcs: Array[Dictionary] = []
var _active_npc: Dictionary = {}
var _npc_panel: Control = null
var _npc_talk_open: bool = false
var _safe_ground: Node = null


func _ready() -> void:
	# 비석은 super._ready() 안에서 만들어지므로, 에디터에서 옮긴 기준점 위치를 그보다 먼저 읽어 둔다.
	_sync_editor_anchors()
	super._ready()
	if show_chapter_intro:
		var zinfo: Dictionary = GameState.get_pelagos_zone_by_id(pelagos_zone_key)
		if not zinfo.is_empty():
			GameState.zone_banner_requested.emit(str(zinfo.get("name", "PELAGOS")), str(zinfo.get("depth_subtitle", "")))
	_setup_pelagos_interactables()
	_refresh_pelagos_gates()
	_setup_spike_fields()
	# super._ready()에서 _setup_gothic_props()·_setup_boss_room_if_needed()가 끝난 뒤 제단 상태를 맞춘다.
	_apply_boss_reward_altar_gate()


func _get_floor_y() -> float:
	return main_floor_y if main_floor_y >= 0.0 else super._get_floor_y()


## 물건별 바닥 높이. 따로 정하지 않은 물건(-1)은 방의 기본 바닥에 선다.
func _prop_floor_y(own_floor_y: float) -> float:
	return own_floor_y if own_floor_y >= 0.0 else _get_floor_y()


func _get_tablet_floor_y() -> float:
	return _prop_floor_y(tablet_floor_y)


func _get_camera_bottom_limit() -> int:
	return mini(room_height, camera_bottom_y) if camera_bottom_y > 0 else super._get_camera_bottom_limit()


func _get_well_half_width() -> float:
	return bottom_well_width * 0.5


## 7-14: 방에 가시밭(SpikeField)이 있으면 안전한 땅을 기억하는 노드를 붙인다. 가시밭이 없는 방은 아무것도 하지 않는다.
func _setup_spike_fields() -> void:
	var spikes: Array[Node] = []
	for child in get_children():
		if child.is_in_group("spike_field"):
			spikes.append(child)
	if spikes.is_empty():
		return
	_safe_ground = SAFE_GROUND_TRACKER.new()
	_safe_ground.name = "SafeGroundTracker"
	add_child(_safe_ground)
	_safe_ground.call("setup", self, player, spikes)


func snap_camera_to_player() -> void:
	if camera is PelagosCamera:
		(camera as PelagosCamera).snap_to_target(_get_camera_follow_target(), float(player.facing))


func _sync_modal_pause() -> void:
	super._sync_modal_pause()
	# 가시에서 막 돌아온 0.3초 동안은 창을 여닫아도 조작 잠금을 유지한다
	if _safe_ground != null and bool(_safe_ground.call("is_locked")) and is_instance_valid(player):
		player.input_locked = true


## 7-2: z04_04 쌍단검 제단은 코랄리아 1차전을 이긴 뒤에만 나타난다.
## 격파 전에는 제단·받침대를 숨기고 PROCESS_MODE_DISABLED로 물리에서 빼서 닿아도 줍지 못하게 한다.
## 격파 후에는 다시 켜되, 이미 주운 무기라면 memory_fragment.gd가 정한 '획득 완료(숨김)' 상태를 지킨다.
func _apply_boss_reward_altar_gate() -> void:
	if room_id != "z04_04":
		return
	var altar := get_node_or_null("WeaponAltarDagger") as Node2D
	if altar == null:
		return
	var defeated := GameState.is_boss_defeated(boss_id)
	if defeated:
		altar.process_mode = Node.PROCESS_MODE_INHERIT
		altar.visible = not bool(altar.get("_collected"))
	else:
		altar.visible = false
		altar.process_mode = Node.PROCESS_MODE_DISABLED
	var ped := altar.get_meta("pedestal", null) as Node2D
	if is_instance_valid(ped):
		ped.visible = defeated


func _exit_tree() -> void:
	if is_instance_valid(_mist_draw_node):
		var mist_cb := Callable(self, "_draw_parallax_mist").bind(_mist_draw_node)
		if _mist_draw_node.draw.is_connected(mist_cb):
			_mist_draw_node.draw.disconnect(mist_cb)
	super._exit_tree()


## 이 구역을 2D 잉크·셀 에셋으로 그릴지 여부. INKCEL_ZONE_BG에 등록된 구역(z00·z01)은 잉크셀만 쓰고 도트로 돌아가지 않는다 (7-6 D-1).
func _is_inkcel_zone() -> bool:
	return INKCEL_ZONE_BG.has(pelagos_zone_key)


## 이 방만 따로 그린 3층 잉크 배경(INKCEL_ROOM_LAYERS)을 쓰는지 여부. 쓰면 구 픽셀 배경·바닥·발판 그림·물 반사·도트 소품을 모두 만들지 않는다.
func _has_inkcel_room_layers() -> bool:
	return INKCEL_ROOM_LAYERS.has(room_id) or _has_scene_ink_layers()


## 씬 파일 안에 3층 잉크 배경(InkFar 등)을 에디터로 직접 배치해 두었는지 여부. 그렇다면 코드는 배경·꽃을 새로 만들지 않는다.
func _has_scene_ink_layers() -> bool:
	return get_node_or_null("InkFar") is Parallax2D


## 에디터 배치용 기준점(EditableProps/TabletAnchor·DashGateAnchor)의 x 위치를 실제 비석·대시문 위치로 옮기고,
## 에디터에서만 보이던 미리보기 그림(EditorPreview)은 숨겨 실제 물체와 두 번 겹쳐 보이지 않게 한다.
## y는 쓰지 않는다: 비석·대시문은 언제나 바닥 윗면(y=585)에 선다.
func _sync_editor_anchors() -> void:
	var tablet_anchor := get_node_or_null("EditableProps/TabletAnchor") as Node2D
	if tablet_anchor != null:
		tablet_x = tablet_anchor.position.x
		_hide_editor_preview(tablet_anchor)
	var gate_anchor := get_node_or_null("EditableProps/DashGateAnchor") as Node2D
	if gate_anchor != null:
		dash_gate_x = gate_anchor.position.x
		_hide_editor_preview(gate_anchor)


func _hide_editor_preview(anchor: Node2D) -> void:
	var preview := anchor.get_node_or_null("EditorPreview") as CanvasItem
	if preview != null:
		preview.visible = false


func _add_inkcel_sprite(parent: Node, node_name: String, path: String, pos: Vector2, z: int) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = node_name
	spr.texture = load(path) as Texture2D
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.scale = Vector2.ONE
	spr.position = pos
	spr.z_index = z
	parent.add_child(spr)
	return spr


## 아직 잉크셀 배경이 없는 구역(7-2·맵 2단계 교체 전)의 구 픽셀 원경·중경. 잉크셀 구역(z00·z01)은 INKCEL_ZONE_BG가 맡는다.
func _get_zone_bg_paths() -> Array[String]:
	match pelagos_zone_key:
		"z04":
			return ["res://assets/backgrounds/z04_kelp_far.png", "res://assets/backgrounds/z04_kelp_mid.png"]
		"z05":
			return ["res://assets/backgrounds/z05_jellyfish_far.png", "res://assets/backgrounds/z05_jellyfish_mid.png"]
		"z08":
			return ["res://assets/backgrounds/z08_cathedral_far.png", "res://assets/backgrounds/z08_cathedral_mid.png"]
		"z11":
			return ["res://assets/backgrounds/z11_forge_far.png", "res://assets/backgrounds/z11_forge_mid.png"]
		"z09":
			return ["res://assets/backgrounds/z09_graveyard_far.png", "res://assets/backgrounds/z09_graveyard_mid.png"]
		"z13":
			return ["res://assets/backgrounds/z13_trench_far.png", "res://assets/backgrounds/z13_trench_mid.png"]
		_:
			push_error("PELAGOS: 배경이 정해지지 않은 구역입니다: %s" % pelagos_zone_key)
			return []


func _get_zone_abyss_color() -> Color:
	match pelagos_zone_key:
		"z04":
			return Color("07191A")
		"z05":
			return Color("09101E")
		"z08":
			return Color("101322")
		"z11":
			return Color("1A100E")
		"z09":
			return Color("0C101C")
		"z13":
			return Color("04070D")
		_:
			return Color("07151C")


func _get_bottom_well_x() -> float:
	if bottom_target_room == "":
		return -1.0
	var bottom_exit := get_node_or_null("BottomExit") as Area2D
	if bottom_exit == null:
		return -1.0
	return bottom_exit.position.x


func _setup_parallax_layers() -> void:
	# Upper deep-sea backdrop behind ParallaxBackground (layer=-11) so climbing never reveals empty void
	var sky_layer := CanvasLayer.new()
	sky_layer.name = "SkyBackdropLayer"
	sky_layer.layer = -11
	var sky_rect := ColorRect.new()
	sky_rect.name = "UpperAbyssRect"
	sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_rect.color = BLOCKOUT_BACK if gray_blockout else _get_zone_abyss_color()
	sky_layer.add_child(sky_rect)
	add_child(sky_layer)

	if _has_inkcel_room_layers():
		_setup_inkcel_room_layers()
		return  # 구 픽셀 배경(ParallaxBackground)·위쪽 구역색 빛(LEGACY_ZONE_GLOW)·물안개는 만들지 않는다

	_parallax_bg = ParallaxBackground.new()
	_parallax_bg.name = "ParallaxBackground"
	_parallax_bg.layer = -10
	_parallax_bg.scroll_ignore_camera_zoom = false
	add_child(_parallax_bg)

	if _is_inkcel_zone():
		_setup_inkcel_zone_layers()
		return

	var paths := _get_zone_bg_paths()
	if paths.size() != 2:
		return
	var far_tex := load(paths[0]) as Texture2D
	var mid_tex := load(paths[1]) as Texture2D
	var floor_y := _get_floor_y()
	# 640x360 픽셀 배경을 정확히 2배로 키워 화면 위쪽 빈틈을 없앤다. 그림 속 바닥선(y=316)은 그대로 바닥 윗면에 맞춘다.
	var bg_scale := Vector2(2.0, 2.0)
	var bg_y := floor_y - 316.0 * bg_scale.y
	var tile_w := maxf(640.0, float(room_width))

	var far_layer := ParallaxLayer.new()
	far_layer.name = "FarArchWindows"
	far_layer.motion_scale = Vector2(0.18, 1.0)
	far_layer.motion_mirroring = Vector2(640.0 * bg_scale.x, 0.0)
	var far_spr := Sprite2D.new()
	far_spr.name = "FarBackdrop"
	far_spr.texture = far_tex
	far_spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	far_spr.centered = false
	far_spr.region_enabled = true
	far_spr.region_rect = Rect2(0.0, 0.0, tile_w, 360.0)
	far_spr.scale = bg_scale
	far_spr.position = Vector2(0.0, bg_y)
	far_spr.z_index = -25
	far_layer.add_child(far_spr)
	_parallax_bg.add_child(far_layer)
	_add_upper_glow_layer()

	var mid_layer := ParallaxLayer.new()
	mid_layer.name = "MidPoolStructure"
	mid_layer.motion_scale = Vector2(0.48, 1.0)
	mid_layer.motion_mirroring = Vector2(640.0 * bg_scale.x, 0.0)
	var mid_spr := Sprite2D.new()
	mid_spr.name = "MidCorridor"
	mid_spr.texture = mid_tex
	mid_spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mid_spr.centered = false
	mid_spr.region_enabled = true
	mid_spr.region_rect = Rect2(0.0, 0.0, tile_w, 360.0)
	mid_spr.scale = bg_scale
	mid_spr.position = Vector2(0.0, bg_y)
	mid_spr.z_index = -15
	mid_layer.add_child(mid_spr)
	_parallax_bg.add_child(mid_layer)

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


## 구 픽셀 원경은 윗부분이 거의 검은색이라, 위에서 스며드는 구역색 빛을 더해(가산 혼합) 새까맣게 비어 보이지 않게 한다.
func _add_upper_glow_layer() -> void:
	var tint: Color = LEGACY_ZONE_GLOW.get(pelagos_zone_key, Color("123A48"))
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 0.85])
	grad.colors = PackedColorArray([tint, Color(tint, 0.55), Color(tint, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 8
	tex.height = 256
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var layer := ParallaxLayer.new()
	layer.name = "UpperGlow"
	layer.motion_scale = Vector2.ZERO  # 화면에 고정
	var spr := Sprite2D.new()
	spr.name = "UpperGlowGradient"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.centered = false
	spr.position = Vector2(-40.0, -40.0)
	spr.scale = Vector2((INKCEL_VIEW.x + 80.0) / 8.0, (INKCEL_VIEW.y + 80.0) / 256.0)
	spr.material = mat
	spr.z_index = -20
	layer.add_child(spr)
	_parallax_bg.add_child(layer)


## 1280x720 원화를 화면 (0,0)~(1280,720)에 1:1로 깐다. 바닥 돌은 중경 그림에 함께 그려져 있다.
func _setup_inkcel_zone_layers() -> void:
	var paths: Array = INKCEL_ZONE_BG[pelagos_zone_key]
	# 원경은 세로로 고정해 화면이 흔들려도 위아래 빈틈이 생기지 않게 하고,
	# 중경은 캐릭터가 딛는 바닥을 포함하므로 월드와 똑같이(1.0) 움직인다.
	var specs := [
		{"layer": "FarArchWindows", "sprite": "FarBackdrop", "path": paths[0], "motion": Vector2(0.18, 0.0), "z": -25},
		{"layer": "MidPoolStructure", "sprite": "MidCorridor", "path": paths[1], "motion": Vector2.ONE, "z": -15},
	]
	if gray_blockout:
		# 회색 지형판: 중경 그림에는 평평한 바닥이 그려져 있어 새 지형과 어긋나므로 먼 배경만 쓴다
		specs.resize(1)
		# 넓은 방(2880px)에서 그림 한 장(1280px)이 모자라 이음새가 보이지 않도록, 남는 폭만큼만 움직이게 속도를 줄인다
		var view_w := INKCEL_VIEW.x / PelagosCamera.FIXED_ZOOM.x
		var travel := maxf(1.0, float(room_width) - view_w)
		var spare := INKCEL_VIEW.x - view_w - 10.0  # 10px은 화면 흔들림 여유
		specs[0]["motion"] = Vector2(minf(0.18, spare / travel), 0.0)
	for spec in specs:
		var layer := ParallaxLayer.new()
		layer.name = str(spec["layer"])
		layer.motion_scale = spec["motion"]
		layer.motion_mirroring = Vector2(INKCEL_VIEW.x, 0.0)
		_parallax_bg.add_child(layer)
		var spr := _add_inkcel_sprite(layer, str(spec["sprite"]), str(spec["path"]), Vector2.ZERO, int(spec["z"]))
		spr.centered = false


## 방 전용 3층 잉크 배경. 세 그림 모두 왼쪽 위를 월드 (0,0)에 맞추고, 카메라가 움직인 거리의 scroll_scale배만큼 따라 움직인다.
## 방 폭 1440·화면 폭 1280이면 카메라는 160px 움직이므로, 원경은 1280+0.2x160=1312, 근경은 1280+1.35x160=1496 폭이면 끝까지 빈틈이 없다.
func _setup_inkcel_room_layers() -> void:
	if _has_scene_ink_layers():
		# 배경·꽃은 씬 파일에 이미 있다(에디터에서 직접 옮기는 방식). 중복 생성하지 않고 꽃만 재생시킨다.
		_play_scene_flowers()
		return
	var spec: Dictionary = INKCEL_ROOM_LAYERS[room_id]
	var layers := [
		# 원경: 화면 뒤쪽 온실 유리·안개. 플레이어·프롭보다 훨씬 뒤.
		{"name": "InkFar", "path": spec["far"], "scroll": Vector2(0.2, 1.0), "z": -30},
		# 중경: 바닥·덩굴 발판·우물 구멍이 그려진 판. 월드와 똑같이(1.0) 움직이고, 비석(z=2)·대시문(z=0)·플레이어(z=5) 뒤.
		{"name": "InkMid", "path": spec["mid"], "scroll": Vector2(1.0, 1.0), "z": -5},
		# 근경: 화면 가장자리의 잎·덩굴. 플레이어 앞(z=10)에서 조금 더 빨리(1.35) 지나간다.
		{"name": "InkNear", "path": spec["near"], "scroll": Vector2(1.35, 1.0), "z": 10},
	]
	for l in layers:
		var px := Parallax2D.new()
		px.name = str(l["name"])
		px.scroll_scale = l["scroll"]
		px.repeat_size = Vector2.ZERO  # 반복하지 않는다 (그림 폭이 카메라 이동 범위를 이미 덮음)
		px.z_index = int(l["z"])
		add_child(px)
		var spr := _add_inkcel_sprite(px, "Art", str(l["path"]), Vector2.ZERO, 0)
		spr.centered = false
	_setup_inkcel_room_flowers(spec)


## 바닥 위에 은은하게 흔들리는 발광 꽃(8칸 루프). 칸마다 시작 그림을 달리해 세 송이가 똑같이 움직이지 않게 한다.
func _setup_inkcel_room_flowers(spec: Dictionary) -> void:
	var tex := load(str(spec["flower"])) as Texture2D
	if tex == null:
		push_error("PELAGOS: 발광 꽃 그림이 없습니다: %s" % spec["flower"])
		return
	var count := int(spec["flower_frames"])
	var cell := Vector2(tex.get_width() / float(count), float(tex.get_height()))
	var frames := SpriteFrames.new()
	frames.set_animation_loop(&"default", true)
	frames.set_animation_speed(&"default", float(spec["flower_fps"]))
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(Vector2(cell.x * i, 0.0), cell)
		frames.add_frame(&"default", at)
	var root_node := Node2D.new()
	root_node.name = "InkGlowFlowers"
	root_node.z_index = -4  # 중경(-5) 바로 앞, 대시문(0)·비석(2)·플레이어(5) 뒤
	add_child(root_node)
	var floor_y := _get_floor_y()
	var foot: Vector2 = spec["flower_foot"]
	var idx := 0
	for fx in spec["flower_xs"]:
		var fl := AnimatedSprite2D.new()
		fl.name = "GlowFlower%d" % idx
		fl.sprite_frames = frames
		fl.centered = false
		fl.offset = -foot  # 노드 위치 = 줄기 밑동
		fl.position = Vector2(float(fx), floor_y)
		fl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fl.modulate = Color(1.0, 1.0, 1.0, 0.9)
		root_node.add_child(fl)
		fl.play(&"default")
		fl.set_frame_and_progress((idx * 3) % count, 0.0)
		idx += 1


## 씬의 EditableProps 아래에 놓인 모든 움직이는 그림(AnimatedSprite2D, 예: 발광 꽃)을 루프 재생한다.
## 에디터에서 Cmd+D로 복제한 꽃도 여기서 함께 잡힌다. 송이마다 시작 칸을 3칸씩 밀어 똑같이 흔들리지 않게 한다.
func _play_scene_flowers() -> void:
	var props := get_node_or_null("EditableProps")
	if props == null:
		return
	var idx := 0
	for n in props.find_children("*", "AnimatedSprite2D", true, false):
		var spr := n as AnimatedSprite2D
		if spr.sprite_frames == null:
			continue
		var anim := spr.autoplay if spr.autoplay != "" else str(spr.animation)
		if not spr.sprite_frames.has_animation(anim):
			continue
		spr.sprite_frames.set_animation_loop(anim, true)
		spr.play(anim)
		var count := spr.sprite_frames.get_frame_count(anim)
		if count > 0:
			spr.set_frame_and_progress((idx * 3) % count, 0.0)
		idx += 1


func _setup_gothic_tiles() -> void:
	if _has_inkcel_room_layers():
		# 바닥·덩굴 발판은 중경 그림에 이미 있다. 코드가 그리던 임시 발판 돌·쇠사슬·구 픽셀 바닥은 만들지 않는다 (충돌 모양은 씬 그대로).
		_gothic_tiles_root = Node2D.new()
		_gothic_tiles_root.name = "GothicTiles"
		add_child(_gothic_tiles_root)
		return
	if gray_blockout:
		_setup_blockout_tiles()
		return
	if _is_inkcel_zone():
		# 구 픽셀 바닥·앞쪽 아치는 만들지 않는다. 발판은 중경 그림의 돌로, 승강 우물은 구멍으로 그린다
		_gothic_tiles_root = Node2D.new()
		_gothic_tiles_root.name = "GothicTiles"
		add_child(_gothic_tiles_root)
		_setup_inkcel_floor_cover()
		_setup_inkcel_platforms()
		var ink_well_x := _get_bottom_well_x()
		if ink_well_x >= 0.0:
			var ink_well := Node2D.new()
			ink_well.name = "WellShaftVisual"
			ink_well.z_index = 1
			ink_well.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			ink_well.draw.connect(_draw_inkcel_well.bind(ink_well, ink_well_x, _get_floor_y()))
			_gothic_tiles_root.add_child(ink_well)
			if pelagos_zone_key == "z00" and ResourceLoader.exists(INKCEL_WELL_FRAME):
				_add_inkcel_sprite(_gothic_tiles_root, "HarborWellFrame", INKCEL_WELL_FRAME, Vector2(ink_well_x, _get_floor_y() - INKCEL_WELL_FRAME_FOOT), 2)
		return
	super._setup_gothic_tiles()
	var well_x := _get_bottom_well_x()
	if well_x < 0.0 or _gothic_tiles_root == null:
		return
	var floor_y := _get_floor_y()
	var left_w := maxf(0.0, well_x - _get_well_half_width())
	var right_start := well_x + _get_well_half_width()
	var right_w := maxf(0.0, float(room_width) - right_start)

	var left_floor := _gothic_tiles_root.get_node_or_null("GothicStoneFloor") as Sprite2D
	if left_floor != null:
		left_floor.region_rect = Rect2(0.0, 0.0, left_w, 64.0)
		if right_w > 0.0 and left_floor.texture != null:
			var right_floor := Sprite2D.new()
			right_floor.name = "GothicStoneFloorRight"
			right_floor.texture = left_floor.texture
			right_floor.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			right_floor.centered = false
			right_floor.region_enabled = true
			right_floor.region_rect = Rect2(right_start, 0.0, right_w, 64.0)
			right_floor.position = Vector2(right_start, floor_y - 2.0)
			right_floor.scale = Vector2.ONE
			right_floor.z_index = 0
			_gothic_tiles_root.add_child(right_floor)

	var well_vis := Node2D.new()
	well_vis.name = "WellShaftVisual"
	well_vis.z_index = 1
	well_vis.draw.connect(_draw_well_shaft_visual.bind(well_vis, well_x, floor_y))
	_gothic_tiles_root.add_child(well_vis)
	well_vis.queue_redraw()


## 7-14 1차 회색 지형판: 충돌 네모(Floor·Ground·Platform)를 그 크기 그대로 단색으로 칠한다.
## 아래에서 뚫고 올라가는 발판(one_way_collision)만 청록색이다.
func _setup_blockout_tiles() -> void:
	_gothic_tiles_root = Node2D.new()
	_gothic_tiles_root.name = "GothicTiles"
	add_child(_gothic_tiles_root)
	for child in get_children():
		var body := child as StaticBody2D
		if body == null or not (body.name.begins_with("Floor") or body.name.begins_with("Ground") or body.name.begins_with("Platform")):
			continue
		var cs := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs == null or not (cs.shape is RectangleShape2D):
			continue
		var sz := (cs.shape as RectangleShape2D).size
		var tile := ColorRect.new()
		tile.name = "Tile_%s" % body.name
		tile.color = BLOCKOUT_LEDGE if cs.one_way_collision else BLOCKOUT_GROUND
		tile.position = body.position + cs.position - sz * 0.5
		tile.size = sz
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gothic_tiles_root.add_child(tile)


## 구 픽셀 적·보스·NPC의 물그림자(z=-2)가 돌바닥에 비치지 않도록, 중경 그림의 바닥 부분만 같은 자리(z=-1)에 한 겹 더 깐다.
func _setup_inkcel_floor_cover() -> void:
	var floor_y := _get_floor_y()
	var spr := _add_inkcel_sprite(_gothic_tiles_root, "InkFloorCover", str(INKCEL_ZONE_BG[pelagos_zone_key][1]), Vector2(0.0, floor_y), -1)
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.centered = false
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, floor_y, float(room_width), INKCEL_VIEW.y - floor_y)


## 잉크 구역의 공중 발판. 충돌 모양은 씬 그대로 두고, 중경 그림의 돌을 잘라 천장 쇠사슬에 매달린 모습으로 그린다.
func _setup_inkcel_platforms() -> void:
	var ledges: Array[Rect2] = []
	for child in get_children():
		if child is StaticBody2D and child.name.begins_with("Platform"):
			var cs := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if cs == null or not (cs.shape is RectangleShape2D):
				continue
			var sz := (cs.shape as RectangleShape2D).size
			var top_left := (child as StaticBody2D).position - sz * 0.5
			var spr := _add_inkcel_sprite(_gothic_tiles_root, "Tile_%s" % child.name, INKCEL_ZONE_BG[pelagos_zone_key][1], top_left, 3)
			spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			spr.centered = false
			spr.region_enabled = true
			spr.region_rect = Rect2(top_left.x, INKCEL_LEDGE_SRC_Y, sz.x, INKCEL_LEDGE_H)
			var rim := Node2D.new()
			rim.name = "InkRim"
			rim.draw.connect(func() -> void: rim.draw_rect(Rect2(0.0, 0.0, sz.x, INKCEL_LEDGE_H), Color("040608"), false, 2.5, true))
			spr.add_child(rim)
			ledges.append(Rect2(top_left, Vector2(sz.x, INKCEL_LEDGE_H)))
		elif child is StaticBody2D and child.is_in_group("pogoable") and child.get_node_or_null("PogoSpikeSprite") == null:
			var spike := _add_inkcel_sprite(child, "PogoSpikeSprite", "res://assets/tiles/pogo_spike.png", Vector2(0.0, 8.0), 4)
	if ledges.is_empty():
		return
	var chains := Node2D.new()
	chains.name = "PlatformHangingChains"
	chains.z_index = 1
	chains.draw.connect(_draw_inkcel_chains.bind(chains, ledges))
	chains.modulate = Color(1.0, 1.0, 1.0, 0.72)  # 배경 아치보다 튀지 않게 살짝 가라앉힌다
	_gothic_tiles_root.add_child(chains)


func _draw_inkcel_chains(node: Node2D, ledges: Array[Rect2]) -> void:
	var ink := Color("040608")
	var iron := Color("3A5663")
	for r in ledges:
		for cx in [r.position.x + 14.0, r.end.x - 14.0]:
			var y: float = r.position.y
			var link := 0
			while y > -12.0:
				# 앞을 보는 고리(타원)와 옆을 보는 고리(막대)를 번갈아 그린다
				if link % 2 == 0:
					node.draw_set_transform(Vector2(cx, y - 6.0), 0.0, Vector2(0.55, 1.0))
					node.draw_arc(Vector2.ZERO, 6.5, 0.0, TAU, 16, ink, 5.0, true)
					node.draw_arc(Vector2.ZERO, 6.5, 0.0, TAU, 16, iron, 2.0, true)
					node.draw_set_transform(Vector2.ZERO)
				else:
					node.draw_line(Vector2(cx, y), Vector2(cx, y - 11.0), ink, 4.5, true)
					node.draw_line(Vector2(cx, y - 1.0), Vector2(cx, y - 10.0), iron, 1.8, true)
				y -= 10.0
				link += 1


## 중경 그림의 돌바닥 위에 승강 우물 구멍을 덮어 그린다. 안쪽 벽은 같은 그림의 벽돌을 어둡게 재사용한다.
func _draw_inkcel_well(node: Node2D, well_x: float, floor_y: float) -> void:
	var ink := Color("040608")
	var lx := well_x - _get_well_half_width()
	var rx := well_x + _get_well_half_width()
	var top := floor_y + INKCEL_WELL_BACK_LIP
	var bottom := float(room_height) + 8.0
	var deep := Color("02070C")
	node.draw_polygon(
		PackedVector2Array([Vector2(lx, top), Vector2(rx, top), Vector2(rx, bottom), Vector2(lx, bottom)]),
		PackedColorArray([Color("0B2A38"), Color("0B2A38"), deep, deep])
	)
	# 양쪽 안쪽 벽: 위는 좁고 아래로 갈수록 어두워지는 벽돌 면
	var mid_tex := load(str(INKCEL_ZONE_BG[pelagos_zone_key][1])) as Texture2D
	var wall_w := 16.0
	var wall_h := float(room_height) - top
	for side in [lx, rx - wall_w]:
		var src := Rect2(fposmod(side, INKCEL_VIEW.x), top, wall_w, wall_h)
		node.draw_texture_rect_region(mid_tex, Rect2(side, top, wall_w, wall_h), src, Color(0.42, 0.50, 0.56))
	node.draw_line(Vector2(lx + wall_w, top + 8.0), Vector2(lx + wall_w, bottom), ink, 2.0, true)
	node.draw_line(Vector2(rx - wall_w, top + 8.0), Vector2(rx - wall_w, bottom), ink, 2.0, true)
	node.draw_line(Vector2(lx, top), Vector2(lx + wall_w, top + 8.0), ink, 2.0, true)
	node.draw_line(Vector2(rx, top), Vector2(rx - wall_w, top + 8.0), ink, 2.0, true)
	# 구멍 테두리 잉크 선
	node.draw_line(Vector2(lx, top), Vector2(rx, top), ink, 3.0, true)
	node.draw_line(Vector2(lx, top), Vector2(lx, bottom), ink, 3.0, true)
	node.draw_line(Vector2(rx, top), Vector2(rx, bottom), ink, 3.0, true)
	# 아래에서 올라오는 공기 방울 (내려가는 길 표시)
	for b in [Vector3(-18.0, 34.0, 4.0), Vector3(12.0, 58.0, 5.5), Vector3(-6.0, 84.0, 3.0), Vector3(20.0, 22.0, 2.5)]:
		var c := Vector2(well_x + b.x, floor_y + b.y)
		node.draw_arc(c, b.z, 0.0, TAU, 20, Color(0.55, 0.91, 0.86, 0.75), 1.4, true)
		node.draw_circle(c + Vector2(-b.z * 0.35, -b.z * 0.35), 1.0, Color(0.96, 0.99, 0.99, 0.85))


func _draw_well_shaft_visual(node: Node2D, well_x: float, floor_y: float) -> void:
	var ink := Color("040608")
	var stone := Color("1B3B48")
	var rim := Color("2E9A9E")
	var cyan := Color("54E8D0")
	var lx := well_x - _get_well_half_width()
	var rx := well_x + _get_well_half_width()
	# Dark vertical abyss opening cutting through floor & water
	node.draw_rect(Rect2(lx, floor_y - 2.0, _get_well_half_width() * 2.0, 142.0), Color(0.016, 0.035, 0.055, 0.96))
	# Stone/iron well curbs on left and right rims
	node.draw_rect(Rect2(lx - 10.0, floor_y - 6.0, 12.0, 72.0), ink)
	node.draw_rect(Rect2(lx - 9.0, floor_y - 5.0, 10.0, 70.0), stone)
	node.draw_rect(Rect2(lx - 9.0, floor_y - 5.0, 10.0, 2.0), rim)
	node.draw_rect(Rect2(rx - 2.0, floor_y - 6.0, 12.0, 72.0), ink)
	node.draw_rect(Rect2(rx - 1.0, floor_y - 5.0, 10.0, 70.0), stone)
	node.draw_rect(Rect2(rx - 1.0, floor_y - 5.0, 10.0, 2.0), rim)
	# Crisp pixel downward arrow & ascending bubbles indicating vertical drop
	var ay := floor_y + 10.0
	node.draw_rect(Rect2(well_x - 1.0, ay - 6.0, 2.0, 8.0), cyan)
	node.draw_rect(Rect2(well_x - 3.0, ay + 2.0, 6.0, 2.0), cyan)
	node.draw_rect(Rect2(well_x - 2.0, ay + 4.0, 4.0, 2.0), cyan)
	node.draw_rect(Rect2(well_x - 1.0, ay + 6.0, 2.0, 2.0), Color("F4FCFD"))
	for b_off in [Vector2(-18.0, 24.0), Vector2(16.0, 34.0), Vector2(-10.0, 46.0), Vector2(20.0, 18.0)]:
		node.draw_rect(Rect2(well_x + b_off.x, floor_y + b_off.y, 2.0, 2.0), cyan)


func _setup_water_reflection() -> void:
	if _is_inkcel_zone() or _has_inkcel_room_layers():
		return  # 잉크 구역·잉크 전용 방은 화면 아래까지 돌바닥이 그려져 있어 구 픽셀 물 반사면이 필요 없다
	super._setup_water_reflection()
	var well_x := _get_bottom_well_x()
	if well_x < 0.0:
		return
	var floor_y := _get_floor_y()
	var left_w := maxf(0.0, well_x - _get_well_half_width())
	var right_start := well_x + _get_well_half_width()
	var right_w := maxf(0.0, float(room_width) - right_start)

	var w_bg := get_node_or_null("WaterBackdrop") as ColorRect
	if w_bg != null:
		w_bg.size.x = left_w
		if right_w > 0.0:
			var w_bg_r := ColorRect.new()
			w_bg_r.name = "WaterBackdropRight"
			w_bg_r.z_index = w_bg.z_index
			w_bg_r.position = Vector2(right_start, floor_y)
			w_bg_r.size = Vector2(right_w, w_bg.size.y)
			w_bg_r.color = w_bg.color
			add_child(w_bg_r)

	var w_ref := get_node_or_null("WaterReflection") as ColorRect
	if w_ref != null:
		w_ref.size.x = left_w
		if right_w > 0.0:
			var w_ref_r := ColorRect.new()
			w_ref_r.name = "WaterReflectionRight"
			w_ref_r.z_index = w_ref.z_index
			w_ref_r.position = Vector2(right_start, w_ref.position.y)
			w_ref_r.size = Vector2(right_w, w_ref.size.y)
			w_ref_r.color = w_ref.color
			w_ref_r.material = w_ref.material
			add_child(w_ref_r)


func _setup_gothic_props() -> void:
	# Phase 5-2b: ZERO legacy hospital/pool props; strictly grounded deep-sea props only!
	_gothic_props_root = Node2D.new()
	_gothic_props_root.name = "GothicProps"
	add_child(_gothic_props_root)

	var floor_y := _get_floor_y()
	var w := float(room_width)
	var prop_specs: Array[Dictionary] = []

	var prop_zone := "" if (_is_inkcel_zone() or _has_inkcel_room_layers()) else pelagos_zone_key  # 잉크 구역·잉크 전용 방에는 구 픽셀 소품을 놓지 않는다
	match prop_zone:
		"z04":
			prop_specs = [
				{"tex": "kelp_pillar", "x": 190.0, "y": floor_y - 72.0, "z": 2},
				{"tex": "coral_cluster", "x": w * 0.56, "y": floor_y - 24.0, "z": 2},
				{"tex": "kelp_pillar", "x": w - 210.0, "y": floor_y - 72.0, "z": 2},
			]
		"z05":
			prop_specs = [
				{"tex": "coral_cluster", "x": 200.0, "y": floor_y - 24.0, "z": 2},
				{"tex": "coral_cluster", "x": w - 210.0, "y": floor_y - 24.0, "z": 2},
			]
		"z08":
			prop_specs = [
				{"tex": "candelabra", "x": 180.0, "y": floor_y - 47.0, "z": 2},
				{"tex": "candelabra", "x": w - 200.0, "y": floor_y - 47.0, "z": 2},
			]
		"z11":
			prop_specs = [
				{"tex": "coral_cluster", "x": 170.0, "y": floor_y - 24.0, "z": 2},
				{"tex": "candelabra", "x": w - 190.0, "y": floor_y - 47.0, "z": 2},
			]
		"z09", "z13":
			prop_specs = [
				{"tex": "kelp_pillar", "x": 180.0, "y": floor_y - 72.0, "z": 2},
				{"tex": "kelp_pillar", "x": w - 200.0, "y": floor_y - 72.0, "z": 2},
			]

	for spec in prop_specs:
		var tname := str(spec["tex"])
		var path := "res://assets/props_gothic/%s.png" % tname
		if not ResourceLoader.exists(path):
			continue
		var tex := load(path) as Texture2D
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.name = tname
		spr.texture = tex
		spr.scale = Vector2.ONE
		spr.position = Vector2(float(spec["x"]), float(spec["y"]))
		spr.z_index = int(spec["z"])
		_gothic_props_root.add_child(spr)

	# Grounded memory_shrine_pedestal.png directly beneath every MemoryFragment/weapon altar!
	var ped_path := "res://assets/props_gothic/memory_shrine_pedestal.png"
	var ped_tex := load(ped_path) as Texture2D if ResourceLoader.exists(ped_path) else null
	var ped_idx := 0
	for child in get_children():
		if child is Area2D and child.get_script() != null and str(child.get_script().resource_path).ends_with("memory_fragment.gd"):
			var frag := child as Node2D
			var ped := Sprite2D.new()
			ped.name = "MemoryShrinePedestal_%d" % ped_idx
			ped_idx += 1
			ped.texture = ped_tex
			ped.scale = Vector2.ONE
			ped.position = Vector2(frag.position.x, _prop_floor_y(fragment_floor_y) - 20.0)
			ped.z_index = 2
			_gothic_props_root.add_child(ped)
			# 7-2: 보스 보상 제단이 받침대도 함께 숨길 수 있도록 연결해 둔다.
			frag.set_meta("pedestal", ped)

	if glass_archive_x >= 0.0 and _is_inkcel_zone():
		_add_inkcel_sprite(_gothic_props_root, "HarborGlassArchive", INKCEL_ARCHIVE, Vector2(glass_archive_x, _prop_floor_y(glass_archive_floor_y) - INKCEL_ARCHIVE_FOOT), 2)

	# 심해 벤치는 모든 구역에서 잉크셀 그림 하나만 쓴다 (7-6 U2, 도트 예비 없음).
	var bench_area := get_node_or_null("BenchArea") as Area2D
	if bench_area != null:
		if not ResourceLoader.exists(INKCEL_BENCH):
			push_error("PELAGOS: 잉크셀 벤치 그림이 없습니다: %s" % INKCEL_BENCH)
		_add_inkcel_sprite(_gothic_props_root, "DeepSeaBenchSprite", INKCEL_BENCH, Vector2(bench_area.position.x, _prop_floor_y(bench_floor_y) - INKCEL_BENCH_FOOT), 2)

	# ★ Final Seal Door (z01_02 hub, 잉크셀 224x240, 바닥 윗면에 접지)
	if has_final_seal_door:
		_setup_final_seal_door(_prop_floor_y(final_seal_door_floor_y))


func _setup_final_seal_door(floor_y: float) -> void:
	var door_root := Node2D.new()
	door_root.name = "FinalSealDoor"
	door_root.position = Vector2(final_seal_door_x, floor_y - INKCEL_SEAL_DOOR_FOOT)
	door_root.z_index = 2
	_gothic_props_root.add_child(door_root)
	_final_seal_door = door_root

	# 봉인문은 잉크셀 그림 하나만 쓴다 (7-6 U2, 도트 예비 없음).
	if not ResourceLoader.exists(INKCEL_SEAL_DOOR):
		push_error("PELAGOS: 잉크셀 봉인문 그림이 없습니다: %s" % INKCEL_SEAL_DOOR)
	_add_inkcel_sprite(door_root, "DoorSprite", INKCEL_SEAL_DOOR, Vector2.ZERO, 0)

	var glyphs := Node2D.new()
	glyphs.name = "SealGlyphs"
	glyphs.z_index = 3
	glyphs.draw.connect(_draw_inkcel_seal_glyphs.bind(glyphs))
	door_root.add_child(glyphs)
	_seal_glyph_node = glyphs
	glyphs.queue_redraw()


## 잉크 봉인문의 돌 아치 위(왼쪽·꼭대기·오른쪽)에 봉인 3개를 놓는다. 풀린 봉인은 금빛 고리와 옥색 빛으로 켜진다.
func _draw_inkcel_seal_glyphs(node: Node2D) -> void:
	var seal_specs := [
		{"id": "seal_1_lullaby", "pos": Vector2(-64.0, -62.0)},
		{"id": "seal_2_hymn", "pos": Vector2(0.0, -101.0)},
		{"id": "seal_3_dirge", "pos": Vector2(64.0, -62.0)},
	]
	for sp in seal_specs:
		var lit := GameState.is_seal_unlocked(str(sp["id"]))
		var p: Vector2 = sp["pos"]
		if lit:
			node.draw_circle(p, 17.0, Color(0.33, 0.91, 0.82, 0.16), true, -1.0, true)
			node.draw_circle(p, 13.0, Color(0.33, 0.91, 0.82, 0.24), true, -1.0, true)
		node.draw_circle(p, 9.5, Color("040608"), true, -1.0, true)
		node.draw_circle(p, 7.5, Color("FFD27D") if lit else Color("2A444F"), true, -1.0, true)
		node.draw_circle(p, 5.0, Color("54E8D0") if lit else Color("0A141A"), true, -1.0, true)
		if lit:
			node.draw_circle(p, 2.2, Color("F4FCFD"), true, -1.0, true)


func _setup_glass_tablet() -> void:
	if tablet_id == "":
		return
	var floor_y := _get_tablet_floor_y()
	var root_node := Node2D.new()
	root_node.name = "GlassTablet"
	root_node.position = Vector2(tablet_x, floor_y - INKCEL_TABLET_FOOT)
	root_node.z_index = 2
	add_child(root_node)
	_glass_tablet = root_node

	# 유리 비석은 모든 구역에서 잉크셀 그림 하나만 쓴다 (7-6 U2, 도트 예비 없음).
	if not ResourceLoader.exists(INKCEL_TABLET):
		push_error("PELAGOS: 잉크셀 유리 비석 그림이 없습니다: %s" % INKCEL_TABLET)
	_add_inkcel_sprite(root_node, "Sprite2D", INKCEL_TABLET, Vector2.ZERO, 0)

	var prompt := Label.new()
	prompt.name = "TabletPrompt"
	prompt.text = "[↑ / E] 비석 조사"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.position = Vector2(-56.0, -40.0)
	prompt.size = Vector2(112.0, 20.0)
	prompt.add_theme_font_override("font", FONT_REGULAR)
	prompt.add_theme_font_size_override("font_size", 10)
	prompt.add_theme_color_override("font_color", Color("54E8D0"))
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
	panel.draw.connect(_on_pelagos_tablet_draw.bind(panel))
	_tablet_layer.add_child(panel)
	_tablet_panel = panel


func _on_pelagos_tablet_draw(panel: Control) -> void:
	var r := Rect2(Vector2.ZERO, panel.size)
	panel.draw_rect(r, Color(0.020, 0.055, 0.082, 0.90))
	panel.draw_rect(r, Color("54E8D0"), false, 2.0)
	var tinfo := GameState.get_pelagos_tablet(tablet_id)
	var title := str(tinfo.get("title", "— 고대 유리 비석 —"))
	var lines: Array = tinfo.get("lines", ["고래의 첫 숨결을 품은 자여, 세 봉인을 넘어 심연으로 내려가라."])
	panel.draw_string(FONT_REGULAR, Vector2(0.0, 34.0), title, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 15, Color("FFD27D"))
	var ly := 72.0
	for ln in lines:
		panel.draw_string(FONT_SERIF, Vector2(24.0, ly), str(ln), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x - 48.0, 19, Color("F4FCFD"))
		ly += 34.0


func _setup_rival_coralia() -> void:
	# Rival Coralia is an active Boss fight in z04_04, not a static ch02_01 NPC here.
	return


func _setup_pelagos_interactables() -> void:
	var floor_y := _get_floor_y()

	# 1) Shortcut Lever (z01_06 -> z01_02, z05_01 -> z01_02)
	if shortcut_lever_id != "":
		var lpos := shortcut_lever_pos if shortcut_lever_pos != Vector2.ZERO else Vector2(float(room_width) * 0.5, floor_y - 16.0)
		var lever := Node2D.new()
		lever.name = "ShortcutLever"
		lever.position = lpos
		lever.z_index = 4
		if _is_inkcel_zone():
			# 밸브 그림은 한 장뿐이라, 열림 여부는 위에 얹은 작은 등불 색(산호색→옥색)으로 보여 준다
			_add_inkcel_sprite(lever, "LeverSprite", INKCEL_LEVER, Vector2(0.0, floor_y - INKCEL_LEVER_FOOT - lpos.y), 0)
			var lamp := Node2D.new()
			lamp.name = "LeverLamp"
			lamp.position = Vector2(0.0, floor_y - 112.0 - lpos.y)
			lamp.draw.connect(_draw_inkcel_lever_lamp.bind(lamp))
			lever.add_child(lamp)
		else:
			lever.draw.connect(_draw_shortcut_lever.bind(lever))
		add_child(lever)
		_lever_node = lever
		lever.queue_redraw()

	# 2) Tide Dash Gate (z04_01)
	if has_dash_gate:
		var gate := StaticBody2D.new()
		gate.name = "TideDashGate"
		gate.position = Vector2(dash_gate_x, floor_y - 96.0)
		gate.collision_layer = 1
		gate.collision_mask = 0
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(28.0, 192.0)
		cs.shape = rect
		gate.add_child(cs)
		gate.draw.connect(_draw_dash_gate.bind(gate))
		add_child(gate)
		_dash_gate_body = gate
		gate.queue_redraw()

	# 2b) Bottom Shaft Gate (covers BottomExit hole while shortcut or boss lock is active)
	var well_x := _get_bottom_well_x()
	if well_x >= 0.0 and (bottom_shortcut_id != "" or is_boss_room):
		var sgate := StaticBody2D.new()
		sgate.name = "BottomShaftGate"
		sgate.position = Vector2(well_x, floor_y + 7.0)
		sgate.collision_layer = 1
		sgate.collision_mask = 0
		var scs := CollisionShape2D.new()
		var srect := RectangleShape2D.new()
		srect.size = Vector2(_get_well_half_width() * 2.0, 14.0)
		scs.shape = srect
		sgate.add_child(scs)
		sgate.draw.connect((_draw_inkcel_shaft_gate if _is_inkcel_zone() else _draw_bottom_shaft_gate).bind(sgate))
		sgate.z_index = 2 if _is_inkcel_zone() else 0
		add_child(sgate)
		_bottom_shaft_gate = sgate
		sgate.queue_redraw()

	# 3) NPC Encounter (Blender P0 Sprite2D + *_pivot.json Ground_Center alignment)
	if npc_id != "":
		_setup_pelagos_npc(npc_id, npc_x, _prop_floor_y(npc_floor_y))
	if second_npc_id != "":
		_setup_pelagos_npc(second_npc_id, second_npc_x, _prop_floor_y(second_npc_floor_y))
	if not _npcs.is_empty():
		_setup_npc_panel()

	# 4) Phase 5-4 Late Features (Thermal Vent, Whale Rib Arch, Truth Mural, Final Seal Door, 3-Ending Altar)
	var needs_late := (not thermal_vent_xs.is_empty()) or has_thermal_vent or has_whale_rib_arch or has_truth_mural or has_final_seal_door or has_ending_altar
	if needs_late:
		_late_features = PelagosLateFeatures.new()
		_late_features.name = "PelagosLateFeatures"
		var vents := thermal_vent_xs.duplicate()
		if has_thermal_vent and vents.is_empty():
			vents.append(float(room_width) * 0.5)
		_late_features.vent_xs = vents
		_late_features.vent_height = thermal_vent_height
		_late_features.has_whale_rib_arch = has_whale_rib_arch
		_late_features.has_truth_mural = has_truth_mural
		_late_features.truth_mural_x = truth_mural_x
		_late_features.has_final_seal_door = has_final_seal_door
		_late_features.final_seal_door_x = final_seal_door_x
		_late_features.has_ending_altar = has_ending_altar
		_late_features.ending_altar_x = ending_altar_x
		add_child(_late_features)
		# 봉인문이 있는 방은 봉인문이 선 바닥을 기준으로 삼는다 (따로 정하지 않으면 방의 기본 바닥)
		_late_features.setup(self, player, _prop_floor_y(final_seal_door_floor_y) if has_final_seal_door else floor_y)


func get_late_features() -> PelagosLateFeatures:
	return _late_features


func _setup_pelagos_npc(id: String, x: float, floor_y: float) -> void:
	if not NPC_ASSET_MAP.has(id):
		push_error("PELAGOS: NPC_ASSET_MAP에 없는 NPC입니다: %s" % id)
		return
	var spec: Dictionary = NPC_ASSET_MAP[id]
	if spec.has("ink"):
		_setup_inkcel_npc(id, x, floor_y, str(spec["ink"]))
		return
	# 아래는 아직 잉크셀이 없는 NPC(브론)만 지나는 구 픽셀 시트 경로다.
	var base_name := str(spec.get("base", ""))
	var action_name := str(spec.get("action", "idle"))
	var sheet_path := "res://assets/sprites/npcs_gothic/%s_sheet.png" % base_name
	var pivot_path := "res://assets/sprites/npcs_gothic/%s_pivot.json" % base_name

	var frame_w := 64
	var frame_h := 64
	var cols := 4
	var row := 0
	var gc := Vector2(32.0, 60.0)

	if FileAccess.file_exists(pivot_path):
		var ptext := FileAccess.get_file_as_string(pivot_path)
		var parsed: Variant = JSON.parse_string(ptext)
		if parsed is Dictionary:
			var pdict := parsed as Dictionary
			var res: Dictionary = pdict.get("resolution", {})
			frame_w = maxi(16, int(res.get("width", 64)))
			frame_h = maxi(16, int(res.get("height", 64)))
			var layout: Dictionary = pdict.get("sheet_layout", {})
			cols = maxi(1, int(layout.get("cols", 4)))
			var actions: Dictionary = pdict.get("actions", {})
			var frames_var: Variant = actions.get(action_name, null)
			if not (frames_var is Array) and not actions.is_empty():
				var first_key := str(actions.keys()[0])
				frames_var = actions[first_key]
			if frames_var is Array and not (frames_var as Array).is_empty():
				var f0: Dictionary = (frames_var as Array)[0]
				row = int(f0.get("row", 0))
				var pivots: Dictionary = f0.get("pivots", {})
				if pivots.has("Ground_Center"):
					var gc_dict: Dictionary = pivots["Ground_Center"]
					gc = Vector2(float(gc_dict.get("x", frame_w * 0.5)), float(gc_dict.get("y", frame_h - 4)))
				else:
					gc = Vector2(float(frame_w) * 0.5, float(frame_h) - 4.0)

	var npc := Node2D.new()
	npc.name = "PelagosNpc_%s" % id
	npc.position = Vector2(x, floor_y)
	npc.z_index = 3
	add_child(npc)
	var entry := {"id": id, "node": npc, "sprite": null, "mirror": null, "frame": Vector2i(frame_w, frame_h), "cols": cols, "row": row}
	_npcs.append(entry)

	var spr_offset := Vector2(float(frame_w) * 0.5 - gc.x, float(frame_h) * 0.5 - gc.y)
	var sheet_tex := load(sheet_path) as Texture2D if ResourceLoader.exists(sheet_path) else null
	if sheet_tex != null:
		var mirror := Sprite2D.new()
		mirror.name = "NpcMirrorSprite"
		mirror.texture = sheet_tex
		mirror.region_enabled = true
		mirror.region_rect = Rect2(0, row * frame_h, frame_w, frame_h)
		mirror.position = Vector2(spr_offset.x, (gc.y - float(frame_h) * 0.5) * 0.65 + 4.0)
		mirror.scale = Vector2(1.0, -0.65)
		mirror.modulate = Color(0.55, 0.80, 0.84, 0.28)
		mirror.z_index = -2
		mirror.z_as_relative = false
		npc.add_child(mirror)
		entry["mirror"] = mirror

		var spr := Sprite2D.new()
		spr.name = "NpcSprite"
		spr.texture = sheet_tex
		spr.region_enabled = true
		spr.region_rect = Rect2(0, row * frame_h, frame_w, frame_h)
		spr.position = spr_offset
		spr.scale = Vector2.ONE
		npc.add_child(spr)
		entry["sprite"] = spr


## 2D 잉크·셀 NPC. 노드 원점은 바닥 윗면이고, 스프라이트 중심을 80px 올려 발바닥(feet_y=176)을 바닥에 맞춘다.
func _setup_inkcel_npc(id: String, x: float, floor_y: float, sheet_path: String) -> void:
	var npc := Node2D.new()
	npc.name = "PelagosNpc_%s" % id
	npc.position = Vector2(x, floor_y)
	npc.z_index = 3
	add_child(npc)
	var spr := _add_inkcel_sprite(npc, "NpcSprite", sheet_path, Vector2(0.0, -INKCEL_NPC_FOOT), 0)
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, INKCEL_NPC_FRAME, INKCEL_NPC_FRAME)
	_npcs.append({"id": id, "node": npc, "sprite": spr, "mirror": null, "frame": Vector2i(INKCEL_NPC_FRAME, INKCEL_NPC_FRAME), "cols": INKCEL_NPC_COLS, "row": 0})


func _setup_npc_panel() -> void:
	var layer := CanvasLayer.new()
	layer.name = "NpcUiLayer"
	layer.layer = 97
	add_child(layer)
	var npanel := Control.new()
	npanel.name = "NpcDialoguePanel"
	npanel.position = Vector2(210.0, 68.0)
	npanel.size = Vector2(860.0, 128.0)
	if pelagos_zone_key == "z00":
		# 왼쪽 위 구역 이름 배너(x 28~238)와 겹치지 않게 좌우를 좁힌다
		npanel.position.x = 250.0
		npanel.size.x = 780.0
	npanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	npanel.visible = false
	npanel.draw.connect(_on_npc_panel_draw.bind(npanel))
	layer.add_child(npanel)
	_npc_panel = npanel


func _draw_inkcel_lever_lamp(node: Node2D) -> void:
	var glow := Color("54E8D0") if GameState.is_shortcut_opened(shortcut_lever_id) else Color("FF6B5A")
	node.draw_circle(Vector2.ZERO, 13.0, Color(glow, 0.20), true, -1.0, true)
	node.draw_circle(Vector2.ZERO, 7.5, Color("040608"), true, -1.0, true)
	node.draw_circle(Vector2.ZERO, 5.5, glow, true, -1.0, true)
	node.draw_circle(Vector2(-1.6, -1.8), 1.6, Color("F4FCFD"), true, -1.0, true)


func _draw_shortcut_lever(node: Node2D) -> void:
	var opened := GameState.is_shortcut_opened(shortcut_lever_id)
	node.draw_rect(Rect2(-12.0, 4.0, 24.0, 12.0), Color("040608"))
	node.draw_rect(Rect2(-10.0, 6.0, 20.0, 8.0), Color("2E9A9E"))
	var tip := Vector2(10.0, -14.0) if opened else Vector2(-10.0, -14.0)
	node.draw_line(Vector2(0.0, 6.0), tip, Color("FFD27D") if opened else Color("FF6B5A"), 3.0)
	node.draw_rect(Rect2(tip.x - 3.0, tip.y - 3.0, 6.0, 6.0), Color("54E8D0") if opened else Color("FFD27D"))


func _draw_dash_gate(node: Node2D) -> void:
	if GameState.has_tide_dash:
		return
	node.draw_rect(Rect2(-14.0, -96.0, 28.0, 192.0), Color(0.10, 0.24, 0.30, 0.78))
	node.draw_rect(Rect2(-14.0, -96.0, 28.0, 192.0), Color("54E8D0"), false, 2.0)


## 잉크 구역의 잠긴 우물 덮개. 황동 창살 문을 구멍 입구 전체에 덮는다.
func _draw_inkcel_shaft_gate(node: Node2D) -> void:
	var ink := Color("040608")
	var brass := Color("A87A3C")
	var r := Rect2(-_get_well_half_width(), -7.0, _get_well_half_width() * 2.0, 26.0)
	node.draw_rect(r, Color(0.02, 0.05, 0.07, 0.85))
	for i in range(1, 8):
		var gx := r.position.x + r.size.x * float(i) / 8.0
		node.draw_line(Vector2(gx, r.position.y), Vector2(gx, r.end.y), ink, 6.0, true)
		node.draw_line(Vector2(gx, r.position.y), Vector2(gx, r.end.y), brass, 3.0, true)
	for gy in [r.position.y + 3.0, r.end.y - 3.0]:
		node.draw_line(Vector2(r.position.x, gy), Vector2(r.end.x, gy), ink, 8.0, true)
		node.draw_line(Vector2(r.position.x, gy), Vector2(r.end.x, gy), brass, 5.0, true)
		node.draw_line(Vector2(r.position.x, gy - 1.2), Vector2(r.end.x, gy - 1.2), Color("E3B76A"), 1.2, true)
	node.draw_rect(r, ink, false, 2.5, true)


func _draw_bottom_shaft_gate(node: Node2D) -> void:
	node.draw_rect(Rect2(-_get_well_half_width(), -7.0, _get_well_half_width() * 2.0, 14.0), Color("040608"))
	node.draw_rect(Rect2(-_get_well_half_width() + 2.0, -5.0, _get_well_half_width() * 2.0 - 4.0, 10.0), Color("1B3B48"))
	for gx in range(int(-_get_well_half_width() + 8.0), int(_get_well_half_width() - 4.0), 16):
		node.draw_rect(Rect2(float(gx), -5.0, 4.0, 10.0), Color("2E9A9E"))
	node.draw_rect(Rect2(-_get_well_half_width(), -7.0, _get_well_half_width() * 2.0, 2.0), Color("54E8D0"))


func _on_npc_panel_draw(panel: Control) -> void:
	var r := Rect2(Vector2.ZERO, panel.size)
	panel.draw_rect(r, Color(0.020, 0.055, 0.082, 0.90))
	panel.draw_rect(r, Color("FFD27D"), false, 2.0)
	var ninfo := GameState.get_pelagos_npc(str(_active_npc.get("id", "")))
	var speaker := str(ninfo.get("speaker", "심해 순례자"))
	var lines: Array = ninfo.get("lines", ["\"심연의 노래가 기다리고 있다.\""])
	panel.draw_string(FONT_REGULAR, Vector2(0.0, 30.0), speaker, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 15, Color("FFD27D"))
	var ly := 64.0
	for ln in lines:
		panel.draw_string(FONT_SERIF, Vector2(20.0, ly), str(ln), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x - 40.0, 15, Color("F4FCFD"))
		ly += 30.0


## 플레이어에게 가장 가까운 대화 범위 안의 NPC를 찾고, 대기 동작과 대화창 표시를 갱신한다.
func _update_npcs() -> void:
	var nearest: Dictionary = {}
	var nearest_dx := NPC_TALK_RANGE
	for entry in _npcs:
		var fr: Vector2i = entry["frame"]
		var col := int(_lane_time * 5.0) % maxi(1, int(entry["cols"]))
		var reg := Rect2(col * fr.x, int(entry["row"]) * fr.y, fr.x, fr.y)
		for key in ["sprite", "mirror"]:
			if entry[key] != null:
				(entry[key] as Sprite2D).region_rect = reg
		var npc_pos := (entry["node"] as Node2D).position  # 노드 원점 = 발밑 바닥 윗면
		var dx := absf(player.global_position.x - npc_pos.x)
		if dx <= nearest_dx and absf(player.global_position.y - npc_pos.y) <= 64.0:
			nearest = entry
			nearest_dx = dx
	if str(nearest.get("id", "")) != str(_active_npc.get("id", "")):
		_npc_talk_open = false  # 범위를 벗어나거나 다른 NPC로 옮겨 가면 대화를 닫는다
	_active_npc = nearest
	if _npc_panel == null:
		return
	# 모든 구역의 NPC는 [E / ↑]를 눌러야 대화가 열린다
	_npc_panel.visible = _npc_talk_open and not nearest.is_empty() and not is_any_modal_open() and not _tablet_open
	if _npc_panel.visible:
		var line_count := (GameState.get_pelagos_npc(str(nearest["id"])).get("lines", []) as Array).size()
		_npc_panel.size.y = 68.0 + 30.0 * float(maxi(2, line_count))
		_npc_panel.queue_redraw()


func is_npc_talk_open() -> bool:
	return _npc_talk_open


func activate_shortcut_lever() -> bool:
	if shortcut_lever_id == "":
		return false
	var newly_opened := GameState.open_shortcut(shortcut_lever_id)
	_refresh_pelagos_gates()
	if _lever_node:
		_lever_node.queue_redraw()
		var lamp := _lever_node.get_node_or_null("LeverLamp") as Node2D
		if lamp:
			lamp.queue_redraw()
	if newly_opened:
		GameState.acquisition_banner_requested.emit(
			"숏컷 개방",
			"중앙 교차로 연결 레버 작동",
			"균열된 유리 회랑 중앙 허브(z01_02)와의 지름길이 열렸습니다"
		)
	return GameState.is_shortcut_opened(shortcut_lever_id)


func _refresh_pelagos_gates() -> void:
	if _dash_gate_body != null:
		var unlocked := GameState.has_tide_dash or bool(GameState.abilities.get("wave_dash", false))
		_dash_gate_body.collision_layer = 0 if unlocked else 1
		_dash_gate_body.visible = not unlocked
		_dash_gate_body.queue_redraw()
	if _bottom_shaft_gate != null:
		var shaft_open := true
		if bottom_shortcut_id != "" and not GameState.is_shortcut_opened(bottom_shortcut_id):
			shaft_open = false
		if is_boss_room and _right_exit_locked:
			shaft_open = false
		_bottom_shaft_gate.collision_layer = 0 if shaft_open else 1
		_bottom_shaft_gate.visible = not shaft_open
		_bottom_shaft_gate.queue_redraw()
	if _seal_glyph_node != null:
		_seal_glyph_node.queue_redraw()
	# 7-5 A2: 지름길 출구 안에 선 채로 문이 열렸으면 바로 넘어간다 (전환 중이면 아무것도 안 함).
	_retry_shortcut_exits_in_place()


## PELAGOS 방은 BenchMenu만 쓰므로 구 BenchOverlay를 만들지 않는다.
func _uses_legacy_bench_overlay() -> bool:
	return false


func _setup_overlays() -> void:
	super._setup_overlays()
	_bench_menu = BENCH_MENU_SCENE.instantiate()
	add_child(_bench_menu)
	_bench_menu.overlay_closed.connect(_sync_modal_pause)


func is_any_modal_open() -> bool:
	var bench_menu_open := _bench_menu != null and bool(_bench_menu.get("is_open"))
	var ending_open := _late_features != null and _late_features.ending_ui_open
	return super.is_any_modal_open() or bench_menu_open or ending_open


func _on_bench_interact_requested(bench_room_id: String) -> void:
	if is_any_modal_open():
		return
	if _bench_menu != null:
		_bench_menu.call("open_bench", bench_room_id)
		_sync_modal_pause()
	else:
		super._on_bench_interact_requested(bench_room_id)


## 7-5 A2: 출구 4개의 "넘어가도 되나?" 판단을 한곳에 모은 함수.
## side는 "left"·"right"·"top"·"bottom" 중 하나. 판단 내용(바리어·보스 잠금·지름길 확인)은 예전 람다와 같다.
func _try_exit(side: String) -> void:
	match side:
		"left":
			if _barrier_active or left_target_room == "":
				return
			if left_shortcut_id != "" and not GameState.is_shortcut_opened(left_shortcut_id):
				return
			RoomManager.change_room(left_target_room, left_target_spawn)
		"right":
			if _right_exit_locked or right_target_room == "":
				return
			if right_shortcut_id != "" and not GameState.is_shortcut_opened(right_shortcut_id):
				return
			RoomManager.change_room(right_target_room, right_target_spawn)
		"top":
			if _barrier_active or top_target_room == "":
				return
			if top_shortcut_id != "" and not GameState.is_shortcut_opened(top_shortcut_id):
				return
			RoomManager.change_room(top_target_room, top_target_spawn)
		"bottom":
			if _right_exit_locked or bottom_target_room == "":
				return
			if bottom_shortcut_id != "" and not GameState.is_shortcut_opened(bottom_shortcut_id):
				return
			RoomManager.change_room(bottom_target_room, bottom_target_spawn)


## 7-5 A2: 출구는 body_entered(들어오는 순간 1번)만 보므로, 지름길 출구 안에 이미 서 있는 채로
## 레버가 열리면 신호가 다시 오지 않는다. 문이 열린 뒤 지금 겹쳐 있는 지름길 출구가 있으면 바로 넘어가게 한다.
## 지름길 ID가 있는 출구만 본다 — 보스 격파로 풀리는 오른쪽·아래 출구까지 다시 보면
## 격파 연출 도중 방을 떠나 보상 제단을 건너뛸 수 있기 때문이다.
func _retry_shortcut_exits_in_place() -> void:
	if player == null or not is_instance_valid(player) or RoomManager.is_transitioning():
		return
	var sides := {
		"left": ["LeftExit", left_shortcut_id],
		"right": ["RightExit", right_shortcut_id],
		"top": ["TopExit", top_shortcut_id],
		"bottom": ["BottomExit", bottom_shortcut_id],
	}
	for side: String in sides:
		var info: Array = sides[side]
		if str(info[1]) == "":
			continue
		var exit_area := get_node_or_null(str(info[0])) as Area2D
		if exit_area != null and exit_area.overlaps_body(player):
			_try_exit(side)
			return


func _connect_room_triggers() -> void:
	# 4방향 출구 — 판단은 모두 _try_exit()에서 한다 (지름길 잠금 포함)
	var exit_nodes := {"left": "LeftExit", "right": "RightExit", "top": "TopExit", "bottom": "BottomExit"}
	for side: String in exit_nodes:
		var exit_area := get_node_or_null(str(exit_nodes[side])) as Area2D
		if exit_area == null:
			continue
		exit_area.body_entered.connect(func(body: Node) -> void:
			if body == player:
				_try_exit(side)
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
					if safe_spawn == null:
						# SafeSpawn이 없는 방은 기본 시작 지점으로 되돌린다
						safe_spawn = get_node_or_null("Spawns/DefaultSpawn") as Node2D
					if safe_spawn:
						player.global_position = safe_spawn.global_position
						player.velocity = Vector2.ZERO
						if camera is PelagosCamera:
							(camera as PelagosCamera).snap_to_target(_get_camera_follow_target(), float(player.facing))
		)


func _find_boss_node() -> Node:
	for bname in ["WaveBoss", "CoraliaBoss", "PelagiaBoss", "AurelBoss", "NereaBoss", "OrkanosBoss", "ClockBoss", "SignalBoss"]:
		var b := get_node_or_null(bname)
		if b != null:
			return b
	return null


func _on_boss_defeat_cinematic_finished(clear_cutscene_id: String, ch_num: int) -> void:
	if boss_id == "z08_aurel":
		if not GameState.is_cutscene_seen(clear_cutscene_id):
			GameState.mark_cutscene_seen(clear_cutscene_id)
			if _boss_cinematic:
				_boss_cinematic.play_seal_vision(2, player, camera, "z08")
				_sync_modal_pause()
		return
	if boss_id == "z09_nerea":
		if not GameState.is_cutscene_seen(clear_cutscene_id):
			GameState.mark_cutscene_seen(clear_cutscene_id)
			if _boss_cinematic:
				_boss_cinematic.play_seal_vision(3, player, camera, "z09")
				_sync_modal_pause()
		return
	if boss_id == "z13_orkanos":
		if not GameState.is_cutscene_seen(clear_cutscene_id):
			GameState.mark_cutscene_seen(clear_cutscene_id)
		if _late_features:
			_late_features.queue_redraw()
		_sync_modal_pause()
		return
	super._on_boss_defeat_cinematic_finished(clear_cutscene_id, ch_num)


func _setup_boss_room_if_needed() -> void:
	if not is_boss_room:
		return
	var boss := _find_boss_node()
	var barrier := get_node_or_null("LeftBarrier") as StaticBody2D
	_boss_cinematic = BossCinematic.new()
	_boss_cinematic.name = "BossCinematic"
	add_child(_boss_cinematic)
	_boss_cinematic.defeat_cinematic_finished.connect(_on_boss_defeat_cinematic_finished)

	if GameState.is_boss_defeated(boss_id):
		if boss:
			boss.queue_free()
		_set_barrier_active(barrier, false)
		_right_exit_locked = false
		return

	_set_barrier_active(barrier, true)
	_right_exit_locked = true
	if boss:
		var b_name := str(boss.get("boss_name")) if boss.get("boss_name") != null else ""
		_boss_cinematic.play_intro(boss_id, b_name, chapter_number, boss as Node2D, player, camera)
		if boss.has_signal("phase_changed"):
			boss.phase_changed.connect(func(new_phase: int) -> void:
				_boss_phase = new_phase
				if new_phase >= 2 and _boss_cinematic:
					_boss_cinematic.play_phase2(chapter_number, boss as Node2D, camera)
			)
		if boss.has_signal("boss_defeated"):
			boss.boss_defeated.connect(func(defeat_pos: Vector2) -> void:
				_set_barrier_active(barrier, false)
				_right_exit_locked = false
				_refresh_pelagos_gates()
				GameState.mark_boss_defeated(boss_id)
				_apply_boss_reward_altar_gate()
				if boss_id == "z01_nautilarch":
					GameState.unlock_tide_dash()
					GameState.acquisition_banner_requested.emit(
						"능력 각성",
						"조류 대시 (Tide Dash)",
						"Shift / L — 탄막 무적 고속 전진 및 온실 대시 관문 돌파"
					)
				elif boss_id == "z05_pelagia":
					GameState.unlock_seal("seal_1_lullaby")
					GameState.unlock_jellyfish_glide()
				if _boss_cinematic:
					_boss_cinematic.play_defeat(boss_id, chapter_number, defeat_pos, player, camera)
			)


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
	elif not _active_npc.is_empty():
		_hud.call("set_interact_prompt", "[E / ↑] 대화하기", not _npc_talk_open)
	elif _near_lever and shortcut_lever_id != "" and not GameState.is_shortcut_opened(shortcut_lever_id):
		_hud.call("set_interact_prompt", "[E / ↑] 숏컷 레버 작동", true)
	elif _late_features != null and _late_features.get_active_prompt() != "":
		_hud.call("set_interact_prompt", _late_features.get_active_prompt(), true)
	else:
		_hud.call("set_interact_prompt", "", false)


func _process(delta: float) -> void:
	if _lever_node != null and is_instance_valid(player):
		_near_lever = player.global_position.distance_to(_lever_node.position) <= 56.0
	if not _npcs.is_empty() and is_instance_valid(player):
		_update_npcs()
	if _late_features != null:
		_late_features.step_features(delta)
	super._process(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _late_features != null and _late_features.handle_unhandled_key(event):
		_sync_modal_pause()
		get_viewport().set_input_as_handled()
		return
	if _late_features != null and not is_any_modal_open():
		var key_ev_l := event as InputEventKey
		var pressed_e_l: bool = key_ev_l != null and key_ev_l.pressed and not key_ev_l.echo and key_ev_l.keycode == KEY_E
		if (event.is_action_pressed("move_up") or pressed_e_l) and _late_features.try_interact():
			_sync_modal_pause()
			get_viewport().set_input_as_handled()
			return
	# 이미 연 레버는 입력을 가로채지 않는다 (근처에서 공격·↑·E가 정상 동작하도록)
	if _near_lever and not is_any_modal_open() and shortcut_lever_id != "" and not GameState.is_shortcut_opened(shortcut_lever_id):
		var key_ev := event as InputEventKey
		var pressed_e: bool = key_ev != null and key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_E
		if event.is_action_pressed("move_up") or pressed_e or event.is_action_pressed("melee"):
			activate_shortcut_lever()
			get_viewport().set_input_as_handled()
			return
	if not _active_npc.is_empty() and not _near_bench and _can_open_world_modal():
		var key_ev_n := event as InputEventKey
		var pressed_e_n: bool = key_ev_n != null and key_ev_n.pressed and not key_ev_n.echo and key_ev_n.keycode == KEY_E
		if event.is_action_pressed("move_up") or pressed_e_n:
			_npc_talk_open = not _npc_talk_open
			get_viewport().set_input_as_handled()
			return
		if _npc_talk_open and event.is_action_pressed("pause"):
			_npc_talk_open = false
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


func _draw() -> void:
	# Clean base draw without legacy procedural brown rectangle bench (Pelagos uses bench_deep_sea.png)
	var w := float(room_width)
	var floor_y := _get_floor_y()
	var gothic_edge := Color("54E8D0")
	if _barrier_active:
		draw_rect(Rect2(0.0, 0.0, 20.0, floor_y), Color(gothic_edge.r, gothic_edge.g, gothic_edge.b, 0.22))
		draw_line(Vector2(20.0, 0.0), Vector2(20.0, floor_y), Color(0.86, 0.88, 0.86, 0.78), 2.4, true)
