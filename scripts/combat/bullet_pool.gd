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


func get_active_count() -> int:
	return _active.size()


func get_pooled_count() -> int:
	return _pool.size()


func get_total_count() -> int:
	return _total_created
