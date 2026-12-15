extends Node2D
class_name AttackRangeHint

## 공격 범위 점선 (7-3 A-6).
## 설정 "공격 범위 보기"(GameState.show_attack_range)가 켜졌을 때만 점선을 그립니다. 기본값은 꺼짐입니다.
## 보스는 자세 시작 때 실제 판정과 같은 모양·길이를 넘기고(show_line/show_circle/show_rect), 공격이 끝나면 clear()를 부릅니다.
## 점선 길이는 넘겨받은 값 그대로 그리므로 "점선 길이 = 실제 판정"이 됩니다. (보스가 같은 상수를 함께 써야 함)
## 바닥이 갈라지는 금처럼 세계 안에서 실제로 보이는 표시는 이 노드로 그리지 않고, 설정과 상관없이 보스가 직접 그립니다.
## 설정 값이 아직 없는 빌드(main ② 이전)에서는 GameState.get()이 null을 돌려주므로 꺼짐으로 동작합니다.

const DASH_LEN := 10.0
const GAP_LEN := 7.0
const LINE_WIDTH := 2.0
const INK := Color("040A10")
const HINT_COLOR := Color("E8F1EC")

var _enabled: bool = false
## 그릴 모양 목록. 각 항목: {"type": "line"/"circle"/"rect", ...} (보스 기준 좌표)
var _shapes: Array[Dictionary] = []


## 보스에 점선 노드를 붙입니다. (보스 _ready에서 한 번)
static func attach(boss: Node2D) -> AttackRangeHint:
	var hint := AttackRangeHint.new()
	hint.name = "AttackRangeHint"
	hint.z_index = 7
	boss.add_child(hint)
	return hint


## 설정을 읽습니다. 값이 없으면 false.
static func is_setting_on() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	var gs := tree.root.get_node_or_null("GameState")
	if gs == null:
		return false
	var v: Variant = gs.get("show_attack_range")
	return v != null and bool(v)


func _ready() -> void:
	_enabled = is_setting_on()
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_signal("show_attack_range_changed"):
		gs.connect("show_attack_range_changed", _on_setting_changed)
	queue_redraw()


func _exit_tree() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_signal("show_attack_range_changed") and gs.is_connected("show_attack_range_changed", _on_setting_changed):
		gs.disconnect("show_attack_range_changed", _on_setting_changed)


func _on_setting_changed(enabled: bool) -> void:
	_enabled = enabled
	queue_redraw()


func is_enabled() -> bool:
	return _enabled


## 직선 판정 (예: 코랄리아 찌르기 340px). from·to는 보스 기준 좌표. half_width > 0이면 두께 있는 띠로 그립니다.
func show_line(from: Vector2, to: Vector2, half_width: float = 0.0) -> void:
	_shapes.append({"type": "line", "from": from, "to": to, "hw": half_width})
	queue_redraw()


## 원형 판정 (예: 창 돌리기 반경 120px)
func show_circle(center: Vector2, radius: float) -> void:
	_shapes.append({"type": "circle", "center": center, "r": radius})
	queue_redraw()


## 사각 판정 (예: 낮은 물살 띠)
func show_rect(rect: Rect2) -> void:
	_shapes.append({"type": "rect", "rect": rect})
	queue_redraw()


func clear() -> void:
	_shapes.clear()
	queue_redraw()


## 넘겨받은 판정 모양 개수 (설정과 무관)
func get_shape_count() -> int:
	return _shapes.size()


## 실제로 화면에 그려지는 점선 모양 개수. 설정이 꺼져 있으면 항상 0입니다.
func get_drawn_shape_count() -> int:
	return _shapes.size() if _enabled else 0


## 직선 판정의 점선 길이 (자동 검사용: 실제 판정 길이와 같은지 비교)
func get_line_length(index: int = 0) -> float:
	var n := 0
	for s in _shapes:
		if s["type"] == "line":
			if n == index:
				return (s["to"] as Vector2).distance_to(s["from"] as Vector2)
			n += 1
	return 0.0


func _draw() -> void:
	if not _enabled:
		return
	for s in _shapes:
		match str(s["type"]):
			"line":
				var a: Vector2 = s["from"]
				var b: Vector2 = s["to"]
				var hw := float(s["hw"])
				if hw <= 0.0:
					_dashed(a, b)
				else:
					var n := (b - a).orthogonal().normalized() * hw
					_dashed(a + n, b + n)
					_dashed(a - n, b - n)
					_dashed(a + n, a - n)
					_dashed(b + n, b - n)
			"circle":
				_dashed_circle(s["center"], float(s["r"]))
			"rect":
				var r: Rect2 = s["rect"]
				var p0 := r.position
				var p1 := r.position + Vector2(r.size.x, 0.0)
				var p2 := r.end
				var p3 := r.position + Vector2(0.0, r.size.y)
				_dashed(p0, p1)
				_dashed(p1, p2)
				_dashed(p2, p3)
				_dashed(p3, p0)


## 잉크 바탕 위에 밝은 점선 (배경에 묻히지 않게)
func _dashed(a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	if length <= 0.01:
		return
	var dir := (b - a) / length
	var t := 0.0
	while t < length:
		var e := minf(length, t + DASH_LEN)
		draw_line(a + dir * t, a + dir * e, INK, LINE_WIDTH + 2.0)
		draw_line(a + dir * t, a + dir * e, HINT_COLOR, LINE_WIDTH)
		t += DASH_LEN + GAP_LEN


func _dashed_circle(center: Vector2, radius: float) -> void:
	if radius <= 0.5:
		return
	var circumference := TAU * radius
	var step := (DASH_LEN + GAP_LEN) / circumference * TAU
	var dash := DASH_LEN / circumference * TAU
	var a := 0.0
	while a < TAU:
		var e := minf(TAU, a + dash)
		draw_arc(center, radius, a, e, 6, INK, LINE_WIDTH + 2.0)
		draw_arc(center, radius, a, e, 6, HINT_COLOR, LINE_WIDTH)
		a += step
