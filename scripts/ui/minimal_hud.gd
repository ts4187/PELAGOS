extends CanvasLayer

## Borderless GRIS/Alto-style minimal floating HUD (zero boxes/cards, top <= 52px).
## Supports heartbeat-line HP, energy line, 2-phase razor-thin boss gauge with trailing bar,
## chapter intro fade, ability/charm acquisition light-band banner, and demo completion choice.

signal demo_prompt_state_changed(is_open: bool)

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")

var _boss_name: String = ""
var _boss_hp: float = 0.0
var _boss_trail_hp: float = 0.0
var _boss_max_hp: float = 1.0
var _boss_active: bool = false
var _boss_phase: int = 1

var _vignette_alpha: float = 0.0
var _vignette_decay: float = 2.5

# Acquisition banner state
var _acq_active: bool = false
var _acq_timer: float = 0.0
var _acq_alpha: float = 0.0
var _acq_category: String = ""
var _acq_name: String = ""
var _acq_desc: String = ""

# Demo complete prompt state
var _demo_open: bool = false
var _demo_selected: int = 0

@onready var overlay: Control = $Overlay
@onready var boss_label: Label = $Overlay/BossLabel
@onready var banner_title: Label = $Overlay/BannerTitle
@onready var banner_sub: Label = $Overlay/BannerSub
@onready var controls_hint: Label = $Overlay/ControlsHint
@onready var acq_category_lbl: Label = $Overlay/AcqCategory
@onready var acq_name_lbl: Label = $Overlay/AcqName
@onready var acq_desc_lbl: Label = $Overlay/AcqDesc
@onready var demo_prompt: Control = $Overlay/DemoPrompt
@onready var demo_opt_continue: Label = $Overlay/DemoPrompt/ContinueOpt
@onready var demo_opt_title: Label = $Overlay/DemoPrompt/TitleOpt


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.stats_changed.connect(_refresh)
	GameState.boss_stats_changed.connect(_on_boss_stats_changed)
	GameState.boss_phase_changed.connect(_on_boss_phase_changed)
	GameState.state_banner_changed.connect(_on_banner_changed)
	GameState.chapter_intro_requested.connect(_on_chapter_intro)
	GameState.acquisition_banner_requested.connect(_on_acquisition_banner)
	GameState.demo_completed_requested.connect(_on_demo_completed)
	HitFeel.damage_vignette_requested.connect(_on_vignette)
	HitFeel.shake_scale_changed.connect(_on_shake_changed)
	overlay.draw.connect(_on_overlay_draw)
	_set_acq_visible(false)
	demo_prompt.visible = false
	_refresh()


func is_demo_open() -> bool:
	return _demo_open


func _input(event: InputEvent) -> void:
	if not _demo_open:
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_right") or event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		_demo_selected = 1 - _demo_selected
		_refresh_demo_options()
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_close_demo_prompt(_demo_selected == 1)
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close_demo_prompt(false)


func _close_demo_prompt(go_title: bool) -> void:
	if not _demo_open:
		return
	_demo_open = false
	demo_prompt.visible = false
	demo_prompt_state_changed.emit(false)
	if go_title:
		RoomManager.go_to_title()


func _process(delta: float) -> void:
	var dirty := false
	if _vignette_alpha > 0.0:
		_vignette_alpha = maxf(0.0, _vignette_alpha - _vignette_decay * delta)
		dirty = true

	if _boss_active and absf(_boss_trail_hp - _boss_hp) > 0.5:
		_boss_trail_hp = move_toward(_boss_trail_hp, _boss_hp, _boss_max_hp * 1.4 * delta)
		dirty = true

	if _acq_active:
		_acq_timer += delta
		if _acq_timer < 0.35:
			_acq_alpha = _acq_timer / 0.35
		elif _acq_timer < 2.95:
			_acq_alpha = 1.0
			if _acq_timer > 0.80 and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("melee") or Input.is_action_just_pressed("pause")):
				_acq_timer = 2.95
		elif _acq_timer < 3.40:
			_acq_alpha = 1.0 - (_acq_timer - 2.95) / 0.45
		else:
			_acq_active = false
			_acq_alpha = 0.0
			_set_acq_visible(false)
		_apply_acq_alpha()
		dirty = true

	if dirty:
		overlay.queue_redraw()


func _on_boss_stats_changed(b_name: String, hp: float, max_hp: float, active: bool) -> void:
	_boss_name = b_name
	_boss_max_hp = maxf(1.0, max_hp)
	if not _boss_active and active:
		_boss_trail_hp = hp
		_boss_phase = 1
	_boss_hp = hp
	_boss_active = active
	boss_label.text = b_name if active else ""
	boss_label.visible = active
	overlay.queue_redraw()


func _on_boss_phase_changed(new_phase: int) -> void:
	_boss_phase = new_phase
	overlay.queue_redraw()


func _on_banner_changed(title: String, subtitle: String, show_banner: bool) -> void:
	banner_title.text = title
	banner_sub.text = subtitle
	banner_title.visible = show_banner
	banner_sub.visible = show_banner
	banner_title.modulate.a = 1.0
	banner_sub.modulate.a = 1.0


func _on_chapter_intro(title: String, beat: String) -> void:
	banner_title.text = title
	banner_sub.text = beat
	banner_title.visible = true
	banner_sub.visible = true
	banner_title.modulate.a = 0.0
	banner_sub.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(banner_title, "modulate:a", 1.0, 0.55)
	tw.parallel().tween_property(banner_sub, "modulate:a", 1.0, 0.55)
	tw.tween_interval(2.0)
	tw.tween_property(banner_title, "modulate:a", 0.0, 0.65)
	tw.parallel().tween_property(banner_sub, "modulate:a", 0.0, 0.65)
	tw.finished.connect(func() -> void:
		banner_title.visible = false
		banner_sub.visible = false
	)


func _on_acquisition_banner(category: String, item_name: String, description: String) -> void:
	_acq_category = category
	_acq_name = item_name
	_acq_desc = description
	_acq_active = true
	_acq_timer = 0.0
	_acq_alpha = 0.0
	acq_category_lbl.text = category
	acq_name_lbl.text = item_name
	acq_desc_lbl.text = description
	_set_acq_visible(true)
	_apply_acq_alpha()
	overlay.queue_redraw()


func _set_acq_visible(flag: bool) -> void:
	acq_category_lbl.visible = flag
	acq_name_lbl.visible = flag
	acq_desc_lbl.visible = flag


func _apply_acq_alpha() -> void:
	acq_category_lbl.modulate.a = _acq_alpha
	acq_name_lbl.modulate.a = _acq_alpha
	acq_desc_lbl.modulate.a = _acq_alpha


func _on_demo_completed() -> void:
	_demo_open = true
	_demo_selected = 0
	demo_prompt.visible = true
	_refresh_demo_options()
	demo_prompt_state_changed.emit(true)


func _refresh_demo_options() -> void:
	var opts := [demo_opt_continue, demo_opt_title]
	for i in range(opts.size()):
		var lbl: Label = opts[i]
		if i == _demo_selected:
			lbl.add_theme_color_override("font_color", Color.WHITE)
			lbl.add_theme_color_override("font_shadow_color", Color(0.620, 0.961, 0.973, 0.65))
			lbl.add_theme_constant_override("shadow_outline_size", 8)
		else:
			lbl.add_theme_color_override("font_color", Color(0.824, 0.910, 0.902, 0.70))
			lbl.remove_theme_color_override("font_shadow_color")
			lbl.remove_theme_constant_override("shadow_outline_size")


func _on_vignette(strength: float, duration: float) -> void:
	_vignette_alpha = maxf(_vignette_alpha, strength)
	_vignette_decay = strength / maxf(0.05, duration)
	overlay.queue_redraw()


func _on_shake_changed(scale: float) -> void:
	_update_hint(scale)


func _refresh() -> void:
	_update_hint(HitFeel.shake_scale)
	overlay.queue_redraw()


func _update_hint(scale: float) -> void:
	var pct := int(round(scale * 100.0))
	var dash_hint := "물결 대시: Shift/L · " if bool(GameState.abilities.get("wave_dash", false)) else ""
	controls_hint.text = "이동: A/D · 점프: Space/Z · 근접/포고: X/J · 빛탄: C/K · %s회복: F 홀드 · 설정: ESC · 흔들림(F1): %d%%" % [dash_hint, pct]


func _on_overlay_draw() -> void:
	var vp := overlay.get_viewport_rect().size

	# 1. Borderless Heartbeat-line HP Gauge (Top-left, <= 52px high)
	var hp_ratio := clampf(float(GameState.hp) / float(maxi(1, GameState.max_hp)), 0.0, 1.0)
	var hp_col := Color(0.980, 0.439, 0.400, 0.95) if hp_ratio <= 0.30 else Color(0.620, 0.961, 0.973, 0.95)
	var start_x := 28.0
	var bar_y := 28.0
	var bar_w := 176.0

	var pulse_pts := PackedVector2Array([
		Vector2(start_x, bar_y),
		Vector2(start_x + 16, bar_y),
		Vector2(start_x + 22, bar_y - 12),
		Vector2(start_x + 29, bar_y + 13),
		Vector2(start_x + 36, bar_y - 6),
		Vector2(start_x + 42, bar_y),
	])
	overlay.draw_polyline(pulse_pts, hp_col, 2.0, true)

	var track_x := start_x + 44.0
	overlay.draw_line(Vector2(track_x, bar_y), Vector2(track_x + bar_w, bar_y), Color(0.031, 0.055, 0.078, 0.38), 3.0, true)
	if hp_ratio > 0.0:
		overlay.draw_line(Vector2(track_x, bar_y), Vector2(track_x + bar_w * hp_ratio, bar_y), hp_col, 3.2, true)

	# Energy (Focus) thin sub-line (y = 44)
	var energy_ratio := clampf(GameState.energy / maxf(1.0, GameState.max_energy), 0.0, 1.0)
	var energy_y := 44.0
	overlay.draw_line(Vector2(track_x, energy_y), Vector2(track_x + 160.0, energy_y), Color(0.031, 0.055, 0.078, 0.28), 3.0, true)
	if energy_ratio > 0.0:
		overlay.draw_line(Vector2(track_x, energy_y), Vector2(track_x + 160.0 * energy_ratio, energy_y), Color(0.910, 1.0, 1.0, 0.90), 3.0, true)

	# 2. Razor-thin Centered Boss Gauge (no box, Phase 2 turns coral)
	if _boss_active:
		var bw := 440.0
		var bx := (vp.x - bw) * 0.5
		var by := 40.0
		var br := clampf(_boss_hp / _boss_max_hp, 0.0, 1.0)
		var tr := clampf(_boss_trail_hp / _boss_max_hp, 0.0, 1.0)
		var gauge_col := Color(0.980, 0.439, 0.400, 0.95) if _boss_phase >= 2 else Color(0.620, 0.961, 0.973, 0.95)
		overlay.draw_line(Vector2(bx, by), Vector2(bx + bw, by), Color(0.031, 0.055, 0.078, 0.45), 4.0, true)
		if tr > br:
			overlay.draw_line(Vector2(bx, by), Vector2(bx + bw * tr, by), Color(1.0, 1.0, 1.0, 0.60), 4.0, true)
		if br > 0.0:
			overlay.draw_line(Vector2(bx, by), Vector2(bx + bw * br, by), gauge_col, 4.0, true)

	# 3. Acquisition Light-band Banner (y = 210..356)
	if _acq_active and _acq_alpha > 0.01:
		var band_col := Color(0.031, 0.055, 0.078, 0.72 * _acq_alpha)
		overlay.draw_rect(Rect2(0.0, 210.0, vp.x, 146.0), band_col)
		var line_w := 480.0 * clampf(_acq_alpha, 0.0, 1.0)
		var lx := (vp.x - line_w) * 0.5
		overlay.draw_line(Vector2(lx, 216.0), Vector2(lx + line_w, 216.0), Color(0.620, 0.961, 0.973, 0.85 * _acq_alpha), 1.0, true)
		overlay.draw_line(Vector2(lx, 350.0), Vector2(lx + line_w, 350.0), Color(0.620, 0.961, 0.973, 0.85 * _acq_alpha), 1.0, true)

	# 4. Coral Pulse Damage Vignette (edge glow on hit)
	if _vignette_alpha > 0.01:
		var c := Color(0.95, 0.35, 0.35, _vignette_alpha * 0.36)
		var border := 28.0
		overlay.draw_rect(Rect2(0, 0, vp.x, border), c)
		overlay.draw_rect(Rect2(0, vp.y - border, vp.x, border), c)
		overlay.draw_rect(Rect2(0, 0, border, vp.y), c)
		overlay.draw_rect(Rect2(vp.x - border, 0, border, vp.y), c)
