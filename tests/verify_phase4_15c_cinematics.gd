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

	# 1. All 14 story illustrations load cleanly
	var story_ids: Array[String] = ["ch01_intro", "ch01_clear", "ch02_intro", "ch02_clear", "ch03_intro", "ch03_clear"]
	for sid in story_ids:
		var t := load("res://assets/story/%s.jpg" % sid) as Texture2D
		_check(t != null, "Story illustration loads: %s.jpg" % sid)

	var vignette_specs: Array[Array] = [
		[1, 0], [1, 1], [1, 2], [1, 3],
		[2, 0], [2, 1],
		[3, 0], [3, 1],
	]
	for spec in vignette_specs:
		var ch_i: int = int(spec[0])
		var pg_i: int = int(spec[1])
		var vp := "res://assets/story/vignettes/ch%02d_p%d.jpg" % [ch_i, pg_i]
		var vt := load(vp) as Texture2D
		_check(vt != null, "Vignette illustration loads: ch%02d_p%d.jpg" % [ch_i, pg_i])

	# 2. CinematicStoryOverlay playback & skip
	gs.call("start_new_journey", 3)
	var cine_scene := load("res://scenes/ui/CinematicStoryOverlay.tscn") as PackedScene
	_check(cine_scene != null, "CinematicStoryOverlay.tscn loads")
	if cine_scene:
		var cine := cine_scene.instantiate()
		root.add_child(cine)
		await process_frame
		var started: bool = bool(cine.call("play_cutscene", "ch01_intro", 1, false))
		_check(started and bool(cine.get("is_open")), "CinematicStoryOverlay plays ch01_intro")
		_check(bool(gs.call("is_cutscene_seen", "ch01_intro")), "GameState records cutscenes_seen['ch01_intro']")
		cine.call("skip_or_close")
		_check(not bool(cine.get("is_open")), "CinematicStoryOverlay skips cleanly")
		cine.queue_free()

	# 3. MemoryOverlay 80% visual vignette + excerpt + [F] verbatim full-text toggle
	var mem_scene := load("res://scenes/ui/MemoryOverlay.tscn") as PackedScene
	_check(mem_scene != null, "MemoryOverlay.tscn loads")
	if mem_scene:
		var mem := mem_scene.instantiate()
		root.add_child(mem)
		await process_frame
		var all_vignettes_ok := true
		var all_verbatim_ok := true
		for spec in vignette_specs:
			var ch_i: int = int(spec[0])
			var pg_i: int = int(spec[1])
			var expected: Dictionary = gs.call("get_chapter_page", ch_i, pg_i)
			var ok: bool = bool(mem.call("open_page", ch_i, pg_i))
			if not ok:
				all_vignettes_ok = false
				continue
			var summary_lbl := mem.get_node("Root/VignetteCaption/SummaryLabel") as Label
			var art_rect := mem.get_node("Root/VignetteArt") as TextureRect
			var body_lbl := mem.get_node("Root/Column/BodyLabel") as Label
			if art_rect.texture == null or bool(mem.get("is_full_text_mode")) or summary_lbl.text.length() > 92:
				all_vignettes_ok = false
			mem.call("toggle_full_text_mode")
			if not bool(mem.get("is_full_text_mode")) or not is_equal_approx(art_rect.modulate.a, 0.25) or body_lbl.text != str(expected.get("body", "")):
				all_verbatim_ok = false
		_check(all_vignettes_ok, "MemoryOverlay displays 80% vignette art + <=90-char excerpt for all 8 pages")
		_check(all_verbatim_ok, "MemoryOverlay [F] full-text toggle dims art to 0.25 and shows 100% verbatim season1_ko.json")
		mem.queue_free()

	# 4. BossCinematic 2.8s -> 0.8s retry duration + anti-softlock skip + save/load
	_check(is_equal_approx(BossCinematic.get_intro_duration("ch_01_wave"), 2.8), "BossCinematic first-encounter intro duration == 2.8s")
	gs.call("mark_boss_intro_seen", "ch_01_wave")
	_check(is_equal_approx(BossCinematic.get_intro_duration("ch_01_wave"), 0.8), "BossCinematic retry intro duration == 0.8s")

	gs.call("save_game", 3)
	gs.call("start_new_journey", 3)
	_check(not bool(gs.call("is_boss_intro_seen", "ch_01_wave")), "start_new_journey resets boss_intro_seen")
	_check(bool(gs.call("load_game", 3)), "Slot 3 loads saved cinematic flags")
	_check(bool(gs.call("is_boss_intro_seen", "ch_01_wave")) and bool(gs.call("is_cutscene_seen", "ch01_intro")), "Save/load persists boss_intro_seen and cutscenes_seen")
	gs.call("delete_slot", 3)

	# 5. EnergyOrb spawning & Bezier homing cleanup (zero leaks)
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

	# 6. Player death monochrome + 1.20x zoom + flatline + full respawn restoration + Ch3 chroma shake_scale=0% guard
	gs.call("start_new_journey", 3)
	gs.call("mark_cutscene_seen", "ch03_intro")
	var ch3_boss_scene := load("res://scenes/rooms/Ch03Room06Boss.tscn") as PackedScene
	_check(ch3_boss_scene != null, "Ch03Room06Boss.tscn loads")
	if ch3_boss_scene:
		var room := ch3_boss_scene.instantiate()
		root.add_child(room)
		await process_frame

		var bc := room.get_node_or_null("BossCinematic")
		_check(bc != null and bool(bc.call("is_playing")), "Ch03Room06Boss starts BossCinematic intro")
		if bc:
			bc.call("skip_current")
		await process_frame
		var room_player := room.get_node("Player")
		var room_cam := room.get_node("Camera2D") as Camera2D
		var room_boss := room.get_node("SignalBoss")
		var base_zoom: Vector2 = room.get("BASE_CAMERA_ZOOM")
		_check(not bool(room_player.get("input_locked")) and not bool(room_boss.get("cinematic_paused")) and room_cam.zoom == base_zoom, "BossCinematic skip restores player input, boss AI, and camera base zoom")

		# Ch3 Boss Phase 2 chromatic aberration & shake_scale=0% accessibility rule
		hf.set("shake_scale", 1.0)
		room.set("_boss_phase", 2)
		room.call("_activate_boss_reactive_phase2")
		_check(float(room.call("get_post_fx_chroma_offset")) > 0.0, "Ch3 Boss Phase 2 activates subtle magenta chromatic aberration when shake_scale=100%")
		hf.set("shake_scale", 0.0)
		hf.shake_scale_changed.emit(0.0)
		_check(is_equal_approx(float(room.call("get_post_fx_chroma_offset")), 0.0), "Accessibility: shake_scale=0% forces Ch3 chromatic aberration to 0.0")
		hf.set("shake_scale", 1.0)

		# Player death monochrome + flatline + full restoration on reset_death_visuals()
		room.call("_on_player_died")
		_check(bool(room.get("_lane_flatline")), "Player death flattens floor lane to flatline")
		room.call("reset_death_visuals")
		_check(is_equal_approx(float(room.call("get_post_fx_saturation")), 1.0) and room_cam.zoom == base_zoom and not bool(room.get("_lane_flatline")), "Respawn restores saturation=1.0, base zoom, and floor lane")

		room.queue_free()
		await process_frame

	if _failures.is_empty():
		print("=== PHASE 4-1.5C CINEMATICS VERIFICATION PASSED ===")
		quit(0)
	else:
		print("=== PHASE 4-1.5C CINEMATICS VERIFICATION FAILED (%d) ===" % _failures.size())
		quit(1)
