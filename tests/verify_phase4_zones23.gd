extends SceneTree

## Headless verification suite for Phase 4-1 (Zones 2-3 Expansion, 16 rooms).
## Covers Phase 3 QA P1-1/P2-1 fixes, 16 rooms, Air Leap + pogo reset, Pulse Echo wall jump,
## BreakableWall 260px glow & 3-hit break, UrgentThought & AnxietyPulse, ClockBoss & SignalBoss,
## charm rewards + slot expansion (3->4), and Chapters 2-3 verbatim story.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _assert_approx(actual: float, expected: float, tolerance: float, label: String) -> void:
	var ok := absf(actual - expected) <= tolerance
	if ok:
		_passed += 1
		print("[PASS] %s (actual=%.4f, expected=%.4f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.4f, expected=%.4f, tol=%.4f)" % [label, actual, expected, tolerance])


func _run_all() -> void:
	print("=== Memory Lanes Phase 4-1 (Zones 2-3 Expansion) Headless Verification ===")
	await process_frame

	var hit_feel := root.get_node_or_null("HitFeel")
	var game_state := root.get_node_or_null("GameState")
	var bullet_pool := root.get_node_or_null("BulletPool")
	var room_manager := root.get_node_or_null("RoomManager")

	_assert_true(hit_feel != null and game_state != null and bullet_pool != null and room_manager != null, "Core autoloads loaded")
	if game_state == null or room_manager == null:
		_finish()
		return

	await _test_phase3_qa_p1_p2_fixes(game_state)
	await _test_all_16_rooms_and_map(game_state, room_manager)
	await _test_air_leap_and_pulse_echo_abilities(game_state)
	await _test_breakable_wall_and_rewards(game_state)
	await _test_new_enemies_and_chapter_scaling(game_state, bullet_pool)
	await _test_clock_and_signal_bosses(hit_feel, game_state, bullet_pool)
	await _test_ch2_ch3_verbatim_story_and_album(game_state)

	# Cleanup temporary save slots
	for s in range(1, 4):
		game_state.delete_slot(s)

	_finish()


func _test_phase3_qa_p1_p2_fixes(game_state: Node) -> void:
	# P2-1: Closing SettingsOverlay on empty slots must NOT create save_slot_1.json
	for s in range(1, 4):
		game_state.delete_slot(s)
	var settings_scene := load("res://scenes/ui/SettingsOverlay.tscn") as PackedScene
	var settings := settings_scene.instantiate()
	root.add_child(settings)
	await process_frame
	settings.open_settings()
	settings.close_settings()
	_assert_true(not game_state.has_slot_save(1), "P2-1: Closing SettingsOverlay does not create save_slot_1.json on empty slot")
	_assert_true(FileAccess.file_exists("user://settings.json"), "P2-1: Global settings saved to user://settings.json")
	settings.queue_free()

	# P1-1: Gothic FarArchWindows backdrop is first child of ParallaxBackground (index 0, behind MidPoolStructure & WaterMist)
	var r_scene := load("res://scenes/rooms/Ch01Room01Entrance.tscn") as PackedScene
	var r := r_scene.instantiate()
	root.add_child(r)
	await physics_frame
	var pbg := r.get_node_or_null("ParallaxBackground")
	var far := pbg.get_node_or_null("FarArchWindows") as ParallaxLayer if pbg else null
	_assert_true(far != null and far.get_index() == 0 and far.get_node_or_null("FarBackdrop") != null, "P1-1: Gothic FarArchWindows is bottom-most ParallaxLayer (index 0)")
	r.queue_free()
	await process_frame


func _test_all_16_rooms_and_map(game_state: Node, room_manager: Node) -> void:
	game_state.start_new_journey(1)
	var all_rooms: Array[String] = [
		"ch01_01", "ch01_02", "ch01_03", "ch01_04", "ch01_05",
		"ch02_01", "ch02_02", "ch02_03", "ch02_04", "ch02_05",
		"ch03_01", "ch03_02", "ch03_03", "ch03_04", "ch03_05", "ch03_06",
	]
	for rid in all_rooms:
		var path: String = room_manager.get_room_scene_path(rid)
		var packed := load(path) as PackedScene
		_assert_true(packed != null, "Room %s loads (%s)" % [rid, path])
		if packed:
			var inst := packed.instantiate()
			root.add_child(inst)
			await physics_frame
			if rid == "ch02_04":
				_assert_true(inst.room_height == 1280, "ch02_04 vertical belfry room_height == 1280")
				var p_base := inst.get_node("PlatformBase") as StaticBody2D
				var p_mid := inst.get_node("PlatformMid") as StaticBody2D
				_assert_true((p_base.position.y - p_mid.position.y) <= 125.0, "P2-2 Fix: ch02_04 PlatformBase->PlatformMid step <= 125px (actual=%.1fpx)" % (p_base.position.y - p_mid.position.y))
			elif rid == "ch02_05":
				var ledge := inst.get_node_or_null("PlatformExitLedge") as StaticBody2D
				var r_exit := inst.get_node_or_null("RightExit") as Area2D
				_assert_true(ledge != null and r_exit != null, "P1 Fix: ch02_05 has elevated PlatformExitLedge and RightExit")
				if ledge:
					var ledge_top_y := ledge.position.y - 6.0
					var rise_from_floor := 585.0 - ledge_top_y
					_assert_approx(rise_from_floor, 230.0, 2.0, "P1 Fix: ch02_05 right window ledge is 230px above floor (gated by Air Leap)")
			inst.queue_free()
			await process_frame

	var map_scene := load("res://scenes/ui/MapOverlay.tscn") as PackedScene
	var map_ov := map_scene.instantiate()
	root.add_child(map_ov)
	await process_frame
	_assert_true(map_ov.ROOM_LAYOUT.size() == 16, "MapOverlay ROOM_LAYOUT defines all 16 rooms")
	_assert_true(map_ov.get_rendered_room_ids().size() == 16, "MapOverlay tracks all 16 visited rooms")
	map_ov.queue_free()
	await process_frame


func _test_air_leap_and_pulse_echo_abilities(game_state: Node) -> void:
	game_state.start_new_journey(1)
	var p_scene := load("res://scenes/player/Player.tscn") as PackedScene
	var player := p_scene.instantiate() as CharacterBody2D
	root.add_child(player)
	await physics_frame

	# Air Leap locked -> unlocked -> 1 air jump -> pogo resets both air_leap and dash_cd
	_assert_true(not player.try_air_leap(), "Air Leap blocked while locked")
	game_state.unlock_ability("air_leap")
	_assert_true(player.try_air_leap(), "Air Leap executes once when unlocked")
	_assert_approx(player.velocity.y, -590.0, 0.01, "Air Leap velocity.y == -590.0")
	_assert_true(not player.try_air_leap(), "Second Air Leap blocked before floor/pogo reset")
	player._dash_cd_timer = 0.45
	player._apply_pogo_rebound()
	_assert_true(player._air_leaps_left == 1 and is_equal_approx(player._dash_cd_timer, 0.0), "Pogo rebound resets both _air_leaps_left and _dash_cd_timer")

	# Pulse Echo wall slide & wall jump
	_assert_true(not player.try_wall_jump(1.0), "Wall jump blocked while pulse_echo locked")
	game_state.unlock_ability("pulse_echo")
	var p_script: GDScript = player.get_script() as GDScript
	_assert_approx(p_script.MAX_WALL_SLIDE_SPEED, 140.0, 0.01, "MAX_WALL_SLIDE_SPEED == 140.0")
	_assert_true(player.try_wall_jump(1.0), "Wall jump succeeds with pulse_echo")
	_assert_approx(player.velocity.x, 320.0, 0.01, "Wall jump velocity.x == 320.0")
	_assert_approx(player.velocity.y, -600.0, 0.01, "Wall jump velocity.y == -600.0")
	_assert_approx(player._wall_jump_lock_timer, 0.12, 0.001, "Wall jump horizontal lock == 0.12s")

	player.queue_free()
	await process_frame


func _test_breakable_wall_and_rewards(game_state: Node) -> void:
	game_state.start_new_journey(1)
	game_state.unlock_ability("pulse_echo")

	# BreakableWall in ch03_04: glows within 260px, ignores ranged, breaks in 3 melee hits, persists
	var r04_scene := load("res://scenes/rooms/Ch03Room04EcgShaft.tscn") as PackedScene
	var r04 := r04_scene.instantiate()
	root.add_child(r04)
	await physics_frame

	var wall := r04.get_node_or_null("BreakableWall")
	var secret_exit := r04.get_node_or_null("SecretExit") as Area2D
	_assert_true(wall != null and secret_exit != null, "Ch03Room04EcgShaft has BreakableWall and SecretExit")
	_assert_true(secret_exit.position.x < wall.position.x and wall.position.y < 420.0, "P0 Fix: SecretExit is behind BreakableWall on upper-left ledge, leaving ground corridor clear")
	_assert_true(r04.secret_wall_id == "ch03_04_secret_wall", "P0 Fix: SecretExit guarded by secret_wall_id == ch03_04_secret_wall")

	# P2-1: ECG barrage spawns relative to camera/room_width in 1920px room
	var bullet_pool := root.get_node("BulletPool")
	bullet_pool.clear_active()
	r04.camera.global_position.x = 1280.0
	r04._fire_ecg_barrage()
	var spawned_right := false
	for b in bullet_pool._active:
		if b.global_position.x > 1600.0:
			spawned_right = true
			break
	_assert_true(spawned_right, "P2-1 Fix: ECG barrage spawns near right edge of 1920px room (>1600px)")
	bullet_pool.clear_active()

	r04.player.global_position = wall.global_position + Vector2(180.0, 0.0)
	await physics_frame
	_assert_true(wall.is_glowing, "BreakableWall glows within 260px when pulse_echo unlocked")

	wall.apply_ranged_damage(11.0)
	_assert_true(wall.hits_remaining == 3 and not wall.is_broken, "BreakableWall ignores ranged bullets")
	wall.apply_damage(24.0, false)
	wall.apply_damage(24.0, false)
	_assert_true(wall.hits_remaining == 1 and not wall.is_broken, "BreakableWall survives 2 melee hits")
	wall.apply_damage(24.0, false)
	_assert_true(wall.is_broken and wall.collision_layer == 0 and game_state.is_wall_broken("ch03_04_secret_wall"), "BreakableWall breaks on 3rd melee hit and saves to GameState.broken_walls")
	r04.queue_free()
	await process_frame

	# Hidden Archive ch03_05: clear_shot charm + slot expansion 3 -> 4
	var r05_scene := load("res://scenes/rooms/Ch03Room05HiddenArchive.tscn") as PackedScene
	var r05 := r05_scene.instantiate()
	root.add_child(r05)
	await physics_frame
	var charm_node := r05.get_node_or_null("ClearShotCharm")
	var slot_node := r05.get_node_or_null("SlotExpansion1")
	_assert_true(charm_node != null and slot_node != null, "Ch03Room05HiddenArchive has ClearShotCharm and SlotExpansion1")
	charm_node.trigger_interact()
	slot_node.trigger_interact()
	_assert_true(game_state.is_charm_unlocked("clear_shot"), "ClearShotCharm unlocks clear_shot")
	_assert_true(game_state.max_charm_slots == 4, "SlotExpansion1 expands max_charm_slots from 3 to 4")
	_assert_true(not game_state.expand_charm_slots("ch03_05_slot_1", 1), "Duplicate slot expansion ID prevented")

	# Verify save/load persists broken_walls and max_charm_slots == 4
	game_state.save_game(1)
	game_state.start_new_journey(1)
	game_state.load_game(1)
	_assert_true(game_state.is_wall_broken("ch03_04_secret_wall") and game_state.max_charm_slots == 4, "Save/load persists broken_walls and max_charm_slots=4")
	r05.queue_free()
	await process_frame


func _test_new_enemies_and_chapter_scaling(game_state: Node, bullet_pool: Node) -> void:
	game_state.energy = 0.0

	var ut_scene := load("res://scenes/enemies/UrgentThought.tscn") as PackedScene
	var ut := ut_scene.instantiate()
	root.add_child(ut)
	await physics_frame
	_assert_approx(ut.hp, 42.0, 0.01, "UrgentThought HP == 42")
	ut.apply_damage(42.0, false)
	_assert_true(ut.is_dead and is_equal_approx(game_state.energy, 12.0), "UrgentThought awards +12 energy on defeat")
	ut.queue_free()

	bullet_pool.clear_active()
	var ap_scene := load("res://scenes/enemies/AnxietyPulse.tscn") as PackedScene
	var ap := ap_scene.instantiate()
	root.add_child(ap)
	await physics_frame
	_assert_approx(ap.hp, 54.0, 0.01, "AnxietyPulse HP == 54")
	ap._fire_8way_pulse()
	_assert_true(bullet_pool.get_active_count() == 8, "AnxietyPulse fires 8 bullets via BulletPool")
	bullet_pool.clear_active()
	ap.apply_damage(54.0, false)
	_assert_true(ap.is_dead and is_equal_approx(game_state.energy, 26.0), "AnxietyPulse awards +14 energy on defeat")
	ap.queue_free()

	# Chapter HP scaling check on FatigueShadow (ch2 = x1.15, ch3 = x1.30)
	var fs_scene := load("res://scenes/enemies/FatigueShadow.tscn") as PackedScene
	var fs2 := fs_scene.instantiate()
	fs2.chapter_index = 2
	root.add_child(fs2)
	var fs3 := fs_scene.instantiate()
	fs3.chapter_index = 3
	root.add_child(fs3)
	await physics_frame
	_assert_approx(fs2.hp, 48.0 * 1.15, 0.05, "FatigueShadow ch2 HP scaled x1.15")
	_assert_approx(fs3.hp, 48.0 * 1.30, 0.05, "FatigueShadow ch3 HP scaled x1.30")
	fs2.queue_free()
	fs3.queue_free()
	await process_frame


func _test_clock_and_signal_bosses(hit_feel: Node, game_state: Node, bullet_pool: Node) -> void:
	game_state.start_new_journey(1)
	bullet_pool.clear_active()
	hit_feel.reset_effects()

	# 1. ClockBoss (Ch2)
	var ch2_boss_scene := load("res://scenes/rooms/Ch02Room05Boss.tscn") as PackedScene
	var r2 := ch2_boss_scene.instantiate()
	root.add_child(r2)
	await physics_frame
	var cb := r2.get_node_or_null("ClockBoss")
	_assert_true(cb != null and is_equal_approx(cb.hp, 640.0), "ClockBoss starts at 640 HP")
	_assert_true(cb.boss_name == str(game_state.get_chapter(2).get("boss_name", "")), "ClockBoss name loaded from season1_ko.json")
	cb.apply_damage(320.0, false)
	_assert_true(cb.phase == 2 and is_equal_approx(r2._world_env.environment.glow_intensity, 0.86), "ClockBoss enters Phase 2 at HP <= 320 with glow 0.86")
	cb.apply_damage(320.0, true)
	await process_frame
	_assert_true(cb.is_defeated and game_state.is_boss_defeated("ch_02_clock"), "ClockBoss defeated and recorded")
	var found_air_orb := false
	for c in r2.get_children():
		if c is Area2D and c.get("fragment_type") == 3:
			found_air_orb = true
			c.trigger_interact()
			break
	_assert_true(found_air_orb and bool(game_state.abilities.get("air_leap", false)), "ClockBoss defeat spawns Air Leap orb and unlocks air_leap")
	r2.queue_free()
	await process_frame

	# 2. SignalBoss (Ch3)
	hit_feel.reset_effects()
	var ch3_boss_scene := load("res://scenes/rooms/Ch03Room06Boss.tscn") as PackedScene
	var r3 := ch3_boss_scene.instantiate()
	root.add_child(r3)
	await physics_frame
	var sb := r3.get_node_or_null("SignalBoss")
	_assert_true(sb != null and is_equal_approx(sb.hp, 760.0), "SignalBoss starts at 760 HP")
	_assert_true(sb.boss_name == str(game_state.get_chapter(3).get("boss_name", "")), "SignalBoss name loaded from season1_ko.json")
	sb.apply_damage(380.0, false)
	_assert_true(sb.phase == 2 and is_equal_approx(r3._world_env.environment.glow_intensity, 0.96), "SignalBoss enters Phase 2 at HP <= 380 with glow 0.96")
	sb.apply_damage(380.0, true)
	await process_frame
	_assert_true(sb.is_defeated and game_state.is_boss_defeated("ch_03_signal"), "SignalBoss defeated and recorded")
	var found_echo_orb := false
	for c in r3.get_children():
		if c is Area2D and c.get("fragment_type") == 4:
			found_echo_orb = true
			c.trigger_interact()
			break
	_assert_true(found_echo_orb and bool(game_state.abilities.get("pulse_echo", false)), "SignalBoss defeat spawns Pulse Echo orb and unlocks pulse_echo")
	r3.queue_free()
	hit_feel.reset_effects()
	bullet_pool.clear_active()
	await process_frame


func _test_ch2_ch3_verbatim_story_and_album(game_state: Node) -> void:
	var ov_scene := load("res://scenes/ui/MemoryOverlay.tscn") as PackedScene
	var ov := ov_scene.instantiate()
	root.add_child(ov)
	await process_frame

	for ch in [2, 3]:
		for pi in [0, 1]:
			var expected: Dictionary = game_state.get_chapter_page(ch, pi)
			var ok: bool = ov.open_page(ch, pi)
			_assert_true(ok and ov.body_label.text == str(expected.get("body", "")), "Chapter %d page %d verbatim text matches season1_ko.json" % [ch, pi])
	ov.queue_free()

	var bench_scene := load("res://scenes/ui/BenchOverlay.tscn") as PackedScene
	var bench := bench_scene.instantiate()
	root.add_child(bench)
	await process_frame
	_assert_true(bench._get_album_entries().size() == 8, "BenchOverlay Memory Album indexes all 8 pages across Chapters 1-3")
	bench.queue_free()
	await process_frame


func _finish() -> void:
	print("=== Phase 4-1 Verification Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
