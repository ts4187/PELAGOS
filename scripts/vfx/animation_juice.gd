extends RefCounted
class_name AnimationJuice

## 코드로 만드는 움직임 생동감 도우미 (블렌더 프레임 없이 씀).
## 눌림·늘어남, 기울기, 맞았을 때 옆으로 밀리는 반동, 둥실 떠오르는 움직임, 보스 6인의 살아 있는 움직임 값을 관리합니다.
## 7-6 K6: 2D 잉크·셀(Linear 필터 · 픽셀 스냅 OFF)이므로 위치를 정수로 반올림하지 않고 실수 그대로 씁니다.
## (반올림하면 1px씩 툭툭 끊겨 보입니다.) 쉬는 상태에서는 늘 크기 Vector2.ONE · 회전 0.0으로 정확히 돌아옵니다.

const SCALE_SNAP_EPS := 0.005
const ROT_SNAP_EPS := 0.003
const RECOIL_SNAP_EPS := 0.05

const BOSS_PROFILES := {
	"nautilarch": {
		"bob_amp_px": 3.0,
		"bob_period_sec": 2.2,
		"telegraph_scale": Vector2(1.05, 0.96),
		"slam_squash": Vector2(1.18, 0.84),
		"recoil_px": 2.0,
		"flash_duration": 0.09,
	},
	"coralia": {
		"bob_amp_px": 0.0,
		"bob_period_sec": 2.0,
		"lunge_tilt_deg": 14.0,
		"ghost_count": 3,
		"recoil_px": 2.0,
		"flash_duration": 0.09,
	},
	"pelagia": {
		"bob_amp_px": 5.0,
		"bob_period_sec": 2.6,
		"orbit_pearls": 4,
		"orbit_radius": 44.0,
		"orbit_speed": 1.8,
		"recoil_px": 2.0,
		"flash_duration": 0.09,
	},
	"aurel": {
		"bob_amp_px": 0.0,
		"bob_period_sec": 2.0,
		"lunge_tilt_deg": 18.0,
		"ghost_count": 2,
		"shard_trail": true,
		"recoil_px": 2.0,
		"flash_duration": 0.09,
	},
	"nerea": {
		"bob_amp_px": 2.0,
		"bob_period_sec": 3.0,
		"telegraph_lift_y": -6.0,
		"slam_drop_y": 4.0,
		"slam_squash": Vector2(1.15, 0.86),
		"recoil_px": 2.0,
		"flash_duration": 0.09,
	},
	"orkanos": {
		"bob_amp_px": 4.0,
		"bob_period_sec": 3.4,
		"pitch_roll_deg": 2.5,
		"recoil_px": 2.0,
		"flash_duration": 0.09,
	},
}

var current_scale: Vector2 = Vector2.ONE
var current_rot: float = 0.0
var bob_offset_y: float = 0.0
var recoil_offset_x: float = 0.0

var _scale_speed: float = 14.0
var _rot_speed: float = 16.0
var _recoil_speed: float = 18.0


func trigger_squash(sx: float, sy: float, speed: float = 14.0) -> void:
	current_scale = Vector2(maxf(0.1, sx), maxf(0.1, sy))
	_scale_speed = maxf(1.0, speed)


func trigger_tilt(rad: float, speed: float = 16.0) -> void:
	current_rot = rad
	_rot_speed = maxf(1.0, speed)


func trigger_recoil(dx: float, speed: float = 18.0) -> void:
	recoil_offset_x = dx
	_recoil_speed = maxf(1.0, speed)


func sample_float_bob(time: float, amp_px: float, period_sec: float) -> float:
	if amp_px <= 0.0:
		bob_offset_y = 0.0
		return 0.0
	var period := maxf(0.05, period_sec)
	bob_offset_y = sin(time * (TAU / period)) * amp_px
	return bob_offset_y


func get_recoil_px() -> float:
	if absf(recoil_offset_x) < RECOIL_SNAP_EPS:
		return 0.0
	return recoil_offset_x


func step(delta: float) -> void:
	var dt := maxf(0.0, delta)
	if dt <= 0.0:
		return

	if current_scale != Vector2.ONE:
		var s_alpha := 1.0 - exp(-_scale_speed * dt)
		current_scale = current_scale.lerp(Vector2.ONE, s_alpha)
		if absf(current_scale.x - 1.0) < SCALE_SNAP_EPS and absf(current_scale.y - 1.0) < SCALE_SNAP_EPS:
			current_scale = Vector2.ONE

	if current_rot != 0.0:
		var r_alpha := 1.0 - exp(-_rot_speed * dt)
		current_rot = lerpf(current_rot, 0.0, r_alpha)
		if absf(current_rot) < ROT_SNAP_EPS:
			current_rot = 0.0

	if recoil_offset_x != 0.0:
		var x_alpha := 1.0 - exp(-_recoil_speed * dt)
		recoil_offset_x = lerpf(recoil_offset_x, 0.0, x_alpha)
		if absf(recoil_offset_x) < RECOIL_SNAP_EPS:
			recoil_offset_x = 0.0


func is_at_rest() -> bool:
	return current_scale == Vector2.ONE and current_rot == 0.0 and recoil_offset_x == 0.0


func reset() -> void:
	current_scale = Vector2.ONE
	current_rot = 0.0
	bob_offset_y = 0.0
	recoil_offset_x = 0.0


static func get_boss_profile(boss_id: String) -> Dictionary:
	return BOSS_PROFILES.get(boss_id, BOSS_PROFILES["nautilarch"])


static func compute_boss_living_state(boss_id: String, anim_time: float, state: String = "idle", facing_dir: float = -1.0) -> Dictionary:
	var prof := get_boss_profile(boss_id)
	var bob_amp := float(prof.get("bob_amp_px", 0.0))
	var bob_period := float(prof.get("bob_period_sec", 2.2))
	var offset_y := sin(anim_time * (TAU / maxf(0.05, bob_period))) * bob_amp if bob_amp > 0.0 else 0.0
	var scale_val := Vector2.ONE
	var rot_val := 0.0

	match boss_id:
		"nautilarch":
			if state == "telegraph":
				scale_val = prof.get("telegraph_scale", Vector2(1.05, 0.96))
		"coralia":
			if state == "attack" or state == "lunge":
				rot_val = deg_to_rad(float(prof.get("lunge_tilt_deg", 14.0))) * facing_dir
		"aurel":
			if state == "attack" or state == "lunge":
				rot_val = deg_to_rad(float(prof.get("lunge_tilt_deg", 18.0))) * facing_dir
		"nerea":
			if state == "telegraph":
				offset_y = float(prof.get("telegraph_lift_y", -6.0))
			elif state == "slam":
				offset_y = float(prof.get("slam_drop_y", 4.0))
				scale_val = prof.get("slam_squash", Vector2(1.15, 0.86))
		"orkanos":
			var roll_deg := float(prof.get("pitch_roll_deg", 2.5))
			rot_val = deg_to_rad(sin(anim_time * (TAU / maxf(0.05, bob_period))) * roll_deg)

	return {
		"offset_y": offset_y,
		"scale": scale_val,
		"rotation": rot_val,
		"profile": prof,
	}


## 펠라기아 둘레를 매끄럽게 도는 진주 고리 (코드로 그려서 4프레임 90도 끊김이 없음).
## 7-6 K6: 잉크셀 진주 — #040A10 잉크선 2.0px + 안쪽 2단 평면 셀(연분홍 진주색 바탕 → 위쪽 순백 빛 셀).
## 반투명 그라데이션 없이 불투명한 면 3겹을 겹쳐 그리고, 가장자리는 부드럽게(antialiased) 그립니다. 좌표는 반올림하지 않습니다.
const PEARL_RADIUS := 6.0                       # 잉크선 바깥까지 반지름 (지름 12px)
const PEARL_INK_WIDTH := 2.0
const PEARL_INK := Color("040A10")
const PEARL_SHADE := Color("F2CFD8")            # 연분홍 진주색 (아래쪽 셀)
const PEARL_LIGHT := Color("FFFFFF")            # 순백 (위쪽 빛 셀)
const PEARL_LIGHT_OFFSET := Vector2(-0.8, -0.9) # 빛 셀을 왼쪽 위로 살짝 치우침


static func draw_pelagia_orbit_pearls(canvas: Node2D, center: Vector2, anim_time: float, radius: float = 44.0, count: int = 4) -> void:
	var speed := 1.8
	var inner_r := PEARL_RADIUS - PEARL_INK_WIDTH
	for i in range(maxi(1, count)):
		var ang := anim_time * speed + float(i) * (TAU / float(maxi(1, count)))
		var p := Vector2(center.x + cos(ang) * radius, center.y + sin(ang) * (radius * 0.42))
		canvas.draw_circle(p, PEARL_RADIUS, PEARL_INK, true, -1.0, true)
		canvas.draw_circle(p, inner_r, PEARL_SHADE, true, -1.0, true)
		canvas.draw_circle(p + PEARL_LIGHT_OFFSET, inner_r * 0.62, PEARL_LIGHT, true, -1.0, true)
