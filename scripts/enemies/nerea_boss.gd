extends "res://scripts/enemies/pelagos_boss_base.gd"

## Boss 5: "뼈 묘지 안개 성모, 네레아" (Nerea — ✦ 3rd Seal Boss in z09_04).
## Sheet: 224x256, Ground_Center=(110, 226) -> offset=(2, -98).
## Defeat unlocks Seal #3 ("seal_3_dirge") + Whale Sonar (has_whale_sonar = true).

const SHEET_PATH := "res://assets/sprites/bosses_gothic/boss_nerea_sheet.png"

var _spear_xs: Array[float] = []


func _ready() -> void:
	boss_id_key = "z09_nerea"
	lore_key = "nerea"
	boss_name = "뼈 묘지 안개 성모, 네레아"
	max_hp = 760.0
	_init_boss_visuals(SHEET_PATH, 224, 256, Vector2(2.0, -98.0), 5.0, 2.8, Color("8A79D6"))


func _start_next_pattern() -> void:
	var p := pick_next_pattern(-1, 3)
	var player := _get_player()
	var px: float = player.global_position.x if player else 420.0
	match p:
		0:
			_telegraph_kind = "abyssal_mist_ring"
			_telegraph_duration = 0.72
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.65 if phase == 1 else 1.32
		1:
			_telegraph_kind = "rib_spear_volley"
			_telegraph_duration = 0.82
			_telegraph_timer = _telegraph_duration
			_spear_xs = [clampf(px, 180.0, 1100.0), clampf(px - 170.0, 150.0, 1120.0), clampf(px + 170.0, 150.0, 1120.0)]
			_pattern_timer = 1.80
		2:
			_telegraph_kind = "dirge_wave"
			_telegraph_duration = 0.70
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.58


func _execute_attack() -> void:
	_attack_anim_timer = 0.48
	boss_attack_fired.emit(_telegraph_kind)
	var mist := Color("8A79D6")
	var cyan := Color("54E8D0")
	var origin := global_position + Vector2(0.0, -88.0)
	match _telegraph_kind:
		"abyssal_mist_ring":
			var count: int = 14 if phase >= 2 else 10
			for i in range(count):
				var a := float(i) * (TAU / float(count)) + _anim_time * 0.7
				BulletPool.spawn(origin, Vector2.from_angle(a) * 235.0, 1.0, 8.0, mist if i % 2 == 0 else cyan, false)
			PixelFxPlayer.spawn(get_parent(), "nerea_abyssal_mist", origin, 1.15, 0.38)
			_juice.trigger_squash(1.12, 0.90, 14.0)
			HitFeel.trigger_shake(4.0, 0.12)
		"rib_spear_volley":
			var player := _get_player()
			var target: Vector2 = player.global_position if player else Vector2(360.0, 520.0)
			for tx in _spear_xs:
				var p0 := Vector2(tx, 175.0)
				var dir := (target - p0).normalized()
				if dir == Vector2.ZERO:
					dir = Vector2.DOWN
				BulletPool.spawn(p0, dir * 295.0, 1.0, 8.5, mist, false, 3.0)
				if phase >= 2:
					BulletPool.spawn(p0, dir.rotated(0.16) * 265.0, 1.0, 7.5, cyan, false, 3.0)
			HitFeel.trigger_shake(4.8, 0.14)
		"dirge_wave":
			for row_i in range(4 if phase >= 2 else 3):
				var y_off := -26.0 - float(row_i) * 38.0
				for dir_x in [-1.0, 1.0]:
					BulletPool.spawn(global_position + Vector2(dir_x * 20.0, y_off), Vector2(dir_x * (240.0 + float(row_i) * 28.0), 0.0), 1.0, 8.0, cyan if row_i % 2 == 0 else mist, false)
			HitFeel.trigger_shake(3.8, 0.10)
	_telegraph_kind = ""
	_spear_xs.clear()


func _on_boss_specific_rewards() -> void:
	GameState.unlock_seal("seal_3_dirge")
	GameState.unlock_whale_sonar()
	GameState.acquisition_banner_requested.emit(
		"✦ 제3 봉인 해제 · 능력 각성",
		"고래 음파 소나 (Whale Sonar)",
		"Q 키 — 비밀 벽화·숨겨진 통로를 울리고 진실의 벽화를 각성시킵니다"
	)


func _draw() -> void:
	super._draw()
	if not is_defeated and _telegraph_timer > 0.0 and _telegraph_kind == "rib_spear_volley":
		var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
		for tx in _spear_xs:
			var lx := tx - global_position.x
			draw_rect(Rect2(lx - 14.0, -340.0, 28.0, 520.0), Color(0.541, 0.475, 0.839, 0.14 + 0.22 * wp))
