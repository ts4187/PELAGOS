extends CanvasLayer

## Fullscreen 80%-visual / 20%-text cinematic story overlay for Ch1-3 intros & boss clears.
## Uses assets/story/<cutscene_id>.jpg with 5.0s Ken Burns (1.00 -> 1.07 zoom + gentle pan),
## floating CPUParticles2D light motes, and 1-2 verbatim lines from season1_ko.json.

signal cinematic_finished(cutscene_id: String)
signal overlay_closed

const DURATION := 5.0
const FADE_IN := 0.55
const FADE_OUT := 0.45

var is_open: bool = false
var _is_closing: bool = false
var _just_opened: bool = false
var _cutscene_id: String = ""
var _elapsed: float = 0.0

@onready var root_ctrl: Control = $Root
@onready var art_rect: TextureRect = $Root/ArtContainer/ArtRect
@onready var scrim_ctrl: Control = $Root/Scrim
@onready var particles: CPUParticles2D = $Root/LightMotes
@onready var kicker_lbl: Label = $Root/TextBox/KickerLabel
@onready var quote_lbl: Label = $Root/TextBox/QuoteLabel
@onready var skip_lbl: Label = $Root/SkipHint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_ctrl.modulate.a = 0.0
	scrim_ctrl.draw.connect(_on_scrim_draw)
	var soft_tex := load("res://assets/vfx/soft_particle.png") as Texture2D
	if particles and soft_tex:
		particles.texture = soft_tex
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		particles.material = mat


func play_cutscene(cutscene_id: String, chapter_index: int, is_clear: bool = false) -> bool:
	if _is_closing:
		return false
	var img_path := "res://assets/story/%s.jpg" % cutscene_id
	var tex := load(img_path) as Texture2D
	if tex == null:
		return false

	_cutscene_id = cutscene_id
	_elapsed = 0.0
	is_open = true
	_is_closing = false
	_just_opened = true

	art_rect.texture = tex
	art_rect.pivot_offset = art_rect.size * 0.5
	art_rect.scale = Vector2.ONE
	art_rect.position = Vector2(-16.0, -6.0)

	var ch := GameState.get_chapter(chapter_index)
	var ch_title := str(ch.get("title", "%d장" % chapter_index))
	var beat := str(ch.get("beat", ""))
	var objective := str(ch.get("objective", ""))
	var boss_name := str(ch.get("boss_name", ""))

	if is_clear:
		kicker_lbl.text = "%s  ·  기억 정화" % ch_title
		quote_lbl.text = "「%s」의 파도가 잠잠해졌습니다.\n%s" % [boss_name, beat] if boss_name != "" else beat
	else:
		kicker_lbl.text = ch_title
		quote_lbl.text = "%s\n%s" % [beat, objective] if objective != "" else beat

	GameState.mark_cutscene_seen(cutscene_id)
	visible = true
	particles.emitting = true
	scrim_ctrl.queue_redraw()

	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(root_ctrl, "modulate:a", 1.0, FADE_IN).set_trans(Tween.TRANS_SINE)
	return true


func skip_or_close() -> void:
	if not is_open or _is_closing:
		return
	is_open = false
	_is_closing = true
	particles.emitting = false
	var finished_id := _cutscene_id
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(root_ctrl, "modulate:a", 0.0, FADE_OUT).set_trans(Tween.TRANS_SINE)
	tw.finished.connect(func() -> void:
		_is_closing = false
		visible = false
		cinematic_finished.emit(finished_id)
		overlay_closed.emit()
	)


func _input(event: InputEvent) -> void:
	if not is_open or _just_opened or _elapsed < 0.35:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		skip_or_close()


func _process(delta: float) -> void:
	if _just_opened:
		_just_opened = false
	if not is_open:
		return
	_elapsed += delta
	var p := clampf(_elapsed / DURATION, 0.0, 1.0)
	# Ken Burns 1.00 -> 1.07 zoom + subtle cinematic pan
	var z := lerpf(1.00, 1.07, p)
	art_rect.pivot_offset = art_rect.size * 0.5
	art_rect.scale = Vector2(z, z)
	art_rect.position = Vector2(lerpf(-16.0, 16.0, p), lerpf(-6.0, 6.0, p))
	if _elapsed >= DURATION:
		skip_or_close()


func _on_scrim_draw() -> void:
	var vp := scrim_ctrl.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)
	# Top letterbox soft shadow (0..72px)
	scrim_ctrl.draw_rect(Rect2(0.0, 0.0, vp.x, 42.0), Color(0.02, 0.035, 0.055, 0.78))
	# Bottom gradient scrim (bottom 34% for crisp serif legibility)
	var steps := 18
	var start_y := vp.y * 0.62
	var h := vp.y - start_y
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var alpha := pow(t1, 1.4) * 0.90
		scrim_ctrl.draw_rect(Rect2(0.0, start_y + h * t0, vp.x, h * (t1 - t0) + 1.0), Color(0.02, 0.035, 0.055, alpha))
	# Delicate center light hairline above caption
	var lx0 := vp.x * 0.5 - 180.0
	var lx1 := vp.x * 0.5 + 180.0
	scrim_ctrl.draw_line(Vector2(lx0, vp.y - 168.0), Vector2(lx1, vp.y - 168.0), Color(0.620, 0.961, 0.973, 0.55), 1.0, true)
