extends CanvasLayer

## Borderless GRIS/Alto-style minimal floating HUD (zero boxes/cards).
## Draws heartbeat-line HP bar, thin energy bar, razor-thin top boss bar,
## and coral damage pulse vignette.

var _boss_name: String = ""
var _boss_hp: float = 0.0
var _boss_max_hp: float = 1.0
var _boss_active: bool = false

var _vignette_alpha: float = 0.0
var _vignette_decay: float = 2.5

@onready var overlay: Control = $Overlay
@onready var boss_label: Label = $Overlay/BossLabel
@onready var banner_title: Label = $Overlay/BannerTitle
@onready var banner_sub: Label = $Overlay/BannerSub
@onready var controls_hint: Label = $Overlay/ControlsHint


func _ready() -> void:
	GameState.stats_changed.connect(_refresh)
	GameState.boss_stats_changed.connect(_on_boss_stats_changed)
	GameState.state_banner_changed.connect(_on_banner_changed)
	HitFeel.damage_vignette_requested.connect(_on_vignette)
	HitFeel.shake_scale_changed.connect(_on_shake_changed)
	overlay.draw.connect(_on_overlay_draw)
	_refresh()


func _process(delta: float) -> void:
	if _vignette_alpha > 0.0:
		_vignette_alpha = maxf(0.0, _vignette_alpha - _vignette_decay * delta)
		overlay.queue_redraw()


func _on_boss_stats_changed(b_name: String, hp: float, max_hp: float, active: bool) -> void:
	_boss_name = b_name
	_boss_hp = hp
	_boss_max_hp = maxf(1.0, max_hp)
	_boss_active = active
	boss_label.text = b_name if active else ""
	boss_label.visible = active
	overlay.queue_redraw()


func _on_banner_changed(title: String, subtitle: String, show_banner: bool) -> void:
	banner_title.text = title
	banner_sub.text = subtitle
	banner_title.visible = show_banner
	banner_sub.visible = show_banner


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
	controls_hint.text = "이동: A/D · 점프: Space/Z · 근접/포고: X/J · 빛탄: C/K · 물결 대시: Shift/L · 회복: F 홀드 · 흔들림(F1): %d%% · 재시작: R" % pct


func _on_overlay_draw() -> void:
	var vp := overlay.get_viewport_rect().size

	# 1. Borderless Heartbeat-line HP Gauge (Top-left, <= 52px high)
	var hp_ratio := clampf(float(GameState.hp) / float(maxi(1, GameState.max_hp)), 0.0, 1.0)
	var start_x := 28.0
	var bar_y := 28.0
	var bar_w := 210.0

	# Subtle heartbeat pulse icon
	var pulse_pts := PackedVector2Array([
		Vector2(start_x, bar_y),
		Vector2(start_x + 16, bar_y),
		Vector2(start_x + 22, bar_y - 12),
		Vector2(start_x + 29, bar_y + 13),
		Vector2(start_x + 36, bar_y - 6),
		Vector2(start_x + 42, bar_y),
	])
	overlay.draw_polyline(pulse_pts, Color(0.68, 0.96, 0.98, 0.95), 2.0, true)

	# Track + Luminous HP Line
	var track_x := start_x + 44.0
	overlay.draw_line(Vector2(track_x, bar_y), Vector2(track_x + bar_w, bar_y), Color(0.7, 0.9, 0.95, 0.22), 3.0, true)
	if hp_ratio > 0.0:
		overlay.draw_line(Vector2(track_x, bar_y), Vector2(track_x + bar_w * hp_ratio, bar_y), Color(0.75, 0.98, 1.0, 0.95), 3.5, true)

	# Energy (Soul) thin sub-line
	var energy_ratio := clampf(GameState.energy / maxf(1.0, GameState.max_energy), 0.0, 1.0)
	var energy_y := bar_y + 12.0
	overlay.draw_line(Vector2(track_x, energy_y), Vector2(track_x + bar_w * 0.72, energy_y), Color(0.9, 0.92, 0.98, 0.16), 2.0, true)
	if energy_ratio > 0.0:
		overlay.draw_line(Vector2(track_x, energy_y), Vector2(track_x + bar_w * 0.72 * energy_ratio, energy_y), Color(0.95, 0.92, 0.72, 0.9), 2.2, true)

	# 2. Razor-thin Centered Boss Gauge (no box)
	if _boss_active:
		var bw := 440.0
		var bx := (vp.x - bw) * 0.5
		var by := 36.0
		var br := clampf(_boss_hp / _boss_max_hp, 0.0, 1.0)
		overlay.draw_line(Vector2(bx, by), Vector2(bx + bw, by), Color(0.7, 0.9, 0.95, 0.22), 3.0, true)
		if br > 0.0:
			overlay.draw_line(Vector2(bx, by), Vector2(bx + bw * br, by), Color(0.78, 0.98, 1.0, 0.95), 3.5, true)

	# 3. Coral Pulse Damage Vignette (edge glow on hit)
	if _vignette_alpha > 0.01:
		var c := Color(0.95, 0.35, 0.35, _vignette_alpha * 0.36)
		var border := 28.0
		overlay.draw_rect(Rect2(0, 0, vp.x, border), c)
		overlay.draw_rect(Rect2(0, vp.y - border, vp.x, border), c)
		overlay.draw_rect(Rect2(0, 0, border, vp.y), c)
		overlay.draw_rect(Rect2(vp.x - border, 0, border, vp.y), c)
