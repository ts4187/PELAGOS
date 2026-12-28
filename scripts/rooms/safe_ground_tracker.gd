extends Node

## 안전한 땅 기억하기 (7-14). 가시밭이 있는 방에만 pelagos_room_base.gd가 만들어 붙인다.
## - 땅이나 떠 있는 돌 위에 0.2초 이상 서 있었고 가시에서 가로 40px 이상 떨어진 자리를 기억한다.
## - 가시에 닿으면 체력 1을 깎고 그 자리로 돌려보낸 뒤 0.3초 동안 조작을 잠근다. 무적은 주인공의 지금 규칙(1.05초)을 그대로 쓴다.
## - 무적 시간에 닿아도 돌려보내기는 한다. 구덩이 바닥에서는 점프로 나올 수 없기 때문이다.

const STAND_TIME := 0.2
const SPIKE_CLEARANCE := 40.0
const LOCK_TIME := 0.3
const PLAYER_HALF_WIDTH := 11.0
const CAMERA_SNAP_DIST := 480.0   # 이보다 멀리 돌아가면 카메라도 바로 옮긴다

var safe_position: Vector2 = Vector2.ZERO
var respawn_count: int = 0

var _room: Node2D = null
var _player: CharacterBody2D = null
var _spikes: Array[Node] = []
var _stand_timer: float = 0.0
var _lock_timer: float = 0.0


func setup(room: Node2D, player: CharacterBody2D, spikes: Array[Node]) -> void:
	_room = room
	_player = player
	_spikes = spikes
	safe_position = player.global_position  # 아직 땅을 딛지 않았으면 방에 들어온 자리로 돌아간다
	for s in spikes:
		s.connect("player_touched", _on_spike_touched)


func is_locked() -> bool:
	return _lock_timer > 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		return
	if _lock_timer > 0.0:
		_lock_timer = maxf(0.0, _lock_timer - delta)
		if _lock_timer <= 0.0:
			_room.call("_sync_modal_pause")  # 창·연출이 열려 있으면 잠금을 유지하도록 방이 다시 판단한다
	if not _player.is_on_floor():
		_stand_timer = 0.0
		return
	_stand_timer += delta
	if _stand_timer >= STAND_TIME and _is_clear_of_spikes(_player.global_position.x):
		safe_position = _player.global_position


## 몸 가장자리 기준으로 모든 가시에서 가로 40px 이상 떨어져 있는지 본다.
func _is_clear_of_spikes(x: float) -> bool:
	var margin := SPIKE_CLEARANCE + PLAYER_HALF_WIDTH
	for s in _spikes:
		var r: Rect2 = s.call("get_spike_rect")
		if x > r.position.x - margin and x < r.end.x + margin:
			return false
	return true


func _on_spike_touched(body: CharacterBody2D) -> void:
	if body != _player or is_locked() or _player.is_dead or RoomManager.is_transitioning():
		return
	_player.call("apply_player_damage", 1)
	if _player.is_dead:
		return  # 쓰러졌으면 평소처럼 벤치에서 다시 시작한다
	var far := _player.global_position.distance_to(safe_position) > CAMERA_SNAP_DIST
	_player.global_position = safe_position
	_player.velocity = Vector2.ZERO
	_stand_timer = 0.0
	_lock_timer = LOCK_TIME
	_player.set("input_locked", true)
	respawn_count += 1
	if far:
		_room.call("snap_camera_to_player")
