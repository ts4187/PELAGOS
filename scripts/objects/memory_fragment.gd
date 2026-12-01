extends Area2D

## Chapter 1 interactive luminous fragment:
## - MEMORY_PAGE: Opens borderless MemoryOverlay showing season1_ko.json page verbatim.
## - ABILITY_WAVE_DASH: Unlocks Wave Dash ability after Chapter 1 boss defeat.
## - CHARM_LONG_WAVE: Unlocks & equips "긴 물결" charm (+25% melee reach) and triggers demo completion.

enum FragmentType { MEMORY_PAGE, ABILITY_WAVE_DASH, CHARM_LONG_WAVE }

@export var fragment_type: FragmentType = FragmentType.MEMORY_PAGE
@export var chapter_index: int = 1
@export var page_index: int = 0
@export var prompt_text: String = "W / ↑"

var _player_near: bool = false
var _collected: bool = false
var _anim_time: float = 0.0
var _ripple_t: float = 0.0
var _prompt_alpha: float = 0.0

@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	prompt_label.text = prompt_text
	prompt_label.modulate.a = 0.0

	if fragment_type == FragmentType.ABILITY_WAVE_DASH and bool(GameState.abilities.get("wave_dash", false)):
		_collected = true
		visible = false
		monitoring = false
	elif fragment_type == FragmentType.CHARM_LONG_WAVE and bool(GameState.charms.get("long_wave", false)):
		_collected = true
		visible = false
		monitoring = false


func _process(delta: float) -> void:
	if _collected:
		return
	_anim_time += delta
	_ripple_t = fmod(_ripple_t + delta, 0.9)

	var target_alpha := 1.0 if _player_near else 0.0
	var fade_speed := 5.0 if _player_near else 6.67  # 0.20s fade-in, 0.15s fade-out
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
		if fragment_type == FragmentType.ABILITY_WAVE_DASH or fragment_type == FragmentType.CHARM_LONG_WAVE:
			trigger_interact()


func _on_body_exited(body: Node) -> void:
	if body is CharacterBody2D and body.name == "Player":
		_player_near = false


func trigger_interact() -> void:
	if _collected:
		return
	match fragment_type:
		FragmentType.MEMORY_PAGE:
			GameState.memory_overlay_requested.emit(chapter_index, page_index)
		FragmentType.ABILITY_WAVE_DASH:
			_collected = true
			visible = false
			set_deferred("monitoring", false)
			GameState.unlock_ability("wave_dash")
			HitFeel.trigger_shake(3.0, 0.14)
			GameState.acquisition_banner_requested.emit(
				"기억의 능력 되찾음",
				"물결 대시",
				"Shift / L — 탄막을 뚫고 수면 위로 미끄러집니다"
			)
		FragmentType.CHARM_LONG_WAVE:
			_collected = true
			visible = false
			set_deferred("monitoring", false)
			GameState.unlock_charm("long_wave")
			HitFeel.trigger_shake(3.0, 0.14)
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


func _draw() -> void:
	if _collected:
		return
	var bob_y := sin(_anim_time * TAU * 1.4) * 4.0
	var center := Vector2(0.0, bob_y)

	# Surface water ripple ring below fragment (0.9s cycle)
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
		FragmentType.ABILITY_WAVE_DASH:
			draw_circle(center, 24.0, Color(0.620, 0.961, 0.973, 0.32))
			draw_arc(center, 18.0, 0.0, TAU, 28, Color(0.910, 1.0, 1.0, 0.92), 2.4, true)
			draw_circle(center, 9.0, Color(0.910, 1.0, 1.0, 1.0))
		FragmentType.CHARM_LONG_WAVE:
			draw_circle(center, 22.0, Color(0.95, 0.92, 0.72, 0.30))
			draw_arc(center, 15.0, 0.0, TAU, 24, Color(0.620, 0.961, 0.973, 0.95), 2.5, true)
			var diamond := PackedVector2Array([
				center + Vector2(0, -10),
				center + Vector2(10, 0),
				center + Vector2(0, 10),
				center + Vector2(-10, 0),
			])
			draw_colored_polygon(diamond, Color(0.961, 0.984, 0.976, 0.98))
