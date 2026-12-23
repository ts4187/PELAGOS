extends CharacterBody2D

## Chapter 1 Enemy 3: "예고 없는 소모" (Sudden Drain)
## 떠서 멀리서 쏘는 적 (7-14 §5-1): 체력 36.
## 직선 460px 안에서 돌에 가리지 않은 주인공을 알아봄 → 240px 거리를 지키며 60px/s로 이동(시작점 좌우 120px까지)
## → 2.2초마다 0.65초 예고 뒤 탄 2발(300px/s). 460px 밖이면 쏘지 않습니다.

const MAX_HP := 36.0
const DETECT_RANGE := 460.0
const KEEP_DISTANCE := 240.0
const KEEP_MARGIN := 12.0      # 거리가 240±12 안이면 멈춰서 앞뒤로 떨지 않게 함
const MOVE_SPEED := 60.0
const MOVE_SPAN := 120.0
const FIRE_CYCLE := 2.2        # 예고 시작에서 다음 예고 시작까지
const FIRST_SHOT_DELAY := 0.8  # 처음 알아본 뒤 공격을 시작하기까지
const TELEGRAPH_TIME := 0.65
const GLINT_LEAD := 0.30       # 공격 0.3초 전 반짝임 소리 (공통 규칙)
const ROOM_GRACE := 1.0        # 방에 들어온 직후에는 공격을 시작하지 않음
const BULLET_SPEED := 300.0
const BULLET_LIFETIME := 4.0
const BULLET_START := 14.0
const BULLET_RADIUS := 7.0
const SHOT_FORK := 0.20        # 두 탄 사이 각도. 한 발은 주인공을 똑바로, 한 발은 그보다 위쪽으로
const ENERGY_REWARD := 12.0

@export var chapter_index: int = 1

var hp: float = MAX_HP
var is_dead: bool = false
var _origin: Vector2 = Vector2.ZERO
var _anim_time: float = 0.0
var _cycle_timer: float = FIRST_SHOT_DELAY
var _age: float = 0.0
var _is_aware: bool = false
var _shot_ranges: Array[float] = []   # 탄마다 돌에 막힐 때까지 날아갈 거리 (예고 점선 길이)
var _telegraph_timer: float = 0.0
var _aim_dir: Vector2 = Vector2.LEFT
var _hit_flash: float = 0.0
var _stun_timer: float = 0.0
var _telegraph_glint_played: bool = false
var _death_ring_t: float = 0.0
var _shards: Array[Dictionary] = []
var _gothic_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()

@onready var contact_area: Area2D = $ContactArea


func _ready() -> void:
	_origin = global_position
	var mult := 1.0 if chapter_index <= 1 else (1.15 if chapter_index == 2 else 1.30)
	hp = MAX_HP * mult
	contact_area.body_entered.connect(_on_contact_body_entered)
	_gothic_sprite = GothicEnemyVisual.attach_sprite(self, "res://assets/sprites/enemies_gothic/lantern_priest_sheet.png", 80, Vector2.ZERO)


func apply_stun(duration: float) -> void:
	if is_dead:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_telegraph_timer = 0.0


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
		_death_ring_t += delta
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 5, 0, _aim_dir.x < 0.0, false, false, true)
		queue_redraw()
		if _death_ring_t >= 0.30 and _shards.is_empty():
			queue_free()
		return

	if _stun_timer > 0.0:
		GothicEnemyVisual.update_sprite(_gothic_sprite, 80, 4, int(_anim_time * 6.0), _aim_dir.x < 0.0, _hit_flash > 0.0, true, false)
		queue_redraw()
		return

	# Sine-wave hover (±5px, 1.8Hz)
	global_position.y = _origin.y + sin(_anim_time * TAU * 1.8) * 5.0

	var player := _find_player()
	if player != null and player.is_dead:
		player = null
	var was_aware := _is_aware
	_is_aware = player != null and _can_see(player)
	_cycle_timer -= delta
	if _is_aware and not was_aware:
		_cycle_timer = maxf(_cycle_timer, FIRST_SHOT_DELAY)

	if _telegraph_timer > 0.0:
		# 예고 중에는 제자리에서 조준 방향을 지킵니다. 돌 뒤로 숨으면 탄은 돌에 막힙니다.
		_telegraph_timer -= delta
		if not _telegraph_glint_played and _telegraph_timer <= GLINT_LEAD:
			_telegraph_glint_played = true
			GothicEnemyVisual.play_sfx("enemy_telegraph_flash", 0.05, -2.0)
		if player == null or global_position.distance_to(player.global_position) > DETECT_RANGE:
			_telegraph_timer = 0.0
		else:
			_measure_shot_ranges()   # 위아래로 흔들리는 만큼 닿는 곳도 달라지므로 계속 다시 잽니다.
			if _telegraph_timer <= 0.0:
				_fire_volley()
	else:
		_step_move(player, delta)
		if _is_aware:
			_aim_dir = _get_aim(player)
			if _cycle_timer <= 0.0 and _age >= ROOM_GRACE:
				_start_telegraph()

	var row := 2 if _telegraph_timer > 0.0 else 0
	var windup_p := (1.0 - (_telegraph_timer / TELEGRAPH_TIME)) if _telegraph_timer > 0.0 else 0.0
	GothicEnemyVisual.update_sprite(_gothic_sprite, 80, row, int(_anim_time * 7.0), _aim_dir.x < 0.0, _hit_flash > 0.0, false, false, _anim_time)
	GothicEnemyVisual.apply_juice_to_sprite(_gothic_sprite, Vector2.ZERO, _juice, windup_p, _anim_time)
	queue_redraw()


## 직선 460px 안이고, 사이에 돌이나 발판이 없을 때만 보입니다. (탄도 같은 것에 막힙니다)
func _can_see(player: CharacterBody2D) -> bool:
	if global_position.distance_to(player.global_position) > DETECT_RANGE:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## 보이면 240px 거리를 지키고, 안 보이면 시작점으로 돌아갑니다. 좌우로만 움직이고 시작점에서 120px을 넘지 않습니다.
func _step_move(player: CharacterBody2D, delta: float) -> void:
	var target_x := _origin.x
	if _is_aware:
		target_x = global_position.x
		var dist := global_position.distance_to(player.global_position)
		var toward := signf(player.global_position.x - global_position.x)
		if dist > KEEP_DISTANCE + KEEP_MARGIN:
			target_x += toward * MOVE_SPAN
		elif dist < KEEP_DISTANCE - KEEP_MARGIN:
			target_x -= (toward if toward != 0.0 else 1.0) * MOVE_SPAN
	target_x = clampf(target_x, _origin.x - MOVE_SPAN, _origin.x + MOVE_SPAN)
	global_position.x = move_toward(global_position.x, target_x, MOVE_SPEED * delta)


func _get_aim(player: CharacterBody2D) -> Vector2:
	var aim := (player.global_position - global_position).normalized()
	return aim if aim != Vector2.ZERO else Vector2.LEFT


func _start_telegraph() -> void:
	var player := _find_player()
	if player != null and not player.is_dead:
		_aim_dir = _get_aim(player)
	_telegraph_timer = TELEGRAPH_TIME
	_cycle_timer = FIRE_CYCLE
	_telegraph_glint_played = false
	_measure_shot_ranges()


func _measure_shot_ranges() -> void:
	_shot_ranges.clear()
	for dir in _get_shot_dirs():
		_shot_ranges.append(_get_shot_range(dir))


## 탄 2발의 방향. 양옆으로 벌리면 먼 곳에 가만히 선 주인공을 둘 다 비껴가므로, 한 발은 반드시 똑바로 쏩니다.
func _get_shot_dirs() -> Array[Vector2]:
	var up_sign := -1.0 if _aim_dir.x >= 0.0 else 1.0
	return [_aim_dir, _aim_dir.rotated(up_sign * SHOT_FORK)]


## 이 방향으로 쏜 탄의 앞끝이 돌에 닿을 때까지의 거리. 비스듬히 스치는 바닥도 맞게 탄 굵기까지 넣어 잽니다.
func _get_shot_range(dir: Vector2) -> float:
	var space := get_world_2d().direct_space_state
	var from := global_position + dir * BULLET_START
	var motion := dir * BULLET_SPEED * BULLET_LIFETIME
	# cast_motion은 전체 길이를 256칸으로 나눠 재므로, 먼저 광선으로 길이를 줄여 오차를 1~2px로 낮춥니다.
	var ray := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + motion, 1))
	if not ray.is_empty():
		motion = ray["position"] - from
	var shape := CircleShape2D.new()
	shape.radius = BULLET_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, from)
	query.motion = motion
	query.collision_mask = 1
	var safe: float = space.cast_motion(query)[0]
	return BULLET_START + motion.length() * safe + BULLET_RADIUS


func _fire_volley() -> void:
	var pal: Dictionary = ChapterTheme.get_palette(chapter_index) if is_instance_valid(ChapterTheme) else {}
	var rim: Color = pal.get("bullet_primary", Color(0.980, 0.439, 0.400, 1.0))
	for dir in _get_shot_dirs():
		BulletPool.spawn(global_position + dir * BULLET_START, dir * BULLET_SPEED, 1.0, BULLET_RADIUS, rim, false, BULLET_LIFETIME)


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
	GothicEnemyVisual.apply_hit_juice(_juice, -signf(_aim_dir.x) if absf(_aim_dir.x) > 0.01 else 1.0)
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	contact_area.set_deferred("monitoring", false)
	GameState.add_energy(ENERGY_REWARD)
	HitFeel.trigger_shake(2.0, 0.07)
	EnemyDeathFx.trigger_death_sequence(self, Vector2.ZERO, Color("FA7066"), 3)
	for i in range(10):
		var angle := randf_range(0.0, TAU)
		_shards.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.from_angle(angle) * randf_range(70.0, 190.0),
			"life": 0.28,
			"max_life": 0.28,
			"len": randf_range(7.0, 14.0),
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
		if _telegraph_timer > 0.0:
			var p := 1.0 - (_telegraph_timer / TELEGRAPH_TIME)
			GothicEnemyVisual.draw_windup_telegraph(self, _aim_dir * BULLET_START, _aim_dir, 0.0, p, _anim_time)
			# 점선은 탄이 실제로 지나갈 두 길을 그대로 그립니다.
			var dirs := _get_shot_dirs()
			for i in range(mini(dirs.size(), _shot_ranges.size())):
				GothicEnemyVisual.draw_range_line(self, dirs[i] * BULLET_START, dirs[i], _shot_ranges[i] - BULLET_START, p)
		if _gothic_sprite == null or _gothic_sprite.texture == null:
			var body_col := Color(0.910, 1.0, 1.0, 1.0) if _hit_flash > 0.0 else Color(0.031, 0.055, 0.078, 1.0)
			draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, body_col, 5.0, true)
			draw_circle(Vector2(0, -14), 4.0, body_col)
			draw_circle(Vector2.ZERO, 4.5, Color(0.980, 0.439, 0.400, 0.95))
			draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
	else:
		var p := clampf(_death_ring_t / 0.22, 0.0, 1.0)
		if p < 1.0:
			draw_arc(Vector2.ZERO, lerpf(14.0, 38.0, p), 0.0, TAU, 24, Color(0.980, 0.439, 0.400, 0.8 * (1.0 - p)), 2.5, true)

	for s in _shards:
		var a := clampf(s["life"] / s["max_life"], 0.0, 1.0)
		var d: Vector2 = s["vel"].normalized()
		draw_line(s["pos"], s["pos"] - d * s["len"] * a, Color(0.980, 0.439, 0.400, 0.95 * a), 2.2 * a, true)
