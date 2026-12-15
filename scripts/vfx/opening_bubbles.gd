extends Node2D
class_name OpeningBubbles

## 빈틈 물거품 (7-3 A-3). 모든 보스가 함께 씁니다.
## 공격이 끝나고 보스가 멈춰 있는 "빈틈" 동안 보스 몸 둘레에서 둥근 옥색 물거품이 위로 오릅니다. 뜻은 "지금 때려!"
## 4번 아트의 물거품 그림이 들어오기 전까지는 _draw()의 원으로 대신 그립니다.
##
## 같은 파일에 2페이즈 전환 때 탄환을 물거품으로 바꾸는 작은 팡 효과(BubblePopBurst)도 들어 있습니다.

const BUBBLE_COLOR := Color("7FD6E8")      # 옥색 (지시서 확정 계열)
const BUBBLE_SHINE := Color("E8FBFF")
const INK := Color("040A10")
const SPAWN_INTERVAL := 0.05
const RISE_SPEED_MIN := 46.0
const RISE_SPEED_MAX := 88.0
const BUBBLE_LIFE := 0.75
const RADIUS_MIN := 5.0
const RADIUS_MAX := 10.0
const MAX_BUBBLES := 40

## 보스 기준 몸 가운데와 반쪽 크기. 이 상자 테두리 근처에서 물거품이 생깁니다.
@export var body_center: Vector2 = Vector2(0.0, -60.0)
@export var body_half_size: Vector2 = Vector2(80.0, 110.0)

var _time_left: float = 0.0
var _spawn_timer: float = 0.0
var _bubbles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## 보스에 물거품 장치를 붙입니다. (보스 _ready에서 한 번)
static func attach(boss: Node2D, center: Vector2, half_size: Vector2) -> OpeningBubbles:
	var ob := OpeningBubbles.new()
	ob.name = "OpeningBubbles"
	ob.body_center = center
	ob.body_half_size = half_size
	ob.z_index = 6
	boss.add_child(ob)
	return ob


func _ready() -> void:
	_rng.randomize()
	set_process(false)


## 빈틈 시작: duration초 동안 물거품을 올립니다. 소리 "뽀글…"(대신 효과음)도 한 번 냅니다.
func start(duration: float, play_sound: bool = true) -> void:
	_time_left = maxf(0.0, duration)
	_spawn_timer = 0.0
	set_process(true)
	if play_sound and duration > 0.0:
		BossTelegraph.play_cue("opening_bubbles")


## 빈틈이 끝나기 전에 멈춥니다. (이미 오르던 물거품은 끝까지 올라가 사라집니다)
func stop() -> void:
	_time_left = 0.0


## 빈틈이 진행 중인지 (새 물거품이 생기는 중인지)
func is_active() -> bool:
	return _time_left > 0.0


func get_bubble_count() -> int:
	return _bubbles.size()


func _process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left = maxf(0.0, _time_left - delta)
		_spawn_timer -= delta
		while _spawn_timer <= 0.0 and _bubbles.size() < MAX_BUBBLES:
			_spawn_timer += SPAWN_INTERVAL
			_spawn_bubble()
	for i in range(_bubbles.size() - 1, -1, -1):
		var b := _bubbles[i]
		b["age"] = float(b["age"]) + delta
		if float(b["age"]) >= BUBBLE_LIFE:
			_bubbles.remove_at(i)
	if _time_left <= 0.0 and _bubbles.is_empty():
		set_process(false)
	queue_redraw()


func _spawn_bubble() -> void:
	# 몸 상자 테두리(아래쪽 절반은 양옆) 근처 한 점에서 시작
	var side := _rng.randi_range(0, 2)
	var start := body_center
	match side:
		0:
			start += Vector2(-body_half_size.x + _rng.randf_range(-6.0, 10.0), _rng.randf_range(-body_half_size.y * 0.6, body_half_size.y * 0.9))
		1:
			start += Vector2(body_half_size.x + _rng.randf_range(-10.0, 6.0), _rng.randf_range(-body_half_size.y * 0.6, body_half_size.y * 0.9))
		_:
			start += Vector2(_rng.randf_range(-body_half_size.x, body_half_size.x), -body_half_size.y + _rng.randf_range(-6.0, 12.0))
	_bubbles.append({
		"pos": start,
		"speed": _rng.randf_range(RISE_SPEED_MIN, RISE_SPEED_MAX),
		"r": _rng.randf_range(RADIUS_MIN, RADIUS_MAX),
		"phase": _rng.randf_range(0.0, TAU),
		"age": 0.0,
	})


func _draw() -> void:
	for b in _bubbles:
		var age := float(b["age"])
		var wobble := sin(age * 9.0 + float(b["phase"])) * 3.0
		var at: Vector2 = b["pos"] + Vector2(wobble, -float(b["speed"]) * age)
		# 처음엔 작게 생겨 커지고, 끝에서 "톡" 꺼지듯 작아집니다.
		var p := age / BUBBLE_LIFE
		var grow := minf(1.0, p * 5.0) * (1.0 if p < 0.85 else lerpf(1.0, 0.2, (p - 0.85) / 0.15))
		var r := float(b["r"]) * grow
		if r < 0.6:
			continue
		draw_bubble(self, at, r)


## 둥근 옥색 물거품 한 개 (잉크 테 + 옥색 고리 + 반짝 점). 다른 효과에서도 같은 그림을 씁니다.
static func draw_bubble(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_arc(at, r, 0.0, TAU, 20, INK, 4.0, true)
	ci.draw_circle(at, r - 0.6, Color(BUBBLE_COLOR.r, BUBBLE_COLOR.g, BUBBLE_COLOR.b, 0.38))
	ci.draw_arc(at, r, 0.0, TAU, 20, BUBBLE_COLOR, 2.2, true)
	ci.draw_circle(at + Vector2(-r * 0.35, -r * 0.35), maxf(0.8, r * 0.28), BUBBLE_SHINE)


## 탄환 자리마다 작은 물거품이 "퐁" 하고 올라 사라지는 효과를 만듭니다. (2페이즈 전환 공통, A-5)
## 노드는 하나만 만들고 0.5초 뒤 스스로 지워집니다.
static func spawn_pop_burst(host: Node, world_positions: PackedVector2Array) -> Node2D:
	if host == null or world_positions.is_empty():
		return null
	var burst := BubblePopBurst.new()
	burst.name = "BubblePopBurst"
	burst.setup(world_positions)
	host.add_child(burst)
	return burst


class BubblePopBurst extends Node2D:
	const LIFE := 0.5
	const RISE := 36.0
	var _points := PackedVector2Array()
	var _age: float = 0.0

	func _init() -> void:
		top_level = true
		z_index = 20

	func setup(world_positions: PackedVector2Array) -> void:
		_points = world_positions

	func get_point_count() -> int:
		return _points.size()

	func _process(delta: float) -> void:
		_age += delta
		if _age >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var p := clampf(_age / LIFE, 0.0, 1.0)
		var r := lerpf(9.0, 3.0, p)
		for i in range(_points.size()):
			var at := _points[i] + Vector2(sin(float(i) * 1.7 + _age * 10.0) * 2.0, -RISE * p)
			OpeningBubbles.draw_bubble(self, at, r)
			if p < 0.6:
				OpeningBubbles.draw_bubble(self, at + Vector2(10.0, 6.0 - RISE * 0.4 * p), r * 0.55)
