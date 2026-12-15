extends Node

## Pre-warmed projectile object pool for player light shots and enemy bullet-hell.
## Eliminates runtime instantiate/queue_free spikes under 100+ concurrent bullets.

const BULLET_SCENE := preload("res://scenes/combat/Bullet.tscn")
const INITIAL_POOL_SIZE := 128

var _pool: Array[Area2D] = []
var _active: Array[Area2D] = []
var _total_created: int = 0


func _ready() -> void:
	prewarm(INITIAL_POOL_SIZE)


func prewarm(target_total: int) -> void:
	while _total_created < target_total:
		var bullet := _create_bullet()
		_pool.append(bullet)


func _create_bullet() -> Area2D:
	var bullet := BULLET_SCENE.instantiate() as Area2D
	bullet.set_pooled(true)
	add_child(bullet)
	bullet.deactivate()
	_total_created += 1
	return bullet


func spawn(pos: Vector2, vel: Vector2, dmg: float, rad: float, color: Color, from_player: bool, max_lifetime: float = 4.0, echo_boosted: bool = false) -> Area2D:
	var bullet: Area2D
	if _pool.is_empty():
		bullet = _create_bullet()
	else:
		bullet = _pool.pop_back()

	bullet.activate(pos, vel, dmg, rad, color, from_player, max_lifetime, echo_boosted)
	_active.append(bullet)
	return bullet


## 음표탄(공명 조율로 받아칠 수 있는 탄)을 꺼냅니다. (7-3 B-1)
## ring_time은 둘레 고리가 알맹이까지 오므라드는 시간입니다. source는 음표를 쏜 보스(받아치면 그쪽으로 돌아감).
## 음표탄은 보통 탄 반지름의 1.5배이며, 풀로 돌아갈 때 보통 탄으로 초기화됩니다.
func spawn_note(pos: Vector2, vel: Vector2, dmg: float, ring_time: float, source: Node = null, max_lifetime: float = 6.0) -> Area2D:
	# 반지름·충돌 크기는 make_note()가 음표탄 크기(보통 탄의 1.5배)로 다시 맞춥니다.
	var bullet := spawn(pos, vel, dmg, 12.0, Color("7FD6E8"), false, max_lifetime, false)
	bullet.make_note(ring_time, source)
	BossTelegraph.play_cue("note_spawn")
	return bullet


## 지금 떠 있는 탄 목록 (공명 조율 판정이 음표탄을 찾을 때 씁니다). 복사본을 돌려줍니다.
func get_active_bullets() -> Array[Area2D]:
	return _active.duplicate()


func release(bullet: Area2D) -> void:
	if not is_instance_valid(bullet):
		return
	var idx := _active.find(bullet)
	if idx == -1:
		return
	_active.remove_at(idx)
	bullet.deactivate()
	_pool.append(bullet)


func clear_active() -> void:
	for i in range(_active.size() - 1, -1, -1):
		var bullet := _active[i]
		if is_instance_valid(bullet):
			bullet.deactivate()
			_pool.append(bullet)
	_active.clear()


## 떠 있던 탄을 모두 작은 물거품으로 바꾸며 지웁니다. (7-3 A-5, 2페이즈 전환 공통)
## 지운 탄 개수를 돌려줍니다.
func clear_active_as_bubbles() -> int:
	var points := PackedVector2Array()
	for bullet in _active:
		if is_instance_valid(bullet):
			points.append(bullet.global_position)
	var count := points.size()
	clear_active()
	if count > 0:
		OpeningBubbles.spawn_pop_burst(self, points)
	return count


func get_active_count() -> int:
	return _active.size()


func get_pooled_count() -> int:
	return _pool.size()


func get_total_count() -> int:
	return _total_created
