extends SceneTree

## Headless verification for Phase 4-1.5C (Cinematics, Death VFX, Visual Storytelling & Reactive Boss BG).

var _failures: Array[String] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		print("[PASS] %s" % label)
	else:
		print("[FAIL] %s" % label)
		_failures.append(label)


func _initialize() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	await process_frame
	var gs := root.get_node_or_null("GameState")
	var hf := root.get_node_or_null("HitFeel")
	_check(gs != null and hf != null, "Core autoloads loaded")
	if gs == null or hf == null:
		quit(1)
		return

	# 1. 본편 BossCinematic 2.8s -> 0.8s 재도전 단축 + 세이브/로드 영속성 검증 (시즌1 이야기 오버레이·삽화 제거)
	gs.call("start_new_journey", 3)
	_check(is_equal_approx(BossCinematic.get_intro_duration("z01_nautilarch"), 2.8), "BossCinematic first-encounter intro duration == 2.8s")
	gs.call("mark_boss_intro_seen", "z01_nautilarch")
	_check(is_equal_approx(BossCinematic.get_intro_duration("z01_nautilarch"), 0.8), "BossCinematic retry intro duration == 0.8s")

	gs.call("save_game", 3)
	gs.call("start_new_journey", 3)
	_check(not bool(gs.call("is_boss_intro_seen", "z01_nautilarch")), "start_new_journey resets boss_intro_seen")
	_check(bool(gs.call("load_game", 3)), "Slot 3 loads saved cinematic flags")
	_check(bool(gs.call("is_boss_intro_seen", "z01_nautilarch")), "Save/load persists boss_intro_seen")
	gs.call("delete_slot", 3)

	# 2. EnergyOrb spawning & Bezier homing cleanup (zero leaks)
	var host := Node2D.new()
	root.add_child(host)
	var dummy_player := Node2D.new()
	dummy_player.name = "Player"
	dummy_player.global_position = Vector2(200.0, 400.0)
	host.add_child(dummy_player)
	var dummy_enemy := Node2D.new()
	dummy_enemy.global_position = Vector2(420.0, 380.0)
	host.add_child(dummy_enemy)
	var orbs: Array[Node2D] = EnemyDeathFx.trigger_death_sequence(dummy_enemy, Vector2.ZERO, Color("9EF5F8"), 4)
	_check(orbs.size() == 4, "EnemyDeathFx spawns 4 EnergyOrbs")
	for orb in orbs:
		if is_instance_valid(orb):
			orb.call("_process", 0.20)
			orb.call("_process", 0.40)
	await process_frame
	var alive_orbs := 0
	for orb in orbs:
		if is_instance_valid(orb):
			alive_orbs += 1
	_check(alive_orbs == 0, "EnergyOrbs complete Bezier homing and queue_free() with zero leaks")
	host.queue_free()

	# 3. 사망 모노크롬 + 플랫라인 + 부활 복원 + 본편 보스전(Z05Room04Boss) BossCinematic & 색수차 shake_scale=0% 가드
	gs.call("start_new_journey", 3)
	var pel_boss_scene := load("res://scenes/rooms/pelagos/Z05Room04Boss.tscn") as PackedScene
	_check(pel_boss_scene != null, "Z05Room04Boss.tscn loads")
	if pel_boss_scene:
		var room := pel_boss_scene.instantiate()
		root.add_child(room)
		await process_frame

		var bc := room.get_node_or_null("BossCinematic")
		_check(bc != null and bool(bc.call("is_playing")), "Z05Room04Boss starts BossCinematic intro")
		if bc:
			bc.call("skip_current")
		await process_frame
		var room_player := room.get_node("Player")
		var room_cam := room.get_node("Camera2D") as Camera2D
		var room_boss := room.get_node("PelagiaBoss")
		var base_zoom: Vector2 = room.get("BASE_CAMERA_ZOOM")
		_check(not bool(room_player.get("input_locked")) and not bool(room_boss.get("cinematic_paused")) and room_cam.zoom.is_equal_approx(base_zoom), "BossCinematic skip restores player input, boss AI, and camera base zoom")

		# Boss Phase 2 chromatic aberration & shake_scale=0% accessibility rule
		hf.set("shake_scale", 1.0)
		room.set("_boss_phase", 2)
		room.call("_activate_boss_reactive_phase2")
		_check(float(room.call("get_post_fx_chroma_offset")) > 0.0, "Z05 Boss Phase 2 activates subtle magenta chromatic aberration when shake_scale=100%")
		hf.set("shake_scale", 0.0)
		hf.shake_scale_changed.emit(0.0)
		_check(is_equal_approx(float(room.call("get_post_fx_chroma_offset")), 0.0), "Accessibility: shake_scale=0% forces Boss Phase 2 chromatic aberration to 0.0")
		hf.set("shake_scale", 1.0)

		# Player death monochrome + flatline + full restoration on reset_death_visuals()
		room.call("_on_player_died")
		_check(bool(room.get("_lane_flatline")), "Player death flattens floor lane to flatline")
		room.call("reset_death_visuals")
		_check(is_equal_approx(float(room.call("get_post_fx_saturation")), 1.0) and room_cam.zoom.is_equal_approx(base_zoom) and not bool(room.get("_lane_flatline")), "Respawn restores saturation=1.0, base zoom, and floor lane")

		room.queue_free()
		await process_frame

	if _failures.is_empty():
		print("=== PHASE 4-1.5C CINEMATICS VERIFICATION PASSED ===")
		quit(0)
	else:
		print("=== PHASE 4-1.5C CINEMATICS VERIFICATION FAILED (%d) ===" % _failures.size())
		quit(1)
