extends SceneTree

## Phase 7-12 보스방 1.3배 확대 프레이밍 헤드리스 검증:
## 보스방 6곳 각각 입장 직후(physics_frame 2프레임)에 대해
## 1) Camera2D.zoom이 PLAY_ZOOM(1.3, 1.3)인지 확인
## 2) 보스 가로 범위(boss.x ± 80)가 화면 사각형 안에 있는지 확인
## 3) 주인공 가로 범위(player.x ± 30)가 화면 사각형 안에 있는지 확인
## 4) 방 이름, 보스 x, 주인공 x, 화면 왼쪽/오른쪽 끝을 출력

const PLAY_ZOOM := Vector2(1.3, 1.3)  # Phase 7-12 놀이 화면 배율
const BOSS_HALF_WIDTH := 80.0
const PLAYER_HALF_WIDTH := 30.0

const BOSS_ROOMS := [
	{"name": "Z01Room05Boss", "path": "res://scenes/rooms/pelagos/Z01Room05Boss.tscn", "boss_node": "WaveBoss"},
	{"name": "Z04Room04Boss", "path": "res://scenes/rooms/pelagos/Z04Room04Boss.tscn", "boss_node": "CoraliaBoss"},
	{"name": "Z05Room04Boss", "path": "res://scenes/rooms/pelagos/Z05Room04Boss.tscn", "boss_node": "PelagiaBoss"},
	{"name": "Z08Room04Boss", "path": "res://scenes/rooms/pelagos/Z08Room04Boss.tscn", "boss_node": "AurelBoss"},
	{"name": "Z09Room04Boss", "path": "res://scenes/rooms/pelagos/Z09Room04Boss.tscn", "boss_node": "NereaBoss"},
	{"name": "Z13Room04Boss", "path": "res://scenes/rooms/pelagos/Z13Room04Boss.tscn", "boss_node": "OrkanosBoss"},
]

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		print("[FAIL] %s" % label)


func _run_all() -> void:
	print("=== PELAGOS Phase 7-12 Zoom Framing Verification ===")
	await process_frame

	var gs := root.get_node_or_null("GameState")
	_check(gs != null, "GameState autoload loaded")
	if gs == null:
		print("=== Phase 7-12 Verify Summary: %d passed, %d failed ===" % [_passed, _failed])
		quit(1)
		return

	# 보스가 살아 있는 새 여정 상태로 6개 보스방을 차례로 검사한다.
	gs.call("start_new_journey", 3)

	for spec in BOSS_ROOMS:
		var room_name: String = str(spec["name"])
		var scene_path: String = str(spec["path"])
		var boss_node_name: String = str(spec["boss_node"])

		var packed := load(scene_path) as PackedScene
		if packed == null:
			_check(false, "%s: 씬 로드 실패 (%s)" % [room_name, scene_path])
			continue

		var room := packed.instantiate()
		root.add_child(room)
		# 입장 직후 카메라 초기화·보스 당김이 반영되도록 physics_frame 2번 대기한다.
		await physics_frame
		await physics_frame

		var cam := room.get_node_or_null("Camera2D") as Camera2D
		var boss := room.get_node_or_null(boss_node_name) as Node2D
		var player := room.get_node_or_null("Player") as Node2D

		_check(cam != null, "%s: Camera2D 존재" % room_name)
		_check(boss != null, "%s: %s 존재" % [room_name, boss_node_name])
		_check(player != null, "%s: Player 존재" % room_name)

		if cam != null and boss != null and player != null:
			var zoom_ok: bool = cam.zoom.is_equal_approx(PLAY_ZOOM)
			_check(zoom_ok, "%s: Camera2D.zoom ~= (1.3, 1.3) (actual=%s)" % [room_name, str(cam.zoom)])

			var safe_zx: float = maxf(cam.zoom.x, 0.001)
			var safe_zy: float = maxf(cam.zoom.y, 0.001)
			var half_w: float = 640.0 / safe_zx
			var half_h: float = 360.0 / safe_zy
			var cam_center: Vector2 = cam.global_position
			var view_left: float = cam_center.x - half_w
			var view_right: float = cam_center.x + half_w
			var boss_x: float = boss.global_position.x
			var player_x: float = player.global_position.x

			print("[INFO] %s: boss=%s(x=%.1f), player_x=%.1f, view_x=[%.1f, %.1f], half=(%.1f, %.1f)" % [
				room_name, boss_node_name, boss_x, player_x, view_left, view_right, half_w, half_h
			])

			var boss_in_view: bool = (boss_x - BOSS_HALF_WIDTH >= view_left) and (boss_x + BOSS_HALF_WIDTH <= view_right)
			_check(boss_in_view, "%s: 보스 x±80 [%.1f, %.1f] 화면 안 [%.1f, %.1f]" % [
				room_name, boss_x - BOSS_HALF_WIDTH, boss_x + BOSS_HALF_WIDTH, view_left, view_right
			])

			var player_in_view: bool = (player_x - PLAYER_HALF_WIDTH >= view_left) and (player_x + PLAYER_HALF_WIDTH <= view_right)
			_check(player_in_view, "%s: 주인공 x±30 [%.1f, %.1f] 화면 안 [%.1f, %.1f]" % [
				room_name, player_x - PLAYER_HALF_WIDTH, player_x + PLAYER_HALF_WIDTH, view_left, view_right
			])

		var bp := root.get_node_or_null("BulletPool")
		if bp:
			bp.call("clear_active")
		room.queue_free()
		await process_frame

	gs.call("delete_slot", 3)

	print("=== Phase 7-12 Verify Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
