extends SceneTree

## Headless verification for Phase 4-1.6 (Gothic Pixel Renewal, 1.75x Close-Up Camera,
## 3-Layer Paperdoll, 5 Weapons, Gothic Enemies/Bosses, 4-Bus AudioManager & 25 SFX, 4-1.5C QA fixes).

const Z1 := preload("res://tests/verify_phase7_14_zone1_replay.gd")  # 7-14 첫 구역 배치·길 확인 도구
const PLAY_ZOOM := Vector2(1.3, 1.3)  # Phase 7-12 놀이 화면 배율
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

	# 2. 본편 방(z01_01, z05_01) 2D 잉크·셀 1.3x 기본 줌, 조명 톤 및 프롭/타일 배치 검증 (시즌1 방 제거)
	gs.call("start_new_journey", 3)
	var z01_r1_scene := load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene
	var z01_r1 := z01_r1_scene.instantiate()
	root.add_child(z01_r1)
	await process_frame
	var cam1 := z01_r1.get_node("Camera2D") as Camera2D
	var base_z1: Vector2 = z01_r1.get("BASE_CAMERA_ZOOM")
	_check(cam1.zoom.is_equal_approx(base_z1) and cam1.zoom.is_equal_approx(PLAY_ZOOM), "2D ink-cel Camera2D.zoom matches BASE_CAMERA_ZOOM ~= Vector2(1.3, 1.3) (actual=%s)" % str(cam1.zoom))
	var we1 := z01_r1.get("_world_env") as WorldEnvironment
	_check(we1 != null and we1.environment.glow_intensity <= 0.35, "Deep-sea exploration glow_intensity <= 0.35 (actual=%.2f)" % (we1.environment.glow_intensity if we1 else -1.0))
	# 7-14: GothicTiles 자식 수 대신, 새 지형의 땅·돌마다 보이는 그림이 있는지 본다
	var bare: Array[String] = Z1.undrawn_terrain(z01_r1)
	_check(bare.is_empty(), "Z01Room01Plaza 모든 땅·떠 있는 돌에 보이는 그림이 있음 (그림 없는 것: %s)" % ", ".join(bare))
	z01_r1.queue_free()
	await process_frame

	var z05_r1_scene := load("res://scenes/rooms/pelagos/Z05Room01Descent.tscn") as PackedScene
	var z05_r1 := z05_r1_scene.instantiate()
	root.add_child(z05_r1)
	await process_frame
	var cam5 := z05_r1.get_node("Camera2D") as Camera2D
	var base_z5: Vector2 = z05_r1.get("BASE_CAMERA_ZOOM")
	_check(cam5.zoom.is_equal_approx(base_z5) and cam5.zoom.is_equal_approx(PLAY_ZOOM), "Z05Room01Descent Camera2D.zoom ~= Vector2(1.3, 1.3) (actual=%s)" % str(cam5.zoom))
	var props5 := z05_r1.get_node_or_null("GothicProps")
	_check(props5 != null and props5.get_child_count() >= 2, "GothicProps placed in Z05Room01Descent")
	z05_r1.queue_free()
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
	var anim_sp := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	# K1 이후 lantern_layers/weapons_sheet 텍스처 로드가 제거되므로 노드 유지 및 잉크셀 AnimatedSprite2D 활성 확인
	_check(cloak_sp != null and lantern_sp != null and weapon_sp != null and anim_sp != null and anim_sp.visible, "Player preserves legacy paperdoll nodes (hidden) and displays ink-cel AnimatedSprite2D")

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

	# 6. 본편 무기 제단 4종 배치 검증 (시즌1 Ch 방 대체)
	var pickup_rooms := [
		["res://scenes/rooms/pelagos/Z04Room04Boss.tscn", "WeaponAltarDagger", "dagger"],
		["res://scenes/rooms/pelagos/Z05Room02Lab.tscn", "WeaponAltarGreatsword", "greatsword"],
		["res://scenes/rooms/pelagos/Z11Room03Vault.tscn", "WeaponAltar_axe", "axe"],
		["res://scenes/rooms/pelagos/Z11Room04Hammer.tscn", "WeaponAltar_hammer", "hammer"],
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
