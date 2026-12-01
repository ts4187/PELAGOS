extends CharacterBody2D

## Hollow Knight-inspired Silhouette Protagonist Controller (Phase 1 Graybox).
## Crisp acceleration, variable jump, coyote time, jump buffer, 4-way melee + pogo,
## invulnerable Wave Dash, ranged light shot (hybrid), and Focus Heal.

signal player_died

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

# Hybrid Combat: Melee (high DPS + energy gain + pogo) & Ranged Light Shot
const MELEE_DAMAGE := 24.0
const MELEE_STARTUP_TIME := 0.03     # 30ms anticipation before hitbox activates
const MELEE_ACTIVE_TIME := 0.09      # 90ms active slash window
const MELEE_COOLDOWN := 0.26         # 260ms total cooldown
const MELEE_ENERGY_GAIN := 12.0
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

# Focus Heal
const FOCUS_DURATION := 0.80
const FOCUS_ENERGY_COST := 33.0

var facing: int = 1
var is_dead: bool = false
var input_locked: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _melee_cd_timer: float = 0.0
var _melee_startup_timer: float = 0.0
var _melee_active_timer: float = 0.0
var _melee_dir: Vector2 = Vector2.RIGHT
var _melee_hit_targets: Array = []
var _is_pogo_bounce: bool = false
var _shoot_cd_timer: float = 0.0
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
	return MELEE_LONG_WAVE_MULT if bool(GameState.charms.get("long_wave", false)) else 1.0


func get_melee_radius() -> float:
	return MELEE_RADIUS_BASE * get_melee_reach_multiplier()


func get_melee_offset() -> float:
	return MELEE_OFFSET_BASE * get_melee_reach_multiplier()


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
	if input_x != 0.0 and _dash_timer <= 0.0:
		facing = 1 if input_x > 0.0 else -1

	# Jump buffer & coyote time
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER_TIME

	# Focus Heal (hold while grounded and standing)
	if Input.is_action_pressed("focus_heal") and is_on_floor() and _dash_timer <= 0.0 and GameState.hp < GameState.max_hp and GameState.energy >= FOCUS_ENERGY_COST:
		_focus_timer += delta
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		if _focus_timer >= FOCUS_DURATION:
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

	# Wave Dash
	if Input.is_action_just_pressed("dash") and GameState.abilities.get("wave_dash", false) and _dash_cd_timer <= 0.0:
		_dash_timer = DASH_DURATION
		_dash_cd_timer = DASH_COOLDOWN
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		HitFeel.trigger_shake(2.0, 0.08, Vector2(-facing * 3.0, 0.0))

	if _dash_timer > 0.0:
		velocity.y = 0.0
	else:
		# Horizontal movement
		if _focus_timer <= 0.0:
			var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
			var decel := GROUND_DECEL if is_on_floor() else AIR_DECEL
			if input_x != 0.0:
				velocity.x = move_toward(velocity.x, input_x * MOVE_SPEED, accel * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		# Gravity
		if not is_on_floor():
			velocity.y = minf(MAX_FALL_SPEED, velocity.y + GRAVITY * delta)

		if is_on_floor() or velocity.y >= 0.0:
			_is_pogo_bounce = false

		# Execute buffered jump
		if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_is_pogo_bounce = false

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


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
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
	_coyote_timer = 0.0
	_is_pogo_bounce = true


func _check_melee_hits() -> void:
	for body in melee_area.get_overlapping_bodies():
		if body in _melee_hit_targets:
			continue
		if body.has_method("apply_damage"):
			_melee_hit_targets.append(body)
			var is_pogo := _melee_dir == Vector2.DOWN
			body.apply_damage(MELEE_DAMAGE, is_pogo)
			GameState.add_energy(MELEE_ENERGY_GAIN)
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


func _fire_light_shot() -> void:
	_shoot_cd_timer = SHOOT_COOLDOWN
	_muzzle_flash_timer = 0.06
	var dir := Vector2(facing, 0.0)
	BulletPool.spawn(
		global_position + dir * 22.0 + Vector2(0.0, -4.0),
		dir * SHOOT_SPEED,
		SHOOT_DAMAGE,
		6.0,
		Color(0.55, 0.95, 0.96, 1.0),
		true
	)
	HitFeel.trigger_shake(0.8, 0.035, -dir * 1.5)


func apply_player_damage(amount: int) -> bool:
	# Wave Dash grants full bullet invulnerability!
	if is_dead or _invuln_timer > 0.0 or _dash_timer > 0.0:
		return false
	_invuln_timer = 1.05
	_hit_flash_timer = 0.12
	_focus_timer = 0.0
	var died := GameState.take_damage(amount)
	if died:
		is_dead = true
		velocity = Vector2.ZERO
		HitFeel.trigger_player_death()
		GameState.state_banner_changed.emit("기억의 불빛이 잠시 가라앉았습니다", "R 키를 눌러 다시 시작", true)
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

	var body_color := Color.WHITE if _hit_flash_timer > 0.0 else Color(0.031, 0.055, 0.078, 1.0)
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

	# Warm glowing chest light core (always readable in bullet-hell)
	if not is_dead:
		var pulse := 1.0 + sin(_bob_time * 4.5) * 0.15
		draw_circle(Vector2(0, 2 + bob), 12.0 * pulse, Color(0.620, 0.961, 0.973, 0.24))
		draw_circle(Vector2(0, 2 + bob), 4.0 * pulse, Color(0.910, 1.0, 1.0, 0.98))

	# Wave Dash afterimage glow
	if _dash_timer > 0.0:
		draw_line(Vector2(-facing * 48.0, 0), Vector2.ZERO, Color(0.620, 0.961, 0.973, 0.55), 14.0, true)

	# Focus Heal ring
	if _focus_timer > 0.0:
		var p := _focus_timer / FOCUS_DURATION
		draw_arc(Vector2(0, -2), 26.0 * (1.2 - p * 0.4), 0.0, TAU * p, 24, Color(0.910, 1.0, 1.0, 0.85), 2.5, true)

	# Melee startup anticipation glint (30ms) & active luminous arc (90ms)
	var reach_mult := get_melee_reach_multiplier()
	if _melee_startup_timer > 0.0:
		var glint_pos := _melee_dir * (20.0 * reach_mult)
		draw_circle(glint_pos, 6.0, Color(0.75, 0.98, 1.0, 0.65))
		draw_circle(glint_pos, 2.5, Color(1.0, 1.0, 1.0, 0.95))
	elif _melee_active_timer > 0.0:
		var has_long_wave := bool(GameState.charms.get("long_wave", false))
		var inner_r := 38.0 if has_long_wave else MELEE_ARC_INNER_BASE
		var outer_r := 42.5 if has_long_wave else MELEE_ARC_OUTER_BASE
		var arc_center := _melee_dir * (34.0 * reach_mult)
		var base_angle := _melee_dir.angle()
		draw_arc(arc_center, inner_r, base_angle - 1.05, base_angle + 1.05, 18, Color(0.784, 0.988, 1.0, 0.92), 6.0, true)
		draw_arc(arc_center, outer_r, base_angle - 0.95, base_angle + 0.95, 18, Color(1.0, 1.0, 1.0, 0.95), 2.2, true)

	# Muzzle flash
	if _muzzle_flash_timer > 0.0:
		draw_circle(Vector2(facing * 20.0, -4.0), 8.0, Color(0.75, 0.98, 1.0, 0.85))
