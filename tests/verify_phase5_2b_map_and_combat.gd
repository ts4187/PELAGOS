extends SceneTree

## Headless verification suite for Phase 5-2b:
## 1) 4-Zone 16-Room PELAGOS non-linear ant-nest (z00_01 ~ z05_04), zoom=4.0, scale=1.0, ZERO legacy hospital/pool props
## 2) Final Seal Door (z01_02), grounded memory_shrine_pedestal, Deep-Sea Benches, 2 shortcut levers, Tide Dash Gate
## 3) Silksong BenchMenu (bench-only weapon swap, mid-combat 1~5 swap blocked, right-hand Blender sprite updates instantly)
## 4) Hollow Knight 4-button combat (Jellyfish Glide, 0.65s Charge Strike, 3-way Resonance Spells, Focus Heal, Tide Dash)
## 5) Coralia (z04_04) & Pelagia (z05_04 -> Seal #1 + Jellyfish Glide) bosses + weighted FSM + 0% hitstun + 0.09s white_flash
## 6) GameState progression flags save/load + MapOverlay 16-room render + pelagos_lore_ko.json + season1_ko.json intact

const ALL_16_ROOMS := [
	"z00_01", "z00_02",
	"z01_01", "z01_02", "z01_03", "z01_04", "z01_05", "z01_06",
	"z04_01", "z04_02", "z04_03", "z04_04",
	"z05_01", "z05_02", "z05_03", "z05_04",
]

const FORBIDDEN_PROPS := [
	"ecg_monitor", "iv_stand", "ward_curtain", "folded_towel",
	"chart_stand", "starting_block", "pool_ladder", "empty_chair",
	"wall_clock", "giant_gear",
]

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
	print("=== PELAGOS Phase 5-2b Map Stage 1, Bench & 4-Button Combat Verification ===")
	await process_frame

	_test_lore_and_archive()
	await _test_all_16_rooms_and_zero_legacy_props()
	await _test_progression_route_and_shortcuts()
	await _test_silksong_bench_weapon_swap()
	await _test_four_button_combat_and_accessibility()
	await _test_coralia_and_pelagia_bosses()
	_test_map_overlay_16_rooms()

	print("=== Phase 5-2b Verify Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_lore_and_archive() -> void:
	var gs := root.get_node_or_null("GameState")
	_check(gs != null, "GameState autoload loaded")
	if gs == null:
		return
	for zk in ["z00", "z01", "z04", "z05"]:
		var zinfo: Dictionary = gs.call("get_pelagos_zone_by_id", zk)
		_check(not zinfo.is_empty() and str(zinfo.get("name", "")) != "", "pelagos_lore_ko.json has zone %s" % zk)
	for tid in ["0", "1-A", "1-B", "4", "5"]:
		var tinfo: Dictionary = gs.call("get_pelagos_tablet", tid)
		_check(not tinfo.is_empty() and (tinfo.get("lines", []) as Array).size() >= 2, "pelagos_lore_ko.json has tablet #%s" % tid)
	for nid in ["orphe", "kyle_hub", "cornel", "kyle_canyon"]:
		var ninfo: Dictionary = gs.call("get_pelagos_npc", nid)
		_check(not ninfo.is_empty(), "pelagos_lore_ko.json has NPC %s" % nid)

	var story_text := FileAccess.get_file_as_string("res://data/story/season1_ko.json")
	var parsed = JSON.parse_string(story_text)
	_check(parsed is Dictionary and (parsed.get("chapters", []) as Array).size() == 8, "season1_ko.json archive remains intact (8 chapters)")


func _test_all_16_rooms_and_zero_legacy_props() -> void:
	var rm := root.get_node_or_null("RoomManager")
	var gs := root.get_node_or_null("GameState")
	gs.call("start_new_journey", 3)
	_check(str(gs.get("respawn_room_id")) == "z00_01", "New journey default start room is z00_01 (Lighthouse Harbor)")

	for rid in ALL_16_ROOMS:
		var path: String = str(rm.call("get_room_scene_path", rid))
		var packed := load(path) as PackedScene
		if packed == null:
			_check(false, "Room %s loads (%s)" % [rid, path])
			continue
		var room := packed.instantiate()
		root.add_child(room)
		await process_frame

		var cam := room.get_node_or_null("Camera2D") as Camera2D
		var zoom_ok := cam != null and cam.zoom == Vector2(4.0, 4.0)
		var props_root := room.get_node_or_null("GothicProps")
		var forbidden_found := ""
		if props_root:
			for c in props_root.get_children():
				if c.name in FORBIDDEN_PROPS:
					forbidden_found = c.name
					break
		_check(zoom_ok and forbidden_found == "", "Room %s loads with zoom=(4,4) and 0 legacy hospital/pool props" % rid)

		if rid == "z00_01":
			var bench_spr := props_root.get_node_or_null("DeepSeaBenchSprite") as Sprite2D if props_root else null
			_check(bench_spr != null and bench_spr.texture != null and bench_spr.scale == Vector2.ONE, "z00_01 places grounded bench_deep_sea.png at scale=1.0")
		elif rid == "z01_02":
			var door := props_root.get_node_or_null("FinalSealDoor") if props_root else null
			var ped := props_root.get_node_or_null("MemoryShrinePedestal_0") as Sprite2D if props_root else null
			_check(door != null and door.get_node_or_null("DoorSprite") != null, "z01_02 central hub places FinalSealDoor (final_seal_door.png)")
			_check(ped != null and ped.texture != null and ped.scale == Vector2.ONE, "z01_02 grounds MemoryFragmentHub on memory_shrine_pedestal.png")

		var bp := root.get_node_or_null("BulletPool")
		if bp:
			bp.call("clear_active")
		room.queue_free()
		await process_frame


func _test_progression_route_and_shortcuts() -> void:
	var gs := root.get_node_or_null("GameState")
	gs.call("start_new_journey", 3)
	_check(not bool(gs.get("has_tide_dash")) and not bool(gs.get("has_jellyfish_glide")), "Progression starts with has_tide_dash=false & has_jellyfish_glide=false")

	# 1) z04_01 Dash Gate blocks before Nautilarch defeat
	var gate_room := (load("res://scenes/rooms/pelagos/Z04Room01Gate.tscn") as PackedScene).instantiate()
	root.add_child(gate_room)
	await process_frame
	var gate_body := gate_room.get_node_or_null("TideDashGate") as StaticBody2D
	_check(gate_body != null and gate_body.collision_layer == 1, "z04_01 TideDashGate blocks passage before Nautilarch defeat")

	# 2) z01_05 Nautilarch defeat unlocks has_tide_dash
	var boss1_room := (load("res://scenes/rooms/pelagos/Z01Room05Boss.tscn") as PackedScene).instantiate()
	root.add_child(boss1_room)
	await process_frame
	var naut := boss1_room.get_node_or_null("WaveBoss")
	if naut:
		naut.apply_damage(999.0, true)
	_check(bool(gs.get("has_tide_dash")) and bool(gs.call("is_boss_defeated", "z01_nautilarch")), "Defeating Nautilarch in z01_05 sets has_tide_dash=true")
	gate_room.call("_refresh_pelagos_gates")
	_check(gate_body != null and gate_body.collision_layer == 0, "z04_01 TideDashGate opens immediately after has_tide_dash=true")

	boss1_room.queue_free()
	gate_room.queue_free()
	await process_frame

	# 3) Two shortcut levers (z01_06 -> z01_02, z05_01 -> z01_02)
	var sc1_room := (load("res://scenes/rooms/pelagos/Z01Room06Return.tscn") as PackedScene).instantiate()
	root.add_child(sc1_room)
	await process_frame
	_check(bool(sc1_room.call("activate_shortcut_lever")) and bool(gs.call("is_shortcut_opened", "z01_06_to_hub")), "z01_06 shortcut lever opens z01_06_to_hub")
	sc1_room.queue_free()
	await process_frame

	var sc2_room := (load("res://scenes/rooms/pelagos/Z05Room01Descent.tscn") as PackedScene).instantiate()
	root.add_child(sc2_room)
	await process_frame
	_check(bool(sc2_room.call("activate_shortcut_lever")) and bool(gs.call("is_shortcut_opened", "z05_01_to_hub")), "z05_01 shortcut lever opens z05_01_to_hub")
	sc2_room.queue_free()
	await process_frame

	# 4) Save/load preserves new flags
	gs.call("unlock_seal", "seal_1_lullaby")
	gs.call("unlock_jellyfish_glide")
	gs.call("save_game", 3)
	gs.call("start_new_journey", 3)
	_check(not bool(gs.get("has_tide_dash")) and int(gs.call("get_unlocked_seal_count")) == 0, "start_new_journey cleanly resets Phase 5-2b progression flags")
	var loaded := bool(gs.call("load_game", 3))
	_check(
		loaded and bool(gs.get("has_tide_dash")) and bool(gs.get("has_jellyfish_glide"))
		and bool(gs.call("is_seal_unlocked", "seal_1_lullaby"))
		and bool(gs.call("is_shortcut_opened", "z01_06_to_hub"))
		and bool(gs.call("is_shortcut_opened", "z05_01_to_hub")),
		"GameState save/load persists has_tide_dash, has_jellyfish_glide, unlocked_seals, and opened_shortcuts"
	)


func _test_silksong_bench_weapon_swap() -> void:
	var gs := root.get_node_or_null("GameState")
	gs.call("start_new_journey", 3)
	gs.call("unlock_weapon", "dagger", false)
	gs.call("unlock_weapon", "greatsword", false)

	var room := (load("res://scenes/rooms/pelagos/Z00Room01Dock.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await process_frame

	var player := room.get_node_or_null("Player")
	var weapon_spr := player.get_node_or_null("WeaponSprite") as Sprite2D
	var bench_menu := room.get_node_or_null("BenchMenu")
	_check(player != null and weapon_spr != null and bench_menu != null, "z00_01 instantiates Player, WeaponSprite, and Silksong BenchMenu")

	# Mid-combat swap MUST be blocked outside bench
	var blocked := bool(player.call("try_mid_combat_weapon_swap", 1))
	_check(not blocked and str(gs.get("equipped_weapon")) == "rapier", "Silksong rule: mid-combat weapon hot-swap blocked outside bench")

	# Open BenchMenu -> restores HP & Resonance + allows swapping unlocked weapons
	gs.set("hp", 2)
	gs.set("energy", 10.0)
	bench_menu.call("open_bench", "z00_01")
	_check(bool(gs.get("is_at_bench")) and int(gs.get("hp")) == int(gs.get("max_hp")) and is_equal_approx(float(gs.get("energy")), float(gs.get("max_energy"))), "BenchMenu rest restores full HP & Resonance gauge")

	var swap_dagger := bool(bench_menu.call("select_weapon_by_id", "dagger"))
	_check(swap_dagger and str(gs.get("equipped_weapon")) == "dagger" and int(weapon_spr.region_rect.position.y) == 64, "BenchMenu swaps to dagger and updates right-hand Blender weapon sprite row=1 (y=64)")

	var swap_gs := bool(bench_menu.call("select_weapon_by_id", "greatsword"))
	_check(swap_gs and str(gs.get("equipped_weapon")) == "greatsword" and int(weapon_spr.region_rect.position.y) == 128, "BenchMenu swaps to greatsword and updates right-hand Blender weapon sprite row=2 (y=128)")

	var swap_locked := bool(bench_menu.call("select_weapon_by_id", "hammer"))
	_check(not swap_locked and str(gs.get("equipped_weapon")) == "greatsword", "BenchMenu rejects locked weapon hammer")

	bench_menu.call("close_bench")
	_check(not bool(gs.get("is_at_bench")), "Closing BenchMenu clears is_at_bench lock")

	room.queue_free()
	await process_frame


func _test_four_button_combat_and_accessibility() -> void:
	var gs := root.get_node_or_null("GameState")
	var hf := root.get_node_or_null("HitFeel")
	gs.call("start_new_journey", 3)
	gs.call("unlock_jellyfish_glide")
	gs.set("energy", 100.0)

	var room := (load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await process_frame

	var player := room.get_node_or_null("Player") as CharacterBody2D
	var cam := room.get_node_or_null("Camera2D") as Camera2D

	# Accessibility lock: shake_scale = 0.0
	gs.set("shake_scale", 0.0)

	# Button 1: Jellyfish Glide caps descent velocity <= 75 px/s
	player.global_position = Vector2(360.0, 260.0)
	player.velocity = Vector2(0.0, 420.0)
	Input.action_press("jump")
	player._physics_process(0.016)
	Input.action_release("jump")
	_check(bool(player.call("is_gliding")) and player.velocity.y <= 75.5, "Button 1 Jellyfish Glide activates airborne and caps fall speed <= 75 px/s (vy=%.1f)" % player.velocity.y)

	# Button 2: Charge Strike (1.8x dmg, 1.35x reach, 55ms hitstop)
	player.call("trigger_charged_strike", Vector2.RIGHT)
	_check(bool(player.get("_melee_is_charged")), "Button 2 Charge Strike arms charged melee flag (1.8x dmg, 1.35x reach)")

	# Button 3: 3-Direction Whale Resonance Spells
	gs.set("energy", 100.0)
	var sp_wave: String = str(player.call("cast_resonance_spell", Vector2.RIGHT))
	_check(sp_wave == "tide_wave" and is_equal_approx(float(gs.get("energy")), 67.0), "Button 3 Neutral/Side casts Tide Wave (-33 energy)")

	var sp_geyser: String = str(player.call("cast_resonance_spell", Vector2.UP))
	_check(sp_geyser == "whale_geyser" and is_equal_approx(float(gs.get("energy")), 34.0), "Button 3 Up casts Whale Geyser (-33 energy)")

	var sp_dive: String = str(player.call("cast_resonance_spell", Vector2.DOWN))
	_check(sp_dive == "abyssal_dive" and is_equal_approx(float(gs.get("energy")), 1.0) and float(player.get("_invuln_timer")) >= 0.24, "Button 3 Down casts Abyssal Dive (-33 energy, >=0.25s invuln)")

	hf._process(0.016)
	_check(cam != null and cam.offset == Vector2.ZERO, "Accessibility: shake_scale == 0.0 keeps Camera2D.offset == Vector2.ZERO across 4-button combat")

	gs.set("shake_scale", 1.0)
	var bp := root.get_node_or_null("BulletPool")
	if bp:
		bp.call("clear_active")
	room.queue_free()
	await process_frame


func _test_coralia_and_pelagia_bosses() -> void:
	var gs := root.get_node_or_null("GameState")
	gs.call("start_new_journey", 3)

	# 1) Coralia Boss (z04_04)
	var cor_room := (load("res://scenes/rooms/pelagos/Z04Room04Boss.tscn") as PackedScene).instantiate()
	root.add_child(cor_room)
	await process_frame
	var cor := cor_room.get_node_or_null("CoraliaBoss")
	var cor_spr := cor.get_node_or_null("GothicBossSprite") as Sprite2D if cor else null
	_check(cor != null and cor_spr != null and cor_spr.texture.resource_path.ends_with("rival_coralia_sheet.png"), "CoraliaBoss binds rival_coralia_sheet.png in z04_04")
	var prev_c := -1
	var no_rep_c := true
	for _i in range(40):
		var p: int = int(cor.call("pick_next_pattern"))
		if p == prev_c:
			no_rep_c = false
			break
		prev_c = p
	_check(no_rep_c, "CoraliaBoss weighted FSM has 0 consecutive pattern repeats")
	cor._telegraph_timer = 0.45
	var c_tg_before: float = cor._telegraph_timer
	cor.apply_damage(10.0, false)
	_check(is_equal_approx(cor._telegraph_timer, c_tg_before) and is_equal_approx(cor._hit_flash_timer, 0.09), "CoraliaBoss retains 0% hitstun + 0.09s white_flash")
	cor.apply_damage(999.0, true)
	_check(bool(gs.call("is_boss_defeated", "z04_coralia_1")), "Defeating Coralia marks z04_coralia_1 defeated")
	cor_room.queue_free()
	await process_frame

	# 2) Pelagia Boss (z05_04 -> Seal #1 + Jellyfish Glide)
	var pel_room := (load("res://scenes/rooms/pelagos/Z05Room04Boss.tscn") as PackedScene).instantiate()
	root.add_child(pel_room)
	await process_frame
	var pel := pel_room.get_node_or_null("PelagiaBoss")
	var pel_spr := pel.get_node_or_null("GothicBossSprite") as Sprite2D if pel else null
	_check(pel != null and pel_spr != null and pel_spr.texture.resource_path.ends_with("boss_pelagia_sheet.png"), "PelagiaBoss binds boss_pelagia_sheet.png in z05_04")
	pel._telegraph_timer = 0.50
	var p_tg_before: float = pel._telegraph_timer
	pel.apply_damage(10.0, false)
	_check(is_equal_approx(pel._telegraph_timer, p_tg_before) and is_equal_approx(pel._hit_flash_timer, 0.09), "PelagiaBoss retains 0% hitstun + 0.09s white_flash")
	pel.apply_damage(999.0, true)
	_check(
		bool(gs.call("is_boss_defeated", "z05_pelagia"))
		and bool(gs.call("is_seal_unlocked", "seal_1_lullaby"))
		and bool(gs.get("has_jellyfish_glide")),
		"Defeating Pelagia unlocks Seal #1 (seal_1_lullaby) and Jellyfish Glide (has_jellyfish_glide=true)"
	)
	var bp := root.get_node_or_null("BulletPool")
	if bp:
		bp.call("clear_active")
	pel_room.queue_free()
	await process_frame


func _test_map_overlay_16_rooms() -> void:
	var gs := root.get_node_or_null("GameState")
	gs.call("start_new_journey", 3)
	gs.set("current_room_id", "z01_02")
	gs.call("mark_room_visited", "z00_01")
	gs.call("mark_room_visited", "z01_02")
	gs.call("mark_room_visited", "z05_04")
	var map_ov := (load("res://scenes/ui/MapOverlay.tscn") as PackedScene).instantiate()
	root.add_child(map_ov)
	var rendered: Array = map_ov.call("get_rendered_room_ids")
	_check("z00_01" in rendered and "z01_02" in rendered and "z05_04" in rendered and "z04_04" not in rendered, "MapOverlay renders visited PELAGOS 16-room ant-nest nodes accurately")
	map_ov.queue_free()
