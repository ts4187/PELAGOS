extends "res://scripts/enemies/pelagos_boss_base.gd"

## Boss 4: "스테인드글라스 대성당 주교, 오렐" (Aurel — ✦ 2nd Seal Boss in z08_04).
## Sheet: 192x224, Ground_Center=(96, 195) -> offset=(0, -83).
## Defeat unlocks Seal #2 ("seal_2_hymn") + Buoyancy Leap (has_buoyancy_leap = true).

const SHEET_PATH := "res://assets/sprites/bosses_gothic/boss_aurel_sheet.png"

var _beam_xs: Array[float] = []


func _ready() -> void:
	boss_id_key = "z08_aurel"
	lore_key = "aurel"
	boss_name = "스테인드글라스 대성당 주교, 오렐"
	max_hp = 680.0
	_init_boss_visuals(SHEET_PATH, 192, 224, Vector2(0.0, -83.0), 4.0, 3.0, Color("FFD27D"))


func _start_next_pattern() -> void:
	var p := pick_next_pattern(-1, 3)
	var player := _get_player()
	var px: float = player.global_position.x if player else 420.0
	match p:
		0:
			_telegraph_kind = "stained_shard_fan"
			_telegraph_duration = 0.68
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.65 if phase == 1 else 1.35
		1:
			_telegraph_kind = "cathedral_beam"
			_telegraph_duration = 0.80
			_telegraph_timer = _telegraph_duration
			_beam_xs = [clampf(px, 180.0, 1100.0), clampf(px - 190.0, 140.0, 1120.0), clampf(px + 190.0, 140.0, 1120.0)]
			_pattern_timer = 1.85
		2:
			_telegraph_kind = "bell_shockwave"
			_telegraph_duration = 0.72
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.60


func _execute_attack() -> void:
	_attack_anim_timer = 0.45
	boss_attack_fired.emit(_telegraph_kind)
	var gold := Color("FFD27D")
	var coral := Color("FF6B5A")
	var origin := global_position + Vector2(0.0, -78.0)
	match _telegraph_kind:
		"stained_shard_fan":
			var player := _get_player()
			var target: Vector2 = player.global_position if player else Vector2(360.0, 520.0)
			var base_dir := (target - origin).normalized()
			if base_dir == Vector2.ZERO:
				base_dir = Vector2.LEFT
			# 삼항식(a if 조건 else b)으로 배열을 고르면 타입 없는 Array가 되어 Array[float]에 못 넣습니다. 그래서 if/else로 나눠 대입합니다.
			var angles: Array[float] = [-0.24, 0.0, 0.24]
			if phase >= 2:
				angles = [-0.36, -0.18, 0.0, 0.18, 0.36]
			for a_off in angles:
				BulletPool.spawn(origin, base_dir.rotated(a_off) * 300.0, 1.0, 8.0, gold if absf(a_off) > 0.01 else coral, false)
			PixelFxPlayer.spawn(get_parent(), "aurel_stained_shard", origin, 1.0, 0.34)
			HitFeel.trigger_shake(3.5, 0.10)
		"cathedral_beam":
			for tx in _beam_xs:
				BulletPool.spawn(Vector2(tx, 160.0), Vector2(0.0, 310.0), 1.0, 9.0, gold, false, 3.0)
				if phase >= 2:
					BulletPool.spawn(Vector2(tx - 16.0, 190.0), Vector2(0.0, 290.0), 1.0, 7.5, coral, false, 3.0)
			HitFeel.trigger_shake(4.5, 0.14)
		"bell_shockwave":
			for dir_x in [-1.0, 1.0]:
				BulletPool.spawn(global_position + Vector2(dir_x * 24.0, -24.0), Vector2(dir_x * 290.0, -30.0), 1.0, 8.5, coral, false)
				BulletPool.spawn(global_position + Vector2(dir_x * 24.0, -56.0), Vector2(dir_x * 255.0, -10.0), 1.0, 7.5, gold, false)
			_juice.trigger_squash(1.12, 0.90, 14.0)
			HitFeel.trigger_shake(4.2, 0.12)
	_telegraph_kind = ""
	_beam_xs.clear()


func _on_boss_specific_rewards() -> void:
	GameState.unlock_seal("seal_2_hymn")
	GameState.unlock_buoyancy_leap()
	GameState.acquisition_banner_requested.emit(
		"✦ 제2 봉인 해제 · 능력 각성",
		"부력의 도약 (Buoyancy Leap)",
		"공중에서 Space / Z — 이단 점프로 대성당과 심연의 틈을 도약합니다"
	)


func _draw() -> void:
	super._draw()
	if not is_defeated and _telegraph_timer > 0.0 and _telegraph_kind == "cathedral_beam":
		var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
		for tx in _beam_xs:
			var lx := tx - global_position.x
			draw_rect(Rect2(lx - 16.0, -340.0, 32.0, 520.0), Color(1.0, 0.824, 0.490, 0.14 + 0.24 * wp))
