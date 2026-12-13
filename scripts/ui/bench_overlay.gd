extends CanvasLayer

## Borderless Bench 3-Tab Menu ("기억의 창가") — PROCESS_MODE_ALWAYS.
## Tabs: 0 = 부적 (Charms 6x + slot dots), 1 = 기억 앨범 (read season1_ko.json pages), 2 = 쉬어가기 (rest/save).

signal overlay_closed

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")
const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")
const FONT_SEMIBOLD := preload("res://assets/fonts/Pretendard-SemiBold.otf")

const LOCKED_BADGE_TINT := Color(0.15, 0.22, 0.26, 0.35)
const LIST_BADGE_SIZE := 40.0
const DETAIL_BADGE_SIZE := 96.0

var is_open: bool = false
var active_tab: int = 0  # 0: Charms, 1: Album, 2: Rest, 3: Equipment
var _charm_idx: int = 0
var _album_idx: int = 0
var _equip_idx: int = 0
var _slot_error_timer: float = 0.0
var _just_opened: bool = false
var _fade_tween: Tween = null
var _equip_pop_scale: float = 1.0
var _charm_textures: Dictionary = {}
var _equip_textures: Dictionary = {}
var _soft_halo_tex: Texture2D = null

@onready var root_ctrl: Control = $Root
@onready var canvas: Control = $Root/Canvas
@onready var album_title_lbl: Label = $Root/AlbumTitle
@onready var album_body_lbl: Label = $Root/AlbumBody
@onready var detail_name_lbl: Label = $Root/DetailName
@onready var detail_summary_lbl: Label = $Root/DetailSummary
@onready var detail_flavor_lbl: Label = $Root/DetailFlavor
@onready var rest_title_lbl: Label = $Root/RestTitle
@onready var rest_sub_lbl: Label = $Root/RestSub
@onready var rest_btn_lbl: Label = $Root/RestClose


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_ctrl.modulate.a = 0.0
	_load_charm_textures()
	_load_equipment_textures()
	canvas.draw.connect(_on_canvas_draw)


func _load_charm_textures() -> void:
	_charm_textures.clear()
	for cid in GameState.CHARM_ORDER:
		var path := "res://assets/ui/charms/%s.png" % cid
		var tex := load(path) as Texture2D
		if tex != null:
			_charm_textures[cid] = tex
	_soft_halo_tex = load("res://assets/vfx/soft_particle.png") as Texture2D


func _load_equipment_textures() -> void:
	_equip_textures.clear()
	for wid in WeaponData.WEAPON_ORDER:
		var t := load(str(WeaponData.get_weapon(wid)["icon"])) as Texture2D
		if t: _equip_textures["weapon:" + wid] = t
	for lid in WeaponData.LANTERN_ORDER:
		var t := load(str(WeaponData.get_lantern(lid)["icon"])) as Texture2D
		if t: _equip_textures["lantern:" + lid] = t
	for cid in WeaponData.CLOAK_ORDER:
		var t := load(str(WeaponData.get_cloak(cid)["icon"])) as Texture2D
		if t: _equip_textures["cloak:" + cid] = t


func _get_equipment_entries() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for wid in WeaponData.WEAPON_ORDER:
		list.append({"slot": "weapon", "id": wid, "def": WeaponData.get_weapon(wid)})
	for lid in WeaponData.LANTERN_ORDER:
		list.append({"slot": "lantern", "id": lid, "def": WeaponData.get_lantern(lid)})
	for cid in WeaponData.CLOAK_ORDER:
		list.append({"slot": "cloak", "id": cid, "def": WeaponData.get_cloak(cid)})
	return list


func _play_ui_sfx(id: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", id, 0.03, -3.0)


func get_loaded_charm_badge_count() -> int:
	return _charm_textures.size()


func has_charm_badge(charm_id: String) -> bool:
	return _charm_textures.has(charm_id) and _charm_textures[charm_id] != null


## 진행 중인 열림/닫힘 트윈을 멈춘다. 이전 닫힘 콜백이 새로 연 창을 끄는 일을 막는다.
func _kill_fade_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func open_bench(room_id: String = "") -> void:
	if is_open:
		return
	_kill_fade_tween()
	if room_id != "":
		GameState.rest_at_bench(room_id)
	is_open = true
	_just_opened = true
	active_tab = 0
	_charm_idx = 0
	_album_idx = 0
	_equip_idx = 0
	_slot_error_timer = 0.0
	_equip_pop_scale = 1.0
	visible = true
	_sync_tab_visibility()
	canvas.queue_redraw()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_ctrl, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)


func close_bench() -> void:
	if not is_open:
		return
	_kill_fade_tween()
	is_open = false
	GameState.save_game()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_ctrl, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
	_fade_tween.finished.connect(func() -> void:
		# 닫히는 사이 다시 열렸다면 새 창을 건드리지 않는다
		if not is_open:
			visible = false
			overlay_closed.emit()
	)


func set_tab(tab_idx: int) -> void:
	active_tab = clampi(tab_idx, 0, 3)
	_sync_tab_visibility()
	canvas.queue_redraw()


func _sync_tab_visibility() -> void:
	var is_charms := active_tab == 0
	var is_album := active_tab == 1
	var is_rest := active_tab == 2
	var is_equip := active_tab == 3

	detail_name_lbl.visible = is_charms or is_equip
	detail_summary_lbl.visible = is_charms or is_equip
	detail_flavor_lbl.visible = is_charms or is_equip

	album_title_lbl.visible = is_album
	album_body_lbl.visible = is_album

	rest_title_lbl.visible = is_rest
	rest_sub_lbl.visible = is_rest
	rest_btn_lbl.visible = is_rest

	if is_charms:
		_refresh_charm_detail()
	elif is_album:
		_refresh_album_detail()
	elif is_equip:
		_refresh_equip_detail()


func _refresh_equip_detail() -> void:
	var entries := _get_equipment_entries()
	if entries.is_empty():
		return
	_equip_idx = clampi(_equip_idx, 0, entries.size() - 1)
	var e: Dictionary = entries[_equip_idx]
	var slot_t: String = str(e["slot"])
	var item_id: String = str(e["id"])
	var def: Dictionary = e["def"]
	var unlocked := _is_equip_unlocked(slot_t, item_id)
	var slot_label := "오른손 무기" if slot_t == "weapon" else ("왼손 등불" if slot_t == "lantern" else "외투")
	if unlocked:
		detail_name_lbl.text = str(def.get("name", item_id))
		detail_summary_lbl.text = "%s  ·  %s" % [slot_label, str(def.get("summary", ""))]
		detail_flavor_lbl.text = "Space / Enter로 즉시 장착합니다. (전투 중 Q/E로 무기 빠른 교체)"
	else:
		detail_name_lbl.text = "미발견 %s" % slot_label
		detail_summary_lbl.text = "구역 탐험 및 보스 격파를 통해 해금됩니다"
		detail_flavor_lbl.text = "아직 회수하지 못한 장비입니다."


func _is_equip_unlocked(slot_t: String, item_id: String) -> bool:
	match slot_t:
		"weapon": return GameState.is_weapon_unlocked(item_id)
		"lantern": return GameState.is_lantern_unlocked(item_id)
		"cloak": return GameState.is_cloak_unlocked(item_id)
	return false


func _is_equip_equipped(slot_t: String, item_id: String) -> bool:
	match slot_t:
		"weapon": return GameState.equipped_weapon == item_id
		"lantern": return GameState.equipped_lantern == item_id
		"cloak": return GameState.equipped_cloak == item_id
	return false


func _equip_entry(slot_t: String, item_id: String) -> bool:
	match slot_t:
		"weapon": return GameState.equip_weapon(item_id)
		"lantern": return GameState.equip_lantern(item_id)
		"cloak": return GameState.equip_cloak(item_id)
	return false


func _refresh_charm_detail() -> void:
	var cid: String = GameState.CHARM_ORDER[_charm_idx]
	var def: Dictionary = GameState.CHARM_DEFS.get(cid, {})
	if GameState.is_charm_unlocked(cid):
		detail_name_lbl.text = str(def.get("name", cid))
		detail_summary_lbl.text = "%s  (슬롯 %d)" % [str(def.get("summary", "")), int(def.get("cost", 1))]
		detail_flavor_lbl.text = str(def.get("flavor", ""))
	else:
		detail_name_lbl.text = "미발견 기억 조각"
		detail_summary_lbl.text = "탐험을 통해 조각을 찾을 수 있습니다"
		detail_flavor_lbl.text = "아직 수면 아래 잠겨 있는 기억입니다."


func _get_album_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for ch in [1, 2, 3]:
		var ch_dict: Dictionary = GameState.get_chapter(ch)
		var pages: Array = ch_dict.get("pages", [])
		for pi in range(pages.size()):
			entries.append({"chapter": ch, "page": pi})
	return entries


func _refresh_album_detail() -> void:
	var entries := _get_album_entries()
	if entries.is_empty():
		return
	_album_idx = clampi(_album_idx, 0, entries.size() - 1)
	var entry: Dictionary = entries[_album_idx]
	var ch: int = int(entry["chapter"])
	var pi: int = int(entry["page"])
	var page: Dictionary = GameState.get_chapter_page(ch, pi)
	if GameState.is_memory_read(ch, pi) and not page.is_empty():
		album_title_lbl.text = str(page.get("heading", ""))
		album_body_lbl.text = str(page.get("body", ""))
	else:
		album_title_lbl.text = "???"
		album_body_lbl.text = "아직 읽지 않은 기억입니다. 구역 곳곳의 빛 파편을 조사해 보세요."


func _trigger_equip_pop() -> void:
	_equip_pop_scale = 1.18
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "_equip_pop_scale", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _input(event: InputEvent) -> void:
	if not is_open or _just_opened:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_bench()
		return
	if event.is_action_pressed("move_left"):
		get_viewport().set_input_as_handled()
		set_tab((active_tab + 3) % 4)
		_play_ui_sfx("ui_move")
	elif event.is_action_pressed("move_right"):
		get_viewport().set_input_as_handled()
		set_tab((active_tab + 1) % 4)
		_play_ui_sfx("ui_move")
	elif event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		if active_tab == 0:
			_charm_idx = (_charm_idx - 1 + GameState.CHARM_ORDER.size()) % GameState.CHARM_ORDER.size()
			_refresh_charm_detail()
			canvas.queue_redraw()
		elif active_tab == 1:
			var count := maxi(1, _get_album_entries().size())
			_album_idx = (_album_idx - 1 + count) % count
			_refresh_album_detail()
			canvas.queue_redraw()
		elif active_tab == 3:
			var count := maxi(1, _get_equipment_entries().size())
			_equip_idx = (_equip_idx - 1 + count) % count
			_refresh_equip_detail()
			canvas.queue_redraw()
		_play_ui_sfx("ui_move")
	elif event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		if active_tab == 0:
			_charm_idx = (_charm_idx + 1) % GameState.CHARM_ORDER.size()
			_refresh_charm_detail()
			canvas.queue_redraw()
		elif active_tab == 1:
			var count := maxi(1, _get_album_entries().size())
			_album_idx = (_album_idx + 1) % count
			_refresh_album_detail()
			canvas.queue_redraw()
		elif active_tab == 3:
			var count := maxi(1, _get_equipment_entries().size())
			_equip_idx = (_equip_idx + 1) % count
			_refresh_equip_detail()
			canvas.queue_redraw()
		_play_ui_sfx("ui_move")
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if active_tab == 0:
			var cid: String = GameState.CHARM_ORDER[_charm_idx]
			if not GameState.toggle_charm(cid):
				_slot_error_timer = 0.25
			else:
				_trigger_equip_pop()
				_play_ui_sfx("ui_charm_equip")
			_refresh_charm_detail()
			canvas.queue_redraw()
		elif active_tab == 2:
			close_bench()
		elif active_tab == 3:
			var entries := _get_equipment_entries()
			if _equip_idx >= 0 and _equip_idx < entries.size():
				var e: Dictionary = entries[_equip_idx]
				if _equip_entry(str(e["slot"]), str(e["id"])):
					_trigger_equip_pop()
					_play_ui_sfx("ui_charm_equip")
				_refresh_equip_detail()
				canvas.queue_redraw()


func _process(delta: float) -> void:
	if _just_opened:
		_just_opened = false
	var dirty := false
	if _slot_error_timer > 0.0:
		_slot_error_timer = maxf(0.0, _slot_error_timer - delta)
		dirty = true
	if absf(_equip_pop_scale - 1.0) > 0.002:
		dirty = true
	if dirty:
		canvas.queue_redraw()


func _on_canvas_draw() -> void:
	var tab_names: Array[String] = ["부적", "기억 앨범", "쉬어가기", "장비"]
	var tab_xs: Array[float] = [370.0, 550.0, 730.0, 910.0]

	# Top 4-tab bar
	for i in range(4):
		var col := Color.WHITE if i == active_tab else Color(0.824, 0.910, 0.902, 0.52)
		canvas.draw_string(FONT_SERIF, Vector2(tab_xs[i] - 70.0, 86.0), tab_names[i], HORIZONTAL_ALIGNMENT_CENTER, 140.0, 23, col)
		if i == active_tab:
			canvas.draw_line(Vector2(tab_xs[i] - 28.0, 102.0), Vector2(tab_xs[i] + 28.0, 102.0), Color(0.95, 0.78, 0.46, 0.95), 2.0, true)

	# Horizontal 1px light divider (y = 106, width 840)
	_draw_fade_hline(220.0, 1060.0, 106.0, 0.80)

	if active_tab == 0:
		_draw_charms_tab()
	elif active_tab == 1:
		_draw_album_tab()
	elif active_tab == 3:
		_draw_equip_tab()


func _draw_equip_tab() -> void:
	_draw_fade_vline(640.0, 160.0, 626.0, 0.65)
	var entries := _get_equipment_entries()
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		var slot_t: String = str(e["slot"])
		var item_id: String = str(e["id"])
		var def: Dictionary = e["def"]
		var unlocked := _is_equip_unlocked(slot_t, item_id)
		var equipped := _is_equip_equipped(slot_t, item_id)
		var selected := i == _equip_idx
		var row_y := 162.0 + float(i) * 42.0

		if selected:
			canvas.draw_rect(Rect2(204.0, row_y - 18.0, 412.0, 36.0), Color(0.95, 0.74, 0.42, 0.10))
			canvas.draw_line(Vector2(204.0, row_y - 12.0), Vector2(204.0, row_y + 12.0), Color(0.95, 0.78, 0.46, 0.95), 3.0, true)

		var tex: Texture2D = _equip_textures.get(slot_t + ":" + item_id, null)
		if tex:
			var tint := Color.WHITE if unlocked else LOCKED_BADGE_TINT
			canvas.draw_texture_rect(tex, Rect2(218.0, row_y - 15.0, 30.0, 30.0), false, tint)
		if equipped:
			canvas.draw_arc(Vector2(233.0, row_y), 17.0, 0.0, TAU, 20, Color(0.95, 0.78, 0.46, 0.92), 1.6, true)

		var label_text := str(def.get("name", item_id)) if unlocked else "???"
		var text_col := Color.WHITE if selected else (Color(0.88, 0.90, 0.88, 0.85) if unlocked else Color(0.824, 0.910, 0.902, 0.35))
		canvas.draw_string(FONT_SERIF, Vector2(262.0, row_y + 6.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, 290.0, 18, text_col)
		if equipped:
			canvas.draw_string(FONT_SEMIBOLD, Vector2(548.0, row_y + 5.0), "장착", HORIZONTAL_ALIGNMENT_RIGHT, 56.0, 13, Color(0.95, 0.78, 0.46, 0.95))

	# Right large 96x96 preview icon
	if _equip_idx >= 0 and _equip_idx < entries.size():
		var sel: Dictionary = entries[_equip_idx]
		var st: String = str(sel["slot"])
		var sid: String = str(sel["id"])
		var unlocked := _is_equip_unlocked(st, sid)
		var equipped := _is_equip_equipped(st, sid)
		var sz := DETAIL_BADGE_SIZE * _equip_pop_scale
		var center := Vector2(880.0, 282.0)
		if equipped:
			canvas.draw_arc(center, sz * 0.5 + 4.0, 0.0, TAU, 28, Color(0.95, 0.78, 0.46, 0.92), 2.0, true)
		var btex: Texture2D = _equip_textures.get(st + ":" + sid, null)
		if btex:
			canvas.draw_texture_rect(btex, Rect2(center - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color.WHITE if unlocked else LOCKED_BADGE_TINT)


func _draw_charm_badge(cid: String, center: Vector2, size_px: float, unlocked: bool, equipped: bool) -> void:
	var half := size_px * 0.5
	if equipped:
		if _soft_halo_tex != null:
			var halo_size := size_px * 1.45
			var halo_rect := Rect2(center - Vector2(halo_size, halo_size) * 0.5, Vector2(halo_size, halo_size))
			canvas.draw_texture_rect(_soft_halo_tex, halo_rect, false, Color(0.620, 0.961, 0.973, 0.34))
		canvas.draw_arc(center, half + 3.0, 0.0, TAU, 32, Color(0.620, 0.961, 0.973, 0.92), 2.0, true)

	var tex: Texture2D = _charm_textures.get(cid, null)
	if tex != null:
		var rect := Rect2(center - Vector2(half, half), Vector2(size_px, size_px))
		var tint := Color.WHITE if unlocked else LOCKED_BADGE_TINT
		canvas.draw_texture_rect(tex, rect, false, tint)
	else:
		var fallback_col := Color(0.910, 1.0, 1.0, 0.95) if unlocked else LOCKED_BADGE_TINT
		_draw_charm_symbol(cid, center, half * 0.78, 2.0, fallback_col)


func _draw_charms_tab() -> void:
	# Slot notch dots (y = 148)
	var max_s: int = GameState.max_charm_slots
	var used_s: int = GameState.get_used_charm_slots()
	var dot_spacing := 28.0
	var total_w := float(max_s - 1) * dot_spacing
	var start_x := 640.0 - total_w * 0.5
	for i in range(max_s):
		var cx := start_x + float(i) * dot_spacing
		var is_err := _slot_error_timer > 0.0
		if i < used_s:
			var fill := Color(0.980, 0.439, 0.400, 1.0) if is_err else Color(0.620, 0.961, 0.973, 1.0)
			canvas.draw_circle(Vector2(cx, 148.0), 7.0, fill)
		else:
			var ring := Color(0.980, 0.439, 0.400, 0.9) if is_err else Color(0.824, 0.910, 0.902, 0.45)
			canvas.draw_arc(Vector2(cx, 148.0), 7.0, 0.0, TAU, 20, ring, 1.5, true)
	canvas.draw_string(FONT_SEMIBOLD, Vector2(start_x + total_w + 22.0, 153.0), "%d / %d" % [used_s, max_s], HORIZONTAL_ALIGNMENT_LEFT, 80.0, 15, Color(0.910, 1.0, 1.0, 0.92))

	# Center vertical divider (x = 640, y = 200..616)
	_draw_fade_vline(640.0, 200.0, 616.0, 0.65)

	# Left 6-charm list (40x40 illustrated PNG badges)
	for i in range(GameState.CHARM_ORDER.size()):
		var cid: String = GameState.CHARM_ORDER[i]
		var def: Dictionary = GameState.CHARM_DEFS[cid]
		var unlocked: bool = GameState.is_charm_unlocked(cid)
		var equipped: bool = GameState.is_charm_equipped(cid)
		var selected: bool = i == _charm_idx
		var row_y := 228.0 + float(i) * 62.0

		if selected:
			canvas.draw_rect(Rect2(204.0, row_y - 24.0, 412.0, 48.0), Color(0.620, 0.961, 0.973, 0.08))
			canvas.draw_line(Vector2(204.0, row_y - 14.0), Vector2(204.0, row_y + 14.0), Color(0.620, 0.961, 0.973, 0.95), 3.0, true)

		_draw_charm_badge(cid, Vector2(236.0, row_y), LIST_BADGE_SIZE, unlocked, equipped)

		var label_text := str(def["name"]) if unlocked else "???"
		var text_col := Color.WHITE if selected else (Color(0.824, 0.910, 0.902, 0.85) if unlocked else Color(0.824, 0.910, 0.902, 0.35))
		canvas.draw_string(FONT_SERIF, Vector2(272.0, row_y + 7.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 22, text_col)

		var cost: int = int(def["cost"])
		for c_idx in range(cost):
			var dx := 574.0 - float(c_idx) * 12.0
			var dot_c := Color(0.620, 0.961, 0.973, 0.95) if equipped else Color(0.824, 0.910, 0.902, 0.50)
			canvas.draw_circle(Vector2(dx, row_y), 3.2, dot_c)

	# Right large 96x96 illustrated PNG badge
	var sel_id: String = GameState.CHARM_ORDER[_charm_idx]
	var sel_unlocked: bool = GameState.is_charm_unlocked(sel_id)
	var sel_equipped: bool = GameState.is_charm_equipped(sel_id)
	_draw_charm_badge(sel_id, Vector2(880.0, 282.0), DETAIL_BADGE_SIZE * _equip_pop_scale, sel_unlocked, sel_equipped)


func _draw_album_tab() -> void:
	_draw_fade_vline(550.0, 180.0, 616.0, 0.65)
	var entries := _get_album_entries()
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var ch: int = int(entry["chapter"])
		var pi: int = int(entry["page"])
		var row_y := 196.0 + float(i) * 50.0
		var read: bool = GameState.is_memory_read(ch, pi)
		var selected: bool = i == _album_idx
		if selected:
			canvas.draw_line(Vector2(196.0, row_y - 10.0), Vector2(196.0, row_y + 10.0), Color(0.620, 0.961, 0.973, 0.95), 3.0, true)
		var page := GameState.get_chapter_page(ch, pi)
		var title := str(page.get("heading", "???")) if read else "???"
		var col := Color.WHITE if selected else (Color(0.824, 0.910, 0.902, 0.80) if read else Color(0.824, 0.910, 0.902, 0.35))
		canvas.draw_string(FONT_SERIF, Vector2(212.0, row_y + 6.0), "%d-%d · %s" % [ch, pi + 1, title], HORIZONTAL_ALIGNMENT_LEFT, 310.0, 17, col)


func _draw_charm_symbol(cid: String, c: Vector2, r: float, w: float, col: Color) -> void:
	match cid:
		"long_wave":
			canvas.draw_arc(c, r, 0.0, TAU, 32, col, w, true)
			var pts1 := PackedVector2Array([c + Vector2(-0.55 * r, 0.1 * r), c + Vector2(0.05 * r, -0.35 * r), c + Vector2(0.65 * r, 0.05 * r)])
			var pts2 := PackedVector2Array([c + Vector2(-0.55 * r, 0.4 * r), c + Vector2(0.05 * r, -0.05 * r), c + Vector2(0.65 * r, 0.35 * r)])
			canvas.draw_polyline(pts1, col, w, true)
			canvas.draw_polyline(pts2, Color(col.r, col.g, col.b, col.a * 0.65), w * 0.85, true)
		"pogo_rhythm":
			canvas.draw_arc(c + Vector2(0.0, 0.35 * r), 0.55 * r, 0.0, TAU, 24, Color(col.r, col.g, col.b, col.a * 0.75), w, true)
			var v_pts := PackedVector2Array([c + Vector2(-0.38 * r, -0.55 * r), c + Vector2(0.0, 0.10 * r), c + Vector2(0.38 * r, -0.55 * r)])
			canvas.draw_polyline(v_pts, col, w * 1.1, true)
		"clear_shot":
			canvas.draw_circle(c, 0.22 * r, col)
			for k in range(8):
				var ang := float(k) * (TAU / 8.0)
				var length := 0.95 * r if k % 2 == 0 else 0.58 * r
				canvas.draw_line(c + Vector2.from_angle(ang) * (0.30 * r), c + Vector2.from_angle(ang) * length, col, w, true)
		"echo_shot":
			canvas.draw_line(c + Vector2(-0.75 * r, 0.65 * r), c + Vector2(0.75 * r, -0.65 * r), col, w * 1.15, true)
			var sub_col := Color(col.r, col.g, col.b, col.a * 0.60)
			canvas.draw_line(c + Vector2(-0.55 * r, 0.22 * r), c + Vector2(0.42 * r, -0.62 * r), sub_col, w * 0.9, true)
			canvas.draw_line(c + Vector2(-0.42 * r, 0.62 * r), c + Vector2(0.55 * r, -0.22 * r), sub_col, w * 0.9, true)
		"deep_breath":
			canvas.draw_circle(c, 0.14 * r, col)
			canvas.draw_arc(c, 0.42 * r, 0.0, TAU, 24, Color(col.r, col.g, col.b, col.a * 0.95), w, true)
			canvas.draw_arc(c, 0.72 * r, 0.0, TAU, 28, Color(col.r, col.g, col.b, col.a * 0.70), w, true)
			canvas.draw_arc(c, 1.00 * r, 0.0, TAU, 32, Color(col.r, col.g, col.b, col.a * 0.45), w, true)
		"ripple_shield":
			canvas.draw_circle(c, 0.18 * r, col)
			var a0 := deg_to_rad(-110.0)
			var a1 := deg_to_rad(110.0)
			canvas.draw_arc(c, 0.50 * r, a0, a1, 20, Color(col.r, col.g, col.b, col.a * 0.95), w, true)
			canvas.draw_arc(c, 0.75 * r, a0, a1, 24, Color(col.r, col.g, col.b, col.a * 0.72), w, true)
			canvas.draw_arc(c, 1.00 * r, a0, a1, 28, Color(col.r, col.g, col.b, col.a * 0.45), w, true)


func _draw_fade_hline(x0: float, x1: float, y: float, max_a: float) -> void:
	var segs := 28
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a := sin(((t0 + t1) * 0.5) * PI) * max_a
		canvas.draw_line(Vector2(lerpf(x0, x1, t0), y), Vector2(lerpf(x0, x1, t1), y), Color(0.910, 1.0, 1.0, a), 1.0, true)


func _draw_fade_vline(x: float, y0: float, y1: float, max_a: float) -> void:
	var segs := 24
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a := sin(((t0 + t1) * 0.5) * PI) * max_a
		canvas.draw_line(Vector2(x, lerpf(y0, y1, t0)), Vector2(x, lerpf(y0, y1, t1)), Color(0.910, 1.0, 1.0, a), 1.0, true)
