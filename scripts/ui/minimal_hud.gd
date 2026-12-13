extends CanvasLayer

## Borderless GRIS/Alto-style minimal floating HUD (zero boxes/cards, top <= 52px).
## Supports heartbeat-line HP, energy line, 2-phase razor-thin boss gauge with trailing bar,
## chapter intro fade, ability/charm acquisition light-band banner, and demo completion choice.

signal demo_prompt_state_changed(is_open: bool)

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")
const ECG_SHADER := preload("res://scripts/ui/ecg_pulse.gdshader")
const TOP_HUD_MAX_Y := 52.0
const BOSS_BAR_WIDTH := 460.0
const BOSS_TRAIL_DELAY := 0.35
# 2D 잉크·셀 유리병(72x96). 세 장이 모두 있을 때만 쓰고, 없으면 구 픽셀 유리병으로 돌아간다
const INKCEL_VIALS := [
	"res://assets/inkcel/ui/hud_vial_full.png",
	"res://assets/inkcel/ui/hud_vial_empty.png",
	"res://assets/inkcel/ui/hud_vial_cracked.png",
]
const HP_PIP_ORIGIN := Vector2(28.0, 10.0)
const HP_PIP_SIZE := Vector2(18.0, 24.0)
const HP_PIP_GAP := 8.0

var _boss_name: String = ""
var _boss_hp: float = 0.0
var _boss_trail_hp: float = 0.0
var _boss_trail_wait: float = 0.0
var _boss_max_hp: float = 1.0
var _boss_active: bool = false
var _boss_phase: int = 1
var _boss_phase_flash: float = 0.0

var _anim_time: float = 0.0
var _last_hp: int = 5
var _pip_heal_progress: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
var _shatter_sparks: Array[Dictionary] = []
var _ecg_material: ShaderMaterial = null
var _vial_full_tex: Texture2D = null
var _vial_empty_tex: Texture2D = null
var _vial_cracked_tex: Texture2D = null
var _ink_vials: bool = false
var _pip_origin: Vector2 = HP_PIP_ORIGIN
var _pip_size: Vector2 = HP_PIP_SIZE
var _pip_gap: float = HP_PIP_GAP
var _weapon_icons: Dictionary = {}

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
var _area_tween: Tween = null

@onready var overlay: Control = $Overlay
@onready var ecg_bar: ColorRect = $Overlay/EcgBar
@onready var boss_label: Label = $Overlay/BossLabel
@onready var banner_title: Label = $Overlay/BannerTitle
@onready var banner_sub: Label = $Overlay/BannerSub
@onready var controls_hint: Label = $Overlay/ControlsHint
@onready var interact_prompt: Label = $Overlay/InteractPrompt
@onready var acq_category_lbl: Label = $Overlay/AcqCategory
@onready var acq_name_lbl: Label = $Overlay/AcqName
@onready var acq_desc_lbl: Label = $Overlay/AcqDesc
@onready var demo_prompt: Control = $Overlay/DemoPrompt
@onready var demo_opt_continue: Label = $Overlay/DemoPrompt/ContinueOpt
@onready var demo_opt_title: Label = $Overlay/DemoPrompt/TitleOpt
@onready var area_banner: Control = $Overlay/AreaBanner
@onready var zone_title_lbl: Label = $Overlay/AreaBanner/ZoneTitle
@onready var zone_depth_lbl: Label = $Overlay/AreaBanner/ZoneDepth


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_hp = GameState.hp
	_sync_pip_array(GameState.max_hp)
	_load_gothic_hud_textures()
	_setup_ecg_shader()
	_connect_once(GameState.stats_changed, _refresh)
	_connect_once(GameState.equipment_changed, _on_equipment_changed)
	_connect_once(GameState.boss_stats_changed, _on_boss_stats_changed)
	_connect_once(GameState.boss_phase_changed, _on_boss_phase_changed)
	_connect_once(GameState.state_banner_changed, _on_banner_changed)
	_connect_once(GameState.chapter_intro_requested, _on_chapter_intro)
	_connect_once(GameState.zone_banner_requested, _on_zone_banner_requested)
	_connect_once(GameState.acquisition_banner_requested, _on_acquisition_banner)
	_connect_once(GameState.demo_completed_requested, _on_demo_completed)
	_connect_once(HitFeel.damage_vignette_requested, _on_vignette)
	_connect_once(HitFeel.shake_scale_changed, _on_shake_changed)
	_connect_once(overlay.draw, _on_overlay_draw)
	_set_acq_visible(false)
	demo_prompt.visible = false
	_refresh()


func _exit_tree() -> void:
	# 전역 Autoload는 방이 바뀌어도 살아 있으므로, HUD가 사라질 때 연결을 직접 끊는다.
	if is_instance_valid(GameState):
		_disconnect_safe(GameState.stats_changed, _refresh)
		_disconnect_safe(GameState.equipment_changed, _on_equipment_changed)
		_disconnect_safe(GameState.boss_stats_changed, _on_boss_stats_changed)
		_disconnect_safe(GameState.boss_phase_changed, _on_boss_phase_changed)
		_disconnect_safe(GameState.state_banner_changed, _on_banner_changed)
		_disconnect_safe(GameState.chapter_intro_requested, _on_chapter_intro)
		_disconnect_safe(GameState.zone_banner_requested, _on_zone_banner_requested)
		_disconnect_safe(GameState.acquisition_banner_requested, _on_acquisition_banner)
		_disconnect_safe(GameState.demo_completed_requested, _on_demo_completed)
	if is_instance_valid(HitFeel):
		_disconnect_safe(HitFeel.damage_vignette_requested, _on_vignette)
		_disconnect_safe(HitFeel.shake_scale_changed, _on_shake_changed)
	if is_instance_valid(overlay):
		_disconnect_safe(overlay.draw, _on_overlay_draw)


# 이미 연결된 시그널은 건너뛰어 같은 함수가 두 번 호출되지 않게 한다.
func _connect_once(source: Signal, handler: Callable) -> void:
	if not source.is_connected(handler):
		source.connect(handler)


# 연결되어 있을 때만 끊어 "연결되지 않은 시그널" 오류를 막는다.
func _disconnect_safe(source: Signal, handler: Callable) -> void:
	if source.is_connected(handler):
		source.disconnect(handler)


# 장비가 바뀌면 HUD를 새로 그린다. (슬롯·아이템 값은 사용하지 않음)
func _on_equipment_changed(_slot: String, _item_id: String) -> void:
	_refresh()


func _load_gothic_hud_textures() -> void:
	_vial_full_tex = load("res://assets/ui/gothic_hud/vial_full.png") as Texture2D
	_vial_empty_tex = load("res://assets/ui/gothic_hud/vial_empty.png") as Texture2D
	_vial_cracked_tex = load("res://assets/ui/gothic_hud/vial_cracked.png") as Texture2D
	_ink_vials = INKCEL_VIALS.all(func(p: String) -> bool: return ResourceLoader.exists(p))
	if _ink_vials:
		_vial_full_tex = _load_smooth_texture(INKCEL_VIALS[0])
		_vial_empty_tex = _load_smooth_texture(INKCEL_VIALS[1])
		_vial_cracked_tex = _load_smooth_texture(INKCEL_VIALS[2])
		# 잉크 유리병은 무늬가 세밀해 조금 크게(24x32) 그린다. 맨 아래가 y=37이라 기력선(y=40)과 겹치지 않는다
		_pip_origin = Vector2(28.0, 5.0)
		_pip_size = Vector2(24.0, 32.0)
		_pip_gap = 4.0
		overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_weapon_icons.clear()
	for wid in WeaponData.WEAPON_ORDER:
		var def := WeaponData.get_weapon(wid)
		var t := load(str(def["icon"])) as Texture2D
		if t:
			_weapon_icons[wid] = t


## 큰 그림을 작게 줄여 그려도 외곽선이 깨지지 않도록 밉맵(미리 줄여 둔 그림)을 만들어 둔다.
func _load_smooth_texture(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	var img := tex.get_image() if tex else null
	if img == null:
		return tex
	if img.is_compressed() and img.decompress() != OK:
		return tex
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _setup_ecg_shader() -> void:
	if ecg_bar == null:
		return
	_ecg_material = ShaderMaterial.new()
	_ecg_material.shader = ECG_SHADER
	ecg_bar.material = _ecg_material
	_update_ecg_uniforms()


func _sync_pip_array(count: int) -> void:
	var target := maxi(1, count)
	while _pip_heal_progress.size() < target:
		_pip_heal_progress.append(1.0)
	if _pip_heal_progress.size() > target:
		_pip_heal_progress.resize(target)


func get_top_hud_bottom() -> float:
	var ecg_bottom := ecg_bar.offset_bottom if ecg_bar else 51.0
	return maxf(_pip_origin.y + _pip_size.y, maxf(ecg_bottom, 48.0))


func get_hp_pip_count() -> int:
	return maxi(1, GameState.max_hp)


func is_demo_open() -> bool:
	return _demo_open


func set_interact_prompt(prompt_text: String, show_flag: bool) -> void:
	if interact_prompt == null:
		return
	interact_prompt.text = prompt_text
	interact_prompt.visible = show_flag and prompt_text != ""


func is_interact_prompt_visible() -> bool:
	return interact_prompt != null and interact_prompt.visible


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
	_anim_time += delta
	_update_ecg_uniforms()

	if _vignette_alpha > 0.0:
		_vignette_alpha = maxf(0.0, _vignette_alpha - _vignette_decay * delta)

	if _boss_phase_flash > 0.0:
		_boss_phase_flash = maxf(0.0, _boss_phase_flash - delta * 2.2)

	if _boss_active and _boss_trail_hp > _boss_hp + 0.5:
		if _boss_trail_wait > 0.0:
			_boss_trail_wait = maxf(0.0, _boss_trail_wait - delta)
		else:
			_boss_trail_hp = move_toward(_boss_trail_hp, _boss_hp, _boss_max_hp * 1.35 * delta)
	elif _boss_active and _boss_trail_hp < _boss_hp:
		_boss_trail_hp = _boss_hp

	# Update heal fill tweens (0.25s bottom-to-top)
	for i in range(_pip_heal_progress.size()):
		if _pip_heal_progress[i] < 1.0:
			_pip_heal_progress[i] = minf(1.0, _pip_heal_progress[i] + delta / 0.25)

	# Update shatter sparks
	for i in range(_shatter_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _shatter_sparks[i]
		sp["age"] = float(sp["age"]) + delta
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
		if float(sp["age"]) >= float(sp["life"]):
			_shatter_sparks.remove_at(i)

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

	overlay.queue_redraw()


func _update_ecg_uniforms() -> void:
	if _ecg_material == null:
		return
	var energy_ratio := clampf(GameState.energy / maxf(1.0, GameState.max_energy), 0.0, 1.0)
	var low_hp := GameState.hp <= 2
	var can_focus := GameState.energy >= 33.0
	_ecg_material.set_shader_parameter("progress", energy_ratio)
	_ecg_material.set_shader_parameter("speed", 2.6 if low_hp else 1.25)
	_ecg_material.set_shader_parameter("amp", 0.44 if low_hp else 0.32)
	var col := Color(0.92, 0.36, 0.34, 0.96) if low_hp else Color(0.92, 0.74, 0.42, 0.96)
	_ecg_material.set_shader_parameter("line_color", col)
	var glow := (0.55 + 0.45 * sin(_anim_time * 6.0)) if can_focus else 0.0
	_ecg_material.set_shader_parameter("pulse_glow", glow)


func _on_boss_stats_changed(b_name: String, hp: float, max_hp: float, active: bool) -> void:
	_boss_name = b_name
	_boss_max_hp = maxf(1.0, max_hp)
	if not _boss_active and active:
		_boss_trail_hp = hp
		_boss_trail_wait = 0.0
		_boss_phase = 1
	elif active and hp < _boss_hp - 0.1:
		_boss_trail_wait = BOSS_TRAIL_DELAY
	_boss_hp = hp
	_boss_active = active
	boss_label.text = b_name if active else ""
	boss_label.visible = active
	overlay.queue_redraw()


func _on_boss_phase_changed(new_phase: int) -> void:
	_boss_phase = new_phase
	if new_phase >= 2:
		_boss_phase_flash = 1.0
	overlay.queue_redraw()


func _on_banner_changed(title: String, subtitle: String, show_banner: bool) -> void:
	banner_title.text = title
	banner_sub.text = subtitle
	banner_title.visible = show_banner
	banner_sub.visible = show_banner
	banner_title.modulate.a = 1.0
	banner_sub.modulate.a = 1.0


func _on_chapter_intro(title: String, beat: String) -> void:
	_on_zone_banner_requested(title, beat)


func _on_zone_banner_requested(zone_name: String, depth_subtitle: String) -> void:
	if area_banner == null or zone_title_lbl == null or zone_depth_lbl == null:
		return
	if _area_tween != null and _area_tween.is_valid():
		_area_tween.kill()
	zone_title_lbl.text = zone_name
	zone_depth_lbl.text = depth_subtitle
	area_banner.visible = true
	area_banner.modulate.a = 0.0
	_area_tween = create_tween()
	_area_tween.tween_property(area_banner, "modulate:a", 1.0, 0.40).set_trans(Tween.TRANS_SINE)
	_area_tween.tween_interval(2.20)
	_area_tween.tween_property(area_banner, "modulate:a", 0.0, 0.60).set_trans(Tween.TRANS_SINE)
	_area_tween.finished.connect(func() -> void:
		if is_instance_valid(area_banner):
			area_banner.visible = false
	)


func is_zone_banner_visible() -> bool:
	return area_banner != null and area_banner.visible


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


func _spawn_pip_shatter(pip_idx: int) -> void:
	var center := _get_pip_center(pip_idx)
	for k in range(6):
		var ang := float(k) * (TAU / 6.0) + 0.3
		var spd := 48.0 + float(k % 3) * 24.0
		_shatter_sparks.append({
			"pos": center,
			"vel": Vector2.from_angle(ang) * spd,
			"age": 0.0,
			"life": 0.26,
			"col": Color(0.980, 0.439, 0.400, 1.0),
		})


func _get_pip_center(pip_idx: int) -> Vector2:
	var x := _pip_origin.x + float(pip_idx) * (_pip_size.x + _pip_gap) + _pip_size.x * 0.5
	var y := _pip_origin.y + _pip_size.y * 0.5
	return Vector2(x, y)


func _refresh() -> void:
	_sync_pip_array(GameState.max_hp)
	var cur_hp: int = GameState.hp
	if cur_hp < _last_hp:
		for i in range(maxi(0, cur_hp), mini(_last_hp, GameState.max_hp)):
			_spawn_pip_shatter(i)
	elif cur_hp > _last_hp:
		for i in range(maxi(0, _last_hp), mini(cur_hp, GameState.max_hp)):
			_pip_heal_progress[i] = 0.0
	_last_hp = cur_hp
	_update_ecg_uniforms()
	_update_hint(HitFeel.shake_scale)
	overlay.queue_redraw()


func _update_hint(_scale: float) -> void:
	controls_hint.text = "이동: A/D · 점프: Space/Z · 공격/포고: X/J · 공명탄: C/K · 무기교체: 벤치(E/↑) · 대시: Shift · 지도: M/Tab · 설정: ESC"


func _build_droplet_polygon(center: Vector2, half_w: float, half_h: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -half_h),
		center + Vector2(half_w * 0.65, -half_h * 0.22),
		center + Vector2(half_w, half_h * 0.34),
		center + Vector2(half_w * 0.62, half_h * 0.86),
		center + Vector2(0.0, half_h),
		center + Vector2(-half_w * 0.62, half_h * 0.86),
		center + Vector2(-half_w, half_h * 0.34),
		center + Vector2(-half_w * 0.65, -half_h * 0.22),
	])


func _draw_hp_droplets() -> void:
	var max_hp := maxi(1, GameState.max_hp)
	var hp := clampi(GameState.hp, 0, max_hp)
	var critical := hp <= 1
	var fill_col := Color(0.95, 0.38, 0.36, 0.96) if critical else Color(0.96, 0.84, 0.58, 0.98)

	for i in range(max_hp):
		var c := _get_pip_center(i)
		var filled := i < hp
		var breathe := 1.0 + (sin(_anim_time * (7.5 if critical else 3.2) + float(i) * 0.55) * (0.09 if critical else 0.04))
		var sz := _pip_size * (breathe if filled else 1.0)
		var rect := Rect2(c - sz * 0.5, sz)

		if _vial_full_tex != null and _vial_cracked_tex != null:
			if filled:
				var tex := _vial_full_tex
				overlay.draw_texture_rect(tex, rect, false, Color(1.0, 0.65, 0.60, 1.0) if critical else Color.WHITE)
			else:
				var etex := _vial_cracked_tex if i == hp else (_vial_empty_tex if _vial_empty_tex else _vial_cracked_tex)
				overlay.draw_texture_rect(etex, rect, false, Color.WHITE if _ink_vials else Color(0.75, 0.78, 0.82, 0.65))
		else:
			var hw := sz.x * 0.46
			var hh := sz.y * 0.48
			var poly := _build_droplet_polygon(c, hw, hh)
			if filled:
				overlay.draw_colored_polygon(poly, fill_col)
			else:
				overlay.draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0.75, 0.86, 0.90, 0.26), 1.2, true)

	# Equipped weapon compact icon next to HP vials (y = 10..34 <= 52px)
	var wtex: Texture2D = _weapon_icons.get(GameState.equipped_weapon, null)
	if wtex != null:
		# 최대 체력이 늘어 유리병이 많아지면 무기 그림을 그만큼 오른쪽으로 민다
		var wx := maxf(168.0, _get_pip_center(max_hp - 1).x + _pip_size.x * 0.5 + 8.0)
		var wrect := Rect2(wx, 10.0, 24.0, 24.0)
		overlay.draw_texture_rect(wtex, wrect, false, Color.WHITE)
		overlay.draw_arc(Vector2(wx + 12.0, 22.0), 13.0, 0.0, TAU, 20, Color(0.86, 0.72, 0.44, 0.55), 1.1, true)

	# Shatter sparks on HP loss
	for sp in _shatter_sparks:
		var a := 1.0 - clampf(float(sp["age"]) / maxf(0.01, float(sp["life"])), 0.0, 1.0)
		var col: Color = sp["col"]
		col.a = a
		overlay.draw_circle(sp["pos"] as Vector2, 2.4 * a + 0.8, col)


func _draw_boss_filigree_bar(vp: Vector2) -> void:
	var bw := BOSS_BAR_WIDTH
	var bx := (vp.x - bw) * 0.5
	var by := 42.0
	var br := clampf(_boss_hp / _boss_max_hp, 0.0, 1.0)
	var tr := clampf(_boss_trail_hp / _boss_max_hp, 0.0, 1.0)
	var gauge_col := Color(0.980, 0.439, 0.400, 0.95) if _boss_phase >= 2 else Color(0.620, 0.961, 0.973, 0.95)
	var filigree_col := Color(0.910, 1.0, 1.0, 0.72)

	# 1px S-wave filigree ends (>= 16px each side)
	var left_filigree := PackedVector2Array([
		Vector2(bx - 22.0, by + 3.0),
		Vector2(bx - 14.0, by - 3.0),
		Vector2(bx - 6.0, by + 2.0),
		Vector2(bx, by),
	])
	var right_filigree := PackedVector2Array([
		Vector2(bx + bw, by),
		Vector2(bx + bw + 6.0, by - 2.0),
		Vector2(bx + bw + 14.0, by + 3.0),
		Vector2(bx + bw + 22.0, by - 3.0),
	])
	overlay.draw_polyline(left_filigree, filigree_col, 1.2, true)
	overlay.draw_polyline(right_filigree, filigree_col, 1.2, true)

	# Track + 0.35s delayed white trail + active HP line (4px razor-thin)
	overlay.draw_line(Vector2(bx, by), Vector2(bx + bw, by), Color(0.031, 0.055, 0.078, 0.45), 4.0, true)
	if tr > br:
		overlay.draw_line(Vector2(bx, by), Vector2(bx + bw * tr, by), Color(1.0, 1.0, 1.0, 0.65), 4.0, true)
	if br > 0.0:
		overlay.draw_line(Vector2(bx, by), Vector2(bx + bw * br, by), gauge_col, 4.0, true)

	# 50% Phase Diamond Tick
	var mid_x := bx + bw * 0.5
	var tick_r := 4.5 + _boss_phase_flash * 3.0
	var diamond := PackedVector2Array([
		Vector2(mid_x, by - tick_r),
		Vector2(mid_x + tick_r, by),
		Vector2(mid_x, by + tick_r),
		Vector2(mid_x - tick_r, by),
	])
	if _boss_phase >= 2:
		var phase_col := Color(0.980, 0.439, 0.400, 1.0).lerp(Color.WHITE, _boss_phase_flash)
		overlay.draw_colored_polygon(diamond, phase_col)
	else:
		overlay.draw_colored_polygon(diamond, Color(0.031, 0.055, 0.078, 0.85))
		overlay.draw_polyline(diamond + PackedVector2Array([diamond[0]]), filigree_col, 1.2, true)


func _on_overlay_draw() -> void:
	var vp := overlay.get_viewport_rect().size

	# 1. Borderless 5 Luminous HP Droplet Pips (Top-left, y=10..34; ECG bar below at y=40..51 <= 52px)
	_draw_hp_droplets()

	# 2. Razor-thin Centered Boss Gauge (460px, filigree ends, 0.35s delay bar, 50% diamond tick)
	if _boss_active:
		_draw_boss_filigree_bar(vp)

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
