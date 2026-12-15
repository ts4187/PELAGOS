extends Node2D
class_name ParryStrings

## 공명 조율(패링) 이펙트 "물의 줄 3가닥" (7-3 B-3). 플레이어의 자식으로 붙어 칼 앞에 그려집니다.
## 음표탄이 플레이어 320px 안에 있을 때만 나타납니다. (그 판단은 player.gd가 하고 여기서는 그리기만 합니다)
##   "pose"    0.15초 : 팽팽한 옥색 줄 3가닥                       소리 "팅…"
##   "success" 0.45초 : 떨리는 줄 + 둥근 고리 + 금빛                 소리 "띵—"
##   "break"   0.30초 : 축 처진 회색 줄 + 조각                       소리 "쨍그랑"
##   "hit"     0.40초 : 줄 없음, 뾰족한 산호빛 가시만 (둥근 고리 0개) 소리 "퍽"(플레이어 피격음 그대로) + 1.05초 깜빡임(플레이어 무적 깜빡임)
## 소리는 BossTelegraph.CUE_SFX 표의 대신 효과음을 씁니다.

const STATE_TIMES := {
	"pose": 0.15,
	"success": 0.45,
	"break": 0.30,
	"hit": 0.40,
}
const STATE_CUES := {
	"pose": "parry_pose",
	"success": "parry_success",
	"break": "parry_break",
}
const FRONT_OFFSET := Vector2(40.0, -6.0)   # 칼 앞 (바라보는 쪽 기준)
const STRING_TOP := -32.0
const STRING_BOTTOM := 24.0
const STRING_GAP := 10.0
const INK := Color("040A10")
const TEAL := Color("7FD6E8")
const GOLD := Color("FFD27D")
const GREY := Color("8A9399")
const CORAL := Color("FF6B5A")

var state: String = ""
var facing: int = 1
var aim_dir: Vector2 = Vector2.RIGHT

var _time_left: float = 0.0
var _age: float = 0.0
var _ring_count_drawn: int = 0   # 마지막 그림에서 그린 둥근 고리 수 (피격 상태 0개 검사용)


func _ready() -> void:
	z_index = 8
	visible = false
	set_process(false)


## 상태를 시작합니다. 소리도 같은 순간에 냅니다.
func play(new_state: String, dir: Vector2 = Vector2.ZERO, p_facing: int = 0, play_sound: bool = true) -> void:
	if not STATE_TIMES.has(new_state):
		return
	state = new_state
	_time_left = float(STATE_TIMES[new_state])
	_age = 0.0
	if p_facing != 0:
		facing = p_facing
	if dir.length_squared() > 0.001:
		aim_dir = dir.normalized()
	else:
		aim_dir = Vector2(float(facing), 0.0)
	_place()
	visible = true
	set_process(true)
	if play_sound and STATE_CUES.has(new_state):
		BossTelegraph.play_cue(str(STATE_CUES[new_state]))
	queue_redraw()


func stop() -> void:
	state = ""
	_time_left = 0.0
	visible = false
	set_process(false)


func is_playing() -> bool:
	return state != "" and _time_left > 0.0


func get_ring_count_drawn() -> int:
	return _ring_count_drawn


## 칼 앞에 놓습니다. 아래로 벤 경우 발밑 앞, 위로 벤 경우 머리 위.
func _place() -> void:
	if absf(aim_dir.y) > 0.5:
		position = Vector2(0.0, 40.0 if aim_dir.y > 0.0 else -56.0)
	else:
		position = Vector2(FRONT_OFFSET.x * float(facing), FRONT_OFFSET.y)


func _process(delta: float) -> void:
	_age += delta
	_time_left -= delta
	if _time_left <= 0.0:
		stop()
		return
	queue_redraw()


func _draw() -> void:
	_ring_count_drawn = 0
	if state == "":
		return
	var total := float(STATE_TIMES.get(state, 0.3))
	var p := clampf(_age / maxf(0.001, total), 0.0, 1.0)
	# 줄은 벤 방향에 수직으로 섭니다. (옆 베기 = 세로 줄, 위·아래 베기 = 가로 줄)
	var across := aim_dir.orthogonal()
	var along := aim_dir
	match state:
		"pose":
			for i in range(3):
				var off := along * (float(i) * STRING_GAP)
				var a := off + across * STRING_TOP
				var b := off + across * STRING_BOTTOM
				draw_line(a, b, INK, 5.0)
				draw_line(a, b, TEAL, 2.6)
		"success":
			# 떨리는 금빛 줄: 떨림이 점점 잦아듦
			var amp := 5.0 * (1.0 - p)
			for i in range(3):
				var pts := PackedVector2Array()
				for k in range(9):
					var t := float(k) / 8.0
					var wave := sin(t * PI * 3.0 + _age * 50.0 + float(i)) * amp * sin(t * PI)
					pts.append(along * (float(i) * STRING_GAP + wave) + across * lerpf(STRING_TOP, STRING_BOTTOM, t))
				draw_polyline(pts, INK, 5.0)
				draw_polyline(pts, GOLD.lerp(TEAL, 0.25 * float(i)), 2.6)
			# 둥근 고리 ("좋은 일은 둥글게")
			var ring_r := lerpf(14.0, 52.0, p)
			draw_arc(along * STRING_GAP, ring_r, 0.0, TAU, 32, INK, 4.0, true)
			draw_arc(along * STRING_GAP, ring_r, 0.0, TAU, 32, GOLD, 2.0, true)
			_ring_count_drawn += 1
		"break":
			# 축 처진 회색 줄 (가운데가 아래로 늘어짐) + 떨어지는 조각
			var sag := 10.0 + 8.0 * p
			for i in range(3):
				var pts2 := PackedVector2Array()
				for k in range(7):
					var t2 := float(k) / 6.0
					var droop := sin(t2 * PI) * sag
					pts2.append(along * (float(i) * STRING_GAP + droop * 0.4) + across * lerpf(STRING_TOP, STRING_BOTTOM, t2) + Vector2(0.0, droop * 0.5))
				draw_polyline(pts2, INK, 4.5)
				draw_polyline(pts2, GREY, 2.2)
			for j in range(4):
				var chip := along * (6.0 + float(j) * 5.0) + Vector2(float(j % 2) * 6.0 - 3.0, 40.0 * p * p + float(j) * 3.0)
				draw_rect(Rect2(chip - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), INK)
				draw_rect(Rect2(chip - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), GREY)
		"hit":
			# 줄 없음, 뾰족한 산호빛 가시만 ("나쁜 일은 뾰족하게"), 둥근 고리 0개
			var reach := lerpf(14.0, 34.0, minf(1.0, p * 3.0)) * (1.0 - 0.6 * p)
			for i in range(6):
				var ang := float(i) * TAU / 6.0 + 0.3
				var dir := Vector2.from_angle(ang)
				var tip := dir * reach
				var side := dir.orthogonal() * 4.0
				var base := dir * 6.0
				draw_colored_polygon(PackedVector2Array([base + side * 1.6, tip + dir * 2.0, base - side * 1.6]), INK)
				draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]), CORAL)
