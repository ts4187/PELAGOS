extends RefCounted

## 지상 적 공용 바닥 검사 (7-14). 피로의 그림자와 무거운 파도가 함께 씁니다.
## 새 class_name은 에디터가 한 번 훑기 전에는 다른 작업 폴더에서 인식되지 않으므로, 쓰는 쪽에서 preload로 불러옵니다.

const PROBE_LIFT := 4.0     # 발밑보다 4px 위에서 광선을 시작
const PROBE_DEPTH := 28.0   # 아래로 28px까지 바닥을 찾음 (24px보다 깊게 꺼지면 낭떠러지로 봄)
const SCAN_STEP := 8.0      # 갈 수 있는 거리를 잴 때의 간격


## body에서 dir_x(-1 또는 1) 쪽으로 ahead만큼 떨어진 발밑에 밟을 바닥이 있는지 확인합니다.
static func has_floor_at(body: CharacterBody2D, dir_x: int, ahead: float) -> bool:
	var space := body.get_world_2d().direct_space_state
	var from := body.global_position + Vector2(float(dir_x) * ahead, -PROBE_LIFT)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, PROBE_DEPTH), body.collision_mask, [body.get_rid()])
	return not space.intersect_ray(query).is_empty()


## dir_x 쪽으로 낭떠러지나 벽을 만나지 않고 실제로 갈 수 있는 거리(px)를 잽니다. 최대 max_dist.
## front는 몸 가운데에서 바닥 검사 지점까지의 거리(몸 반폭 + 여유)입니다.
static func clear_distance(body: CharacterBody2D, dir_x: int, max_dist: float, front: float) -> float:
	var reach := max_dist
	# 벽: 바닥에 스치지 않게 2px 띄운 몸을 옆으로 밀어 봅니다.
	var hit := KinematicCollision2D.new()
	if body.test_move(body.global_transform.translated(Vector2(0.0, -2.0)), Vector2(float(dir_x) * max_dist, 0.0), hit):
		reach = minf(reach, absf(hit.get_travel().x))
	# 바닥: 앞으로 가며 발밑이 끊기는 곳을 찾습니다.
	var safe := 0.0
	var d := 0.0
	while true:
		if not has_floor_at(body, dir_x, d + front):
			return safe
		safe = d
		if d >= reach:
			return safe
		d = minf(d + SCAN_STEP, reach)
	return safe
