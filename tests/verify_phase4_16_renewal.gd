extends SceneTree

## Headless verification for Phase 4-1.6 (Gothic Pixel Renewal, 1.75x Close-Up Camera,
## 3-Layer Paperdoll, 5 Weapons, Gothic Enemies/Bosses, 4-Bus AudioManager & 25 SFX, 4-1.5C QA fixes).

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
	var am := root.get_node_or_null("AudioManager")
	_check(gs != null and hf != null and am != null, "Autoloads loaded (GameState, HitFeel, AudioManager)")
	if gs == null or hf == null or am == null:
		quit(1)
		return

	# 1. Phase 7-1 2D 잉크·셀 Linear 텍스처 필터 및 4-버스 AudioManager + 25 SFX 검증
	_check(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", -1)) == 1, "Project default_texture_filter == 1 (Linear)")
	var bus_names: Array[String] = am.call("get_bus_names")
	_check("Master" in bus_names and "BGM" in bus_names and "SFX" in bus_names and "Ambience" in bus_names, "AudioManager has 4 buses (Master, BGM, SFX, Ambience)")
	_check(int(am.call("get_loaded_sfx_count")) == 25, "AudioManager preloaded all 25 core WAV SFX (actual=%d)" % int(am.call("get_loaded_sfx_count")))
	_check(bool(am.call("play_sfx", "wpn_rapier_swing", 0.05, 0.0)), "AudioManager.play_sfx executes cleanly in headless")
	_check(bool(am.call("play_bgm", "test_bgm", null, 0.5)) and str(am.call("get_current_bgm_id")) == "test_bgm", "AudioManager.play_bgm() hook works")
	am.call("set_bgm_layer", "combat", 0.75)
	_check(is_equal_approx(float(am.call("get_bgm_layer", "combat")), 0.75), "AudioManager.set_bgm_layer() hook works")

	# 2. 4-1.5C P1-1 Fix: Ch2 and Ch3 intro cutscenes play independently after Ch1 intro
	gs.call("start_new_journey", 3)
	gs.set("chapter_intro_shown", true)
	gs.call("mark_cutscene_seen", "ch01_intro")
	var ch2_r1_scene := load("res://scenes/rooms/Ch02Room01Corridor.tscn") as PackedScene
	var ch2_r1 := ch2_r1_scene.instantiate()
	root.add_child(ch2_r1)
	await process_frame
	_check(bool(ch2_r1.get("show_chapter_intro")) and bool(gs.call("is_cutscene_seen", "ch02_intro")), "4-1.5C P1-1 Fix: Ch02Room01Corridor triggers ch02_intro even after ch01_intro")
	var cam2 := ch2_r1.get_node("Camera2D") as Camera2D
	var base_z2: Vector2 = ch2_r1.get("BASE_CAMERA_ZOOM")
	# Phase 7-1: 1280x720 네이티브 2D 잉크·셀 기본 줌 1.0x 검증
	_check(cam2.zoom == base_z2 and cam2.zoom == Vector2(1.0, 1.0), "2D ink-cel Camera2D.zoom matches BASE_CAMERA_ZOOM == Vector2(1.0, 1.0) (actual=%s)" % str(cam2.zoom))
	var we2 := ch2_r1.get("_world_env") as WorldEnvironment
	_check(we2 != null and we2.environment.glow_intensity <= 0.35, "Dark Gothic tone: exploration glow_intensity <= 0.35 (actual=%.2f)" % (we2.environment.glow_intensity if we2 else -1.0))
	var props2 := ch2_r1.get_node_or_null("GothicProps")
	_check(props2 != null and props2.get_child_count() >= 4, "GothicProps & foreground stone arches placed in room")
	ch2_r1.queue_free()
	await process_frame

	var ch3_r1_scene := load("res://scenes/rooms/Ch03Room01Waiting.tscn") as PackedScene
	var ch3_r1 := ch3_r1_scene.instantiate()
	root.add_child(ch3_r1)
	await process_frame
	_check(bool(ch3_r1.get("show_chapter_intro")) and bool(gs.call("is_cutscene_seen", "ch03_intro")), "4-1.5C P1-1 Fix: Ch03Room01Waiting triggers ch03_intro independently")
	ch3_r1.queue_free()
	await process_frame

	# 3. 4-1.5C P2-1 Fix: BossCinematic Mode.PHASE2 does NOT swallow Space/jump input
	var bc := BossCinematic.new()
	root.add_child(bc)
	await process_frame
	bc.play_phase2(1, null, null)
	bc.set("_just_started", false)
	var jump_ev := InputEventAction.new()
	jump_ev.action = "jump"
	jump_ev.pressed = true
	bc.call("_input", jump_ev)
	_check(bc.is_playing(), "4-1.5C P2-1 Fix: BossCinematic Mode.PHASE2 ignores jump input without swallowing/skipping")
	bc.skip_current()
	bc.queue_free()

	# 4. 3-Layer Paperdoll + 5 Weapons Stats + Q/E Cycle + Save/Load
	gs.call("start_new_journey", 3)
	gs.call("unlock_all_equipment_for_test")
	var player_scene := load("res://scenes/player/Player.tscn") as PackedScene
	var host := Node2D.new()
	root.add_child(host)
	var player := player_scene.instantiate()
	host.add_child(player)
	await process_frame

	var cloak_sp := player.get_node_or_null("CloakSprite") as Sprite2D
	var lantern_sp := player.get_node_or_null("LanternSprite") as Sprite2D
	var weapon_sp := player.get_node_or_null("WeaponSprite") as Sprite2D
	_check(cloak_sp != null and cloak_sp.texture != null and lantern_sp != null and lantern_sp.texture != null and weapon_sp != null and weapon_sp.texture != null, "Player has 3-layer Gothic Paperdoll sprites (Cloak, Lantern, Weapon)")

	# 7-3 확정 무기 5종 수치(단검 10.0), 공통 차지 시간(0.65초), 공격 범위 표시 기본 꺼짐 검증
	_check(is_equal_approx(WeaponData.CHARGE_TIME, 0.65), "WeaponData.CHARGE_TIME == 0.65 (7-3 확정 차지 시간)")
	_check(not bool(gs.get("show_attack_range")), "GameState.show_attack_range 기본값은 false (공격 범위 보기 기본 꺼짐)")

	var expected_weapons := {
		"rapier": [24.0, 0.03, 0.26, 1.00],
		"dagger": [10.0, 0.02, 0.20, 0.78],
		"greatsword": [42.0, 0.08, 0.48, 1.40],
		"axe": [36.0, 0.07, 0.42, 1.15],
		"hammer": [48.0, 0.10, 0.56, 1.10],
	}
	var all_wpn_ok := true
	for wid in expected_weapons.keys():
		gs.call("equip_weapon", wid)
		var exp: Array = expected_weapons[wid]
		if not is_equal_approx(float(player.call("get_melee_damage")), float(exp[0])): all_wpn_ok = false
		if not is_equal_approx(float(player.call("get_melee_startup")), float(exp[1])): all_wpn_ok = false
		if not is_equal_approx(float(player.call("get_melee_cooldown")), float(exp[2])): all_wpn_ok = false
		if not is_equal_approx(float(player.call("get_melee_reach_multiplier")), float(exp[3])): all_wpn_ok = false
	_check(all_wpn_ok, "All 5 weapon stats match spec (rapier/dagger/greatsword/axe/hammer)")

	gs.call("equip_weapon", "rapier")
	var cycled := str(gs.call("cycle_weapon", 1))
	_check(cycled == "dagger", "GameState.cycle_weapon(1) swaps rapier -> dagger")
	gs.call("equip_lantern", "moon_ward_lantern")
	gs.call("equip_cloak", "mist_mantle")
	gs.call("save_game", 3)
	gs.call("start_new_journey", 3)
	_check(bool(gs.call("load_game", 3)), "Slot 3 loads v4 equipment save")
	_check(str(gs.get("equipped_weapon")) == "dagger" and str(gs.get("equipped_lantern")) == "moon_ward_lantern" and str(gs.get("equipped_cloak")) == "mist_mantle", "Save/load persists equipped weapon, lantern, and cloak")
	gs.call("delete_slot", 3)

	# 5. Axe shield-shatter & Hammer stun + Gothic enemy/boss sprites
	var hw_scene := load("res://scenes/enemies/HeavyWave.tscn") as PackedScene
	var hw := hw_scene.instantiate()
	host.add_child(hw)
	await process_frame
	_check(hw.get_node_or_null("GothicSprite") != null, "HeavyWave attaches gothic wave_knight_sheet.png sprite")
	var hp_before := float(hw.get("hp"))
	hw.call("shatter_shield", 1.5)
	_check(bool(hw.call("is_shield_shattered")), "Axe shatter_shield(1.5) activates shield break")
	hw.call("apply_ranged_damage", 20.0)
	_check(is_equal_approx(float(hw.get("hp")), hp_before - 20.0), "Shattered HeavyWave takes 100% ranged damage (no 50% block)")
	hw.call("apply_stun", 0.9)
	_check(bool(hw.call("is_stunned")), "Hammer apply_stun(0.9) stuns HeavyWave")

	# 6. Field Weapon Pickups in 4 rooms
	var pickup_rooms := [
		["res://scenes/rooms/Ch01Room04Gap.tscn", "DaggerPickup", "dagger"],
		["res://scenes/rooms/Ch02Room02ClockHall.tscn", "GreatswordPickup", "greatsword"],
		["res://scenes/rooms/Ch02Room04Belfry.tscn", "AxePickup", "axe"],
		["res://scenes/rooms/Ch03Room04EcgShaft.tscn", "HammerPickup", "hammer"],
	]
	for spec in pickup_rooms:
		var rsc := load(str(spec[0])) as PackedScene
		var inst := rsc.instantiate()
		var pnode := inst.get_node_or_null(str(spec[1]))
		_check(pnode != null and str(pnode.get("item_id")) == str(spec[2]), "Room %s has weapon pickup %s (%s)" % [str(spec[0]).get_file(), str(spec[1]), str(spec[2])])
		inst.queue_free()

	# 7. BenchOverlay 4th Tab ('장비') & MinimalHud top <= 52px
	var bench_scene := load("res://scenes/ui/BenchOverlay.tscn") as PackedScene
	var bench := bench_scene.instantiate()
	root.add_child(bench)
	await process_frame
	bench.call("set_tab", 3)
	var equip_entries: Array = bench.call("_get_equipment_entries")
	_check(int(bench.get("active_tab")) == 3 and equip_entries.size() == 11, "BenchOverlay 4th tab '장비' indexes all 11 items (5 weapons + 3 lanterns + 3 cloaks)")
	bench.queue_free()

	var hud_scene := load("res://scenes/ui/MinimalHud.tscn") as PackedScene
	var hud := hud_scene.instantiate()
	root.add_child(hud)
	await process_frame
	_check(float(hud.call("get_top_hud_bottom")) <= 52.0, "Gothic MinimalHud top height <= 52px")
	hud.queue_free()

	host.queue_free()
	await process_frame

	if _failures.is_empty():
		print("=== PHASE 4-1.6 GOTHIC PIXEL RENEWAL VERIFICATION PASSED ===")
		quit(0)
	else:
		print("=== PHASE 4-1.6 GOTHIC PIXEL RENEWAL VERIFICATION FAILED (%d) ===" % _failures.size())
		quit(1)
