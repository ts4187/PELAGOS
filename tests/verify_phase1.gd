extends SceneTree

## Headless verification suite for Memory Lanes (Godot 4 Phase 1 Graybox).
## Run via:
##   godot --headless --path . --script res://tests/verify_phase1.gd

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
	print("=== Memory Lanes Phase 1 Headless Verification ===")
	await process_frame

	var hit_feel := root.get_node_or_null("HitFeel")
	var game_state := root.get_node_or_null("GameState")
	var bullet_pool := root.get_node_or_null("BulletPool")

	_assert_true(hit_feel != null, "Autoload HitFeel loaded")
	_assert_true(game_state != null, "Autoload GameState loaded")
	_assert_true(bullet_pool != null, "Autoload BulletPool loaded")

	if hit_feel == null or game_state == null or bullet_pool == null:
		_finish()
		return

	_test_fonts_and_story(game_state)
	await _test_bullet_pool(bullet_pool)
	await _test_arena_physics_and_combat(hit_feel, game_state, bullet_pool)
	_test_shake_accessibility(hit_feel)

	_finish()


func _test_fonts_and_story(game_state: Node) -> void:
	var regular_font := load("res://assets/fonts/Pretendard-Regular.otf")
	var semibold_font := load("res://assets/fonts/Pretendard-SemiBold.otf")
	_assert_true(regular_font is FontFile, "SIL OFL Korean font Pretendard-Regular.otf loads")
	_assert_true(semibold_font is FontFile, "SIL OFL Korean font Pretendard-SemiBold.otf loads")
	_assert_true(FileAccess.file_exists("res://assets/fonts/OFL_LICENSE.txt"), "SIL OFL license file bundled")
	_assert_true(
		ProjectSettings.get_setting("gui/theme/custom_font") == "res://assets/fonts/Pretendard-Regular.otf",
		"ProjectSettings default GUI font set to Pretendard-Regular.otf"
	)

	var chapters: Array = game_state.story_data.get("chapters", [])
	_assert_true(chapters.size() == 8, "Story source season1_ko.json intact with 8 chapters")


func _test_bullet_pool(bullet_pool: Node) -> void:
	bullet_pool.clear_active()
	var initial_total: int = bullet_pool.get_total_count()
	_assert_true(initial_total >= 128, "BulletPool pre-warmed >= 128 bullets (total=%d)" % initial_total)
	_assert_true(bullet_pool.get_active_count() == 0, "BulletPool starts with 0 active bullets")

	# Spawn 100 concurrent bullets and verify zero extra allocations
	var spawned: Array[Area2D] = []
	for i in range(100):
		var b: Area2D = bullet_pool.spawn(
			Vector2(100.0 + float(i) * 4.0, 200.0),
			Vector2(300.0, 0.0),
			1.0,
			8.0,
			Color(0.98, 0.44, 0.40, 1.0),
			false,
			0.15
		)
		spawned.append(b)

	_assert_true(bullet_pool.get_active_count() == 100, "BulletPool tracks 100 concurrent active bullets")
	_assert_true(bullet_pool.get_total_count() == initial_total, "BulletPool zero extra allocations for 100 bullets")

	# Step physics so bullets move and expire back into pool
	for _f in range(14):
		await physics_frame

	_assert_true(bullet_pool.get_active_count() == 0, "Expired pooled bullets automatically returned to pool")
	_assert_true(bullet_pool.get_pooled_count() == initial_total, "All returned bullets are available in pool")

	# Verify immediate reuse on second burst
	for i in range(50):
		bullet_pool.spawn(Vector2(200.0, 200.0), Vector2(200.0, 0.0), 11.0, 6.0, Color.CYAN, true, 4.0)
	_assert_true(bullet_pool.get_active_count() == 50, "BulletPool reuses pooled instances on second burst")
	_assert_true(bullet_pool.get_total_count() == initial_total, "Total pool size unchanged after reuse")

	bullet_pool.clear_active()
	_assert_true(bullet_pool.get_active_count() == 0, "BulletPool.clear_active() recycles all active bullets")


func _test_arena_physics_and_combat(hit_feel: Node, game_state: Node, bullet_pool: Node) -> void:
	var arena_scene := load("res://scenes/rooms/TestArena.tscn") as PackedScene
	_assert_true(arena_scene != null, "TestArena.tscn loads cleanly")
	if arena_scene == null:
		return

	var arena := arena_scene.instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame

	var player := arena.get_node_or_null("Player") as CharacterBody2D
	var boss := arena.get_node_or_null("DummyBoss") as StaticBody2D
	var pillar := arena.get_node_or_null("PogoPillar") as StaticBody2D
	var hud := arena.get_node_or_null("MinimalHud")
	_assert_true(player != null and boss != null and pillar != null and hud != null, "TestArena core nodes instantiated")

	# 1. Verify Phase 1 movement, jump, dash, melee, and pogo constants
	var script_obj: GDScript = player.get_script() as GDScript
	_assert_approx(script_obj.MOVE_SPEED, 280.0, 0.01, "MOVE_SPEED == 280 px/s")
	_assert_approx(script_obj.COYOTE_TIME, 0.10, 0.001, "COYOTE_TIME == 100ms")
	_assert_approx(script_obj.JUMP_BUFFER_TIME, 0.10, 0.001, "JUMP_BUFFER_TIME == 100ms")
	_assert_approx(script_obj.JUMP_CUT_MULTIPLIER, 0.45, 0.001, "JUMP_CUT_MULTIPLIER == 0.45")
	_assert_approx(script_obj.DASH_SPEED * script_obj.DASH_DURATION, 180.0, 0.5, "Wave Dash distance == 180px")
	_assert_approx(script_obj.DASH_DURATION, 0.15, 0.001, "Wave Dash duration == 150ms")
	_assert_approx(script_obj.DASH_COOLDOWN, 0.45, 0.001, "Wave Dash cooldown == 450ms")
	_assert_approx(script_obj.MELEE_STARTUP_TIME, 0.03, 0.0001, "MELEE_STARTUP_TIME == 30ms")
	_assert_approx(script_obj.MELEE_ACTIVE_TIME, 0.09, 0.0001, "MELEE_ACTIVE_TIME == 90ms")
	_assert_approx(script_obj.MELEE_COOLDOWN, 0.26, 0.0001, "MELEE_COOLDOWN == 260ms")
	_assert_approx(script_obj.MELEE_ENERGY_GAIN, 12.0, 0.01, "MELEE_ENERGY_GAIN == +12")
	_assert_approx(script_obj.POGO_VELOCITY, -380.0, 0.01, "POGO_VELOCITY == -380 px/s")
	_assert_true(script_obj.MELEE_HITSTOP_MS == 30, "MELEE_HITSTOP_MS == 30ms")

	var max_jump_height: float = (script_obj.JUMP_VELOCITY * script_obj.JUMP_VELOCITY) / (2.0 * script_obj.GRAVITY)
	_assert_approx(max_jump_height, 140.0, 3.0, "Max jump height ~= 140px")

	var melee_dps: float = script_obj.MELEE_DAMAGE / script_obj.MELEE_COOLDOWN
	var shoot_dps: float = script_obj.SHOOT_DAMAGE / script_obj.SHOOT_COOLDOWN
	var dps_ratio: float = shoot_dps / melee_dps
	_assert_true(dps_ratio >= 0.45 and dps_ratio <= 0.55, "Ranged/Melee DPS ratio within 45~55%% (%.1f%%)" % (dps_ratio * 100.0))

	# 2. Verify 30ms melee startup window before active hitbox
	player._melee_cd_timer = 0.0
	player._melee_startup_timer = 0.0
	player._melee_active_timer = 0.0
	player._start_melee(Vector2.RIGHT)
	_assert_approx(player._melee_startup_timer, 0.03, 0.0001, "Melee enters 30ms startup immediately")
	_assert_approx(player._melee_active_timer, 0.0, 0.0001, "Melee hitbox inactive during startup frame 0")
	player._tick_timers(0.016)
	_assert_true(player._melee_startup_timer > 0.0 and player._melee_active_timer == 0.0, "Melee still in startup at 16ms")
	player._tick_timers(0.016)
	_assert_true(player._melee_startup_timer == 0.0 and is_equal_approx(player._melee_active_timer, 0.09), "Melee activates 90ms hitbox after 30ms startup")
	player._melee_active_timer = 0.0
	player._melee_cd_timer = 0.0

	# 3. Verify 5 consecutive airborne pogo bounces on PogoPillar without landing
	# Disable hitstop side-effects during deterministic physics check
	hit_feel.reset_effects()
	player.global_position = Vector2(pillar.global_position.x, pillar.global_position.y - 68.0)
	player.velocity = Vector2(0.0, 80.0)
	var pogo_bounces := 0
	var landed_during_pogo := false
	for _step in range(240):
		hit_feel.reset_effects()
		if player._melee_cd_timer <= 0.0 and player.global_position.y >= pillar.global_position.y - 82.0:
			player._dash_cd_timer = 0.45
			player._start_melee(Vector2.DOWN)
		var prev_vy := player.velocity.y
		await physics_frame
		if player.is_on_floor():
			landed_during_pogo = true
			break
		if prev_vy > -300.0 and is_equal_approx(player.velocity.y, script_obj.POGO_VELOCITY):
			pogo_bounces += 1
			if player._dash_cd_timer > 0.02:
				_assert_true(false, "Pogo resets Wave Dash cooldown")
			if pogo_bounces >= 5:
				break
	_assert_true(pogo_bounces >= 5 and not landed_during_pogo, "Consecutive airborne pogo >= 5 hits on PogoPillar (hits=%d)" % pogo_bounces)

	# 4. Verify Wave Dash invulnerability & post-dash vulnerability
	game_state.reset_run_stats()
	player.is_dead = false
	player._invuln_timer = 0.0
	player._dash_timer = script_obj.DASH_DURATION
	var hp_before: int = game_state.hp
	var hit_during_dash: bool = player.apply_player_damage(1)
	_assert_true(not hit_during_dash and game_state.hp == hp_before, "Wave Dash grants full damage invulnerability")

	player._dash_timer = 0.0
	player._invuln_timer = 0.0
	var hit_after_dash: bool = player.apply_player_damage(1)
	_assert_true(hit_after_dash and game_state.hp == hp_before - 1, "Player takes damage normally immediately after Wave Dash ends")

	# 5. Verify Focus Heal (33 energy -> +1 HP) and cancellation on hit
	player._invuln_timer = 0.0
	player._focus_timer = 0.5
	var cancelled_hit: bool = player.apply_player_damage(1)
	_assert_true(cancelled_hit and player._focus_timer == 0.0, "Taking damage cancels active Focus Heal charge")

	game_state.energy = 33.0
	var hp_pre_heal: int = game_state.hp
	var consumed: bool = game_state.consume_energy(script_obj.FOCUS_ENERGY_COST)
	if consumed:
		game_state.heal(1)
	_assert_true(consumed and game_state.hp == hp_pre_heal + 1 and is_equal_approx(game_state.energy, 0.0), "Focus Heal consumes 33 energy and restores 1 HP")

	# 6. Verify player ranged shot uses BulletPool
	bullet_pool.clear_active()
	player._shoot_cd_timer = 0.0
	player._fire_light_shot()
	_assert_true(bullet_pool.get_active_count() == 1, "Player light shot spawns through BulletPool")
	bullet_pool.clear_active()

	# 7. Verify DummyBoss defeat & player death flows without errors
	boss.apply_damage(boss.max_hp + 10.0, true)
	_assert_true(boss.is_defeated and boss.hp == 0.0, "DummyBoss transitions cleanly to defeated state")

	game_state.hp = 1
	player._invuln_timer = 0.0
	player._dash_timer = 0.0
	player.apply_player_damage(1)
	_assert_true(player.is_dead and game_state.hp == 0, "Player transitions cleanly to dead state at 0 HP")

	bullet_pool.clear_active()
	hit_feel.reset_effects()
	arena.queue_free()
	await process_frame


func _test_shake_accessibility(hit_feel: Node) -> void:
	var cam := Camera2D.new()
	root.add_child(cam)
	hit_feel.reset_effects()
	hit_feel.register_camera(cam)
	hit_feel.shake_scale = 0.0

	hit_feel.trigger_shake(12.0, 0.4, Vector2(8.0, -8.0))
	hit_feel.trigger_player_hit()
	hit_feel.trigger_boss_defeat()
	hit_feel.trigger_player_death()
	hit_feel._process(0.016)

	_assert_true(cam.offset == Vector2.ZERO, "shake_scale=0.0 produces exact zero camera offset")
	_assert_approx(hit_feel._shake_intensity, 0.0, 0.0001, "shake_scale=0.0 keeps internal shake intensity at 0")
	_assert_true(hit_feel._kick_offset == Vector2.ZERO, "shake_scale=0.0 keeps kick offset at Vector2.ZERO")

	hit_feel.shake_scale = 1.0
	hit_feel.reset_effects()
	cam.queue_free()


func _finish() -> void:
	print("=== Verification Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
