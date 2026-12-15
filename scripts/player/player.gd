extends CharacterBody2D

## Hollow Knight-inspired Silhouette Protagonist Controller.
## Crisp acceleration, variable jump, coyote time, jump buffer, 4-way melee + pogo,
## invulnerable Wave Dash, ranged light shot (hybrid), Focus Heal, and all 6 Charms.

signal player_died
signal bench_interact_requested(room_id: String)
signal whale_sonar_cast(origin: Vector2, radius: float)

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
const GLIDE_MAX_FALL_SPEED := 75.0   # Jellyfish Glide max descent speed (Phase 5-2b)

# Wave Dash / Tide Dash (invulnerable through enemy bullets)
const DASH_SPEED := 1200.0           # 180px over 0.15s
const DASH_DURATION := 0.15
const DASH_COOLDOWN := 0.45

# Hollow Knight 4-Button Combat (Phase 5-2b)
const CHARGE_HOLD_DURATION := 0.65
const CHARGE_DAMAGE_MULT := 1.8
const CHARGE_REACH_MULT := 1.35
const RESONANCE_HOLD_THRESHOLD := 0.22
const ABYSSAL_DIVE_SPEED := 780.0
const ABYSSAL_DIVE_INVULN := 0.25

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
const RESONANCE_TEAL_LIGHT := Color(0.55, 0.95, 0.89, 1.0)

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
const MELEE_COMBO_WINDOW := 0.75
const FEET_PIVOT_DIST := 26.0
const CORNER_CORRECTION_PX := 6      # 상승 중 머리 모서리가 걸렸을 때 옆으로 비켜 줄 최대 거리
const CHARGE_HITSTOP_MS := 55

signal rare_idle_triggered()
signal resonance_spell_cast(spell_id: String)
## 공명 조율(패링) 성공. 보스가 듣고 "고개 갸웃"·"졸기" 같은 연기를 합니다. (7-3 B-2)
signal parry_succeeded(bullet_pos: Vector2)
## 헛침: 받아칠 때를 놓쳐 음표가 깨짐 (0.35초 받아치기 불가)
signal parry_broken()

# ── 공명 조율 (패링, 7-3 B-2) — 무기 5종 공통, 근접 X로만 받아침 (공명 C/K 버튼과 연결하지 않음) ──
const PARRY_WINDOW := 0.15            # X를 누른 순간부터 받아칠 수 있는 시간
const PARRY_REACH := 72.0             # 벤 방향으로 이 거리 안의 음표탄만
const PARRY_LOCKOUT := 0.35           # 헛쳤을 때 받아치기 불가 시간
const PARRY_ENERGY := 20.0            # 성공 시 여력
const PARRY_INVULN := 0.25            # 성공 시 무적
const PARRY_HITSTOP_MS := 60          # 성공 시 멈춤 0.06초
const PARRY_STRINGS_RANGE := 320.0    # 음표탄이 이 거리 안에 있을 때만 "물의 줄"이 보임
const PARRY_ORIGIN := Vector2(0.0, -3.0)   # 몸 판정 가운데 (Player.tscn CollisionShape2D 위치)

const SLASH_EFFECT_SCENE := preload("res://scenes/vfx/SlashEffect.tscn")
const DASH_GHOST_SCENE := preload("res://scenes/vfx/DashGhost.tscn")

# Phase 7-1: 2D 잉크·셀 주인공 시트 (셀 192x192, 발바닥은 셀 위에서 176px, 원본은 모두 오른쪽을 봄)
const USE_INKCEL_VISUALS := true
const INKCEL_IDLE := "res://assets/inkcel/player/player_idle_4f.png"
const INKCEL_RUN := "res://assets/inkcel/player/player_run_6f.png"
const INKCEL_JUMP_FALL := "res://assets/inkcel/player/player_jump_fall_6f.png"
const INKCEL_ATTACK := "res://assets/inkcel/player/player_attack_side_5f.png"
const INKCEL_ATTACK_VFX := "res://assets/inkcel/player/player_attack_vfx_5f.png"
const INKCEL_HURT := "res://assets/inkcel/player/player_hurt_4f.png"
const INKCEL_CELL := Vector2(192.0, 192.0)
const INKCEL_FEET_Y := 176.0
const INKCEL_SLASH_OFFSET := Vector2(48.0, -20.0)   # 옆 공격 참격 위치 (보이는 위치만, 판정과 무관)
const INKCEL_STRIKE_FRAME := 2                      # 공격 시트에서 칼을 끝까지 뻗는 프레임
const INKCEL_CUE_CENTER := Vector2(0.0, -38.0)      # 키 112px 몸의 한가운데
const INKCEL_CUE_SCALE := 2.0                       # 몸에 두르는 원형 신호가 큰 몸에 가려지지 않게 키우는 배율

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
var _melee_combo_step: int = 0
var _melee_combo_window_timer: float = 0.0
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
var _dagger_followup_timer: float = 0.0
var _footstep_timer: float = 0.0
var _bob_time: float = 0.0
var _near_bench: bool = false
var _bench_room_id: String = ""
var _current_anim: String = "idle"
var _prev_idle_frame: int = 0
var _idle_variant: int = 0
var _idle_variant_timer: float = 0.0
var rare_idle_count: int = 0
var last_idle_variant_key: String = "idle_breathe"
var _ripple_tex: Texture2D = null
var _spark_tex: Texture2D = null
var _lantern_sheet_tex: Texture2D = null
var _weapon_sheet_tex: Texture2D = null

var _use_inkcel: bool = false
var _inkcel_ground_y: float = 18.0
var _inkcel_attack_playing: bool = false

var _lantern_aura: Node2D = null
var _juice: AnimationJuice = AnimationJuice.new()
var _run_lean: float = 0.0
var _melee_is_charged: bool = false
var _is_gliding: bool = false
var _melee_charge_timer: float = 0.0
var _charge_ready: bool = false
var _resonance_holding: bool = false
var _resonance_hold_timer: float = 0.0
var _is_diving_slam: bool = false
var _geyser_vfx_timer: float = 0.0
var _sonar_cd_timer: float = 0.0
var _sonar_vfx_timer: float = 0.0
var last_cast_spell: String = ""
var parry_success_count: int = 0
var _parry_window: float = 0.0
var _parry_lockout: float = 0.0
var _parry_dir: Vector2 = Vector2.RIGHT
var _parry_touched: Array = []          # 창 안에서 고리가 닫히기 전에 벤 음표들 (창이 끝나면 깨짐)
var _parry_strings: ParryStrings = null
var _invuln_no_blink: bool = false      # 패링 성공 무적은 "맞은 것"이 아니므로 깜빡이지 않음
var _boss_push_timer: float = 0.0       # 보스 몸에 밀려나는 남은 시간 (7-3 A-4)
var _boss_push_vx: float = 0.0

@onready var melee_area: Area2D = $MeleeArea
@onready var melee_shape: CollisionShape2D = $MeleeArea/CollisionShape2D
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var mirror_sprite: Sprite2D = $MirrorSprite
@onready var cloak_sprite: Sprite2D = $CloakSprite
@onready var lantern_sprite: Sprite2D = $LanternSprite
@onready var weapon_sprite: Sprite2D = $WeaponSprite
@onready var chest_core: Sprite2D = $ChestCore
@onready var wall_slide_particles: CPUParticles2D = $WallSlideParticles
@onready var focus_particles: CPUParticles2D = $FocusParticles


func _ready() -> void:
	if melee_shape and melee_shape.shape:
		melee_shape.shape = melee_shape.shape.duplicate()
	if not GameState.charm_changed.is_connected(_on_charm_changed):
		GameState.charm_changed.connect(_on_charm_changed)
	if not GameState.equipment_changed.is_connected(_on_equipment_changed):
		GameState.equipment_changed.connect(_on_equipment_changed)
	_apply_melee_reach()
	_setup_visuals()
	_parry_strings = ParryStrings.new()
	_parry_strings.name = "ParryStrings"
	add_child(_parry_strings)


func _exit_tree() -> void:
	if is_instance_valid(GameState):
		if GameState.charm_changed.is_connected(_on_charm_changed):
			GameState.charm_changed.disconnect(_on_charm_changed)
		if GameState.equipment_changed.is_connected(_on_equipment_changed):
			GameState.equipment_changed.disconnect(_on_equipment_changed)


func _notification(what: int) -> void:
	# 메뉴가 열린 사이 C/K를 뗐다면, 메뉴를 닫을 때 주문·회복이 멋대로 나가지 않게 입력을 지웁니다.
	if what == NOTIFICATION_UNPAUSED and _resonance_holding and not Input.is_action_pressed("shoot"):
		_cancel_focus(true)


func _setup_visuals() -> void:
	_ripple_tex = load("res://assets/vfx/ripple_ring.png") as Texture2D
	_spark_tex = load("res://assets/vfx/impact_spark.png") as Texture2D
	_lantern_sheet_tex = load("res://assets/sprites/player_gothic/lantern_layers.png") as Texture2D
	_weapon_sheet_tex = load("res://assets/sprites/player_gothic/weapons_sheet.png") as Texture2D
	var soft_tex := load("res://assets/vfx/soft_particle.png") as Texture2D

	if chest_core:
		if soft_tex:
			chest_core.texture = soft_tex
		chest_core.visible = false
		chest_core.self_modulate.a = 0.0

	if lantern_sprite:
		lantern_sprite.visible = false

	if get_node_or_null("LanternDitherAura") == null:
		var aura := Node2D.new()
		aura.name = "LanternDitherAura"
		aura.z_index = 4
		aura.visible = false
		aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		aura.draw.connect(_draw_lantern_dither_aura.bind(aura))
		add_child(aura)
		_lantern_aura = aura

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

	_use_inkcel = USE_INKCEL_VISUALS and animated_sprite != null and _has_inkcel_sheets()
	if _use_inkcel:
		_setup_inkcel_visuals()
	elif animated_sprite:
		animated_sprite.sprite_frames = _build_sprite_frames()
		animated_sprite.play("idle")
		_current_anim = "idle"
		# Legacy silhouette stays synced for state queries; Paperdoll renders on top
		animated_sprite.self_modulate.a = 0.0

	_apply_equipment_visuals()


## 시트 6장이 모두 있을 때만 2D 잉크·셀 모드를 켭니다. 하나라도 없으면 예전 픽셀 모습으로 돌아갑니다.
func _has_inkcel_sheets() -> bool:
	for path in [INKCEL_IDLE, INKCEL_RUN, INKCEL_JUMP_FALL, INKCEL_ATTACK, INKCEL_ATTACK_VFX, INKCEL_HURT]:
		if not ResourceLoader.exists(path):
			return false
	return true


func _setup_inkcel_visuals() -> void:
	# 땅에 닿는 높이는 숫자를 외워 쓰지 않고 실제 충돌 상자의 아랫변에서 읽습니다. (현재 -3 + 42/2 = +18)
	var body := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body and body.shape is RectangleShape2D:
		_inkcel_ground_y = body.position.y + (body.shape as RectangleShape2D).size.y * 0.5
	animated_sprite.sprite_frames = _build_inkcel_sprite_frames()
	animated_sprite.centered = true
	animated_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	animated_sprite.self_modulate.a = 1.0
	animated_sprite.visible = true
	# 예전에 몸을 그리던 CloakSprite와 같은 층에 그립니다.
	animated_sprite.z_index = cloak_sprite.z_index if cloak_sprite else 5
	_place_inkcel_sprite(Vector2.ONE, 0.0, 0.0)
	animated_sprite.play("idle")
	_current_anim = "idle"
	_hide_pixel_layers()


## 노드는 지우지 않고 숨기기만 합니다. (장비 교체 코드와 테스트가 계속 참조함)
func _hide_pixel_layers() -> void:
	for layer in [cloak_sprite, lantern_sprite, weapon_sprite, chest_core, mirror_sprite]:
		if layer:
			layer.visible = false


## 늘어나거나 기울어도 발바닥이 늘 땅 높이에 붙어 있도록 스프라이트 위치를 거꾸로 계산합니다.
func _place_inkcel_sprite(body_scale: Vector2, rot: float, recoil_x: float) -> void:
	var feet_from_center := (INKCEL_FEET_Y - INKCEL_CELL.y * 0.5) * body_scale.y
	animated_sprite.scale = body_scale
	animated_sprite.rotation = rot
	animated_sprite.position = Vector2(recoil_x, _inkcel_ground_y) - Vector2(0.0, feet_from_center).rotated(rot)


func _build_inkcel_sprite_frames() -> SpriteFrames:
	var specs: Array[Dictionary] = [
		{"names": ["idle"], "path": INKCEL_IDLE, "frames": [0, 1, 2, 3], "fps": 6.0, "loop": true},
		{"names": ["run"], "path": INKCEL_RUN, "frames": [0, 1, 2, 3, 4, 5], "fps": 11.0, "loop": true},
		{"names": ["jump", "jump_rise"], "path": INKCEL_JUMP_FALL, "frames": [0, 1, 2], "fps": 10.0, "loop": false},
		{"names": ["fall"], "path": INKCEL_JUMP_FALL, "frames": [3, 4], "fps": 10.0, "loop": false},
		{"names": ["land"], "path": INKCEL_JUMP_FALL, "frames": [5], "fps": 12.0, "loop": false},
		{"names": ["attack", "melee_side", "melee_up", "melee_down"], "path": INKCEL_ATTACK, "frames": [0, 1, 2, 3, 4], "fps": 18.0, "loop": false},
		{"names": ["hurt"], "path": INKCEL_HURT, "frames": [0, 1, 2, 3], "fps": 10.0, "loop": false},
		# 아래는 전용 시트(MVP 2차)가 나올 때까지 쓰는 임시 연결입니다.
		{"names": ["dash"], "path": INKCEL_RUN, "frames": [2, 3], "fps": 16.0, "loop": false},
		{"names": ["death"], "path": INKCEL_HURT, "frames": [3], "fps": 8.0, "loop": false},
		{"names": ["shoot"], "path": INKCEL_ATTACK, "frames": [0, 1], "fps": 18.0, "loop": false},
		{"names": ["focus", "focus_heal"], "path": INKCEL_IDLE, "frames": [0, 1, 2, 3], "fps": 6.0, "loop": true},
		{"names": ["wall_slide"], "path": INKCEL_JUMP_FALL, "frames": [3], "fps": 8.0, "loop": true},
	]
	var sf := SpriteFrames.new()
	for spec in specs:
		var sheet := load(str(spec["path"])) as Texture2D
		for anim_name: String in spec["names"]:
			sf.add_animation(anim_name)
			sf.set_animation_speed(anim_name, float(spec["fps"]))
			sf.set_animation_loop(anim_name, bool(spec["loop"]))
			for col: int in spec["frames"]:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(Vector2(float(col) * INKCEL_CELL.x, 0.0), INKCEL_CELL)
				sf.add_frame(anim_name, atlas)
	sf.remove_animation("default")
	return sf


## 지금 상태에 맞는 그림을 재생합니다. 공격 상태(약 0.12초)가 5프레임 재생보다 짧으므로,
## 판정이 끝난 뒤에도 칼을 거두는 그림은 끝까지 보여 줍니다. 조작·판정 시간에는 영향이 없습니다.
func _play_inkcel_anim(state_changed: bool) -> void:
	if _current_anim.begins_with("melee_"):
		_inkcel_attack_playing = true
		if animated_sprite.animation != _current_anim:
			animated_sprite.play(_current_anim)
		if _melee_startup_timer > 0.0:
			# 준비 동작: 무기마다 다른 준비 시간에 맞춰 0번 → 1번 프레임
			var windup_frame := 0 if _melee_startup_timer > get_melee_startup() * 0.5 else 1
			animated_sprite.play(_current_anim)
			animated_sprite.set_frame_and_progress(windup_frame, 0.0)
		elif animated_sprite.frame < INKCEL_STRIKE_FRAME:
			# 판정이 켜지는 순간 칼을 뻗는 그림이 나오게 맞춥니다.
			animated_sprite.set_frame_and_progress(INKCEL_STRIKE_FRAME, 0.0)
		return
	if _inkcel_attack_playing:
		if animated_sprite.is_playing() and _current_anim in ["idle", "run", "jump_rise", "fall", "land"]:
			return
		_inkcel_attack_playing = false
		state_changed = true
	if state_changed:
		animated_sprite.play(_current_anim)
		animated_sprite.set_frame_and_progress(0, 0.0)


func _draw_lantern_dither_aura(_aura: Node2D) -> void:
	# Phase 5-1b: Left-hand lantern & its aura removed for clean hero silhouette
	return


func _apply_equipment_visuals() -> void:
	var cloak_def := WeaponData.get_cloak(GameState.equipped_cloak)
	var weapon_def := WeaponData.get_weapon(GameState.equipped_weapon)

	if cloak_sprite:
		var ctex := load(str(cloak_def["sheet"])) as Texture2D
		if ctex:
			cloak_sprite.texture = ctex
			cloak_sprite.region_enabled = true
			if mirror_sprite:
				mirror_sprite.texture = ctex
				mirror_sprite.region_enabled = true
	if lantern_sprite:
		if _lantern_sheet_tex:
			lantern_sprite.texture = _lantern_sheet_tex
		lantern_sprite.visible = false
	if weapon_sprite and _weapon_sheet_tex:
		weapon_sprite.texture = _weapon_sheet_tex
		weapon_sprite.region_enabled = true
		var wrow := int(weapon_def["sheet_row"])
		weapon_sprite.region_rect = Rect2(0, wrow * 64, 64, 64)


func _on_equipment_changed(_slot_type: String, _item_id: String) -> void:
	_apply_equipment_visuals()
	_apply_melee_reach()


func _play_sfx(sfx_id: String, jitter: float = 0.05, vol_db: float = 0.0, pitch_override: float = -1.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", sfx_id, jitter, vol_db, pitch_override)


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


func get_animation_juice() -> AnimationJuice:
	return _juice


func is_gliding() -> bool:
	return _is_gliding


func is_charge_ready() -> bool:
	return _charge_ready


func try_mid_combat_weapon_swap(slot_index: int) -> bool:
	# Silksong rule (Phase 5-2b): mid-combat 1~5 / Q~E hot-swap is strictly locked outside benches.
	if not GameState.is_at_bench:
		return false
	if slot_index >= 0 and slot_index < WeaponData.WEAPON_ORDER.size():
		return GameState.equip_weapon(WeaponData.WEAPON_ORDER[slot_index])
	return false


func trigger_charged_strike(forced_dir: Vector2 = Vector2.ZERO) -> void:
	_melee_cd_timer = 0.0
	_charge_ready = false
	_melee_charge_timer = 0.0
	_start_melee(forced_dir, true)
	HitFeel.trigger_shake(4.0, 0.12, Vector2(float(facing) * 3.0, 0.0))


func cast_resonance_spell(dir_override: Vector2 = Vector2.ZERO) -> String:
	if not GameState.consume_energy(FOCUS_ENERGY_COST):
		return ""
	var chosen_dir := dir_override
	if chosen_dir == Vector2.ZERO:
		if Input.is_action_pressed("move_up"):
			chosen_dir = Vector2.UP
		elif not is_on_floor() and Input.is_action_pressed("move_down"):
			chosen_dir = Vector2.DOWN
		else:
			chosen_dir = Vector2(float(facing), 0.0)

	var spell_id := "tide_wave"
	if chosen_dir == Vector2.UP:
		spell_id = "whale_geyser"
		_cast_whale_geyser()
	elif chosen_dir == Vector2.DOWN:
		spell_id = "abyssal_dive"
		_cast_abyssal_dive()
	else:
		spell_id = "tide_wave"
		_cast_tide_wave()

	last_cast_spell = spell_id
	resonance_spell_cast.emit(spell_id)
	return spell_id


func _cast_tide_wave() -> void:
	_shoot_cd_timer = SHOOT_COOLDOWN
	_shoot_anim_timer = SHOOT_ANIM_DURATION
	_muzzle_flash_timer = 0.08
	var dir := Vector2(float(facing), 0.0)
	_juice.trigger_squash(1.16, 0.88, 14.0)
	BulletPool.spawn(
		global_position + dir * 24.0 + Vector2(0.0, -4.0),
		dir * 760.0,
		28.0,
		9.0,
		Color("54E8D0"),
		true,
		4.0,
		true
	)
	_spawn_ripple_ring(global_position + dir * 18.0, 0.20, 0.85, 0.22, Color("54E8D0"))
	_play_sfx("lantern_shot", 0.04, 1.0)
	HitFeel.trigger_shake(2.5, 0.08, -dir * 3.0)


func _cast_whale_geyser() -> void:
	_shoot_anim_timer = 0.22
	_geyser_vfx_timer = 0.28
	_juice.trigger_squash(0.84, 1.22, 14.0)
	_spawn_ripple_ring(global_position + Vector2(0.0, -32.0), 0.26, 1.35, 0.28, Color("54E8D0"))
	_spawn_ripple_ring(global_position + Vector2(0.0, -96.0), 0.22, 1.15, 0.28, Color("F4FCFD"))
	for i in range(3):
		var sx := (float(i) - 1.0) * 14.0
		BulletPool.spawn(global_position + Vector2(sx, -16.0), Vector2(0.0, -680.0), 14.0, 7.5, Color("54E8D0"), true, 0.45, true)
	var host := get_parent()
	if host:
		for child in host.get_children():
			if child == self or not (child is Node2D):
				continue
			if child.has_method("apply_damage"):
				var delta_p: Vector2 = (child as Node2D).global_position - global_position
				if absf(delta_p.x) <= 52.0 and delta_p.y <= 16.0 and delta_p.y >= -190.0:
					child.apply_damage(34.0, true)
	_play_sfx("focus_complete", 0.03, 1.0, 1.18)
	HitFeel.trigger_shake(3.5, 0.12, Vector2(0.0, -3.5))


func _cast_abyssal_dive() -> void:
	_invuln_timer = maxf(_invuln_timer, ABYSSAL_DIVE_INVULN)
	_is_diving_slam = true
	_is_gliding = false
	velocity = Vector2(0.0, ABYSSAL_DIVE_SPEED)
	_juice.trigger_squash(0.82, 1.24, 14.0)
	_play_sfx("dash_wave", 0.04, 1.0, 0.78)
	if is_on_floor():
		_trigger_abyssal_dive_impact()


func _trigger_abyssal_dive_impact() -> void:
	_is_diving_slam = false
	_juice.trigger_squash(1.26, 0.76, 14.0)
	_spawn_water_land_splash(global_position + Vector2(0.0, 18.0))
	_spawn_ripple_ring(global_position + Vector2(0.0, 14.0), 0.35, 1.95, 0.30, Color("54E8D0"))
	BulletPool.spawn(global_position + Vector2(-20.0, 6.0), Vector2(-520.0, 0.0), 22.0, 8.5, Color("54E8D0"), true, 0.55, true)
	BulletPool.spawn(global_position + Vector2(20.0, 6.0), Vector2(520.0, 0.0), 22.0, 8.5, Color("54E8D0"), true, 0.55, true)
	var host := get_parent()
	if host:
		for child in host.get_children():
			if child == self or not (child is Node2D):
				continue
			if child.has_method("apply_damage") and (child as Node2D).global_position.distance_to(global_position) <= 132.0:
				child.apply_damage(42.0, true)
	_play_sfx("wpn_hammer_slam", 0.04, 1.0)
	HitFeel.trigger_shake(5.5, 0.16, Vector2(0.0, 5.0))


func get_hand_r_slash_offset(dir: Vector2, reach_mult: float) -> Vector2:
	if dir == Vector2.UP:
		return Vector2(0.0, -34.0 * reach_mult - 6.0)
	if dir == Vector2.DOWN:
		return Vector2(0.0, 30.0 * reach_mult)
	# Align horizontal slash VFX to Hand_R weapon center height (fixes airborne jump-attack waist offset)
	var base_y := weapon_sprite.position.y if weapon_sprite else -8.0
	var hand_rel_y := 2.0 if not is_on_floor() else 4.0
	if weapon_sprite and weapon_sprite.flip_v:
		hand_rel_y = -2.0
	var weapon_center_y := base_y + hand_rel_y * _juice.current_scale.y
	return Vector2(dir.x * (30.0 * reach_mult), roundf(weapon_center_y))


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


func _get_gothic_cloak_row(anim_state: String) -> int:
	# 4-1.7 sheet spec: 0:idle(4), 1:run(6), 2:jump(3), 3:fall(3), 4:dash(4),
	# 5:wall_slide(3), 6:attack(4), 7:focus(4), 8:hurt(3), 9:death(5)
	match anim_state:
		"idle", "land": return 0
		"run": return 1
		"jump_rise": return 2
		"fall": return 3
		"dash": return 4
		"wall_slide": return 5
		"melee_side", "melee_up", "melee_down", "shoot": return 6
		"focus_heal": return 7
		"hurt": return 8
		"death": return 9
		_: return 0


func _get_gothic_cloak_frame_count(row: int) -> int:
	match row:
		0, 4, 6, 7: return 4
		1: return 6
		9: return 5
		_: return 3


func _update_visuals(delta: float) -> void:
	var target_anim := _resolve_anim_state()
	var blink_hidden := _invuln_timer > 0.0 and not _invuln_no_blink and int(_invuln_timer * 20.0) % 2 == 0 and not is_dead
	var sprite_mod := Color(0.55, 0.72, 0.80, 0.45) if is_dead else (Color(2.4, 2.4, 2.4, 1.0) if _hit_flash_timer > 0.0 else Color.WHITE)

	if animated_sprite:
		animated_sprite.flip_h = (facing == -1)
		var state_changed := target_anim != _current_anim
		if state_changed:
			_current_anim = target_anim
			_prev_idle_frame = 0
			if target_anim != "idle":
				_idle_variant = 0
				_idle_variant_timer = 0.0
			if not _use_inkcel and animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(_current_anim):
				animated_sprite.play(_current_anim)
		elif _current_anim == "idle" and animated_sprite.is_playing() and not _inkcel_attack_playing:
			var cur_idle_frame := animated_sprite.frame
			if cur_idle_frame < _prev_idle_frame:
				trigger_idle_loop_transition()
			_prev_idle_frame = cur_idle_frame
		if _use_inkcel:
			_play_inkcel_anim(state_changed)
		animated_sprite.visible = not blink_hidden
		animated_sprite.modulate = sprite_mod

	var target_lean := 0.0
	if is_on_floor() and absf(velocity.x) > 10.0 and _dash_timer <= 0.0 and _melee_startup_timer <= 0.0 and _melee_active_timer <= 0.0 and not is_dead and not input_locked:
		target_lean = clampf(velocity.x / MOVE_SPEED, -1.0, 1.0) * deg_to_rad(6.0)
	if target_lean == 0.0:
		if absf(_run_lean) < 0.003 or absf(velocity.x) <= 10.0:
			_run_lean = 0.0
		else:
			_run_lean = lerpf(_run_lean, 0.0, 1.0 - exp(-22.0 * delta))
			if absf(_run_lean) < 0.003:
				_run_lean = 0.0
	else:
		_run_lean = lerpf(_run_lean, target_lean, 1.0 - exp(-18.0 * delta))

	var final_scale := _juice.current_scale
	var final_rot := _juice.current_rot + _run_lean
	if absf(final_rot) < 0.003:
		final_rot = 0.0
	var recoil_x := _juice.get_recoil_px()
	var pivot_dx := (sin(final_rot) * FEET_PIVOT_DIST if final_rot != 0.0 else 0.0) + recoil_x
	var pivot_dy := FEET_PIVOT_DIST * (1.0 - final_scale.y)

	if _use_inkcel:
		_place_inkcel_sprite(final_scale, final_rot, recoil_x)
		if _current_anim == "idle" and _idle_variant == 3 and _hit_flash_timer <= 0.0:
			animated_sprite.modulate = Color(0.90, 1.06, 1.08, 1.0)

	var cloak_row := _get_gothic_cloak_row(_current_anim)
	var max_cols := _get_gothic_cloak_frame_count(cloak_row)
	var anim_col := (animated_sprite.frame % max_cols) if animated_sprite else 0
	var cloak_region := Rect2(anim_col * 64, cloak_row * 64, 64, 64)
	if cloak_sprite:
		cloak_sprite.visible = not blink_hidden
		cloak_sprite.flip_h = (facing == -1)
		var cloak_y := -8.0
		if _current_anim == "idle":
			if _idle_variant == 1:
				cloak_y = -9.0
			elif _idle_variant == 2:
				cloak_y = -7.0
		cloak_sprite.scale = final_scale
		cloak_sprite.rotation = final_rot
		cloak_sprite.position = Vector2(pivot_dx, cloak_y + pivot_dy)
		var idle_tint := Color(0.90, 1.06, 1.08, 1.0) if (_current_anim == "idle" and _idle_variant == 3 and _hit_flash_timer <= 0.0 and not is_dead) else sprite_mod
		cloak_sprite.modulate = idle_tint
		cloak_sprite.region_rect = cloak_region

	if mirror_sprite:
		var floor_y := 585.0
		if get_parent() and get_parent().has_method("_get_floor_y"):
			floor_y = float(get_parent().call("_get_floor_y"))
		var height_above := clampf(floor_y - (global_position.y + 18.0), 0.0, 140.0)
		var fade := clampf(1.0 - height_above / 120.0, 0.0, 1.0)
		mirror_sprite.visible = (not blink_hidden) and (not is_dead) and fade > 0.02
		mirror_sprite.flip_h = (facing == -1)
		mirror_sprite.region_rect = cloak_region
		mirror_sprite.z_as_relative = false
		mirror_sprite.z_index = -2
		var wave_x: float = roundf(sin(_bob_time * 4.5) * 1.0)
		mirror_sprite.position = Vector2(wave_x + recoil_x, (floor_y - global_position.y) + 22.0 + height_above * 0.35)
		mirror_sprite.scale = Vector2(final_scale.x, -0.65 * final_scale.y)
		mirror_sprite.rotation = -final_rot
		mirror_sprite.modulate = Color(0.62, 0.80, 0.84, 0.34 * fade)

	if lantern_sprite:
		lantern_sprite.visible = false

	var weapon_def := WeaponData.get_weapon(GameState.equipped_weapon)
	if weapon_sprite:
		weapon_sprite.visible = not blink_hidden and not is_dead
		weapon_sprite.flip_h = (facing == -1)
		var is_side_swing := (_melee_active_timer > 0.0 or _melee_startup_timer > 0.0) and _melee_dir.y == 0.0
		weapon_sprite.flip_v = is_side_swing and (_melee_combo_step == 1)
		var w_base_y := -10.0 if (is_side_swing and _melee_combo_step == 1) else (-10.0 if (not is_on_floor() and _melee_active_timer > 0.0) else -8.0)
		weapon_sprite.scale = final_scale
		weapon_sprite.rotation = final_rot
		weapon_sprite.position = Vector2(pivot_dx, w_base_y + pivot_dy)
		weapon_sprite.modulate = sprite_mod
		var wcol := 2 if _melee_active_timer > 0.0 else (1 if _melee_startup_timer > 0.0 else (3 if _melee_cd_timer > 0.14 else 0))
		weapon_sprite.region_rect = Rect2(wcol * 64, int(weapon_def["sheet_row"]) * 64, 64, 64)

	if chest_core:
		chest_core.visible = false

	if _use_inkcel:
		_hide_pixel_layers()

	if _lantern_aura:
		_lantern_aura.visible = false

	if wall_slide_particles:
		wall_slide_particles.emitting = _is_wall_sliding and not is_dead
		wall_slide_particles.position = Vector2(-facing * 11.0, 0.0)
		wall_slide_particles.color = RESONANCE_TEAL_LIGHT

	if focus_particles:
		focus_particles.emitting = _focus_timer > 0.0 and not is_dead
		focus_particles.color = RESONANCE_TEAL_LIGHT

	# Wave Dash afterimages (35ms interval, max 4 layers)
	if _dash_timer > 0.0 and _dash_ghost_count < DASH_GHOST_MAX:
		_dash_ghost_timer -= delta
		if _dash_ghost_timer <= 0.0:
			_dash_ghost_timer = DASH_GHOST_INTERVAL
			_dash_ghost_count += 1
			_spawn_dash_ghost(RESONANCE_TEAL_LIGHT)


func _spawn_dash_ghost(tint: Color) -> void:
	var host := get_parent()
	if host == null:
		return
	var ghost := DASH_GHOST_SCENE.instantiate() as Sprite2D
	if ghost == null:
		return
	if not _use_inkcel and cloak_sprite and cloak_sprite.texture:
		host.add_child(ghost)
		ghost.setup(
			cloak_sprite.global_position,
			cloak_sprite.texture,
			cloak_sprite.flip_h,
			tint,
			z_index - 1,
			cloak_sprite.region_rect,
			cloak_sprite.scale,
			cloak_sprite.rotation
		)
		return
	if not animated_sprite or not animated_sprite.sprite_frames:
		ghost.queue_free()
		return
	var anim_name := animated_sprite.animation
	if not animated_sprite.sprite_frames.has_animation(anim_name):
		ghost.queue_free()
		return
	var tex := animated_sprite.sprite_frames.get_frame_texture(anim_name, animated_sprite.frame)
	if tex == null:
		ghost.queue_free()
		return
	host.add_child(ghost)
	if _use_inkcel:
		ghost.setup(animated_sprite.global_position, tex, animated_sprite.flip_h, tint, z_index - 1, Rect2(), animated_sprite.scale, animated_sprite.rotation)
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		return
	ghost.setup(animated_sprite.global_position, tex, animated_sprite.flip_h, tint, z_index - 1)


func _spawn_water_land_splash(world_pos: Vector2) -> void:
	var host := get_parent()
	if host == null:
		return
	var splash := WaterLandSplash.new()
	host.add_child(splash)
	splash.setup(world_pos, RESONANCE_TEAL_LIGHT)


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


func get_melee_combo_step() -> int:
	return _melee_combo_step


func trigger_idle_loop_transition(forced_roll: int = -1) -> String:
	if _idle_variant != 0:
		_idle_variant = 0
		_idle_variant_timer = 0.0
		last_idle_variant_key = "idle_breathe"
		return last_idle_variant_key

	var roll := forced_roll if (forced_roll >= 1 and forced_roll <= 100) else randi_range(1, 100)
	if roll == 100:
		_idle_variant = 3
		_idle_variant_timer = 0.90
		rare_idle_count += 1
		last_idle_variant_key = "idle_rare_resonance"
		_spawn_ripple_ring(global_position + Vector2(0.0, -8.0), 0.16, 1.35, 0.72, Color("66E6F2"))
		_play_sfx("focus_complete", 0.0, -7.0, 0.58)
		rare_idle_triggered.emit()
		return last_idle_variant_key
	elif roll >= 96:
		_idle_variant = 2
		_idle_variant_timer = 0.56
		last_idle_variant_key = "idle_nod"
		return last_idle_variant_key
	elif roll >= 86:
		_idle_variant = 1
		_idle_variant_timer = 0.48
		last_idle_variant_key = "idle_adjust"
		return last_idle_variant_key

	_idle_variant = 0
	_idle_variant_timer = 0.0
	last_idle_variant_key = "idle_breathe"
	return last_idle_variant_key


func _spawn_slash_vfx() -> void:
	var host := get_parent()
	if host == null:
		return
	var tint_col := Color("FFD27D") if _melee_is_charged else RESONANCE_TEAL_LIGHT
	var wdef := get_weapon_def()
	var reach_mult := get_melee_reach_multiplier() * (1.35 if _melee_is_charged else 1.0)
	var slash := SLASH_EFFECT_SCENE.instantiate() as Node2D
	if slash == null:
		return
	host.add_child(slash)
	var slash_offset := get_hand_r_slash_offset(_melee_dir, reach_mult)
	if _use_inkcel and _melee_dir.y == 0.0:
		slash_offset = Vector2(_melee_dir.x * INKCEL_SLASH_OFFSET.x, INKCEL_SLASH_OFFSET.y)
	slash.setup(
		global_position + slash_offset,
		_melee_dir,
		reach_mult,
		tint_col,
		INKCEL_ATTACK_VFX if _use_inkcel else str(wdef["slash_tex"]),
		_melee_combo_step == 1,
		_melee_is_charged,
		self,
		slash_offset
	)
	_active_slash = slash
	_spawn_slash_vfx_trail(slash_offset, reach_mult)
	_play_sfx(str(wdef["swing_sfx"]), 0.06, -2.0)


func _spawn_slash_vfx_trail(slash_offset: Vector2, reach_mult: float) -> void:
	var host := get_parent()
	if host == null:
		return
	var vfx_id := "tide_slash_trail"
	if GameState.equipped_weapon == "axe":
		vfx_id = "weapon_axe_thermal_cleave"
	elif GameState.equipped_weapon == "hammer":
		vfx_id = "weapon_hammer_bell_quake"
	elif _use_inkcel:
		# 잉크 참격 시트가 궤적까지 그리므로 픽셀 궤적을 겹치지 않습니다.
		return
	PixelFxPlayer.spawn(host, vfx_id, global_position + slash_offset, reach_mult, 0.24)


func _spawn_melee_impact(world_pos: Vector2) -> void:
	var core_col := RESONANCE_TEAL_LIGHT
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


func get_weapon_def() -> Dictionary:
	return WeaponData.get_weapon(GameState.equipped_weapon)


func get_melee_damage() -> float:
	return float(get_weapon_def()["damage"])


func get_melee_startup() -> float:
	return float(get_weapon_def()["startup"])


func get_melee_cooldown() -> float:
	return float(get_weapon_def()["cooldown"])


func get_melee_reach_multiplier() -> float:
	var base_mult := float(get_weapon_def()["reach_mult"])
	return base_mult * (MELEE_LONG_WAVE_MULT if GameState.is_charm_equipped("long_wave") else 1.0)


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
	_juice.step(delta)
	_tick_timers(delta)

	if input_locked:
		_cancel_focus(true)
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		if not is_on_floor():
			velocity.y = minf(MAX_FALL_SPEED, velocity.y + GRAVITY * delta)
		move_and_slide()
		_was_on_floor = is_on_floor()
		_update_visuals(delta)
		queue_redraw()
		return

	# Silksong bench-only rule (Phase 5-2b): mid-combat weapon hot-swap is disabled outside benches.
	# Bench interaction also accepts E (swap_weapon_next) or Up when standing at a Deep-Sea Bench.

	var input_x := Input.get_axis("move_left", "move_right")
	if input_x != 0.0 and _dash_timer <= 0.0 and _wall_jump_lock_timer <= 0.0:
		facing = 1 if input_x > 0.0 else -1

	# Jump buffer, coyote time, and air leap reset on floor
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_air_leaps_left = 1
		_is_wall_sliding = false
		_is_gliding = false
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER_TIME

	# Button 3 (C / K): Hold >= 0.22s -> Focus Heal (0.80s); Short tap < 0.22s -> 3-way Resonance Spell
	if Input.is_action_just_pressed("shoot"):
		_resonance_holding = true
		_resonance_hold_timer = 0.0
	if _resonance_holding:
		if Input.is_action_pressed("shoot"):
			_resonance_hold_timer += delta
		else:
			# just_released 신호는 한 프레임 어긋나거나 놓칠 수 있어, "안 눌림" 자체를 해제로 처리합니다.
			if _resonance_hold_timer < RESONANCE_HOLD_THRESHOLD:
				cast_resonance_spell()
			_resonance_holding = false
			_resonance_hold_timer = 0.0

	# Focus Heal (F key OR holding C/K >= 0.22s while grounded)
	var focus_req := get_focus_duration()
	var holding_focus := Input.is_action_pressed("focus_heal") or (_resonance_holding and _resonance_hold_timer >= RESONANCE_HOLD_THRESHOLD)
	var is_busy := _dash_timer > 0.0 or _melee_startup_timer > 0.0 or _melee_active_timer > 0.0 or _hurt_anim_timer > 0.0
	if holding_focus and is_on_floor() and not is_busy and GameState.hp < GameState.max_hp and GameState.energy >= FOCUS_ENERGY_COST:
		_focus_timer += delta
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		if _focus_timer >= focus_req:
			_focus_timer = 0.0
			if GameState.consume_energy(FOCUS_ENERGY_COST):
				GameState.heal(1)
				_spawn_ripple_ring(global_position + Vector2(0.0, 6.0), 0.25, 1.05, 0.28, Color("E8FFFF"))
				_play_sfx("focus_complete", 0.03, 0.0)
				HitFeel.trigger_shake(2.5, 0.10)
				HitFeel.trigger_vibration(0.2, 0.3, 0.06)
	else:
		_focus_timer = 0.0

	# Bench Rest (press Up or E near Deep-Sea Bench)
	if _near_bench and (Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("swap_weapon_next")) and is_on_floor():
		_request_bench_rest()

	# Whale Resonance Sonar (Q key -> reveal truth murals & cracked walls)
	if Input.is_action_just_pressed("swap_weapon_prev"):
		cast_whale_sonar()

	# Button 4 (Shift / L): Tide Dash (locked until Nautilarch defeated -> has_tide_dash == true)
	var can_dash := GameState.has_tide_dash or bool(GameState.abilities.get("wave_dash", false))
	if Input.is_action_just_pressed("dash") and can_dash and _dash_cd_timer <= 0.0:
		_dash_timer = DASH_DURATION
		_dash_cd_timer = DASH_COOLDOWN
		_dash_ghost_timer = 0.0
		_dash_ghost_count = 0
		_is_gliding = false
		_cancel_focus()
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		_juice.trigger_squash(1.26, 0.78, 14.0)
		_juice.trigger_tilt(float(facing) * deg_to_rad(7.0), 16.0)
		_play_sfx("dash_wave", 0.05, -1.0)
		HitFeel.trigger_shake(2.0, 0.08, Vector2(-facing * 3.0, 0.0))

	if _dash_timer > 0.0:
		velocity.y = 0.0
		_is_wall_sliding = false
	elif _is_diving_slam:
		velocity.x = 0.0
		velocity.y = ABYSSAL_DIVE_SPEED
		_is_gliding = false
	else:
		# Horizontal movement (locked briefly during wall jump)
		if _focus_timer <= 0.0 and _wall_jump_lock_timer <= 0.0:
			var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
			var decel := GROUND_DECEL if is_on_floor() else AIR_DECEL
			if input_x != 0.0:
				velocity.x = move_toward(velocity.x, input_x * MOVE_SPEED, accel * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		# Gravity, Jellyfish Glide (Button 1 hold in mid-air), & Pulse Echo Wall Slide
		var wall_n := get_wall_normal()
		var pressing_into_wall := input_x != 0.0 and signf(input_x) == -signf(wall_n.x)
		_is_wall_sliding = (
			not is_on_floor()
			and is_on_wall()
			and bool(GameState.abilities.get("pulse_echo", false))
			and (pressing_into_wall or velocity.y > 0.0)
		)
		var can_glide := GameState.has_jellyfish_glide or bool(GameState.abilities.get("light_glide", false))
		_is_gliding = not is_on_floor() and velocity.y > 0.0 and Input.is_action_pressed("jump") and can_glide and not _is_wall_sliding
		if not is_on_floor():
			var fall_cap := MAX_WALL_SLIDE_SPEED if _is_wall_sliding else (GLIDE_MAX_FALL_SPEED if _is_gliding else MAX_FALL_SPEED)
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
				_juice.trigger_squash(0.84, 1.18, 12.0)
				_play_sfx("jump", 0.06, -3.0)
			elif (_is_wall_sliding or (not is_on_floor() and is_on_wall())) and bool(GameState.abilities.get("pulse_echo", false)):
				var nx := wall_n.x if absf(wall_n.x) > 0.1 else float(-facing)
				try_wall_jump(nx)
			elif try_air_leap():
				pass

		# Variable jump cut (does not cut pogo rebounds)
		if Input.is_action_just_released("jump") and velocity.y < 0.0 and not _is_pogo_bounce:
			velocity.y *= JUMP_CUT_MULTIPLIER

	# 공명 조율: X를 누르면 무기 후딜과 상관없이 0.15초 받아치기 창이 열립니다. (활공 중에도 허용)
	if Input.is_action_just_pressed("melee"):
		begin_parry_window()

	# 보스 몸에 밀려나는 중이면 가로 속도를 고정합니다. (대시 중에는 밀리지 않음)
	if _boss_push_timer > 0.0 and _dash_timer <= 0.0:
		velocity.x = _boss_push_vx

	# Button 2 (X / J): 4-way Melee + 0.65s Hold Charge Strike
	if Input.is_action_just_pressed("melee") and _melee_cd_timer <= 0.0:
		_start_melee()
		_melee_charge_timer = 0.0
		_charge_ready = false
	elif Input.is_action_pressed("melee"):
		_melee_charge_timer += delta
		if _melee_charge_timer >= CHARGE_HOLD_DURATION:
			_charge_ready = true
	elif Input.is_action_just_released("melee"):
		if _charge_ready:
			trigger_charged_strike()
		_melee_charge_timer = 0.0
		_charge_ready = false

	if _melee_active_timer > 0.0:
		_check_melee_hits()

	_step_parry(delta)

	_apply_corner_correction(delta)
	move_and_slide()

	# Footstep cadence on floor
	var now_on_floor := is_on_floor()
	if _is_diving_slam and now_on_floor:
		_trigger_abyssal_dive_impact()
	if now_on_floor and absf(velocity.x) > 60.0 and _dash_timer <= 0.0:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.28
			var step_sfx := "step_wet" if (is_instance_valid(ChapterTheme) and ChapterTheme.current_chapter == 1) else "step_stone"
			_play_sfx(step_sfx, 0.08, -8.0)
	else:
		_footstep_timer = 0.08

	# Detect landing transition for land animation + water splash + subtle ripple + SFX
	if not _was_on_floor and now_on_floor:
		_land_timer = LAND_ANIM_DURATION
		_juice.trigger_squash(1.22, 0.80, 14.0)
		_spawn_water_land_splash(global_position + Vector2(0.0, 18.0))
		_spawn_ripple_ring(global_position + Vector2(0.0, 18.0), 0.16, 0.52, 0.18, Color(0.75, 0.96, 0.98, 0.70))
		_play_sfx("land_heavy", 0.06, -4.0)
	_was_on_floor = now_on_floor

	_update_visuals(delta)
	queue_redraw()


## 집중 회복을 취소합니다. 짧게 누르는 중인 주문 입력은 살려 두고,
## clear_pending_tap이 true(피격·입력 잠금)일 때만 그 입력까지 지웁니다.
func _cancel_focus(clear_pending_tap: bool = false) -> void:
	_focus_timer = 0.0
	if clear_pending_tap or _resonance_hold_timer >= RESONANCE_HOLD_THRESHOLD:
		_resonance_holding = false
		_resonance_hold_timer = 0.0


## 코너 보정: 상승 중 머리 모서리만 천장에 살짝 걸리면 옆으로 몇 px 비켜 통과시킵니다.
## 속도는 바꾸지 않으므로 점프 높이는 그대로입니다.
func _apply_corner_correction(delta: float) -> void:
	if velocity.y >= 0.0 or _dash_timer > 0.0:
		return
	var rise := Vector2(0.0, velocity.y * delta)
	var hit := KinematicCollision2D.new()
	# 아래를 향한 면(천장)에 부딪힐 때만 보정하고, 옆 벽에 스친 경우는 제외합니다.
	if not test_move(global_transform, rise, hit) or hit.get_normal().y < 0.7:
		return
	# 물리 안전 여백 때문에 겹친 길이보다 1px 더 비켜야 통과하므로 끝값에 1px을 더합니다.
	for px in range(1, CORNER_CORRECTION_PX + 2):
		for dir: float in [-1.0, 1.0]:
			# 플레이어가 움직이는 방향과 반대로는 밀지 않습니다.
			if velocity.x * dir < 0.0:
				continue
			var shift := Vector2(dir * float(px), 0.0)
			if not test_move(global_transform, shift) and not test_move(global_transform.translated(shift), rise):
				global_position += shift
				return


func try_air_leap() -> bool:
	var can_leap := GameState.has_buoyancy_leap or bool(GameState.abilities.get("air_leap", false))
	if not can_leap or _air_leaps_left <= 0:
		return false
	_air_leaps_left -= 1
	velocity.y = AIR_LEAP_VELOCITY
	_jump_buffer_timer = 0.0
	_is_pogo_bounce = false
	_air_leap_vfx_timer = 0.28
	_juice.trigger_squash(0.84, 1.18, 12.0)
	_spawn_ripple_ring(global_position + Vector2(0.0, 18.0), 0.20, 0.85, 0.24, Color("8CC8F5"))
	PixelFxPlayer.spawn(get_parent(), "buoyancy_double_jump", global_position + Vector2(0.0, 18.0), 1.0, 0.30)
	_play_sfx("jump", 0.08, -2.0)
	HitFeel.trigger_shake(1.2, 0.05)
	return true


func cast_whale_sonar(radius: float = 220.0) -> bool:
	var can_sonar := GameState.has_whale_sonar or bool(GameState.abilities.get("pulse_echo", false))
	if not can_sonar or _sonar_cd_timer > 0.0:
		return false
	_sonar_cd_timer = 0.55
	_sonar_vfx_timer = 0.42
	_juice.trigger_squash(0.92, 1.08, 12.0)
	_spawn_ripple_ring(global_position + Vector2(0.0, -4.0), 0.35, 2.2, 0.38, Color("66E6F2"))
	PixelFxPlayer.spawn(get_parent(), "whale_sonar_ping", global_position + Vector2(0.0, -4.0), 1.15, 0.38)
	_play_sfx("focus_complete", 0.04, -5.0, 0.85)
	HitFeel.trigger_shake(1.8, 0.08)
	whale_sonar_cast.emit(global_position, radius)
	return true


func apply_thermal_updraft(lift_speed: float = -420.0, delta: float = 0.016) -> void:
	if is_dead or _dash_timer > 0.0:
		return
	var target_vy := lift_speed * (1.28 if _is_gliding else 1.0)
	velocity.y = move_toward(velocity.y, target_vy, 3400.0 * delta)
	_is_pogo_bounce = true
	_air_leaps_left = maxi(_air_leaps_left, 1)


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
	_juice.trigger_squash(0.84, 1.18, 12.0)
	_play_sfx("jump", 0.06, -2.0)
	HitFeel.trigger_shake(1.5, 0.06, Vector2(dir_x * 2.0, -1.5))
	return true


func _tick_timers(delta: float) -> void:
	# 대시(0.15초) 중에는 점프할 수 없으므로 코요테·점프 버퍼(각 0.10초)를 멈춰 둡니다.
	# 절벽 끝에서 대시하다 누른 점프가 사라지지 않고 대시 직후 나갑니다.
	if _dash_timer <= 0.0:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_air_leap_vfx_timer = maxf(0.0, _air_leap_vfx_timer - delta)
	_wall_jump_lock_timer = maxf(0.0, _wall_jump_lock_timer - delta)
	_wall_jump_vfx_timer = maxf(0.0, _wall_jump_vfx_timer - delta)
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_melee_cd_timer = maxf(0.0, _melee_cd_timer - delta)
	_melee_combo_window_timer = maxf(0.0, _melee_combo_window_timer - delta)
	if _melee_combo_window_timer <= 0.0 and _melee_startup_timer <= 0.0 and _melee_active_timer <= 0.0:
		_melee_combo_step = 0
	if _melee_startup_timer > 0.0:
		_melee_startup_timer = maxf(0.0, _melee_startup_timer - delta)
		if _melee_startup_timer <= 0.0:
			_melee_active_timer = MELEE_ACTIVE_TIME
			_juice.trigger_squash(1.14, 0.90, 14.0)
			_juice.trigger_tilt(deg_to_rad(10.0) * float(facing), 14.0)
			_spawn_slash_vfx()
			if bool(get_weapon_def().get("double_hit", false)):
				_dagger_followup_timer = 0.08
	elif _melee_active_timer > 0.0:
		_melee_active_timer = maxf(0.0, _melee_active_timer - delta)
		if _melee_active_timer <= 0.0:
			_melee_is_charged = false
	if _dagger_followup_timer > 0.0:
		_dagger_followup_timer = maxf(0.0, _dagger_followup_timer - delta)
		if _dagger_followup_timer <= 0.0:
			_melee_hit_targets.clear()
			_melee_active_timer = maxf(_melee_active_timer, 0.05)
			_spawn_slash_vfx()
			_check_melee_hits()
	_shoot_cd_timer = maxf(0.0, _shoot_cd_timer - delta)
	_shoot_anim_timer = maxf(0.0, _shoot_anim_timer - delta)
	_echo_shot_timer = maxf(0.0, _echo_shot_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _invuln_timer <= 0.0:
		_invuln_no_blink = false
	_parry_lockout = maxf(0.0, _parry_lockout - delta)
	_boss_push_timer = maxf(0.0, _boss_push_timer - delta)
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_hurt_anim_timer = maxf(0.0, _hurt_anim_timer - delta)
	_land_timer = maxf(0.0, _land_timer - delta)
	_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
	_geyser_vfx_timer = maxf(0.0, _geyser_vfx_timer - delta)
	_sonar_cd_timer = maxf(0.0, _sonar_cd_timer - delta)
	_sonar_vfx_timer = maxf(0.0, _sonar_vfx_timer - delta)
	if _idle_variant_timer > 0.0:
		_idle_variant_timer = maxf(0.0, _idle_variant_timer - delta)
		if _idle_variant_timer <= 0.0:
			_idle_variant = 0


func _start_melee(forced_dir: Vector2 = Vector2.ZERO, is_charged: bool = false) -> void:
	if _melee_combo_window_timer > 0.0:
		_melee_combo_step = 1 - _melee_combo_step
	else:
		_melee_combo_step = 0
	_cancel_focus()
	_melee_is_charged = is_charged
	_melee_combo_window_timer = MELEE_COMBO_WINDOW
	_melee_cd_timer = get_melee_cooldown()
	_melee_startup_timer = get_melee_startup()
	_melee_active_timer = 0.0
	_dagger_followup_timer = 0.0
	_melee_hit_targets.clear()
	_juice.trigger_squash(0.92, 1.08, 16.0)
	_juice.trigger_tilt(deg_to_rad(-8.0) * float(facing), 16.0)

	if forced_dir != Vector2.ZERO:
		_melee_dir = forced_dir.normalized()
	elif not is_on_floor() and Input.is_action_pressed("move_down"):
		_melee_dir = Vector2.DOWN
	elif Input.is_action_pressed("move_up"):
		_melee_dir = Vector2.UP
	else:
		_melee_dir = Vector2(facing, 0.0)

	var reach_scale := 1.35 if _melee_is_charged else 1.0
	if _melee_dir.y == 0.0:
		var hand_off := get_hand_r_slash_offset(_melee_dir, get_melee_reach_multiplier() * reach_scale)
		melee_area.position = Vector2(_melee_dir.x * get_melee_offset() * reach_scale, hand_off.y)
	else:
		melee_area.position = _melee_dir * (get_melee_offset() * reach_scale)


func _apply_pogo_rebound() -> void:
	velocity.y = POGO_VELOCITY
	_dash_cd_timer = 0.0
	_air_leaps_left = 1
	_coyote_timer = 0.0
	_is_pogo_bounce = true
	_spawn_ripple_ring(global_position + Vector2(0.0, 22.0), 0.22, 0.92, 0.22, Color("9EF5F8"))
	_play_sfx("wpn_pogo_hit", 0.05, 0.0)


func _on_melee_damage_landed(is_pogo: bool) -> void:
	GameState.add_energy(get_melee_energy_gain(is_pogo))
	if GameState.is_charm_equipped("echo_shot"):
		_echo_shot_timer = ECHO_SHOT_DURATION


func _trigger_hammer_shockwave(origin: Vector2, exclude_body: Node = null) -> void:
	_play_sfx("wpn_hammer_slam", 0.04, 1.0)
	_spawn_ripple_ring(origin, 0.35, 1.85, 0.28, Color(0.96, 0.78, 0.44, 0.95))
	PixelFxPlayer.spawn(get_parent(), "anchor_hammer_shockwave", origin, 1.1, 0.34)
	HitFeel.trigger_shake(4.5, 0.14, Vector2(0.0, 4.0))
	var host := get_parent()
	if host == null:
		return
	for child in host.get_children():
		if child == self or child == exclude_body:
			continue
		if child is Node2D and (child as Node2D).global_position.distance_to(origin) <= 96.0:
			if child.has_method("apply_damage"):
				child.apply_damage(18.0, true)
			if child.has_method("apply_stun"):
				child.apply_stun(0.9)


func _check_melee_hits() -> void:
	var wdef := get_weapon_def()
	var dmg := float(wdef["damage"]) * (1.8 if _melee_is_charged else 1.0)
	var kb_mult := float(wdef["knockback_mult"]) * (1.35 if _melee_is_charged else 1.0)
	var hitstop_ms := CHARGE_HITSTOP_MS if _melee_is_charged else int(wdef["hitstop_ms"])
	var is_axe := bool(wdef.get("shield_break", false))
	var is_hammer := bool(wdef.get("shockwave", false))

	for body in melee_area.get_overlapping_bodies():
		if body in _melee_hit_targets:
			continue
		if body.has_method("apply_damage"):
			_melee_hit_targets.append(body)
			var is_pogo := _melee_dir == Vector2.DOWN
			if is_axe and body.has_method("shatter_shield"):
				body.shatter_shield(1.5)
				_play_sfx("wpn_axe_shatter", 0.04, 1.0)
			body.apply_damage(dmg, is_pogo or is_axe or _melee_is_charged)
			_on_melee_damage_landed(is_pogo)
			var hit_pos: Vector2 = (global_position + body.global_position) * 0.5 if body is Node2D else melee_area.global_position
			_spawn_melee_impact(hit_pos)
			if is_hammer:
				if body.has_method("apply_stun"):
					body.apply_stun(0.9)
				_trigger_hammer_shockwave(hit_pos, body)
			elif not is_pogo:
				_play_sfx(str(wdef["hit_sfx"]), 0.06, 0.0)
			if is_pogo:
				_apply_pogo_rebound()
				HitFeel.trigger_shake(3.0, 0.09, Vector2(0.0, -3.5))
				HitFeel.trigger_hitstop(POGO_HITSTOP_MS, 80)  # 가시·기둥 포고와 같은 손맛
			else:
				velocity.x -= _melee_dir.x * 110.0 * kb_mult
				HitFeel.trigger_shake(2.5 * kb_mult, 0.06, -_melee_dir * (2.5 * kb_mult))
				HitFeel.trigger_hitstop(hitstop_ms, 90)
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
	var rim_col := Color(0.75, 1.0, 0.96, 1.0) if is_echo_boosted else RESONANCE_TEAL_LIGHT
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
	_play_sfx("lantern_shot", 0.06, -2.0)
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
	_invuln_no_blink = false
	_hit_flash_timer = 0.12
	_hurt_anim_timer = HURT_ANIM_DURATION
	_cancel_focus(true)
	var died := GameState.take_damage(amount)
	if died:
		is_dead = true
		velocity = Vector2.ZERO
		HitFeel.trigger_player_death()
		HitFeel.trigger_slowmo(0.25, 900)
		_play_sfx("player_death", 0.02, 1.0)
		_spawn_death_core_particles()
		GameState.state_banner_changed.emit("기억의 불빛이 잠시 가라앉았습니다", "잠시 뒤 기억의 창가로 돌아갑니다 · R 키로 즉시 복귀", true)
		player_died.emit()
	else:
		HitFeel.trigger_player_hit()
		_play_sfx("player_hit", 0.05, 0.0)
		velocity = Vector2(-facing * 220.0, -220.0)
		# 음표탄 근처에서 맞으면 "물의 줄" 피격 그림 (뾰족한 산호빛 가시만). 깜빡임은 무적 깜빡임 1.05초 그대로.
		if _parry_strings and find_nearest_note(PARRY_STRINGS_RANGE) != null:
			_parry_strings.play("hit", Vector2(float(facing), 0.0), facing, false)
	return true


func is_dashing() -> bool:
	return _dash_timer > 0.0


## 보스 몸에 밀려남 (7-3 A-4). vx 속도(px/초)로 time초 동안 가로 속도를 고정합니다. 대시 중에는 무시.
func apply_boss_push(vx: float, time: float = 0.12) -> void:
	if is_dead or _dash_timer > 0.0:
		return
	_boss_push_vx = vx
	_boss_push_timer = maxf(_boss_push_timer, time)


# ──────────────────────────────────────────────
# 공명 조율 (패링, 7-3 B-2)
# ──────────────────────────────────────────────

func is_parry_window_open() -> bool:
	return _parry_window > 0.0


func get_parry_lockout() -> float:
	return _parry_lockout


func get_parry_strings() -> ParryStrings:
	return _parry_strings


## 받아칠 방향: 바라보는 쪽. 공중에서 ↓면 아래, ↑면 위 (근접 베기 방향과 같은 규칙)
func _resolve_parry_dir() -> Vector2:
	if not is_on_floor() and Input.is_action_pressed("move_down"):
		return Vector2.DOWN
	if Input.is_action_pressed("move_up"):
		return Vector2.UP
	return Vector2(float(facing), 0.0)


## X를 누른 순간 부릅니다. 헛침 잠금 중이면 창이 열리지 않습니다.
## forced_dir를 주면 그 방향으로 받아칩니다 (자동 검사용).
func begin_parry_window(forced_dir: Vector2 = Vector2.ZERO) -> bool:
	if is_dead or _parry_lockout > 0.0:
		return false
	_parry_window = PARRY_WINDOW
	_parry_touched.clear()
	_parry_dir = forced_dir.normalized() if forced_dir != Vector2.ZERO else _resolve_parry_dir()
	if _parry_strings and find_nearest_note(PARRY_STRINGS_RANGE) != null:
		_parry_strings.play("pose", _parry_dir, facing)
	return true


## 받아칠 수 있는 적 음표탄인지
static func _is_enemy_note(b: Node) -> bool:
	return (
		is_instance_valid(b)
		and bool(b.get("is_active"))
		and not bool(b.get("is_player_bullet"))
		and bool(b.get("is_note"))
	)


## 플레이어 몸 가운데에서 가장 가까운 적 음표탄 (max_dist 안, 없으면 null)
func find_nearest_note(max_dist: float) -> Node2D:
	if not is_instance_valid(BulletPool) or not BulletPool.has_method("get_active_bullets"):
		return null
	var origin := global_position + PARRY_ORIGIN
	var best: Node2D = null
	var best_d := max_dist
	for b in BulletPool.get_active_bullets():
		if not _is_enemy_note(b):
			continue
		var d := origin.distance_to((b as Node2D).global_position)
		if d <= best_d:
			best_d = d
			best = b as Node2D
	return best


## 벤 방향으로 72px 안인지 (탄 반지름만큼 너그럽게, 몸 뒤쪽은 제외)
func is_in_parry_zone(b: Node2D, dir: Vector2 = Vector2.ZERO) -> bool:
	var d := dir if dir != Vector2.ZERO else _parry_dir
	var rel := b.global_position - (global_position + PARRY_ORIGIN)
	var r := float(b.get("radius")) if b.get("radius") != null else 0.0
	return rel.length() <= PARRY_REACH + r and rel.dot(d.normalized()) >= -r


## 창이 열린 동안 매 물리 프레임 부릅니다.
## - 고리가 다 오므라든 음표가 72px 안에 있으면 바로 성공
## - 고리가 닫히기 전에 72px 안에 들어온 음표는 "건드림"으로 기억 → 창이 끝날 때까지 성공이 없으면 깨지고 0.35초 잠금
func _step_parry(delta: float) -> void:
	if _parry_window <= 0.0:
		return
	if is_instance_valid(BulletPool) and BulletPool.has_method("get_active_bullets"):
		var best: Node2D = null
		var best_d := INF
		var origin := global_position + PARRY_ORIGIN
		for b in BulletPool.get_active_bullets():
			if not _is_enemy_note(b) or not is_in_parry_zone(b as Node2D):
				continue
			if bool(b.call("is_ring_closed")):
				var d := origin.distance_to((b as Node2D).global_position)
				if d < best_d:
					best_d = d
					best = b as Node2D
			elif not _parry_touched.has(b):
				_parry_touched.append(b)
		if best != null:
			_on_parry_success(best)
			return
	_parry_window = maxf(0.0, _parry_window - delta)
	if _parry_window <= 0.0:
		_end_parry_window()


func _on_parry_success(note: Node2D) -> void:
	var note_pos := note.global_position
	note.call("reflect_from_parry", _parry_dir)
	_parry_window = 0.0
	_parry_touched.clear()
	parry_success_count += 1
	GameState.add_energy(PARRY_ENERGY)
	if _invuln_timer < PARRY_INVULN:
		_invuln_timer = PARRY_INVULN
		_invuln_no_blink = true
	_melee_cd_timer = 0.0
	HitFeel.trigger_hitstop(PARRY_HITSTOP_MS, 90, true)
	if _parry_dir == Vector2.DOWN and not is_on_floor():
		_apply_pogo_rebound()   # 공중 ↓+X: 음표를 밟고 튀어 오름
	if _parry_strings:
		_parry_strings.play("success", _parry_dir, facing)
	parry_succeeded.emit(note_pos)


## 창이 성공 없이 끝났을 때: 건드린 음표가 있으면 깨지고 0.35초 잠금. 보상 없음.
func _end_parry_window() -> void:
	if _parry_touched.is_empty():
		return
	for b in _parry_touched:
		if _is_enemy_note(b):
			b.call("shatter_note")
	_parry_touched.clear()
	_parry_lockout = PARRY_LOCKOUT
	if _parry_strings:
		_parry_strings.play("break", _parry_dir, facing)
	parry_broken.emit()


func set_near_bench(flag: bool, room_id: String = "") -> void:
	_near_bench = flag
	# 벤치에서 멀어지면 이전 방 ID가 남지 않도록 비웁니다.
	_bench_room_id = room_id if flag else ""


## 벤치에 앉기를 요청합니다. 회복·저장은 벤치 창을 여는 쪽(방)이 한 번만 처리합니다.
func _request_bench_rest() -> void:
	if bench_interact_requested.get_connections().size() > 0:
		var was_paused := get_tree().paused
		bench_interact_requested.emit(_bench_room_id)
		# 방은 벤치 창을 실제로 열었을 때만 게임을 일시정지합니다.
		# 다른 창 때문에 거절되면 일시정지로 바뀌지 않으므로 흔들림도 내지 않습니다.
		if get_tree().paused and not was_paused:
			HitFeel.trigger_shake(1.5, 0.08)
		return
	# 듣는 방이 없을 때(단독 Player 테스트·시험장)만 직접 회복·저장합니다.
	GameState.rest_at_bench(_bench_room_id)
	HitFeel.trigger_shake(1.5, 0.08)


func _draw() -> void:
	# Body is rendered by AnimatedSprite2D + ChestCore; _draw() only renders lightweight combat/ability cues.
	if is_dead:
		if _use_inkcel:
			draw_set_transform(INKCEL_CUE_CENTER)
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

	# 잉크·셀 몸은 예전보다 커서, 몸에 두르는 신호는 몸 한가운데로 옮기고 키워서 그립니다.
	var cue_origin := INKCEL_CUE_CENTER if _use_inkcel else Vector2.ZERO
	var cue_scale := Vector2.ONE * (INKCEL_CUE_SCALE if _use_inkcel else 1.0)

	# Echo Shot ready halo
	draw_set_transform(cue_origin, 0.0, cue_scale)
	if _echo_shot_timer > 0.0:
		draw_arc(Vector2(0, -2), 20.0, 0.0, TAU, 20, Color(0.96, 0.92, 0.65, 0.55), 1.6, true)

	draw_set_transform(Vector2.ZERO)

	# Pulse Echo wall-jump echo arc
	if _wall_jump_vfx_timer > 0.0:
		var wp := 1.0 - (_wall_jump_vfx_timer / 0.26)
		var wr := lerpf(12.0, 48.0, wp)
		var base_a := 0.0 if _wall_jump_vfx_dir > 0.0 else PI
		draw_arc(Vector2(-_wall_jump_vfx_dir * 12.0, 0), wr, base_a - 1.2, base_a + 1.2, 18, Color(0.612, 0.969, 1.0, 0.88 * (1.0 - wp)), 2.2, true)

	draw_set_transform(cue_origin, 0.0, cue_scale)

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

	# 1% Rare Whale Resonance Idle glow around mask/chest
	if _idle_variant == 3 and _idle_variant_timer > 0.0:
		var rp := clampf(1.0 - (_idle_variant_timer / 0.90), 0.0, 1.0)
		draw_arc(Vector2(0, -6), 12.0 + rp * 18.0, 0.0, TAU, 24, Color(0.42, 0.90, 0.96, 0.65 * (1.0 - rp)), 1.5, true)

	draw_set_transform(Vector2.ZERO)

	# Muzzle flash
	if _muzzle_flash_timer > 0.0:
		draw_circle(Vector2(facing * 20.0, -4.0), 8.0, Color(0.75, 0.98, 1.0, 0.85))

	# Jellyfish Glide bioluminescent rounded pixel bell canopy (Button 1 airborne hold after Pelagia)
	if _is_gliding:
		if _use_inkcel:
			# 갓 아래쪽(기존 y=-36)이 머리 꼭대기에 걸치도록 맞춥니다.
			draw_set_transform(Vector2(0.0, -18.0), 0.0, cue_scale)
		var ink := Color("040608")
		var deep := Color("2E9A9E")
		var rim := Color("54E8D0")
		var dome := Color("BFE8EC")
		var hi := Color("F4FCFD")
		var cy := -36.0 + roundf(sin(_bob_time * 8.0) * 1.0)
		# Stepped semi-circular pixel dome (outer ink -> cyan rim -> bright bell -> specular highlight)
		var dome_rows := [
			[-10.0, 5.0, 0.0, 0.0],
			[-9.0, 8.0, 5.0, 0.0],
			[-8.0, 11.0, 8.0, 4.0],
			[-7.0, 12.0, 10.0, 7.0],
			[-6.0, 13.0, 11.0, 8.0],
			[-5.0, 14.0, 12.0, 9.0],
			[-4.0, 14.0, 12.0, 10.0],
			[-3.0, 14.0, 12.0, 10.0],
			[-2.0, 14.0, 13.0, 0.0],
			[-1.0, 14.0, 13.0, 0.0],
		]
		for row in dome_rows:
			var ry := cy + float(row[0])
			var ink_hw := float(row[1])
			var rim_hw := float(row[2])
			var core_hw := float(row[3])
			draw_rect(Rect2(-ink_hw, ry, ink_hw * 2.0, 1.0), ink)
			if rim_hw > 0.0:
				var fill_c := deep if float(row[0]) >= -2.0 else rim
				draw_rect(Rect2(-rim_hw, ry, rim_hw * 2.0, 1.0), fill_c)
			if core_hw > 0.0:
				draw_rect(Rect2(-core_hw, ry, core_hw * 2.0, 1.0), dome)
		# Specular pixel highlight + scalloped bottom bell fringe
		draw_rect(Rect2(-5.0, cy - 7.0, 4.0, 2.0), hi)
		for sx in [-12.0, -6.0, 0.0, 6.0, 10.0]:
			draw_rect(Rect2(sx, cy, 2.0, 1.0), ink)
		# Swaying pixel tentacles with 1px ink outline
		for ti in range(4):
			var tx := -9.0 + float(ti) * 6.0
			for seg in range(4):
				var sway := roundf(sin(_bob_time * 9.0 + float(ti) * 1.3 + float(seg) * 0.7) * 1.0)
				var py := cy + 1.0 + float(seg) * 2.0
				draw_rect(Rect2(tx + sway - 1.0, py, 3.0, 2.0), ink)
				draw_rect(Rect2(tx + sway, py, 1.0, 2.0), rim if seg < 2 else hi)

	draw_set_transform(cue_origin, 0.0, cue_scale)

	# Charge Strike ready golden aura (0.65s hold on X/J)
	if _charge_ready:
		var cp := 1.0 + sin(_bob_time * 18.0) * 0.12
		draw_arc(Vector2(float(facing) * 10.0, -4.0), 14.0 * cp, 0.0, TAU, 16, Color("FFD27D"), 2.0, false)

	draw_set_transform(Vector2.ZERO)

	# Whale Geyser 2-stage vertical cyan resonance pillar (C/K + Up)
	if _geyser_vfx_timer > 0.0:
		var gp := _geyser_vfx_timer / 0.28
		var col_w := roundf(lerpf(14.0, 44.0, 1.0 - gp))
		draw_rect(Rect2(-col_w * 0.5, -184.0, col_w, 180.0), Color(0.329, 0.910, 0.816, 0.65 * gp))
		draw_rect(Rect2(-col_w * 0.25, -184.0, col_w * 0.5, 180.0), Color(0.957, 0.988, 0.992, 0.88 * gp))
