extends CanvasLayer

## Borderless Line-Art World Map Overlay (16 rooms across Zones 1-3) — PROCESS_MODE_ALWAYS.
## Matches 2~3구역 비주얼 가이드.md section 6 coordinates and chapter line colors.

signal overlay_closed

const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")

const ROOM_LAYOUT := {
	# === Zone 1: 첫 번째 레인 (5 rooms — legacy Ch01-03) ===
	"ch01_01": {"rect": Rect2(180, 174, 110, 58), "label": "1-1", "chapter": 1, "exits": ["ch01_02"]},
	"ch01_02": {"rect": Rect2(322, 174, 128, 58), "label": "1-2", "chapter": 1, "exits": ["ch01_01", "ch01_03"]},
	"ch01_03": {"rect": Rect2(482, 174, 110, 58), "label": "1-3", "chapter": 1, "bench": true, "exits": ["ch01_02", "ch01_04"]},
	"ch01_04": {"rect": Rect2(624, 160, 136, 72), "label": "1-4", "chapter": 1, "secret": true, "exits": ["ch01_03", "ch01_05"]},
	"ch01_05": {"rect": Rect2(792, 152, 134, 80), "label": "1-5", "chapter": 1, "boss": "ch_01_wave", "exits": ["ch01_04", "ch02_01"]},

	# === Zone 2: 멈춘 시계 (5 rooms) ===
	"ch02_01": {"rect": Rect2(792, 286, 122, 58), "label": "2-1", "chapter": 2, "exits": ["ch01_05", "ch02_02"]},
	"ch02_02": {"rect": Rect2(636, 286, 124, 58), "label": "2-2", "chapter": 2, "exits": ["ch02_01", "ch02_03"]},
	"ch02_03": {"rect": Rect2(494, 286, 110, 58), "label": "2-3", "chapter": 2, "bench": true, "exits": ["ch02_02", "ch02_04"]},
	"ch02_04": {"rect": Rect2(344, 268, 118, 112), "label": "2-4", "chapter": 2, "secret": true, "exits": ["ch02_03", "ch02_05"]},
	"ch02_05": {"rect": Rect2(180, 294, 132, 86), "label": "2-5", "chapter": 2, "boss": "ch_02_clock", "exits": ["ch02_04", "ch03_01"]},

	# === Zone 3: 끝나지 않은 검사 (6 rooms) ===
	"ch03_01": {"rect": Rect2(180, 444, 114, 58), "label": "3-1", "chapter": 3, "exits": ["ch02_05", "ch03_02"]},
	"ch03_02": {"rect": Rect2(326, 444, 126, 58), "label": "3-2", "chapter": 3, "exits": ["ch03_01", "ch03_03"]},
	"ch03_03": {"rect": Rect2(484, 444, 110, 58), "label": "3-3", "chapter": 3, "bench": true, "exits": ["ch03_02", "ch03_04"]},
	"ch03_04": {"rect": Rect2(626, 424, 134, 92), "label": "3-4", "chapter": 3, "exits": ["ch03_03", "ch03_05", "ch03_06"]},
	"ch03_05": {"rect": Rect2(626, 534, 134, 44), "label": "3-5", "chapter": 3, "secret": true, "locked_wall": "ch03_04_secret_wall", "exits": ["ch03_04"]},
	"ch03_06": {"rect": Rect2(792, 428, 140, 88), "label": "3-6", "chapter": 3, "boss": "ch_03_signal", "exits": ["ch03_04"]},
}

const PELAGOS_ROOM_LAYOUT := {
	# === Zone 0: 등대 항구 (2 rooms) ===
	"z00_01": {"rect": Rect2(130, 124, 120, 40), "label": "0-1 항구", "chapter": 0, "bench": true, "exits": ["z00_02"]},
	"z00_02": {"rect": Rect2(276, 124, 120, 40), "label": "0-2 우물", "chapter": 0, "exits": ["z00_01", "z01_01"]},

	# === Zone 1: 균열된 유리 회랑 (6 rooms, non-linear hub + ★ Final Seal Door) ===
	"z01_01": {"rect": Rect2(276, 180, 120, 40), "label": "1-1 광장", "chapter": 1, "exits": ["z00_02", "z01_02", "z01_04"]},
	"z01_02": {"rect": Rect2(270, 232, 136, 46), "label": "1-2 ★봉인문", "chapter": 1, "final_door": true, "exits": ["z01_01", "z01_03", "z01_06", "z05_01", "z11_03", "z13_01"]},
	"z01_03": {"rect": Rect2(120, 234, 124, 42), "label": "1-3 쉼터", "chapter": 1, "bench": true, "exits": ["z01_02", "z04_01"]},
	"z01_04": {"rect": Rect2(420, 180, 120, 40), "label": "1-4 수문로", "chapter": 1, "exits": ["z01_01", "z01_05"]},
	"z01_05": {"rect": Rect2(564, 178, 134, 44), "label": "1-5 노틸라크", "chapter": 1, "boss": "z01_nautilarch", "exits": ["z01_04", "z01_06"]},
	"z01_06": {"rect": Rect2(432, 234, 128, 42), "label": "1-6 숏컷로", "chapter": 1, "shortcut": "z01_06_to_hub", "exits": ["z01_05", "z01_02"]},

	# === Zone 4: 발광 안개 온실 (4 rooms) ===
	"z04_01": {"rect": Rect2(114, 296, 124, 42), "label": "4-1 대시문", "chapter": 4, "exits": ["z01_03", "z04_02", "z04_03"]},
	"z04_02": {"rect": Rect2(262, 296, 124, 42), "label": "4-2 해초 수관", "chapter": 4, "secret": true, "exits": ["z04_01", "z04_04"]},
	"z04_03": {"rect": Rect2(114, 354, 124, 42), "label": "4-3 온실쉼터", "chapter": 4, "bench": true, "exits": ["z04_01"]},
	"z04_04": {"rect": Rect2(262, 354, 128, 44), "label": "4-4 코랄리아·쌍단검", "chapter": 4, "boss": "z04_coralia_1", "exits": ["z04_02", "z05_01"]},

	# === Zone 5: 안개 해파리 협곡 (4 rooms, Seal #1) ===
	"z05_01": {"rect": Rect2(424, 296, 126, 42), "label": "5-1 협곡", "chapter": 5, "shortcut": "z05_01_to_hub", "exits": ["z04_04", "z01_02", "z05_02", "z05_03"]},
	"z05_02": {"rect": Rect2(570, 296, 128, 42), "label": "5-2 연구관", "chapter": 5, "bench": true, "secret": true, "exits": ["z05_01"]},
	"z05_03": {"rect": Rect2(424, 356, 126, 42), "label": "5-3 전실", "chapter": 5, "exits": ["z05_01", "z05_04"]},
	"z05_04": {"rect": Rect2(566, 356, 134, 44), "label": "5-4 [1]펠라기아", "chapter": 5, "boss": "z05_pelagia", "exits": ["z05_03", "z08_01"]},

	# === Zone 8: 침몰한 종탑 대성당 (4 rooms, Seal #2) ===
	"z08_01": {"rect": Rect2(730, 364, 124, 42), "label": "8-1 성당회랑", "chapter": 8, "exits": ["z05_04", "z08_02"]},
	"z08_02": {"rect": Rect2(872, 364, 124, 42), "label": "8-2 마리나", "chapter": 8, "exits": ["z08_01", "z08_03"]},
	"z08_03": {"rect": Rect2(872, 420, 124, 42), "label": "8-3 종탑쉼터", "chapter": 8, "bench": true, "exits": ["z08_02", "z08_04"]},
	"z08_04": {"rect": Rect2(1014, 416, 142, 46), "label": "8-4 [2]오렐", "chapter": 8, "boss": "z08_aurel", "exits": ["z08_03", "z11_01"]},

	# === Zone 11: 지열 단조 공동 (4 rooms, Weapons #4/#5 + Hub Shortcut) ===
	"z11_01": {"rect": Rect2(1014, 484, 134, 42), "label": "11-1 열수공", "chapter": 11, "exits": ["z08_04", "z11_02"]},
	"z11_02": {"rect": Rect2(872, 484, 124, 42), "label": "11-2 브론", "chapter": 11, "bench": true, "exits": ["z11_01", "z11_03", "z11_04"]},
	"z11_03": {"rect": Rect2(722, 484, 132, 42), "label": "11-3 도끼·숏컷", "chapter": 11, "shortcut": "z11_03_to_hub", "exits": ["z11_02", "z01_02"]},
	"z11_04": {"rect": Rect2(872, 548, 124, 42), "label": "11-4 종망치", "chapter": 11, "exits": ["z11_02", "z09_01"]},

	# === Zone 9: 거대 고래의 뼈 묘지 (4 rooms, Seal #3 + Truth Mural) ===
	"z09_01": {"rect": Rect2(722, 548, 128, 42), "label": "9-1 척추관", "chapter": 9, "exits": ["z11_04", "z09_02"]},
	"z09_02": {"rect": Rect2(576, 548, 128, 42), "label": "9-2 골수쉼터", "chapter": 9, "bench": true, "exits": ["z09_01", "z09_03", "z09_04"]},
	"z09_03": {"rect": Rect2(430, 548, 128, 42), "label": "9-3 진실벽화", "chapter": 9, "secret": true, "exits": ["z09_02"]},
	"z09_04": {"rect": Rect2(576, 484, 128, 46), "label": "9-4 [3]네레아", "chapter": 9, "boss": "z09_nerea", "exits": ["z09_02"]},

	# === Zone 13: 무광의 심연 — 심장부 (4 rooms, Final Boss + 3 Endings) ===
	"z13_01": {"rect": Rect2(110, 434, 124, 42), "label": "13-1 심연계단", "chapter": 13, "exits": ["z01_02", "z13_02"]},
	"z13_02": {"rect": Rect2(110, 490, 124, 42), "label": "13-2 공명회랑", "chapter": 13, "exits": ["z13_01", "z13_03"]},
	"z13_03": {"rect": Rect2(110, 546, 124, 42), "label": "13-3 심장전실", "chapter": 13, "bench": true, "exits": ["z13_02", "z13_04"]},
	"z13_04": {"rect": Rect2(254, 542, 146, 48), "label": "13-4 ★오르카노스", "chapter": 13, "boss": "z13_orkanos", "exits": ["z13_03"]},
}

var is_open: bool = false
var _just_opened: bool = false
var _fade_tween: Tween = null
var _pulse_time: float = 0.0

@onready var root_ctrl: Control = $Root
@onready var title_label: Label = $Root/TitleLabel
@onready var canvas: Control = $Root/Canvas


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_ctrl.modulate.a = 0.0
	canvas.draw.connect(_on_canvas_draw)


func _get_active_layout() -> Dictionary:
	var has_z := false
	var has_ch := false
	for rid in GameState.visited_rooms:
		var s := str(rid)
		if s.begins_with("z"):
			has_z = true
		elif s.begins_with("ch"):
			has_ch = true
	if has_ch and not has_z:
		return ROOM_LAYOUT
	if GameState.current_room_id.begins_with("ch") and not has_z:
		return ROOM_LAYOUT
	return PELAGOS_ROOM_LAYOUT


## 진행 중인 열림/닫힘 트윈을 멈춘다. 이전 닫힘 콜백이 새로 연 창을 끄는 일을 막는다.
func _kill_fade_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func open_map() -> void:
	if is_open:
		return
	_kill_fade_tween()
	is_open = true
	_just_opened = true
	visible = true
	if GameState.current_room_id.begins_with("z"):
		var zkey := GameState.current_room_id.substr(0, 3)
		var zinfo: Dictionary = GameState.get_pelagos_zone_by_id(zkey)
		title_label.text = "PELAGOS 심해 지도  ·  %s  (봉인 %d/3)" % [str(zinfo.get("name", "심해 개미굴")), GameState.get_unlocked_seal_count()]
	else:
		var pal: Dictionary = ChapterTheme.get_palette()
		var ch: int = ChapterTheme.current_chapter
		title_label.text = "%d장 · %s" % [ch, str(pal.get("name", "첫 번째 레인"))]
	canvas.queue_redraw()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_ctrl, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC)


func close_map() -> void:
	if not is_open:
		return
	_kill_fade_tween()
	is_open = false
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_ctrl, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC)
	_fade_tween.finished.connect(func() -> void:
		# 닫히는 사이 다시 열렸다면 새 창을 건드리지 않는다
		if not is_open:
			visible = false
			overlay_closed.emit()
	)


func get_rendered_room_ids() -> Array[String]:
	var out: Array[String] = []
	var layout := _get_active_layout()
	for rid in layout.keys():
		if GameState.is_room_visited(str(rid)):
			out.append(str(rid))
	return out


func _input(event: InputEvent) -> void:
	if not is_open or _just_opened:
		return
	if event.is_action_pressed("toggle_map") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_map()


func _process(delta: float) -> void:
	if _just_opened:
		_just_opened = false
	if is_open:
		_pulse_time += delta
		canvas.queue_redraw()


func _get_zone_line_color(ch: int) -> Color:
	if ch == 0:
		return Color("FFD27D")
	elif ch == 2:
		return Color("8CC8F5")
	elif ch == 3:
		return Color("9CF7FF")
	elif ch == 4:
		return Color("54E8D0")
	elif ch == 5:
		return Color("BFE8EC")
	elif ch == 8:
		return Color("FFD27D")
	elif ch == 11:
		return Color("FF6B5A")
	elif ch == 9:
		return Color("8A79D6")
	elif ch == 13:
		return Color("F4FCFD")
	return Color("9EF5F8")


func _on_canvas_draw() -> void:
	_draw_fade_hline(260.0, 1020.0, 112.0, 0.80)
	_draw_fade_hline(260.0, 1020.0, 612.0, 0.80)

	var layout := _get_active_layout()

	# Draw corridors & unvisited dashes
	for rid in layout.keys():
		var rid_s := str(rid)
		if not GameState.is_room_visited(rid_s):
			continue
		var info: Dictionary = layout[rid_s]
		var rect: Rect2 = info["rect"]
		var line_c := _get_zone_line_color(int(info.get("chapter", 1)))
		var exits: Array = info.get("exits", [])
		for target in exits:
			var t_s := str(target)
			if not layout.has(t_s):
				continue
			var t_info: Dictionary = layout[t_s]
			var t_rect: Rect2 = t_info["rect"]
			var c1 := rect.get_center()
			var c2 := t_rect.get_center()
			if GameState.is_room_visited(t_s):
				if rid_s < t_s:
					canvas.draw_line(c1, c2, Color(line_c.r, line_c.g, line_c.b, 0.55), 1.5, true)
			else:
				var dir := (c2 - c1).normalized()
				var start := c1 + dir * 28.0
				var wall_id := str(t_info.get("locked_wall", ""))
				if wall_id != "" and not GameState.is_wall_broken(wall_id):
					var mid := start + dir * 18.0
					var perp := Vector2(-dir.y, dir.x) * 8.0
					canvas.draw_line(mid - perp, mid + perp, Color("FF2E97"), 2.2, true)
				else:
					for k in range(3):
						var p0 := start + dir * (float(k) * 8.0)
						canvas.draw_line(p0, p0 + dir * 4.0, Color(line_c.r, line_c.g, line_c.b, 0.42), 1.2, true)

	# Draw visited rooms & markers
	for rid in layout.keys():
		var rid_s := str(rid)
		if not GameState.is_room_visited(rid_s):
			continue
		var info: Dictionary = layout[rid_s]
		var rect: Rect2 = info["rect"]
		var center := rect.get_center()
		var line_c := _get_zone_line_color(int(info.get("chapter", 1)))

		canvas.draw_rect(rect, Color(line_c.r, line_c.g, line_c.b, 0.07), true)
		var border_col := Color("FFD27D") if bool(info.get("final_door", false)) else Color(line_c.r, line_c.g, line_c.b, 0.88)
		canvas.draw_rect(rect, border_col, false, 2.2 if bool(info.get("final_door", false)) else 1.5)
		canvas.draw_string(FONT_REGULAR, rect.position + Vector2(6.0, 16.0), str(info.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 10.0, 12, Color(0.824, 0.910, 0.902, 0.85))

		if bool(info.get("bench", false)):
			var ba := 0.75 + 0.25 * (0.5 + 0.5 * sin(_pulse_time * TAU * 0.5))
			canvas.draw_circle(center + Vector2(0.0, 8.0), 8.0, Color(0.973, 0.894, 0.659, 0.35 * ba))
			canvas.draw_circle(center + Vector2(0.0, 8.0), 4.5, Color(0.973, 0.941, 0.824, ba))

		var boss_key := str(info.get("boss", ""))
		if boss_key != "":
			var defeated := GameState.is_boss_defeated(boss_key)
			var bcol := Color(line_c.r, line_c.g, line_c.b, 0.78) if defeated else Color(0.980, 0.439, 0.400, 0.95)
			var bc := center + Vector2(0.0, 4.0)
			var diamond := PackedVector2Array([bc + Vector2(0, -8), bc + Vector2(8, 0), bc + Vector2(0, 8), bc + Vector2(-8, 0), bc + Vector2(0, -8)])
			canvas.draw_polyline(diamond, bcol, 1.8, true)
			canvas.draw_circle(bc, 2.2, bcol)

		if bool(info.get("secret", false)):
			var sc := rect.position + Vector2(rect.size.x - 16.0, 16.0)
			var scol := Color(0.910, 1.0, 1.0, 0.90)
			canvas.draw_line(sc + Vector2(-5, 0), sc + Vector2(5, 0), scol, 1.5, true)
			canvas.draw_line(sc + Vector2(0, -5), sc + Vector2(0, 5), scol, 1.5, true)

		if rid_s == GameState.current_room_id:
			var p := fmod(_pulse_time, 1.2) / 1.2
			canvas.draw_arc(center, lerpf(6.0, 15.0, p), 0.0, TAU, 24, Color(line_c.r, line_c.g, line_c.b, 0.85 * (1.0 - p)), 1.6, true)
			canvas.draw_circle(center, 5.0, Color.WHITE)

	_draw_legend()


func _draw_legend() -> void:
	# Geometric legend drawn with canvas primitives (zero unsupported unicode glyphs like U+2726)
	var ly := 644.0
	var text_col := Color(0.86, 0.88, 0.86, 0.82)

	# 1. Current position dot
	canvas.draw_circle(Vector2(356.0, ly - 5.0), 4.5, Color.WHITE)
	canvas.draw_string(FONT_REGULAR, Vector2(368.0, ly), "현재 위치", HORIZONTAL_ALIGNMENT_LEFT, 90.0, 14, text_col)

	# 2. Memory bench warm circle
	canvas.draw_circle(Vector2(474.0, ly - 5.0), 5.0, Color(0.95, 0.82, 0.56, 0.92))
	canvas.draw_string(FONT_REGULAR, Vector2(486.0, ly), "기억의 창가", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 14, text_col)

	# 3. Boss diamond
	var bc := Vector2(616.0, ly - 5.0)
	var diamond := PackedVector2Array([bc + Vector2(0, -6), bc + Vector2(6, 0), bc + Vector2(0, 6), bc + Vector2(-6, 0), bc + Vector2(0, -6)])
	canvas.draw_polyline(diamond, Color(0.92, 0.44, 0.40, 0.95), 1.8, true)
	canvas.draw_string(FONT_REGULAR, Vector2(628.0, ly), "보스", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 14, text_col)

	# 4. Secret 4-point star (draw_colored_polygon instead of U+2726)
	var sc := Vector2(704.0, ly - 5.0)
	var star := PackedVector2Array([
		sc + Vector2(0, -7), sc + Vector2(2.2, -2.2),
		sc + Vector2(7, 0), sc + Vector2(2.2, 2.2),
		sc + Vector2(0, 7), sc + Vector2(-2.2, 2.2),
		sc + Vector2(-7, 0), sc + Vector2(-2.2, -2.2),
	])
	canvas.draw_colored_polygon(star, Color(0.95, 0.92, 0.78, 0.95))
	canvas.draw_string(FONT_REGULAR, Vector2(716.0, ly), "비밀", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 14, text_col)

	canvas.draw_string(FONT_REGULAR, Vector2(786.0, ly), "|    M / Tab / ESC 닫기", HORIZONTAL_ALIGNMENT_LEFT, 180.0, 14, Color(0.82, 0.86, 0.86, 0.68))


func _draw_fade_hline(x0: float, x1: float, y: float, max_a: float) -> void:
	var segs := 28
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a := sin(((t0 + t1) * 0.5) * PI) * max_a
		canvas.draw_line(Vector2(lerpf(x0, x1, t0), y), Vector2(lerpf(x0, x1, t1), y), Color(0.910, 1.0, 1.0, a), 1.0, true)
