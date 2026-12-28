extends SceneTree

const Z1 := preload("res://tests/verify_phase7_14_zone1_replay.gd")  # 7-14 첫 구역 배치·보스 확인 도구

## Headless verification suite for Phase 5-2c (Animation Juice & Hard-Pixel VFX):
## 1) AnimationJuice triggers (jump/land/dash/attack/recoil) snap back to Vector2.ONE & 0.0 within 0.6s
## 2) Player jump/land/dash/attack squash & lean activate, mirror syncs, Hand_R jump-attack VFX aligns, and rests at Vector2.ONE
## 3) WaveBoss (Nautilarch) retains 0% stagger, 0.09s 1-pass white_flash, micro-recoil, slam squash, and 6-boss profiles
## 4) Accessibility: GameState.shake_scale == 0.0 guarantees 0.0 camera shake amplitude across jump/land/attack/boss slam
## 5) All 5 core VFX textures load with 0 errors + WaterLandSplash spawns cleanly (PNG or hard-pixel fallback)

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
		printerr("[FAIL] %s" % label)


func _run_all() -> void:
	print("=== PELAGOS Phase 5-2c Animation Juice & VFX Headless Verification ===")
	await process_frame

	_test_animation_juice_restoration()
	_test_boss_6_living_profiles()
	await _test_player_juice_and_vfx_alignment()
	await _test_nautilarch_living_motion_and_zero_stagger()
	await _test_shake_scale_zero_accessibility()
	_test_vfx_textures_load()

	print("=== Phase 5-2c Verify Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_animation_juice_restoration() -> void:
	var j := AnimationJuice.new()
	_check(j.is_at_rest() and j.current_scale == Vector2.ONE and j.current_rot == 0.0, "AnimationJuice starts at exact Vector2.ONE and rot 0.0")

	var scenarios := [
		{"name": "jump_takeoff", "sx": 0.84, "sy": 1.18, "ss": 12.0, "rot": 0.0, "rs": 16.0, "rx": 0.0},
		{"name": "land_impact", "sx": 1.22, "sy": 0.80, "ss": 14.0, "rot": 0.0, "rs": 16.0, "rx": 0.0},
		{"name": "tide_dash", "sx": 1.26, "sy": 0.78, "ss": 14.0, "rot": deg_to_rad(7.0), "rs": 16.0, "rx": 0.0},
		{"name": "melee_impact", "sx": 1.14, "sy": 0.90, "ss": 14.0, "rot": deg_to_rad(10.0), "rs": 14.0, "rx": 2.0},
	]
	for sc in scenarios:
		j.reset()
		j.trigger_squash(float(sc["sx"]), float(sc["sy"]), float(sc["ss"]))
		if float(sc["rot"]) != 0.0:
			j.trigger_tilt(float(sc["rot"]), float(sc["rs"]))
		if float(sc["rx"]) != 0.0:
			j.trigger_recoil(float(sc["rx"]), 18.0)
		_check(not j.is_at_rest(), "AnimationJuice activates immediately on %s" % str(sc["name"]))
		for _step in range(36):  # 36 * (1/60) == 0.60s
			j.step(1.0 / 60.0)
		_check(
			j.current_scale == Vector2.ONE and j.current_rot == 0.0 and j.recoil_offset_x == 0.0 and j.is_at_rest(),
			"AnimationJuice %s snaps to exact Vector2.ONE & rot=0.0 within 0.6s" % str(sc["name"])
		)

	var bob := j.sample_float_bob(0.55, 3.0, 2.2)
	var bob_mid := j.sample_float_bob(0.20, 3.0, 2.2)
	_check(absf(bob) <= 3.0 and absf(bob_mid) <= 3.0 and not is_zero_approx(bob_mid), "AnimationJuice.sample_float_bob moves smoothly within +/-3px (bob=%s, mid=%s)" % [str(bob), str(bob_mid)])


func _test_boss_6_living_profiles() -> void:
	for bid in ["nautilarch", "coralia", "pelagia", "aurel", "nerea", "orkanos"]:
		var prof := AnimationJuice.get_boss_profile(bid)
		_check(is_equal_approx(float(prof.get("flash_duration", 0.0)), 0.09), "Boss profile %s enforces 0.09s 1-pass white_flash" % bid)
		_check(is_equal_approx(float(prof.get("recoil_px", 0.0)), 2.0), "Boss profile %s enforces 2.0px visual recoil" % bid)
	var pel := AnimationJuice.compute_boss_living_state("pelagia", 0.65, "idle", -1.0)
	_check(absf(float(pel["offset_y"])) <= 5.0 and not is_zero_approx(float(pel["offset_y"])), "Pelagia living motion uses smooth +/-5px sine float")
	var ork := AnimationJuice.compute_boss_living_state("orkanos", 0.85, "idle", -1.0)
	_check(absf(float(ork["rotation"])) <= deg_to_rad(2.6), "Orkanos living motion computes smooth +/-2.5 deg pitch roll")


func _test_player_juice_and_vfx_alignment() -> void:
	var room_scene := load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene
	_check(room_scene != null, "Z01Room01Plaza.tscn loads for Player Juice verification")
	if room_scene == null:
		return
	var room := room_scene.instantiate()
	root.add_child(room)
	await process_frame

	var player := room.get_node_or_null("Player") as CharacterBody2D
	_check(player != null, "Player node found")
	if player == null:
		room.queue_free()
		return

	var anim_sp := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var cloak := player.get_node_or_null("CloakSprite") as Sprite2D
	var weapon := player.get_node_or_null("WeaponSprite") as Sprite2D
	var mirror := player.get_node_or_null("MirrorSprite") as Sprite2D
	var lantern := player.get_node_or_null("LanternSprite") as Sprite2D
	var juice := player.call("get_animation_juice") as AnimationJuice
	_check(anim_sp != null and cloak != null and weapon != null and mirror != null and juice != null, "Player has AnimatedSprite2D, CloakSprite, WeaponSprite, MirrorSprite, and AnimationJuice")
	_check(lantern != null and not lantern.visible, "Player keeps left-hand LanternSprite hidden")

	# 1) Jump takeoff squash & stretch + mirror sync (7-11: 384x384 시트는 texel_scale=0.5 기준)
	juice.trigger_squash(0.84, 1.18, 12.0)
	player._update_visuals(0.016)
	var base_ts_jump := float(player.call("_get_inkcel_spec", String(anim_sp.animation))["texel_scale"])
	_check(anim_sp.scale.x < base_ts_jump and anim_sp.scale.y > base_ts_jump and cloak.scale.x < 1.0, "Player jump triggers vertical stretch on AnimatedSprite2D & CloakSprite (base texel_scale=%.2f)" % base_ts_jump)
	_check(weapon.scale == cloak.scale, "Player WeaponSprite matches CloakSprite AnimationJuice scale")
	_check(is_equal_approx(mirror.scale.x, cloak.scale.x) and mirror.scale.y < 0.0, "Player MirrorSprite syncs squash/stretch")

	# 2) Landing impact squash + WaterLandSplash spawn
	var children_before := room.get_child_count()
	player.call("_spawn_water_land_splash", player.global_position + Vector2(0.0, 18.0))
	juice.trigger_squash(1.22, 0.80, 14.0)
	player._update_visuals(0.016)
	var base_ts_land := float(player.call("_get_inkcel_spec", String(anim_sp.animation))["texel_scale"])
	_check(anim_sp.scale.x > base_ts_land and anim_sp.scale.y < base_ts_land, "Player land triggers horizontal squash on AnimatedSprite2D (base texel_scale=%.2f)" % base_ts_land)
	_check(room.get_child_count() > children_before, "Player landing spawns WaterLandSplash node cleanly")

	# 3) Melee 3-stage elasticity + Jump-Attack Hand_R VFX vertical alignment
	player.velocity = Vector2(0.0, -320.0)
	player.call("_start_melee", Vector2.RIGHT)
	player._update_visuals(0.008)
	_check(anim_sp.rotation < 0.0, "Player melee startup applies -8 deg anticipation tilt")
	player.call("_tick_timers", 0.04)
	player._update_visuals(0.008)
	var base_ts_melee := float(player.call("_get_inkcel_spec", String(anim_sp.animation))["texel_scale"])
	_check(anim_sp.rotation > 0.0 and anim_sp.scale.x > base_ts_melee, "Player melee active applies +10 deg impact tilt & stretch (base texel_scale=%.2f)" % base_ts_melee)

	var slash := player._active_slash as Node2D
	var expected_off: Vector2 = player.call("get_hand_r_slash_offset", Vector2.RIGHT, player.call("get_melee_reach_multiplier"))
	_check(slash != null and expected_off.y < 0.0, "Airborne jump-attack slash VFX aligns above waist at Hand_R height (offset.y=%.1f)" % expected_off.y)
	if slash:
		var old_y := slash.global_position.y
		player.global_position.y -= 28.0
		slash._process(0.016)
		_check(slash.global_position.y < old_y - 20.0, "Airborne SlashEffect tracks player vertically during jump rise")

	# 4) Settle to rest -> exact Vector2(texel_scale, texel_scale) & rotation == 0.0
	player.velocity = Vector2.ZERO
	player._melee_startup_timer = 0.0
	player._melee_active_timer = 0.0
	for _i in range(45):
		juice.step(1.0 / 60.0)
		player._update_visuals(1.0 / 60.0)
	var base_ts_rest := float(player.call("_get_inkcel_spec", String(anim_sp.animation))["texel_scale"])
	var rest_scale := Vector2(base_ts_rest, base_ts_rest)
	_check(anim_sp.scale == rest_scale and anim_sp.rotation == 0.0, "Player AnimatedSprite2D snaps back to exact scale=(%.2f,%.2f) & rot=0.0 at rest" % [base_ts_rest, base_ts_rest])
	_check(cloak.scale == Vector2.ONE and weapon.scale == Vector2.ONE, "Player hidden legacy nodes snap back to exact scale=(1,1) at rest")

	room.queue_free()
	await process_frame


func _test_nautilarch_living_motion_and_zero_stagger() -> void:
	var room_scene := load("res://scenes/rooms/pelagos/Z01Room05Boss.tscn") as PackedScene
	_check(room_scene != null, "Z01Room05Boss.tscn loads for Nautilarch Juice verification")
	if room_scene == null:
		return
	var room := room_scene.instantiate()
	root.add_child(room)
	await process_frame

	var boss := room.get_node_or_null("WaveBoss")
	var spr := boss.get_node_or_null("GothicBossSprite") as Sprite2D if boss else null
	_check(boss != null and spr != null, "WaveBoss and GothicBossSprite exist")
	if boss == null or spr == null:
		room.queue_free()
		return

	# Idle hydro-pressure bob (±3px smooth ink-cel float)
	boss._physics_process(0.55)
	_check(absf(spr.position.y - (-10.0)) <= 3.0, "Nautilarch idle hydro bob stays smoothly within +/-3px")

	# Damage during telegraph -> 0% stagger + 0.09s white_flash + visual recoil
	# 7-14: 옛 공격 이름을 억지로 넣지 않고, 예고가 저절로 시작될 때까지 돌린 뒤 때린다 (기준 값은 그대로)
	Z1.skip_boss_intro(room)
	var kind: String = Z1.step_to_telegraph(boss)
	_check(kind != "", "Nautilarch starts a telegraph on its own (%s)" % kind)
	var tg_before: float = Z1.telegraph_clock(boss)
	boss.apply_damage(15.0, false)
	var bjuice := boss.call("get_animation_juice") as AnimationJuice
	_check(is_equal_approx(Z1.telegraph_clock(boss), tg_before) and Z1.telegraph_kind(boss) == kind, "Nautilarch keeps 0% hitstun (telegraph timer uninterrupted)")
	_check(is_equal_approx(boss._hit_flash_timer, 0.09), "Nautilarch triggers 0.09s 1-pass white_flash")
	_check(bjuice != null and absf(bjuice.recoil_offset_x) >= 1.5, "Nautilarch triggers visual micro-recoil without stagger")

	# Anchor slam triggers squash (1.18, 0.84) and restores to Vector2.ONE
	# 7-14: 찌르는 공격에는 찌그러짐이 없을 수 있으므로, 20초 싸우는 동안 나온 공격 중에서 찾는다
	for _i in range(1200):
		boss._physics_process(1.0 / 60.0)
		if spr.scale.x > 1.05 and spr.scale.y < 0.95:
			break
	_check(spr.scale.x > 1.05 and spr.scale.y < 0.95, "Nautilarch slam triggers impact squash (1.18x0.84)")
	for _i in range(45):
		boss._physics_process(1.0 / 60.0)
	_check(bjuice.current_scale == Vector2.ONE, "Nautilarch slam squash snaps back to Vector2.ONE")

	var bp := root.get_node_or_null("BulletPool")
	if bp:
		bp.call("clear_active")
	room.queue_free()
	await process_frame


func _test_shake_scale_zero_accessibility() -> void:
	var gs := root.get_node_or_null("GameState")
	var hf := root.get_node_or_null("HitFeel")
	_check(gs != null and hf != null, "GameState and HitFeel autoloads loaded")
	if gs == null or hf == null:
		return

	var room_scene := load("res://scenes/rooms/pelagos/Z01Room05Boss.tscn") as PackedScene
	var room := room_scene.instantiate()
	root.add_child(room)
	await process_frame

	var cam := room.get_node_or_null("Camera2D") as Camera2D
	var boss := room.get_node_or_null("WaveBoss")
	var player := room.get_node_or_null("Player")
	gs.set("shake_scale", 0.0)
	_check(is_equal_approx(float(hf.get("shake_scale")), 0.0), "Setting GameState.shake_scale = 0.0 syncs HitFeel.shake_scale = 0.0")

	# Trigger jump/land, melee, heavy hit, and boss slam shakes
	hf.call("trigger_shake", 8.5, 0.25, Vector2(-6.0, 4.0))
	if boss:
		# 7-14: 2페이즈로 바꾼 뒤 12초 동안 나오는 모든 공격에서 카메라가 움직이지 않는지 매 프레임 본다
		Z1.skip_boss_intro(room)
		boss.apply_damage(float(boss.max_hp) * 0.5 + 1.0, true)
		_check(int(boss.phase) == 2, "WaveBoss is in Phase 2 before the shake check (hp=%.0f)" % float(boss.hp))
		var fired: Array[String] = []
		boss.connect("boss_attack_fired", func(k: String) -> void: fired.append(k))
		var worst := 0.0
		for _i in range(720):
			boss._physics_process(1.0 / 60.0)
			hf._process(1.0 / 60.0)
			worst = maxf(worst, cam.offset.length())
		_check(fired.size() >= 3 and worst == 0.0, "Accessibility: shake_scale == 0.0 keeps Camera2D.offset at zero through %d boss attacks (worst=%.2f)" % [fired.size(), worst])
		boss.apply_damage(20.0, true)
	if player:
		player.call("_start_melee", Vector2.RIGHT, true)
	hf._process(0.016)
	_check(cam != null and cam.offset == Vector2.ZERO, "Accessibility: shake_scale == 0.0 keeps Camera2D.offset == Vector2.ZERO across attack & boss slam")
	_check(is_equal_approx(float(hf.get("_shake_intensity")), 0.0) and hf.get("_kick_offset") == Vector2.ZERO, "Accessibility: shake_scale == 0.0 keeps internal shake & kick at exact zero")

	gs.set("shake_scale", 1.0)
	var bp := root.get_node_or_null("BulletPool")
	if bp:
		bp.call("clear_active")
	room.queue_free()
	await process_frame


func _test_vfx_textures_load() -> void:
	var ink_tex := load("res://assets/inkcel/player/player_attack_vfx_5f.png") as Texture2D
	_check(ink_tex != null and ink_tex.get_width() > 0 and ink_tex.get_height() > 0, "2D ink-cel player attack VFX loads cleanly: player_attack_vfx_5f.png")

	var vfx_pairs: Array[Array] = [
		["res://assets/inkcel/vfx/bullet_comet.png", "res://assets/vfx/bullet_comet.png"],
		["res://assets/inkcel/vfx/impact_spark.png", "res://assets/vfx/impact_spark.png"],
		["res://assets/inkcel/vfx/ripple_ring.png", "res://assets/vfx/ripple_ring.png"],
		["res://assets/inkcel/vfx/glow_cell.png", "res://assets/vfx/soft_particle.png"],
		["res://assets/inkcel/vfx/water_land_splash.png", "res://assets/vfx/water_land_splash.png"],
	]
	for pair in vfx_pairs:
		var path := str(pair[0]) if ResourceLoader.exists(str(pair[0])) else str(pair[1])
		var tex := load(path) as Texture2D
		_check(tex != null and tex.get_width() > 0 and tex.get_height() > 0, "VFX texture loads cleanly: %s" % path)
