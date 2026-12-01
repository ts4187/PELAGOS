extends Node2D

## Concept Art A Borderless Title Screen ("기억의 레인").
## Real-time 2D sunlit pool silhouette, luminous lanes, protagonist silhouette with chest core,
## and borderless typography menu (keyboard + gamepad navigation).

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")

var _menu_items: Array[Dictionary] = []
var _selected_idx: int = 0
var _anim_time: float = 0.0

@onready var title_label: Label = $UiLayer/Root/TitleLabel
@onready var divider: Control = $UiLayer/Root/Divider
@onready var menu_box: VBoxContainer = $UiLayer/Root/MenuBox
@onready var settings_overlay: CanvasLayer = $SettingsOverlay


func _ready() -> void:
	if is_instance_valid(BulletPool):
		BulletPool.clear_active()
	if is_instance_valid(HitFeel):
		HitFeel.reset_effects()

	title_label.text = str(GameState.story_data.get("title", "기억의 레인"))
	divider.draw.connect(_on_divider_draw)
	settings_overlay.show_title_option = false
	_build_menu()
	_play_intro_animation()


func _build_menu() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	_menu_items.clear()

	var entries: Array[Dictionary] = []
	if GameState.has_save():
		entries.append({"id": "continue", "text": "여정 이어가기"})
		entries.append({"id": "new_game", "text": "새 기억 시작"})
	else:
		entries.append({"id": "new_game", "text": "여정 시작"})
	entries.append({"id": "settings", "text": "설정"})
	entries.append({"id": "quit", "text": "종료"})

	for e in entries:
		var lbl := Label.new()
		lbl.text = e["text"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", FONT_SERIF)
		lbl.add_theme_font_size_override("font_size", 26)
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


func _process(delta: float) -> void:
	_anim_time += delta
	queue_redraw()

	if settings_overlay.is_open or RoomManager.is_transitioning():
		return

	if Input.is_action_just_pressed("move_up"):
		_selected_idx = (_selected_idx - 1 + _menu_items.size()) % _menu_items.size()
		_refresh_menu()
	elif Input.is_action_just_pressed("move_down"):
		_selected_idx = (_selected_idx + 1) % _menu_items.size()
		_refresh_menu()
	elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		_activate_selected()


func _activate_selected() -> void:
	if _menu_items.is_empty():
		return
	var item_id: String = _menu_items[_selected_idx]["id"]
	match item_id:
		"continue":
			GameState.load_game()
			RoomManager.change_room(GameState.respawn_room_id, GameState.respawn_spawn_name)
		"new_game":
			GameState.start_new_journey()
			RoomManager.change_room("ch01_01", "DefaultSpawn")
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
			lbl.add_theme_constant_override("shadow_outline_size", 8)
		else:
			lbl.add_theme_color_override("font_color", Color(0.824, 0.910, 0.902, 0.72))
			lbl.remove_theme_color_override("font_shadow_color")
			lbl.remove_theme_constant_override("shadow_outline_size")


func _on_divider_draw() -> void:
	var w := divider.size.x
	var segs := 28
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var mid := (t0 + t1) * 0.5
		var a := sin(mid * PI) * 0.85
		divider.draw_line(Vector2(w * t0, 0.5), Vector2(w * t1, 0.5), Color(0.910, 1.0, 1.0, a), 1.0, true)


func _draw() -> void:
	# Morning sunlit pool sky gradient (Concept Art A)
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.224, 0.373, 0.408, 1.0))
	draw_rect(Rect2(0, 220, 1280, 220), Color(0.337, 0.498, 0.522, 0.75))
	draw_rect(Rect2(0, 380, 1280, 180), Color(0.592, 0.769, 0.757, 0.65))

	# Arched pool windows on left + diagonal morning god-rays
	draw_rect(Rect2(0, 0, 280, 560), Color(0.11, 0.21, 0.26, 0.92))
	for i in range(3):
		var wx := 24.0 + float(i) * 82.0
		var wy := 48.0 + float(i) * 44.0
		var wh := 360.0 - float(i) * 45.0
		draw_rect(Rect2(wx, wy, 56.0, wh), Color(0.973, 0.965, 0.882, 0.34))
		var ray := PackedVector2Array([
			Vector2(wx, wy + wh),
			Vector2(wx + 56.0, wy + wh),
			Vector2(wx + 310.0, 585.0),
			Vector2(wx + 190.0, 585.0),
		])
		draw_colored_polygon(ray, Color(0.973, 0.965, 0.882, 0.13))

	# Distant pool deck silhouette
	draw_rect(Rect2(280, 430, 1000, 18), Color(0.082, 0.161, 0.188, 0.82))
	# Water plane (y = 448..720)
	draw_rect(Rect2(0, 448, 1280, 272), Color(0.059, 0.110, 0.149, 0.92))
	draw_rect(Rect2(0, 585, 1280, 135), Color(0.102, 0.224, 0.243, 0.42))

	# 3 Luminous horizontal lanes
	var lane_ys: Array[float] = [495.0, 535.0, 585.0]
	for i in range(lane_ys.size()):
		var ly: float = lane_ys[i]
		var w := 2.0 + float(i) * 0.8
		var a := 0.55 + float(i) * 0.20
		draw_line(Vector2(0, ly), Vector2(1280, ly), Color(0.620, 0.961, 0.973, a), w, true)
		draw_line(Vector2(0, ly), Vector2(1280, ly), Color(0.910, 1.0, 1.0, a * 0.35), w * 3.5, true)

	# Protagonist silhouette on bottom-left (x = 28% = 358px, y = 568px) + chest light core + water reflection
	var px := 358.0
	var py := 568.0
	var pulse := 1.0 + sin(_anim_time * 3.8) * 0.14
	var body_col := Color(0.031, 0.055, 0.078, 1.0)
	var cloak := PackedVector2Array([
		Vector2(px - 11, py - 8),
		Vector2(px + 11, py - 8),
		Vector2(px + 15, py + 17),
		Vector2(px - 15, py + 17),
	])
	draw_colored_polygon(cloak, body_col)
	draw_circle(Vector2(px, py - 19), 12.0, body_col)
	draw_circle(Vector2(px + 3, py - 19), 1.8, Color(0.96, 0.99, 1.0, 0.95))
	draw_circle(Vector2(px + 7.5, py - 19), 1.8, Color(0.96, 0.99, 1.0, 0.95))
	# Glowing chest core
	draw_circle(Vector2(px + 1, py - 2), 13.0 * pulse, Color(0.973, 0.965, 0.882, 0.26))
	draw_circle(Vector2(px + 1, py - 2), 4.5 * pulse, Color(0.910, 1.0, 1.0, 0.98))

	# Inverted water reflection below y = 585
	var ref_col := Color(0.031, 0.055, 0.078, 0.36)
	var ref_cloak := PackedVector2Array([
		Vector2(px - 15, 588),
		Vector2(px + 15, 588),
		Vector2(px + 11, 614),
		Vector2(px - 11, 614),
	])
	draw_colored_polygon(ref_cloak, ref_col)
	draw_circle(Vector2(px, 626), 11.0, Color(0.031, 0.055, 0.078, 0.24))
	draw_arc(Vector2(px, 586), 24.0 + sin(_anim_time * 2.2) * 3.0, 0.0, TAU, 24, Color(0.620, 0.961, 0.973, 0.28), 1.4, true)
