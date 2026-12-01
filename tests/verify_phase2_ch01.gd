extends SceneTree

## Headless verification suite for Chapter 1 Vertical Slice (Phase 2).
## Run via:
##   godot --headless --path . --script res://tests/verify_phase2_ch01.gd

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
	print("=== Memory Lanes Phase 2 (Chapter 1 Vertical Slice) Headless Verification ===")
	await process_frame

	var hit_feel := root.get_node_or_null("HitFeel")
	var game_state := root.get_node_or_null("GameState")
	var bullet_pool := root.get_node_or_null("BulletPool")
	var room_manager := root.get_node_or_null("RoomManager")

	_assert_true(hit_feel != null and game_state != null and bullet_pool != null and room_manager != null, "All 4 autoloads loaded (HitFeel, GameState, BulletPool, RoomManager)")
	if hit_feel == null or game_state == null or bullet_pool == null or room_manager == null:
		_finish()
		return

	await _test_title_and_fonts()
	await _test_five_rooms_load(game_state, room_manager)
	await _test_memory_overlay_verbatim(game_state)
	await _test_enemies_and_heavy_wave_armor(game_state, bullet_pool)
	await _test_boss_two_phases_and_wave_dash_unlock(hit_feel, game_state, bullet_pool)
	await _test_dash_gate_and_long_wave_charm(game_state)
	_test_bench_save_load(game_state)
	_test_shake_zero_accessibility(hit_feel)

	_finish()


func _test_title_and_fonts() -> void:
	var serif_font := load("res://assets/fonts/GowunBatang-Regular.ttf")
	_assert_true(serif_font is FontFile, "Modern serif SIL OFL font GowunBatang-Regular.ttf loads")
	_assert_true(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ui/TitleScreen.tscn", "Main scene set to TitleScreen.tscn")

	var title_scene := load("res://scenes/ui/TitleScreen.tscn") as PackedScene
	_assert_true(title_scene != null, "TitleScreen.tscn loads cleanly")
	if title_scene:
		var inst := title_scene.instantiate()
		root.add_child(inst)
		await process_frame
		_assert_true(inst.get_node_or_null("SettingsOverlay") != null, "TitleScreen includes SettingsOverlay")
		inst.queue_free()
		await process_frame


func _test_five_rooms_load(game_state: Node, room_manager: Node) -> void:
	game_state.start_new_journey()
	_assert_true(not bool(game_state.abilities.get("wave_dash", true)), "New journey starts with wave_dash == false")

	var room_ids := ["ch01_01", "ch01_02", "ch01_03", "ch01_04", "ch01_05"]
	for rid in room_ids:
		var path: String = room_manager.get_room_scene_path(rid)
		var packed := load(path) as PackedScene
		_assert_true(packed != null, "Room %s scene loads (%s)" % [rid, path])
		if packed:
			var inst := packed.instantiate()
			root.add_child(inst)
			await physics_frame
			var has_env := false
			for c in inst.get_children():
				if c is WorldEnvironment and c.environment and c.environment.glow_enabled:
					has_env = true
					break
			_assert_true(has_env, "Room %s has WorldEnvironment with 2D Glow enabled" % rid)
			_assert_true(inst.get_node_or_null("WaterReflection") != null, "Room %s has WaterReflection layer" % rid)
			inst.queue_free()
			await process_frame


func _test_memory_overlay_verbatim(game_state: Node) -> void:
	var ch1: Dictionary = game_state.get_chapter(1)
	var pages: Array = ch1.get("pages", [])
	_assert_true(pages.size() == 4, "season1_ko.json Chapter 1 has 4 memory pages")

	var overlay_scene := load("res://scenes/ui/MemoryOverlay.tscn") as PackedScene
	var overlay := overlay_scene.instantiate()
	root.add_child(overlay)
	await process_frame

	for i in range(4):
		var opened: bool = overlay.open_page(1, i)
		var expected_heading: String = str(pages[i].get("heading", ""))
		var expected_body: String = str(pages[i].get("body", ""))
		var actual_heading: String = overlay.title_label.text
		var actual_body: String = overlay.body_label.text
		_assert_true(opened and actual_heading == expected_heading and actual_body == expected_body, "Memory page %d displays verbatim text from season1_ko.json" % i)
		_assert_true(game_state.is_memory_read(1, i), "Memory page %d marked as read" % i)

	overlay.queue_free()
	await process_frame


func _test_enemies_and_heavy_wave_armor(game_state: Node, bullet_pool: Node) -> void:
	game_state.energy = 0.0

	# 1. FatigueShadow
	var fs_scene := load("res://scenes/enemies/FatigueShadow.tscn") as PackedScene
	var fs := fs_scene.instantiate()
	root.add_child(fs)
	await physics_frame
	_assert_approx(fs.hp, 48.0, 0.01, "FatigueShadow HP == 48")
	fs.apply_damage(48.0, false)
	_assert_true(fs.is_dead and is_equal_approx(game_state.energy, 10.0), "FatigueShadow awards +10 energy on defeat")
	fs.queue_free()

	# 2. HeavyWave (50% frontal ranged reduction, full downward pogo damage)
	var hw_scene := load("res://scenes/enemies/HeavyWave.tscn") as PackedScene
	var hw := hw_scene.instantiate()
	root.add_child(hw)
	await physics_frame
	_assert_approx(hw.hp, 96.0, 0.01, "HeavyWave HP == 96")
	hw.apply_ranged_damage(11.0)
	_assert_approx(hw.hp, 90.5, 0.01, "HeavyWave reduces frontal ranged damage by 50% (11 -> 5.5)")
	hw.apply_damage(24.0, true)
	_assert_approx(hw.hp, 66.5, 0.01, "HeavyWave takes full 24 damage from downward pogo")
	hw.queue_free()

	# 3. SuddenDrain (spawns 2 pooled bullets)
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
	await process_frame


func _test_boss_two_phases_and_wave_dash_unlock(hit_feel: Node, game_state: Node, bullet_pool: Node) -> void:
	game_state.start_new_journey()
	bullet_pool.clear_active()
	hit_feel.reset_effects()

	var boss_room_scene := load("res://scenes/rooms/Ch01Room05Boss.tscn") as PackedScene
	var room := boss_room_scene.instantiate()
	root.add_child(room)
	await physics_frame

	var boss := room.get_node_or_null("WaveBoss")
	var barrier := room.get_node_or_null("LeftBarrier") as StaticBody2D
	_assert_true(boss != null and barrier != null, "Ch01Room05Boss has WaveBoss and LeftBarrier")
	_assert_true(barrier.collision_layer == 1, "LeftBarrier is locked during boss fight")
	_assert_approx(boss.hp, 520.0, 0.01, "WaveBoss starts at 520 HP")
	_assert_true(boss.boss_name == str(game_state.get_chapter(1).get("boss_name", "")), "WaveBoss name loaded from season1_ko.json")

	# Transition to Phase 2 at HP <= 260
	boss.apply_damage(260.0, false)
	_assert_true(boss.phase == 2, "WaveBoss enters Phase 2 at HP <= 260")
	_assert_approx(room._world_env.environment.glow_intensity, 0.78, 0.01, "Boss Phase 2 boosts WorldEnvironment glow_intensity to 0.78")

	# Defeat boss -> barrier unlocks + Wave Dash orb spawns
	boss.apply_damage(260.0, true)
	await process_frame
	_assert_true(boss.is_defeated and game_state.is_boss_defeated("ch_01_wave"), "WaveBoss defeated and recorded in GameState")
	_assert_true(barrier.collision_layer == 0, "LeftBarrier unlocks after boss defeat")

	# Find spawned Wave Dash orb and trigger pickup
	var found_orb := false
	for c in room.get_children():
		if c is Area2D and c.get("fragment_type") == 1:
			found_orb = true
			c.trigger_interact()
			break
	_assert_true(found_orb, "Wave Dash memory orb spawns upon boss defeat")
	_assert_true(bool(game_state.abilities.get("wave_dash", false)), "Collecting orb unlocks wave_dash")

	hit_feel.reset_effects()
	bullet_pool.clear_active()
	room.queue_free()
	await process_frame


func _test_dash_gate_and_long_wave_charm(game_state: Node) -> void:
	var gap_room_scene := load("res://scenes/rooms/Ch01Room04Gap.tscn") as PackedScene
	var room := gap_room_scene.instantiate()
	root.add_child(room)
	await physics_frame

	var step2 := room.get_node_or_null("PlatformStep2") as StaticBody2D
	var hidden := room.get_node_or_null("PlatformHidden") as StaticBody2D
	var player := room.get_node_or_null("Player") as CharacterBody2D
	var charm_node := room.get_node_or_null("LongWaveCharm")
	_assert_true(step2 != null and hidden != null and player != null and charm_node != null, "Ch01Room04Gap has dash gate platforms and LongWaveCharm")

	var step2_w := ((step2.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size.x
	var hidden_w := ((hidden.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size.x
	var gap_px := (step2.position.x - step2_w * 0.5) - (hidden.position.x + hidden_w * 0.5)
	var height_diff := step2.position.y - hidden.position.y
	_assert_true(gap_px >= 210.0, "Room 4 upper-left dash gate width >= 210px (actual=%.1fpx)" % gap_px)

	# Verify normal jump cannot reach (280 * t_at_height < 210), while jump + 180px dash easily clears 210px
	var script_obj: GDScript = player.get_script() as GDScript
	var v0: float = absf(script_obj.JUMP_VELOCITY)
	var g: float = script_obj.GRAVITY
	var disc: float = v0 * v0 - 2.0 * g * height_diff
	var t_reach: float = (v0 + sqrt(maxf(0.0, disc))) / g
	var max_jump_x: float = script_obj.MOVE_SPEED * t_reach
	var dash_dist: float = script_obj.DASH_SPEED * script_obj.DASH_DURATION
	_assert_true(max_jump_x < gap_px, "Normal jump max horizontal reach (%.1fpx) < 210px dash gate" % max_jump_x)
	_assert_true(max_jump_x + dash_dist > gap_px, "Jump + Wave Dash reach (%.1fpx) clears 210px dash gate" % (max_jump_x + dash_dist))

	# Verify Long Wave charm expands melee radius & offset by +25%
	_assert_approx(player.get_melee_radius(), 34.0, 0.01, "Base melee radius == 34.0 before Long Wave charm")
	_assert_approx(player.get_melee_offset(), 42.0, 0.01, "Base melee offset == 42.0 before Long Wave charm")
	charm_node.trigger_interact()
	_assert_true(bool(game_state.charms.get("long_wave", false)), "Long Wave charm unlocked and active")
	_assert_approx(player.get_melee_radius(), 42.5, 0.01, "Long Wave charm expands melee radius to 42.5 (+25%)")
	_assert_approx(player.get_melee_offset(), 52.5, 0.01, "Long Wave charm expands melee offset to 52.5 (+25%)")
	_assert_approx((player.melee_shape.shape as CircleShape2D).radius, 42.5, 0.01, "Player MeleeArea CollisionShape2D radius updated to 42.5")

	room.queue_free()
	await process_frame


func _test_bench_save_load(game_state: Node) -> void:
	game_state.rest_at_bench("ch01_03", "BenchSpawn")
	_assert_true(game_state.respawn_room_id == "ch01_03" and game_state.respawn_spawn_name == "BenchSpawn", "Bench rest saves Room 3 respawn point")
	game_state.respawn_room_id = "ch01_01"
	var loaded: bool = game_state.load_game()
	_assert_true(loaded and game_state.respawn_room_id == "ch01_03", "GameState.load_game() restores saved respawn room")


func _test_shake_zero_accessibility(hit_feel: Node) -> void:
	var cam := Camera2D.new()
	root.add_child(cam)
	hit_feel.reset_effects()
	hit_feel.register_camera(cam)
	hit_feel.shake_scale = 0.0
	hit_feel.trigger_shake(7.0, 0.25)
	hit_feel.trigger_boss_defeat()
	hit_feel._process(0.016)
	_assert_true(cam.offset == Vector2.ZERO and is_equal_approx(hit_feel._shake_intensity, 0.0), "shake_scale=0.0 produces exact 0 amplitude in Chapter 1 boss/combat")
	hit_feel.shake_scale = 1.0
	hit_feel.reset_effects()
	cam.queue_free()


func _finish() -> void:
	print("=== Phase 2 Verification Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
