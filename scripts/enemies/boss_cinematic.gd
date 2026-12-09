extends Node
class_name BossCinematic

## Unified 3-stage boss cinematic controller for Ch1 WaveBoss, Ch2 ClockBoss, Ch3 SignalBoss.
## - Intro: 2.8s first encounter (0.8s retry when GameState.boss_intro_seen[boss_id] == true),
##   56px letterbox bars, 1.12x camera zoom/pan to boss, 36px GowunBatang boss name splash, skippable.
## - Phase 2: 1.2s transition with 0.4s slow-motion + zoom pulse + reactive background trigger.
## - Defeat: 3.5s climax with 0.35x slow-motion, 5 crack light rays, pure-white purification flash,
##   and handoff to ch0X_clear CinematicStoryOverlay.

signal intro_finished
signal phase2_cinematic_finished
signal defeat_cinematic_finished(clear_cutscene_id: String, chapter_num: int)
signal seal_vision_finished(chapter_num: int)

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")
const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")
const SEAL_VISION_TEX := preload("res://assets/vfx/seal_vision_whale.png")

const INTRO_FIRST_DURATION := 2.8
const INTRO_RETRY_DURATION := 0.8
const PHASE2_DURATION := 1.2
const DEFEAT_DURATION := 3.5
const SEAL_VISION_DURATION := 3.0
const LETTERBOX_HEIGHT := 56.0

enum Mode { NONE, INTRO, PHASE2, DEFEAT, SEAL_VISION }

var _mode: Mode = Mode.NONE
var _elapsed: float = 0.0
var _duration: float = 0.0
var _boss_id: String = ""
var _boss_name: String = ""
var _chapter_num: int = 1
var _seal_title: String = "제1 공명 봉인 해제 — 고래의 기억"
var _seal_quote: String = "\"우리는 빛을 원했고, 고래는 심장을 내어주었다.\""
var _boss_node: Node2D = null
var _player_node: CharacterBody2D = null
var _camera: Camera2D = null
var _base_zoom: Vector2 = Vector2(1.75, 1.75)
var _defeat_screen_pos: Vector2 = Vector2(920.0, 420.0)
var _just_started: bool = false

var _layer: CanvasLayer = null
var _seal_sprite: Sprite2D = null
var _canvas: Control = null


static func get_intro_duration(boss_id: String) -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		var gs := tree.root.get_node_or_null("GameState")
		if gs and bool(gs.call("is_boss_intro_seen", boss_id)):
			return INTRO_RETRY_DURATION
	return INTRO_FIRST_DURATION


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.name = "BossCinematicLayer"
	_layer.layer = 109
	add_child(_layer)

	_seal_sprite = Sprite2D.new()
	_seal_sprite.name = "SealVisionSprite"
	_seal_sprite.texture = SEAL_VISION_TEX
	_seal_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal_sprite.centered = false
	_seal_sprite.scale = Vector2(4.0, 4.0)
	_seal_sprite.visible = false
	_layer.add_child(_seal_sprite)

	_canvas = Control.new()
	_canvas.name = "CinematicCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_canvas_draw)
	_layer.add_child(_canvas)
	_layer.visible = false


func is_playing() -> bool:
	return _mode != Mode.NONE


func _capture_base_zoom(cam_node: Camera2D) -> void:
	if is_instance_valid(cam_node):
		var parent_room := get_parent()
		if parent_room and parent_room.get("BASE_CAMERA_ZOOM") is Vector2:
			_base_zoom = parent_room.get("BASE_CAMERA_ZOOM") as Vector2
		else:
			_base_zoom = cam_node.zoom


func play_intro(boss_id: String, boss_name: String, chapter_num: int, boss_node: Node2D, player_node: CharacterBody2D, cam_node: Camera2D) -> void:
	_boss_id = boss_id
	_boss_name = boss_name
	_chapter_num = chapter_num
	_boss_node = boss_node
	_player_node = player_node
	_camera = cam_node
	_capture_base_zoom(cam_node)
	_duration = get_intro_duration(boss_id)
	_elapsed = 0.0
	_mode = Mode.INTRO
	_just_started = true

	var gs := get_node_or_null("/root/GameState")
	if gs:
		gs.call("mark_boss_intro_seen", boss_id)
	if is_instance_valid(_player_node):
		_player_node.input_locked = true
	if is_instance_valid(_boss_node):
		_boss_node.set("cinematic_paused", true)

	_layer.visible = true
	_canvas.queue_redraw()


func play_phase2(chapter_num: int, boss_node: Node2D, cam_node: Camera2D) -> void:
	if _mode == Mode.DEFEAT:
		return
	_chapter_num = chapter_num
	_boss_node = boss_node
	_camera = cam_node
	_capture_base_zoom(cam_node)
	_duration = PHASE2_DURATION
	_elapsed = 0.0
	_mode = Mode.PHASE2
	_just_started = true

	var hf := get_node_or_null("/root/HitFeel")
	if hf:
		hf.call("trigger_slowmo", 0.35, 400)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", "boss_phase2_drop", 0.02, 0.0)

	_layer.visible = true
	_canvas.queue_redraw()


func play_defeat(boss_id: String, chapter_num: int, defeat_world_pos: Vector2, player_node: CharacterBody2D, cam_node: Camera2D) -> void:
	_boss_id = boss_id
	_chapter_num = chapter_num
	_player_node = player_node
	_camera = cam_node
	_capture_base_zoom(cam_node)
	_duration = DEFEAT_DURATION
	_elapsed = 0.0
	_mode = Mode.DEFEAT
	_just_started = true

	if is_instance_valid(_camera):
		var cam_pos := _camera.global_position
		_defeat_screen_pos = Vector2(640.0, 360.0) + (defeat_world_pos - cam_pos) * _base_zoom
	else:
		_defeat_screen_pos = Vector2(920.0, 380.0)

	var hf := get_node_or_null("/root/HitFeel")
	if hf:
		hf.call("trigger_slowmo", 0.35, 1100)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", "enemy_death_purify", 0.02, 1.0)

	if _seal_sprite:
		_seal_sprite.visible = false
	_layer.visible = true
	_canvas.queue_redraw()


func play_seal_vision(chapter_num: int, player_node: CharacterBody2D = null, cam_node: Camera2D = null, zone_key_override: String = "") -> void:
	_chapter_num = clampi(chapter_num, 1, 3)
	_player_node = player_node
	_camera = cam_node
	if cam_node != null:
		_capture_base_zoom(cam_node)
	_duration = SEAL_VISION_DURATION
	_elapsed = 0.0
	_mode = Mode.SEAL_VISION
	_just_started = true

	var gs := get_node_or_null("/root/GameState")
	if gs:
		var zinfo: Dictionary = gs.call("get_pelagos_zone_by_id", zone_key_override) if zone_key_override != "" else gs.call("get_pelagos_zone", _chapter_num)
		_seal_title = str(zinfo.get("seal_title", "제%d 공명 봉인 해제 — 고래의 기억" % _chapter_num))
		_seal_quote = str(zinfo.get("seal_quote", "\"우리는 빛을 원했고, 고래는 심장을 내어주었다.\""))
	else:
		_seal_title = "제%d 공명 봉인 해제 — 고래의 기억" % _chapter_num
		_seal_quote = "\"우리는 빛을 원했고, 고래는 심장을 내어주었다.\""

	if is_instance_valid(_player_node):
		_player_node.input_locked = true
	if _seal_sprite:
		_seal_sprite.visible = true
		_seal_sprite.scale = Vector2(4.0, 4.0)
	_layer.visible = true
	_canvas.queue_redraw()


func skip_current() -> void:
	if _mode == Mode.NONE:
		return
	_finish_current()


func _input(event: InputEvent) -> void:
	# 4-1.5C P2-1 Fix: Never intercept player jump/input during active Phase 2 combat transition!
	if _mode == Mode.NONE or _mode == Mode.PHASE2 or _just_started:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		skip_current()


func _process(delta: float) -> void:
	if _just_started:
		_just_started = false
	if _mode == Mode.NONE:
		return

	_elapsed += delta

	match _mode:
		Mode.INTRO, Mode.PHASE2, Mode.DEFEAT, Mode.SEAL_VISION:
			if is_instance_valid(_camera):
				_camera.zoom = _base_zoom

	_canvas.queue_redraw()
	if _elapsed >= _duration:
		_finish_current()


func _finish_current() -> void:
	var finished_mode := _mode
	_mode = Mode.NONE
	_layer.visible = false
	if _seal_sprite:
		_seal_sprite.visible = false

	# Anti-softlock guarantee: always restore room base zoom, player input, and boss state
	if is_instance_valid(_camera):
		_camera.zoom = _base_zoom
	if is_instance_valid(_player_node):
		_player_node.input_locked = false
	if is_instance_valid(_boss_node):
		_boss_node.set("cinematic_paused", false)

	match finished_mode:
		Mode.INTRO:
			intro_finished.emit()
		Mode.PHASE2:
			phase2_cinematic_finished.emit()
		Mode.DEFEAT:
			var clear_id := "ch%02d_clear" % _chapter_num
			defeat_cinematic_finished.emit(clear_id, _chapter_num)
		Mode.SEAL_VISION:
			seal_vision_finished.emit(_chapter_num)


func _draw_four_point_star(center: Vector2, outer_r: float, col: Color) -> void:
	var inner_r := outer_r * 0.34
	var pts := PackedVector2Array([
		center + Vector2(0.0, -outer_r),
		center + Vector2(inner_r, -inner_r),
		center + Vector2(outer_r, 0.0),
		center + Vector2(inner_r, inner_r),
		center + Vector2(0.0, outer_r),
		center + Vector2(-inner_r, inner_r),
		center + Vector2(-outer_r, 0.0),
		center + Vector2(-inner_r, -inner_r),
	])
	_canvas.draw_colored_polygon(pts, col)


func _on_canvas_draw() -> void:
	if _mode == Mode.NONE:
		return
	var vp := _canvas.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)
	var p := clampf(_elapsed / maxf(0.05, _duration), 0.0, 1.0)

	match _mode:
		Mode.INTRO:
			var bar_t := sin(minf(1.0, p * 4.0) * PI * 0.5) * (1.0 - maxf(0.0, (p - 0.80) / 0.20))
			var bh := LETTERBOX_HEIGHT * clampf(bar_t, 0.0, 1.0)
			_canvas.draw_rect(Rect2(0.0, 0.0, vp.x, bh), Color(0.02, 0.03, 0.05, 0.96))
			_canvas.draw_rect(Rect2(0.0, vp.y - bh, vp.x, bh), Color(0.02, 0.03, 0.05, 0.96))

			var text_a := clampf(sin(p * PI) * 1.45, 0.0, 1.0)
			var cy := vp.y * 0.5 - 12.0
			_canvas.draw_string(FONT_SERIF, Vector2(0.0, cy), _boss_name, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 36, Color(0.97, 0.99, 0.99, text_a))
			var half_w := 180.0 * text_a
			_canvas.draw_line(Vector2(vp.x * 0.5 - half_w, cy + 16.0), Vector2(vp.x * 0.5 + half_w, cy + 16.0), Color(0.620, 0.961, 0.973, 0.78 * text_a), 1.5, true)
			_canvas.draw_string(FONT_REGULAR, Vector2(0.0, vp.y - 18.0), "Space / ESC 건너뛰기", HORIZONTAL_ALIGNMENT_CENTER, vp.x, 12, Color(0.82, 0.92, 0.94, 0.55 * text_a))
		Mode.PHASE2:
			var flash_a := (1.0 - p) * 0.35
			var phase_col := Color(0.980, 0.439, 0.400, flash_a) if _chapter_num == 1 else (Color(0.961, 0.651, 0.290, flash_a) if _chapter_num == 2 else Color(1.0, 0.18, 0.59, flash_a))
			_canvas.draw_rect(Rect2(0.0, 0.0, vp.x, vp.y), phase_col)
		Mode.DEFEAT:
			# 5 radiating crack light beams from boss position
			var ray_a := clampf(sin(minf(p / 0.72, 1.0) * PI), 0.0, 1.0)
			if ray_a > 0.01:
				var angles: Array[float] = [-2.55, -1.75, -0.95, -0.25, 0.65]
				for i in range(angles.size()):
					var ang := angles[i] + p * 0.12
					var dir := Vector2.from_angle(ang)
					var perp := dir.orthogonal()
					var ray_len := lerpf(120.0, 1100.0, clampf(p * 1.3, 0.0, 1.0))
					var w_base := lerpf(6.0, 26.0, ray_a)
					var poly := PackedVector2Array([
						_defeat_screen_pos - perp * (w_base * 0.3),
						_defeat_screen_pos + perp * (w_base * 0.3),
						_defeat_screen_pos + dir * ray_len + perp * w_base,
						_defeat_screen_pos + dir * ray_len - perp * w_base,
					])
					_canvas.draw_colored_polygon(poly, Color(0.92, 0.99, 1.0, 0.72 * ray_a))
			# Pure-white purification flash (peaks around p = 0.74)
			var white_a := 0.0
			if p > 0.45 and p < 0.75:
				white_a = ((p - 0.45) / 0.30) * 0.92
			elif p >= 0.75:
				white_a = (1.0 - (p - 0.75) / 0.25) * 0.92
			if white_a > 0.01:
				_canvas.draw_rect(Rect2(0.0, 0.0, vp.x, vp.y), Color(1.0, 1.0, 1.0, clampf(white_a, 0.0, 0.95)))
		Mode.SEAL_VISION:
			var vis_a := clampf(minf(p / 0.14, 1.0) * minf((1.0 - p) / 0.16, 1.0), 0.0, 1.0)
			if _seal_sprite:
				_seal_sprite.modulate.a = vis_a
			_canvas.draw_rect(Rect2(0.0, 488.0, vp.x, 232.0), Color(0.016, 0.047, 0.075, 0.78 * vis_a))
			var gold := Color(0.988, 0.824, 0.490, vis_a)
			_draw_four_point_star(Vector2(vp.x * 0.5 - 230.0, 542.0), 8.0, gold)
			_draw_four_point_star(Vector2(vp.x * 0.5 + 230.0, 542.0), 8.0, gold)
			_canvas.draw_string(FONT_SERIF, Vector2(0.0, 550.0), _seal_title, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 22, gold)
			_canvas.draw_string(FONT_SERIF, Vector2(0.0, 608.0), _seal_quote, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 26, Color(0.94, 0.98, 0.97, vis_a))
			_canvas.draw_string(FONT_REGULAR, Vector2(0.0, 678.0), "Space / Enter 건너뛰기", HORIZONTAL_ALIGNMENT_CENTER, vp.x, 12, Color(0.68, 0.86, 0.88, 0.60 * vis_a))
