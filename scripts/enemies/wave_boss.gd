extends StaticBody2D

## Chapter 1 Vertical Slice Boss ("끝없이 밀려오는 물결") — 2-Phase Version.
## Total HP 1350 (Phase 1: 1350..676, Phase 2: 675..0). All projectiles use BulletPool.
## 7-14: 심해 방(z01_05)에서는 걷기·돌아서기·공격 5종을 자식 노드 NautilarchMoves가 맡습니다.
## 아래의 부채꼴·줄·조준·물마루 공격은 옛 시즌 1 방(ch01_05)에서만 씁니다.

signal phase_changed(new_phase: int)
signal boss_defeated(defeat_position: Vector2)
signal boss_attack_fired(kind: String)

const NautilarchMoves := preload("res://scripts/combat/nautilarch_moves.gd")

const PHASE2_HP_THRESHOLD := 675.0
## 2페이즈로 바뀌는 순간 서로 다치지 않는 시간 (7-3 A-5: 노틸라크 1.2초)
const PHASE_SHIFT_SHIELD_TIME := 1.2
## 옛 시즌 1 방(ch01_05)에서 쓰던 2페이즈 전환 멈춤 시간
const LEGACY_PHASE_STAGGER_TIME := 0.50

@export var max_hp: float = 1350.0
@export var player_path: NodePath

var boss_name: String = ""
var hp: float = 1350.0
var phase: int = 1
var is_defeated: bool = false
var cinematic_paused: bool = false:
	set(value):
		if cinematic_paused == value:
			return
		cinematic_paused = value
		_set_intro_hit_guard(value)

const NAUTILARCH_SHEET_PATH := "res://assets/sprites/bosses_gothic/boss_nautilarch_sheet.png"
const NAUTILARCH_FRAME_SIZE := 256
const NAUTILARCH_COLS := 4
const ROW_IDLE := 0
const ROW_TELEGRAPH := 1
const ROW_ATTACK := 2
const ROW_PHASE2 := 3
const ATTACK_ANIM_DURATION := 0.42
const HIT_FLASH_DURATION := 0.09
const BOSS_BASE_OFFSET := Vector2(0.0, -10.0)

# 부채꼴 공격: 예고 그림과 실제 탄환이 같은 값을 써서 항상 같은 방향을 가리킵니다.
const FAN_TELEGRAPH_TIME := 0.60
const FAN_BULLET_COUNT := 7
const FAN_HALF_ANGLE := 0.52
const FAN_ORIGIN := Vector2(-70.0, -30.0)
# 예고 섬광 위치: 보스 그림에 가리지 않도록 발사점보다 왼쪽(가운데 탄환이 지나는 길 위)에 둡니다.
const FAN_GLINT_POS := Vector2(-96.0, -30.0)

# 공격별 효과음 (모두 AudioManager에 이미 등록된 ID)
const ATTACK_SFX := {
	"fan": "wpn_great_swing",
	"double_fan": "wpn_great_swing",
	"double_fan_followup": "wpn_great_swing",
	"lane": "dash_wave",
	"dual_lane": "dash_wave",
	"aim": "lantern_shot",
	"crest": "land_heavy",
	"anchor_throw": "wpn_great_swing",
	"anchor_slam": "wpn_hammer_slam",
	"lens_bubbles": "lantern_shot",
	"chain_sweep": "wpn_great_swing",
	"sluice_surge": "dash_wave",
}

var _pattern_index: int = 0
var _last_pattern_id: int = -1
var _pattern_timer: float = 1.5
var _phase_stagger_timer: float = 0.0
var _followup_fan_timer: float = 0.0
var _telegraph_kind: String = ""  # "fan", "double_fan", "lane", "dual_lane", "aim", "crest"
var _telegraph_timer: float = 0.0
var _telegraph_duration: float = 0.85
var _attack_anim_timer: float = 0.0
var _telegraph_ys: Array[float] = []
var _aim_dir: Vector2 = Vector2.LEFT

var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _ripples: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _boss_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()
var _layer_before_intro: int = 0
var _phase_shield_timer: float = 0.0
## 심해 방에서만 있음 (옛 시즌 1 방은 null)
var _moves: NautilarchMoves = null
## 심해 방의 예고 시계. _telegraph_timer·_telegraph_kind는 이 값을 따라갑니다.
var _telegraph_clock: BossTelegraph = null


func _is_pelagos_context() -> bool:
	var parent_room := get_parent()
	if parent_room != null:
		var pr_id := str(parent_room.get("room_id")) if parent_room.get("room_id") != null else ""
		var pb_id := str(parent_room.get("boss_id")) if parent_room.get("boss_id") != null else ""
		if pr_id.begins_with("z") or pb_id == "z01_nautilarch":
			return true
		if pr_id.begins_with("ch"):
			return false
	return GameState.current_room_id.begins_with("z")


func _ready() -> void:
	if _is_pelagos_context():
		var lore := GameState.get_pelagos_boss_lore("nautilarch")
		boss_name = str(lore.get("name", "수문의 나선거수, 노틸라크"))
	else:
		var ch1 := GameState.get_chapter(1)
		boss_name = str(ch1.get("boss_name", "끝없이 밀려오는 물결"))
	hp = max_hp
	phase = 1
	_boss_sprite = Sprite2D.new()
	_boss_sprite.name = "GothicBossSprite"
	var sheet_tex := load(NAUTILARCH_SHEET_PATH) as Texture2D
	if sheet_tex == null:
		sheet_tex = load("res://assets/sprites/bosses_gothic/wave_boss.png") as Texture2D
	_boss_sprite.texture = sheet_tex
	_boss_sprite.region_enabled = true
	_boss_sprite.region_rect = Rect2(0, 0, NAUTILARCH_FRAME_SIZE, NAUTILARCH_FRAME_SIZE)
	_boss_sprite.scale = Vector2.ONE
	_boss_sprite.position = Vector2(0.0, -10.0)
	_boss_sprite.z_index = 4
	GothicEnemyVisual.apply_white_flash_shader(_boss_sprite)
	add_child(_boss_sprite)

	var mirror := Sprite2D.new()
	mirror.name = "BossMirrorSprite"
	mirror.texture = _boss_sprite.texture
	mirror.region_enabled = true
	mirror.region_rect = Rect2(0, 0, NAUTILARCH_FRAME_SIZE, NAUTILARCH_FRAME_SIZE)
	mirror.position = Vector2(0.0, GothicEnemyVisual.compute_mirror_y(NAUTILARCH_FRAME_SIZE, 236.0))
	mirror.scale = Vector2(1.0, -0.65)
	mirror.modulate = Color(0.62, 0.80, 0.84, 0.34)
	mirror.z_index = -2
	mirror.z_as_relative = false
	_boss_sprite.add_child(mirror)

	if _is_pelagos_context():
		# 좌우로 돌아서므로 몸 판정을 원점 가운데에 둡니다. (크기 180x260은 그대로)
		for path in ["CollisionShape2D", "BodyContact/CollisionShape2D"]:
			var body_shape := get_node_or_null(path) as CollisionShape2D
			if body_shape:
				body_shape.position.x = 0.0
		_moves = NautilarchMoves.new()
		add_child(_moves)
		_moves.setup(self)
		_telegraph_clock = _moves.telegraph

	GameState.boss_phase_changed.emit(1)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)


func get_current_anim_row() -> int:
	if _attack_anim_timer > 0.0:
		return ROW_ATTACK
	if _telegraph_timer > 0.0:
		return ROW_TELEGRAPH
	if phase >= 2:
		return ROW_PHASE2
	return ROW_IDLE


func _resolve_anim_col(row: int) -> int:
	match row:
		ROW_TELEGRAPH:
			var prog := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
			return clampi(int(prog * float(NAUTILARCH_COLS)), 0, NAUTILARCH_COLS - 1)
		ROW_ATTACK:
			var prog := 1.0 - clampf(_attack_anim_timer / ATTACK_ANIM_DURATION, 0.0, 1.0)
			return clampi(int(prog * float(NAUTILARCH_COLS)), 0, NAUTILARCH_COLS - 1)
		ROW_PHASE2:
			return int(_anim_time * 7.5) % NAUTILARCH_COLS
		_:
			return int(_anim_time * 6.0) % NAUTILARCH_COLS


func get_last_pattern_id() -> int:
	return _last_pattern_id


func get_animation_juice() -> AnimationJuice:
	return _juice


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_phase_shield_timer = maxf(0.0, _phase_shield_timer - delta)
	_juice.step(delta)
	_update_vfx(delta)

	if _boss_sprite:
		_boss_sprite.visible = not is_defeated
		var row := get_current_anim_row()
		var col := _resolve_anim_col(row)
		var reg := Rect2(col * NAUTILARCH_FRAME_SIZE, row * NAUTILARCH_FRAME_SIZE, NAUTILARCH_FRAME_SIZE, NAUTILARCH_FRAME_SIZE)
		_boss_sprite.region_rect = reg
		_boss_sprite.flip_h = _facing() > 0   # 지금 그림은 왼쪽을 봄
		var bob_y := _juice.sample_float_bob(_anim_time, 3.0, 2.2)
		var recoil_x := _juice.get_recoil_px()
		var base_pos := BOSS_BASE_OFFSET + Vector2(recoil_x, bob_y)
		if _telegraph_timer > 0.0:
			var windup_p := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
			GothicEnemyVisual.apply_windup_vibration(_boss_sprite, base_pos, windup_p, _anim_time)
			var prof := AnimationJuice.get_boss_profile("nautilarch")
			var tg_scale: Vector2 = prof.get("telegraph_scale", Vector2(1.05, 0.96))
			_boss_sprite.scale = Vector2(
				lerpf(1.0, tg_scale.x, windup_p) * _juice.current_scale.x,
				lerpf(1.0, tg_scale.y, windup_p) * _juice.current_scale.y
			)
		else:
			_boss_sprite.position = base_pos
			_boss_sprite.scale = _juice.current_scale
		_boss_sprite.rotation = _juice.current_rot
		GothicEnemyVisual.set_flash_amount(_boss_sprite, 1.0 if _hit_flash_timer > 0.0 else 0.0)
		_boss_sprite.modulate = Color(1.0, 0.82, 0.80, 1.0) if (phase >= 2 and _hit_flash_timer <= 0.0) else Color.WHITE
		var mirror := _boss_sprite.get_node_or_null("BossMirrorSprite") as Sprite2D
		if mirror:
			mirror.visible = not is_defeated
			mirror.region_rect = reg
			mirror.flip_h = _boss_sprite.flip_h
			mirror.position.x = roundf(sin(_anim_time * 4.5) * 1.0)
			mirror.scale = Vector2(_boss_sprite.scale.x, -0.65 * _boss_sprite.scale.y)

	if is_defeated or cinematic_paused:
		queue_redraw()
		return

	if _phase_stagger_timer > 0.0:
		_phase_stagger_timer -= delta
		queue_redraw()
		return

	if _moves != null:
		_moves.step(delta)
		_telegraph_timer = maxf(0.0, _telegraph_clock.get_total_time() - _telegraph_clock.get_elapsed()) if _telegraph_clock.is_active() else 0.0
		_telegraph_duration = _telegraph_clock.get_total_time()
		_telegraph_kind = _telegraph_clock.attack_id if _telegraph_clock.is_active() else ""
		queue_redraw()
		return

	if _followup_fan_timer > 0.0:
		_followup_fan_timer -= delta
		if _followup_fan_timer <= 0.0:
			_attack_anim_timer = ATTACK_ANIM_DURATION
			_announce_attack("double_fan_followup")
			_fire_fan_spread(6, 300.0, 0.07)

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_execute_telegraphed_attack()
	else:
		_pattern_timer -= delta
		if _pattern_timer <= 0.0:
			_run_next_pattern()

	queue_redraw()


func _facing() -> int:
	return _moves.facing if _moves != null else -1


## NautilarchMoves가 공격이 나가는 순간 부릅니다. (공격 그림·찌그러짐·소리·신호)
func on_move_fired(kind: String) -> void:
	_attack_anim_timer = ATTACK_ANIM_DURATION
	_juice.trigger_squash(1.18, 0.84, 14.0)
	_announce_attack(kind)


## 사슬 휘두르기의 두 번째(높은) 휘두르기
func on_move_followup() -> void:
	_attack_anim_timer = ATTACK_ANIM_DURATION
	GothicEnemyVisual.play_sfx("wpn_great_swing", 0.05, -2.0)


## 심해 방: 0 닻 던지기, 1 닻 내려찍기, 2 렌즈 물방울, 3 사슬 휘두르기, 4 수문 해일 (3·4는 2페이즈만)
func pick_next_pattern(rng_roll: int = -1) -> int:
	if _moves != null:
		_last_pattern_id = _moves.pick(rng_roll)
		return _last_pattern_id
	var roll := rng_roll if rng_roll >= 1 and rng_roll <= 100 else randi_range(1, 100)
	var chosen := 0
	if phase == 1:
		if roll <= 45:
			chosen = 0
		elif roll <= 80:
			chosen = 1
		else:
			chosen = 2
	else:
		if roll <= 30:
			chosen = 0
		elif roll <= 70:
			chosen = 1
		else:
			chosen = 2

	if chosen == _last_pattern_id:
		var alternatives: Array[int] = []
		for candidate in [0, 1, 2]:
			if candidate != _last_pattern_id:
				alternatives.append(candidate)
		if rng_roll >= 1:
			chosen = alternatives[rng_roll % alternatives.size()]
		else:
			chosen = alternatives[randi() % alternatives.size()]

	_last_pattern_id = chosen
	return chosen


func _run_next_pattern() -> void:
	var p := pick_next_pattern()
	_pattern_index += 1

	if phase == 1:
		match p:
			0:
				# 부채꼴: 즉시 쏘지 않고 0.60초 예고 후 발사
				_start_fan_telegraph("fan")
				_pattern_timer = 1.9
			1:
				_telegraph_kind = "lane"
				_telegraph_duration = 0.85
				_telegraph_timer = _telegraph_duration
				var player := _get_player()
				var ty := player.global_position.y if player else 520.0
				_telegraph_ys = [clampf(ty, 360.0, 560.0)]
				_pattern_timer = 1.8
			2:
				_telegraph_kind = "aim"
				_telegraph_duration = 0.65
				_telegraph_timer = _telegraph_duration
				_aim_dir = _compute_aim_dir()
				_pattern_timer = 1.85
	else:
		match p:
			0:
				# 이중 부채꼴: 0.60초 예고 → 7발 → 0.45초 뒤 엇갈린 6발 (300px/s)
				_start_fan_telegraph("double_fan")
				_pattern_timer = 1.75
			1:
				# dual_lane_surge: 0.85s dual horizontal light-beam telegraph
				_telegraph_kind = "dual_lane"
				_telegraph_duration = 0.85
				_telegraph_timer = _telegraph_duration
				var player := _get_player()
				var y1 := clampf(player.global_position.y if player else 520.0, 390.0, 555.0)
				var y2 := 375.0 if y1 > 460.0 else 540.0
				_telegraph_ys = [y1, y2]
				_pattern_timer = 1.9
			2:
				# crest_sweep: 0.80s floor light-beam telegraph -> low ground barrage
				_telegraph_kind = "crest"
				_telegraph_duration = 0.80
				_telegraph_timer = _telegraph_duration
				_telegraph_ys = [558.0]
				_pattern_timer = 1.85


func _start_fan_telegraph(kind: String) -> void:
	_telegraph_kind = kind
	_telegraph_duration = FAN_TELEGRAPH_TIME
	_telegraph_timer = FAN_TELEGRAPH_TIME
	_telegraph_ys.clear()


## 공격이 실제로 나가는 순간을 방 연출(시그널)과 효과음에 알립니다.
func _announce_attack(kind: String) -> void:
	if not ATTACK_SFX.has(kind):
		return
	boss_attack_fired.emit(kind)
	# play_sfx()는 AudioManager가 없으면 조용히 넘어갑니다.
	GothicEnemyVisual.play_sfx(ATTACK_SFX[kind], 0.05, -2.0)


func _execute_telegraphed_attack() -> void:
	_attack_anim_timer = ATTACK_ANIM_DURATION
	_juice.trigger_squash(1.18, 0.84, 14.0)
	_announce_attack(_telegraph_kind)
	match _telegraph_kind:
		"fan":
			_fire_fan_spread(FAN_BULLET_COUNT, 280.0, 0.0)
		"double_fan":
			_fire_fan_spread(FAN_BULLET_COUNT, 300.0, 0.0)
			_followup_fan_timer = 0.45
		"lane":
			HitFeel.trigger_shake(8.0, 0.22)
			HitFeel.trigger_hitstop(45, 140)
			HitFeel.trigger_vibration(0.4, 0.75, 0.12)
			for ty in _telegraph_ys:
				_fire_lane_surge(ty, 6, 440.0)
		"dual_lane":
			HitFeel.trigger_shake(8.5, 0.24)
			HitFeel.trigger_hitstop(45, 140)
			HitFeel.trigger_vibration(0.45, 0.8, 0.12)
			for ty in _telegraph_ys:
				_fire_lane_surge(ty, 5, 460.0)
		"aim":
			_fire_aimed_volley(_aim_dir, 340.0)
		"crest":
			HitFeel.trigger_shake(6.5, 0.18)
			for i in range(7):
				var spawn_pos := Vector2(global_position.x - 60.0 - i * 36.0, 560.0 - (i % 2) * 14.0)
				BulletPool.spawn(spawn_pos, Vector2(-320.0, 0.0), 1.0, 8.0, Color(0.980, 0.439, 0.400, 1.0), false)
	_telegraph_kind = ""
	_telegraph_ys.clear()


func _fire_fan_spread(count: int, speed: float, angle_shift: float) -> void:
	var base_angle := PI + angle_shift
	for i in range(count):
		var offset := lerpf(-FAN_HALF_ANGLE, FAN_HALF_ANGLE, float(i) / float(maxi(1, count - 1)))
		var dir := Vector2.from_angle(base_angle + offset)
		BulletPool.spawn(global_position + FAN_ORIGIN, dir * speed, 1.0, 8.0, Color(0.980, 0.439, 0.400, 1.0), false)


func _fire_lane_surge(target_y: float, count: int, speed: float) -> void:
	for i in range(count):
		var spawn_pos := Vector2(global_position.x - 50.0 - i * 28.0, target_y + randf_range(-12.0, 12.0))
		BulletPool.spawn(spawn_pos, Vector2(-speed, 0.0), 1.0, 8.0, Color(0.451, 0.941, 0.961, 1.0), false)


func _fire_aimed_volley(base_dir: Vector2, speed: float) -> void:
	for i in range(-1, 2):
		var dir := base_dir.rotated(i * 0.15)
		BulletPool.spawn(global_position + Vector2(-60.0, -20.0), dir * speed, 1.0, 8.0, Color(0.980, 0.439, 0.400, 1.0), false)


func _compute_aim_dir() -> Vector2:
	var player := _get_player()
	var target_pos := player.global_position if player else Vector2(260.0, 520.0)
	var origin := global_position + Vector2(-60.0, -20.0)
	var dir := (target_pos - origin).normalized()
	return dir if dir != Vector2.ZERO else Vector2.LEFT


func _get_player() -> Node2D:
	return get_node_or_null(player_path) as Node2D


## 등장 연출 무적: 연출 중에는 피격 판정(충돌 레이어)을 꺼서 탄환·근접 공격이 닿지 않게 합니다.
## 연출이 끝나거나 건너뛰면 BossCinematic이 cinematic_paused를 풀고, 이때 원래 레이어로 돌아옵니다.
func _set_intro_hit_guard(active: bool) -> void:
	if is_defeated:
		return  # 쓰러진 보스의 판정은 다시 켜지 않습니다.
	if active:
		_layer_before_intro = collision_layer
		collision_layer = 0
	else:
		collision_layer = _layer_before_intro


## 보스 몸이 공격 판정을 가진 동안인지 (7-3 A-4 몸 충돌 규칙에서 씀).
## 심해 방에서는 새 공격 5종의 판정이 살아 있는 동안만, 옛 방에서는 공격 그림 0.42초 동안입니다.
func is_attacking() -> bool:
	if is_defeated or cinematic_paused or _phase_shield_timer > 0.0:
		return false
	return _moves.is_damaging() if _moves != null else _attack_anim_timer > 0.0


## 2페이즈 전환 무적 중인지 (서로 다치지 않음)
func is_phase_shielded() -> bool:
	return _phase_shield_timer > 0.0


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_defeated or _phase_shield_timer > 0.0:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash_timer = HIT_FLASH_DURATION
	var player := _get_player()
	var recoil_sign := 1.0 if (player == null or player.global_position.x <= global_position.x) else -1.0
	_juice.trigger_recoil(recoil_sign * 2.0, 18.0)
	_spawn_hit_vfx(is_heavy)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)

	if is_heavy:
		HitFeel.trigger_shake(5.0, 0.12)
		HitFeel.trigger_hitstop(70, 180)
		HitFeel.trigger_vibration(0.25, 0.35, 0.05)

	if phase == 1 and hp > 0.0 and hp <= PHASE2_HP_THRESHOLD:
		_enter_phase_2()

	if hp <= 0.0:
		_on_defeated()


func _enter_phase_2() -> void:
	phase = 2
	if _is_pelagos_context():
		# 7-3 A-5 (PELAGOS 노틸라크): 떠 있던 탄을 모두 물거품으로 지우고 1.2초 동안 서로 다치지 않습니다.
		# 그동안 보스도 공격하지 않습니다.
		BulletPool.clear_active_as_bubbles()
		_phase_shield_timer = PHASE_SHIFT_SHIELD_TIME
		_phase_stagger_timer = PHASE_SHIFT_SHIELD_TIME
		_attack_anim_timer = 0.0
		_followup_fan_timer = 0.0
		if _moves != null:
			_moves.cancel()
	else:
		# 옛 시즌 1 방(ch01_05 "끝없이 밀려오는 물결")은 아카이브 동작 그대로 둡니다. (짧은 멈춤 0.5초, 무적 없음)
		_phase_stagger_timer = LEGACY_PHASE_STAGGER_TIME
	_telegraph_timer = 0.0
	_telegraph_kind = ""
	_telegraph_ys.clear()
	_pattern_index = 0
	_pattern_timer = 0.40
	HitFeel.trigger_shake(7.0, 0.25)
	HitFeel.trigger_vibration(0.4, 0.7, 0.14)
	_spawn_ripple(Vector2(-25, 0), 180.0)
	_spawn_ripple(Vector2(-25, 0), 110.0)
	GameState.boss_phase_changed.emit(2)
	phase_changed.emit(2)


func _on_defeated() -> void:
	is_defeated = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	_telegraph_kind = ""
	_followup_fan_timer = 0.0
	if _moves != null:
		_moves.cancel(false)
		_moves.visible = false
	BulletPool.clear_active()
	HitFeel.trigger_boss_defeat()
	GameState.mark_boss_defeated("z01_nautilarch" if _is_pelagos_context() else "ch_01_wave")
	GameState.boss_stats_changed.emit(boss_name, 0.0, max_hp, false)
	for i in range(28):
		_spawn_shard(Vector2(randf_range(-60, 40), randf_range(-90, 80)), 260.0)
	_spawn_ripple(Vector2(-20, 0), 240.0)
	_spawn_ripple(Vector2(-20, 0), 170.0)
	_spawn_ripple(Vector2(-20, 0), 110.0)
	boss_defeated.emit(global_position)


func _spawn_hit_vfx(is_heavy: bool) -> void:
	var count := 10 if is_heavy else 5
	var front_x := 45.0 * float(_facing())
	for i in range(count):
		_spawn_shard(Vector2(front_x, randf_range(-35, 35)), 210.0 if is_heavy else 150.0)
	_spawn_ripple(Vector2(front_x, 0), 110.0 if is_heavy else 70.0)


func _spawn_ripple(local_pos: Vector2, max_r: float) -> void:
	if _ripples.size() >= 16:
		_ripples.pop_front()
	_ripples.append({"pos": local_pos, "r": 10.0, "max_r": max_r, "life": 0.36, "max_life": 0.36})


func _spawn_shard(local_pos: Vector2, speed: float) -> void:
	if _shards.size() >= 64:
		_shards.pop_front()
	var angle := randf_range(0.0, TAU)
	_shards.append({
		"pos": local_pos,
		"vel": Vector2.from_angle(angle) * randf_range(speed * 0.45, speed),
		"life": 0.28,
		"max_life": 0.28,
		"len": randf_range(10.0, 22.0),
	})


func _update_vfx(delta: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		var rp := _ripples[i]
		rp["life"] -= delta
		var p := 1.0 - maxf(0.0, rp["life"] / rp["max_life"])
		rp["r"] = lerpf(10.0, rp["max_r"], p)
		if rp["life"] <= 0.0:
			_ripples.remove_at(i)

	for i in range(_shards.size() - 1, -1, -1):
		var sh := _shards[i]
		sh["life"] -= delta
		sh["pos"] += sh["vel"] * delta
		sh["vel"] *= 0.90
		if sh["life"] <= 0.0:
			_shards.remove_at(i)


## 부채꼴 예고: 탄환 7발이 지나갈 길을 불투명한 정수 픽셀 점선으로 미리 보여 줍니다.
## 시간이 갈수록 점선이 길어지고, 양 끝 경계선(±0.52rad)은 더 굵게 그려 안전지대를 알 수 있습니다.
func _draw_fan_telegraph(p: float) -> void:
	var reach := lerpf(200.0, 560.0, p)
	for i in range(FAN_BULLET_COUNT):
		var is_edge := i == 0 or i == FAN_BULLET_COUNT - 1
		var px := 3.0 if is_edge else 2.0
		var col := Color.WHITE if p >= 0.65 else (Color("FA7066") if is_edge else Color("FFE4A8"))
		var dir := Vector2.from_angle(PI + lerpf(-FAN_HALF_ANGLE, FAN_HALF_ANGLE, float(i) / float(FAN_BULLET_COUNT - 1)))
		var dist := 24.0
		while dist < reach:
			draw_rect(Rect2((FAN_ORIGIN + dir * dist).round(), Vector2(px, px)), col)
			dist += 10.0
	GothicEnemyVisual.draw_cross_glint(self, FAN_GLINT_POS, p)


func _draw() -> void:
	# 공격 예고 (0.60~0.85초: 부채꼴 점선 / 조준선 / 빛줄기)
	if _telegraph_timer > 0.0 and not is_defeated:
		var p := 1.0 - (_telegraph_timer / maxf(0.01, _telegraph_duration))
		if _telegraph_kind == "aim":
			var origin := Vector2(-60.0, -20.0)
			var end_pt := origin + _aim_dir * 980.0
			draw_line(origin, end_pt, Color(0.980, 0.439, 0.400, 0.30 + 0.55 * p), 3.0, true)
			draw_line(origin, end_pt, Color(1.0, 1.0, 1.0, 0.55 + 0.40 * p), 1.2, true)
		elif _telegraph_kind == "fan" or _telegraph_kind == "double_fan":
			_draw_fan_telegraph(p)
		else:
			var is_coral := _telegraph_kind == "crest"
			for ty in _telegraph_ys:
				var local_y := ty - global_position.y
				var band_h := lerpf(54.0, 26.0, p)
				var beam_col := Color(0.980, 0.439, 0.400, 0.14 + 0.28 * p) if is_coral else Color(0.620, 0.961, 0.973, 0.14 + 0.28 * p)
				var border_col := Color(1.0, 0.894, 0.878, 0.88) if is_coral else Color(0.75, 0.99, 1.0, 0.88)
				draw_rect(Rect2(-1180.0, local_y - band_h * 0.5, 1150.0, band_h), beam_col)
				draw_line(Vector2(-1180.0, local_y - band_h * 0.5), Vector2(-30.0, local_y - band_h * 0.5), border_col, 2.0, true)
				draw_line(Vector2(-1180.0, local_y + band_h * 0.5), Vector2(-30.0, local_y + band_h * 0.5), border_col, 2.0, true)

	# Giant monumental wave silhouette (fallback only when gothic sprite missing)
	if not is_defeated and (_boss_sprite == null or _boss_sprite.texture == null):
		var sway_speed := 3.2 if phase == 2 else 2.2
		var sway := sin(_anim_time * sway_speed) * (11.0 if phase == 2 else 8.0)
		var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash_timer > 0.0 else Color(0.031, 0.055, 0.078, 0.98)
		var wave_pts := PackedVector2Array([
			Vector2(-115, 130),
			Vector2(-60 + sway * 0.5, 55),
			Vector2(-45 + sway, -30),
			Vector2(-95 + sway, -110),
			Vector2(-35 + sway, -155),
			Vector2(55, -140),
			Vector2(115, -50),
			Vector2(120, 130),
		])
		draw_colored_polygon(wave_pts, body_col)
		var rim := PackedVector2Array([wave_pts[0], wave_pts[1], wave_pts[2], wave_pts[3], wave_pts[4], wave_pts[5]])
		var rim_col := Color(0.980, 0.439, 0.400, 0.98) if phase == 2 else Color(0.620, 0.961, 0.973, 0.92)
		var rim_w := 4.2 if phase == 2 else 3.0
		draw_polyline(rim, rim_col, rim_w, true)
		if phase == 2:
			draw_polyline(rim, Color(1.0, 1.0, 1.0, 0.85), 1.5, true)

	for rp in _ripples:
		var a := clampf(rp["life"] / rp["max_life"], 0.0, 1.0)
		draw_arc(rp["pos"], rp["r"], 0.0, TAU, 36, Color(0.75, 0.98, 1.0, 0.72 * a), 2.2, true)

	for sh in _shards:
		var a := clampf(sh["life"] / sh["max_life"], 0.0, 1.0)
		var dir: Vector2 = sh["vel"].normalized()
		var p0: Vector2 = sh["pos"]
		var p1: Vector2 = p0 - dir * sh["len"] * a
		draw_line(p0, p1, Color(0.95, 0.99, 1.0, 0.95 * a), 3.0 * a, true)
