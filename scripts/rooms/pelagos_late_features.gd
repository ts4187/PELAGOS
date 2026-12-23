extends Node2D
class_name PelagosLateFeatures

## Phase 5-4 helper for Zones 8, 11, 9, 13 & Final Seal Door / Multi-Ending Heart Altar.
## Keeps pelagos_room_base.gd modular and under audit line/complexity limits.

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")
const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")

var _room: Node2D = null
var _player: CharacterBody2D = null
var _floor_y: float = 585.0
var _time: float = 0.0
var _vfx_accum: float = 0.0

var vent_xs: Array[float] = []
var vent_height: float = 290.0
var has_whale_rib_arch: bool = false
var has_truth_mural: bool = false
var truth_mural_x: float = 640.0
var has_final_seal_door: bool = false
var final_seal_door_x: float = 960.0
var has_ending_altar: bool = false
var ending_altar_x: float = 1140.0

var near_final_door: bool = false
var near_truth_mural: bool = false
var near_ending_altar: bool = false
var ending_ui_open: bool = false

var _ending_layer: CanvasLayer = null
var _ending_panel: Control = null
var _prop_sprites_built: bool = false


func _gs() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("GameState") if (tree and tree.root) else null


func _rm() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("RoomManager") if (tree and tree.root) else null


func setup(room: Node2D, player: CharacterBody2D, floor_y: float) -> void:
	_room = room
	_player = player
	_floor_y = floor_y
	z_index = 1
	if is_instance_valid(_player) and _player.has_signal("whale_sonar_cast"):
		if not _player.whale_sonar_cast.is_connected(_on_whale_sonar_cast):
			_player.whale_sonar_cast.connect(_on_whale_sonar_cast)
	if has_ending_altar:
		_build_ending_overlay()
	_build_prop_sprites()
	queue_redraw()


func _build_prop_sprites() -> void:
	if _prop_sprites_built:
		return
	_prop_sprites_built = true
	if has_whale_rib_arch and ResourceLoader.exists("res://assets/props_gothic/whale_rib_arch.png"):
		var rib_tex := load("res://assets/props_gothic/whale_rib_arch.png") as Texture2D
		if rib_tex:
			for rx in [260.0, 740.0, 1220.0]:
				var s := Sprite2D.new()
				s.texture = rib_tex
				s.scale = Vector2.ONE
				s.position = Vector2(rx, _floor_y - 72.0)
				s.z_index = -1
				add_child(s)
	if not vent_xs.is_empty() and ResourceLoader.exists("res://assets/props_gothic/thermal_vent.png"):
		var vent_tex := load("res://assets/props_gothic/thermal_vent.png") as Texture2D
		if vent_tex:
			for vx in vent_xs:
				var s := Sprite2D.new()
				s.texture = vent_tex
				s.scale = Vector2.ONE
				s.position = Vector2(vx, _floor_y - 32.0)
				s.z_index = 1
				add_child(s)
	if has_truth_mural and ResourceLoader.exists("res://assets/props_gothic/truth_mural.png"):
		var mural_tex := load("res://assets/props_gothic/truth_mural.png") as Texture2D
		if mural_tex:
			var s := Sprite2D.new()
			s.name = "TruthMuralSprite"
			s.texture = mural_tex
			s.scale = Vector2.ONE
			s.position = Vector2(truth_mural_x, _floor_y - 48.0)
			s.z_index = 1
			add_child(s)


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.has_signal("whale_sonar_cast"):
		if _player.whale_sonar_cast.is_connected(_on_whale_sonar_cast):
			_player.whale_sonar_cast.disconnect(_on_whale_sonar_cast)


func _on_whale_sonar_cast(origin: Vector2, radius: float) -> void:
	if not has_truth_mural:
		return
	var mural_pos := Vector2(truth_mural_x, _floor_y - 68.0)
	if origin.distance_to(mural_pos) <= radius + 48.0:
		var gs := _gs()
		var was_awake := bool(gs.get("truth_awakened")) if gs else false
		if gs:
			gs.call("awaken_truth")
		queue_redraw()
		if not was_awake:
			PixelFxPlayer.spawn(_room, "ending_dawn_rays", mural_pos, 1.2, 0.48)
			if gs:
				gs.emit_signal(
					"acquisition_banner_requested",
					"✦ 숨겨진 진실 각성",
					"고래 뼈 묘지 진실 벽화 해독",
					"고래 심장 제단에서 엔딩 C '새벽의 첫 숨결'을 고를 수 있습니다"
				)


func _build_ending_overlay() -> void:
	_ending_layer = CanvasLayer.new()
	_ending_layer.name = "EndingModalLayer"
	_ending_layer.layer = 105
	add_child(_ending_layer)

	_ending_panel = Control.new()
	_ending_panel.name = "EndingPanel"
	_ending_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_panel.visible = false
	_ending_panel.draw.connect(_draw_ending_panel)
	_ending_layer.add_child(_ending_panel)


func open_ending_altar() -> void:
	var gs := _gs()
	if not has_ending_altar or gs == null or not bool(gs.call("is_boss_defeated", "z13_orkanos")):
		return
	ending_ui_open = true
	# 선택창이 열리면 방이 get_tree().paused = true로 멈춘다.
	# 이 노드만 멈춤 중에도 키를 받도록 ALWAYS로 바꾼다 (방·적·물리는 계속 멈춰 있음).
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _ending_panel:
		_ending_panel.visible = true
		_ending_panel.queue_redraw()


func close_ending_altar() -> void:
	ending_ui_open = false
	# 선택창을 닫으면 다시 방과 함께 멈추고 움직이는 보통 상태로 돌린다.
	process_mode = Node.PROCESS_MODE_INHERIT
	if _ending_panel:
		_ending_panel.visible = false


func choose_ending(ending_id: String) -> bool:
	var gs := _gs()
	var awake := bool(gs.get("truth_awakened")) if gs else false
	if ending_id == "ending_c_dawn_song" and not awake:
		return false
	if ending_id not in ["ending_a_lighthouse", "ending_b_liberation", "ending_c_dawn_song"]:
		return false
	if gs:
		gs.call("record_ending", ending_id)
	PixelFxPlayer.spawn(_room, "ending_dawn_rays", Vector2(ending_altar_x, _floor_y - 64.0), 1.4, 0.65)
	if _ending_panel:
		_ending_panel.visible = true
		_ending_panel.queue_redraw()
	return true


func get_active_prompt() -> String:
	var gs := _gs()
	if near_final_door:
		if gs and bool(gs.call("is_final_seal_open")):
			return "[E / ↑] 무광의 심연으로 입장"
		var cnt := int(gs.call("get_unlocked_seal_count")) if gs else 0
		return "최종 봉인문 (%d/3 봉인 필요)" % cnt
	if near_ending_altar and gs and bool(gs.call("is_boss_defeated", "z13_orkanos")):
		return "[E / ↑] 고래 심장 제단 (결말 선택)"
	if near_truth_mural:
		if gs and bool(gs.get("truth_awakened")):
			return "✦ 각성한 진실의 벽화 (엔딩 C 개방)"
		return "[Q] 고래 음파 소나로 벽화 해독"
	return ""


func try_interact() -> bool:
	var gs := _gs()
	if near_final_door:
		if gs and bool(gs.call("is_final_seal_open")):
			var rm := _rm()
			if rm:
				rm.call("change_room", "z13_01", "FromDoor")
			return true
		var cnt := int(gs.call("get_unlocked_seal_count")) if gs else 0
		if gs:
			gs.emit_signal("state_banner_changed", "최종 봉인문이 굳게 닫혀 있습니다", "자장가·찬가·만가 세 공명 봉인을 모두 해제하세요 (%d/3)" % cnt, true)
		return true
	if near_ending_altar and gs and bool(gs.call("is_boss_defeated", "z13_orkanos")):
		if ending_ui_open:
			close_ending_altar()
		else:
			open_ending_altar()
		return true
	return false


## 엔딩 선택창 키 입력 (1·2·3·Enter·ESC·Space).
## 방 노드는 멈춤(paused) 중에 _unhandled_input을 못 받으므로, 선택창이 열린 동안은 이 노드가 직접 받는다.
## 자식 노드가 부모(방)보다 먼저 입력을 받으므로, 여기서 처리한 키는 방까지 내려가지 않는다.
func _unhandled_input(event: InputEvent) -> void:
	if not ending_ui_open:
		return
	if handle_unhandled_key(event):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_room) and _room.has_method("_sync_modal_pause"):
			_room.call("_sync_modal_pause")


func handle_unhandled_key(event: InputEvent) -> bool:
	if not ending_ui_open:
		return false
	var key_ev := event as InputEventKey
	if key_ev == null or not key_ev.pressed or key_ev.echo:
		return false
	var gs := _gs()
	var reached := str(gs.get("ending_reached")) if gs else ""
	var awake := bool(gs.get("truth_awakened")) if gs else false
	if reached == "":
		if key_ev.keycode == KEY_1 or key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_KP_ENTER:
			choose_ending("ending_a_lighthouse")
			return true
		if key_ev.keycode == KEY_2:
			choose_ending("ending_b_liberation")
			return true
		if key_ev.keycode == KEY_3 and awake:
			choose_ending("ending_c_dawn_song")
			return true
		if key_ev.keycode == KEY_ESCAPE:
			close_ending_altar()
			return true
	else:
		if key_ev.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			if gs:
				gs.set("ending_reached", "")
			close_ending_altar()
			return true
	return false


func step_features(delta: float) -> void:
	_time += delta
	_vfx_accum += delta
	if not is_instance_valid(_player):
		return
	var ppos := _player.global_position
	var on_floor_band := absf(ppos.y - _floor_y) <= 92.0

	near_final_door = has_final_seal_door and absf(ppos.x - final_seal_door_x) <= 68.0 and on_floor_band
	near_truth_mural = has_truth_mural and absf(ppos.x - truth_mural_x) <= 72.0 and on_floor_band
	near_ending_altar = has_ending_altar and absf(ppos.x - ending_altar_x) <= 76.0 and on_floor_band

	for vx in vent_xs:
		if absf(ppos.x - vx) <= 44.0 and ppos.y <= _floor_y + 8.0 and ppos.y >= _floor_y - vent_height:
			if _player.has_method("apply_thermal_updraft"):
				_player.apply_thermal_updraft(-430.0, delta)
			if _vfx_accum >= 0.24:
				_vfx_accum = 0.0
				PixelFxPlayer.spawn(_room, "thermal_vent_updraft", Vector2(vx, _floor_y - 24.0), 1.0, 0.32)

	if not vent_xs.is_empty() or has_truth_mural or has_ending_altar:
		queue_redraw()


func _draw() -> void:
	var ink := Color("040608")
	if has_whale_rib_arch and not ResourceLoader.exists("res://assets/props_gothic/whale_rib_arch.png"):
		for rx in [260.0, 740.0, 1220.0]:
			draw_rect(Rect2(rx - 12.0, _floor_y - 250.0, 24.0, 250.0), Color("0B1822"))
			draw_rect(Rect2(rx - 8.0, _floor_y - 246.0, 16.0, 246.0), Color("1B3B48"))
			draw_rect(Rect2(rx - 3.0, _floor_y - 240.0, 6.0, 238.0), Color("90C5D2"))

	var has_vent_tex := ResourceLoader.exists("res://assets/props_gothic/thermal_vent.png")
	for vx in vent_xs:
		if not has_vent_tex:
			draw_rect(Rect2(vx - 26.0, _floor_y - 14.0, 52.0, 16.0), ink)
			draw_rect(Rect2(vx - 22.0, _floor_y - 12.0, 44.0, 12.0), Color("3A1A14"))
			draw_rect(Rect2(vx - 14.0, _floor_y - 10.0, 28.0, 6.0), Color("FF6B5A"))
		for i in range(6):
			var py := fmod(_time * 120.0 + float(i) * 46.0, vent_height)
			var ox := sin(_time * 4.0 + float(i)) * 8.0
			var cur_y := _floor_y - 18.0 - py
			draw_rect(Rect2(vx + ox - 3.0, cur_y, 6.0, 14.0), Color("FFD27D") if i % 2 == 0 else Color("FF6B5A"))

	var gs := _gs()
	var awake := bool(gs.get("truth_awakened")) if gs else false
	var orkanos_down := bool(gs.call("is_boss_defeated", "z13_orkanos")) if gs else false

	if has_truth_mural and not ResourceLoader.exists("res://assets/props_gothic/truth_mural.png"):
		var mx := truth_mural_x
		draw_rect(Rect2(mx - 54.0, _floor_y - 122.0, 108.0, 122.0), ink)
		draw_rect(Rect2(mx - 50.0, _floor_y - 118.0, 100.0, 114.0), Color("10222E"))
		var glow: Color = Color("54E8D0") if awake else Color("2E9A9E")
		draw_rect(Rect2(mx - 36.0, _floor_y - 96.0, 72.0, 62.0), glow if awake else Color("0A161F"))
		if awake:
			draw_rect(Rect2(mx - 20.0, _floor_y - 80.0, 40.0, 28.0), Color("F4FCFD"))
	elif has_truth_mural and awake:
		var mx2 := truth_mural_x
		draw_rect(Rect2(mx2 - 66.0, _floor_y - 98.0, 132.0, 98.0), Color("54E8D0"), false, 2.0)

	if has_ending_altar:
		var ax := ending_altar_x
		draw_rect(Rect2(ax - 44.0, _floor_y - 24.0, 88.0, 24.0), ink)
		draw_rect(Rect2(ax - 40.0, _floor_y - 22.0, 80.0, 20.0), Color("1B3B48"))
		if orkanos_down:
			draw_rect(Rect2(ax - 14.0, _floor_y - 78.0, 28.0, 56.0), ink)
			draw_rect(Rect2(ax - 10.0, _floor_y - 74.0, 20.0, 48.0), Color("FFD27D") if awake else Color("54E8D0"))
			draw_rect(Rect2(ax - 4.0, _floor_y - 64.0, 8.0, 16.0), Color("F4FCFD"))


func _draw_ending_panel() -> void:
	if _ending_panel == null:
		return
	var gs := _gs()
	var awake := bool(gs.get("truth_awakened")) if gs else false
	var reached := str(gs.get("ending_reached")) if gs else ""
	var vp := Vector2(1280.0, 720.0)
	_ending_panel.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.015, 0.030, 0.055, 0.88))
	var box := Rect2(200.0, 130.0, 880.0, 460.0)
	_ending_panel.draw_rect(box, Color("07151C"))
	_ending_panel.draw_rect(box, Color("FFD27D") if awake else Color("54E8D0"), false, 2.5)

	if reached != "":
		var einfo: Dictionary = gs.call("get_pelagos_ending", reached) if gs else {}
		var title: String = str(einfo.get("title", "PELAGOS — 결말"))
		var sub: String = str(einfo.get("subtitle", ""))
		var lines: Array = einfo.get("lines", [])
		_ending_panel.draw_string(FONT_SERIF, Vector2(200.0, 210.0), title, HORIZONTAL_ALIGNMENT_CENTER, 880.0, 28, Color("FFD27D"))
		_ending_panel.draw_string(FONT_REGULAR, Vector2(200.0, 252.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 880.0, 15, Color("54E8D0"))
		var ly := 315.0
		for ln in lines:
			_ending_panel.draw_string(FONT_SERIF, Vector2(240.0, ly), str(ln), HORIZONTAL_ALIGNMENT_CENTER, 800.0, 18, Color("F4FCFD"))
			ly += 42.0
		_ending_panel.draw_string(FONT_REGULAR, Vector2(200.0, 540.0), "[Enter / Space / ESC] 계속 탐험하기", HORIZONTAL_ALIGNMENT_CENTER, 880.0, 14, Color("90C5D2"))
		return

	_ending_panel.draw_string(FONT_SERIF, Vector2(200.0, 195.0), "고래 심장 제단 — 마지막 공명 선택", HORIZONTAL_ALIGNMENT_CENTER, 880.0, 26, Color("F4FCFD"))
	_ending_panel.draw_string(FONT_REGULAR, Vector2(250.0, 275.0), "[1] 엔딩 A · 영원한 온실 — 4만 명은 살지만 고래의 고통은 영원하다", HORIZONTAL_ALIGNMENT_LEFT, 780.0, 17, Color("54E8D0"))
	_ending_panel.draw_string(FONT_REGULAR, Vector2(250.0, 335.0), "[2] 엔딩 B · 정직한 겨울 — 고래의 숨을 끊고, 사체가 바다를 되살린다", HORIZONTAL_ALIGNMENT_LEFT, 780.0, 17, Color("90C5D2"))
	var c_label: String = "[3] 엔딩 C · 새벽의 첫 숨결 — 원념을 달래고, 노래를 물려준다" if awake else "[3] 잠김 — 9구역(z09_03) 진실 벽화를 고래 음파(Q)로 해독해야 개방"
	var c_col: Color = Color("FFD27D") if awake else Color("4A5D68")
	_ending_panel.draw_string(FONT_REGULAR, Vector2(250.0, 395.0), c_label, HORIZONTAL_ALIGNMENT_LEFT, 780.0, 17, c_col)
	_ending_panel.draw_string(FONT_REGULAR, Vector2(200.0, 540.0), "[1 / 2 / 3] 선택 · [ESC] 닫기", HORIZONTAL_ALIGNMENT_CENTER, 880.0, 14, Color("BFE8EC"))
