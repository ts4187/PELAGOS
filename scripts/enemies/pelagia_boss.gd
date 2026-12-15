extends StaticBody2D

## Boss 3: "자장가의 베일, 펠라기아" (Pelagia — ✦ 1st Seal Boss in z05_04).
## Uses boss_pelagia_sheet.png (192x224, 4x4), 0% hitstun + 0.09s 1-pass white_flash,
## integer-snapped +/-5px sine float (2.6s period) + smooth code-driven 4-pearl orbit ring,
## weighted probability FSM (no consecutive repeats).
## Defeat unlocks Seal #1 ("seal_1_lullaby") + Jellyfish Glide (has_jellyfish_glide = true).

signal phase_changed(new_phase: int)
signal boss_defeated(defeat_position: Vector2)
signal boss_attack_fired(kind: String)

const SHEET_PATH := "res://assets/sprites/bosses_gothic/boss_pelagia_sheet.png"
const FRAME_W := 192
const FRAME_H := 224
const COLS := 4
const HIT_FLASH_DURATION := 0.09
const PHASE2_HP_THRESHOLD := 290.0
## 2페이즈로 바뀌는 순간 서로 다치지 않는 시간 (7-3 A-5: 펠라기아는 카일 장면 동안, 약 3초).
## 카일 장면 자체는 C단계에서 만들고, 그때 장면 길이와 이 값을 맞춥니다.
const PHASE_SHIFT_SHIELD_TIME := 3.0

@export var max_hp: float = 580.0
@export var player_path: NodePath

var boss_name: String = "자장가의 베일, 펠라기아"
var hp: float = 580.0
var phase: int = 1
var is_defeated: bool = false
var cinematic_paused: bool = false

var _origin: Vector2 = Vector2.ZERO
var _last_pattern_id: int = -1
var _pattern_timer: float = 1.4
var _telegraph_kind: String = ""  # "lullaby_ring", "jelly_rain", "veiled_glide"
var _telegraph_timer: float = 0.0
var _telegraph_duration: float = 0.75
var _attack_anim_timer: float = 0.0
var _rain_xs: Array[float] = []
var _phase_shield_timer: float = 0.0

var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _boss_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()


func _ready() -> void:
	_origin = global_position
	var lore := GameState.get_pelagos_boss_lore("pelagia")
	boss_name = str(lore.get("name", "자장가의 베일, 펠라기아"))
	hp = max_hp
	phase = 1

	_boss_sprite = Sprite2D.new()
	_boss_sprite.name = "GothicBossSprite"
	_boss_sprite.texture = load(SHEET_PATH) as Texture2D
	_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boss_sprite.region_enabled = true
	_boss_sprite.region_rect = Rect2(0, 0, FRAME_W, FRAME_H)
	_boss_sprite.position = Vector2.ZERO
	_boss_sprite.scale = Vector2.ONE
	_boss_sprite.z_index = 4
	GothicEnemyVisual.apply_white_flash_shader(_boss_sprite)
	add_child(_boss_sprite)

	var mirror := Sprite2D.new()
	mirror.name = "BossMirrorSprite"
	mirror.texture = _boss_sprite.texture
	mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mirror.region_enabled = true
	mirror.region_rect = Rect2(0, 0, FRAME_W, FRAME_H)
	mirror.position = Vector2(0.0, 224.0)
	mirror.scale = Vector2(1.0, -0.55)
	mirror.modulate = Color(0.55, 0.85, 0.88, 0.28)
	mirror.z_index = -2
	mirror.z_as_relative = false
	_boss_sprite.add_child(mirror)

	GameState.boss_phase_changed.emit(1)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)


func get_animation_juice() -> AnimationJuice:
	return _juice


func get_last_pattern_id() -> int:
	return _last_pattern_id


func get_current_anim_row() -> int:
	if _attack_anim_timer > 0.0:
		return 2
	if _telegraph_timer > 0.0:
		return 1
	if phase >= 2:
		return 3
	return 0


func pick_next_pattern(rng_roll: int = -1) -> int:
	var roll := rng_roll if (rng_roll >= 1 and rng_roll <= 100) else randi_range(1, 100)
	var chosen := 0
	if roll <= 40:
		chosen = 0
	elif roll <= 75:
		chosen = 1
	else:
		chosen = 2
	if chosen == _last_pattern_id:
		var alts: Array[int] = []
		for c in [0, 1, 2]:
			if c != _last_pattern_id:
				alts.append(c)
		chosen = alts[(rng_roll % alts.size()) if rng_roll >= 1 else (randi() % alts.size())]
	_last_pattern_id = chosen
	return chosen


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_phase_shield_timer = maxf(0.0, _phase_shield_timer - delta)
	_juice.step(delta)

	var bob_y := _juice.sample_float_bob(_anim_time, 5.0, 2.6)
	if _boss_sprite:
		_boss_sprite.visible = not is_defeated
		var row := get_current_anim_row()
		var col := int(_anim_time * 6.0) % COLS
		var reg := Rect2(col * FRAME_W, row * FRAME_H, FRAME_W, FRAME_H)
		_boss_sprite.region_rect = reg
		_boss_sprite.scale = _juice.current_scale
		_boss_sprite.rotation = _juice.current_rot
		var base_pos := Vector2(_juice.get_recoil_px(), bob_y)
		if _telegraph_timer > 0.0:
			var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
			GothicEnemyVisual.apply_windup_vibration(_boss_sprite, base_pos, wp, _anim_time)
		else:
			_boss_sprite.position = base_pos
		GothicEnemyVisual.set_flash_amount(_boss_sprite, 1.0 if _hit_flash_timer > 0.0 else 0.0)
		var mirror := _boss_sprite.get_node_or_null("BossMirrorSprite") as Sprite2D
		if mirror:
			mirror.visible = not is_defeated
			mirror.region_rect = reg
			mirror.scale = Vector2(_boss_sprite.scale.x, -0.55 * _boss_sprite.scale.y)

	if is_defeated or cinematic_paused or _phase_shield_timer > 0.0:
		queue_redraw()
		return

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_execute_attack()
	else:
		_pattern_timer -= delta
		if _pattern_timer <= 0.0:
			_start_next_pattern()

	queue_redraw()


func _start_next_pattern() -> void:
	var p := pick_next_pattern()
	var player := _get_player()
	var px := player.global_position.x if player else 420.0
	match p:
		0:
			_telegraph_kind = "lullaby_ring"
			_telegraph_duration = 0.70
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.75 if phase == 1 else 1.45
		1:
			_telegraph_kind = "jelly_rain"
			_telegraph_duration = 0.80
			_telegraph_timer = _telegraph_duration
			_rain_xs = [clampf(px, 180.0, 1080.0), clampf(px - 180.0, 140.0, 1100.0), clampf(px + 180.0, 140.0, 1100.0)]
			_pattern_timer = 1.90
		2:
			_telegraph_kind = "veiled_glide"
			_telegraph_duration = 0.65
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.65


func _execute_attack() -> void:
	_attack_anim_timer = 0.45
	boss_attack_fired.emit(_telegraph_kind)
	var cyan := Color("54E8D0")
	var coral := Color("FF6B5A")
	match _telegraph_kind:
		"lullaby_ring":
			var count := 12 if phase >= 2 else 8
			for i in range(count):
				var a := float(i) * (TAU / float(count)) + _anim_time
				BulletPool.spawn(global_position + Vector2(0.0, -12.0), Vector2.from_angle(a) * 240.0, 1.0, 8.0, cyan if i % 2 == 0 else coral, false)
			_juice.trigger_squash(1.12, 0.90, 14.0)
			HitFeel.trigger_shake(4.0, 0.12)
		"jelly_rain":
			for tx in _rain_xs:
				BulletPool.spawn(Vector2(tx, 180.0), Vector2(0.0, 260.0), 1.0, 8.5, cyan, false, 3.0)
				if phase >= 2:
					BulletPool.spawn(Vector2(tx, 210.0), Vector2(-65.0, 240.0), 1.0, 7.5, coral, false, 3.0)
					BulletPool.spawn(Vector2(tx, 210.0), Vector2(65.0, 240.0), 1.0, 7.5, coral, false, 3.0)
			HitFeel.trigger_shake(5.0, 0.16)
		"veiled_glide":
			var player := _get_player()
			var target := player.global_position if player else Vector2(360.0, 520.0)
			var base_dir := (target - global_position).normalized()
			if base_dir == Vector2.ZERO:
				base_dir = Vector2.LEFT
			for off in [-0.20, 0.0, 0.20]:
				BulletPool.spawn(global_position, base_dir.rotated(off) * 310.0, 1.0, 8.0, coral if off == 0.0 else cyan, false)
	_telegraph_kind = ""
	_rain_xs.clear()


func _get_player() -> Node2D:
	var n := get_node_or_null(player_path) as Node2D
	if n == null and get_parent():
		n = get_parent().get_node_or_null("Player") as Node2D
	return n


## 보스 몸이 공격 판정을 가진 동안인지 (7-3 A-4). 지금은 공격 그림(0.45초) 동안만 공격으로 봅니다.
func is_attacking() -> bool:
	return not is_defeated and not cinematic_paused and _phase_shield_timer <= 0.0 and _attack_anim_timer > 0.0


## 2페이즈 전환 무적 중인지 (서로 다치지 않음)
func is_phase_shielded() -> bool:
	return _phase_shield_timer > 0.0


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_defeated or _phase_shield_timer > 0.0:
		return
	# Boss rule: 0% hitstun + 0.09s 1-pass white_flash + visual recoil only
	hp = maxf(0.0, hp - amount)
	_hit_flash_timer = HIT_FLASH_DURATION
	_juice.trigger_recoil(2.0, 18.0)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)
	if is_heavy:
		HitFeel.trigger_shake(5.0, 0.12)
		HitFeel.trigger_hitstop(60, 160)
	if phase == 1 and hp > 0.0 and hp <= PHASE2_HP_THRESHOLD:
		_enter_phase_2()
	if hp <= 0.0:
		_on_defeated()


## 7-3 A-5: 떠 있던 탄을 모두 물거품으로 지우고 카일 장면 동안(약 3초) 서로 다치지 않습니다. 하던 예고도 멈춥니다.
func _enter_phase_2() -> void:
	phase = 2
	BulletPool.clear_active_as_bubbles()
	_phase_shield_timer = PHASE_SHIFT_SHIELD_TIME
	_telegraph_timer = 0.0
	_telegraph_kind = ""
	_rain_xs.clear()
	_attack_anim_timer = 0.0
	_pattern_timer = 0.4
	GameState.boss_phase_changed.emit(2)
	phase_changed.emit(2)


func _on_defeated() -> void:
	is_defeated = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	BulletPool.clear_active()
	HitFeel.trigger_boss_defeat()
	GameState.mark_boss_defeated("z05_pelagia")
	GameState.unlock_seal("seal_1_lullaby")
	GameState.unlock_jellyfish_glide()
	GameState.boss_stats_changed.emit(boss_name, 0.0, max_hp, false)
	GameState.acquisition_banner_requested.emit(
		"✦ 제1 봉인 해제 · 능력 각성",
		"해파리 활공 (Jellyfish Glide)",
		"공중에서 Space / Z 홀드 — 천천히 활공하며 심연을 건넙니다"
	)
	boss_defeated.emit(global_position)


func _draw() -> void:
	if is_defeated:
		return
	# Smooth code-driven orbiting 4-pearl ring (eliminates 4-frame 90-degree stutter)
	var bob_y := _juice.bob_offset_y
	AnimationJuice.draw_pelagia_orbit_pearls(self, Vector2(0.0, -10.0 + bob_y), _anim_time, 52.0, 4)

	if _telegraph_timer > 0.0:
		var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
		if _telegraph_kind == "jelly_rain":
			for tx in _rain_xs:
				var lx := tx - global_position.x
				draw_rect(Rect2(lx - 18.0, -260.0, 36.0, 520.0), Color(0.329, 0.910, 0.816, 0.14 + 0.24 * wp))
		else:
			GothicEnemyVisual.draw_cross_glint(self, Vector2(0.0, -16.0 + bob_y), wp, Color("54E8D0"))
