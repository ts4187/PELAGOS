extends CanvasLayer

## Borderless Line-Art World Map Overlay (Tab / M / Gamepad Select) — PROCESS_MODE_ALWAYS.
## Renders only visited rooms from GameState.visited_rooms with pulsing current location,
## bench marker, boss diamond, secret star, and unvisited exit dashes.

signal overlay_closed

const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")

const ROOM_LAYOUT := {
	"ch01_01": {"rect": Rect2(180, 326, 110, 68), "label": "1-1", "exits": ["ch01_02"]},
	"ch01_02": {"rect": Rect2(326, 326, 134, 68), "label": "1-2", "exits": ["ch01_01", "ch01_03"]},
	"ch01_03": {"rect": Rect2(496, 326, 110, 68), "label": "1-3", "bench": true, "exits": ["ch01_02", "ch01_04"]},
	"ch01_04": {"rect": Rect2(642, 300, 146, 94), "label": "1-4", "secret": true, "exits": ["ch01_03", "ch01_05"]},
	"ch01_05": {"rect": Rect2(824, 276, 140, 118), "label": "1-5", "boss": true, "exits": ["ch01_04", "ch03_preview"]},
	"ch03_preview": {"rect": Rect2(1000, 300, 120, 94), "label": "3장", "exits": ["ch01_05"]},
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


func _on_canvas_draw() -> void:
	_draw_fade_hline(260.0, 1020.0, 112.0, 0.80)
	_draw_fade_hline(260.0, 1020.0, 612.0, 0.80)

	# Draw corridors & unvisited exit dashes
	for rid in ROOM_LAYOUT.keys():
		var rid_s := str(rid)
		if not GameState.is_room_visited(rid_s):
			continue
		var info: Dictionary = ROOM_LAYOUT[rid_s]
		var rect: Rect2 = info["rect"]
		var exits: Array = info.get("exits", [])
		for target in exits:
			var t_s := str(target)
			if not ROOM_LAYOUT.has(t_s):
				continue
			var t_rect: Rect2 = ROOM_LAYOUT[t_s]["rect"]
			if t_rect.position.x > rect.position.x:
				var y_mid := minf(rect.end.y, t_rect.end.y) - 24.0
				if GameState.is_room_visited(t_s):
					canvas.draw_line(Vector2(rect.end.x, y_mid), Vector2(t_rect.position.x, y_mid), Color(0.620, 0.961, 0.973, 0.78), 1.5, true)
				else:
					# Unvisited exit dashed line
					var x := rect.end.x + 2.0
					while x < rect.end.x + 32.0:
						canvas.draw_line(Vector2(x, y_mid), Vector2(x + 4.0, y_mid), Color(0.620, 0.961, 0.973, 0.42), 1.2, true)
						x += 8.0

	# Draw visited room line-art outlines & markers
	for rid in ROOM_LAYOUT.keys():
		var rid_s := str(rid)
		if not GameState.is_room_visited(rid_s):
			continue
		var info: Dictionary = ROOM_LAYOUT[rid_s]
		var rect: Rect2 = info["rect"]
		var center := rect.get_center()

		canvas.draw_rect(rect, Color(0.620, 0.961, 0.973, 0.06), true)
		canvas.draw_rect(rect, Color(0.620, 0.961, 0.973, 0.88), false, 1.5)
		canvas.draw_string(FONT_REGULAR, rect.position + Vector2(6.0, 18.0), str(info.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, 60.0, 12, Color(0.824, 0.910, 0.902, 0.65))

		# Bench marker
		if bool(info.get("bench", false)):
			var ba := 0.75 + 0.25 * (0.5 + 0.5 * sin(_pulse_time * TAU * 0.5))
			canvas.draw_circle(center + Vector2(0.0, 8.0), 9.0, Color(0.973, 0.894, 0.659, 0.35 * ba))
			canvas.draw_circle(center + Vector2(0.0, 8.0), 5.0, Color(0.973, 0.941, 0.824, ba))

		# Boss diamond marker
		if bool(info.get("boss", false)):
			var defeated := GameState.is_boss_defeated("ch_01_wave")
			var bcol := Color(0.620, 0.961, 0.973, 0.78) if defeated else Color(0.980, 0.439, 0.400, 0.95)
			var bc := center + Vector2(0.0, 4.0)
			var diamond := PackedVector2Array([bc + Vector2(0, -9), bc + Vector2(9, 0), bc + Vector2(0, 9), bc + Vector2(-9, 0), bc + Vector2(0, -9)])
			canvas.draw_polyline(diamond, bcol, 1.8, true)
			canvas.draw_circle(bc, 2.5, bcol)

		# Secret / charm star marker
		if bool(info.get("secret", false)):
			var sc := rect.position + Vector2(22.0, 26.0)
			var scol := Color(0.910, 1.0, 1.0, 0.90)
			canvas.draw_line(sc + Vector2(-6, 0), sc + Vector2(6, 0), scol, 1.5, true)
			canvas.draw_line(sc + Vector2(0, -6), sc + Vector2(0, 6), scol, 1.5, true)

		# Current player position pulsing dot
		if rid_s == GameState.current_room_id:
			var p := fmod(_pulse_time, 1.2) / 1.2
			canvas.draw_arc(center, lerpf(6.0, 16.0, p), 0.0, TAU, 24, Color(0.620, 0.961, 0.973, 0.85 * (1.0 - p)), 1.6, true)
			canvas.draw_circle(center, 5.5, Color.WHITE)


func _draw_fade_hline(x0: float, x1: float, y: float, max_a: float) -> void:
	var segs := 28
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a := sin(((t0 + t1) * 0.5) * PI) * max_a
		canvas.draw_line(Vector2(lerpf(x0, x1, t0), y), Vector2(lerpf(x0, x1, t1), y), Color(0.910, 1.0, 1.0, a), 1.0, true)
