extends CanvasLayer

## 80% Visual / 20% Text Vignette Memory Overlay (GRIS/Alto style).
## Displays upper 75% vignette illustration (assets/story/vignettes/ch0X_pY.jpg) with seamless
## bottom gradient fade + lower 25% title & auto-extracted 1-2 sentence excerpt (<= 90 chars).
## Pressing [F] toggles verbatim full-text mode from data/story/season1_ko.json (art alpha=0.25).

signal overlay_closed

var is_open: bool = false
var is_full_text_mode: bool = false
var _is_closing: bool = false
var _just_opened_frame: bool = false
var _current_chapter: int = 1
var _current_page: int = 0

@onready var root_control: Control = $Root
@onready var vignette_art: TextureRect = $Root/VignetteArt
@onready var vignette_mask: Control = $Root/VignetteMask
@onready var vignette_caption: VBoxContainer = $Root/VignetteCaption
@onready var vignette_kicker: Label = $Root/VignetteCaption/VignetteKicker
@onready var vignette_title: Label = $Root/VignetteCaption/VignetteTitle
@onready var summary_label: Label = $Root/VignetteCaption/SummaryLabel
@onready var full_column: VBoxContainer = $Root/Column
@onready var kicker_label: Label = $Root/Column/KickerLabel
@onready var title_label: Label = $Root/Column/TitleLabel
@onready var body_label: Label = $Root/Column/BodyLabel
@onready var divider: Control = $Root/Column/Divider
@onready var close_hint: Label = $Root/CloseHint


static func extract_summary_excerpt(body: String, max_chars: int = 90) -> String:
	var clean := body.strip_edges().replace("\n", " ")
	while clean.find("  ") != -1:
		clean = clean.replace("  ", " ")
	if clean.length() <= max_chars:
		return clean

	var first_dot := clean.find(".")
	if first_dot != -1:
		var second_dot := clean.find(".", first_dot + 1)
		if second_dot != -1 and second_dot + 1 <= max_chars:
			return clean.substr(0, second_dot + 1).strip_edges()
		if first_dot + 1 <= max_chars:
			return clean.substr(0, first_dot + 1).strip_edges()

	var cut := clean.substr(0, max_chars).strip_edges()
	return cut + "…"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_control.modulate.a = 0.0
	divider.draw.connect(_on_divider_draw)
	vignette_mask.draw.connect(_on_vignette_mask_draw)


func open_page(chapter_index: int, page_index: int) -> bool:
	if _is_closing:
		return false
	var chapter := GameState.get_chapter(chapter_index)
	var page := GameState.get_chapter_page(chapter_index, page_index)
	if page.is_empty():
		return false

	_current_chapter = chapter_index
	_current_page = page_index
	var ch_title := str(chapter.get("title", ""))
	var kicker_str := "%s  ·  기억 %d" % [ch_title, page_index + 1]
	var heading_str := str(page.get("heading", ""))
	var full_body := str(page.get("body", ""))

	kicker_label.text = kicker_str
	title_label.text = heading_str
	body_label.text = full_body

	vignette_kicker.text = kicker_str
	vignette_title.text = heading_str
	summary_label.text = extract_summary_excerpt(full_body, 90)

	var vig_path := "res://assets/story/vignettes/ch%02d_p%d.jpg" % [chapter_index, page_index]
	var tex := load(vig_path) as Texture2D
	vignette_art.texture = tex
	is_full_text_mode = (tex == null)
	_apply_view_mode()

	GameState.mark_memory_read(chapter_index, page_index)

	is_open = true
	_is_closing = false
	_just_opened_frame = true
	visible = true
	divider.queue_redraw()
	vignette_mask.queue_redraw()

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(root_control, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	return true


func toggle_full_text_mode() -> void:
	is_full_text_mode = not is_full_text_mode
	_apply_view_mode()


func _apply_view_mode() -> void:
	if is_full_text_mode:
		vignette_art.modulate.a = 0.25
		vignette_caption.visible = false
		full_column.visible = true
		close_hint.text = "[F] 일러스트 보기  ·  W / Space / ESC 닫기"
	else:
		vignette_art.modulate.a = 1.0
		vignette_caption.visible = true
		full_column.visible = false
		close_hint.text = "[F] 원문 전문 보기  ·  W / Space / ESC 닫기"
	vignette_mask.queue_redraw()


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
	if event.is_action_pressed("focus_heal") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F):
		get_viewport().set_input_as_handled()
		toggle_full_text_mode()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("jump") or event.is_action_pressed("melee") or event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		close_overlay()


func _process(_delta: float) -> void:
	if _just_opened_frame:
		_just_opened_frame = false


func _on_vignette_mask_draw() -> void:
	var vp := vignette_mask.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)
	var bg := Color(0.031, 0.055, 0.078, 1.0)
	# Seamless bottom fade-out gradient over lower half of the 540px vignette illustration
	var fade_top := 300.0
	var fade_bottom := 544.0
	var steps := 20
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a := pow(t1, 1.5)
		var y0 := lerpf(fade_top, fade_bottom, t0)
		var y1 := lerpf(fade_top, fade_bottom, t1)
		vignette_mask.draw_rect(Rect2(0.0, y0, vp.x, y1 - y0 + 1.0), Color(bg.r, bg.g, bg.b, a))
	vignette_mask.draw_rect(Rect2(0.0, fade_bottom, vp.x, vp.y - fade_bottom), bg)
	if not is_full_text_mode:
		var lx0 := vp.x * 0.5 - 160.0
		var lx1 := vp.x * 0.5 + 160.0
		vignette_mask.draw_line(Vector2(lx0, 504.0), Vector2(lx1, 504.0), Color(0.620, 0.961, 0.973, 0.50), 1.0, true)


func _on_divider_draw() -> void:
	var w := divider.size.x
	var segs := 20
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var mid := (t0 + t1) * 0.5
		var a := sin(mid * PI) * 0.75
		divider.draw_line(Vector2(w * t0, 0.5), Vector2(w * t1, 0.5), Color(0.910, 1.0, 1.0, a), 1.0, true)
