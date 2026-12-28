extends CharacterBody2D

## Chapter 1 Enemy 1: "피로의 그림자" (Fatigue Shadow)
## 쫓아와 돌진하는 근접 적 (7-14 §5-1): 체력 48.
## 순찰 95px/s → 가로 360·세로 140 안에서 알아봄 → 150px/s로 추격 → 170px 안에서 0.60초 예고
## → 420px/s로 189px 돌진 → 0.60초 빈틈. 520px 밖에서 1.5초가 지나면 놓치고 시작점 순찰로 돌아갑니다.

const GroundProbe := preload("res://scripts/combat/ground_probe.gd")

const MAX_HP := 48.0
const PATROL_SPEED := 95.0
const CHASE_SPEED := 150.0
const RUSH_SPEED := 420.0
const RUSH_TIME := 0.45
const RUSH_DISTANCE := RUSH_SPEED * RUSH_TIME   # 189px
const DETECT_RANGE := 360.0
const DETECT_HEIGHT := 140.0
const ATTACK_RANGE := 170.0
const ATTACK_HEIGHT := 60.0    # 발 높이 차이가 이보다 크면 돌진이 닿지 않으므로 예고하지 않음
const LOSE_RANGE := 520.0
const LOSE_TIME := 1.5
const TELEGRAPH_TIME := 0.60
const GLINT_LEAD := 0.30       # 공격 0.3초 전 반짝임 소리 (공통 규칙)
const RECOVER_TIME := 0.60
const ROOM_GRACE := 1.0        # 방에 들어온 직후에는 공격을 시작하지 않음
const GRAVITY := 1480.0
const ENERGY_REWARD := 10.0
const LEDGE_FRONT := 22.0      # 몸 반폭 14px + 여유 8px
const CONTACT_HALF := 15.0     # ContactArea 폭 30의 절반
const PLAYER_HALF := 11.0      # 주인공 몸 폭 22의 절반
const PLAYER_FEET := 18.0      # 주인공 원점에서 발바닥까지
const TURN_DEADZONE := 12.0    # 주인공이 바로 위·아래에 있을 때 좌우로 떨지 않게 함
const GLINT_OFFSET := Vector2(14.0, -28.0)

enum State { PATROL, CHASE, TELEGRAPH, RUSH, RECOVER }

@export var patrol_span: float = 140.0
@export var chapter_index: int = 1

var hp: float = MAX_HP
var is_dead: bool = false
var _state: State = State.PATROL
var _state_timer: float = 0.0
var _dir: int = -1
var _origin_x: float = 0.0
var _hit_flash: float = 0.0
var _stun_timer: float = 0.0
var _telegraph_glint_played: bool = false
var _age: float = 0.0
var _lost_timer: float = 0.0
var _rush_reach: float = 0.0       # 이번 돌진이 실제로 갈 거리 (낭떠러지·벽 앞에서는 189보다 짧음)
var _rush_left: float = 0.0
var _rush_has_hit: bool = false
var _anim_time: float = 0.0
var _afterimages: Array[Vector2] = []
var _afterimage_timer: float = 0.0
var _shards: Array[Dictionary] = []
var _gothic_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin_x = global_position.x
	var mult := 1.0 if chapter_index <= 1 else (1.15 if chapter_index == 2 else 1.30)
	hp = MAX_HP * mult
	contact_area.body_entered.connect(_on_contact_body_entered)
	_gothic_sprite = GothicEnemyVisual.attach_sprite(self, "res://assets/sprites/enemies_gothic/pilgrim_sheet.png", 80, Vector2(0.0, -32.0))


func apply_stun(duration: float) -> void:
	if is_dead:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_state = State.RECOVER
	_state_timer = maxf(_state_timer, duration)
	velocity.x = 0.0


func is_stunned() -> bool:
	return _stun_timer > 0.0


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_age += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	_juice.step(delta)
	_update_shards(delta)

	if is_dead:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 5, 0, _dir < 0, false, false, true)
		queue_redraw()
		if _shards.is_empty():
			queue_free()
		return

	if not is_on_floor():
		velocity.y = minf(680.0, velocity.y + GRAVITY * delta)

	if _stun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		# 경직 중 밀려나다 낭떠러지로 미끄러지지 않게 멈춥니다.
		if is_on_floor() and absf(velocity.x) > 0.0 and not GroundProbe.has_floor_at(self, 1 if velocity.x > 0.0 else -1, LEDGE_FRONT):
			velocity.x = 0.0
		move_and_slide()
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 4, int(_anim_time * 6.0), _dir < 0, _hit_flash > 0.0, true, false)
		queue_redraw()
		return

	var player := _find_player()
	if player != null and player.is_dead:
		player = null

	match _state:
		State.PATROL:
			velocity.x = _dir * PATROL_SPEED
			if absf(global_position.x - _origin_x) >= patrol_span:
				_dir = -1 if global_position.x > _origin_x else 1
			if player != null and _can_notice(player):
				_state = State.CHASE
				_lost_timer = 0.0
		State.CHASE:
			_step_chase(player, delta)
		State.TELEGRAPH:
			velocity.x = 0.0
			_state_timer -= delta
			if not _telegraph_glint_played and _state_timer <= GLINT_LEAD:
				_telegraph_glint_played = true
				GothicEnemyVisual.play_sfx("enemy_telegraph_flash", 0.05, -2.0)
			if _state_timer <= 0.0:
				_state = State.RUSH
				_rush_left = _rush_reach
				_rush_has_hit = false
				_step_rush(delta)
		State.RUSH:
			_step_rush(delta)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.CHASE if player != null else State.PATROL

	_guard_ledge()
	move_and_slide()
	if is_on_wall() and _state == State.PATROL:
		_dir *= -1

	_afterimage_timer += delta
	if _afterimage_timer >= 0.06 and absf(velocity.x) > 20.0:
		_afterimage_timer = 0.0
		_afterimages.push_front(global_position)
		if _afterimages.size() > 3:
			_afterimages.pop_back()

	var row := 1 if _state == State.PATROL or _state == State.CHASE else (2 if _state == State.TELEGRAPH else (3 if _state == State.RUSH else 0))
	var windup_p := (1.0 - (_state_timer / TELEGRAPH_TIME)) if _state == State.TELEGRAPH else 0.0
	GothicEnemyVisual.update_sprite(_gothic_sprite, 80, row, int(_anim_time * 8.0), _dir < 0, _hit_flash > 0.0, false, false, _anim_time)
	GothicEnemyVisual.apply_juice_to_sprite(_gothic_sprite, Vector2(0.0, -32.0), _juice, windup_p, _anim_time)
	queue_redraw()


## 가로 360, 세로 140 안이면 알아봅니다.
func _can_notice(player: CharacterBody2D) -> bool:
	var d := player.global_position - global_position
	return absf(d.x) <= DETECT_RANGE and absf(d.y) <= DETECT_HEIGHT


func _step_chase(player: CharacterBody2D, delta: float) -> void:
	if player == null:
		_state = State.PATROL
		velocity.x = 0.0
		return
	_lost_timer = _lost_timer + delta if global_position.distance_to(player.global_position) > LOSE_RANGE else 0.0
	if _lost_timer >= LOSE_TIME:
		_state = State.PATROL   # 순찰은 시작점에서 멀면 시작점 쪽으로 걸어갑니다.
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) > TURN_DEADZONE:
		_dir = 1 if dx > 0.0 else -1
	velocity.x = _dir * CHASE_SPEED if absf(dx) > TURN_DEADZONE else 0.0
	if not is_on_floor() or absf(dx) > ATTACK_RANGE:
		return
	if _age < ROOM_GRACE:
		velocity.x = 0.0   # 입장 직후에는 공격 거리에서 멈춰 기다립니다. (몸으로 밀고 들어와 다치게 하지 않음)
		return
	if absf(player.global_position.y + PLAYER_FEET - global_position.y) > ATTACK_HEIGHT:
		return
	# 낭떠러지나 벽 때문에 주인공에게 닿지 못하면 예고하지 않습니다. (우물 끝에서 예고만 반복되는 것 방지)
	var reach := GroundProbe.clear_distance(self, _dir, RUSH_DISTANCE, LEDGE_FRONT)
	if reach + CONTACT_HALF + PLAYER_HALF < absf(dx):
		return
	_rush_reach = reach
	_state = State.TELEGRAPH
	_state_timer = TELEGRAPH_TIME
	_telegraph_glint_played = false
	velocity.x = 0.0


## 예고 때 잰 거리만큼만 달립니다. 그래서 점선 길이와 실제 돌진 거리가 같습니다.
func _step_rush(delta: float) -> void:
	# 이미 겹친 채로 돌진하면 body_entered가 다시 오지 않으므로 직접 확인합니다. (한 번 돌진에 한 번만)
	if not _rush_has_hit:
		for body in contact_area.get_overlapping_bodies():
			if body.has_method("apply_player_damage") and bool(body.apply_player_damage(1)):
				_rush_has_hit = true
	if _rush_left <= 0.01 or is_on_wall():
		_state = State.RECOVER
		_state_timer = RECOVER_TIME
		velocity.x = 0.0
		return
	var step := minf(RUSH_SPEED * delta, _rush_left)
	_rush_left -= step
	velocity.x = _dir * step / delta


## 예고 점선이 끝나는 곳까지의 거리 (몸 가운데 기준, 자동 검사용)
func get_telegraph_reach() -> float:
	return GLINT_OFFSET.x + _rush_reach


## 바닥 위에서 움직일 때 진행 방향 앞에 바닥이 없으면(우물·낭떠러지) 떨어지지 않게 막습니다.
## 순찰: 방향을 돌립니다. 돌진: 그 자리에서 멈추고 빈틈으로 넘어갑니다. 추격과 그 밖: 가로 속도만 0으로 만듭니다.
func _guard_ledge() -> void:
	if not is_on_floor() or absf(velocity.x) <= 0.0:
		return
	var move_dir := 1 if velocity.x > 0.0 else -1
	if GroundProbe.has_floor_at(self, move_dir, LEDGE_FRONT):
		return
	match _state:
		State.PATROL:
			_dir = -move_dir
			velocity.x = _dir * PATROL_SPEED
			if not GroundProbe.has_floor_at(self, _dir, LEDGE_FRONT):
				velocity.x = 0.0
		State.RUSH:
			_state = State.RECOVER
			_state_timer = RECOVER_TIME
			velocity.x = 0.0
		_:
			velocity.x = 0.0


func _find_player() -> CharacterBody2D:
	var parent := get_parent()
	if parent:
		var p := parent.get_node_or_null("Player")
		if p is CharacterBody2D:
			return p
	return null


func _on_contact_body_entered(body: Node) -> void:
	if is_dead:
		return
	if body.has_method("apply_player_damage"):
		body.apply_player_damage(1)


func apply_damage(amount: float, _is_heavy: bool) -> void:
	if is_dead:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.06
	velocity.x = -_dir * 90.0
	GothicEnemyVisual.apply_hit_juice(_juice, float(-_dir))
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(2.0, 0.07)
	EnemyDeathFx.trigger_death_sequence(self, Vector2(0.0, -18.0), Color("9EF5F8"), 3)
	for i in range(12):
		var angle := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2(0, -16),
			"vel": Vector2.from_angle(angle) * randf_range(80.0, 210.0),
			"life": 0.30,
			"max_life": 0.30,
			"len": randf_range(8.0, 16.0),
		})


func _update_shards(delta: float) -> void:
	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		s["life"] -= delta
		s["pos"] += s["vel"] * delta
		s["vel"] *= 0.90
		if s["life"] <= 0.0:
			_shards.remove_at(i)


func _draw() -> void:
	if not is_dead:
		# 4-stage enhanced telegraph (vibration + glint + converging charge dots + dotted range line)
		if _state == State.TELEGRAPH:
			var p := 1.0 - (_state_timer / TELEGRAPH_TIME)
			GothicEnemyVisual.draw_windup_telegraph(self, Vector2(float(_dir) * GLINT_OFFSET.x, GLINT_OFFSET.y), Vector2(float(_dir), 0.0), _rush_reach, p, _anim_time)
		if _stun_timer > 0.0:
			draw_arc(Vector2(0.0, -48.0), 10.0, 0.0, TAU, 16, Color(0.96, 0.80, 0.42, 0.85), 1.6, true)

	# Death luminous shards (12)
	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(0.620, 0.961, 0.973, 0.95 * a), 2.5 * a, true)
