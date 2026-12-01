extends CanvasLayer

## Borderless Memory Note Overlay (GRIS/Alto style).
## Displays verbatim text from data/story/season1_ko.json without modifying a single character.

signal overlay_closed

var is_open: bool = false
var _is_closing: bool = false
var _just_opened_frame: bool = false

@onready var root_control: Control = $Root
@onready var kicker_label: Label = $Root/Column/KickerLabel
@onready var title_label: Label = $Root/Column/TitleLabel
@onready var body_label: Label = $Root/Column/BodyLabel
@onready var divider: Control = $Root/Column/Divider


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_control.modulate.a = 0.0
	divider.draw.connect(_on_divider_draw)


func open_page(chapter_index: int, page_index: int) -> bool:
	if _is_closing:
		return false
	var chapter := GameState.get_chapter(chapter_index)
	var page := GameState.get_chapter_page(chapter_index, page_index)
	if page.is_empty():
		return false

	var ch_title := str(chapter.get("title", ""))
	kicker_label.text = "%s  ·  기억 %d" % [ch_title, page_index + 1]
	title_label.text = str(page.get("heading", ""))
	body_label.text = str(page.get("body", ""))
	GameState.mark_memory_read(chapter_index, page_index)

	is_open = true
	_is_closing = false
	_just_opened_frame = true
	visible = true
	divider.queue_redraw()

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(root_control, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	return true


func close_overlay() -> void:
	if not is_open or _is_closing:
		return
	is_open = false
	_is_closing = true
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(root_control, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	tween.finished.connect(func() -> void:
		_is_closing = false
		visible = false
		overlay_closed.emit()
	)


func _input(event: InputEvent) -> void:
	if not is_open or _just_opened_frame:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("jump") or event.is_action_pressed("melee") or event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		close_overlay()


func _process(_delta: float) -> void:
	if _just_opened_frame:
		_just_opened_frame = false


func _on_divider_draw() -> void:
	var w := divider.size.x
	var segs := 20
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var mid := (t0 + t1) * 0.5
		var a := sin(mid * PI) * 0.75
		divider.draw_line(Vector2(w * t0, 0.5), Vector2(w * t1, 0.5), Color(0.910, 1.0, 1.0, a), 1.0, true)
