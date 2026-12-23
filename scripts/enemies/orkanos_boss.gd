extends "res://scripts/enemies/pelagos_boss_base.gd"

## Boss 6 (Final Boss): "공명 고래의 화신, 오르카노스" (Orkanos — z13_04).
## Sheet: 320x256, Ground_Center=(162, 229) -> offset=(-2, -101).
## 3-Phase Boss + Coralia Ally Assist when GameState.truth_awakened == true!

const SHEET_PATH := "res://assets/sprites/bosses_gothic/boss_orkanos_sheet.png"

var _assist_timer: float = 4.2
var coralia_assisted: bool = false
var _phase3_triggered: bool = false


func _ready() -> void:
	boss_id_key = "z13_orkanos"
	lore_key = "orkanos"
	boss_name = "공명 고래의 화신, 오르카노스"
	max_hp = 1050.0
	_init_boss_visuals(SHEET_PATH, 320, 256, Vector2(-2.0, -101.0), 6.0, 3.2, Color("F4FCFD"))


func get_current_anim_row() -> int:
	if phase >= 3:
		return 3 if _attack_anim_timer <= 0.0 else 2
	return super.get_current_anim_row()


func _evaluate_phase_thresholds() -> void:
	if phase == 1 and hp > 0.0 and hp <= max_hp * 0.67:
		phase = 2
		GameState.boss_phase_changed.emit(2)
		phase_changed.emit(2)
	if phase == 2 and not _phase3_triggered and hp > 0.0 and hp <= max_hp * 0.34:
		_phase3_triggered = true
		phase = 3
		GameState.boss_phase_changed.emit(3)
		phase_changed.emit(3)
		if GameState.truth_awakened:
			trigger_coralia_assist()


func _step_boss_extra(delta: float) -> void:
	if GameState.truth_awakened and phase >= 2 and not is_defeated:
		_assist_timer -= delta
		if _assist_timer <= 0.0:
			_assist_timer = 4.8
			trigger_coralia_assist()


func trigger_coralia_assist() -> void:
	if is_defeated:
		return
	coralia_assisted = true
	var coral := Color("FF6B5A")
	var assist_pos := global_position + Vector2(-180.0, -90.0)
	PixelFxPlayer.spawn(get_parent(), "coralia_assist_ribbon", assist_pos, 1.2, 0.42)
	BulletPool.spawn(assist_pos, Vector2(460.0, 0.0), 18.0, 8.5, coral, true, 1.8, true)
	apply_damage(45.0, false)


func _start_next_pattern() -> void:
	var p := pick_next_pattern(-1, 4)
	match p:
		0:
			_telegraph_kind = "resonance_nova"
			_telegraph_duration = 0.72
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.65 if phase == 1 else (1.35 if phase == 2 else 1.15)
		1:
			_telegraph_kind = "abyss_barrage"
			_telegraph_duration = 0.65
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.50 if phase < 3 else 1.15
		2:
			_telegraph_kind = "whale_choir_sweep"
			_telegraph_duration = 0.78
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.60
		3:
			_telegraph_kind = "heart_pulse_drop"
			_telegraph_duration = 0.70
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.55


func _execute_attack() -> void:
	_attack_anim_timer = 0.48
	boss_attack_fired.emit(_telegraph_kind)
	var pearl := Color("F4FCFD")
	var cyan := Color("54E8D0")
	var gold := Color("FFD27D")
	var origin := global_position + Vector2(0.0, -96.0)
	match _telegraph_kind:
		"resonance_nova":
			var count := 8 + phase * 4
			for i in range(count):
				var a := float(i) * (TAU / float(count)) + _anim_time
				BulletPool.spawn(origin, Vector2.from_angle(a) * (220.0 + float(phase) * 25.0), 1.0, 8.5, pearl if i % 2 == 0 else cyan, false)
			PixelFxPlayer.spawn(get_parent(), "orkanos_resonance_nova", origin, 1.35, 0.42)
			HitFeel.trigger_shake(4.8, 0.14)
		"abyss_barrage":
			var player := _get_player()
			var target: Vector2 = player.global_position if player else Vector2(360.0, 520.0)
			var base_dir := (target - origin).normalized()
			if base_dir == Vector2.ZERO:
				base_dir = Vector2.LEFT
			# 삼항식(a if 조건 else b)으로 배열을 고르면 타입 없는 Array가 되어 Array[float]에 못 넣습니다. 그래서 if/else로 나눠 대입합니다.
			var spread: Array[float] = [-0.18, 0.0, 0.18]
			if phase >= 2:
				spread = [-0.30, -0.15, 0.0, 0.15, 0.30]
			for s in spread:
				BulletPool.spawn(origin, base_dir.rotated(s) * 320.0, 1.0, 8.0, gold if s == 0.0 else cyan, false)
			HitFeel.trigger_shake(3.8, 0.10)
		"whale_choir_sweep":
			for dir_x in [-1.0, 1.0]:
				for row_i in range(phase + 1):
					BulletPool.spawn(global_position + Vector2(dir_x * 36.0, -34.0 - float(row_i) * 44.0), Vector2(dir_x * 270.0, 0.0), 1.0, 8.5, cyan if row_i % 2 == 0 else pearl, false)
			_juice.trigger_squash(1.10, 0.92, 14.0)
			HitFeel.trigger_shake(4.2, 0.12)
		"heart_pulse_drop":
			for offset_x in [-340.0, -170.0, 0.0, 170.0, 340.0]:
				var sx := clampf(global_position.x + offset_x, 120.0, 1460.0)
				BulletPool.spawn(Vector2(sx, 175.0), Vector2(0.0, 275.0 + float(phase) * 20.0), 1.0, 8.5, gold, false, 3.0)
			HitFeel.trigger_shake(4.5, 0.12)
	_telegraph_kind = ""
