extends CharacterBody2D

## Chapter 1 Enemy 2: "무거운 파도" (Heavy Wave)
## 방패로 길을 막는 적 (7-14 §5-1): 체력 96.
## 순찰 55px/s → 가로 320·세로 120 안에서 알아봄 → 75px/s로 다가옴 → 130px 안에서 0.80초 예고
## → 40px 내딛으며 방패 내려찍기 0.15초 → 1.00초 빈틈. 480px 밖에서 1.5초가 지나면 놓칩니다.
## 앞에서 때리면 근접·원거리 모두 50%. 뒤, 위(포고), 빈틈, 방패가 깨진 동안의 근접은 100%.

const GroundProbe := preload("res://scripts/combat/ground_probe.gd")

const MAX_HP := 96.0
const MOVE_SPEED := 55.0
const CHASE_SPEED := 75.0
const DETECT_RANGE := 320.0
const DETECT_HEIGHT := 120.0
const ATTACK_RANGE := 130.0
const LOSE_RANGE := 480.0
const LOSE_TIME := 1.5
const TELEGRAPH_TIME := 0.80
const GLINT_LEAD := 0.30       # 공격 0.3초 전 반짝임 소리 (공통 규칙)
const SLAM_TIME := 0.15
const SLAM_LUNGE := 40.0
const SLAM_SIZE := Vector2(120.0, 70.0)   # 몸 가운데에서 앞쪽으로 폭 120, 발밑에서 위로 높이 70
const RECOVER_TIME := 1.00
const TURN_DELAY := 0.50       # 주인공이 등 뒤로 간 뒤 돌아서기까지
const ROOM_GRACE := 1.0        # 방에 들어온 직후에는 공격을 시작하지 않음
const GRAVITY := 1480.0
const RANGED_ARMOR_MULT := 0.5
const MELEE_ARMOR_MULT := 0.5
const ENERGY_REWARD := 18.0
const LEDGE_FRONT := 37.0      # 몸 반폭 29px + 여유 8px
const BODY_TOP := 48.0
const PLAYER_HALF := 11.0      # 주인공 몸 폭 22의 절반
const PLAYER_FEET := 18.0      # 주인공 원점에서 발바닥까지
const GLINT_OFFSET := Vector2(26.0, -36.0)

enum State { PATROL, CHASE, TELEGRAPH, SLAM, RECOVER }

@export var patrol_span: float = 120.0
@export var chapter_index: int = 1

var hp: float = MAX_HP
var is_dead: bool = false
var _state: State = State.PATROL
var _state_timer: float = 0.0
var _age: float = 0.0
var _lost_timer: float = 0.0
var _behind_timer: float = 0.0
var _slam_lunge: float = 0.0       # 이번 공격에서 실제로 내딛을 거리 (낭떠러지·벽 앞에서는 40보다 짧음)
var _slam_left: float = 0.0
var _slam_has_hit: bool = false
var _telegraph_glint_played: bool = false
var _dir: int = -1
var _origin_x: float = 0.0
var _hit_flash: float = 0.0
var _armor_flash: float = 0.0
var _stagger_timer: float = 0.0
var _stun_timer: float = 0.0
var _shield_shatter_timer: float = 0.0
var _anim_time: float = 0.0
var _ripples: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _gothic_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin_x = global_position.x
	var mult := 1.0 if chapter_index <= 1 else (1.15 if chapter_index == 2 else 1.30)
	hp = MAX_HP * mult
	contact_area.body_entered.connect(_on_contact_body_entered)
	_gothic_sprite = GothicEnemyVisual.attach_sprite(self, "res://assets/sprites/enemies_gothic/wave_knight_sheet.png", 96, Vector2(0.0, -40.0))


func shatter_shield(duration: float = 1.5) -> void:
	_shield_shatter_timer = maxf(_shield_shatter_timer, duration)
	_stagger_timer = maxf(_stagger_timer, 0.35)
	_ripples.append({"pos": Vector2(_dir * 20.0, -28.0), "r": 10.0, "max_r": 54.0, "life": 0.30, "max_life": 0.30})


func is_shield_shattered() -> bool:
	return _shield_shatter_timer > 0.0


func apply_stun(duration: float) -> void:
	if is_dead:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_stagger_timer = maxf(_stagger_timer, duration)
	# 기절하면 예고나 공격이 끊기고, 깨어난 뒤 다시 다가오기부터 시작합니다.
	if _state != State.PATROL:
		_state = State.CHASE
	velocity.x = 0.0


func is_stunned() -> bool:
	return _stun_timer > 0.0


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_age += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_armor_flash = maxf(0.0, _armor_flash - delta)
	_stagger_timer = maxf(0.0, _stagger_timer - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	_shield_shatter_timer = maxf(0.0, _shield_shatter_timer - delta)
	_juice.step(delta)
	_update_vfx(delta)

	if is_dead:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 96, 5, 0, _dir < 0, false, false, true)
		queue_redraw()
		if _shards.is_empty() and _ripples.is_empty():
			queue_free()
		return

	if not is_on_floor():
		velocity.y = minf(680.0, velocity.y + GRAVITY * delta)

	var player := _find_player()
	if player != null and player.is_dead:
		player = null
	_update_behind_timer(player, delta)

	if _stun_timer > 0.0:
		velocity.x = 0.0
	else:
		_step_state(player, delta)
		# 원거리 피격·방패 깨짐의 짧은 움찔은 걸음만 멈춥니다. (예고와 공격 시간은 그대로)
		if _stagger_timer > 0.0 and (_state == State.PATROL or _state == State.CHASE):
			velocity.x = 0.0

	_guard_ledge()
	move_and_slide()
	if is_on_wall() and _state == State.PATROL:
		_dir *= -1

	var row := 1
	var windup_p := 0.0
	if _stun_timer > 0.0 or _shield_shatter_timer > 0.0:
		row = 4
	elif _state == State.TELEGRAPH:
		row = 2
	elif _state == State.SLAM:
		row = 3
	elif _state == State.RECOVER:
		row = 0
	if _state == State.TELEGRAPH:
		windup_p = 1.0 - (_state_timer / TELEGRAPH_TIME)
	GothicEnemyVisual.update_sprite(_gothic_sprite, 96, row, int(_anim_time * 6.0), _dir < 0, _hit_flash > 0.0, _stun_timer > 0.0, false, _anim_time)
	GothicEnemyVisual.apply_juice_to_sprite(_gothic_sprite, Vector2(0.0, -40.0), _juice, windup_p, _anim_time)
	queue_redraw()


func _step_state(player: CharacterBody2D, delta: float) -> void:
	match _state:
		State.PATROL:
			velocity.x = _dir * MOVE_SPEED
			if absf(global_position.x - _origin_x) >= patrol_span:
				_dir = -1 if global_position.x > _origin_x else 1
			if player != null:
				var d := player.global_position - global_position
				if absf(d.x) <= DETECT_RANGE and absf(d.y) <= DETECT_HEIGHT:
					_state = State.CHASE
					_lost_timer = 0.0
					_behind_timer = 0.0
		State.CHASE:
			_step_chase(player, delta)
		State.TELEGRAPH:
			velocity.x = 0.0
			_state_timer -= delta
			if not _telegraph_glint_played and _state_timer <= GLINT_LEAD:
				_telegraph_glint_played = true
				GothicEnemyVisual.play_sfx("enemy_telegraph_flash", 0.05, -2.0)
			if _state_timer <= 0.0:
				_state = State.SLAM
				_state_timer = SLAM_TIME
				_slam_left = _slam_lunge
				_slam_has_hit = false
				GothicEnemyVisual.play_sfx("wpn_hammer_slam", 0.05, -4.0)
				HitFeel.trigger_shake(2.5, 0.08)
				_step_slam(delta)
		State.SLAM:
			_step_slam(delta)
		State.RECOVER:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.CHASE if player != null else State.PATROL


func _step_chase(player: CharacterBody2D, delta: float) -> void:
	velocity.x = 0.0
	if player == null:
		_state = State.PATROL
		return
	_lost_timer = _lost_timer + delta if global_position.distance_to(player.global_position) > LOSE_RANGE else 0.0
	if _lost_timer >= LOSE_TIME:
		_state = State.PATROL   # 순찰은 시작점에서 멀면 시작점 쪽으로 걸어갑니다.
		return
	if _behind_timer > 0.0:
		if _behind_timer < TURN_DELAY:
			return   # 등 뒤로 넘어간 주인공을 아직 따라 돌지 못함: 이때가 때릴 틈
		_dir = -_dir
		_behind_timer = 0.0
	var dx := absf(player.global_position.x - global_position.x)
	if dx > PLAYER_HALF:
		velocity.x = _dir * CHASE_SPEED
	if not is_on_floor() or dx > ATTACK_RANGE:
		return
	if _age < ROOM_GRACE:
		velocity.x = 0.0   # 입장 직후에는 공격 거리에서 멈춰 기다립니다. (몸으로 밀고 들어와 다치게 하지 않음)
		return
	# 발 높이 차이가 판정 높이보다 크면 닿지 않으므로 예고하지 않습니다.
	if absf(player.global_position.y + PLAYER_FEET - global_position.y) > SLAM_SIZE.y:
		return
	var lunge := GroundProbe.clear_distance(self, _dir, SLAM_LUNGE, LEDGE_FRONT)
	if lunge + SLAM_SIZE.x + PLAYER_HALF < dx:
		return
	_slam_lunge = lunge
	_state = State.TELEGRAPH
	_state_timer = TELEGRAPH_TIME
	_telegraph_glint_played = false
	velocity.x = 0.0


## 내려찍기 0.15초: 앞으로 내딛는 동안 몸 앞 120×70 판정이 함께 움직입니다. 한 번에 한 번만 맞힙니다.
func _step_slam(delta: float) -> void:
	if _state_timer <= 0.001:
		_state = State.RECOVER
		_state_timer = RECOVER_TIME
		velocity.x = 0.0
		_ripples.append({"pos": Vector2(_dir * SLAM_SIZE.x * 0.5, -6.0), "r": 10.0, "max_r": 54.0, "life": 0.30, "max_life": 0.30})
		return
	_state_timer -= delta
	var step := minf(SLAM_LUNGE / SLAM_TIME * delta, _slam_left)
	_slam_left -= step
	velocity.x = _dir * step / delta
	if _slam_has_hit:
		return
	var rect := get_slam_rect()
	rect.position.x += velocity.x * delta   # 이번 프레임에 내딛은 뒤의 자리
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, rect.get_center())
	query.collision_mask = 2
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 4):
		var body: Object = hit["collider"]
		if body.has_method("apply_player_damage") and bool(body.call("apply_player_damage", 1)):
			_slam_has_hit = true


## 지금 자리에서의 내려찍기 판정 (월드 좌표)
func get_slam_rect() -> Rect2:
	var left := global_position.x if _dir > 0 else global_position.x - SLAM_SIZE.x
	return Rect2(Vector2(left, global_position.y - SLAM_SIZE.y), SLAM_SIZE)


## 예고 점선이 끝나는 곳까지의 거리 (몸 가운데 기준, 자동 검사용)
func get_telegraph_reach() -> float:
	return _slam_lunge + SLAM_SIZE.x


## 주인공이 등 뒤에 머문 시간을 셉니다. 공격 중에도 세지만, 돌아서는 것은 추격 상태에서만 합니다.
func _update_behind_timer(player: CharacterBody2D, delta: float) -> void:
	if player != null and _is_behind(player):
		_behind_timer += delta
	else:
		_behind_timer = 0.0


func _is_behind(player: CharacterBody2D) -> bool:
	return (player.global_position.x - global_position.x) * float(_dir) < 0.0


## 낭떠러지 앞에서 순찰은 돌아서고, 추격과 내딛기는 그 자리에 멈춥니다.
func _guard_ledge() -> void:
	if not is_on_floor() or absf(velocity.x) <= 0.0:
		return
	var move_dir := 1 if velocity.x > 0.0 else -1
	if GroundProbe.has_floor_at(self, move_dir, LEDGE_FRONT):
		return
	velocity.x = 0.0
	if _state == State.PATROL:
		_dir = -move_dir
		if GroundProbe.has_floor_at(self, _dir, LEDGE_FRONT):
			velocity.x = _dir * MOVE_SPEED


func _find_player() -> CharacterBody2D:
	var p := get_parent()
	if p:
		var node := p.get_node_or_null("Player")
		if node is CharacterBody2D:
			return node
	return null


func _on_contact_body_entered(body: Node) -> void:
	if is_dead:
		return
	if body.has_method("apply_player_damage"):
		body.apply_player_damage(1)


func apply_ranged_damage(amount: float) -> void:
	if is_dead:
		return
	var mult := 1.0 if _shield_shatter_timer > 0.0 else RANGED_ARMOR_MULT
	var dealt := amount * mult
	hp = maxf(0.0, hp - dealt)
	_armor_flash = 0.12
	_stagger_timer = 0.08
	if _shield_shatter_timer <= 0.0:
		GothicEnemyVisual.play_sfx("wpn_armor_clink", 0.06, -2.0)
	for i in range(4):
		var a := randf_range(-1.2, 1.2) + (PI if _dir < 0 else 0.0)
		_shards.append({
			"pos": Vector2(_dir * 26.0, -24.0),
			"vel": Vector2.from_angle(a) * randf_range(90.0, 170.0),
			"life": 0.20,
			"max_life": 0.20,
			"len": 9.0,
			"color": Color(0.95, 0.86, 0.62, 1.0),
		})
	if hp <= 0.0:
		_die()


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_dead:
		return
	var mult := _get_melee_armor_mult(is_heavy)
	hp = maxf(0.0, hp - amount * mult)
	if mult < 1.0:
		_armor_flash = 0.12
		GothicEnemyVisual.play_sfx("wpn_armor_clink", 0.06, -2.0)
	_hit_flash = 0.06
	GothicEnemyVisual.apply_hit_juice(_juice, float(-_dir))
	if is_heavy:
		_ripples.append({"pos": Vector2(0, -48), "r": 8.0, "max_r": 42.0, "life": 0.28, "max_life": 0.28})
		HitFeel.trigger_hitstop(45, 100)
	if hp <= 0.0:
		_die()


## 근접 피해 배율. 때린 방향은 전달되지 않으므로 주인공 위치로 앞·뒤·위를 정합니다.
func _get_melee_armor_mult(is_heavy: bool) -> float:
	if _shield_shatter_timer > 0.0 or _state == State.RECOVER:
		return 1.0
	var player := _find_player()
	if player == null or _is_behind(player):
		return 1.0
	# 위: 발이 투구보다 높거나, 아래 찌르기(포고)로 때린 경우
	if player.global_position.y + PLAYER_FEET <= global_position.y - BODY_TOP:
		return 1.0
	if is_heavy and player.get("_melee_dir") == Vector2.DOWN:
		return 1.0
	return MELEE_ARMOR_MULT


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(3.5, 0.10)
	EnemyDeathFx.trigger_death_sequence(self, Vector2(0.0, -24.0), Color("9EF5F8"), 5)
	_ripples.append({"pos": Vector2(0, -24), "r": 10.0, "max_r": 48.0, "life": 0.34, "max_life": 0.34})
	for i in range(14):
		var angle := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2(0, -24),
			"vel": Vector2.from_angle(angle) * randf_range(90.0, 220.0),
			"life": 0.32,
			"max_life": 0.32,
			"len": randf_range(9.0, 18.0),
			"color": Color(0.95, 0.86, 0.62, 1.0),
		})


func _update_vfx(delta: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		var rp := _ripples[i]
		rp["life"] -= delta
		var p := 1.0 - maxf(0.0, rp["life"] / rp["max_life"])
		rp["r"] = lerpf(8.0, rp["max_r"], p)
		if rp["life"] <= 0.0:
			_ripples.remove_at(i)

	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		s["life"] -= delta
		s["pos"] += s["vel"] * delta
		s["vel"] *= 0.90
		if s["life"] <= 0.0:
			_shards.remove_at(i)


func _draw() -> void:
	if not is_dead:
		# Phase 4-1.8 Task 5: High-visibility floating downward chevron (▼) above WaveKnight helmet
		var player := _find_player()
		var player_airborne := player != null and not player.is_on_floor()
		GothicEnemyVisual.draw_pogo_chevron_signifier(self, Vector2(0.0, -86.0), _anim_time, player_airborne)
		if _state == State.TELEGRAPH and _stun_timer <= 0.0:
			var p := 1.0 - (_state_timer / TELEGRAPH_TIME)
			GothicEnemyVisual.draw_windup_telegraph(self, Vector2(float(_dir) * GLINT_OFFSET.x, GLINT_OFFSET.y), Vector2(float(_dir), 0.0), get_telegraph_reach() - GLINT_OFFSET.x, p, _anim_time)
		if _shield_shatter_timer > 0.0:
			draw_arc(Vector2(_dir * 18.0, -28.0), 16.0, -1.0, 1.0, 12, Color(0.96, 0.72, 0.36, 0.75), 2.0, true)
		if _stun_timer > 0.0:
			draw_arc(Vector2(0.0, -64.0), 12.0, 0.0, TAU, 16, Color(0.96, 0.80, 0.42, 0.85), 1.8, true)

	for rp in _ripples:
		var a := clampf(rp["life"] / rp["max_life"], 0.0, 1.0)
		draw_arc(rp["pos"], rp["r"], 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.85 * a), 2.2, true)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		var c: Color = s["color"]
		c.a = 0.95 * a
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, c, 2.5 * a, true)
