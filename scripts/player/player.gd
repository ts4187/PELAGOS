extends CharacterBody2D

## Hollow Knight-inspired Silhouette Protagonist Controller.
## Crisp acceleration, variable jump, coyote time, jump buffer, 4-way melee + pogo,
## invulnerable Wave Dash, ranged light shot (hybrid), Focus Heal, and all 6 Charms.

signal player_died
signal bench_interact_requested(room_id: String)

# Movement & Jump (tuned for crisp Hollow Knight feel)
const MOVE_SPEED := 280.0
const GROUND_ACCEL := 7000.0
const GROUND_DECEL := 9000.0
const AIR_ACCEL := 4200.0
const AIR_DECEL := 2600.0
const GRAVITY := 1480.0
const MAX_FALL_SPEED := 680.0
const JUMP_VELOCITY := -645.0        # ~140px max jump height
const JUMP_CUT_MULTIPLIER := 0.45    # Variable jump cut on release
const COYOTE_TIME := 0.10
const JUMP_BUFFER_TIME := 0.10

# Wave Dash (invulnerable through enemy bullets)
const DASH_SPEED := 1200.0           # 180px over 0.15s
const DASH_DURATION := 0.15
const DASH_COOLDOWN := 0.45

# Air Leap (double jump, Zone 2) & Pulse Echo (wall slide + wall jump, Zone 3)
const AIR_LEAP_VELOCITY := -590.0
const MAX_WALL_SLIDE_SPEED := 140.0
const WALL_JUMP_VELOCITY := Vector2(320.0, -600.0)
const WALL_JUMP_LOCK_TIME := 0.12

# Hybrid Combat: Melee (high DPS + energy gain + pogo) & Ranged Light Shot
const MELEE_DAMAGE := 24.0
const MELEE_STARTUP_TIME := 0.03     # 30ms anticipation before hitbox activates
const MELEE_ACTIVE_TIME := 0.09      # 90ms active slash window
const MELEE_COOLDOWN := 0.26         # 260ms total cooldown
const MELEE_ENERGY_GAIN := 12.0
const POGO_RHYTHM_BONUS := 6.0       # pogo_rhythm charm: 12 -> 18 on downward pogo
const MELEE_HITSTOP_MS := 30
const MELEE_RADIUS_BASE := 34.0
const MELEE_OFFSET_BASE := 42.0
const MELEE_ARC_INNER_BASE := 30.0
const MELEE_ARC_OUTER_BASE := 34.0
const MELEE_LONG_WAVE_MULT := 1.25
const POGO_VELOCITY := -380.0        # 380 px/s upward rebound on downward slash hit
const POGO_HITSTOP_MS := 30
const SHOOT_COOLDOWN := 0.22
const SHOOT_DAMAGE := 11.0
const SHOOT_SPEED := 660.0
const CLEAR_SHOT_MULT := 1.25        # clear_shot charm: speed 660->825, dmg 11->13.75
const ECHO_SHOT_DURATION := 3.0      # echo_shot charm window after melee hit
const ECHO_SHOT_MULT := 1.40         # echo_shot charm: next single shot x1.40

# Focus Heal & Invulnerability
const FOCUS_DURATION := 0.80
const DEEP_BREATH_DURATION := 0.60   # deep_breath charm: -25% focus time
const FOCUS_ENERGY_COST := 33.0
const INVULN_DURATION_BASE := 1.05
const RIPPLE_SHIELD_BONUS := 0.40    # ripple_shield charm: 1.05s -> 1.45s

var facing: int = 1
var is_dead: bool = false
var input_locked: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _air_leaps_left: int = 1
var _air_leap_vfx_timer: float = 0.0
var _wall_jump_lock_timer: float = 0.0
var _is_wall_sliding: bool = false
var _wall_jump_vfx_timer: float = 0.0
var _wall_jump_vfx_dir: float = 1.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _melee_cd_timer: float = 0.0
var _melee_startup_timer: float = 0.0
var _melee_active_timer: float = 0.0
var _melee_dir: Vector2 = Vector2.RIGHT
var _melee_hit_targets: Array = []
var _is_pogo_bounce: bool = false
var _shoot_cd_timer: float = 0.0
var _echo_shot_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _focus_timer: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _bob_time: float = 0.0
var _near_bench: bool = false
var _bench_room_id: String = ""

@onready var melee_area: Area2D = $MeleeArea
@onready var melee_shape: CollisionShape2D = $MeleeArea/CollisionShape2D


func _ready() -> void:
	if melee_shape and melee_shape.shape:
		melee_shape.shape = melee_shape.shape.duplicate()
	if not GameState.charm_changed.is_connected(_on_charm_changed):
		GameState.charm_changed.connect(_on_charm_changed)
	_apply_melee_reach()


func _on_charm_changed(charm_id: String, _enabled: bool) -> void:
	if charm_id == "long_wave":
		_apply_melee_reach()


func get_melee_reach_multiplier() -> float:
	return MELEE_LONG_WAVE_MULT if GameState.is_charm_equipped("long_wave") else 1.0


func get_melee_radius() -> float:
	return MELEE_RADIUS_BASE * get_melee_reach_multiplier()


func get_melee_offset() -> float:
	return MELEE_OFFSET_BASE * get_melee_reach_multiplier()


func get_shoot_speed() -> float:
	return SHOOT_SPEED * (CLEAR_SHOT_MULT if GameState.is_charm_equipped("clear_shot") else 1.0)


func get_shoot_damage(consume_echo: bool = false) -> float:
	var dmg := SHOOT_DAMAGE * (CLEAR_SHOT_MULT if GameState.is_charm_equipped("clear_shot") else 1.0)
	if _echo_shot_timer > 0.0 and GameState.is_charm_equipped("echo_shot"):
		dmg *= ECHO_SHOT_MULT
		if consume_echo:
			_echo_shot_timer = 0.0
	return dmg


func get_focus_duration() -> float:
	return DEEP_BREATH_DURATION if GameState.is_charm_equipped("deep_breath") else FOCUS_DURATION


func get_invuln_duration() -> float:
	return INVULN_DURATION_BASE + (RIPPLE_SHIELD_BONUS if GameState.is_charm_equipped("ripple_shield") else 0.0)


func get_melee_energy_gain(is_pogo: bool) -> float:
	var gain := MELEE_ENERGY_GAIN
	if is_pogo and GameState.is_charm_equipped("pogo_rhythm"):
		gain += POGO_RHYTHM_BONUS
	return gain


func _apply_melee_reach() -> void:
	if melee_shape and melee_shape.shape is CircleShape2D:
		(melee_shape.shape as CircleShape2D).radius = get_melee_radius()


func _physics_process(delta: float) -> void:
	if is_dead:
		queue_redraw()
		return

	_bob_time += delta
	_tick_timers(delta)

	if input_locked:
		_focus_timer = 0.0
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		if not is_on_floor():
			velocity.y = minf(MAX_FALL_SPEED, velocity.y + GRAVITY * delta)
		move_and_slide()
		queue_redraw()
		return

	var input_x := Input.get_axis("move_left", "move_right")
	if input_x != 0.0 and _dash_timer <= 0.0 and _wall_jump_lock_timer <= 0.0:
		facing = 1 if input_x > 0.0 else -1

	# Jump buffer, coyote time, and air leap reset on floor
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_air_leaps_left = 1
		_is_wall_sliding = false
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER_TIME

	# Focus Heal (hold while grounded and standing)
	var focus_req := get_focus_duration()
	if Input.is_action_pressed("focus_heal") and is_on_floor() and _dash_timer <= 0.0 and GameState.hp < GameState.max_hp and GameState.energy >= FOCUS_ENERGY_COST:
		_focus_timer += delta
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		if _focus_timer >= focus_req:
			_focus_timer = 0.0
			if GameState.consume_energy(FOCUS_ENERGY_COST):
				GameState.heal(1)
				HitFeel.trigger_shake(2.5, 0.10)
				HitFeel.trigger_vibration(0.2, 0.3, 0.06)
	else:
		_focus_timer = 0.0

	# Bench Rest (press Up near bench)
	if _near_bench and Input.is_action_just_pressed("move_up") and is_on_floor():
		GameState.rest_at_bench(_bench_room_id)
		HitFeel.trigger_shake(1.5, 0.08)
		bench_interact_requested.emit(_bench_room_id)

	# Wave Dash
	if Input.is_action_just_pressed("dash") and GameState.abilities.get("wave_dash", false) and _dash_cd_timer <= 0.0:
		_dash_timer = DASH_DURATION
		_dash_cd_timer = DASH_COOLDOWN
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		HitFeel.trigger_shake(2.0, 0.08, Vector2(-facing * 3.0, 0.0))

	if _dash_timer > 0.0:
		velocity.y = 0.0
		_is_wall_sliding = false
	else:
		# Horizontal movement (locked briefly during wall jump)
		if _focus_timer <= 0.0 and _wall_jump_lock_timer <= 0.0:
			var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
			var decel := GROUND_DECEL if is_on_floor() else AIR_DECEL
			if input_x != 0.0:
				velocity.x = move_toward(velocity.x, input_x * MOVE_SPEED, accel * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		# Gravity & Pulse Echo Wall Slide
		var wall_n := get_wall_normal()
		var pressing_into_wall := input_x != 0.0 and signf(input_x) == -signf(wall_n.x)
		_is_wall_sliding = (
			not is_on_floor()
			and is_on_wall()
			and bool(GameState.abilities.get("pulse_echo", false))
			and (pressing_into_wall or velocity.y > 0.0)
		)
		if not is_on_floor():
			var fall_cap := MAX_WALL_SLIDE_SPEED if _is_wall_sliding else MAX_FALL_SPEED
			velocity.y = minf(fall_cap, velocity.y + GRAVITY * delta)

		if is_on_floor() or velocity.y >= 0.0:
			_is_pogo_bounce = false

		# Execute buffered jump: Ground/Coyote -> Wall Jump (pulse_echo) -> Air Leap (air_leap)
		if _jump_buffer_timer > 0.0:
			if _coyote_timer > 0.0:
				velocity.y = JUMP_VELOCITY
				_coyote_timer = 0.0
				_jump_buffer_timer = 0.0
				_is_pogo_bounce = false
			elif (_is_wall_sliding or (not is_on_floor() and is_on_wall())) and bool(GameState.abilities.get("pulse_echo", false)):
				var nx := wall_n.x if absf(wall_n.x) > 0.1 else float(-facing)
				try_wall_jump(nx)
			elif try_air_leap():
				pass

		# Variable jump cut (does not cut pogo rebounds)
		if Input.is_action_just_released("jump") and velocity.y < 0.0 and not _is_pogo_bounce:
			velocity.y *= JUMP_CUT_MULTIPLIER

	# Melee Slash (4-directional + downward pogo)
	if Input.is_action_just_pressed("melee") and _melee_cd_timer <= 0.0:
		_start_melee()

	# Ranged Light Shot (Hybrid)
	if Input.is_action_just_pressed("shoot") and _shoot_cd_timer <= 0.0:
		_fire_light_shot()

	if _melee_active_timer > 0.0:
		_check_melee_hits()

	move_and_slide()
	queue_redraw()


func try_air_leap() -> bool:
	if not bool(GameState.abilities.get("air_leap", false)) or _air_leaps_left <= 0:
		return false
	_air_leaps_left -= 1
	velocity.y = AIR_LEAP_VELOCITY
	_jump_buffer_timer = 0.0
	_is_pogo_bounce = false
	_air_leap_vfx_timer = 0.28
	HitFeel.trigger_shake(1.2, 0.05)
	return true


func try_wall_jump(wall_normal_x: float) -> bool:
	if not bool(GameState.abilities.get("pulse_echo", false)):
		return false
	var dir_x := 1.0 if wall_normal_x >= 0.0 else -1.0
	velocity = Vector2(dir_x * WALL_JUMP_VELOCITY.x, WALL_JUMP_VELOCITY.y)
	facing = int(dir_x)
	_wall_jump_lock_timer = WALL_JUMP_LOCK_TIME
	_jump_buffer_timer = 0.0
	_is_wall_sliding = false
	_is_pogo_bounce = false
	_wall_jump_vfx_timer = 0.26
	_wall_jump_vfx_dir = dir_x
	HitFeel.trigger_shake(1.5, 0.06, Vector2(dir_x * 2.0, -1.5))
	return true


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_air_leap_vfx_timer = maxf(0.0, _air_leap_vfx_timer - delta)
	_wall_jump_lock_timer = maxf(0.0, _wall_jump_lock_timer - delta)
	_wall_jump_vfx_timer = maxf(0.0, _wall_jump_vfx_timer - delta)
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_melee_cd_timer = maxf(0.0, _melee_cd_timer - delta)
	if _melee_startup_timer > 0.0:
		_melee_startup_timer = maxf(0.0, _melee_startup_timer - delta)
		if _melee_startup_timer <= 0.0:
			_melee_active_timer = MELEE_ACTIVE_TIME
	elif _melee_active_timer > 0.0:
		_melee_active_timer = maxf(0.0, _melee_active_timer - delta)
	_shoot_cd_timer = maxf(0.0, _shoot_cd_timer - delta)
	_echo_shot_timer = maxf(0.0, _echo_shot_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)


func _start_melee(forced_dir: Vector2 = Vector2.ZERO) -> void:
	_melee_cd_timer = MELEE_COOLDOWN
	_melee_startup_timer = MELEE_STARTUP_TIME
	_melee_active_timer = 0.0
	_melee_hit_targets.clear()

	if forced_dir != Vector2.ZERO:
		_melee_dir = forced_dir.normalized()
	elif not is_on_floor() and Input.is_action_pressed("move_down"):
		_melee_dir = Vector2.DOWN
	elif Input.is_action_pressed("move_up"):
		_melee_dir = Vector2.UP
	else:
		_melee_dir = Vector2(facing, 0.0)

	melee_area.position = _melee_dir * get_melee_offset()


func _apply_pogo_rebound() -> void:
	velocity.y = POGO_VELOCITY
	_dash_cd_timer = 0.0
	_air_leaps_left = 1
	_coyote_timer = 0.0
	_is_pogo_bounce = true


func _on_melee_damage_landed(is_pogo: bool) -> void:
	GameState.add_energy(get_melee_energy_gain(is_pogo))
	if GameState.is_charm_equipped("echo_shot"):
		_echo_shot_timer = ECHO_SHOT_DURATION


func _check_melee_hits() -> void:
	for body in melee_area.get_overlapping_bodies():
		if body in _melee_hit_targets:
			continue
		if body.has_method("apply_damage"):
			_melee_hit_targets.append(body)
			var is_pogo := _melee_dir == Vector2.DOWN
			body.apply_damage(MELEE_DAMAGE, is_pogo)
			_on_melee_damage_landed(is_pogo)
			if is_pogo:
				_apply_pogo_rebound()
				HitFeel.trigger_shake(3.0, 0.09, Vector2(0.0, -3.5))
			else:
				velocity.x -= _melee_dir.x * 110.0
				HitFeel.trigger_shake(2.5, 0.06, -_melee_dir * 2.5)
				HitFeel.trigger_hitstop(MELEE_HITSTOP_MS, 90)
		elif _melee_dir == Vector2.DOWN and body.is_in_group("pogoable"):
			_melee_hit_targets.append(body)
			_apply_pogo_rebound()
			HitFeel.trigger_shake(2.0, 0.06, Vector2(0.0, -2.5))
			HitFeel.trigger_hitstop(POGO_HITSTOP_MS, 80)


func _fire_light_shot() -> Area2D:
	_shoot_cd_timer = SHOOT_COOLDOWN
	_muzzle_flash_timer = 0.06
	var dir := Vector2(facing, 0.0)
	var dmg := get_shoot_damage(true)
	var spd := get_shoot_speed()
	var is_echo_boosted := dmg > SHOOT_DAMAGE * CLEAR_SHOT_MULT + 0.1 or (not GameState.is_charm_equipped("clear_shot") and dmg > SHOOT_DAMAGE + 0.1)
	var rim_col := Color(0.96, 0.92, 0.65, 1.0) if is_echo_boosted else Color(0.55, 0.95, 0.96, 1.0)
	var bullet := BulletPool.spawn(
		global_position + dir * 22.0 + Vector2(0.0, -4.0),
		dir * spd,
		dmg,
		6.8 if is_echo_boosted else 6.0,
		rim_col,
		true
	)
	HitFeel.trigger_shake(0.8, 0.035, -dir * 1.5)
	return bullet


func apply_player_damage(amount: int) -> bool:
	# Wave Dash grants full bullet invulnerability!
	if is_dead or _invuln_timer > 0.0 or _dash_timer > 0.0:
		return false
	_invuln_timer = get_invuln_duration()
	_hit_flash_timer = 0.12
	_focus_timer = 0.0
	var died := GameState.take_damage(amount)
	if died:
		is_dead = true
		velocity = Vector2.ZERO
		HitFeel.trigger_player_death()
		GameState.state_banner_changed.emit("기억의 불빛이 잠시 가라앉았습니다", "잠시 뒤 기억의 창가로 돌아갑니다 · R 키로 즉시 복귀", true)
		player_died.emit()
	else:
		HitFeel.trigger_player_hit()
		velocity = Vector2(-facing * 220.0, -220.0)
	return true


func set_near_bench(flag: bool, room_id: String = "") -> void:
	_near_bench = flag
	if flag:
		_bench_room_id = room_id


func _draw() -> void:
	# Blink during invulnerability
	if _invuln_timer > 0.0 and int(_invuln_timer * 20.0) % 2 == 0 and not is_dead:
		return

	var palette: Dictionary = ChapterTheme.get_palette() if is_instance_valid(ChapterTheme) else {}
	var silhouette_col: Color = palette.get("silhouette", Color(0.031, 0.055, 0.078, 1.0))
	var core_col: Color = palette.get("player_core", Color(0.910, 1.0, 1.0, 1.0))
	var aura_col: Color = core_col
	aura_col.a = 0.30

	var body_color := Color.WHITE if _hit_flash_timer > 0.0 else silhouette_col
	if is_dead:
		body_color.a = 0.25

	# Expressive 2.5-head silhouette (Hollow Knight / GRIS proportion)
	var bob := sin(_bob_time * 6.0) * 1.5 if absf(velocity.x) > 10.0 and is_on_floor() else 0.0
	# Cloak body
	var cloak := PackedVector2Array([
		Vector2(-10, -4 + bob),
		Vector2(10, -4 + bob),
		Vector2(13, 18),
		Vector2(-13, 18),
	])
	draw_colored_polygon(cloak, body_color)
	# Head
	draw_circle(Vector2(0, -14 + bob), 11.0, body_color)
	# Glowing eyes
	var eye_x := facing * 4.5
	draw_circle(Vector2(eye_x - 2.2, -14 + bob), 1.8, Color(0.95, 0.98, 1.0, 0.95))
	draw_circle(Vector2(eye_x + 2.2, -14 + bob), 1.8, Color(0.95, 0.98, 1.0, 0.95))

	# Chapter-themed glowing chest light core (always readable in bullet-hell)
	if not is_dead:
		var pulse := 1.0 + sin(_bob_time * 4.5) * 0.15
		draw_circle(Vector2(0, 2 + bob), 13.0 * pulse, aura_col)
		draw_circle(Vector2(0, 2 + bob), 4.2 * pulse, core_col)

	# Echo Shot ready halo
	if _echo_shot_timer > 0.0 and not is_dead:
		draw_arc(Vector2(0, -2), 20.0, 0.0, TAU, 20, Color(0.96, 0.92, 0.65, 0.55), 1.6, true)

	# Wave Dash afterimage glow
	if _dash_timer > 0.0:
		draw_line(Vector2(-facing * 48.0, 0), Vector2.ZERO, Color(0.620, 0.961, 0.973, 0.55), 14.0, true)

	# Air Leap expanding foot light ring
	if _air_leap_vfx_timer > 0.0:
		var ap := 1.0 - (_air_leap_vfx_timer / 0.28)
		var ring_r := lerpf(8.0, 32.0, ap)
		draw_arc(Vector2(0, 18), ring_r, 0.0, TAU, 24, Color(0.549, 0.784, 0.961, 0.90 * (1.0 - ap)), lerpf(2.2, 0.6, ap), true)

	# Pulse Echo wall-jump echo arc & wall-slide spark
	if _wall_jump_vfx_timer > 0.0:
		var wp := 1.0 - (_wall_jump_vfx_timer / 0.26)
		var wr := lerpf(12.0, 48.0, wp)
		var base_a := 0.0 if _wall_jump_vfx_dir > 0.0 else PI
		draw_arc(Vector2(-_wall_jump_vfx_dir * 12.0, 0), wr, base_a - 1.2, base_a + 1.2, 18, Color(0.612, 0.969, 1.0, 0.88 * (1.0 - wp)), 2.2, true)
	if _is_wall_sliding:
		draw_circle(Vector2(-facing * 11.0, -4.0), 3.0, Color(0.612, 0.969, 1.0, 0.85))

	# Focus Heal ring
	if _focus_timer > 0.0:
		var p := _focus_timer / maxf(0.05, get_focus_duration())
		draw_arc(Vector2(0, -2), 26.0 * (1.2 - p * 0.4), 0.0, TAU * p, 24, Color(0.910, 1.0, 1.0, 0.85), 2.5, true)

	# Melee startup anticipation glint (30ms) & active luminous arc (90ms)
	var reach_mult := get_melee_reach_multiplier()
	if _melee_startup_timer > 0.0:
		var glint_pos := _melee_dir * (20.0 * reach_mult)
		draw_circle(glint_pos, 6.0, Color(0.75, 0.98, 1.0, 0.65))
		draw_circle(glint_pos, 2.5, Color(1.0, 1.0, 1.0, 0.95))
	elif _melee_active_timer > 0.0:
		var has_long_wave := GameState.is_charm_equipped("long_wave")
		var inner_r := 38.0 if has_long_wave else MELEE_ARC_INNER_BASE
		var outer_r := 42.5 if has_long_wave else MELEE_ARC_OUTER_BASE
		var arc_center := _melee_dir * (34.0 * reach_mult)
		var base_angle := _melee_dir.angle()
		draw_arc(arc_center, inner_r, base_angle - 1.05, base_angle + 1.05, 18, Color(0.784, 0.988, 1.0, 0.92), 6.0, true)
		draw_arc(arc_center, outer_r, base_angle - 0.95, base_angle + 0.95, 18, Color(1.0, 1.0, 1.0, 0.95), 2.2, true)

	# Muzzle flash
	if _muzzle_flash_timer > 0.0:
		draw_circle(Vector2(facing * 20.0, -4.0), 8.0, Color(0.75, 0.98, 1.0, 0.85))
