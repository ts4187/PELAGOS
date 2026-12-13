extends CanvasLayer

## Silksong-style Deep-Sea Bench Weapon & Charm Swap Modal (Bench ONLY).
## Opening restores full HP & Resonance gauge and saves respawn point.
## Mid-combat weapon hot-swap is disabled; only unlocked weapons can be equipped here.

signal overlay_closed
signal weapon_swapped(weapon_id: String)

const FONT_SERIF := preload("res://assets/fonts/GowunBatang-Regular.ttf")
const FONT_REGULAR := preload("res://assets/fonts/Pretendard-Regular.otf")
const FONT_SEMIBOLD := preload("res://assets/fonts/Pretendard-SemiBold.otf")

const BRASS := Color("C99A4B")
const JADE := Color("54E8D0")

const TAB_WEAPONS := 0
const TAB_CHARMS := 1

var is_open: bool = false
var active_tab: int = TAB_WEAPONS
var _weapon_idx: int = 0
var _charm_idx: int = 0
var _just_opened: bool = false
var _fade_tween: Tween = null
var _slot_error_timer: float = 0.0
var _weapon_icons: Dictionary = {}
var _charm_icons: Dictionary = {}

@onready var root_ctrl: Control = $Root
@onready var canvas: Control = $Root/Canvas


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root_ctrl.modulate.a = 0.0
	_load_icons()
	canvas.draw.connect(_on_canvas_draw)


func _load_icons() -> void:
	_weapon_icons.clear()
	for wid in WeaponData.WEAPON_ORDER:
		var wdef := WeaponData.get_weapon(wid)
		var path := str(wdef.get("icon", ""))
		if path != "" and ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex:
				_weapon_icons[wid] = tex
	_charm_icons.clear()
	for cid in GameState.CHARM_ORDER:
		var path := "res://assets/ui/charms/%s.png" % cid
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex:
				_charm_icons[cid] = tex


## 진행 중인 열림/닫힘 트윈을 멈춘다. 이전 닫힘 콜백이 새로 연 창을 끄는 일을 막는다.
func _kill_fade_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func open_bench(room_id: String = "") -> void:
	if is_open:
		return
	_kill_fade_tween()
	# 에너지를 먼저 채워 두면 stats_changed 1회로 체력·에너지가 함께 갱신되고, 저장에도 가득 찬 값이 들어간다
	GameState.energy = GameState.max_energy
	if room_id != "":
		GameState.rest_at_bench(room_id)  # 체력 회복 + stats_changed 1회 + 저장
	else:
		GameState.hp = GameState.max_hp
		GameState.stats_changed.emit()
	GameState.is_at_bench = true
	is_open = true
	_just_opened = true
	active_tab = TAB_WEAPONS
	_weapon_idx = maxi(0, WeaponData.WEAPON_ORDER.find(GameState.equipped_weapon))
	_charm_idx = 0
	_slot_error_timer = 0.0
	visible = true
	canvas.queue_redraw()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_ctrl, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)


func close_bench() -> void:
	if not is_open:
		return
	_kill_fade_tween()
	is_open = false
	GameState.is_at_bench = false
	GameState.save_game()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(root_ctrl, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	_fade_tween.finished.connect(func() -> void:
		# 닫히는 사이 다시 열렸다면 새 창을 건드리지 않는다
		if not is_open:
			visible = false
			overlay_closed.emit()
	)


func select_weapon_by_id(weapon_id: String) -> bool:
	if not is_open or not GameState.is_at_bench:
		return false
	if not GameState.is_weapon_unlocked(weapon_id):
		_slot_error_timer = 0.25
		canvas.queue_redraw()
		return false
	var ok := GameState.equip_weapon(weapon_id)
	if ok:
		_weapon_idx = maxi(0, WeaponData.WEAPON_ORDER.find(weapon_id))
		weapon_swapped.emit(weapon_id)
		_play_ui_sfx("ui_charm_equip")
		canvas.queue_redraw()
	return ok


func set_tab(tab_idx: int) -> void:
	active_tab = clampi(tab_idx, TAB_WEAPONS, TAB_CHARMS)
	canvas.queue_redraw()


func _play_ui_sfx(id: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", id, 0.03, -3.0)


func _process(delta: float) -> void:
	if _just_opened:
		_just_opened = false
	if _slot_error_timer > 0.0:
		_slot_error_timer = maxf(0.0, _slot_error_timer - delta)
		canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if _just_opened:
		_block_world_shortcut(event)
		return
	var key_ev := event as InputEventKey
	var pressed_e: bool = key_ev != null and key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_E
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or pressed_e:
		get_viewport().set_input_as_handled()
		close_bench()
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		get_viewport().set_input_as_handled()
		active_tab = TAB_CHARMS if active_tab == TAB_WEAPONS else TAB_WEAPONS
		_play_ui_sfx("ui_move")
		canvas.queue_redraw()
	elif event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		if active_tab == TAB_WEAPONS:
			_weapon_idx = (_weapon_idx - 1 + WeaponData.WEAPON_ORDER.size()) % WeaponData.WEAPON_ORDER.size()
		else:
			_charm_idx = (_charm_idx - 1 + GameState.CHARM_ORDER.size()) % GameState.CHARM_ORDER.size()
		_play_ui_sfx("ui_move")
		canvas.queue_redraw()
	elif event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		if active_tab == TAB_WEAPONS:
			_weapon_idx = (_weapon_idx + 1) % WeaponData.WEAPON_ORDER.size()
		else:
			_charm_idx = (_charm_idx + 1) % GameState.CHARM_ORDER.size()
		_play_ui_sfx("ui_move")
		canvas.queue_redraw()
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if active_tab == TAB_WEAPONS:
			var wid: String = WeaponData.WEAPON_ORDER[_weapon_idx]
			select_weapon_by_id(wid)
		else:
			var cid: String = GameState.CHARM_ORDER[_charm_idx]
			if not GameState.toggle_charm(cid):
				_slot_error_timer = 0.25
			else:
				_play_ui_sfx("ui_charm_equip")
			canvas.queue_redraw()
	else:
		_block_world_shortcut(event)


## 벤치가 열려 있는 동안 지도(Tab) 같은 월드 단축키가 뒤쪽 방으로 새어나가지 않게 막는다.
func _block_world_shortcut(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func _on_canvas_draw() -> void:
	# Right-aligned Silksong-style Deep-Sea Bench modal panel (matching mockup 02_ingame_z00_harbor_bench_ui.png)
	var panel := Rect2(700.0, 74.0, 524.0, 566.0)
	# 짙은 심해 남색 바탕 + 얇은 황동(바깥)·옥색(안쪽) 이중 잉크 테두리
	canvas.draw_rect(panel.grow(3.0), Color("040608"), false, 4.0, true)
	canvas.draw_rect(panel, Color8(7, 19, 30, 235))
	canvas.draw_rect(panel, BRASS, false, 1.6, true)
	canvas.draw_rect(panel.grow(-6.0), Color(JADE, 0.55), false, 1.0, true)
	_draw_corner_studs(panel)

	# Header
	canvas.draw_string(FONT_SEMIBOLD, Vector2(panel.position.x + 24.0, panel.position.y + 38.0), "심해 벤치  |  유물 무기 · 부적 교체", HORIZONTAL_ALIGNMENT_LEFT, 476.0, 20, Color("FFD27D"))
	canvas.draw_line(Vector2(panel.position.x + 20.0, panel.position.y + 52.0), Vector2(panel.end.x - 20.0, panel.position.y + 52.0), Color("2E9A9E"), 2.0)

	# 2 Tabs
	var tab_labels: Array[String] = ["유물 무기 (벤치 전용)", "부적 (%d/%d)" % [GameState.get_used_charm_slots(), GameState.max_charm_slots]]
	for t in range(2):
		var tx := panel.position.x + 24.0 + float(t) * 244.0
		var active := active_tab == t
		var t_col := Color("54E8D0") if active else Color(0.65, 0.78, 0.80, 0.55)
		canvas.draw_string(FONT_SEMIBOLD, Vector2(tx, panel.position.y + 82.0), tab_labels[t], HORIZONTAL_ALIGNMENT_LEFT, 232.0, 15, t_col)
		if active:
			canvas.draw_line(Vector2(tx, panel.position.y + 90.0), Vector2(tx + 210.0, panel.position.y + 90.0), Color("54E8D0"), 2.0)

	if active_tab == TAB_WEAPONS:
		_draw_weapons_list(panel)
	else:
		_draw_charms_list(panel)

	# Footer reminder
	var foot_col := Color("FF6B5A") if _slot_error_timer > 0.0 else Color(0.75, 0.90, 0.92, 0.78)
	canvas.draw_string(FONT_REGULAR, Vector2(panel.position.x + 24.0, panel.end.y - 22.0), "전투 중 1~5 즉시 교체 잠금  ·  ←→ 탭  ·  Enter 장착  ·  ESC 일어나기", HORIZONTAL_ALIGNMENT_LEFT, 480.0, 13, foot_col)


## 테두리 네 모서리에 작은 황동 마름모 장식을 얹는다.
func _draw_corner_studs(panel: Rect2) -> void:
	for c in [panel.position, Vector2(panel.end.x, panel.position.y), panel.end, Vector2(panel.position.x, panel.end.y)]:
		for spec in [[7.0, Color("040608")], [4.5, BRASS]]:
			var r: float = spec[0]
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), spec[1])


func _draw_weapons_list(panel: Rect2) -> void:
	for i in range(WeaponData.WEAPON_ORDER.size()):
		var wid: String = WeaponData.WEAPON_ORDER[i]
		var wdef := WeaponData.get_weapon(wid)
		var unlocked := GameState.is_weapon_unlocked(wid)
		var equipped := GameState.equipped_weapon == wid
		var selected := i == _weapon_idx
		var row_rect := Rect2(panel.position.x + 22.0, panel.position.y + 106.0 + float(i) * 80.0, panel.size.x - 44.0, 70.0)

		var bg := Color(0.08, 0.24, 0.28, 0.82) if selected else Color(0.04, 0.10, 0.14, 0.70)
		var border := Color("54E8D0") if selected else (Color("2E9A9E") if unlocked else Color(0.20, 0.28, 0.34, 0.55))
		canvas.draw_rect(row_rect, bg)
		canvas.draw_rect(row_rect, border, false, 2.0 if selected else 1.0)

		var icon: Texture2D = _weapon_icons.get(wid, null)
		if icon:
			var tint := Color.WHITE if unlocked else Color(0.35, 0.40, 0.45, 0.45)
			canvas.draw_texture_rect(icon, Rect2(row_rect.position + Vector2(14.0, 19.0), Vector2(32.0, 32.0)), false, tint)

		var title_txt := "%d. %s" % [i + 1, str(wdef.get("name", wid))]
		var title_col := Color("F4FCFD") if unlocked else Color(0.55, 0.62, 0.68, 0.55)
		canvas.draw_string(FONT_SERIF, row_rect.position + Vector2(58.0, 30.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, 390.0, 17, title_col)

		var status_txt := "장착 중 (EQUIPPED)" if equipped else ("해금됨 (UNLOCKED)" if unlocked else "미해금 (LOCKED)")
		var status_col := Color("54E8D0") if equipped else (Color("FFD27D") if unlocked else Color("FF6B5A"))
		canvas.draw_string(FONT_SEMIBOLD, row_rect.position + Vector2(58.0, 54.0), status_txt, HORIZONTAL_ALIGNMENT_LEFT, 390.0, 13, status_col)


func _draw_charms_list(panel: Rect2) -> void:
	for i in range(GameState.CHARM_ORDER.size()):
		var cid: String = GameState.CHARM_ORDER[i]
		var def: Dictionary = GameState.CHARM_DEFS.get(cid, {})
		var unlocked := GameState.is_charm_unlocked(cid)
		var equipped := GameState.is_charm_equipped(cid)
		var selected := i == _charm_idx
		var row_rect := Rect2(panel.position.x + 22.0, panel.position.y + 106.0 + float(i) * 66.0, panel.size.x - 44.0, 58.0)

		var bg := Color(0.08, 0.24, 0.28, 0.82) if selected else Color(0.04, 0.10, 0.14, 0.70)
		var border := Color("54E8D0") if selected else Color("2E9A9E")
		canvas.draw_rect(row_rect, bg)
		canvas.draw_rect(row_rect, border, false, 2.0 if selected else 1.0)

		var icon: Texture2D = _charm_icons.get(cid, null)
		if icon:
			canvas.draw_texture_rect(icon, Rect2(row_rect.position + Vector2(12.0, 13.0), Vector2(32.0, 32.0)), false, Color.WHITE if unlocked else Color(0.3, 0.35, 0.4, 0.4))

		var name_txt := str(def.get("name", cid)) if unlocked else "미발견 부적"
		canvas.draw_string(FONT_SERIF, row_rect.position + Vector2(56.0, 26.0), name_txt, HORIZONTAL_ALIGNMENT_LEFT, 320.0, 16, Color("F4FCFD") if unlocked else Color(0.55, 0.62, 0.68, 0.55))
		var sub_txt := ("%s (슬롯 %d)" % [str(def.get("summary", "")), int(def.get("cost", 1))]) if unlocked else "심해 탐험으로 획득"
		canvas.draw_string(FONT_REGULAR, row_rect.position + Vector2(56.0, 46.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, 360.0, 12, Color("54E8D0") if equipped else Color(0.75, 0.86, 0.88, 0.72))
		if equipped:
			canvas.draw_string(FONT_SEMIBOLD, row_rect.position + Vector2(396.0, 34.0), "장착", HORIZONTAL_ALIGNMENT_RIGHT, 68.0, 13, Color("FFD27D"))
