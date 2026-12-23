extends Node2D

## 노틸라크(z01_05)의 걷기·돌아서기·공격 5종 (7-14 전투 지시서 §5-2).
## 체력·페이즈·몸 그림은 wave_boss.gd가 맡고, 이 노드는 보스의 자식으로 붙어 움직임과 판정만 맡습니다.
## 옛 시즌 1 방(ch01_05)에서는 만들지 않습니다.
## 높이는 모두 "바닥 위 몇 px"이고, 거리는 "몸 앞쪽 끝에서 몇 px"입니다.
##
## 1차 임시 그림: 던진 닻·사슬·물결은 _draw()로 그립니다. 2차에서 새 그림으로 바꿉니다.

enum { REST, TELEGRAPH, ATTACK, RECOVER, TUG }

# ── 걷기 ──
const WALK_SPEED := 70.0
const STOP_DISTANCE := 200.0        # 주인공과 중심 거리가 이 안이면 멈춤
const RANGE_LEFT_P1 := 480.0
const RANGE_LEFT_P2 := 320.0
const RANGE_RIGHT := 1100.0
const TURN_DELAY := 0.6             # 주인공이 등 뒤로 간 뒤 돌아서기까지
const TUG_TIME := 0.3               # 왼쪽 끝에서 사슬에 끌려 물러나는 시간
const REST_P1 := 0.7
const REST_P2 := 0.5
const FIRST_REST := 1.5             # 등장 연출이 끝난 뒤 첫 공격까지 (고치기 전과 같음)
const BODY_HALF_W := 90.0

# ── 공격 ── id 순서는 pick()이 돌려주는 번호입니다.
const THROW := 0
const SLAM := 1
const LENS := 2
const CHAIN := 3
const SURGE := 4
const KINDS: Array[String] = ["anchor_throw", "anchor_slam", "lens_bubbles", "chain_sweep", "sluice_surge"]
const TELEGRAPH_TIME: Array[float] = [0.8, 1.0, 0.8, 0.9, 1.0]
const RECOVER_TIME: Array[float] = [1.0, 1.2, 0.8, 1.0, 1.0]
const WEIGHT_P1: Array[float] = [35.0, 35.0, 30.0, 0.0, 0.0]
const WEIGHT_P2: Array[float] = [20.0, 20.0, 15.0, 25.0, 20.0]
const CLOSE_WEIGHT := 2.0           # 등 뒤이거나 200px 안이면 내려찍기·휘두르기를 두 배 자주
const OUT_OF_REACH_WEIGHT := 0.25   # 닿지 않는 거리에서 던지기·휘두르기를 고를 비율

const THROW_REACH := 260.0
const THROW_LOW := 40.0
const THROW_HIGH := 98.0
const THROW_TIME := 0.20
const THROW_EXTEND_TIME := 0.08     # 닻이 끝까지 뻗는 시간. 판정도 닻 끝을 따라 늘어남
const THROW_PULL_TIME := 0.35       # 끌어오는 그림 시간 (판정 없음)

const SLAM_DISTANCE := 160.0        # 닻이 박히는 곳
const SLAM_TIME := 0.12
const ANCHOR_SIZE := Vector2(70.0, 72.0)
const SLAM_WAVE_HEIGHT := 34.0
const SLAM_WAVE_SPEED := 320.0
## 박힌 닻을 아래로 찔렀을 때 튀어 오르는 속도. 940²/(2×1480) = 298px라서 낮게 찔러도 발이 바닥 위 280px를 넘습니다.
const ANCHOR_POGO_VELOCITY := -940.0

const LENS_COUNT := 5
const LENS_HALF_ANGLE := 0.52
const LENS_SPEED := 180.0
const LENS_RADIUS := 8.0
const LENS_LIFETIME := 7.0
const LENS_MAX_TILT := 0.6          # 주인공을 겨눌 때 위아래로 기울 수 있는 한도
const LENS_LOCAL := Vector2(70.0, -13.0)
const LENS_COLOR := Color(0.980, 0.439, 0.400, 1.0)
const LENS_TIME := 0.10

const CHAIN_REACH := 280.0
const CHAIN_LOW_TOP := 60.0
const CHAIN_HIGH_BOTTOM := 110.0
const CHAIN_HIGH_TOP := 200.0
const CHAIN_TIME := 0.15            # 한 번 휘두를 때 판정이 살아 있는 시간
const CHAIN_GAP := 0.90             # 낮은 휘두르기 시작 → 높은 휘두르기 시작

const SURGE_LOW_TOP := 34.0
const SURGE_HIGH_BOTTOM := 200.0
const SURGE_HIGH_TOP := 560.0       # 화면 위쪽 끝까지 덮는 높이
const SURGE_SPEED := 360.0
const SURGE_TIME := 0.15
const WAVE_WIDTH := 44.0

const INK := Color("040A10")
const STEEL := Color("8FA6B2")
const BRASS := Color("D9AD54")
const WATER := Color("3FB6C6")
const FOAM := Color("F4FCFD")

var facing: int = -1
var state: int = REST
var telegraph: BossTelegraph = BossTelegraph.new()

var _boss: Node2D = null
var _state_timer: float = 0.0
var _attack: int = -1
var _last_attack: int = -1
var _attack_t: float = 0.0
var _high_flash_done: bool = false
var _high_sfx_done: bool = false
var _behind_timer: float = 0.0
var _was_behind: bool = false
var _tugged: bool = false
var _rest_after_tug: float = 0.0    # 끌려 물러난 뒤 남은 쉬는 시간
var _floor_y: float = NAN
var _aim: float = PI
var _anchor_x: float = 0.0          # 박힌 닻의 월드 x
var _throw_shown: float = 0.0       # 그려지는 닻 끝까지의 거리
var _anim_time: float = 0.0
## 바닥을 따라 가는 물결. {x, dir, speed, low, high, end}. end는 물결 앞쪽 끝이 벽에 닿는 x
var _waves: Array[Dictionary] = []
var _hint: AttackRangeHint = null
var _bubbles: OpeningBubbles = null
var _anchor_body: StaticBody2D = null


func setup(boss: Node2D) -> void:
	_boss = boss
	name = "NautilarchMoves"
	z_index = 6
	_state_timer = FIRST_REST
	_hint = AttackRangeHint.attach(boss)
	_bubbles = OpeningBubbles.attach(boss, Vector2.ZERO, Vector2(BODY_HALF_W, 120.0))
	# 내려찍은 닻. 박혀 있는 동안만 켜지고, 아래 찌르기로만 반응합니다(탄은 통과).
	_anchor_body = StaticBody2D.new()
	_anchor_body.name = "StuckAnchor"
	_anchor_body.collision_layer = 0
	_anchor_body.collision_mask = 0
	_anchor_body.top_level = true
	_anchor_body.set_meta("pogo_velocity", ANCHOR_POGO_VELOCITY)
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = ANCHOR_SIZE
	cs.shape = box
	_anchor_body.add_child(cs)
	add_child(_anchor_body)


# ──────────────────────────────────────────────
# 보스가 부르는 함수
# ──────────────────────────────────────────────

func step(delta: float) -> void:
	_anim_time += delta
	if is_nan(_floor_y):
		_floor_y = _find_floor_y()
	_step_waves(delta)
	_step_facing(delta)
	match state:
		REST:
			_step_rest(delta)
		TUG:
			_state_timer -= delta
			_boss.global_position.x += WALK_SPEED * delta
			if _state_timer <= 0.0:
				state = REST
				_state_timer = _rest_after_tug
		TELEGRAPH:
			match telegraph.step(delta):
				"flash":
					if _attack == LENS:
						_lock_aim()
					BossFlashCross.spawn(_boss, telegraph.flash_local_pos, "brass_ring")
				"attack":
					_begin_attack()
					_step_attack(delta)
		ATTACK:
			_step_attack(delta)
		RECOVER:
			_state_timer -= delta
			_throw_shown = maxf(0.0, _throw_shown - THROW_REACH * delta / THROW_PULL_TIME)
			if _state_timer <= 0.0:
				_set_anchor_stuck(false)
				_enter_rest(REST_P2 if _phase() >= 2 else REST_P1)
	queue_redraw()


## 2페이즈 전환·격파: 하던 공격과 남은 물결을 모두 지웁니다.
func cancel(as_bubbles: bool = true) -> void:
	telegraph.cancel()
	if as_bubbles and not _waves.is_empty() and not is_nan(_floor_y):
		var points := PackedVector2Array()
		for w in _waves:
			points.append(Vector2(float(w["x"]), _floor_y - maxf(17.0, float(w["low"]))))
		OpeningBubbles.spawn_pop_burst(BulletPool, points)
	_waves.clear()
	_throw_shown = 0.0
	_attack = -1
	_set_anchor_stuck(false)
	_bubbles.stop()
	_enter_rest(REST_P2 if _phase() >= 2 else REST_P1)
	queue_redraw()


## 지금 몸에 닿으면 다치는지 (공격 판정이 살아 있는 동안만)
func is_damaging() -> bool:
	if state != ATTACK:
		return false
	if _attack == CHAIN:
		return _attack_t < CHAIN_TIME or _attack_t >= CHAIN_GAP
	return true


## 다음 공격 번호를 고릅니다. 같은 공격은 연속으로 나오지 않습니다. roll은 1~100(자동 검사용), 없으면 무작위.
func pick(roll: int = -1) -> int:
	var base := WEIGHT_P2 if _phase() >= 2 else WEIGHT_P1
	var dist := _player_distance()
	var weights: Array[float] = []
	var total := 0.0
	for id in KINDS.size():
		var w := 0.0 if id == _last_attack else base[id]
		if (id == SLAM or id == CHAIN) and (_was_behind or dist <= STOP_DISTANCE):
			w *= CLOSE_WEIGHT
		if (id == THROW and dist - BODY_HALF_W > THROW_REACH) or (id == CHAIN and dist - BODY_HALF_W > CHAIN_REACH):
			w *= OUT_OF_REACH_WEIGHT
		weights.append(w)
		total += w
	var r := (float(roll) / 100.0 if roll >= 1 and roll <= 100 else randf()) * total
	var chosen := -1
	for id in weights.size():
		if weights[id] <= 0.0:
			continue
		chosen = id
		r -= weights[id]
		if r <= 0.0:
			break
	_last_attack = chosen
	return chosen


## 지금(또는 곧) 다치는 네모들, 월드 좌표. 점선·판정·자동 검사가 같은 값을 씁니다.
func get_hit_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if state != ATTACK:
		return out
	match _attack:
		THROW:
			out.append(_front_rect(_throw_shown, THROW_LOW, THROW_HIGH))
		SLAM:
			out.append(_slam_rect())
		CHAIN:
			if _attack_t < CHAIN_TIME:
				out.append(_front_rect(CHAIN_REACH, 0.0, CHAIN_LOW_TOP))
			elif _attack_t >= CHAIN_GAP:
				out.append(_front_rect(CHAIN_REACH, CHAIN_HIGH_BOTTOM, CHAIN_HIGH_TOP))
	return out


func get_wave_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for w in _waves:
		out.append(Rect2(float(w["x"]) - WAVE_WIDTH * 0.5, _floor_y - float(w["high"]), WAVE_WIDTH, float(w["high"]) - float(w["low"])))
	return out


func is_anchor_stuck() -> bool:
	return _anchor_body.collision_layer != 0


# ──────────────────────────────────────────────
# 걷기·돌아서기
# ──────────────────────────────────────────────

func _step_rest(delta: float) -> void:
	_state_timer -= delta
	var player := _player()
	if player != null and not _is_behind():
		var dx := player.global_position.x - _boss.global_position.x
		var dir := signf(dx)
		if absf(dx) > STOP_DISTANCE and not (_tugged and dir < 0.0):
			var left := RANGE_LEFT_P2 if _phase() >= 2 else RANGE_LEFT_P1
			var nx := _boss.global_position.x + dir * WALK_SPEED * delta
			if dir < 0.0 and nx <= left:
				# 사슬이 다 풀려 팽팽해짐: 멈춰서 0.3초 끌려 물러납니다. 쉬는 시간마다 한 번만.
				_boss.global_position.x = left
				_tugged = true
				_rest_after_tug = maxf(0.0, _state_timer - TUG_TIME)
				state = TUG
				_state_timer = TUG_TIME
				GothicEnemyVisual.play_sfx("wpn_armor_clink", 0.05, -4.0)
				return
			_boss.global_position.x = minf(nx, RANGE_RIGHT) if dir > 0.0 else nx
	if _state_timer <= 0.0:
		_start_or_wait()


## 쉬는 시간이 끝나면 공격을 시작합니다. 주인공이 등 뒤면 돌아설 때까지(최대 0.6초) 기다립니다.
func _start_or_wait() -> void:
	if _is_behind():
		state = REST
		_state_timer = 0.0
		return
	_start_telegraph(int(_boss.call("pick_next_pattern")))


func _enter_rest(time: float) -> void:
	state = REST
	_state_timer = time
	_tugged = false
	_hint.clear()


func _step_facing(delta: float) -> void:
	if not _is_behind():
		_behind_timer = 0.0
		return
	_behind_timer += delta
	if _behind_timer + 0.0001 >= TURN_DELAY and (state == REST or state == TUG):
		facing = -facing
		_behind_timer = 0.0
		_was_behind = true


func _is_behind() -> bool:
	var player := _player()
	return player != null and (player.global_position.x - _boss.global_position.x) * float(facing) < 0.0


# ──────────────────────────────────────────────
# 공격
# ──────────────────────────────────────────────

func _start_telegraph(id: int) -> void:
	_attack = id
	_was_behind = false
	state = TELEGRAPH
	telegraph.start(TELEGRAPH_TIME[id] - BossTelegraph.FLASH_TO_ATTACK, KINDS[id], _flash_pos(id))
	_hint.clear()
	match id:
		THROW:
			_hint_rect(_front_rect(THROW_REACH, THROW_LOW, THROW_HIGH))
		SLAM:
			_anchor_x = _boss.global_position.x + float(facing) * minf(BODY_HALF_W + SLAM_DISTANCE, _wall_distance(facing) - ANCHOR_SIZE.x * 0.5)
			_hint_rect(_slam_rect())
			_hint_rect(_floor_band(-1, _anchor_x, 0.0, SLAM_WAVE_HEIGHT))
			_hint_rect(_floor_band(1, _anchor_x, 0.0, SLAM_WAVE_HEIGHT))
		LENS:
			_lock_aim()
		CHAIN:
			_hint_rect(_front_rect(CHAIN_REACH, 0.0, CHAIN_LOW_TOP))
			_hint_rect(_front_rect(CHAIN_REACH, CHAIN_HIGH_BOTTOM, CHAIN_HIGH_TOP))
		SURGE:
			var from := _boss.global_position.x + float(facing) * BODY_HALF_W
			_hint_rect(_floor_band(facing, from, 0.0, SURGE_LOW_TOP))
			_hint_rect(_floor_band(facing, from, SURGE_HIGH_BOTTOM, SURGE_HIGH_TOP))


## 반짝이는 곳 (보스 기준). 2차에서 새 그림의 손·투구 위치로 바꿉니다.
func _flash_pos(id: int) -> Vector2:
	var f := float(facing)
	match id:
		THROW:
			return Vector2(-f * 96.0, _local_y(70.0))
		SLAM:
			return Vector2(f * 30.0, -150.0)
		LENS:
			return Vector2(f * LENS_LOCAL.x, LENS_LOCAL.y)
		CHAIN:
			return Vector2(f * 104.0, _local_y(96.0))
		_:
			return Vector2(-f * 30.0, -90.0)


func _begin_attack() -> void:
	state = ATTACK
	_attack_t = 0.0
	_high_flash_done = false
	_high_sfx_done = false
	_boss.call("on_move_fired", KINDS[_attack])
	match _attack:
		THROW:
			HitFeel.trigger_shake(3.0, 0.10, Vector2(float(facing) * 3.0, 0.0))
		SLAM:
			HitFeel.trigger_shake(8.0, 0.22)
			HitFeel.trigger_hitstop(45, 140)
			HitFeel.trigger_vibration(0.4, 0.75, 0.12)
			for dir: int in [-1, 1]:
				_add_wave(_anchor_x, dir, SLAM_WAVE_SPEED, 0.0, SLAM_WAVE_HEIGHT)
			_set_anchor_stuck(true)
		LENS:
			var from := _boss.global_position + _flash_pos(LENS)
			for i in LENS_COUNT:
				var ang := _aim + lerpf(-LENS_HALF_ANGLE, LENS_HALF_ANGLE, float(i) / float(LENS_COUNT - 1))
				BulletPool.spawn(from, Vector2.from_angle(ang) * LENS_SPEED, 1.0, LENS_RADIUS, LENS_COLOR, false, LENS_LIFETIME)
		CHAIN:
			HitFeel.trigger_shake(3.0, 0.10)
		SURGE:
			HitFeel.trigger_shake(6.5, 0.20)
			var x := _boss.global_position.x + float(facing) * BODY_HALF_W
			_add_wave(x, facing, SURGE_SPEED, 0.0, SURGE_LOW_TOP)
			_add_wave(x, facing, SURGE_SPEED, SURGE_HIGH_BOTTOM, SURGE_HIGH_TOP)


## 공격 중 한 프레임. _attack_t는 이번 프레임이 시작된 때의 시각이고, 판정을 본 뒤에 늘립니다.
func _step_attack(delta: float) -> void:
	var length := SURGE_TIME
	match _attack:
		THROW:
			length = THROW_TIME
			# 첫 프레임부터 닻이 나가 있도록 이번 프레임 끝의 길이로 봅니다.
			_throw_shown = THROW_REACH * clampf((_attack_t + delta) / THROW_EXTEND_TIME, 0.0, 1.0)
		SLAM:
			length = SLAM_TIME
		LENS:
			length = LENS_TIME
		CHAIN:
			length = CHAIN_GAP + CHAIN_TIME
			if not _high_flash_done and _attack_t + 0.0001 >= CHAIN_GAP - BossTelegraph.FLASH_TO_ATTACK:
				_high_flash_done = true
				BossFlashCross.spawn(_boss, Vector2(float(facing) * 104.0, _local_y(155.0)), "brass_ring")
			if not _high_sfx_done and _attack_t + 0.0001 >= CHAIN_GAP:
				_attack_t = CHAIN_GAP   # 소수 오차로 한 프레임 늦지 않게 맞춤
				_high_sfx_done = true
				_boss.call("on_move_followup")
				HitFeel.trigger_shake(3.0, 0.10)
	for r in get_hit_rects():
		_hit_player(r)
	_attack_t += delta
	if _attack_t + 0.0001 >= length:
		state = RECOVER
		_state_timer = RECOVER_TIME[_attack]
		_hint.clear()
		_bubbles.start(_state_timer)


func _lock_aim() -> void:
	var from := _boss.global_position + _flash_pos(LENS)
	var player := _player()
	var flat := 0.0 if facing > 0 else PI
	_aim = flat
	if player != null:
		var want := (_player_rect(player).get_center() - from).angle()
		_aim = flat + clampf(wrapf(want - flat, -PI, PI), -LENS_MAX_TILT, LENS_MAX_TILT)
	_hint.clear()
	for i in LENS_COUNT:
		var ang := _aim + lerpf(-LENS_HALF_ANGLE, LENS_HALF_ANGLE, float(i) / float(LENS_COUNT - 1))
		_hint.show_line(_flash_pos(LENS), _flash_pos(LENS) + Vector2.from_angle(ang) * 320.0)


func _set_anchor_stuck(on: bool) -> void:
	_anchor_body.collision_layer = 4 if on else 0
	if on:
		_anchor_body.global_position = Vector2(_anchor_x, _floor_y - ANCHOR_SIZE.y * 0.5)
		_anchor_body.add_to_group("pogoable")
		_anchor_body.add_to_group("melee_only")
	elif _anchor_body.is_in_group("pogoable"):
		_anchor_body.remove_from_group("pogoable")
		_anchor_body.remove_from_group("melee_only")


func _add_wave(x: float, dir: int, speed: float, low: float, high: float) -> void:
	_waves.append({"x": x, "dir": float(dir), "speed": speed, "low": low, "high": high, "end": x + float(dir) * maxf(0.0, _wall_distance(dir, x) - WAVE_WIDTH * 0.5)})


func _step_waves(delta: float) -> void:
	for i in range(_waves.size() - 1, -1, -1):
		var w := _waves[i]
		w["x"] = float(w["x"]) + float(w["dir"]) * float(w["speed"]) * delta
		if (float(w["x"]) - float(w["end"])) * float(w["dir"]) >= 0.0:
			_waves.remove_at(i)
	for r in get_wave_rects():
		_hit_player(r)


func _hit_player(rect: Rect2) -> void:
	var player := _player()
	if player != null and player.has_method("apply_player_damage") and rect.intersects(_player_rect(player)):
		player.call("apply_player_damage", 1)


# ──────────────────────────────────────────────
# 거리·높이 계산
# ──────────────────────────────────────────────

func _phase() -> int:
	return int(_boss.get("phase"))


func _player() -> Node2D:
	return _boss.call("_get_player") as Node2D


func _player_distance() -> float:
	var player := _player()
	return absf(player.global_position.x - _boss.global_position.x) if player != null else 0.0


static func _player_rect(player: Node2D) -> Rect2:
	var cs := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs != null and cs.shape is RectangleShape2D:
		var size := (cs.shape as RectangleShape2D).size
		return Rect2(cs.global_position - size * 0.5, size)
	return Rect2(player.global_position - Vector2(11.0, 24.0), Vector2(22.0, 42.0))


## 바닥 높이를 한 번 잽니다. 위쪽 얇은 발판을 바닥으로 잘못 보지 않도록 몸 아래쪽에서 시작합니다.
func _find_floor_y() -> float:
	var bottom := _boss.global_position.y + 130.0
	var from := Vector2(_boss.global_position.x, bottom - 30.0)
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 120.0), 1))
	return float((hit["position"] as Vector2).y) if not hit.is_empty() else bottom


## 바닥 바로 위에서 dir 쪽 벽까지의 거리
func _wall_distance(dir: int, from_x: float = NAN) -> float:
	var x := _boss.global_position.x if is_nan(from_x) else from_x
	var from := Vector2(x, _floor_y - 20.0)
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(float(dir) * 1600.0, 0.0), 1))
	return absf((hit["position"] as Vector2).x - x) if not hit.is_empty() else 1600.0


func _front_rect(reach: float, low: float, high: float) -> Rect2:
	var length := minf(reach, maxf(0.0, _wall_distance(facing) - BODY_HALF_W))
	var x := _boss.global_position.x + float(facing) * BODY_HALF_W
	return Rect2(x if facing > 0 else x - length, _floor_y - high, length, high - low)


func _slam_rect() -> Rect2:
	return Rect2(_anchor_x - ANCHOR_SIZE.x * 0.5, _floor_y - ANCHOR_SIZE.y, ANCHOR_SIZE.x, ANCHOR_SIZE.y)


func _floor_band(dir: int, from_x: float, low: float, high: float) -> Rect2:
	var length := _wall_distance(dir, from_x)
	return Rect2(from_x if dir > 0 else from_x - length, _floor_y - high, length, high - low)


func _hint_rect(world: Rect2) -> void:
	_hint.show_rect(Rect2(world.position - _boss.global_position, world.size))


func _local_y(height: float) -> float:
	return _floor_y - height - _boss.global_position.y


# ──────────────────────────────────────────────
# 임시 그림 (2차에서 nautilarch_anchor.png·nautilarch_chain_link.png로 교체)
# ──────────────────────────────────────────────

func _draw() -> void:
	if _boss == null or is_nan(_floor_y):
		return
	var f := float(facing)
	for r in get_wave_rects():
		_draw_wave(Rect2(r.position - global_position, r.size))
	var hand := Vector2(f * 62.0, _local_y(69.0))
	var p := telegraph.get_progress()
	if is_anchor_stuck():
		var at := Vector2(_anchor_x - global_position.x, _local_y(0.0))
		_draw_chain(Vector2(f * 62.0, -10.0), at + Vector2(0.0, -ANCHOR_SIZE.y))
		_draw_anchor(at, Vector2.DOWN, ANCHOR_SIZE.y, ANCHOR_SIZE.x)
	elif state == TELEGRAPH:
		match _attack:
			THROW:   # 닻을 뒤로 당김
				var tip := Vector2(-f * lerpf(70.0, 150.0, p), _local_y(69.0))
				_draw_chain(hand, tip + Vector2(f * 62.0, 0.0))
				_draw_anchor(tip, Vector2(-f, 0.0), 62.0, 58.0)
			SLAM:    # 닻을 머리 위로 듦
				var top := Vector2(f * 30.0, lerpf(-90.0, -180.0, minf(1.0, p * 1.6)))
				_draw_chain(Vector2(f * 30.0, -60.0), top)
				_draw_anchor(top, Vector2.UP, ANCHOR_SIZE.y, ANCHOR_SIZE.x)
			CHAIN:   # 사슬을 감고 닻을 돌림
				var c := Vector2(f * 104.0, _local_y(96.0))
				var d := Vector2.from_angle(_anim_time * 16.0 * f)
				_draw_chain(c, c + d * 26.0)
				_draw_anchor(c + d * 66.0, d, 40.0, 40.0)
			SURGE:   # 닻을 땅에 꽂고 껍데기 틈이 빛남
				var at2 := Vector2(f * 110.0, _local_y(0.0))
				_draw_chain(Vector2(f * 62.0, -10.0), at2 + Vector2(0.0, -62.0))
				_draw_anchor(at2, Vector2.DOWN, 62.0, 58.0)
				draw_arc(_flash_pos(SURGE), lerpf(8.0, 34.0, p), 0.0, TAU, 32, FOAM, 3.0, true)
	elif state == ATTACK and _attack == CHAIN:
		var high := _attack_t >= CHAIN_GAP - 0.0001
		if _attack_t <= CHAIN_TIME or high:
			var r := _front_rect(CHAIN_REACH, CHAIN_HIGH_BOTTOM if high else 0.0, CHAIN_HIGH_TOP if high else CHAIN_LOW_TOP)
			var y := r.get_center().y - global_position.y
			var end := Vector2(f * (BODY_HALF_W + r.size.x), y)
			# 휘두른 자취: 판정 높이를 그대로 보여 주는 물살
			var trail := Rect2(r.position - global_position, r.size)
			draw_rect(trail, Color(WATER, 0.35))
			draw_line(trail.position, trail.position + Vector2(trail.size.x, 0.0), FOAM, 2.0)
			draw_line(trail.position + Vector2(0.0, trail.size.y), trail.end, FOAM, 2.0)
			_draw_chain(Vector2(f * 62.0, y), end - Vector2(f * 50.0, 0.0))
			_draw_anchor(end, Vector2(f, 0.0), 50.0, minf(58.0, r.size.y))
	if _throw_shown > 1.0:
		var len := minf(_throw_shown, _front_rect(THROW_REACH, 0.0, 1.0).size.x)
		var tip2 := Vector2(f * (BODY_HALF_W + len), _local_y((THROW_LOW + THROW_HIGH) * 0.5))
		_draw_chain(hand, tip2 - Vector2(f * 62.0, 0.0))
		_draw_anchor(tip2, Vector2(f, 0.0), 62.0, THROW_HIGH - THROW_LOW)


## 닻 한 개. tip은 갈고리 쪽 끝, dir은 갈고리가 향하는 방향, length는 고리까지 길이, width는 갈고리 폭.
func _draw_anchor(tip: Vector2, dir: Vector2, length: float, width: float) -> void:
	var side := dir.orthogonal()
	var ring := tip - dir * length
	var half := width * 0.5
	var arms := PackedVector2Array([
		tip - dir * length * 0.42 + side * half,
		tip - dir * length * 0.12 + side * half * 0.62,
		tip,
		tip - dir * length * 0.12 - side * half * 0.62,
		tip - dir * length * 0.42 - side * half,
	])
	var bar := ring + dir * length * 0.24
	for pass_i in 2:
		var grow := 5.0 if pass_i == 0 else 0.0
		var steel := INK if pass_i == 0 else STEEL
		var brass := INK if pass_i == 0 else BRASS
		draw_line(ring + dir * 6.0, tip - dir * 3.0, steel, 8.0 + grow)
		draw_polyline(arms, steel, 9.0 + grow)
		draw_line(bar - side * half * 0.5, bar + side * half * 0.5, brass, 6.0 + grow)
		draw_arc(ring, 6.0, 0.0, TAU, 20, brass, 4.0 + grow)


func _draw_chain(from: Vector2, to: Vector2) -> void:
	var length := from.distance_to(to)
	if length < 4.0:
		return
	var dir := (to - from) / length
	var count := maxi(1, int(ceilf(length / 13.0)))
	for i in count:
		var c := from + dir * length * (float(i) + 0.5) / float(count)
		if i % 2 == 0:
			draw_arc(c, 6.0, 0.0, TAU, 14, INK, 6.0)
			draw_arc(c, 6.0, 0.0, TAU, 14, BRASS, 3.0)
		else:
			draw_line(c - dir * 7.0, c + dir * 7.0, INK, 7.0)
			draw_line(c - dir * 7.0, c + dir * 7.0, BRASS, 4.0)


## 물결: 잉크 테 → 물색 → 흰 거품. 바깥 크기는 네모 판정과 같습니다.
## 낮은 물결은 둥글게 솟은 물마루, 높은 물살은 위에서 드리운 물기둥으로 그립니다.
func _draw_wave(r: Rect2) -> void:
	var pts := PackedVector2Array()
	var steps := 12
	if r.size.y <= 60.0:
		for i in steps + 1:
			var q := float(i) / float(steps)
			pts.append(Vector2(r.position.x + r.size.x * q, r.end.y - r.size.y * pow(sin(q * PI), 0.55)))
	else:
		pts.append(r.position)
		pts.append(Vector2(r.end.x, r.position.y))
		for i in steps + 1:
			var q := 1.0 - float(i) / float(steps)
			pts.append(Vector2(r.position.x + r.size.x * q, r.end.y - 9.0 * (0.5 + 0.5 * sin(q * TAU * 2.0 + _anim_time * 12.0))))
	draw_colored_polygon(pts, WATER)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, INK, 5.0)
	if r.size.y <= 60.0:
		draw_polyline(pts, FOAM, 2.5)
		return
	draw_polyline(pts.slice(2), FOAM, 3.0)
	for i in 3:   # 흘러내리는 물줄기
		var x := r.position.x + r.size.x * (0.25 + 0.25 * float(i))
		var y := r.position.y
		while y < r.end.y - 40.0:
			var from_y := y + fmod(_anim_time * 260.0 + float(i) * 31.0, 70.0)
			draw_line(Vector2(x, from_y), Vector2(x, minf(from_y + 26.0, r.end.y - 12.0)), FOAM, 2.0)
			y += 70.0
