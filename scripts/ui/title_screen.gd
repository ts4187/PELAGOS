extends Node2D

## Concept Art A Borderless Title Screen ("기억의 레인") with 3-Slot Save Selection Panel.
## Real-time 2D sunlit pool silhouette, luminous lanes, protagonist silhouette with chest core,
## and borderless typography menu + 3-slot selector (keyboard + gamepad + mouse).

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")
const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")
const FONT_SEMIBOLD := preload("res://assets/fonts/Pretendard-SemiBold.otf")

# 2D 잉크·셀 타이틀 일러스트(1280x720). 파일이 없으면 구 픽셀 배경과 주인공으로 돌아간다
const INKCEL_TITLE_BG := "res://assets/inkcel/ui/title_pelagos_bg.png"
const INK := Color(0.016, 0.031, 0.047)
const BRASS := Color("C99A4B")
const JADE := Color("54E8D0")

var _menu_items: Array[Dictionary] = []
var _selected_idx: int = 0
var _anim_time: float = 0.0

# 3-slot selection panel state
var _slot_mode: bool = false
var _slot_idx: int = 0
var _delete_confirm_slot: int = -1

# 설정창이 열려 있었는지 기억해, 닫힌 바로 그 프레임의 메뉴 입력을 한 번 건너뛴다
var _settings_just_closed: bool = false

@onready var title_label: Label = $UiLayer/Root/TitleLabel
@onready var subtitle_label: Label = $UiLayer/Root/SubtitleLabel
@onready var divider: Control = $UiLayer/Root/Divider
@onready var menu_box: VBoxContainer = $UiLayer/Root/MenuBox
@onready var slot_canvas: Control = $UiLayer/Root/SlotCanvas
@onready var hint_label: Label = $UiLayer/Root/HintLabel
@onready var settings_overlay: CanvasLayer = $SettingsOverlay


var _ink_title: bool = false
var _bg_sprite: Sprite2D = null
var _hero_cloak: Sprite2D = null
var _hero_weapon: Sprite2D = null
var _hero_mirror: Sprite2D = null
var _sun_motes: CPUParticles2D = null


func _ready() -> void:
	get_tree().paused = false
	if is_instance_valid(ChapterTheme):
		ChapterTheme.set_current_chapter(1)
	if is_instance_valid(BulletPool):
		BulletPool.clear_active()
	if is_instance_valid(HitFeel):
		HitFeel.reset_effects()

	_setup_gothic_title_stage()

	title_label.text = str(GameState.pelagos_lore.get("title", "PELAGOS"))
	if subtitle_label:
		subtitle_label.text = str(GameState.pelagos_lore.get("subtitle", "펠라고스"))
	hint_label.text = "↑↓ 이동 · Space/Enter 선택 · ESC 설정"
	divider.draw.connect(_on_divider_draw)
	slot_canvas.draw.connect(_on_slot_canvas_draw)
	slot_canvas.visible = false
	settings_overlay.show_title_option = false
	_build_menu()
	_play_intro_animation()


## 일러스트를 1:1로 깔고, 글자가 잘 읽히도록 제목·메뉴 글자에 부드러운 심해 그림자를 준다.
func _setup_inkcel_title_stage() -> void:
	_bg_sprite = Sprite2D.new()
	_bg_sprite.name = "GothicTitleBg"
	_bg_sprite.texture = load(INKCEL_TITLE_BG) as Texture2D
	_bg_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg_sprite.centered = false
	_bg_sprite.scale = Vector2.ONE
	_bg_sprite.z_index = -30
	add_child(_bg_sprite)
	for lbl in [title_label, subtitle_label, hint_label]:
		_apply_ink_shadow(lbl, 14 if lbl == title_label else 8)


func _apply_ink_shadow(lbl: Label, spread: int) -> void:
	lbl.add_theme_color_override("font_shadow_color", Color(INK, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.add_theme_constant_override("shadow_outline_size", spread)


func _setup_gothic_title_stage() -> void:
	_ink_title = ResourceLoader.exists(INKCEL_TITLE_BG)
	if _ink_title:
		_setup_inkcel_title_stage()
		return
	var bg_tex := load("res://assets/backgrounds/title_gothic_pool.png") as Texture2D
	if bg_tex:
		_bg_sprite = Sprite2D.new()
		_bg_sprite.name = "GothicTitleBg"
		_bg_sprite.texture = bg_tex
		_bg_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_bg_sprite.centered = false
		_bg_sprite.scale = Vector2(2.0, 2.0)
		_bg_sprite.z_index = -30
		add_child(_bg_sprite)

	# PELAGOS whale-bone pilgrim standing on sunken stone shelf (exact 4x integer scale, 0% mixel, zero left-hand lantern)
	var hero_pos := Vector2(260.0, 486.0)
	var hero_scale := Vector2(4.0, 4.0)
	var cloak_tex := load("res://assets/sprites/player_gothic/cloak_wet_robe.png") as Texture2D
	var weapon_tex := load("res://assets/sprites/player_gothic/weapons_sheet.png") as Texture2D

	if cloak_tex:
		_hero_mirror = Sprite2D.new()
		_hero_mirror.name = "TitleHeroMirror"
		_hero_mirror.texture = cloak_tex
		_hero_mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_hero_mirror.region_enabled = true
		_hero_mirror.region_rect = Rect2(0, 0, 64, 64)
		_hero_mirror.position = Vector2(hero_pos.x, 688.0)
		_hero_mirror.scale = Vector2(hero_scale.x, -2.0)
		_hero_mirror.modulate = Color(0.45, 0.65, 0.72, 0.24)
		_hero_mirror.z_index = -10
		add_child(_hero_mirror)

		_hero_cloak = Sprite2D.new()
		_hero_cloak.name = "TitleHeroCloak"
		_hero_cloak.texture = cloak_tex
		_hero_cloak.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_hero_cloak.region_enabled = true
		_hero_cloak.region_rect = Rect2(0, 0, 64, 64)
		_hero_cloak.position = hero_pos
		_hero_cloak.scale = hero_scale
		_hero_cloak.z_index = 2
		add_child(_hero_cloak)

	if weapon_tex:
		_hero_weapon = Sprite2D.new()
		_hero_weapon.name = "TitleHeroWeapon"
		_hero_weapon.texture = weapon_tex
		_hero_weapon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_hero_weapon.region_enabled = true
		_hero_weapon.region_rect = Rect2(0, 0, 64, 64)
		_hero_weapon.position = hero_pos
		_hero_weapon.scale = hero_scale
		_hero_weapon.z_index = 4
		add_child(_hero_weapon)

	# Crisp 4x4 deep-sea abyssal spore motes floating on the left/right edges
	_sun_motes = CPUParticles2D.new()
	_sun_motes.name = "TitleSunMotes"
	_sun_motes.position = Vector2(640.0, 360.0)
	_sun_motes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sun_motes.z_index = 1
	_sun_motes.amount = 18
	_sun_motes.lifetime = 5.0
	_sun_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sun_motes.emission_rect_extents = Vector2(580.0, 280.0)
	_sun_motes.direction = Vector2(0.15, -0.6)
	_sun_motes.spread = 28.0
	_sun_motes.gravity = Vector2(0.0, -3.0)
	_sun_motes.initial_velocity_min = 4.0
	_sun_motes.initial_velocity_max = 10.0
	_sun_motes.scale_amount_min = 2.0
	_sun_motes.scale_amount_max = 4.0
	_sun_motes.color = Color(0.549, 0.949, 0.894, 0.28)
	add_child(_sun_motes)


func _build_menu() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	_menu_items.clear()

	var entries: Array[Dictionary] = []
	if GameState.has_save():
		entries.append({"id": "slots", "text": "여정 이어가기"})
	else:
		entries.append({"id": "slots", "text": "여정 시작"})
	entries.append({"id": "settings", "text": "설정"})
	entries.append({"id": "quit", "text": "종료"})

	for e in entries:
		var lbl := Label.new()
		lbl.text = str(e["text"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", FONT_SERIF)
		lbl.add_theme_font_size_override("font_size", 26)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.06, 0.85))
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.mouse_filter = Control.MOUSE_FILTER_STOP
		var idx := _menu_items.size()
		lbl.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_selected_idx = idx
				_refresh_menu()
				_activate_selected()
		)
		lbl.mouse_entered.connect(func() -> void:
			_selected_idx = idx
			_refresh_menu()
		)
		menu_box.add_child(lbl)
		_menu_items.append({"id": e["id"], "label": lbl})

	_selected_idx = 0
	_refresh_menu()


func _play_intro_animation() -> void:
	title_label.modulate.a = 0.0
	divider.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(title_label, "modulate:a", 1.0, 0.80).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(divider, "modulate:a", 1.0, 0.55).set_delay(0.20)
	for i in range(_menu_items.size()):
		var lbl: Label = _menu_items[i]["label"]
		lbl.modulate.a = 0.0
		t.parallel().tween_property(lbl, "modulate:a", 1.0, 0.40).set_delay(0.35 + float(i) * 0.08)


func open_slot_panel() -> void:
	_slot_mode = true
	_delete_confirm_slot = -1
	menu_box.visible = false
	slot_canvas.visible = true
	hint_label.text = "↑↓ 슬롯 선택 · Space/Enter 시작 · X 삭제(2단계 확인) · ESC 뒤로"
	slot_canvas.queue_redraw()


func close_slot_panel() -> void:
	_slot_mode = false
	_delete_confirm_slot = -1
	slot_canvas.visible = false
	menu_box.visible = true
	hint_label.text = "↑↓ 이동 · Space/Enter 선택 · ESC 설정"
	_build_menu()


func _process(delta: float) -> void:
	_anim_time += delta
	var idle_col := int(_anim_time * 6.0) % 4
	if _hero_cloak:
		_hero_cloak.region_rect = Rect2(idle_col * 64, 0, 64, 64)
	if _hero_mirror:
		_hero_mirror.region_rect = Rect2(idle_col * 64, 0, 64, 64)
	if _hero_weapon:
		_hero_weapon.region_rect = Rect2((idle_col % 2) * 64, 0, 64, 64)

	if settings_overlay.is_open:
		_settings_just_closed = true
		return
	if _settings_just_closed:
		# 설정창을 닫은 Enter/Space가 같은 프레임에 뒤쪽 메뉴까지 누르지 않게 막는다.
		# Input.is_action_just_pressed()는 set_input_as_handled()의 영향을 받지 않으므로 이 보호가 필요하다.
		_settings_just_closed = false
		return
	if RoomManager.is_transitioning():
		return

	if _slot_mode:
		_process_slot_input()
		return

	if Input.is_action_just_pressed("move_up"):
		_selected_idx = (_selected_idx - 1 + _menu_items.size()) % _menu_items.size()
		_refresh_menu()
	elif Input.is_action_just_pressed("move_down"):
		_selected_idx = (_selected_idx + 1) % _menu_items.size()
		_refresh_menu()
	elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		_activate_selected()


## 메인 메뉴에서 ESC(pause)로 설정창을 연다.
## 설정창이 닫힐 때 소비한 ESC는 여기까지 내려오지 않으므로, 닫히자마자 다시 열리지 않는다.
func _unhandled_input(event: InputEvent) -> void:
	if settings_overlay.is_open or RoomManager.is_transitioning() or _slot_mode:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		settings_overlay.open_settings()


func _process_slot_input() -> void:
	if Input.is_action_just_pressed("pause"):
		if _delete_confirm_slot != -1:
			_delete_confirm_slot = -1
			slot_canvas.queue_redraw()
		else:
			close_slot_panel()
		return

	if Input.is_action_just_pressed("move_up"):
		_slot_idx = (_slot_idx - 1 + 3) % 3
		_delete_confirm_slot = -1
		slot_canvas.queue_redraw()
	elif Input.is_action_just_pressed("move_down"):
		_slot_idx = (_slot_idx + 1) % 3
		_delete_confirm_slot = -1
		slot_canvas.queue_redraw()
	elif Input.is_action_just_pressed("melee"):
		var slot_num := _slot_idx + 1
		if GameState.has_slot_save(slot_num):
			if _delete_confirm_slot == slot_num:
				GameState.delete_slot(slot_num)
				_delete_confirm_slot = -1
			else:
				_delete_confirm_slot = slot_num
			slot_canvas.queue_redraw()
	elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		var slot_num := _slot_idx + 1
		if _delete_confirm_slot == slot_num:
			GameState.delete_slot(slot_num)
			_delete_confirm_slot = -1
			slot_canvas.queue_redraw()
			return
		_start_slot(slot_num)


func _start_slot(slot_num: int) -> void:
	GameState.select_slot(slot_num)
	if GameState.has_slot_save(slot_num):
		GameState.load_game(slot_num)
		RoomManager.change_room(GameState.respawn_room_id, GameState.respawn_spawn_name)
	else:
		GameState.start_new_journey(slot_num)
		GameState.save_game(slot_num)
		RoomManager.change_room(GameState.respawn_room_id, "DefaultSpawn")


func _activate_selected() -> void:
	if _menu_items.is_empty():
		return
	var item_id: String = str(_menu_items[_selected_idx]["id"])
	match item_id:
		"slots":
			open_slot_panel()
		"settings":
			settings_overlay.open_settings()
		"quit":
			get_tree().quit()


func _refresh_menu() -> void:
	for i in range(_menu_items.size()):
		var lbl: Label = _menu_items[i]["label"]
		if i == _selected_idx:
			lbl.add_theme_color_override("font_color", Color.WHITE)
			lbl.add_theme_color_override("font_shadow_color", Color(0.620, 0.961, 0.973, 0.65))
			lbl.add_theme_constant_override("shadow_offset_x", 0)
			lbl.add_theme_constant_override("shadow_offset_y", 0)
			lbl.add_theme_constant_override("shadow_outline_size", 5 if _ink_title else 8)
		else:
			lbl.add_theme_color_override("font_color", Color(0.824, 0.910, 0.902, 0.88 if _ink_title else 0.72))
			if _ink_title:
				_apply_ink_shadow(lbl, 8)
			else:
				lbl.remove_theme_color_override("font_shadow_color")
				lbl.remove_theme_constant_override("shadow_outline_size")


func _on_slot_canvas_draw() -> void:
	var numerals: Array[String] = ["기억 I", "기억 II", "기억 III"]
	var base_x := 360.0
	var base_y := 320.0
	var row_w := 560.0
	var row_h := 72.0

	if _ink_title:
		# 밝은 일러스트 위에서도 기록이 읽히도록 짙은 남색 판과 황동·옥색 이중 테두리를 깐다
		var panel := Rect2(base_x, base_y, row_w, row_h * 3.0).grow(14.0)
		slot_canvas.draw_rect(panel, Color8(7, 19, 30, 225))
		slot_canvas.draw_rect(panel, BRASS, false, 1.6, true)
		slot_canvas.draw_rect(panel.grow(-5.0), Color(JADE, 0.45), false, 1.0, true)

	for i in range(3):
		var slot_num := i + 1
		var y := base_y + float(i) * row_h
		var selected := i == _slot_idx
		var summary := GameState.get_slot_summary(slot_num)

		if selected:
			slot_canvas.draw_rect(Rect2(base_x, y, row_w, row_h), Color(0.031, 0.055, 0.078, 0.36))
			var bar_col := Color(0.980, 0.439, 0.400, 0.95) if _delete_confirm_slot == slot_num else Color(0.620, 0.961, 0.973, 0.95)
			slot_canvas.draw_line(Vector2(base_x + 4.0, y + 20.0), Vector2(base_x + 4.0, y + 52.0), bar_col, 3.0, true)

		if i > 0:
			slot_canvas.draw_line(Vector2(base_x + 20.0, y), Vector2(base_x + row_w - 20.0, y), Color(0.910, 1.0, 1.0, 0.25), 1.0, true)

		if _delete_confirm_slot == slot_num:
			slot_canvas.draw_string(FONT_SERIF, Vector2(base_x + 24.0, y + 42.0), "%s — 정말 삭제할까요? (X/Enter 확인 · ESC 취소)" % numerals[i], HORIZONTAL_ALIGNMENT_LEFT, row_w - 40.0, 18, Color(0.980, 0.439, 0.400, 0.98))
		elif bool(summary.get("exists", false)):
			var title_col := Color.WHITE if selected else Color(0.824, 0.910, 0.902, 0.82)
			slot_canvas.draw_string(FONT_SERIF, Vector2(base_x + 24.0, y + 32.0), numerals[i], HORIZONTAL_ALIGNMENT_LEFT, 200.0, 22, title_col)
			slot_canvas.draw_string(FONT_REGULAR, Vector2(base_x + 24.0, y + 56.0), str(summary.get("zone_name", "1구역 · 균열된 유리 회랑")), HORIZONTAL_ALIGNMENT_LEFT, 260.0, 14, Color(0.620, 0.961, 0.973, 0.90))
			var right_top := "방문 %d방 · 능력 %d" % [int(summary.get("visited_count", 0)), int(summary.get("ability_count", 0))]
			var right_sub := "기억 %d/4 · 부적 %d" % [int(summary.get("memory_count", 0)), int(summary.get("charm_count", 0))]
			slot_canvas.draw_string(FONT_SEMIBOLD, Vector2(base_x + 280.0, y + 32.0), right_top, HORIZONTAL_ALIGNMENT_RIGHT, 256.0, 15, Color(0.910, 1.0, 1.0, 0.92))
			slot_canvas.draw_string(FONT_REGULAR, Vector2(base_x + 280.0, y + 56.0), right_sub, HORIZONTAL_ALIGNMENT_RIGHT, 256.0, 13, Color(0.824, 0.910, 0.902, 0.72))
		else:
			var empty_col := Color(0.910, 1.0, 1.0, 0.78) if selected else Color(0.824, 0.910, 0.902, 0.45)
			slot_canvas.draw_string(FONT_SERIF, Vector2(base_x, y + 43.0), "%s  —  비어 있는 레인" % numerals[i], HORIZONTAL_ALIGNMENT_CENTER, row_w, 20, empty_col)


func _on_divider_draw() -> void:
	var w := divider.size.x
	if _ink_title:
		_draw_ink_divider(w)
		return
	var segs := 28
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var mid := (t0 + t1) * 0.5
		var a := sin(mid * PI) * 0.85
		divider.draw_line(Vector2(w * t0, 0.5), Vector2(w * t1, 0.5), Color(0.910, 1.0, 1.0, a), 1.0, true)


## 가운데 황동 마름모에서 양쪽으로 가늘어지는 붓선. 위는 황동, 아래는 옥색 한 줄.
func _draw_ink_divider(w: float) -> void:
	var c := Vector2(w * 0.5, 3.0)
	for side in [-1.0, 1.0]:
		var tip := c + Vector2(side * w * 0.5, 0.0)
		var root := c + Vector2(side * 14.0, 0.0)
		for i in range(12):
			# 바깥으로 갈수록 가늘고 흐려지게 12토막으로 나눠 긋는다
			var k := 1.0 - float(i) / 12.0
			var a := root.lerp(tip, float(i) / 12.0)
			var b := root.lerp(tip, float(i + 1) / 12.0)
			divider.draw_line(a, b, Color(INK, 0.8 * k), 2.0 + 3.0 * k, true)
			divider.draw_line(a, b, Color(BRASS, k), 0.8 + 1.4 * k, true)
		divider.draw_line(root + Vector2(side * 10.0, 6.0), c + Vector2(side * w * 0.32, 6.0), Color(JADE, 0.75), 1.0, true)
	for spec in [[9.0, INK], [6.5, BRASS], [3.0, JADE]]:
		var r: float = spec[0]
		divider.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), spec[1])


func _draw() -> void:
	if _ink_title:
		return  # 빛줄기와 물결은 일러스트에 이미 그려져 있다
	# 1. Single top-left diagonal Ordered Bayer dithered beam (strictly x <= 388, zero center rays)
	var beam_col := Color(0.784, 0.925, 0.902, 0.36)
	var y_top := 80
	var y_bot := 604
	var bx := 112
	for yy in range(y_top, y_bot, 8):
		var dy := yy - y_top
		var start_x := bx + int(float(dy) * 0.36)
		for dx in range(0, 120, 8):
			var xx := start_x + dx
			if xx <= 384 and ((xx + yy) & 8) == 0:
				draw_rect(Rect2(float(xx), float(yy), 4.0, 4.0), beam_col)

	# 2. Crisp horizontal deep-sea lane dashes along water surface (y = 656)
	var dash_col := Color(0.32, 0.68, 0.72, 0.42)
	for rx in range(16, 1260, 56):
		draw_rect(Rect2(float(rx), 656.0, 20.0, 4.0), dash_col)
