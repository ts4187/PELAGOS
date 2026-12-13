extends CanvasLayer

## Borderless Settings Overlay (shake_scale 0/50/100%, vibration ON/OFF, master volume, fullscreen, resume/title).

signal overlay_closed

@export var show_title_option: bool = true

var is_open: bool = false
var _selected_idx: int = 0
var _just_opened: bool = false
var _fade_tween: Tween = null
var _rows: Array[Dictionary] = []

@onready var root_control: Control = $Root
@onready var top_divider: Control = $Root/Column/TopDivider
@onready var bottom_divider: Control = $Root/Column/BottomDivider
@onready var list_box: VBoxContainer = $Root/Column/ListBox

const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")
const FONT_SEMIBOLD := preload("res://assets/fonts/Pretendard-SemiBold.otf")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_control.modulate.a = 0.0
	top_divider.draw.connect(_draw_divider.bind(top_divider))
	bottom_divider.draw.connect(_draw_divider.bind(bottom_divider))
	_build_rows()


func _build_rows() -> void:
	for c in list_box.get_children():
		c.queue_free()
	_rows.clear()

	var defs := [
		{"id": "shake", "label": "화면 흔들림 세기"},
		{"id": "vibration", "label": "패드 진동"},
		{"id": "volume", "label": "전체 음량"},
		{"id": "bgm_volume", "label": "배경음 (BGM)"},
		{"id": "sfx_volume", "label": "효과음 (SFX)"},
		{"id": "screen", "label": "화면 모드"},
		{"id": "resume", "label": "계속하기"},
	]
	if show_title_option:
		defs.append({"id": "title", "label": "타이틀로"})

	for d in defs:
		var hbox := HBoxContainer.new()
		hbox.custom_minimum_size = Vector2(500, 40)
		var lbl := Label.new()
		lbl.text = d["label"]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_override("font", FONT_REGULAR)
		lbl.add_theme_font_size_override("font_size", 19)
		var val := Label.new()
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.add_theme_font_override("font", FONT_SEMIBOLD)
		val.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl)
		hbox.add_child(val)
		list_box.add_child(hbox)
		_rows.append({"id": d["id"], "label": lbl, "value": val})

	_refresh_rows()


## 진행 중인 열기·닫기 페이드를 멈춘다. 이전 닫힘 콜백이 새로 연 창을 숨기지 못하게 한다.
func _kill_fade_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func open_settings() -> void:
	if is_open:
		return
	_kill_fade_tween()
	is_open = true
	_just_opened = true
	_selected_idx = 0
	visible = true
	_refresh_rows()
	top_divider.queue_redraw()
	bottom_divider.queue_redraw()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_control, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC)


func close_settings() -> void:
	if not is_open:
		return
	_kill_fade_tween()
	is_open = false
	GameState.save_settings()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_control, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC)
	_fade_tween.finished.connect(func() -> void:
		# 닫히는 사이 다시 열렸다면 새 창을 건드리지 않는다
		if not is_open:
			visible = false
			overlay_closed.emit()
	)


func _play_ui_sfx(id: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", id, 0.03, -4.0)


func _input(event: InputEvent) -> void:
	if not is_open or _just_opened:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_settings()
	elif event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		_selected_idx = (_selected_idx - 1 + _rows.size()) % _rows.size()
		_play_ui_sfx("ui_move")
		_refresh_rows()
	elif event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		_selected_idx = (_selected_idx + 1) % _rows.size()
		_play_ui_sfx("ui_move")
		_refresh_rows()
	elif event.is_action_pressed("move_left"):
		get_viewport().set_input_as_handled()
		_adjust_current(-1)
	elif event.is_action_pressed("move_right"):
		get_viewport().set_input_as_handled()
		_adjust_current(1)
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_activate_current()


func _process(_delta: float) -> void:
	if _just_opened:
		_just_opened = false


func _apply_audio_volumes() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("apply_volumes", GameState.master_volume, GameState.bgm_volume, GameState.sfx_volume)


func _adjust_current(dir: int) -> void:
	var row_id: String = _rows[_selected_idx]["id"]
	match row_id:
		"shake":
			var scales := [0.0, 0.5, 1.0]
			var idx := 2
			if is_equal_approx(HitFeel.shake_scale, 0.0):
				idx = 0
			elif is_equal_approx(HitFeel.shake_scale, 0.5):
				idx = 1
			idx = clampi(idx + dir, 0, 2)
			HitFeel.shake_scale = scales[idx]
			# 0%로 내리면 이미 남아 있던 흔들림도 즉시 멈춘다 (clear_shake가 없는 버전에서는 건너뜀)
			if is_equal_approx(HitFeel.shake_scale, 0.0) and HitFeel.has_method("clear_shake"):
				HitFeel.call("clear_shake")
			HitFeel.shake_scale_changed.emit(HitFeel.shake_scale)
		"vibration":
			HitFeel.vibration_enabled = not HitFeel.vibration_enabled
		"volume":
			GameState.master_volume = clampf(snappedf(GameState.master_volume + dir * 0.1, 0.1), 0.0, 1.0)
			_apply_audio_volumes()
		"bgm_volume":
			GameState.bgm_volume = clampf(snappedf(GameState.bgm_volume + dir * 0.1, 0.1), 0.0, 1.0)
			_apply_audio_volumes()
		"sfx_volume":
			GameState.sfx_volume = clampf(snappedf(GameState.sfx_volume + dir * 0.1, 0.1), 0.0, 1.0)
			_apply_audio_volumes()
		"screen":
			var mode := DisplayServer.window_get_mode()
			if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_play_ui_sfx("ui_move")
	_refresh_rows()


func _activate_current() -> void:
	var row_id: String = _rows[_selected_idx]["id"]
	match row_id:
		"resume":
			close_settings()
		"title":
			is_open = false
			# close_settings()를 거치지 않는 경로이므로 여기서 직접 설정을 저장한다
			GameState.save_settings()
			visible = false
			overlay_closed.emit()
			RoomManager.go_to_title()
		_:
			_adjust_current(1)


func _refresh_rows() -> void:
	for i in range(_rows.size()):
		var row := _rows[i]
		var lbl: Label = row["label"]
		var val: Label = row["value"]
		var selected := i == _selected_idx

		match row["id"]:
			"shake":
				val.text = "%d%%" % int(round(HitFeel.shake_scale * 100.0))
			"vibration":
				val.text = "켬" if HitFeel.vibration_enabled else "끔"
			"volume":
				val.text = "%d%%" % int(round(GameState.master_volume * 100.0))
			"bgm_volume":
				val.text = "%d%%" % int(round(GameState.bgm_volume * 100.0))
			"sfx_volume":
				val.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
			"screen":
				var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				val.text = "전체 화면" if is_fs else "창 모드"
			_:
				val.text = ""

		if selected:
			lbl.add_theme_color_override("font_color", Color.WHITE)
			lbl.add_theme_color_override("font_shadow_color", Color(0.95, 0.72, 0.40, 0.65))
			lbl.add_theme_constant_override("shadow_outline_size", 8)
			val.add_theme_color_override("font_color", Color(0.95, 0.76, 0.44, 1.0))
			val.add_theme_color_override("font_shadow_color", Color(0.95, 0.72, 0.40, 0.65))
			val.add_theme_constant_override("shadow_outline_size", 8)
		else:
			lbl.add_theme_color_override("font_color", Color(0.824, 0.910, 0.902, 0.72))
			lbl.remove_theme_color_override("font_shadow_color")
			lbl.remove_theme_constant_override("shadow_outline_size")
			val.add_theme_color_override("font_color", Color(0.824, 0.910, 0.902, 0.65))
			val.remove_theme_color_override("font_shadow_color")
			val.remove_theme_constant_override("shadow_outline_size")


func _draw_divider(ctrl: Control) -> void:
	var w := ctrl.size.x
	var segs := 24
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var mid := (t0 + t1) * 0.5
		var a := sin(mid * PI) * 0.80
		ctrl.draw_line(Vector2(w * t0, 0.5), Vector2(w * t1, 0.5), Color(0.910, 1.0, 1.0, a), 1.0, true)
