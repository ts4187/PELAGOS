extends RefCounted
class_name AnimationJuice

## Reusable procedural animation juice helper (zero-Blender, P0-1 mixel-safe).
## Manages squash/stretch, lean/tilt, horizontal hit recoil, integer-snapped float bob,
## and canonical living-motion profiles for all 6 PELAGOS bosses.
## Always snaps back to exact scale == Vector2.ONE and rotation == 0.0 at rest.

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
	bob_offset_y = roundf(sin(time * (TAU / period)) * amp_px)
	return bob_offset_y


func get_recoil_px() -> float:
	if absf(recoil_offset_x) < RECOIL_SNAP_EPS:
		return 0.0
	return roundf(recoil_offset_x)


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
	var offset_y := roundf(sin(anim_time * (TAU / maxf(0.05, bob_period))) * bob_amp) if bob_amp > 0.0 else 0.0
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


static func draw_pelagia_orbit_pearls(canvas: Node2D, center: Vector2, anim_time: float, radius: float = 44.0, count: int = 4) -> void:
	## Smooth code-driven orbiting pearl ring (4 crisp pixel dots with 1px ink outline).
	## Eliminates 4-frame 90-degree stutter on Pelagia's ring without extra Blender frames.
	var ink_col := Color("040608")
	var rim_col := Color("54E8D0")
	var core_col := Color("F4FCFD")
	var speed := 1.8
	for i in range(maxi(1, count)):
		var ang := anim_time * speed + float(i) * (TAU / float(maxi(1, count)))
		var px := roundf(center.x + cos(ang) * radius)
		var py := roundf(center.y + sin(ang) * (radius * 0.42))
		canvas.draw_rect(Rect2(px - 3.0, py - 3.0, 6.0, 6.0), ink_col)
		canvas.draw_rect(Rect2(px - 2.0, py - 2.0, 4.0, 4.0), rim_col)
		canvas.draw_rect(Rect2(px - 1.0, py - 1.0, 2.0, 2.0), core_col)
