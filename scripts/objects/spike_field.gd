extends Area2D

## 가시밭 (7-14): 닿으면 "주인공이 닿았다"는 신호를 보낸다. 체력 -1과 안전한 땅 복귀는 방의 SafeGroundTracker가 맡는다.
## - 노드 위치 = 가시 가운데 x, 가시가 솟은 바닥 윗면 y. 판정 크기는 자식 CollisionShape2D에서 읽는다 (높이 40px).
## - 자식 PogoBody(적 충돌 층, "pogoable" 그룹)는 아래 찌르기에만 맞는다. 주인공·적의 몸은 막지 않는다.
## - 아래 찌르기로 튀어 오르는 중에는 다치지 않는다.

signal player_touched(player: CharacterBody2D)

const SPIKE_COLOR := Color("E03C31")
const SPIKE_STEP := 18.0     # 가시 하나의 폭(px) 기준값. 전체 폭에 맞춰 조금 늘거나 줄어든다


func _ready() -> void:
	add_to_group("spike_field")
	z_index = 1
	queue_redraw()


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is CharacterBody2D and body.has_method("apply_player_damage") and not _is_safe_touch(body):
			player_touched.emit(body as CharacterBody2D)


## 가시 판정 네모 (월드 좌표).
func get_spike_rect() -> Rect2:
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null or not (cs.shape is RectangleShape2D):
		return Rect2(global_position, Vector2.ZERO)
	var sz := (cs.shape as RectangleShape2D).size
	return Rect2(cs.global_position - sz * 0.5, sz)


## 다치지 않는 닿음: 이미 쓰러짐, 대시 중, 아래 찌르기를 휘두르는 중, 가시를 밟고 튀어 오르는 중.
func _is_safe_touch(body: Node) -> bool:
	if bool(body.get("is_dead")):
		return true
	if body.has_method("is_dashing") and bool(body.call("is_dashing")):
		return true
	var swinging := float(body.get("_melee_startup_timer")) > 0.0 or float(body.get("_melee_active_timer")) > 0.0
	if swinging and body.get("_melee_dir") == Vector2.DOWN:
		return true
	return bool(body.get("_is_pogo_bounce")) and (body as CharacterBody2D).velocity.y < 0.0


## 1차 회색 지형판용 임시 그림: 판정 높이와 똑같은 빨간 삼각형. 2차에서 그림으로 바꾼다.
func _draw() -> void:
	var r := get_spike_rect()
	if r.size.x <= 0.0:
		return
	var left := r.position.x - global_position.x
	var count := maxi(1, int(roundf(r.size.x / SPIKE_STEP)))
	var step := r.size.x / float(count)
	for i in count:
		var x := left + step * float(i)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0.0), Vector2(x + step * 0.5, -r.size.y), Vector2(x + step, 0.0)]), SPIKE_COLOR)
