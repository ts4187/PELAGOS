extends CharacterBody2D

## Chapter 1 Enemy 1: "피로의 그림자" (Fatigue Shadow)
## 지상 돌진형 근접 적: 체력 48, 순찰 95px/s, 260px 안에서 감지 → 0.60초 예고 → 220px/s로 0.35초 돌진.

const MAX_HP := 48.0
const PATROL_SPEED := 95.0
const RUSH_SPEED := 220.0
const DETECT_RANGE := 260.0
const TELEGRAPH_TIME := 0.60  # 공격 예고 최소 기준 0.6초
const RUSH_TIME := 0.35
const RECOVER_TIME := 0.45
const GRAVITY := 1480.0
const ENERGY_REWARD := 10.0
# 낭떠러지 검사: 몸 중심에서 진행 방향으로 22px 앞(몸 반폭 14px + 여유 8px), 발밑 4px 위에서 아래로 28px까지 바닥을 찾습니다.
const LEDGE_PROBE_AHEAD := 22.0
const LEDGE_PROBE_DEPTH := 28.0

enum State { PATROL, TELEGRAPH, RUSH, RECOVER }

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
		if is_on_floor() and absf(velocity.x) > 0.0 and not _has_floor_ahead(1 if velocity.x > 0.0 else -1):
			velocity.x = 0.0
		move_and_slide()
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 4, int(_anim_time * 6.0), _dir < 0, _hit_flash > 0.0, true, false)
		queue_redraw()
		return

	var player := _find_player()

	match _state:
		State.PATROL:
			velocity.x = _dir * PATROL_SPEED
			if absf(global_position.x - _origin_x) >= patrol_span:
				_dir = -1 if global_position.x > _origin_x else 1
			if player != null and not player.is_dead:
				var dx := player.global_position.x - global_position.x
				var dy := absf(player.global_position.y - global_position.y)
				# 돌진할 길(주인공까지 또는 돌진 거리까지)에 낭떠러지가 있으면 예고를 시작하지 않습니다(우물 끝 예고 반복 방지).
				var toward := 1 if dx >= 0.0 else -1
				if absf(dx) <= DETECT_RANGE and dy <= 90.0 and (not is_on_floor() or _rush_path_has_floor(toward, absf(dx))):
					_dir = toward
					_state = State.TELEGRAPH
					_state_timer = TELEGRAPH_TIME
					_telegraph_glint_played = false
					velocity.x = 0.0
		State.TELEGRAPH:
			velocity.x = 0.0
			_state_timer -= delta
			if not _telegraph_glint_played and _state_timer <= 0.16:
				_telegraph_glint_played = true
				GothicEnemyVisual.play_sfx("enemy_telegraph_flash", 0.05, -2.0)
			if _state_timer <= 0.0:
				_state = State.RUSH
				_state_timer = RUSH_TIME
				velocity.x = _dir * RUSH_SPEED
		State.RUSH:
			velocity.x = _dir * RUSH_SPEED
			_state_timer -= delta
			if _state_timer <= 0.0 or is_on_wall():
				_state = State.RECOVER
				_state_timer = RECOVER_TIME
				velocity.x = 0.0
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL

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

	var row := 1 if _state == State.PATROL else (2 if _state == State.TELEGRAPH else (3 if _state == State.RUSH else 0))
	var windup_p := (1.0 - (_state_timer / TELEGRAPH_TIME)) if _state == State.TELEGRAPH else 0.0
	GothicEnemyVisual.update_sprite(_gothic_sprite, 80, row, int(_anim_time * 8.0), _dir < 0, _hit_flash > 0.0, false, false, _anim_time)
	GothicEnemyVisual.apply_juice_to_sprite(_gothic_sprite, Vector2(0.0, -32.0), _juice, windup_p, _anim_time)
	queue_redraw()


## 바닥 위에서 움직일 때 진행 방향 앞에 바닥이 없으면(우물·낭떠러지) 떨어지지 않게 막습니다.
## 순찰: 방향을 돌립니다. 돌진: 그 자리에서 멈추고 회복 자세로 넘어갑니다. 그 밖: 가로 속도만 0으로 만듭니다.
func _guard_ledge() -> void:
	if not is_on_floor() or absf(velocity.x) <= 0.0:
		return
	var move_dir := 1 if velocity.x > 0.0 else -1
	if _has_floor_ahead(move_dir):
		return
	match _state:
		State.PATROL:
			_dir = -move_dir
			velocity.x = _dir * PATROL_SPEED
			if not _has_floor_ahead(_dir):
				velocity.x = 0.0
		State.RUSH:
			_state = State.RECOVER
			_state_timer = RECOVER_TIME
			velocity.x = 0.0
		_:
			velocity.x = 0.0


## 진행 방향(dir_x: -1 또는 1) 바로 앞 발밑에 밟을 바닥이 있는지 광선으로 확인합니다.
func _has_floor_ahead(dir_x: int) -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(float(dir_x) * LEDGE_PROBE_AHEAD, -4.0)
	var to := from + Vector2(0.0, LEDGE_PROBE_DEPTH)
	var query := PhysicsRayQueryParameters2D.create(from, to, collision_mask, [get_rid()])
	return not space.intersect_ray(query).is_empty()


## 돌진 방향으로 min(돌진 거리, 주인공까지 거리)만큼 16px 간격으로 발밑 바닥이 끊기지 않았는지 확인합니다.
func _rush_path_has_floor(dir_x: int, dist_to_player: float) -> bool:
	var reach := minf(RUSH_SPEED * RUSH_TIME, dist_to_player)
	var space := get_world_2d().direct_space_state
	var d := 0.0
	while true:
		var x := global_position.x + float(dir_x) * (minf(d, reach) + LEDGE_PROBE_AHEAD)
		var from := Vector2(x, global_position.y - 4.0)
		var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, LEDGE_PROBE_DEPTH), collision_mask, [get_rid()])
		if space.intersect_ray(query).is_empty():
			return false
		if d >= reach:
			break
		d += 16.0
	return true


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
			GothicEnemyVisual.draw_windup_telegraph(self, Vector2(float(_dir) * 14.0, -28.0), Vector2(float(_dir), 0.0), 110.0, p, _anim_time)
		if _stun_timer > 0.0:
			draw_arc(Vector2(0.0, -48.0), 10.0, 0.0, TAU, 16, Color(0.96, 0.80, 0.42, 0.85), 1.6, true)

	# Death luminous shards (12)
	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(0.620, 0.961, 0.973, 0.95 * a), 2.5 * a, true)
