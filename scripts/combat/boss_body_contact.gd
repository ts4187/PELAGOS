extends Area2D
class_name BossBodyContact

## 보스 몸 충돌 판정 (7-3 A-4). 각 보스 씬의 BodyContact(Area2D) 노드에 붙입니다.
## 플레이어가 보스 몸과 겹쳐 있으면 매 물리 프레임마다 아래 3규칙 중 하나를 적용합니다.
##   1) 플레이어가 대시 중         → 아무것도 안 함 (그대로 통과)
##   2) 보스가 공격 중(is_attacking) → 플레이어 체력 -1 (무적 시간은 플레이어 쪽 규칙을 따름)
##   3) 그 밖(서 있음·자세·빈틈)    → 다치지 않고 보스 중심 반대쪽으로 220px/초, 0.12초 밀어냄
## 보스는 is_attacking() -> bool 함수를 가지고 있어야 합니다. (없으면 항상 "공격 아님"으로 봅니다)
## 씬 설정: collision_layer = 0, collision_mask = 2 (플레이어 몸만 감지)

const PUSH_SPEED := 220.0
const PUSH_TIME := 0.12

## 이 판정이 속한 보스. 비워 두면 부모 노드를 보스로 씁니다.
@export var boss_path: NodePath

var last_result: String = ""   # 마지막으로 적용한 규칙 ("dash_pass" / "damage" / "push" / "") — 자동 검사용


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false


func get_boss() -> Node:
	if not boss_path.is_empty():
		var n := get_node_or_null(boss_path)
		if n != null:
			return n
	return get_parent()


## 이 판정 모양의 가운데(월드 좌표). 밀어낼 방향을 정할 때 씁니다.
func get_body_center() -> Vector2:
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null:
		return shape.global_position
	return global_position


func _physics_process(_delta: float) -> void:
	last_result = ""
	var boss := get_boss()
	if boss == null or bool(boss.get("is_defeated")):
		return
	for body in get_overlapping_bodies():
		if body == boss or not body.has_method("apply_player_damage"):
			continue
		last_result = resolve_contact(body)


## 플레이어 한 명과 겹쳤을 때 규칙을 적용하고 어떤 규칙이었는지 돌려줍니다.
## (자동 검사에서 물리 겹침 없이 바로 부를 수 있도록 따로 떼어 둡니다)
func resolve_contact(player: Node) -> String:
	var boss := get_boss()
	if boss == null or bool(boss.get("is_defeated")):
		return ""
	if player.has_method("is_dashing") and bool(player.call("is_dashing")):
		return "dash_pass"
	var attacking := boss.has_method("is_attacking") and bool(boss.call("is_attacking"))
	if attacking:
		player.call("apply_player_damage", 1)
		return "damage"
	var dir_x := 0.0
	if player is Node2D:
		dir_x = signf((player as Node2D).global_position.x - get_body_center().x)
	if dir_x == 0.0:
		dir_x = -1.0 if (player.get("facing") != null and int(player.get("facing")) > 0) else 1.0
	if player.has_method("apply_boss_push"):
		player.call("apply_boss_push", dir_x * PUSH_SPEED, PUSH_TIME)
	return "push"
