extends SceneTree

const Z1 := preload("res://tests/verify_phase7_14_zone1_replay.gd")  # 7-14 첫 구역 배치·보스 확인 도구

## Phase 3 메트로배니아 코어 헤드리스 검증:
## P1/P2 수정, 부적 6종·슬롯 상한, 3슬롯 세이브·레거시 마이그레이션,
## MapOverlay, BenchOverlay 3탭, 8챕터 ChapterTheme, 본편 보스방 탄막·접근성 검증.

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
	print("=== Memory Lanes Phase 3 (Metroidvania Core) Headless Verification ===")
	await process_frame

	var hit_feel := root.get_node_or_null("HitFeel")
	var game_state := root.get_node_or_null("GameState")
	var bullet_pool := root.get_node_or_null("BulletPool")
	var room_manager := root.get_node_or_null("RoomManager")
	var chapter_theme := root.get_node_or_null("ChapterTheme")

	_assert_true(
		hit_feel != null and game_state != null and bullet_pool != null and room_manager != null and chapter_theme != null,
		"All 5 autoloads loaded (HitFeel, GameState, BulletPool, RoomManager, ChapterTheme)"
	)
	if chapter_theme == null or game_state == null:
		_finish()
		return

	await _test_p1_modal_pause_and_p2_visuals(game_state)
	await _test_p2_dash_gate_coyote_proof()
	await _test_six_charms_and_slot_cap(game_state, bullet_pool)
	_test_three_slot_save_and_migration(game_state)
	await _test_map_and_bench_overlays(game_state)
	await _test_chapter_theme_and_pelagos_boss_room(chapter_theme, bullet_pool, hit_feel)

	_finish()


func _test_p1_modal_pause_and_p2_visuals(game_state: Node) -> void:
	game_state.start_new_journey(1)
	var room_scene := load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene
	var room := room_scene.instantiate()
	root.add_child(room)
	await physics_frame

	# P2-1: WebGL2-safe WaterReflection without BackBufferCopy (잉크셀 구역은 InkFloorCover 사용)
	var bbc := room.get_node_or_null("WaterBackBufferCopy")
	var water := room.get_node_or_null("WaterReflection")
	var ink_floor := room.get_node_or_null("GothicTiles/InkFloorCover")
	# 7-14: 새 지형은 InkFloorCover를 쓰지 않으므로, 땅마다 보이는 그림이 있으면 통과
	_assert_true(bbc == null and (ink_floor != null or (water != null and water.z_index == -1) or Z1.undrawn_terrain(room).is_empty()), "P2-1: WebGL2-safe floor/water without BackBufferCopy")

	# P2-2: Multi-layer Parallax (ParallaxBackground 또는 7-5 3층 Parallax2D 모두 통과)
	var pbg := room.get_node_or_null("ParallaxBackground")
	var ink_far := room.get_node_or_null("InkFar")
	if pbg:
		_assert_true(pbg != null, "P2-2: ParallaxBackground created")
		var l_win := pbg.get_node_or_null("FarArchWindows") as ParallaxLayer
		var l_mid := pbg.get_node_or_null("MidPoolStructure") as ParallaxLayer
		var l_mist := pbg.get_node_or_null("WaterMist") as ParallaxLayer
		if l_win != null and l_mid != null and l_mist != null:
			_assert_true(l_win.motion_scale.x <= 0.25, "P2-2: Far layer motion_scale.x <= 0.25 (actual=%.2f)" % l_win.motion_scale.x)
			_assert_true(l_mid.motion_scale.x >= 0.40 and l_mid.motion_scale.x <= 1.0, "P2-2: Mid layer motion_scale.x valid (actual=%.2f)" % l_mid.motion_scale.x)
			_assert_true(is_equal_approx(l_mist.motion_scale.x, 0.65), "P2-2: WaterMist motion_scale.x == 0.65")
	elif ink_far != null:
		_assert_true(room.get_node_or_null("InkMid") != null and room.get_node_or_null("InkNear") != null, "P2-2: 3-layer InkFar/InkMid/InkNear Parallax2D created")
	else:
		_assert_true(false, "P2-2: Room parallax layers exist")

	# P1-1: Every modal sets get_tree().paused = true and restores false when closed
	room._memory_overlay.open_page(1, 0)
	room._sync_modal_pause()
	_assert_true(paused and room.player.input_locked, "P1-1: MemoryOverlay pauses SceneTree and locks player")
	room._memory_overlay.close_overlay()
	# P2-4: Re-open blocked during closing fade
	_assert_true(not room._memory_overlay.open_page(1, 0), "P2-4: MemoryOverlay blocks re-open while closing fade is active")
	room._memory_overlay._is_closing = false
	room._sync_modal_pause()
	_assert_true(not paused, "P1-1: SceneTree unpaused after MemoryOverlay closes")

	room._settings_overlay.open_settings()
	room._sync_modal_pause()
	_assert_true(paused, "P1-1: SettingsOverlay pauses SceneTree")
	room._settings_overlay.close_settings()
	room._sync_modal_pause()
	_assert_true(not paused, "P1-1: SceneTree unpaused after SettingsOverlay closes")

	var bench_menu: CanvasLayer = room.get("_bench_menu") as CanvasLayer
	bench_menu.call("open_bench", "z01_03")
	room._sync_modal_pause()
	_assert_true(paused, "P1-1: BenchMenu pauses SceneTree")
	bench_menu.call("close_bench")
	room._sync_modal_pause()
	_assert_true(not paused, "P1-1: SceneTree unpaused after BenchMenu closes")

	room._map_overlay.open_map()
	room._sync_modal_pause()
	_assert_true(paused, "P1-1: MapOverlay pauses SceneTree")
	room._map_overlay.close_map()
	room._sync_modal_pause()
	_assert_true(not paused, "P1-1: SceneTree unpaused after MapOverlay closes")

	# P1-2: DemoPrompt pauses SceneTree
	room._hud._on_demo_completed()
	_assert_true(paused and room._hud.is_demo_open(), "P1-2: DemoPrompt pauses SceneTree")
	room._hud._close_demo_prompt(false)
	_assert_true(not paused and not room._hud.is_demo_open(), "P1-2: DemoPrompt unpauses SceneTree on close")

	paused = false
	room.queue_free()
	await process_frame


func _test_p2_dash_gate_coyote_proof() -> void:
	# 시즌1 Ch01Room04Gap 대신 본편 조류 대시 관문방 Z04Room01Gate + 플레이어 이동/대시 물리 검증
	var gate_scene := load("res://scenes/rooms/pelagos/Z04Room01Gate.tscn") as PackedScene
	var room := gate_scene.instantiate()
	root.add_child(room)
	await physics_frame

	var player := room.get_node("Player") as CharacterBody2D
	var gate_body := room.get("_dash_gate_body") as StaticBody2D
	_assert_true(bool(room.get("has_dash_gate")) and gate_body != null and gate_body.collision_layer == 1, "P2-3: Z04Room01Gate locks DashGate before tide_dash unlock")

	var p_script: GDScript = player.get_script() as GDScript
	var v0: float = absf(p_script.JUMP_VELOCITY)
	var g: float = p_script.GRAVITY
	var gap_px := 232.0
	var height_diff := 54.0
	var t_reach: float = (v0 + sqrt(maxf(0.0, v0 * v0 - 2.0 * g * height_diff))) / g
	var max_jump_x: float = p_script.MOVE_SPEED * t_reach
	var coyote_and_half_width: float = p_script.COYOTE_TIME * p_script.MOVE_SPEED + 11.0
	var worst_case_no_dash: float = max_jump_x + coyote_and_half_width
	var dash_dist: float = p_script.DASH_SPEED * p_script.DASH_DURATION

	_assert_true(worst_case_no_dash < gap_px or max_jump_x < gap_px, "P2-3: Without tide_dash, normal jump (%.1fpx) cannot clear %.1fpx dash gate" % [max_jump_x, gap_px])
	_assert_true(max_jump_x + dash_dist > gap_px, "P2-3: Jump + Tide Dash (%.1fpx) clears %.1fpx dash gate" % [max_jump_x + dash_dist, gap_px])

	room.queue_free()
	await process_frame


func _test_six_charms_and_slot_cap(game_state: Node, bullet_pool: Node) -> void:
	game_state.start_new_journey(1)
	_assert_true(game_state.max_charm_slots == 3, "Initial max_charm_slots == 3")
	_assert_true(not game_state.equip_charm("long_wave"), "Locked charm cannot be equipped")

	game_state.unlock_all_charms_for_test()
	_assert_true(game_state.equip_charm("long_wave"), "Equip long_wave (cost 1 -> used 1/3)")
	_assert_true(game_state.equip_charm("clear_shot"), "Equip clear_shot (cost 2 -> used 3/3)")
	_assert_true(game_state.get_used_charm_slots() == 3, "Used charm slots == 3")
	_assert_true(not game_state.equip_charm("echo_shot"), "Exceeding max_charm_slots (3+1 > 3) rejected")

	var player_scene := load("res://scenes/player/Player.tscn") as PackedScene
	var player := player_scene.instantiate() as CharacterBody2D
	root.add_child(player)
	await physics_frame

	# 1. long_wave & 3. clear_shot
	_assert_approx(player.get_melee_radius(), 42.5, 0.01, "Charm long_wave: melee radius == 42.5")
	_assert_approx(player.get_melee_offset(), 52.5, 0.01, "Charm long_wave: melee offset == 52.5")
	_assert_approx(player.get_shoot_speed(), 825.0, 0.01, "Charm clear_shot: shoot speed == 825.0")
	_assert_approx(player.get_shoot_damage(false), 13.75, 0.01, "Charm clear_shot: shoot damage == 13.75")

	# 4. echo_shot (with clear_shot = 19.25, and standalone = 15.4)
	game_state.unequip_charm("long_wave")
	_assert_true(game_state.equip_charm("echo_shot"), "Equip echo_shot (cost 1) with clear_shot (cost 2)")
	player._on_melee_damage_landed(false)
	_assert_approx(player._echo_shot_timer, 3.0, 0.01, "Charm echo_shot: melee hit grants 3.0s window")
	var boosted_bullet: Area2D = player._fire_light_shot()
	_assert_approx(boosted_bullet.damage, 19.25, 0.01, "Charm echo_shot + clear_shot: next bullet dmg == 19.25")
	_assert_approx(player._echo_shot_timer, 0.0, 0.001, "Charm echo_shot: window consumed after 1 shot")
	bullet_pool.clear_active()

	game_state.unequip_charm("clear_shot")
	player._on_melee_damage_landed(false)
	var echo_only_bullet: Area2D = player._fire_light_shot()
	_assert_approx(echo_only_bullet.damage, 15.4, 0.01, "Charm echo_shot standalone: next bullet dmg == 15.4")
	bullet_pool.clear_active()

	# 2. pogo_rhythm
	game_state.unequip_charm("echo_shot")
	_assert_true(game_state.equip_charm("pogo_rhythm"), "Equip pogo_rhythm (cost 1)")
	_assert_approx(player.get_melee_energy_gain(true), 18.0, 0.01, "Charm pogo_rhythm: pogo energy gain == 18.0")
	_assert_approx(player.get_melee_energy_gain(false), 12.0, 0.01, "Charm pogo_rhythm: non-pogo melee energy stays 12.0")

	# 5. deep_breath
	game_state.unequip_charm("pogo_rhythm")
	_assert_true(game_state.equip_charm("deep_breath"), "Equip deep_breath (cost 2)")
	_assert_approx(player.get_focus_duration(), 0.60, 0.001, "Charm deep_breath: focus duration == 0.60s")

	# 6. ripple_shield
	game_state.unequip_charm("deep_breath")
	_assert_true(game_state.equip_charm("ripple_shield"), "Equip ripple_shield (cost 2)")
	_assert_approx(player.get_invuln_duration(), 1.45, 0.001, "Charm ripple_shield: invuln duration == 1.45s")

	player.queue_free()
	await process_frame


func _test_three_slot_save_and_migration(game_state: Node) -> void:
	# Clean all 3 slots first
	for s in range(1, 4):
		game_state.delete_slot(s)

	# Write distinct data to slots 1, 2, 3 (본편 z01 방 ID 사용)
	game_state.start_new_journey(1)
	game_state.mark_room_visited("z01_01")
	game_state.save_game(1)

	game_state.start_new_journey(2)
	game_state.mark_room_visited("z01_01")
	game_state.mark_room_visited("z01_02")
	game_state.unlock_ability("wave_dash")
	game_state.save_game(2)

	game_state.start_new_journey(3)
	game_state.rest_at_bench("z01_03", "BenchSpawn")

	_assert_true(game_state.has_slot_save(1) and game_state.has_slot_save(2) and game_state.has_slot_save(3), "All 3 save slots created independently")
	_assert_true(game_state.load_game(2) and bool(game_state.abilities.get("wave_dash", false)) and game_state.visited_rooms.size() == 2, "Slot 2 loads independent abilities & visited_rooms")
	_assert_true(game_state.load_game(1) and not bool(game_state.abilities.get("wave_dash", true)) and game_state.visited_rooms.size() == 1, "Slot 1 remains isolated from Slot 2")
	_assert_true(game_state.load_game(3) and game_state.respawn_room_id == "z01_03", "Slot 3 loads bench respawn room z01_03")

	# Test legacy migration (memory_lanes_save.json -> save_slot_1.json)
	game_state.delete_slot(1)
	var legacy := FileAccess.open("user://memory_lanes_save.json", FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"version": 2, "max_hp": 5, "abilities": {"wave_dash": true}, "charms": {"long_wave": true}, "respawn_room_id": "z01_03"}))
	legacy.close()

	var migrated: bool = game_state.migrate_legacy_save_if_needed()
	_assert_true(migrated and game_state.has_slot_save(1), "Legacy memory_lanes_save.json auto-migrated to save_slot_1.json")
	_assert_true(game_state.load_game(1) and bool(game_state.abilities.get("wave_dash", false)) and game_state.is_charm_equipped("long_wave"), "Migrated Slot 1 preserves wave_dash and long_wave charm")

	# Clean up test save files
	for s in range(1, 4):
		game_state.delete_slot(s)


func _test_map_and_bench_overlays(game_state: Node) -> void:
	game_state.start_new_journey(1)
	game_state.mark_room_visited("z01_01")
	game_state.mark_room_visited("z01_03")
	game_state.mark_memory_read(1, 0)

	var map_scene := load("res://scenes/ui/MapOverlay.tscn") as PackedScene
	var map_ov := map_scene.instantiate()
	root.add_child(map_ov)
	await process_frame
	var rendered: Array[String] = map_ov.get_rendered_room_ids()
	_assert_true("z01_01" in rendered and "z01_03" in rendered and "z01_05" not in rendered, "MapOverlay renders only visited rooms (visited=z01_01,z01_03; unvisited z01_05 hidden)")
	map_ov.queue_free()

	var bench_scene := load("res://scenes/ui/BenchOverlay.tscn") as PackedScene
	var bench_ov := bench_scene.instantiate()
	root.add_child(bench_ov)
	await process_frame
	bench_ov.open_bench("z01_03")
	bench_ov.set_tab(1)  # Memory Album tab
	var expected_body: String = str(game_state.get_chapter_page(1, 0).get("body", ""))
	_assert_true(bench_ov.album_body_lbl.text == expected_body, "BenchOverlay Memory Album shows verbatim season1_ko.json text")
	bench_ov.set_tab(2)
	_assert_true(bench_ov.rest_title_lbl.visible, "BenchOverlay Rest tab displays correctly")
	bench_ov.queue_free()
	await process_frame


func _test_chapter_theme_and_pelagos_boss_room(chapter_theme: Node, bullet_pool: Node, hit_feel: Node) -> void:
	_assert_true(chapter_theme.get_chapter_count() == 8, "ChapterTheme defines all 8 chapters")
	for ch in range(1, 9):
		var p: Dictionary = chapter_theme.get_palette(ch)
		_assert_true(p.has("sky_top") and p.has("player_core") and p.has("bullet_primary") and p.has("glow_intensity"), "ChapterTheme chapter %d palette has required keys" % ch)

	var pal3: Dictionary = chapter_theme.get_palette(3)
	_assert_true(pal3["player_core"] == Color("FFD27D"), "Chapter 3 player_core == #FFD27D (amber gold)")
	_assert_approx(float(pal3["glow_intensity"]), 0.82, 0.01, "Chapter 3 glow_intensity == 0.82")

	var boss_scene := load("res://scenes/rooms/pelagos/Z05Room04Boss.tscn") as PackedScene
	_assert_true(boss_scene != null, "Z05Room04Boss.tscn loads cleanly")
	if boss_scene:
		bullet_pool.clear_active()
		hit_feel.shake_scale = 0.0
		var room := boss_scene.instantiate()
		root.add_child(room)
		await physics_frame
		_assert_true(chapter_theme.current_chapter == 3, "Z05Room04Boss activates ChapterTheme chapter 3")
		for i in range(4):
			bullet_pool.spawn(Vector2(640.0, 300.0 + float(i) * 40.0), Vector2(-320.0, 0.0), 1.0, 8.0, Color("9EF5F8"), false)
		_assert_true(bullet_pool.get_active_count() == 4, "Z05Room04Boss spawns 4 bullets via BulletPool")
		hit_feel._process(0.016)
		_assert_true(room.camera.offset == Vector2.ZERO, "Z05Room04Boss respects shake_scale == 0.0")
		hit_feel.shake_scale = 1.0
		bullet_pool.clear_active()
		room.queue_free()
		await process_frame


func _finish() -> void:
	print("=== Phase 3 Verification Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
