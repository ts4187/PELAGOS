extends Area2D

## Interactive luminous fragment for:
## - MEMORY_PAGE (0): Opens MemoryOverlay showing season1_ko.json page verbatim.
## - ABILITY_WAVE_DASH (1): Unlocks Wave Dash (Zone 1).
## - CHARM_LONG_WAVE (2): Unlocks & equips Long Wave charm (Zone 1).
## - ABILITY_AIR_LEAP (3): Unlocks Air Leap double jump (Zone 2).
## - ABILITY_PULSE_ECHO (4): Unlocks Pulse Echo wall-jump + hidden wall detect (Zone 3).
## - CHARM_PICKUP (5): Unlocks any charm by item_id.
## - SLOT_EXPANSION (6): Expands max_charm_slots by +1 (max 8) with persistence.

enum FragmentType {
	MEMORY_PAGE,
	ABILITY_WAVE_DASH,
	CHARM_LONG_WAVE,
	ABILITY_AIR_LEAP,
	ABILITY_PULSE_ECHO,
	CHARM_PICKUP,
	SLOT_EXPANSION,
	WEAPON_PICKUP,
}

@export var fragment_type: FragmentType = FragmentType.MEMORY_PAGE
@export var chapter_index: int = 1
@export var page_index: int = 0
@export var item_id: String = ""
@export var prompt_text: String = "W / ↑"

var _player_near: bool = false
var _collected: bool = false
var _anim_time: float = 0.0
var _ripple_t: float = 0.0
var _prompt_alpha: float = 0.0
var _weapon_icon_tex: Texture2D = null

@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	prompt_label.text = prompt_text
	prompt_label.modulate.a = 0.0

	var already := false
	match fragment_type:
		FragmentType.ABILITY_WAVE_DASH:
			already = bool(GameState.abilities.get("wave_dash", false))
		FragmentType.CHARM_LONG_WAVE:
			already = GameState.is_charm_unlocked("long_wave")
		FragmentType.ABILITY_AIR_LEAP:
			already = bool(GameState.abilities.get("air_leap", false))
		FragmentType.ABILITY_PULSE_ECHO:
			already = bool(GameState.abilities.get("pulse_echo", false))
		FragmentType.CHARM_PICKUP:
			already = item_id != "" and GameState.is_charm_unlocked(item_id)
		FragmentType.SLOT_EXPANSION:
			already = item_id != "" and GameState.is_slot_expansion_collected(item_id)
		FragmentType.WEAPON_PICKUP:
			already = item_id != "" and GameState.is_weapon_unlocked(item_id)
			var wdef := WeaponData.get_weapon(item_id)
			_weapon_icon_tex = load(str(wdef.get("icon", ""))) as Texture2D

	if already:
		_collected = true
		visible = false
		monitoring = false


func _process(delta: float) -> void:
	if _collected:
		return
	_anim_time += delta
	_ripple_t = fmod(_ripple_t + delta, 0.9)

	var target_alpha := 1.0 if _player_near else 0.0
	var fade_speed := 5.0 if _player_near else 6.67
	_prompt_alpha = move_toward(_prompt_alpha, target_alpha, fade_speed * delta)
	prompt_label.modulate.a = _prompt_alpha
	prompt_label.position.y = -46.0 + (1.0 - _prompt_alpha) * 4.0

	if _player_near and Input.is_action_just_pressed("move_up"):
		trigger_interact()

	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if _collected:
		return
	if body is CharacterBody2D and body.name == "Player":
		_player_near = true
		if fragment_type != FragmentType.MEMORY_PAGE:
			trigger_interact()


func _on_body_exited(body: Node) -> void:
	if body is CharacterBody2D and body.name == "Player":
		_player_near = false


func _consume_pickup() -> void:
	_collected = true
	visible = false
	set_deferred("monitoring", false)
	HitFeel.trigger_shake(3.0, 0.14)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", "ui_charm_equip", 0.04, 0.0)


func trigger_interact() -> void:
	if _collected:
		return
	match fragment_type:
		FragmentType.MEMORY_PAGE:
			GameState.memory_overlay_requested.emit(chapter_index, page_index)
		FragmentType.ABILITY_WAVE_DASH:
			_consume_pickup()
			GameState.unlock_ability("wave_dash")
			GameState.acquisition_banner_requested.emit(
				"기억의 능력 되찾음",
				"물결 대시",
				"Shift / L — 탄막을 뚫고 수면 위로 미끄러집니다"
			)
		FragmentType.CHARM_LONG_WAVE:
			_consume_pickup()
			GameState.unlock_charm("long_wave")
			GameState.acquisition_banner_requested.emit(
				"기억 조각 획득",
				"긴 물결",
				"근접 빛베기 사거리 +25% 확장 · 자동 장착됨"
			)
			var timer := get_tree().create_timer(2.0)
			timer.timeout.connect(func() -> void:
				if is_instance_valid(GameState):
					GameState.demo_completed_requested.emit()
			)
		FragmentType.ABILITY_AIR_LEAP:
			_consume_pickup()
			GameState.unlock_ability("air_leap")
			GameState.acquisition_banner_requested.emit(
				"기억의 능력 되찾음",
				"공중 도약",
				"공중에서 Space / Z — 한 번 더 도약합니다 (포고 시 초기화)"
			)
		FragmentType.ABILITY_PULSE_ECHO:
			_consume_pickup()
			GameState.unlock_ability("pulse_echo")
			GameState.acquisition_banner_requested.emit(
				"기억의 능력 되찾음",
				"맥박 반향",
				"벽 슬라이드 · 벽차기 도약 · 숨은 기억 벽 탐지"
			)
		FragmentType.CHARM_PICKUP:
			if item_id == "":
				return
			_consume_pickup()
			GameState.unlock_charm(item_id, true)
			var def: Dictionary = GameState.CHARM_DEFS.get(item_id, {})
			GameState.acquisition_banner_requested.emit(
				"기억 조각 획득",
				str(def.get("name", item_id)),
				str(def.get("summary", ""))
			)
		FragmentType.SLOT_EXPANSION:
			_consume_pickup()
			GameState.expand_charm_slots(item_id, 1)
			GameState.acquisition_banner_requested.emit(
				"기억의 그릇 확장",
				"기억 조각 슬롯 +1",
				"최대 부적 슬롯이 %d칸으로 늘어났습니다" % GameState.max_charm_slots
			)
		FragmentType.WEAPON_PICKUP:
			if item_id == "":
				return
			_consume_pickup()
			GameState.unlock_weapon(item_id, true)
			var wdef := WeaponData.get_weapon(item_id)
			GameState.acquisition_banner_requested.emit(
				"무기 획득",
				str(wdef.get("name", item_id)),
				"%s  (Q / E 빠른 교체)" % str(wdef.get("summary", ""))
			)


func _draw() -> void:
	if _collected:
		return
	var bob_y := sin(_anim_time * TAU * 1.4) * 4.0
	var center := Vector2(0.0, bob_y)

	var rp := _ripple_t / 0.9
	var r := lerpf(8.0, 26.0, rp)
	var ra := 0.55 * (1.0 - rp)
	draw_arc(Vector2(0.0, 26.0), r, 0.0, TAU, 24, Color(0.620, 0.961, 0.973, ra), 1.6, true)

	match fragment_type:
		FragmentType.MEMORY_PAGE:
			var read := GameState.is_memory_read(chapter_index, page_index)
			var halo_a := 0.35 if read else 0.65
			draw_circle(center, 14.0, Color(0.620, 0.961, 0.973, halo_a * 0.45))
			var drop := PackedVector2Array([
				center + Vector2(0, -12),
				center + Vector2(9, 2),
				center + Vector2(0, 11),
				center + Vector2(-9, 2),
			])
			draw_colored_polygon(drop, Color(0.620, 0.961, 0.973, halo_a))
			draw_circle(center + Vector2(0, 1), 4.5, Color(0.910, 1.0, 1.0, 0.96))
		FragmentType.ABILITY_WAVE_DASH, FragmentType.ABILITY_AIR_LEAP, FragmentType.ABILITY_PULSE_ECHO:
			var orb_col := Color(0.620, 0.961, 0.973, 1.0)
			if fragment_type == FragmentType.ABILITY_AIR_LEAP:
				orb_col = Color(0.549, 0.784, 0.961, 1.0)
			elif fragment_type == FragmentType.ABILITY_PULSE_ECHO:
				orb_col = Color(0.612, 0.969, 1.0, 1.0)
			draw_circle(center, 24.0, Color(orb_col.r, orb_col.g, orb_col.b, 0.32))
			draw_arc(center, 18.0, 0.0, TAU, 28, Color(0.910, 1.0, 1.0, 0.92), 2.4, true)
			draw_circle(center, 9.0, Color(0.910, 1.0, 1.0, 1.0))
		FragmentType.CHARM_LONG_WAVE, FragmentType.CHARM_PICKUP:
			draw_circle(center, 22.0, Color(0.95, 0.92, 0.72, 0.30))
			draw_arc(center, 15.0, 0.0, TAU, 24, Color(0.620, 0.961, 0.973, 0.95), 2.5, true)
			var diamond := PackedVector2Array([
				center + Vector2(0, -10),
				center + Vector2(10, 0),
				center + Vector2(0, 10),
				center + Vector2(-10, 0),
			])
			draw_colored_polygon(diamond, Color(0.961, 0.984, 0.976, 0.98))
		FragmentType.SLOT_EXPANSION:
			draw_circle(center, 24.0, Color(0.612, 0.969, 1.0, 0.28))
			draw_arc(center, 17.0, 0.0, TAU, 28, Color(0.910, 1.0, 1.0, 0.96), 2.6, true)
			draw_line(center + Vector2(-7, 0), center + Vector2(7, 0), Color.WHITE, 2.4, true)
			draw_line(center + Vector2(0, -7), center + Vector2(0, 7), Color.WHITE, 2.4, true)
		FragmentType.WEAPON_PICKUP:
			draw_circle(center, 22.0, Color(0.95, 0.72, 0.40, 0.26))
			draw_arc(center, 18.0, 0.0, TAU, 28, Color(0.96, 0.80, 0.44, 0.92), 2.0, true)
			if _weapon_icon_tex != null:
				draw_texture_rect(_weapon_icon_tex, Rect2(center - Vector2(16, 16), Vector2(32, 32)), false)
			else:
				draw_circle(center, 8.0, Color(0.96, 0.80, 0.44, 1.0))
