extends SceneTree

## Headless verification suite for Phase 4-1 / 7-6 (본편 초반 16방·능력·보스·기믹 검증):
## Covers Phase 3 QA P1-1/P2-1 fixes, 초반 16개 본편 방(z00~z05), Air Leap + pogo reset, Pulse Echo wall jump,
## BreakableWall 260px glow & 3-hit break, FatigueShadow/SuddenDrain/UrgentThought/AnxietyPulse, WaveBoss/PelagiaBoss,
## charm rewards + slot expansion (3->4), and verbatim story archive.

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
	await _test_nautilarch_and_pelagia_bosses(hit_feel, game_state, bullet_pool)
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

	# P1-1: 도트 구역 Z04Room01Gate의 FarArchWindows가 ParallaxBackground 최하단(index 0)에 배치되는지 확인
	var r_scene := load("res://scenes/rooms/pelagos/Z04Room01Gate.tscn") as PackedScene
	var r := r_scene.instantiate()
	root.add_child(r)
	await physics_frame
	var pbg := r.get_node_or_null("ParallaxBackground")
	var far := pbg.get_node_or_null("FarArchWindows") as ParallaxLayer if pbg else null
	if pbg != null:
		_assert_true(far != null and far.get_index() == 0 and far.get_node_or_null("FarBackdrop") != null, "P1-1: FarArchWindows is bottom-most ParallaxLayer (index 0)")
	else:
		_assert_true(r.get_node_or_null("InkFar") != null, "P1-1: InkFar 3-layer Parallax2D exists")
	r.queue_free()
	await process_frame


func _test_all_16_rooms_and_map(game_state: Node, room_manager: Node) -> void:
	game_state.start_new_journey(1)
	var early_16_rooms: Array[String] = [
		"z00_01", "z00_02",
		"z01_01", "z01_02", "z01_03", "z01_04", "z01_05", "z01_06",
		"z04_01", "z04_02", "z04_03", "z04_04",
		"z05_01", "z05_02", "z05_03", "z05_04",
	]
	for rid in early_16_rooms:
		var path: String = room_manager.get_room_scene_path(rid)
		var packed := load(path) as PackedScene
		_assert_true(packed != null, "Room %s loads (%s)" % [rid, path])
		if packed:
			var inst := packed.instantiate()
			root.add_child(inst)
			await physics_frame
			inst.queue_free()
			await process_frame

	var map_scene := load("res://scenes/ui/MapOverlay.tscn") as PackedScene
	var map_ov := map_scene.instantiate()
	root.add_child(map_ov)
	await process_frame
	_assert_true(map_ov.PELAGOS_ROOM_LAYOUT.size() == 32, "MapOverlay PELAGOS_ROOM_LAYOUT defines all 32 rooms")
	_assert_true(map_ov.get_rendered_room_ids().size() == 16, "MapOverlay tracks all 16 visited early rooms")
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

	# BreakableWall 단독 씬 + 본편 방(Z01Room01Plaza) 연동 검증 (시즌1 Ch03 방 제거 대응)
	var r01_scene := load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene
	var r01 := r01_scene.instantiate()
	root.add_child(r01)
	await physics_frame

	var wall_scene := load("res://scenes/objects/BreakableWall.tscn") as PackedScene
	var wall := wall_scene.instantiate()
	wall.set("wall_id", "z01_test_secret_wall")
	wall.position = Vector2(560.0, 460.0)
	r01.add_child(wall)
	await physics_frame

	r01.player.global_position = wall.global_position + Vector2(180.0, 0.0)
	await physics_frame
	_assert_true(wall.is_glowing, "BreakableWall glows within 260px when pulse_echo unlocked")

	wall.apply_ranged_damage(11.0)
	_assert_true(wall.hits_remaining == 3 and not wall.is_broken, "BreakableWall ignores ranged bullets")
	wall.apply_damage(24.0, false)
	wall.apply_damage(24.0, false)
	_assert_true(wall.hits_remaining == 1 and not wall.is_broken, "BreakableWall survives 2 melee hits")
	wall.apply_damage(24.0, false)
	_assert_true(wall.is_broken and wall.collision_layer == 0 and game_state.is_wall_broken("z01_test_secret_wall"), "BreakableWall breaks on 3rd melee hit and saves to GameState.broken_walls")
	r01.queue_free()
	await process_frame

	# 부적 해금 + 슬롯 확장(3 -> 4) + 중복 확장 방지 + 세이브/로드 영속성 검증
	game_state.unlock_charm("clear_shot")
	_assert_true(game_state.is_charm_unlocked("clear_shot"), "unlock_charm unlocks clear_shot")
	_assert_true(game_state.expand_charm_slots("z01_test_slot_1", 1), "expand_charm_slots expands max_charm_slots from 3 to 4")
	_assert_true(game_state.max_charm_slots == 4, "max_charm_slots == 4 after expansion")
	_assert_true(not game_state.expand_charm_slots("z01_test_slot_1", 1), "Duplicate slot expansion ID prevented")

	game_state.save_game(1)
	game_state.start_new_journey(1)
	game_state.load_game(1)
	_assert_true(game_state.is_wall_broken("z01_test_secret_wall") and game_state.max_charm_slots == 4, "Save/load persists broken_walls and max_charm_slots=4")
	await process_frame


func _test_new_enemies_and_chapter_scaling(game_state: Node, bullet_pool: Node) -> void:
	game_state.energy = 0.0

	# Phase 2 승계: FatigueShadow 기본(48HP/+10에너지) & SuddenDrain 기본(36HP/2발)
	var fs_base_scene := load("res://scenes/enemies/FatigueShadow.tscn") as PackedScene
	var fs_base := fs_base_scene.instantiate()
	root.add_child(fs_base)
	await physics_frame
	_assert_approx(fs_base.hp, 48.0, 0.01, "FatigueShadow base HP == 48")
	fs_base.apply_damage(48.0, false)
	_assert_true(fs_base.is_dead and is_equal_approx(game_state.energy, 10.0), "FatigueShadow awards +10 energy on defeat")
	fs_base.queue_free()

	bullet_pool.clear_active()
	var sd_scene := load("res://scenes/enemies/SuddenDrain.tscn") as PackedScene
	var sd := sd_scene.instantiate()
	root.add_child(sd)
	await physics_frame
	_assert_approx(sd.hp, 36.0, 0.01, "SuddenDrain HP == 36")
	sd._fire_volley()
	_assert_true(bullet_pool.get_active_count() == 2, "SuddenDrain fires 2 bullets through BulletPool")
	bullet_pool.clear_active()
	sd.queue_free()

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


func _test_nautilarch_and_pelagia_bosses(hit_feel: Node, game_state: Node, bullet_pool: Node) -> void:
	game_state.start_new_journey(1)
	bullet_pool.clear_active()
	hit_feel.reset_effects()

	# 1. WaveBoss (Nautilarch, z01_05) — 2페이즈 + 격파 시 조류 대시 해금
	var z01_boss_scene := load("res://scenes/rooms/pelagos/Z01Room05Boss.tscn") as PackedScene
	var r1 := z01_boss_scene.instantiate()
	root.add_child(r1)
	await physics_frame
	var wb := r1.get_node_or_null("WaveBoss")
	var barrier := r1.get_node_or_null("LeftBarrier") as StaticBody2D
	_assert_true(wb != null and barrier != null, "Z01Room05Boss has WaveBoss and LeftBarrier")
	_assert_true(barrier.collision_layer == 1, "LeftBarrier is locked during boss fight")
	_assert_approx(wb.hp, 1350.0, 0.01, "WaveBoss starts at 1350 HP")
	wb.apply_damage(675.0, false)
	_assert_true(wb.phase == 2, "WaveBoss enters Phase 2 at HP <= 675")
	wb.set("_phase_shield_timer", 0.0)
	wb.apply_damage(675.0, true)
	await process_frame
	_assert_true(wb.is_defeated and game_state.is_boss_defeated("z01_nautilarch"), "WaveBoss defeated and recorded as z01_nautilarch")
	_assert_true(barrier.collision_layer == 0, "LeftBarrier unlocks after WaveBoss defeat")
	_assert_true(bool(game_state.abilities.get("wave_dash", false)) and bool(game_state.get("has_tide_dash")), "Defeating WaveBoss unlocks tide_dash")
	r1.queue_free()
	await process_frame

	# 2. PelagiaBoss (z05_04) — 2페이즈 + 격파 시 1차 인장·해파리 활공 해금
	hit_feel.reset_effects()
	var z05_boss_scene := load("res://scenes/rooms/pelagos/Z05Room04Boss.tscn") as PackedScene
	var r5 := z05_boss_scene.instantiate()
	root.add_child(r5)
	await physics_frame
	var pb := r5.get_node_or_null("PelagiaBoss")
	_assert_true(pb != null and float(pb.get("hp")) > 0.0, "PelagiaBoss loaded cleanly in Z05Room04Boss")
	var half_hp := float(pb.get("hp")) * 0.55
	pb.apply_damage(half_hp, false)
	_assert_true(int(pb.get("phase")) == 2, "PelagiaBoss enters Phase 2 below 50% HP")
	pb.set("_phase_shield_timer", 0.0)
	pb.apply_damage(half_hp + 50.0, true)
	await process_frame
	_assert_true(bool(pb.get("is_defeated")) and game_state.is_boss_defeated("z05_pelagia"), "PelagiaBoss defeated and recorded as z05_pelagia")
	_assert_true(bool(game_state.call("is_seal_unlocked", "seal_1_lullaby")) and bool(game_state.get("has_jellyfish_glide")), "Defeating PelagiaBoss unlocks seal_1_lullaby & jellyfish_glide")
	r5.queue_free()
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
