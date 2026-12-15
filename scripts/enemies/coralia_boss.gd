extends CharacterBody2D

## Boss 2: "산호 뿔의 파수꾼, 코랄리아" (Coralia 1st Duel — z04_04).
## Uses rival_coralia_sheet.png (80x80, 4x6), 0% hitstun + 0.09s 1-pass white_flash,
## weighted probability FSM (no consecutive repeats), +/-14 deg lunge tilt & 3 cyan DashGhosts.

signal phase_changed(new_phase: int)
signal boss_defeated(defeat_position: Vector2)
signal boss_attack_fired(kind: String)

const SHEET_PATH := "res://assets/sprites/enemies_gothic/rival_coralia_sheet.png"
const DASH_GHOST_SCENE := preload("res://scenes/vfx/DashGhost.tscn")
const FRAME_SIZE := 80
const HIT_FLASH_DURATION := 0.09
const PHASE2_HP_THRESHOLD := 210.0
## 2페이즈로 바뀌는 순간 서로 다치지 않는 시간 (7-3 A-5: 코랄리아 1.2초)
const PHASE_SHIFT_SHIELD_TIME := 1.2
const GRAVITY := 1480.0

@export var max_hp: float = 420.0
@export var player_path: NodePath

var boss_name: String = "산호 뿔의 파수꾼, 코랄리아"
var hp: float = 420.0
var phase: int = 1
var is_defeated: bool = false
var cinematic_paused: bool = false

var _facing: int = -1
var _last_pattern_id: int = -1
var _pattern_timer: float = 1.2
var _telegraph_kind: String = ""  # "dash_thrust", "aerial_dive", "pearl_fan"
var _telegraph_timer: float = 0.0
var _telegraph_duration: float = 0.55
var _attack_timer: float = 0.0
var _attack_vel: Vector2 = Vector2.ZERO
var _ghost_timer: float = 0.0
var _ghost_count: int = 0
var _aim_dir: Vector2 = Vector2.LEFT
var _phase_shield_timer: float = 0.0

var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _boss_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()


func _ready() -> void:
	var lore := GameState.get_pelagos_boss_lore("coralia_1")
	boss_name = str(lore.get("name", "산호 뿔의 파수꾼, 코랄리아"))
	hp = max_hp
	phase = 1

	_boss_sprite = Sprite2D.new()
	_boss_sprite.name = "GothicBossSprite"
	_boss_sprite.texture = load(SHEET_PATH) as Texture2D
	_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boss_sprite.region_enabled = true
	_boss_sprite.region_rect = Rect2(0, 0, FRAME_SIZE, FRAME_SIZE)
	_boss_sprite.position = Vector2(0.0, -34.0)
	_boss_sprite.scale = Vector2.ONE
	_boss_sprite.z_index = 4
	GothicEnemyVisual.apply_white_flash_shader(_boss_sprite)
	add_child(_boss_sprite)

	var mirror := Sprite2D.new()
	mirror.name = "BossMirrorSprite"
	mirror.texture = _boss_sprite.texture
	mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mirror.region_enabled = true
	mirror.region_rect = Rect2(0, 0, FRAME_SIZE, FRAME_SIZE)
	mirror.position = Vector2(0.0, 60.0)
	mirror.scale = Vector2(1.0, -0.65)
	mirror.modulate = Color(0.55, 0.80, 0.84, 0.30)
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
	if is_defeated:
		return 5
	if _attack_timer > 0.0:
		return 4 if _telegraph_kind == "aerial_dive" else 3
	if _telegraph_timer > 0.0:
		return 2
	if absf(velocity.x) > 20.0:
		return 1
	return 0


func pick_next_pattern(rng_roll: int = -1) -> int:
	var roll := rng_roll if (rng_roll >= 1 and rng_roll <= 100) else randi_range(1, 100)
	var chosen := 0
	if roll <= 45:
		chosen = 0
	elif roll <= 78:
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
	_juice.step(delta)

	_phase_shield_timer = maxf(0.0, _phase_shield_timer - delta)
	if not is_defeated and not cinematic_paused and _phase_shield_timer > 0.0:
		# 2페이즈 전환 무적 동안은 제자리에 멈춰 있습니다. (A-5)
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if not is_on_floor():
			velocity.y = minf(680.0, velocity.y + GRAVITY * delta)
		move_and_slide()
	elif not is_defeated and not cinematic_paused:
		var player := _get_player()
		if _attack_timer > 0.0:
			_attack_timer -= delta
			velocity = _attack_vel
			if _ghost_count < 3:
				_ghost_timer -= delta
				if _ghost_timer <= 0.0:
					_ghost_timer = 0.05
					_ghost_count += 1
					_spawn_lunge_ghost()
			if _attack_timer <= 0.0:
				velocity = Vector2.ZERO
				_telegraph_kind = ""
		elif _telegraph_timer > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if not is_on_floor():
				velocity.y = minf(680.0, velocity.y + GRAVITY * delta)
			_telegraph_timer -= delta
			if _telegraph_timer <= 0.0:
				_execute_attack()
		else:
			if player:
				_facing = 1 if player.global_position.x >= global_position.x else -1
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if not is_on_floor():
				velocity.y = minf(680.0, velocity.y + GRAVITY * delta)
			_pattern_timer -= delta
			if _pattern_timer <= 0.0:
				_start_next_pattern()
		move_and_slide()
		global_position.x = clampf(global_position.x, 120.0, 1160.0)

	_update_sprite()
	queue_redraw()


func _update_sprite() -> void:
	if _boss_sprite == null:
		return
	var row := get_current_anim_row()
	var col := int(_anim_time * 8.0) % 4
	var reg := Rect2(col * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
	_boss_sprite.region_rect = reg
	_boss_sprite.flip_h = (_facing < 0)
	_boss_sprite.scale = _juice.current_scale
	_boss_sprite.rotation = _juice.current_rot
	var base_pos := Vector2(_juice.get_recoil_px(), -34.0)
	if _telegraph_timer > 0.0:
		var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
		GothicEnemyVisual.apply_windup_vibration(_boss_sprite, base_pos, wp, _anim_time)
	else:
		_boss_sprite.position = base_pos
	GothicEnemyVisual.set_flash_amount(_boss_sprite, 1.0 if _hit_flash_timer > 0.0 else 0.0)
	var mirror := _boss_sprite.get_node_or_null("BossMirrorSprite") as Sprite2D
	if mirror:
		mirror.flip_h = _boss_sprite.flip_h
		mirror.region_rect = reg
		mirror.scale = Vector2(_boss_sprite.scale.x, -0.65 * _boss_sprite.scale.y)


func _start_next_pattern() -> void:
	var p := pick_next_pattern()
	var player := _get_player()
	if player:
		_facing = 1 if player.global_position.x >= global_position.x else -1
	match p:
		0:
			_telegraph_kind = "dash_thrust"
			_telegraph_duration = 0.50 if phase >= 2 else 0.60
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.25 if phase >= 2 else 1.55
		1:
			_telegraph_kind = "aerial_dive"
			_telegraph_duration = 0.55
			_telegraph_timer = _telegraph_duration
			velocity.y = -460.0
			_aim_dir = ((player.global_position if player else Vector2(400.0, 540.0)) - global_position).normalized()
			if _aim_dir == Vector2.ZERO:
				_aim_dir = Vector2(float(_facing), 0.4).normalized()
			_pattern_timer = 1.45
		2:
			_telegraph_kind = "pearl_fan"
			_telegraph_duration = 0.50
			_telegraph_timer = _telegraph_duration
			_pattern_timer = 1.35


func _execute_attack() -> void:
	boss_attack_fired.emit(_telegraph_kind)
	_ghost_count = 0
	_ghost_timer = 0.0
	match _telegraph_kind:
		"dash_thrust":
			_attack_timer = 0.28
			_attack_vel = Vector2(float(_facing) * (660.0 if phase >= 2 else 560.0), 0.0)
			_juice.trigger_tilt(deg_to_rad(14.0) * float(_facing), 14.0)
			_juice.trigger_squash(1.20, 0.84, 14.0)
			HitFeel.trigger_shake(3.0, 0.10, Vector2(float(_facing) * 3.0, 0.0))
		"aerial_dive":
			_attack_timer = 0.30
			_attack_vel = _aim_dir * 620.0
			_juice.trigger_tilt(deg_to_rad(14.0) * float(_facing), 14.0)
			for off in [-0.18, 0.18]:
				BulletPool.spawn(global_position, _aim_dir.rotated(off) * 340.0, 1.0, 7.5, Color("FF6B5A"), false)
			HitFeel.trigger_shake(3.5, 0.10)
		"pearl_fan":
			_attack_timer = 0.18
			_attack_vel = Vector2(float(-_facing) * 220.0, 0.0)
			var base_a := 0.0 if _facing > 0 else PI
			var count := 5 if phase >= 2 else 4
			for i in range(count):
				var shift := lerpf(-0.45, 0.45, float(i) / float(maxi(1, count - 1)))
				BulletPool.spawn(global_position + Vector2(float(_facing) * 18.0, -28.0), Vector2.from_angle(base_a + shift) * 320.0, 1.0, 7.5, Color("54E8D0") if i % 2 == 0 else Color("FF6B5A"), false)


func _spawn_lunge_ghost() -> void:
	if _boss_sprite == null or _boss_sprite.texture == null or get_parent() == null:
		return
	var ghost := DASH_GHOST_SCENE.instantiate() as Sprite2D
	if ghost == null:
		return
	get_parent().add_child(ghost)
	ghost.setup(_boss_sprite.global_position, _boss_sprite.texture, _boss_sprite.flip_h, Color("54E8D0"), z_index - 1, _boss_sprite.region_rect, _boss_sprite.scale, _boss_sprite.rotation)


func _get_player() -> Node2D:
	var n := get_node_or_null(player_path) as Node2D
	if n == null and get_parent():
		n = get_parent().get_node_or_null("Player") as Node2D
	return n


## 보스 몸이 공격 판정을 가진 동안인지 (7-3 A-4). 예전의 "항상 접촉 피해"를 대신합니다.
## 지금은 돌진·강하·부채 반동이 실제로 움직이는 동안(_attack_timer)만 공격으로 봅니다.
func is_attacking() -> bool:
	return not is_defeated and not cinematic_paused and _phase_shield_timer <= 0.0 and _attack_timer > 0.0


## 2페이즈 전환 무적 중인지 (서로 다치지 않음)
func is_phase_shielded() -> bool:
	return _phase_shield_timer > 0.0


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_defeated or _phase_shield_timer > 0.0:
		return
	# Boss rule: 0% hitstun + 0.09s 1-pass white_flash + visual recoil only
	hp = maxf(0.0, hp - amount)
	_hit_flash_timer = HIT_FLASH_DURATION
	_juice.trigger_recoil(float(-_facing) * 2.0, 18.0)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)
	if is_heavy:
		HitFeel.trigger_shake(4.5, 0.10)
		HitFeel.trigger_hitstop(55, 140)
	if phase == 1 and hp > 0.0 and hp <= PHASE2_HP_THRESHOLD:
		_enter_phase_2()
	if hp <= 0.0:
		_on_defeated()


## 7-3 A-5: 떠 있던 탄을 모두 물거품으로 지우고 1.2초 동안 서로 다치지 않습니다. 하던 예고·공격도 멈춥니다.
func _enter_phase_2() -> void:
	phase = 2
	BulletPool.clear_active_as_bubbles()
	_phase_shield_timer = PHASE_SHIFT_SHIELD_TIME
	_telegraph_timer = 0.0
	_telegraph_kind = ""
	_attack_timer = 0.0
	velocity = Vector2.ZERO
	_pattern_timer = 0.4
	GameState.boss_phase_changed.emit(2)
	phase_changed.emit(2)


func _on_defeated() -> void:
	is_defeated = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	_attack_timer = 0.0
	velocity = Vector2.ZERO
	BulletPool.clear_active()
	HitFeel.trigger_boss_defeat()
	GameState.mark_boss_defeated("z04_coralia_1")
	GameState.boss_stats_changed.emit(boss_name, 0.0, max_hp, false)
	var lore := GameState.get_pelagos_boss_lore("coralia_1")
	GameState.state_banner_changed.emit(boss_name, str(lore.get("retreat_line", "코랄리아가 안개 협곡 너머로 물러났습니다.")), true)
	boss_defeated.emit(global_position)


func _draw() -> void:
	if _telegraph_timer > 0.0 and not is_defeated:
		var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
		var dir := _aim_dir if _telegraph_kind == "aerial_dive" else Vector2(float(_facing), 0.0)
		GothicEnemyVisual.draw_windup_telegraph(self, Vector2(float(_facing) * 16.0, -32.0), dir, 220.0, wp, _anim_time)
