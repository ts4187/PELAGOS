extends SceneTree

## Phase 7-14 첫 구역 8개 방 플레이 재설계 검증 (1차: 배치·길·가시·적·노틸라크)
##
## "재미없는 옛 상태로 되돌아가면 실패"하는 테스트다. 기대값은 모두 기획 문서에서 온다.
##   - 좌표: 기획/7-14 첫 구역 8개 방 플레이 재설계/배치 좌표.json (여기에 숫자를 옮겨 적지 않고 파일을 직접 읽는다)
##   - 도착 지점: 기획서 §4-2 / 합격 값: 검수-QA 지시서 §3
## 노드 이름 대신 실제 충돌 모양·위치·물리로 확인한다. 그래서 개발 파트가 노드 이름을 바꿔도 뜻이 달라지지 않는다.
##
## 실행 (봇이 수백 초를 놀아야 하므로 --fixed-fps 60으로 실제 시간보다 빠르게 돌린다):
##   HOME="$(mktemp -d)" godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/verify_phase7_14_zone1_replay.gd
## 일부만 실행: 끝에  -- --only=layout,route  를 붙인다. 이름은 SECTIONS 참고.
##
## 플레이 관문에서 디렉터가 확인할 항목(기획서 §5-2·3)은 불합격으로 만들지 않고 [대기] 줄에 실제 값만 적는다:
##   노틸라크 이동 범위 480/320~1100, 무거운 파도 방패 앞 근접 50%

const LAYOUT_PATH := "res://기획/7-14 첫 구역 8개 방 플레이 재설계/배치 좌표.json"
const SECTIONS := ["layout", "spawns", "right_bot", "route", "spikes", "bench", "enemies", "boss_move", "boss_mash", "boss_dodge", "pixel"]
const ZONE1_ROOMS := ["z00_01", "z00_02", "z01_01", "z01_02", "z01_03", "z01_04", "z01_05", "z01_06"]

const DT := 1.0 / 60.0
const EPS := 0.01               # 좌표 오차 0px (소수점 계산 오차만 허용)
const FEET := 18.0              # 주인공 원점에서 발밑까지 (Player.tscn 충돌 22x42, 가운데 y=-3)
const SPAWN_LIFT := 45.0        # 도착 지점 Marker2D의 y = 바닥 y - 45 (기획서 §4-2)
const ONE_WAY_MAX_THICK := 40.0 # 두께 40 이하는 뚫고 올라가는 발판
const SPIKE_HEIGHT := 40.0      # 가시 판정 높이 (월드 지시서 §5)
const NORMAL_ENEMY_TOTAL := 13

const ENEMY_SCRIPTS := {
	"피로의 그림자": "fatigue_shadow.gd",
	"무거운 파도": "heavy_wave.gd",
	"예고 없는 소모": "sudden_drain.gd",
	"노틸라크": "wave_boss.gd",
}
const ENEMY_SCENES := {
	"피로의 그림자": "res://scenes/enemies/FatigueShadow.tscn",
	"무거운 파도": "res://scenes/enemies/HeavyWave.tscn",
	"예고 없는 소모": "res://scenes/enemies/SuddenDrain.tscn",
}
# 물건 이름 → [x를 재는 노드, 바닥을 재는 노드, 그림 가운데에서 바닥까지 거리(방 코드 상수 이름 또는 숫자)]
const OBJECT_NODES := {
	"오르페": ["PelagosNpc_orphe", "PelagosNpc_orphe", 0.0],
	"세레나": ["PelagosNpc_serena", "PelagosNpc_serena", 0.0],
	"카일": ["PelagosNpc_kyle_hub", "PelagosNpc_kyle_hub", 0.0],
	"벤치": ["BenchArea", "GothicProps/DeepSeaBenchSprite", "INKCEL_BENCH_FOOT"],
	"새 벤치": ["BenchArea", "GothicProps/DeepSeaBenchSprite", "INKCEL_BENCH_FOOT"],
	"유리 보관장": ["GothicProps/HarborGlassArchive", "GothicProps/HarborGlassArchive", "INKCEL_ARCHIVE_FOOT"],
	"비석": ["GlassTablet", "GlassTablet", "INKCEL_TABLET_FOOT"],
	"기억 조각": ["MemoryFragmentHub", "GothicProps/MemoryShrinePedestal_0", 20.0],
	"최종 봉인문": ["GothicProps/FinalSealDoor", "GothicProps/FinalSealDoor", "INKCEL_SEAL_DOOR_FOOT"],
	"지름길 레버": ["ShortcutLever", "ShortcutLever/LeverSprite", "INKCEL_LEVER_FOOT"],
}
# 기획서 §4-2: 방 → 도착 지점 이름 → (x, 바닥 y)
const SPAWNS := {
	"z00_01": {"DefaultSpawn": Vector2(150, 585), "FromLeft": Vector2(150, 585), "FromRight": Vector2(1830, 585), "BenchSpawn": Vector2(480, 585)},
	"z00_02": {"DefaultSpawn": Vector2(90, 300), "FromLeft": Vector2(90, 300), "FromBottom": Vector2(800, 1220)},
	"z01_01": {"DefaultSpawn": Vector2(310, 270), "FromTop": Vector2(310, 270), "FromRight": Vector2(2310, 690), "FromBottom": Vector2(2150, 690)},
	"z01_02": {"DefaultSpawn": Vector2(900, 280), "FromTop": Vector2(900, 280), "FromLeft": Vector2(90, 920), "FromRight": Vector2(1830, 920), "FromBottom": Vector2(1640, 920), "FromDoor": Vector2(960, 920)},
	"z01_03": {"DefaultSpawn": Vector2(1190, 585), "FromRight": Vector2(1190, 585), "FromBottom": Vector2(820, 545), "BenchSpawn": Vector2(220, 585)},
	"z01_04": {"DefaultSpawn": Vector2(90, 700), "FromLeft": Vector2(90, 700), "FromRight": Vector2(2790, 640), "BenchSpawn": Vector2(2580, 640)},
	"z01_05": {"DefaultSpawn": Vector2(120, 585), "FromLeft": Vector2(120, 585), "FromBottom": Vector2(500, 585)},
	"z01_06": {"DefaultSpawn": Vector2(1100, 220), "FromTop": Vector2(1100, 220), "FromLeft": Vector2(90, 900)},
}
const TOP_EXIT_Y := {"z01_01": 110.0, "z01_02": 120.0, "z01_06": 60.0}
const GATE_WIDTH := {"z01_02": 140.0, "z01_05": 112.0}
const CAMERA_BOTTOM_KEEP := {"z01_03": 629, "z01_05": 629}  # 나머지 6개 방은 방 높이 그대로
# 내려가기만 하는 방(기획서 §4-2 아래 설명): 바닥에서 위 출구로 되돌아가는 길은 보지 않고, 도착한 돌에서 닿는지만 본다
const ONE_WAY_DOWN_ROOMS := ["z01_06"]
const EXIT_NODES := {"왼쪽": "LeftExit", "오른쪽": "RightExit", "위": "TopExit", "아래": "BottomExit"}
const EXIT_TARGETS := {"왼쪽": "left_target_room", "오른쪽": "right_target_room", "위": "top_target_room", "아래": "bottom_target_room"}

# 길 확인: [방, 도착 지점, 나갈 출구, 중간에 딛는 곳들(x, 바닥 y), 대시가 필요한 구간 번호(-1이면 없음), 지름길을 연 상태인지]
const ROUTES := [
	# --- 대시 없이: 시작부터 노틸라크까지 ---
	["z00_01", "DefaultSpawn", "오른쪽", [[710, 535], [950, 500], [1150, 650], [1500, 585]], -1, false],
	["z00_02", "FromLeft", "아래", [[730, 400], [500, 610], [950, 900], [610, 1010], [290, 1110], [520, 1220]], -1, false],
	["z01_01", "FromTop", "오른쪽", [[670, 380], [950, 700], [1300, 700], [1900, 780], [2200, 690]], -1, false],
	["z01_04", "FromLeft", "오른쪽", [[530, 620], [1000, 620], [1400, 720], [1950, 640], [2280, 720], [2580, 640]], -1, false],
	# --- 대시 없이: 옆길과 되돌아가기 ---
	["z00_02", "FromBottom", "왼쪽", [[720, 1220], [520, 1220], [290, 1110], [610, 1010], [1000, 900], [570, 810], [200, 700], [590, 610], [1000, 500], [730, 400], [220, 300]], -1, false],
	["z01_01", "FromTop", "아래", [[670, 380], [950, 700], [1500, 700]], -1, false],
	["z01_01", "FromTop", "오른쪽", [[670, 380], [950, 700], [1150, 590], [1460, 500], [1900, 780], [2200, 690]], -1, false],  # 위쪽 안전한 길
	["z01_01", "FromBottom", "위", [[1900, 780], [1400, 700], [900, 700], [680, 590], [360, 490], [670, 380], [310, 270]], -1, false],
	["z01_01", "FromRight", "아래", [[1900, 780]], -1, false],
	["z01_02", "FromTop", "왼쪽", [[60, 920]], -1, false],
	["z01_02", "FromLeft", "위", [[350, 920], [550, 810], [240, 700], [570, 590], [900, 480], [1210, 380], [900, 280]], -1, false],
	["z01_02", "FromLeft", "오른쪽", [[1200, 920], [1700, 920]], -1, true],   # 지름길이 열리면 구멍도 열린다: 뛰어넘기
	["z01_02", "FromRight", "위", [[1700, 920], [1350, 810], [1000, 920], [350, 920], [550, 810], [240, 700], [570, 590], [900, 480], [1210, 380], [900, 280]], -1, true],
	["z01_03", "FromRight", "아래", [], -1, false],
	["z01_03", "FromRight", "오른쪽", [[820, 545], [220, 585], [820, 545], [1120, 585]], -1, false],
	["z01_04", "FromRight", "왼쪽", [[2280, 720], [1950, 640], [1400, 720], [1000, 620], [530, 620], [200, 700]], -1, false],
	["z01_05", "FromLeft", "왼쪽", [[300, 585]], -1, false],
	# --- 노틸라크를 이긴 뒤 (대시 있음): 귀환로를 지나 허브로 ---
	["z01_05", "FromLeft", "아래", [[400, 585]], -1, true],
	["z01_06", "FromTop", "왼쪽", [[930, 330], [400, 330], [90, 900]], 1, true],
	["z01_06", "FromTop", "왼쪽", [[930, 330], [650, 560], [825, 450], [930, 330], [400, 330], [90, 900]], 4, true],  # 틈에 빠졌다가 다시 올라온다
	["z01_06", "FromTop", "위", [], -1, true],
	["z01_06", "FromLeft", "왼쪽", [[1140, 900], [300, 900]], -1, true],  # 레버까지 갔다가 돌아온다
]

# 노틸라크 공격 5종. 코드 이름은 2번 파트가 정하므로 낱말로 알아본다.
# [뜻, 코드 이름에 들어갈 수 있는 낱말들, 예고 시간, 페이즈]
const BOSS_ATTACKS := {
	"throw": ["닻 던지기", ["throw", "thrust", "toss"], 0.8, 1],
	"slam": ["닻 내려찍기", ["slam", "smash"], 1.0, 1],
	"bubble": ["렌즈 물방울", ["bubble", "lens"], 0.8, 1],
	"chain": ["사슬 휘두르기", ["chain", "sweep", "whip"], 0.9, 2],
	"surge": ["수문 해일", ["surge", "flood", "sluice", "tide"], 1.0, 2],
}
const BOSS_HALF_W := 90.0
const MASH_FAST := 17  # 작살 세검 재사용 0.26초(16프레임)가 끝나자마자 다시 누름
const MASH_SLOW := 48  # 고치기 전 보스를 20.1초에 잡는 간격 (기획서 기준 측정 20.2초와 같은 빠르기)

var _passed: int = 0
var _failed: int = 0
var _skipped: int = 0
var _layout: Dictionary = {}
var _first_attack: String = ""


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, label: String) -> bool:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)
	return cond


func _hold(label: String) -> void:
	_skipped += 1
	print("[대기] %s" % label)


func _run_all() -> void:
	print("=== PELAGOS Phase 7-14 Zone 1 Replay Verification ===")
	await process_frame
	seed(714)
	_layout = load_layout()
	if not _check(_layout.size() == 8, "배치 좌표.json을 읽음 (방 %d개)" % _layout.size()):
		_finish()
		return

	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	for s: String in SECTIONS:
		if only.is_empty() or s in only:
			print("--- %s ---" % s)
			await call("_section_" + s)
	_finish()


func _finish() -> void:
	release_all()
	print("=== Phase 7-14 Verify Summary: %d passed, %d skipped, %d failed ===" % [_passed, _skipped, _failed])
	quit(0 if _failed == 0 else 1)


# =====================================================================
#  함께 쓰는 도구 (다른 테스트에서도 preload해서 쓴다)
# =====================================================================

## 배치 좌표.json → {방 id: 방 정보}. 파일이 없으면 빈 사전.
static func load_layout() -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(LAYOUT_PATH):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	if parsed is Dictionary:
		for r: Dictionary in (parsed as Dictionary).get("rooms", []):
			out[str(r["id"])] = r
	return out


## 노드 아래의 네모·동그라미 충돌 모양을 방 좌표 Rect2로 모은다. [{rect, one_way}]
static func shape_rects(body: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in body.get_children():
		if c is CollisionShape2D and not (c as CollisionShape2D).disabled:
			var cs := c as CollisionShape2D
			var size := Vector2.ZERO
			if cs.shape is RectangleShape2D:
				size = (cs.shape as RectangleShape2D).size
			elif cs.shape is CircleShape2D:
				size = Vector2.ONE * (cs.shape as CircleShape2D).radius * 2.0
			else:
				continue
			out.append({"rect": Rect2(cs.global_position - size * 0.5, size), "one_way": cs.one_way_collision})
		elif c is CollisionPolygon2D and not (c as CollisionPolygon2D).disabled:
			var cp := c as CollisionPolygon2D
			if cp.polygon.is_empty():
				continue
			var r := Rect2(cp.to_global(cp.polygon[0]), Vector2.ZERO)
			for p in cp.polygon:
				r = r.expand(cp.to_global(p))
			out.append({"rect": r, "one_way": cp.one_way_collision})
	return out


static func all_nodes(root_node: Node) -> Array[Node]:
	var out: Array[Node] = [root_node]
	for c in root_node.get_children():
		out.append_array(all_nodes(c))
	return out


static func is_spike_node(n: Node) -> bool:
	return n is CollisionObject2D and (n.is_in_group("pogoable") or "Spike" in str(n.name) or "Hazard" in str(n.name))


## 주인공이 딛거나 부딪히는 땅·발판만 모은다. 바깥 벽·보스 울타리·열고 닫는 문·가시는 뺀다.
static func solid_rects(room: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in all_nodes(room):
		if not (n is StaticBody2D) or ((n as StaticBody2D).collision_layer & 1) == 0 or is_spike_node(n):
			continue
		var nm := str(n.name)
		if "Wall" in nm or "Barrier" in nm or "Gate" in nm:
			continue
		out.append_array(shape_rects(n))
	return out


## 화면에 그려지는 그림의 네모들. 멀리 있는 배경(시차 층)과 화면 고정 층은 뺀다.
static func drawn_rects(node: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if node is ParallaxBackground or node is Parallax2D or node is CanvasLayer:
		return out
	if node is CanvasItem and not (node as CanvasItem).visible:
		return out
	if node is ColorRect or node is TextureRect or node is NinePatchRect:
		out.append((node as Control).get_global_rect())
	elif node is Sprite2D and (node as Sprite2D).texture != null:
		var spr := node as Sprite2D
		out.append(spr.get_global_transform() * spr.get_rect())
	elif node is Polygon2D and not (node as Polygon2D).polygon.is_empty():
		var poly := node as Polygon2D
		var r := Rect2(poly.to_global(poly.polygon[0] + poly.offset), Vector2.ZERO)
		for v in poly.polygon:
			r = r.expand(poly.to_global(v + poly.offset))
		out.append(r)
	for c in node.get_children():
		out.append_array(drawn_rects(c))
	return out


## 딛는 땅·돌 가운데 윗면에 그림이 없는 것 (투명한 땅). 윗면 6px 아래를 20px마다 찍어 본다.
static func undrawn_terrain(room: Node) -> Array[String]:
	var art := drawn_rects(room)
	var out: Array[String] = []
	for s in solid_rects(room):
		var r: Rect2 = s["rect"]
		var x := r.position.x + 4.0
		while x < r.end.x:
			var covered := false
			for a in art:
				covered = covered or a.has_point(Vector2(x, r.position.y + 6.0))
			if not covered:
				out.append("%s의 x=%.0f" % [str(r), x])
				break
			x += 20.0
	return out


## 보이지 않는 가시. 가시 노드(또는 부모)가 스스로 그리거나, 그 자리에 그림이 있으면 보이는 것으로 친다.
static func undrawn_spikes(room: Node) -> Array[String]:
	var art := drawn_rects(room)
	var out: Array[String] = []
	for n in all_nodes(room):
		if not is_spike_node(n):
			continue
		var ok := false
		for host: Node in [n, n.get_parent()]:
			var sc := host.get_script() as Script
			if host != room and sc != null and (host as CanvasItem).is_visible_in_tree():
				for m in sc.get_script_method_list():
					ok = ok or m["name"] == "_draw"
		for s in shape_rects(n):
			for a in art:
				ok = ok or a.has_point((s["rect"] as Rect2).get_center())
		if not ok:
			out.append(str(n.name))
	return out


static func is_near(a: float, b: float, eps: float = EPS) -> bool:
	return absf(a - b) <= eps


## 두 발판 사이를 점프로 오를 수 있는지 계산 (점프 높이 약 140px, 가로 280px/s, 여유로 오름 120px까지).
static func can_hop(from: Rect2, to: Rect2) -> bool:
	var rise := from.position.y - to.position.y
	if rise > 120.5:
		return false
	var gap := maxf(0.0, maxf(to.position.x - from.end.x, from.position.x - to.end.x))
	var t := (645.0 + sqrt(645.0 * 645.0 - 4.0 * 740.0 * rise)) / 1480.0
	return gap <= 280.0 * t


## 위 출구가 점프로 닿는지: 출구 바로 아래 발판을 찾고, 그 발판까지 바닥에서 한 칸씩 오를 수 있는지 본다.
## 이름(PlatformClimb1 등)을 보지 않는다. 문제가 없으면 빈 글자를 돌려준다.
static func top_exit_problem(room: Node, room_height: float, from_floor: bool = true) -> String:
	var exit_area := room.get_node_or_null("TopExit") as Area2D
	if exit_area == null:
		return "TopExit 없음"
	var er: Rect2 = shape_rects(exit_area)[0]["rect"]
	var tops: Array[Rect2] = []
	for s in solid_rects(room):
		tops.append(s["rect"])
	var goal := -1
	for i in tops.size():
		var under := tops[i].position.x <= er.get_center().x and tops[i].end.x >= er.get_center().x
		if under and tops[i].position.y > er.position.y and (goal < 0 or tops[i].position.y < tops[goal].position.y):
			goal = i
	if goal < 0:
		return "TopExit 아래에 발판이 없음"
	# 점프하면 머리가 발판 윗면보다 140 + 몸 높이 42만큼 위까지 간다
	if tops[goal].position.y - 182.0 > er.end.y:
		return "맨 위 발판(y=%.0f)에서 점프해도 출구 아랫변(y=%.0f)에 닿지 않음" % [tops[goal].position.y, er.end.y]
	if not from_floor:
		return ""
	var seen := {}
	var queue: Array[int] = []
	for i in tops.size():
		if tops[i].end.y >= room_height - 1.0:
			seen[i] = true
			queue.append(i)
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		for j in tops.size():
			if not seen.has(j) and can_hop(tops[cur], tops[j]):
				seen[j] = true
				queue.append(j)
	return "" if seen.has(goal) else "바닥에서 맨 위 발판(y=%.0f)까지 오르는 길이 끊김" % tops[goal].position.y


## 아래 출구가 실제 구멍 안에 있는지: 구멍 폭 96px 이상, 출구 가운데 위로 막는 땅 0. 문제가 없으면 빈 글자.
static func bottom_exit_problem(room: Node, room_width: float) -> String:
	var exit_area := room.get_node_or_null("BottomExit") as Area2D
	if exit_area == null:
		return "BottomExit 없음"
	var er: Rect2 = shape_rects(exit_area)[0]["rect"]
	var x := er.get_center().x
	var left := 0.0
	var right := room_width
	for s in solid_rects(room):
		var r: Rect2 = s["rect"]
		if r.end.y < er.position.y:
			continue  # 구멍보다 한참 위에 떠 있는 발판
		if r.position.x < x and r.end.x > x:
			return "BottomExit(x=%.0f) 자리를 땅이 막고 있음" % x
		if r.end.x <= x:
			left = maxf(left, r.end.x)
		else:
			right = minf(right, r.position.x)
	return "" if right - left >= 96.0 else "구멍 폭 %.0fpx (96px 이상이어야 함)" % (right - left)


static func release_all() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "jump", "dash", "melee", "shoot"]:
		Input.action_release(a)


static func _steer(dir: int) -> void:
	if dir > 0:
		Input.action_press("move_right")
		Input.action_release("move_left")
	elif dir < 0:
		Input.action_press("move_left")
		Input.action_release("move_right")
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")


## 물리 1프레임을 보내고, 타격 멈춤·슬로모션은 바로 푼다.
## (멈춤은 실제 시계로 재므로 빨리 돌리는 봇에서는 수백 프레임으로 늘어난다)
static func tick(tree: SceneTree) -> void:
	await tree.physics_frame
	if Engine.time_scale < 1.0:
		tree.root.get_node("HitFeel").call("reset_effects")


## 방을 띄우고 주인공을 도착 지점에 세운다. 출구에 닿아도 방이 넘어가지 않게 목적지를 비우고, 닿은 사실만 hits에 적는다.
## 돌려주는 값: {room, player, hits: {출구 이름: true}, targets: {출구 이름: 목적지}}
static func open_room(tree: SceneTree, room_id: String, spawn: String, with_enemies: bool = false) -> Dictionary:
	var rm := tree.root.get_node("RoomManager")
	rm.set("pending_spawn_name", spawn)
	var room: Node2D = (load(str(rm.call("get_room_scene_path", room_id))) as PackedScene).instantiate()
	if not with_enemies:
		for n in room.get_children():
			var sc := n.get_script() as Script
			if sc != null and sc.resource_path.get_file() in ENEMY_SCRIPTS.values():
				room.remove_child(n)
				n.free()
	tree.root.add_child(room)
	rm.set("pending_spawn_name", "DefaultSpawn")
	var player := room.get_node("Player") as CharacterBody2D
	var hits := {}
	var targets := {}
	for side: String in EXIT_NODES:
		var prop: String = EXIT_TARGETS[side]
		targets[side] = str(room.get(prop)) if room.get(prop) != null else ""
		room.set(prop, "")
		var area := room.get_node_or_null(str(EXIT_NODES[side])) as Area2D
		if area != null:
			area.body_entered.connect(func(b: Node) -> void:
				if b == player:
					hits[side] = true
			)
	await tree.physics_frame
	return {"room": room, "player": player, "hits": hits, "targets": targets}


static func close_room(tree: SceneTree, ctx: Dictionary) -> void:
	release_all()
	tree.root.get_node("BulletPool").call("clear_active")
	tree.root.get_node("HitFeel").call("reset_effects")
	(ctx["room"] as Node).queue_free()
	tree.paused = false
	await tree.process_frame


## 실제 키 입력으로 (tx, 바닥 ty)까지 간다. 턱·벽·구덩이가 있으면 사람처럼 뛴다. stop에 뭔가 적히면(출구에 닿음) 바로 성공.
## ty >= 9000 이면 "그 자리에서 아래로 떨어지기", ty <= 0 이면 "그 자리에서 위로 뛰기".
static func go_to(tree: SceneTree, player: CharacterBody2D, tx: float, ty: float, stop: Dictionary, stop_key: String = "", use_dash: bool = false, max_frames: int = 420) -> bool:
	var dashed := false
	var held := 0  # 점프 키를 누르고 있은 프레임 수. 너무 빨리 떼면 낮게 뛴다
	for _f in max_frames:
		await tick(tree)
		if stop_key != "" and stop.has(stop_key):
			release_all()
			return true
		var feet := player.global_position.y + FEET
		var dx := tx - player.global_position.x
		var on_floor := player.is_on_floor()
		if on_floor and absf(feet - ty) <= 2.0 and absf(dx) <= 12.0:
			release_all()
			return true
		var dir := 0 if absf(dx) <= 6.0 else (1 if dx > 0.0 else -1)
		_steer(dir)
		if on_floor:
			dashed = false
			Input.action_release("dash")
			var want := feet - ty > 4.0 and absf(dx) <= 230.0
			if dir != 0 and player.is_on_wall():
				want = true
			if dir != 0 and ty < 9000.0:
				# 바로 앞이 목표 높이까지 텅 비어 있으면 구덩이다 → 끝에서 뛴다
				var from := Vector2(player.global_position.x + dir * 6.0, feet - 4.0)
				var q := PhysicsRayQueryParameters2D.create(from, Vector2(from.x, maxf(feet, ty) + 8.0), 1, [player.get_rid()])
				var space := player.get_world_2d().direct_space_state
				if space.intersect_ray(q).is_empty():
					want = true
					if ty > feet + 4.0:
						# 내려가는 길: 그냥 걸어 떨어져도 목표 높이에 내려서면 뛰지 않는다
						var land_x := from.x + dir * 280.0 * sqrt(2.0 * (ty - feet) / 1480.0)
						var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(land_x, from.y), Vector2(land_x, ty + 8.0), 1, [player.get_rid()]))
						want = hit.is_empty() or absf(float(hit["position"].y) - ty) > 2.0
			if Input.is_action_pressed("jump"):
				held += 1
				if held > 3:
					Input.action_release("jump")
			elif want:
				held = 0
				Input.action_press("jump")
		else:
			if player.velocity.y >= 0.0:
				Input.action_release("jump")
			if use_dash and not dashed and player.velocity.y > -60.0 and absf(dx) > 60.0:
				dashed = true
				Input.action_press("dash")
	release_all()
	return false


## 출구로 나간다. 옆 출구는 끝까지 걷고, 위는 뛰고, 아래는 구멍으로 떨어진다.
static func leave_by(tree: SceneTree, ctx: Dictionary, side: String) -> bool:
	var area := (ctx["room"] as Node).get_node_or_null(str(EXIT_NODES[side])) as Area2D
	if area == null:
		return false
	var r: Rect2 = shape_rects(area)[0]["rect"]
	var player := ctx["player"] as CharacterBody2D
	var ty := player.global_position.y + FEET
	if side == "위":
		ty = 0.0
	elif side == "아래":
		ty = 9999.0
	return await go_to(tree, player, r.get_center().x, ty, ctx["hits"], side)


## 길 하나를 처음부터 끝까지 가 본다. 성공이면 "ok", 아니면 어디서 막혔는지.
## (도중에 오류로 끊기면 빈 글자가 돌아오므로, 빈 글자는 성공으로 치지 않는다)
static func run_route(tree: SceneTree, route: Array) -> String:
	var gs := tree.root.get_node("GameState")
	gs.call("start_new_journey", 3)
	if bool(route[5]):
		gs.call("mark_boss_defeated", "z01_nautilarch")
		gs.call("unlock_tide_dash")
		gs.call("open_shortcut", "z01_06_to_hub")
		gs.call("open_shortcut", "z05_01_to_hub")
	var ctx: Dictionary = await open_room(tree, route[0], route[1])
	var player := ctx["player"] as CharacterBody2D
	var problem := ""
	if str(route[0]) == "z01_05" and not bool(route[5]):
		# 보스를 뺀 방이라 울타리가 닫혀 있다. 길만 보려고 연다.
		var barrier := (ctx["room"] as Node).get_node_or_null("LeftBarrier") as StaticBody2D
		if barrier != null:
			barrier.collision_layer = 0
	for _i in 40:
		await tick(tree)
	player.set("input_locked", false)
	var points: Array = route[3]
	for i in points.size():
		if not await go_to(tree, player, float(points[i][0]), float(points[i][1]), {}, "", i == int(route[4])):
			problem = "(%d, %d)로 가다 막힘, 멈춘 곳 (%.0f, %.0f)" % [points[i][0], points[i][1], player.global_position.x, player.global_position.y + FEET]
			break
	if problem == "" and not await leave_by(tree, ctx, route[2]):
		problem = "%s 출구에 닿지 못함, 멈춘 곳 (%.0f, %.0f)" % [route[2], player.global_position.x, player.global_position.y + FEET]
	if problem == "" and int(gs.get("hp")) < int(gs.get("max_hp")):
		problem = "길에서 다침 (체력 %d)" % int(gs.get("hp"))
	await close_room(tree, ctx)
	return "ok" if problem == "" else problem


# =====================================================================
#  1·2. 배치 좌표, 딛는 높이
# =====================================================================

func _section_layout() -> void:
	var gs := root.get_node("GameState")
	gs.call("start_new_journey", 3)
	var enemy_total := 0
	for rid: String in ZONE1_ROOMS:
		var spec: Dictionary = _layout[rid]
		var w := float(spec["width"])
		var h := float(spec["height"])
		var ctx: Dictionary = await open_room(self, rid, "DefaultSpawn", true)
		var room := ctx["room"] as Node2D
		_check(is_near(float(room.get("room_width")), w) and is_near(float(room.get("room_height")), h),
			"%s 방 크기 %dx%d (실제 %sx%s)" % [rid, w, h, str(room.get("room_width")), str(room.get("room_height"))])

		# 땅과 떠 있는 돌: 빠진 것도, 문서에 없는 것도 없어야 한다
		var solids := solid_rects(room)
		var used := {}
		var missing: Array[String] = []
		for g: Array in spec["ground"]:
			var i := _find_solid(solids, float(g[0]), float(g[1]), float(g[2]), h - float(g[2]), true)
			if i < 0:
				missing.append("땅 %d~%d y%d" % [g[0], g[1], g[2]])
			used[i] = true
		for p: Array in spec["platforms"]:
			var i := _find_solid(solids, float(p[0]), float(p[1]), float(p[2]), float(p[3]), false)
			if i < 0:
				missing.append("돌 %d~%d y%d 두께%d" % [p[0], p[1], p[2], p[3]])
			elif bool(solids[i]["one_way"]) != (float(p[3]) <= ONE_WAY_MAX_THICK):
				missing.append("돌 %d~%d y%d 뚫고 오르기 설정이 반대" % [p[0], p[1], p[2]])
			used[i] = true
		var extra: Array[String] = []
		for i in solids.size():
			if not used.has(i):
				extra.append(str(solids[i]["rect"]))
		_check(missing.is_empty(), "%s 땅 %d개·떠 있는 돌 %d개 오차 0px (틀린 것: %s)" % [rid, spec["ground"].size(), spec["platforms"].size(), ", ".join(missing)])
		_check(extra.is_empty(), "%s 문서에 없는 땅·발판 0개 (남은 것: %s)" % [rid, ", ".join(extra)])

		# 가시
		var spikes := find_spikes(room)
		var bad_spikes: Array[String] = []
		for s: Array in spec["spikes"]:
			var want := Rect2(float(s[0]), float(s[2]) - SPIKE_HEIGHT, float(s[1]) - float(s[0]), SPIKE_HEIGHT)
			var ok := false
			for r in spikes:
				ok = ok or (is_near(r.position.x, want.position.x) and is_near(r.end.x, want.end.x) and is_near(r.position.y, want.position.y) and is_near(r.end.y, want.end.y))
			if not ok:
				bad_spikes.append("%d~%d y%d" % [s[0], s[1], s[2]])
		_check(bad_spikes.is_empty() and (spikes.is_empty() == (spec["spikes"] as Array).is_empty()),
			"%s 가시 %d곳 자리·높이 40px (틀린 것: %s, 찾은 판정: %s)" % [rid, spec["spikes"].size(), ", ".join(bad_spikes), str(spikes)])

		enemy_total += _check_enemies(rid, spec, room)
		_check_objects(rid, spec, room)
		_check_exits(rid, spec, room, ctx["targets"])
		_check_walls_and_camera(rid, room, w, h)

		# 딛는 높이의 가짓수 (가시 구덩이 바닥은 딛는 곳이 아니므로 뺀다)
		var heights := {}
		for s in solids:
			var r: Rect2 = s["rect"]
			var is_pit := false
			for sp in spikes:
				is_pit = is_pit or (is_near(r.position.y, sp.end.y, 1.0) and r.position.x >= sp.position.x - 12.0 and r.end.x <= sp.end.x + 12.0)
			if not is_pit:
				heights[roundi(r.position.y)] = true
		var need := 2 if rid in ["z01_03", "z01_05"] else 3
		var hs := heights.keys()
		hs.sort()
		_check(hs.size() >= need, "%s 딛는 높이 %d종 이상 (실제 %d종 %s)" % [rid, need, hs.size(), str(hs)])
		await close_room(self, ctx)
	_check(enemy_total == NORMAL_ENEMY_TOTAL, "8개 방 일반 적 합계 %d마리 (실제 %d)" % [NORMAL_ENEMY_TOTAL, enemy_total])


func _find_solid(solids: Array[Dictionary], x0: float, x1: float, top: float, thick: float, to_bottom: bool) -> int:
	for i in solids.size():
		var r: Rect2 = solids[i]["rect"]
		if not (is_near(r.position.x, x0) and is_near(r.end.x, x1) and is_near(r.position.y, top)):
			continue
		if (to_bottom and r.size.y >= thick - EPS and not bool(solids[i]["one_way"])) or (not to_bottom and is_near(r.size.y, thick)):
			return i
	return -1


static func find_spikes(room: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n in all_nodes(room):
		if not is_spike_node(n):
			continue
		for s in shape_rects(n):
			if not (s["rect"] in out):
				out.append(s["rect"])
	return out


func _check_enemies(rid: String, spec: Dictionary, live_room: Node2D) -> int:
	# 적은 켜지자마자 걸어 다니므로, 씬 파일에 저장된 자리를 읽는다
	var raw: Node = (load(live_room.scene_file_path) as PackedScene).instantiate()
	var found: Array[Dictionary] = []
	for n in all_nodes(raw):
		var sc := n.get_script() as Script
		if n is Node2D and sc != null and sc.resource_path.get_file() in ENEMY_SCRIPTS.values():
			found.append({"kind": ENEMY_SCRIPTS.find_key(sc.resource_path.get_file()), "pos": (n as Node2D).position})
	raw.free()
	var normal := 0
	for f in found:
		normal += 0 if f["kind"] == "노틸라크" else 1
	var want: Array = spec["enemies"]
	var wrong: Array[String] = []
	for e: Array in want:
		var ok := false
		for f in found:
			var p: Vector2 = f["pos"]
			# 노틸라크 원점은 몸 가운데라 x만 맞춘다. 발밑은 아래에서 따로 본다
			ok = ok or (f["kind"] == e[0] and is_near(p.x, float(e[1])) and (e[0] == "노틸라크" or is_near(p.y, float(e[2]))))
		if not ok:
			wrong.append("%s (%d, %d)" % [e[0], e[1], e[2]])
	_check(wrong.is_empty() and found.size() == want.size(), "%s 적 %d마리 자리 오차 0px (틀린 것: %s, 실제: %s)" % [rid, want.size(), ", ".join(wrong), str(found)])
	var boss := live_room.get_node_or_null("WaveBoss")
	if boss != null:
		var foot: float = (shape_rects(boss)[0]["rect"] as Rect2).end.y
		_check(absf(foot - 585.0) <= 10.5, "%s 노틸라크 발밑이 바닥 585에서 10px 안 (실제 %.1f)" % [rid, foot])
	return normal


func _check_objects(rid: String, spec: Dictionary, room: Node2D) -> void:
	var consts: Dictionary = {}
	var sc := room.get_script() as Script
	while sc != null:
		consts.merge(sc.get_script_constant_map())
		sc = sc.get_base_script()
	var wrong: Array[String] = []
	for o: Array in spec["objects"]:
		var m: Array = OBJECT_NODES[o[0]]
		var nx := room.get_node_or_null(str(m[0])) as Node2D
		var ny := room.get_node_or_null(str(m[1])) as Node2D
		if nx == null or ny == null:
			wrong.append("%s 없음" % o[0])
			continue
		var foot: float = ny.global_position.y + (float(consts.get(m[2], 0.0)) if m[2] is String else float(m[2]))
		if not is_near(nx.global_position.x, float(o[1])) or not is_near(foot, float(o[2])):
			wrong.append("%s 기대 (%d, %d) 실제 (%.1f, %.1f)" % [o[0], o[1], o[2], nx.global_position.x, foot])
	_check(wrong.is_empty(), "%s 물건·인물 %d개 자리와 발밑 오차 0px (틀린 것: %s)" % [rid, spec["objects"].size(), ", ".join(wrong)])


func _check_exits(rid: String, spec: Dictionary, room: Node2D, targets: Dictionary) -> void:
	var wrong: Array[String] = []
	var want_sides := {}
	for e: Array in spec["exits"]:
		var side: String = str(e[0]).split(" ")[0]
		want_sides[side] = true
		if str(targets[side]) != str(e[3]):
			wrong.append("%s 목적지 %s (실제 %s)" % [side, e[3], targets[side]])
		var area := room.get_node_or_null(str(EXIT_NODES[side])) as Area2D
		if area == null:
			wrong.append("%s 출구 없음" % side)
			continue
		var r: Rect2 = shape_rects(area)[0]["rect"]
		match side:
			"왼쪽", "오른쪽":
				var edge_ok := r.position.x <= 36.5 and r.position.x >= -EPS if side == "왼쪽" else is_near(r.end.x, float(e[1]), 36.0)
				if not edge_ok or not is_near(r.size.x, 36.0) or not is_near(r.size.y, 200.0) or not is_near(r.end.y, float(e[2])):
					wrong.append("%s 판정 %s (폭 36·높이 200·아랫변 %d이어야 함)" % [side, str(r), e[2]])
			"위":
				if not is_near(r.get_center().x, float(e[1])) or not is_near(r.get_center().y, float(TOP_EXIT_Y[rid])):
					wrong.append("위 판정 가운데 %s (기대 %d, %.0f)" % [str(r.get_center()), e[1], TOP_EXIT_Y[rid]])
				var tp := top_exit_problem(room, float(spec["height"]), not rid in ONE_WAY_DOWN_ROOMS)
				if tp != "":
					wrong.append(tp)
			"아래":
				if not is_near(r.get_center().x, float(e[1])):
					wrong.append("아래 판정 x %.1f (기대 %d)" % [r.get_center().x, e[1]])
				var bp := bottom_exit_problem(room, float(spec["width"]))
				if bp != "":
					wrong.append(bp)
	for side: String in targets:
		if str(targets[side]) != "" and not want_sides.has(side):
			wrong.append("문서에 없는 %s 출구 → %s" % [side, targets[side]])
	_check(wrong.is_empty(), "%s 출구 %d개 자리·목적지 (틀린 것: %s)" % [rid, spec["exits"].size(), ", ".join(wrong)])


func _check_walls_and_camera(rid: String, room: Node2D, w: float, h: float) -> void:
	var covered := {"left": false, "right": false}
	for nm in ["LeftWall", "RightWall"]:
		var wall := room.get_node_or_null(nm)
		if wall == null:
			continue
		var r: Rect2 = shape_rects(wall)[0]["rect"]
		var full := r.position.y <= EPS and r.end.y >= h - EPS
		if is_near(r.end.x, 0.0):
			covered["left"] = full
		if is_near(r.position.x, w):
			covered["right"] = full
	_check(covered["left"] and covered["right"], "%s 양옆 벽이 방 높이 %d 전체를 막음" % [rid, h])
	var want_bottom: int = CAMERA_BOTTOM_KEEP.get(rid, int(h))
	var cam := room.get_node("Camera2D") as Camera2D
	_check(cam.limit_bottom == want_bottom and int(cam.get("bottom_limit_px")) == want_bottom, "%s 카메라 아래 한계 %d (실제 %d)" % [rid, want_bottom, cam.limit_bottom])
	if GATE_WIDTH.has(rid):
		var gate := room.get_node_or_null("BottomShaftGate") as StaticBody2D
		var gw := (shape_rects(gate)[0]["rect"] as Rect2).size.x if gate != null else -1.0
		_check(gate != null and is_near(gw, float(GATE_WIDTH[rid])) and gate.collision_layer == 1, "%s 닫힌 바닥 문 폭 %d (실제 %.0f)" % [rid, GATE_WIDTH[rid], gw])


# =====================================================================
#  도착 지점: 자리, 바로 다른 출구에 닿지 않음
# =====================================================================

func _section_spawns() -> void:
	root.get_node("GameState").call("start_new_journey", 3)
	for rid: String in ZONE1_ROOMS:
		var wrong: Array[String] = []
		for sname: String in SPAWNS[rid]:
			var want: Vector2 = SPAWNS[rid][sname]
			var ctx: Dictionary = await open_room(self, rid, sname)
			var marker := (ctx["room"] as Node).get_node_or_null("Spawns/" + sname) as Node2D
			if marker == null:
				wrong.append("%s 없음" % sname)
			elif not (is_near(marker.global_position.x, want.x) and is_near(marker.global_position.y, want.y - SPAWN_LIFT)):
				wrong.append("%s 기대 %s 실제 %s" % [sname, str(Vector2(want.x, want.y - SPAWN_LIFT)), str(marker.global_position)])
			var player := ctx["player"] as CharacterBody2D
			for _i in 60:
				await tick(self)
			if not player.is_on_floor() or absf(player.global_position.y + FEET - want.y) > 1.0:
				wrong.append("%s에서 발밑 %.0f에 섬 (기대 %.0f)" % [sname, player.global_position.y + FEET, want.y])
			if not (ctx["hits"] as Dictionary).is_empty():
				wrong.append("%s에 서자마자 출구에 닿음 %s" % [sname, str(ctx["hits"].keys())])
			await close_room(self, ctx)
		_check(wrong.is_empty(), "%s 도착 지점 %d곳: 자리, 안전하게 섬, 출구에 다시 닿지 않음 (틀린 것: %s)" % [rid, SPAWNS[rid].size(), "; ".join(wrong)])


# =====================================================================
#  3. 오른쪽 키만 누르는 봇
# =====================================================================

func _section_right_bot() -> void:
	root.get_node("GameState").call("start_new_journey", 3)
	var ctx: Dictionary = await open_room(self, "z00_01", "DefaultSpawn", true)
	var player := ctx["player"] as CharacterBody2D
	Input.action_press("move_right")
	var t := 0.0
	while t < 60.0 and not ctx["hits"].has("오른쪽"):
		await tick(self)
		t += DT
	_check(not ctx["hits"].has("오른쪽") and player.global_position.x > 200.0,
		"오른쪽 키만 누르는 봇은 60초 동안 z00_01을 못 빠져나감 (%.1f초, 멈춘 x=%.0f)" % [t, player.global_position.x])
	await close_room(self, ctx)


# =====================================================================
#  4. 지나가는 길
# =====================================================================

func _section_route() -> void:
	for route: Array in ROUTES:
		var problem := await run_route(self, route)
		var how := "대시 있음" if bool(route[5]) else "대시 없이"
		_check(problem == "ok", "길 %s %s → %s 출구 (%s)%s" % [route[0], route[1], route[2], how, "" if problem == "ok" else " — " + problem])

	# 320px 틈은 점프만으로 넘을 수 없어야 대시를 배우는 방이 된다
	var gs := root.get_node("GameState")
	gs.call("start_new_journey", 3)
	var ctx: Dictionary = await open_room(self, "z01_06", "FromTop")
	var player := ctx["player"] as CharacterBody2D
	var at_edge: bool = await go_to(self, player, 930.0, 330.0, {})
	var crossed: bool = await go_to(self, player, 400.0, 330.0, {}, "", false, 240)
	_check(at_edge and not crossed, "z01_06 320px 틈은 점프만으로 못 넘음 (틈 앞 도착 %s, 넘음 %s)" % [str(at_edge), str(crossed)])
	await close_room(self, ctx)


# =====================================================================
#  5. 가시
# =====================================================================

func _section_spikes() -> void:
	var gs := root.get_node("GameState")
	for rid: String in ZONE1_ROOMS:
		for s: Array in _layout[rid]["spikes"]:
			gs.call("start_new_journey", 3)
			var ctx: Dictionary = await open_room(self, rid, "DefaultSpawn")
			var player := ctx["player"] as CharacterBody2D
			var safe := _safe_spot_near(ctx["room"], s)
			var mid := (float(s[0]) + float(s[1])) * 0.5
			var label := "%s 가시 %d~%d" % [rid, s[0], s[1]]

			# (1) 떨어지면 체력 -1, 안전한 땅으로 복귀, 바로 또 다치지 않음
			player.global_position = safe - Vector2(0.0, FEET)
			player.velocity = Vector2.ZERO
			for _i in 40:
				await tick(self)
			var hp0 := int(gs.get("hp"))
			player.global_position = Vector2(mid, float(s[2]) - 200.0)
			player.velocity = Vector2.ZERO
			var hurt_at := -1
			for i in 120:
				await tick(self)
				if int(gs.get("hp")) < hp0:
					hurt_at = i
					break
			for _i in 150:  # 무적 1.05초가 끝난 뒤까지 본다
				await tick(self)
			var back := player.is_on_floor() and player.global_position.distance_to(safe - Vector2(0.0, FEET)) <= 48.0
			_check(hurt_at >= 0 and int(gs.get("hp")) == hp0 - 1 and back,
				"%s에 떨어지기: 체력 -1 한 번, 안전한 땅 복귀 (체력 %d→%d, 선 곳 (%.0f, %.0f), 마지막 안전한 곳 (%.0f, %.0f))" % [
					label, hp0, int(gs.get("hp")), player.global_position.x, player.global_position.y + FEET, safe.x, safe.y])

			# (2) 아래 찌르기로 치면 다치지 않고 튀어 오름
			gs.set("hp", int(gs.get("max_hp")))
			player.set("_invuln_timer", 0.0)
			player.set("input_locked", false)
			player.global_position = Vector2(mid, float(s[2]) - SPIKE_HEIGHT - 110.0)
			player.velocity = Vector2.ZERO
			var bounced := false
			for _i in 60:
				await tick(self)
				if not bounced and player.global_position.y + FEET > float(s[2]) - SPIKE_HEIGHT - 60.0 and float(player.get("_melee_cd_timer")) <= 0.0:
					player.call("_start_melee", Vector2.DOWN)
				if player.velocity.y < -200.0:
					bounced = true
					break
			_check(bounced and int(gs.get("hp")) == int(gs.get("max_hp")), "%s 아래 찌르기: 피해 0, 튀어 오름 (튀어 오름 %s, 체력 %d)" % [label, str(bounced), int(gs.get("hp"))])
			await close_room(self, ctx)


## 가시 옆, 가시에서 60px 넘게 떨어진 땅 위의 한 점
func _safe_spot_near(room: Node, s: Array) -> Vector2:
	var best := Vector2.ZERO
	var best_d := INF
	for sol in solid_rects(room):
		var r: Rect2 = sol["rect"]
		for x: float in [float(s[0]) - 80.0, float(s[1]) + 80.0]:
			if x < r.position.x + 20.0 or x > r.end.x - 20.0 or r.end.y < float(s[2]) - 40.0:
				continue
			var d := absf(r.position.y - float(s[2]))
			if d < best_d:
				best_d = d
				best = Vector2(x, r.position.y)
	return best


# =====================================================================
#  새 벤치 (수문 통로)
# =====================================================================

func _section_bench() -> void:
	var gs := root.get_node("GameState")
	gs.call("start_new_journey", 3)
	var ctx: Dictionary = await open_room(self, "z01_04", "BenchSpawn")
	var room := ctx["room"] as Node2D
	var player := ctx["player"] as CharacterBody2D
	for _i in 40:
		await tick(self)
	gs.set("hp", 1)
	Input.action_press("move_up")
	for _i in 4:
		await tick(self)
	Input.action_release("move_up")
	var menu := room.get_node_or_null("BenchMenu")
	_check(menu != null and bool(menu.get("is_open")) and int(gs.get("hp")) == int(gs.get("max_hp")), "z01_04 새 벤치에서 ↑를 누르면 쉬고 체력이 가득 참 (선 x=%.0f)" % player.global_position.x)
	_check(str(gs.get("respawn_room_id")) == "z01_04" and str(gs.get("respawn_spawn_name")) == "BenchSpawn", "z01_04 새 벤치가 부활 지점이 됨 (%s/%s)" % [gs.get("respawn_room_id"), gs.get("respawn_spawn_name")])
	gs.call("start_new_journey", 2)
	gs.call("load_game", 3)
	_check(str(gs.get("respawn_room_id")) == "z01_04", "z01_04 부활 지점이 저장 파일에 남음")
	var map_layout: Variant = (load("res://scripts/ui/map_overlay.gd") as Script).get_script_constant_map().get("PELAGOS_ROOM_LAYOUT")
	_check(map_layout is Dictionary and bool((map_layout as Dictionary).get("z01_04", {}).get("bench", false)), "지도에 z01_04 벤치 표시")
	paused = false
	await close_room(self, ctx)


# =====================================================================
#  6. 일반 적 3종이 실제로 때리는지
# =====================================================================

func _section_enemies() -> void:
	var gs := root.get_node("GameState")
	for kind: String in ENEMY_SCENES:
		gs.call("start_new_journey", 3)
		gs.set("current_room_id", "z01_01")
		var host := _make_flat_arena()
		var player := (load("res://scenes/player/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
		player.position = Vector2(0.0, -FEET)
		host.add_child(player)
		var enemy := (load(str(ENEMY_SCENES[kind])) as PackedScene).instantiate() as Node2D
		enemy.position = Vector2(300.0, -100.0 if kind == "예고 없는 소모" else 0.0)
		host.add_child(enemy)
		var hits := 0
		var first := -1.0
		var t := 0.0
		while t < 10.0:
			await tick(self)
			t += DT
			if int(gs.get("hp")) < int(gs.get("max_hp")):
				hits += 1
				first = t if first < 0.0 else first
				gs.set("hp", int(gs.get("max_hp")))
		_check(hits >= 1, "%s: 가만히 선 주인공(300px 앞)을 10초 안에 1번 이상 맞힘 (%d번, 처음 %.1f초)" % [kind, hits, first])
		if kind == "무거운 파도":
			await _measure_shield(enemy, player)
		root.get_node("BulletPool").call("clear_active")
		root.get_node("HitFeel").call("reset_effects")
		host.queue_free()
		await process_frame


## 기획서 §5-3 (플레이 관문에서 디렉터가 확인): 방패 앞 근접 피해 50%. 값만 적는다.
## 내려찍은 뒤 빈틈에는 100%가 맞으므로, 3초 동안 앞에서 여러 번 때려 가장 작은 값을 적는다.
func _measure_shield(enemy: Node2D, player: Node2D) -> void:
	var least := INF
	for _i in 15:
		for _f in 12:
			await tick(self)
		if not is_instance_valid(enemy) or bool(enemy.get("is_dead")):
			break
		var facing := float(enemy.get("_dir")) if enemy.get("_dir") != null else -1.0
		player.global_position = enemy.global_position + Vector2(facing * 70.0, -FEET)
		enemy.set("hp", 96.0)
		enemy.call("apply_damage", 24.0, false)
		least = minf(least, 96.0 - float(enemy.get("hp")))
	_hold("무거운 파도 방패 앞 근접 24 → 가장 적게 %.0f (기획 50%% = 12, 플레이 관문에서 확인)" % least)


func _make_flat_arena() -> Node2D:
	var host := Node2D.new()
	host.name = "FlatArena"
	for spec: Array in [[Vector2(0, 70), Vector2(2400, 140)], [Vector2(-1000, -300), Vector2(40, 800)], [Vector2(1000, -300), Vector2(40, 800)]]:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.position = spec[0]
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = spec[1]
		cs.shape = rect
		body.add_child(cs)
		host.add_child(body)
	root.add_child(host)
	return host


# =====================================================================
#  7~9. 노틸라크
# =====================================================================

## 등장 연출을 건너뛴 보스방. log에는 공격이 나갈 때마다 {t, kind}가 쌓인다 (t는 ctx["clock"][0]).
func _open_boss_fight() -> Dictionary:
	var gs := root.get_node("GameState")
	gs.call("start_new_journey", 3)
	gs.call("mark_boss_intro_seen", "z01_nautilarch")
	var ctx: Dictionary = await open_room(self, "z01_05", "FromLeft", true)
	skip_boss_intro(ctx["room"])
	var boss := (ctx["room"] as Node).get_node("WaveBoss") as Node2D
	var clock := [0.0]
	var fired: Array[Dictionary] = []
	boss.connect("boss_attack_fired", func(k: String) -> void: fired.append({"t": clock[0], "kind": k}))
	ctx.merge({"boss": boss, "clock": clock, "fired": fired, "hits": 0})
	(ctx["player"] as CharacterBody2D).set("input_locked", false)
	return ctx


## 1프레임 보내고 맞은 횟수를 센다. 죽지 않도록 체력은 바로 채운다 (고치기 전 측정과 같은 조건).
func _boss_tick(ctx: Dictionary) -> bool:
	await tick(self)
	ctx["clock"][0] += DT
	var gs := root.get_node("GameState")
	if int(gs.get("hp")) < int(gs.get("max_hp")):
		gs.set("hp", int(gs.get("max_hp")))
		ctx["boss_hits"] = int(ctx.get("boss_hits", 0)) + 1
		return true
	return false


## 지금 예고 중인 공격 이름. 예고가 아니면 빈 글자.
## 보스가 _telegraph_timer/_telegraph_kind를 쓰든 공통 예고 시계(BossTelegraph)를 쓰든 읽을 수 있게 한다.
static func telegraph_kind(boss: Node) -> String:
	for p in boss.get_property_list():
		var v: Variant = boss.get(p["name"]) if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE else null
		if v is Object and v != null and v is BossTelegraph:
			return str(v.attack_id) if bool(v.get("_active")) else ""
	if boss.get("_telegraph_timer") != null and float(boss.get("_telegraph_timer")) > 0.0:
		return str(boss.get("_telegraph_kind"))
	return ""


## 예고 시계의 지금 값. 때리기 전후로 견줘서 피격 경직이 0인지 본다.
static func telegraph_clock(boss: Node) -> float:
	for p in boss.get_property_list():
		var v: Variant = boss.get(p["name"]) if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE else null
		if v is Object and v != null and v is BossTelegraph:
			return float(v.get("_elapsed"))
	return float(boss.get("_telegraph_timer")) if boss.get("_telegraph_timer") != null else -1.0


## 보스 시계만 손으로 돌려 다음 예고가 저절로 시작될 때까지 간다. 공격 이름을 정해 주지 않으므로 공격이 바뀌어도 쓸 수 있다.
static func step_to_telegraph(boss: Node, max_seconds: float = 8.0) -> String:
	for _i in int(max_seconds * 60.0):
		boss.call("_physics_process", DT)
		var k := telegraph_kind(boss)
		if k != "":
			return k
	return ""


## 등장 연출을 건너뛰어 보스가 싸움을 시작하게 한다.
static func skip_boss_intro(room: Node) -> void:
	var cine := room.get_node_or_null("BossCinematic")
	if cine != null and bool(cine.call("is_playing")):
		cine.call("skip_current")


static func classify_attack(kind: String) -> String:
	for id: String in BOSS_ATTACKS:
		for word: String in BOSS_ATTACKS[id][1]:
			if word in kind.to_lower():
				return id
	return ""


## 노틸라크가 새 공격으로 바뀌었는지. 아직 옛 공격이면 불합격 한 줄만 적고 나머지 측정은 하지 않는다.
func _boss_is_new(what: String) -> bool:
	if _first_attack == "":
		var ctx: Dictionary = await _open_boss_fight()
		_first_attack = step_to_telegraph(ctx["boss"])
		await close_room(self, ctx)
	if classify_attack(_first_attack) != "":
		return true
	return _check(false, "%s: 노틸라크가 아직 옛 공격임 (처음 나온 공격 이름 \"%s\")" % [what, _first_attack])


func _section_boss_move() -> void:
	if not await _boss_is_new("이동 폭·공격 5종"):
		return
	var ctx: Dictionary = await _open_boss_fight()
	var boss := ctx["boss"] as Node2D
	var player := ctx["player"] as CharacterBody2D
	for ph in [1, 2]:
		if ph == 2:
			boss.call("apply_damage", 261.0, false)
			for _i in 90:
				await _boss_tick(ctx)
		var lo := INF
		var hi := -INF
		var kinds: Array[String] = []
		var prev := ""
		var start: float = ctx["clock"][0]
		var side := 0
		while ctx["clock"][0] - start < 60.0:
			# 앞 30초는 왼쪽 끝, 뒤 30초는 오른쪽 끝에 서 있는 주인공을 쫓아오는지 본다
			var want_side := 0 if ctx["clock"][0] - start < 30.0 else 1
			if side != want_side or is_equal_approx(ctx["clock"][0], start):
				side = want_side
				player.global_position = Vector2(1220.0 if side == 1 else 60.0, 585.0 - FEET)
				player.velocity = Vector2.ZERO
			await _boss_tick(ctx)
			lo = minf(lo, boss.global_position.x)
			hi = maxf(hi, boss.global_position.x)
			var k := telegraph_kind(boss)
			if k != "" and prev == "":
				kinds.append(k)
			prev = k
		var repeats := 0
		for i in range(1, kinds.size()):
			repeats += 1 if kinds[i] == kinds[i - 1] else 0
		_check(hi - lo >= 300.0, "노틸라크 %d페이즈 60초 이동 폭 300px 이상 (%.0f~%.0f, 폭 %.0f)" % [ph, lo, hi, hi - lo])
		_check(kinds.size() >= 8 and repeats == 0, "노틸라크 %d페이즈 60초 공격 %d번, 같은 공격 연속 0 (실제 %d)" % [ph, kinds.size(), repeats])
		var uniq := {}
		for k in kinds:
			uniq[k] = true
		_check(uniq.size() == (3 if ph == 1 else 5), "노틸라크 %d페이즈 공격 %d종 (실제 %s)" % [ph, 3 if ph == 1 else 5, str(uniq.keys())])
		_hold("노틸라크 %d페이즈 이동 범위 실제 %.0f~%.0f (기획 %d~1100, 플레이 관문에서 확인)" % [ph, lo, hi, 480 if ph == 1 else 320])
	await close_room(self, ctx)


## 보스 앞에 붙어 서서 근접 공격만 계속 누르는 봇.
## 합격 판정은 쉬지 않고 누르는 봇(MASH_FAST)으로 한다. 느린 봇은 기획서의 기준 측정(20.2초)과 견주는 참고 값이다.
func _section_boss_mash() -> void:
	if not await _boss_is_new("제자리 연타 봇"):
		return
	for run in 3:
		seed(714 + run)
		var res: Dictionary = await _mash_fight(MASH_FAST)
		_check(res.get("hits", 0) >= 5, "쉬지 않는 제자리 연타 봇 %d번째: 이기기 전에 5번 이상 맞음 (%s)" % [run + 1, res.get("text", "측정 끊김")])
	seed(714)
	var slow: Dictionary = await _mash_fight(MASH_SLOW)
	print("[참고] 0.8초에 한 번 때리는 봇: %s" % slow.get("text", "측정 끊김"))


func _mash_fight(interval: int) -> Dictionary:
	var ctx: Dictionary = await _open_boss_fight()
	var boss := ctx["boss"] as Node2D
	var player := ctx["player"] as CharacterBody2D
	var state := {"win": false}
	boss.connect("boss_defeated", func(_p: Vector2) -> void: state["win"] = true)
	var x0 := boss.global_position.x
	var travel := 0.0
	var frame := 0
	while not state["win"] and ctx["clock"][0] < 120.0:
		await _boss_tick(ctx)
		frame += 1
		travel = maxf(travel, absf(boss.global_position.x - x0))
		var dx := boss.global_position.x - player.global_position.x
		var toward := 1 if dx > 0.0 else -1
		_steer(toward if absf(dx) > 125.0 or int(player.get("facing")) != toward else 0)
		if frame % interval == 0:
			Input.action_press("melee")
		elif frame % interval == 3:
			Input.action_release("melee")
	var hits := int(ctx.get("boss_hits", 0))
	var text := "%d번 맞음, %.1f초, %s, 보스 이동 %.0fpx" % [hits, ctx["clock"][0], "이김" if state["win"] else "120초 동안 못 이김", travel]
	await close_room(self, ctx)
	return {"hits": hits, "text": text}


## 대시 없이 예고를 보고 피하는 봇. 피하는 법은 전투-코어 지시서 §5-2 표를 그대로 따른다.
func _section_boss_dodge() -> void:
	if not await _boss_is_new("대시 없이 피하기"):
		return
	for ph in [1, 2]:
		seed(7140 + ph)
		var tries := {}
		var dodged := {}
		for id: String in BOSS_ATTACKS:
			if int(BOSS_ATTACKS[id][3]) == ph:
				tries[id] = 0
				dodged[id] = 0
		var unknown := {}
		var ctx: Dictionary = await _open_boss_fight()
		var boss := ctx["boss"] as Node2D
		var player := ctx["player"] as CharacterBody2D
		if ph == 2:
			boss.call("apply_damage", 261.0, false)
			for _i in 90:
				await _boss_tick(ctx)
		var id := ""
		var tg_start := 0.0
		var prev := ""
		var hit_in_try := false
		var jumped := false
		while ctx["clock"][0] < 240.0:
			var got_hit: bool = await _boss_tick(ctx)
			hit_in_try = hit_in_try or got_hit
			var now: float = ctx["clock"][0]
			var k := telegraph_kind(boss)
			if k != "" and prev == "":
				# 앞 공격의 성적을 적고 새 공격을 시작한다. 공격마다 따로 재려고 남은 탄과 무적을 지운다
				_score(id, hit_in_try, tries, dodged)
				if _all_done(tries):
					break
				id = classify_attack(k)
				if id == "":
					unknown[k] = true
				tg_start = now
				hit_in_try = false
				jumped = false
				root.get_node("BulletPool").call("clear_active")
				player.set("_invuln_timer", 0.0)
			prev = k
			jumped = _dodge_step(id, now - tg_start, boss, player, jumped)
		release_all()
		_check(unknown.is_empty(), "노틸라크 %d페이즈 공격 이름을 5종 중 하나로 알아봄 (모르는 이름: %s)" % [ph, str(unknown.keys())])
		for a: String in tries:
			_check(tries[a] >= 10 and dodged[a] >= 8, "대시 없이 %s 피하기: 10번 중 8번 이상 (%d번 중 %d번)" % [BOSS_ATTACKS[a][0], tries[a], dodged[a]])
		await close_room(self, ctx)


func _score(id: String, was_hit: bool, tries: Dictionary, dodged: Dictionary) -> void:
	if tries.has(id) and tries[id] < 10:
		tries[id] += 1
		dodged[id] += 0 if was_hit else 1


func _all_done(tries: Dictionary) -> bool:
	for a: String in tries:
		if tries[a] < 10:
			return false
	return true


## t는 예고가 시작된 뒤 흐른 시간. 돌려주는 값은 "이번 공격에서 이미 뛰었는지".
func _dodge_step(id: String, t: float, boss: Node2D, player: CharacterBody2D, jumped: bool) -> bool:
	var px := player.global_position.x
	var bx := boss.global_position.x
	var front := absf(bx - px) - BOSS_HALF_W                      # 보스 몸 앞에서 나까지 거리
	var fire := float(BOSS_ATTACKS[id][2]) if id != "" else 0.0   # 예고 시작 → 공격
	var hold_x := clampf(bx - 300.0, 40.0, 560.0)
	var jump_at := INF
	match id:
		"throw":
			jump_at = fire - 0.30                                  # 반짝임을 보고 바로 뛴다
		"slam":
			jump_at = fire + maxf(0.0, front - 160.0) / 320.0 - 0.25
		"surge":
			jump_at = fire + front / 360.0 - 0.30
		"chain":
			jump_at = fire - 0.30
			hold_x = 105.0                                         # 발판(140~330) 아래에서 뛰면 발판에 올라가 두 번째를 맞는다
		"bubble":
			if t > fire:
				_dodge_bubbles(boss, player)
				return jumped
	if player.is_on_floor():
		_steer(0 if absf(hold_x - px) <= 8.0 else (1 if hold_x > px else -1))
	else:
		_steer(0)
	if not jumped and t >= jump_at and player.is_on_floor():
		Input.action_press("jump")
		return true
	if jumped and not player.is_on_floor() and player.velocity.y >= 0.0:
		Input.action_release("jump")
	return jumped


## 떠 있는 물방울의 길을 1초 앞까지 그려 보고, 가장 멀리 비껴가는 움직임을 고른다.
func _dodge_bubbles(boss: Node2D, player: CharacterBody2D) -> void:
	var bullets: Array = root.get_node("BulletPool").call("get_active_bullets")
	var on_floor := player.is_on_floor()
	var best := -INF
	var best_dir := 0
	var best_jump := false
	for jump: bool in ([false, true] if on_floor else [false]):
		for dir: int in [0, -1, 1]:
			var p := player.global_position
			var vy := -645.0 if jump else player.velocity.y
			var clear := 200.0
			for i in 60:
				p.x = clampf(p.x + dir * 280.0 * DT, 14.0, boss.global_position.x - 130.0)
				vy = minf(680.0, vy + 1480.0 * DT)
				p.y = minf(585.0 - FEET, p.y + vy * DT)
				var body := Rect2(p + Vector2(-11.0, -24.0), Vector2(22.0, 42.0))
				for b: Node2D in bullets:
					var bp: Vector2 = b.global_position + (b.get("velocity") as Vector2) * DT * float(i + 1)
					var nearest := bp.clamp(body.position, body.end)
					clear = minf(clear, bp.distance_to(nearest) - float(b.get("radius")))
			var score := minf(clear, 40.0) - (3.0 if jump else 0.0) - (1.0 if dir != 0 else 0.0)
			if score > best:
				best = score
				best_dir = dir
				best_jump = jump
	_steer(best_dir)
	if best_jump:
		Input.action_press("jump")
	elif not on_floor and player.velocity.y >= 0.0:
		Input.action_release("jump")


# =====================================================================
#  10. (2차) 도트 그림 0개 — 그림 승인·연결 전이라 지금은 숫자만 적는다
# =====================================================================

func _section_pixel() -> void:
	root.get_node("GameState").call("start_new_journey", 3)
	var found := {}
	for rid: String in ZONE1_ROOMS:
		var ctx: Dictionary = await open_room(self, rid, "DefaultSpawn", true)
		for n in all_nodes(ctx["room"]):
			var tex: Texture2D = (n as Sprite2D).texture if n is Sprite2D else null
			if tex == null:
				continue
			for d in ["assets/tiles/", "assets/props_gothic/", "assets/sprites/", "assets/backgrounds/"]:
				if d in tex.resource_path and not "assets/inkcel/" in tex.resource_path:
					found[tex.resource_path.get_file()] = true
		await close_room(self, ctx)
	_hold("8개 방에 남은 도트 그림 %d종 %s (2차에서 0개로 바꿔 합격 판정)" % [found.size(), str(found.keys())])
