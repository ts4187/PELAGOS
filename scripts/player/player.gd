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

const DASH_GHOST_INTERVAL := 0.035
const DASH_GHOST_MAX := 4
const LAND_ANIM_DURATION := 0.12
const HURT_ANIM_DURATION := 0.25
const SHOOT_ANIM_DURATION := 0.14

const SLASH_EFFECT_SCENE := preload("res://scenes/vfx/SlashEffect.tscn")
const DASH_GHOST_SCENE := preload("res://scenes/vfx/DashGhost.tscn")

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
var _dash_ghost_timer: float = 0.0
var _dash_ghost_count: int = 0
var _melee_cd_timer: float = 0.0
var _melee_startup_timer: float = 0.0
var _melee_active_timer: float = 0.0
var _melee_dir: Vector2 = Vector2.RIGHT
var _melee_hit_targets: Array = []
var _active_slash: Node2D = null
var _is_pogo_bounce: bool = false
var _shoot_cd_timer: float = 0.0
var _shoot_anim_timer: float = 0.0
var _echo_shot_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _hurt_anim_timer: float = 0.0
var _land_timer: float = 0.0
var _was_on_floor: bool = true
var _focus_timer: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _bob_time: float = 0.0
var _near_bench: bool = false
var _bench_room_id: String = ""
var _current_anim: String = "idle"
var _ripple_tex: Texture2D = null
var _spark_tex: Texture2D = null

@onready var melee_area: Area2D = $MeleeArea
@onready var melee_shape: CollisionShape2D = $MeleeArea/CollisionShape2D
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var chest_core: Sprite2D = $ChestCore
@onready var wall_slide_particles: CPUParticles2D = $WallSlideParticles
@onready var focus_particles: CPUParticles2D = $FocusParticles


func _ready() -> void:
	if melee_shape and melee_shape.shape:
		melee_shape.shape = melee_shape.shape.duplicate()
	if not GameState.charm_changed.is_connected(_on_charm_changed):
		GameState.charm_changed.connect(_on_charm_changed)
	_apply_melee_reach()
	_setup_visuals()


func _setup_visuals() -> void:
	_ripple_tex = load("res://assets/vfx/ripple_ring.png") as Texture2D
	_spark_tex = load("res://assets/vfx/impact_spark.png") as Texture2D
	var soft_tex := load("res://assets/vfx/soft_particle.png") as Texture2D

	if chest_core:
		if soft_tex:
			chest_core.texture = soft_tex
		var core_mat := CanvasItemMaterial.new()
		core_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		chest_core.material = core_mat

	if wall_slide_particles and soft_tex:
		wall_slide_particles.texture = soft_tex
		var wmat := CanvasItemMaterial.new()
		wmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		wall_slide_particles.material = wmat

	if focus_particles and soft_tex:
		focus_particles.texture = soft_tex
		var fmat := CanvasItemMaterial.new()
		fmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		focus_particles.material = fmat

	if animated_sprite:
		animated_sprite.sprite_frames = _build_sprite_frames()
		animated_sprite.play("idle")
		_current_anim = "idle"


func _build_sprite_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	var sheet := load("res://assets/sprites/player/player_sheet.png") as Texture2D
	var anim_specs: Array[Dictionary] = [
		{"name": "idle", "row": 0, "frames": 4, "fps": 6.0, "loop": true},
		{"name": "run", "row": 1, "frames": 6, "fps": 12.0, "loop": true},
		{"name": "jump_rise", "row": 2, "frames": 3, "fps": 10.0, "loop": false},
		{"name": "fall", "row": 3, "frames": 3, "fps": 10.0, "loop": true},
		{"name": "land", "row": 4, "frames": 2, "fps": 14.0, "loop": false},
		{"name": "dash", "row": 5, "frames": 4, "fps": 16.0, "loop": false},
		{"name": "melee_side", "row": 6, "frames": 4, "fps": 18.0, "loop": false},
		{"name": "melee_up", "row": 7, "frames": 4, "fps": 18.0, "loop": false},
		{"name": "melee_down", "row": 8, "frames": 4, "fps": 18.0, "loop": false},
		{"name": "wall_slide", "row": 9, "frames": 3, "fps": 8.0, "loop": true},
		{"name": "focus_heal", "row": 10, "frames": 4, "fps": 8.0, "loop": true},
		{"name": "hurt", "row": 11, "frames": 3, "fps": 12.0, "loop": false},
		{"name": "shoot", "row": 6, "frames": 3, "fps": 18.0, "loop": false},
		{"name": "death", "row": 11, "frames": 3, "fps": 8.0, "loop": false},
	]

	for spec in anim_specs:
		var anim_name: String = str(spec["name"])
		if not sf.has_animation(anim_name):
			sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(spec["fps"]))
		sf.set_animation_loop(anim_name, bool(spec["loop"]))
		var row: int = int(spec["row"])
		var frame_count: int = int(spec["frames"])
		for col in range(frame_count):
			if sheet:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(col * 96, row * 96, 96, 96)
				sf.add_frame(anim_name, atlas)

	if sf.has_animation("default"):
		sf.remove_animation("default")
	return sf


func get_current_anim_state() -> String:
	return _current_anim


func _resolve_anim_state() -> String:
	if is_dead:
		return "death"
	if _hurt_anim_timer > 0.0:
		return "hurt"
	if _dash_timer > 0.0:
		return "dash"
	if _melee_startup_timer > 0.0 or _melee_active_timer > 0.0:
		if _melee_dir == Vector2.DOWN:
			return "melee_down"
		if _melee_dir == Vector2.UP:
			return "melee_up"
		return "melee_side"
	if _shoot_anim_timer > 0.0:
		return "shoot"
	if _focus_timer > 0.0:
		return "focus_heal"
	if _is_wall_sliding:
		return "wall_slide"
	if _land_timer > 0.0:
		return "land"
	if not is_on_floor():
		return "jump_rise" if velocity.y < 0.0 else "fall"
	if absf(velocity.x) > 10.0:
		return "run"
	return "idle"


func _update_visuals(delta: float) -> void:
	var target_anim := _resolve_anim_state()
	if animated_sprite:
		animated_sprite.flip_h = (facing == -1)
		if target_anim != _current_anim:
			_current_anim = target_anim
			if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(_current_anim):
				animated_sprite.play(_current_anim)

		var blink_hidden := _invuln_timer > 0.0 and int(_invuln_timer * 20.0) % 2 == 0 and not is_dead
		animated_sprite.visible = not blink_hidden
		if is_dead:
			animated_sprite.modulate = Color(0.55, 0.72, 0.80, 0.45)
		elif _hit_flash_timer > 0.0:
			animated_sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)
		else:
			animated_sprite.modulate = Color.WHITE

	var palette: Dictionary = ChapterTheme.get_palette() if is_instance_valid(ChapterTheme) else {}
	var core_col: Color = palette.get("player_core", Color(0.910, 1.0, 1.0, 1.0))

	if chest_core:
		var blink_hidden := _invuln_timer > 0.0 and int(_invuln_timer * 20.0) % 2 == 0 and not is_dead
		chest_core.visible = (not is_dead) and (not blink_hidden)
		var pulse := 1.0 + sin(_bob_time * 4.5) * 0.14
		chest_core.scale = Vector2.ONE * (0.28 * pulse)
		chest_core.modulate = Color(core_col.r * 1.15, core_col.g * 1.15, core_col.b * 1.15, 0.92)
		if _dash_timer > 0.0:
			chest_core.position = Vector2(4.0 * facing, 0.0)
		elif _land_timer > 0.0:
			chest_core.position = Vector2(0.0, 5.0)
		else:
			chest_core.position = Vector2(0.0, 2.0)

	if wall_slide_particles:
		wall_slide_particles.emitting = _is_wall_sliding and not is_dead
		wall_slide_particles.position = Vector2(-facing * 11.0, 0.0)
		wall_slide_particles.color = core_col

	if focus_particles:
		focus_particles.emitting = _focus_timer > 0.0 and not is_dead
		focus_particles.color = core_col

	# Wave Dash afterimages (35ms interval, max 4 layers)
	if _dash_timer > 0.0 and _dash_ghost_count < DASH_GHOST_MAX:
		_dash_ghost_timer -= delta
		if _dash_ghost_timer <= 0.0:
			_dash_ghost_timer = DASH_GHOST_INTERVAL
			_dash_ghost_count += 1
			_spawn_dash_ghost(core_col)


func _spawn_dash_ghost(tint: Color) -> void:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	var anim_name := animated_sprite.animation
	if not animated_sprite.sprite_frames.has_animation(anim_name):
		return
	var tex := animated_sprite.sprite_frames.get_frame_texture(anim_name, animated_sprite.frame)
	if tex == null:
		return
	var host := get_parent()
	if host == null:
		return
	var ghost := DASH_GHOST_SCENE.instantiate() as Sprite2D
	if ghost == null:
		return
	host.add_child(ghost)
	ghost.setup(animated_sprite.global_position, tex, animated_sprite.flip_h, tint, z_index - 1)


func _spawn_ripple_ring(world_pos: Vector2, start_scale: float, end_scale: float, duration: float, tint: Color) -> void:
	if _ripple_tex == null:
		return
	var host := get_parent()
	if host == null:
		return
	var ring := Sprite2D.new()
	ring.texture = _ripple_tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ring.material = mat
	ring.global_position = world_pos
	ring.scale = Vector2(start_scale, start_scale * 0.55)
	ring.modulate = Color(tint.r * 1.15, tint.g * 1.15, tint.b * 1.15, 0.90)
	ring.z_index = 18
	host.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(end_scale, end_scale * 0.55), duration).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, duration)
	tw.finished.connect(ring.queue_free)


func _spawn_slash_vfx() -> void:
	var host := get_parent()
	if host == null:
		return
	var palette: Dictionary = ChapterTheme.get_palette() if is_instance_valid(ChapterTheme) else {}
	var core_col: Color = palette.get("player_core", Color("9EF5F8"))
	var reach_mult := get_melee_reach_multiplier()
	var slash := SLASH_EFFECT_SCENE.instantiate() as Node2D
	if slash == null:
		return
	host.add_child(slash)
	slash.setup(global_position + _melee_dir * (34.0 * reach_mult), _melee_dir, reach_mult, core_col)
	_active_slash = slash


func _spawn_melee_impact(world_pos: Vector2) -> void:
	var palette: Dictionary = ChapterTheme.get_palette() if is_instance_valid(ChapterTheme) else {}
	var core_col: Color = palette.get("player_core", Color("9EF5F8"))
	if is_instance_valid(_active_slash) and _active_slash.has_method("spawn_impact_burst"):
		_active_slash.spawn_impact_burst(world_pos, core_col)
		return
	if _spark_tex == null or get_parent() == null:
		return
	var spark := Sprite2D.new()
	spark.texture = _spark_tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spark.material = mat
	spark.global_position = world_pos
	spark.scale = Vector2.ONE * 0.35
	spark.modulate = Color(core_col.r * 1.3, core_col.g * 1.3, core_col.b * 1.3, 1.0)
	spark.z_index = 22
	get_parent().add_child(spark)
	var tw := spark.create_tween()
	tw.tween_property(spark, "scale", Vector2.ONE * 1.1, 0.18).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(spark, "modulate:a", 0.0, 0.18)
	tw.finished.connect(spark.queue_free)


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
		_update_visuals(delta)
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
		_was_on_floor = is_on_floor()
		_update_visuals(delta)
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
				_spawn_ripple_ring(global_position + Vector2(0.0, 6.0), 0.25, 1.05, 0.28, Color("E8FFFF"))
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
		_dash_ghost_timer = 0.0
		_dash_ghost_count = 0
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

	# Detect landing transition for land animation + subtle ripple
	var now_on_floor := is_on_floor()
	if not _was_on_floor and now_on_floor:
		_land_timer = LAND_ANIM_DURATION
		_spawn_ripple_ring(global_position + Vector2(0.0, 18.0), 0.16, 0.52, 0.18, Color(0.75, 0.96, 0.98, 0.70))
	_was_on_floor = now_on_floor

	_update_visuals(delta)
	queue_redraw()


func try_air_leap() -> bool:
	if not bool(GameState.abilities.get("air_leap", false)) or _air_leaps_left <= 0:
		return false
	_air_leaps_left -= 1
	velocity.y = AIR_LEAP_VELOCITY
	_jump_buffer_timer = 0.0
	_is_pogo_bounce = false
	_air_leap_vfx_timer = 0.28
	_spawn_ripple_ring(global_position + Vector2(0.0, 18.0), 0.20, 0.85, 0.24, Color("8CC8F5"))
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
			_spawn_slash_vfx()
	elif _melee_active_timer > 0.0:
		_melee_active_timer = maxf(0.0, _melee_active_timer - delta)
	_shoot_cd_timer = maxf(0.0, _shoot_cd_timer - delta)
	_shoot_anim_timer = maxf(0.0, _shoot_anim_timer - delta)
	_echo_shot_timer = maxf(0.0, _echo_shot_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_hurt_anim_timer = maxf(0.0, _hurt_anim_timer - delta)
	_land_timer = maxf(0.0, _land_timer - delta)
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
	_spawn_ripple_ring(global_position + Vector2(0.0, 22.0), 0.22, 0.92, 0.22, Color("9EF5F8"))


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
			var hit_pos: Vector2 = (global_position + body.global_position) * 0.5 if body is Node2D else melee_area.global_position
			_spawn_melee_impact(hit_pos)
			if is_pogo:
				_apply_pogo_rebound()
				HitFeel.trigger_shake(3.0, 0.09, Vector2(0.0, -3.5))
			else:
				velocity.x -= _melee_dir.x * 110.0
				HitFeel.trigger_shake(2.5, 0.06, -_melee_dir * 2.5)
				HitFeel.trigger_hitstop(MELEE_HITSTOP_MS, 90)
		elif _melee_dir == Vector2.DOWN and body.is_in_group("pogoable"):
			_melee_hit_targets.append(body)
			_spawn_melee_impact(melee_area.global_position)
			_apply_pogo_rebound()
			HitFeel.trigger_shake(2.0, 0.06, Vector2(0.0, -2.5))
			HitFeel.trigger_hitstop(POGO_HITSTOP_MS, 80)


func _fire_light_shot() -> Area2D:
	_shoot_cd_timer = SHOOT_COOLDOWN
	_shoot_anim_timer = SHOOT_ANIM_DURATION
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
		true,
		4.0,
		is_echo_boosted
	)
	HitFeel.trigger_shake(0.8, 0.035, -dir * 1.5)
	return bullet


func _spawn_death_core_particles() -> void:
	var host := get_parent()
	if host == null:
		return
	var p := CPUParticles2D.new()
	p.name = "DeathCoreParticles"
	p.global_position = global_position + Vector2(0.0, 2.0)
	p.z_index = 20
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 24
	p.lifetime = 1.15
	p.direction = Vector2(0.0, -1.0)
	p.spread = 48.0
	p.gravity = Vector2(0.0, -140.0)
	p.initial_velocity_min = 35.0
	p.initial_velocity_max = 120.0
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.28
	p.color = Color(0.92, 0.98, 1.0, 0.92)
	var soft_tex := load("res://assets/vfx/soft_particle.png") as Texture2D
	if soft_tex:
		p.texture = soft_tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.emitting = true
	host.add_child(p)
	p.finished.connect(p.queue_free)


func apply_player_damage(amount: int) -> bool:
	# Wave Dash grants full bullet invulnerability!
	if is_dead or _invuln_timer > 0.0 or _dash_timer > 0.0:
		return false
	_invuln_timer = get_invuln_duration()
	_hit_flash_timer = 0.12
	_hurt_anim_timer = HURT_ANIM_DURATION
	_focus_timer = 0.0
	var died := GameState.take_damage(amount)
	if died:
		is_dead = true
		velocity = Vector2.ZERO
		HitFeel.trigger_player_death()
		HitFeel.trigger_slowmo(0.25, 900)
		_spawn_death_core_particles()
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
	# Body is rendered by AnimatedSprite2D + ChestCore; _draw() only renders lightweight combat/ability cues.
	if is_dead:
		# 4 chest-core fracture crack lines on death
		var core := Vector2(0.0, 2.0)
		var cracks: Array[Vector2] = [
			Vector2(-18.0, -14.0),
			Vector2(17.0, -16.0),
			Vector2(-15.0, 15.0),
			Vector2(19.0, 12.0),
		]
		for tip in cracks:
			draw_line(core, core + tip, Color(0.95, 0.99, 1.0, 0.85), 1.8, true)
		draw_circle(core, 4.5, Color(1.0, 1.0, 1.0, 0.90))
		return

	# Echo Shot ready halo
	if _echo_shot_timer > 0.0:
		draw_arc(Vector2(0, -2), 20.0, 0.0, TAU, 20, Color(0.96, 0.92, 0.65, 0.55), 1.6, true)

	# Pulse Echo wall-jump echo arc
	if _wall_jump_vfx_timer > 0.0:
		var wp := 1.0 - (_wall_jump_vfx_timer / 0.26)
		var wr := lerpf(12.0, 48.0, wp)
		var base_a := 0.0 if _wall_jump_vfx_dir > 0.0 else PI
		draw_arc(Vector2(-_wall_jump_vfx_dir * 12.0, 0), wr, base_a - 1.2, base_a + 1.2, 18, Color(0.612, 0.969, 1.0, 0.88 * (1.0 - wp)), 2.2, true)

	# Focus Heal progress ring
	if _focus_timer > 0.0:
		var p := _focus_timer / maxf(0.05, get_focus_duration())
		draw_arc(Vector2(0, -2), 26.0 * (1.2 - p * 0.4), 0.0, TAU * p, 24, Color(0.910, 1.0, 1.0, 0.85), 2.5, true)

	# Melee 30ms startup anticipation glint
	if _melee_startup_timer > 0.0:
		var reach_mult := get_melee_reach_multiplier()
		var glint_pos := _melee_dir * (20.0 * reach_mult)
		draw_circle(glint_pos, 6.0, Color(0.75, 0.98, 1.0, 0.65))
		draw_circle(glint_pos, 2.5, Color(1.0, 1.0, 1.0, 0.95))

	# Muzzle flash
	if _muzzle_flash_timer > 0.0:
		draw_circle(Vector2(facing * 20.0, -4.0), 8.0, Color(0.75, 0.98, 1.0, 0.85))
