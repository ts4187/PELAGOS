extends Node2D
class_name BossFlashCross

## 보스 공격 0.3초 전 반짝임 (7-3 A-2).
## 뾰족한 4방향 흰 십자 + 가운데 점 + 보스별 테. 0.3초 동안 커졌다가 사라지고 스스로 지워집니다.
## "뾰족한 흰 십자 = 피해!" 약속은 모든 보스가 똑같이 지킵니다. (둥근 고리는 음표탄 전용)
##   rim_style "brass_ring" : 노틸라크 — 황동 고리가 십자 쪽으로 오므라들며 "철컥"
##   rim_style "none"       : 코랄리아 — 흰 십자만
##   rim_style "pearl_ring" : 펠라기아 — 진주빛 가는 테

const DURATION := 0.3             # BossTelegraph.FLASH_TO_ATTACK과 같은 길이
const ARM_LONG := 28.0            # 긴 쪽 반지름 (지시서 확정값)
const ARM_SHORT := 15.0           # 대각선 짧은 가시
const ARM_HALF_WIDTH := 4.5       # 가시 뿌리 반폭
const CORE_DOT_R := 4.0
const INK_WIDTH := 2.0            # 배경에 묻히지 않게 두르는 잉크 테두리
const INK := Color("040A10")
const CORE_WHITE := Color("FFFFFF")
const BRASS := Color("D9AD54")
const PEARL := Color("E8F1EC")
const BRASS_RING_START_R := 44.0
const BRASS_RING_END_R := 20.0
const PEARL_RING_R := 22.0

@export var rim_style: String = "none"

var _age: float = 0.0


## 보스 몸에 붙여 띄웁니다. local_pos는 보스 기준 "공격이 나오는 곳"입니다.
## play_sound가 true면 보스 소리(대신 효과음)도 같은 순간에 냅니다.
static func spawn(host: Node2D, local_pos: Vector2, p_rim_style: String, play_sound: bool = true) -> BossFlashCross:
	if host == null:
		return null
	var fx := BossFlashCross.new()
	fx.name = "BossFlashCross"
	fx.rim_style = p_rim_style
	fx.position = local_pos
	fx.z_index = 12
	host.add_child(fx)
	if play_sound:
		BossTelegraph.play_flash_cue(p_rim_style)
	return fx


func _ready() -> void:
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	queue_redraw()


func get_age() -> float:
	return _age


## 0.3초 동안의 크기: 앞 40%에 빠르게 커지고, 가운데는 유지, 끝 25%에 작아지며 사라집니다.
func get_scale_factor() -> float:
	var p := clampf(_age / DURATION, 0.0, 1.0)
	if p < 0.4:
		var g := p / 0.4
		return 0.35 + 0.65 * (1.0 - (1.0 - g) * (1.0 - g))
	if p < 0.75:
		return 1.0
	return lerpf(1.0, 0.0, (p - 0.75) / 0.25)


func _draw() -> void:
	var s := get_scale_factor()
	if s <= 0.01:
		return
	var p := clampf(_age / DURATION, 0.0, 1.0)

	# 1) 보스별 테 (십자 아래에 그림)
	match rim_style:
		"brass_ring":
			# 황동 고리가 바깥에서 십자 쪽으로 오므라들며 "잠김"
			var r := lerpf(BRASS_RING_START_R, BRASS_RING_END_R, clampf(p / 0.6, 0.0, 1.0))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, INK, 5.0 + INK_WIDTH * 2.0, true)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, BRASS, 5.0, true)
			# 잠금 톱니 4개 (고리가 "철컥" 맞물리는 느낌)
			for i in range(4):
				var a := float(i) * TAU / 4.0 + PI / 4.0
				var c := Vector2.from_angle(a) * r
				draw_rect(Rect2(c - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), INK)
				draw_rect(Rect2(c - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), BRASS)
		"pearl_ring":
			var pr := PEARL_RING_R * s
			draw_arc(Vector2.ZERO, pr, 0.0, TAU, 40, INK, 2.0 + INK_WIDTH * 2.0, true)
			draw_arc(Vector2.ZERO, pr, 0.0, TAU, 40, PEARL, 2.0, true)

	# 2) 뾰족한 흰 십자: 잉크 테두리 → 흰 몸 순서로 그립니다.
	var ink_pts := _star_points(ARM_LONG * s + INK_WIDTH, ARM_SHORT * s + INK_WIDTH, ARM_HALF_WIDTH * s + INK_WIDTH)
	draw_colored_polygon(ink_pts, INK)
	var white_pts := _star_points(ARM_LONG * s, ARM_SHORT * s, ARM_HALF_WIDTH * s)
	draw_colored_polygon(white_pts, CORE_WHITE)

	# 3) 가운데 점
	draw_circle(Vector2.ZERO, CORE_DOT_R * s + INK_WIDTH, INK)
	draw_circle(Vector2.ZERO, CORE_DOT_R * s, CORE_WHITE)


## 가시 8개(긴 4 + 짧은 대각선 4)짜리 뾰족한 별 외곽선
static func _star_points(long_r: float, short_r: float, root_half: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(8):
		var a := float(i) * TAU / 8.0 - PI / 2.0
		var tip_r := long_r if i % 2 == 0 else short_r
		pts.append(Vector2.from_angle(a) * tip_r)
		# 가시 사이 오목한 뿌리
		var mid_a := a + TAU / 16.0
		pts.append(Vector2.from_angle(mid_a) * root_half)
	return pts
