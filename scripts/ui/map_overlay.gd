extends CanvasLayer

## Borderless Line-Art World Map Overlay (16 rooms across Zones 1-3) — PROCESS_MODE_ALWAYS.
## Matches 2~3구역 비주얼 가이드.md section 6 coordinates and chapter line colors.

signal overlay_closed

const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")

const ROOM_LAYOUT := {
	# === Zone 1: 첫 번째 레인 (5 rooms) ===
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

var is_open: bool = false
var _just_opened: bool = false
var _pulse_time: float = 0.0

@onready var root_ctrl: Control = $Root
@onready var title_label: Label = $Root/TitleLabel
@onready var canvas: Control = $Root/Canvas


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_ctrl.modulate.a = 0.0
	canvas.draw.connect(_on_canvas_draw)


func open_map() -> void:
	if is_open:
		return
	is_open = true
	_just_opened = true
	visible = true
	var pal: Dictionary = ChapterTheme.get_palette()
	var ch: int = ChapterTheme.current_chapter
	title_label.text = "%d장 · %s" % [ch, str(pal.get("name", "첫 번째 레인"))]
	canvas.queue_redraw()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(root_ctrl, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC)


func close_map() -> void:
	if not is_open:
		return
	is_open = false
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(root_ctrl, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC)
	tw.finished.connect(func() -> void:
		visible = false
		overlay_closed.emit()
	)


func get_rendered_room_ids() -> Array[String]:
	var out: Array[String] = []
	for rid in ROOM_LAYOUT.keys():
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
	if ch == 2:
		return Color("8CC8F5")
	elif ch == 3:
		return Color("9CF7FF")
	return Color("9EF5F8")


func _on_canvas_draw() -> void:
	_draw_fade_hline(260.0, 1020.0, 112.0, 0.80)
	_draw_fade_hline(260.0, 1020.0, 612.0, 0.80)

	# Draw corridors & unvisited dashes
	for rid in ROOM_LAYOUT.keys():
		var rid_s := str(rid)
		if not GameState.is_room_visited(rid_s):
			continue
		var info: Dictionary = ROOM_LAYOUT[rid_s]
		var rect: Rect2 = info["rect"]
		var line_c := _get_zone_line_color(int(info.get("chapter", 1)))
		var exits: Array = info.get("exits", [])
		for target in exits:
			var t_s := str(target)
			if not ROOM_LAYOUT.has(t_s):
				continue
			var t_info: Dictionary = ROOM_LAYOUT[t_s]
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
	for rid in ROOM_LAYOUT.keys():
		var rid_s := str(rid)
		if not GameState.is_room_visited(rid_s):
			continue
		var info: Dictionary = ROOM_LAYOUT[rid_s]
		var rect: Rect2 = info["rect"]
		var center := rect.get_center()
		var line_c := _get_zone_line_color(int(info.get("chapter", 1)))

		canvas.draw_rect(rect, Color(line_c.r, line_c.g, line_c.b, 0.07), true)
		canvas.draw_rect(rect, Color(line_c.r, line_c.g, line_c.b, 0.88), false, 1.5)
		canvas.draw_string(FONT_REGULAR, rect.position + Vector2(6.0, 16.0), str(info.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, 60.0, 12, Color(0.824, 0.910, 0.902, 0.65))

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
