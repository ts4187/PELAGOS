extends SceneTree

## Headless verification suite for Phase 5-2b:
## 1) 4-Zone 16-Room PELAGOS non-linear ant-nest (z00_01 ~ z05_04), zoom=2.0 (640x360), scale=1.0, ZERO legacy hospital/pool props
## 2) Final Seal Door (z01_02), grounded memory_shrine_pedestal, Deep-Sea Benches, 2 shortcut levers, Tide Dash Gate
## 3) Silksong BenchMenu (bench-only weapon swap, mid-combat 1~5 swap blocked, right-hand Blender sprite updates instantly)
## 4) Hollow Knight 4-button combat (Jellyfish Glide, 0.65s Charge Strike, 3-way Resonance Spells, Focus Heal, Tide Dash)
## 5) Coralia (z04_04) & Pelagia (z05_04 -> Seal #1 + Jellyfish Glide) bosses + weighted FSM + 0% hitstun + 0.09s white_flash
## 6) GameState progression flags save/load + MapOverlay 16-room render + pelagos_lore_ko.json + season1_ko.json intact

const Z1 := preload("res://tests/verify_phase7_14_zone1_replay.gd")  # 7-14 첫 구역 배치·길 확인 도구
const PLAY_ZOOM := Vector2(1.3, 1.3)  # Phase 7-12 놀이 화면 배율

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
	await _test_physical_vertical_traversal()
	await _test_npc_sprites_boss_name_and_hud_polish()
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
		# Phase 7-12: 1280x720 화면에 놀이 화면 기본 줌 1.3x 검증
		var zoom_ok := cam != null and cam.zoom.is_equal_approx(PLAY_ZOOM)
		var props_root := room.get_node_or_null("GothicProps")
		var forbidden_found := ""
		if props_root:
			for c in props_root.get_children():
				if c.name in FORBIDDEN_PROPS:
					forbidden_found = c.name
					break
		_check(zoom_ok and forbidden_found == "", "Room %s loads with zoom=(1.3,1.3) and 0 legacy hospital/pool props" % rid)

		if rid == "z00_01":
			# Phase 7-1 Day 2: z00 등대 항구 2D 잉크·셀 배경(1280x720 풀커버)·심해 벤치·유리 기록관 검증
			var far_bg := room.get_node_or_null("ParallaxBackground/FarArchWindows/FarBackdrop") as Sprite2D
			var bg_ok := (
				far_bg != null and far_bg.texture != null
				and far_bg.texture.resource_path.ends_with("assets/inkcel/backgrounds/z00_harbor_far.png")
				and far_bg.texture.get_size() == Vector2(1280.0, 720.0)
				and far_bg.position == Vector2.ZERO and far_bg.scale == Vector2.ONE
				and far_bg.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
			)
			# 7-14: 중경(z00_harbor_mid)은 평평한 바닥이 그려져 있어 새 지형과 어긋나므로 더는 요구하지 않는다
			_check(bg_ok or room.get_node_or_null("InkFar") != null, "z00_01 2D 잉크·셀 원경(z00_harbor_far 1280x720 Linear 풀커버, 또는 7-14 2차 InkFar) 검증")
			var bench_spr := props_root.get_node_or_null("DeepSeaBenchSprite") as Sprite2D if props_root else null
			_check(
				bench_spr != null and bench_spr.texture != null
				and bench_spr.texture.resource_path.ends_with("assets/inkcel/props/bench_deep_sea.png")
				and bench_spr.scale == Vector2.ONE and bench_spr.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR,
				"z00_01 places 2D ink-cel bench_deep_sea.png at scale=1.0 (Linear)"
			)
			var archive_spr := props_root.get_node_or_null("HarborGlassArchive") as Sprite2D if props_root else null
			_check(
				archive_spr != null and archive_spr.texture != null
				and archive_spr.texture.resource_path.ends_with("assets/inkcel/props/harbor_glass_archive.png")
				and archive_spr.scale == Vector2.ONE and archive_spr.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR,
				"z00_01 places 2D ink-cel harbor_glass_archive.png at scale=1.0 (Linear)"
			)
		elif rid == "z01_02":
			var door := props_root.get_node_or_null("FinalSealDoor") if props_root else null
			var ped := props_root.get_node_or_null("MemoryShrinePedestal_0") as Sprite2D if props_root else null
			_check(door != null and door.get_node_or_null("DoorSprite") != null, "z01_02 central hub places FinalSealDoor (final_seal_door.png)")
			_check(ped != null and ped.texture != null and ped.scale == Vector2.ONE, "z01_02 grounds MemoryFragmentHub on memory_shrine_pedestal.png")
			if cam != null and door != null:
				var door_top := (door as Node2D).position.y - 96.0
				# 7-14: 기본 도착 지점이 방 위쪽(900, 280)이 되어, 문 앞 도착 지점(FromDoor)에 섰을 때의 화면으로 본다
				var door_player := room.get_node("Player") as CharacterBody2D
				door_player.global_position = (room.get_node("Spawns/FromDoor") as Node2D).global_position
				cam.call("snap_to_target", room.call("_get_camera_follow_target"), float(door_player.get("facing")))
				# Phase 7-12: zoom=1.3 (1280x720) 뷰포트 상단 = cam.global_position.y - 360.0 / cam.zoom.y
				var cam_top := cam.global_position.y - 360.0 / cam.zoom.y
				var door_foot := (door as Node2D).global_position.y + 116.0
				var cam_bottom := cam.global_position.y + 360.0 / cam.zoom.y
				_check(door_top >= cam_top and door_foot <= cam_bottom, "z01_02 FinalSealDoor (%.0f~%.0f) fits unclipped inside zoom=1.3 viewport (%.0f~%.0f)" % [door_top, door_foot, cam_top, cam_bottom])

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
		naut.apply_damage(float(naut.max_hp) + 1.0, true)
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
	var bench_menu := room.get_node_or_null("BenchMenu")
	_check(player != null and bench_menu != null, "z00_01 instantiates Player and Silksong BenchMenu")

	# Mid-combat swap MUST be blocked outside bench
	var blocked := bool(player.call("try_mid_combat_weapon_swap", 1))
	_check(not blocked and str(gs.get("equipped_weapon")) == "rapier", "Silksong rule: mid-combat weapon hot-swap blocked outside bench")

	# Open BenchMenu -> restores HP & Resonance + allows swapping unlocked weapons
	gs.set("hp", 2)
	gs.set("energy", 10.0)
	bench_menu.call("open_bench", "z00_01")
	_check(bool(gs.get("is_at_bench")) and int(gs.get("hp")) == int(gs.get("max_hp")) and is_equal_approx(float(gs.get("energy")), float(gs.get("max_energy"))), "BenchMenu rest restores full HP & Resonance gauge")

	var swap_dagger := bool(bench_menu.call("select_weapon_by_id", "dagger"))
	var dagger_def: Dictionary = player.call("get_weapon_def")
	_check(swap_dagger and str(gs.get("equipped_weapon")) == "dagger" and str(dagger_def.get("id", "")) == "dagger" and is_equal_approx(float(player.call("get_melee_damage")), 10.0), "BenchMenu swaps to dagger and updates equipped_weapon + player stats")

	var swap_gs := bool(bench_menu.call("select_weapon_by_id", "greatsword"))
	var gs_def: Dictionary = player.call("get_weapon_def")
	_check(swap_gs and str(gs.get("equipped_weapon")) == "greatsword" and str(gs_def.get("id", "")) == "greatsword" and float(player.call("get_melee_reach_multiplier")) > 1.2, "BenchMenu swaps to greatsword and updates equipped_weapon + reach multiplier")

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
	player.global_position = Vector2(900.0, 300.0)  # 7-14: 옛 자리 (360, 260)은 새 발판 속이라 빈 물속으로 옮김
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
	var pel_cam := pel_room.get_node_or_null("Camera2D") as Camera2D
	if pel != null and pel_cam != null:
		var pel_top := (pel as Node2D).global_position.y - 112.0
		# Phase 7-12: zoom=1.3 (1280x720) 뷰포트 상단 = pel_cam.global_position.y - 360.0 / pel_cam.zoom.y
		var pel_cam_top := pel_cam.global_position.y - 360.0 / pel_cam.zoom.y
		_check(pel_top >= pel_cam_top + 26.0, "PelagiaBoss top (%.0f) fits below top HUD inside zoom=1.3 viewport (cam_top=%.0f)" % [pel_top, pel_cam_top])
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


func _test_physical_vertical_traversal() -> void:
	var gs := root.get_node_or_null("GameState")
	var rm := root.get_node_or_null("RoomManager")
	gs.call("start_new_journey", 3)

	# 1. Static geometry audit across all 16 PELAGOS rooms: every BottomExit has an open Floor gap >= 96px
	#    and every TopExit has stepped platforms <= 120px apart up to <= 165px.
	#    7-14: 첫 구역 8개 방은 노드 이름·y<=165 대신 실제 충돌 모양으로 구멍과 오르는 길을 확인한다 (나머지 방은 그대로).
	var all_vertical_geo_ok := true
	for rid in ALL_16_ROOMS:
		var packed := load(str(rm.call("get_room_scene_path", rid))) as PackedScene
		var r := packed.instantiate()
		root.add_child(r)
		await physics_frame

		if rid in Z1.ZONE1_ROOMS:
			var why := ""
			if str(r.get("bottom_target_room")) != "":
				why = Z1.bottom_exit_problem(r, float(r.get("room_width")))
			if why == "" and str(r.get("top_target_room")) != "":
				why = Z1.top_exit_problem(r, float(r.get("room_height")), not rid in Z1.ONE_WAY_DOWN_ROOMS)
			if why != "":
				all_vertical_geo_ok = false
				printerr("[FAIL] Room %s %s" % [rid, why])
			r.queue_free()
			await process_frame
			continue

		var bot_exit := r.get_node_or_null("BottomExit") as Area2D
		if bot_exit != null and str(r.get("bottom_target_room")) != "":
			var floor_l := r.get_node_or_null("Floor") as StaticBody2D
			var floor_r := r.get_node_or_null("FloorRight") as StaticBody2D
			if floor_l == null or floor_r == null:
				all_vertical_geo_ok = false
				printerr("[FAIL] Room %s missing split Floor/FloorRight for BottomExit" % rid)
			else:
				var l_sz := ((floor_l.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size.x
				var r_sz := ((floor_r.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size.x
				var gap_left := floor_l.position.x + l_sz * 0.5
				var gap_right := floor_r.position.x - r_sz * 0.5
				var gap_w := gap_right - gap_left
				if gap_w < 96.0 or bot_exit.position.x < gap_left or bot_exit.position.x > gap_right:
					all_vertical_geo_ok = false
					printerr("[FAIL] Room %s BottomExit (x=%.0f) not inside Floor gap [%.0f..%.0f]" % [rid, bot_exit.position.x, gap_left, gap_right])

		var top_exit := r.get_node_or_null("TopExit") as Area2D
		if top_exit != null and str(r.get("top_target_room")) != "":
			var highest_y := 585.0
			for c in r.get_children():
				if c is StaticBody2D and c.name.begins_with("Platform"):
					highest_y = minf(highest_y, (c as Node2D).position.y)
			if highest_y > 165.0:
				all_vertical_geo_ok = false
				printerr("[FAIL] Room %s TopExit unreachable: highest platform y=%.0f > 165" % [rid, highest_y])

		r.queue_free()
		await process_frame
	_check(all_vertical_geo_ok, "All 13 vertical-exit PELAGOS rooms have open Floor shafts (>=96px) & climbable TopExit platforms")

	# 2. 7-14: 실제 물리로 z00_01 -> z00_02 -> z01_01 -> z01_02, 그리고 z01_01 바닥에서 위 출구까지 (검수-QA 지시서 §5 좌표)
	#    목적지 방 이름은 배치 좌표.json이 아니라 씬에 적힌 값으로 확인한다.
	var walks := [
		["z00_01", "DefaultSpawn", "오른쪽", [[710, 535], [950, 500], [1150, 650], [1500, 585]], -1, false, "right_target_room", "z00_02"],
		["z00_02", "FromLeft", "아래", [[730, 400], [500, 610], [950, 900], [610, 1010], [290, 1110], [520, 1220]], -1, false, "bottom_target_room", "z01_01"],
		["z01_01", "FromTop", "아래", [[670, 380], [950, 700], [1500, 700]], -1, false, "bottom_target_room", "z01_02"],
		["z01_01", "FromBottom", "위", [[1900, 780], [1400, 700], [900, 700], [680, 590], [360, 490], [670, 380], [310, 270]], -1, false, "top_target_room", "z00_02"],
	]
	for w: Array in walks:
		var probe := (load(str(rm.call("get_room_scene_path", w[0]))) as PackedScene).instantiate()
		var target := str(probe.get(w[6]))
		probe.free()
		var result: String = await Z1.run_route(self, w)
		_check(result == "ok" and target == w[7], "Physics traversal: %s %s -> %s exit -> %s (%s)" % [w[0], w[1], w[2], w[7], result])

	# 3. z01_01 위·아래에서 도착하면 단단한 땅에 서고, 곧바로 다시 출구로 떨어지지 않는다
	gs.call("start_new_journey", 3)
	for sname: String in ["FromTop", "FromBottom"]:
		var ctx: Dictionary = await Z1.open_room(self, "z01_01", sname)
		var pl := ctx["player"] as CharacterBody2D
		for _f in range(60):
			await physics_frame
		_check(pl.is_on_floor() and (ctx["hits"] as Dictionary).is_empty(), "Physics traversal: z01_01 %s lands safely on solid floor without re-triggering an exit" % sname)
		await Z1.close_room(self, ctx)


func _test_npc_sprites_boss_name_and_hud_polish() -> void:
	var gs := root.get_node_or_null("GameState")
	gs.call("start_new_journey", 3)

	# 1. Phase 7-1 Day 2: z00_01 2D 잉크·셀 NPC 2인(오르페 + 세레나) 및 미전환 구역(z01_03/z05_03) NPC 검증
	var z00_room := (load("res://scenes/rooms/pelagos/Z00Room01Dock.tscn") as PackedScene).instantiate()
	root.add_child(z00_room)
	await physics_frame
	for ink_npc in [
		["PelagosNpc_orphe", "assets/inkcel/npcs/npc_orphe_idle_4f.png"],
		["PelagosNpc_serena", "assets/inkcel/npcs/npc_serena_idle_4f.png"],
	]:
		var inpc := z00_room.get_node_or_null(str(ink_npc[0])) as Node2D
		var ispr := inpc.get_node_or_null("NpcSprite") as Sprite2D if inpc else null
		var imir := inpc.get_node_or_null("NpcMirrorSprite") as Sprite2D if inpc else null
		_check(
			inpc != null and ispr != null and ispr.texture != null
			and ispr.texture.resource_path.ends_with(str(ink_npc[1]))
			and ispr.scale == Vector2.ONE
			and ispr.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
			and ispr.position == Vector2(0.0, -80.0)
			and imir == null,
			"%s binds 2D ink-cel %s (Linear, foot=-80, no legacy NpcMirrorSprite)" % [str(ink_npc[0]), str(ink_npc[1]).get_file()]
		)

	var hud := z00_room.get_node_or_null("MinimalHud")
	var hint := hud.get_node_or_null("Overlay/ControlsHint") as Label if hud else null
	_check(hint != null and not hint.text.contains("Q/E") and hint.text.contains("벤치(E/↑)"), "MinimalHud bottom hint removes Q/E and shows 벤치(E/↑)")
	var world_prompt := z00_room.get_node_or_null("BenchArea/PromptLabel") as Label
	_check(world_prompt != null and not world_prompt.visible, "World-space BenchArea/PromptLabel is hidden (moved to HUD)")
	var player := z00_room.get_node("Player") as Node2D
	var bench := z00_room.get_node("BenchArea") as Node2D
	player.global_position = bench.global_position
	z00_room.set("_near_bench", true)
	z00_room.call("_refresh_interact_prompt")
	_check(hud != null and bool(hud.call("is_interact_prompt_visible")), "HUD InteractPrompt shows cleanly when near Deep-Sea Bench")
	var bmenu := z00_room.get_node_or_null("BenchMenu")
	bmenu.call("open_bench", "z00_01")
	z00_room.call("_sync_modal_pause")
	_check(hud != null and not bool(hud.call("is_interact_prompt_visible")), "HUD InteractPrompt hides immediately when BenchMenu modal opens")
	bmenu.call("close_bench")

	# Phase 7-1 Day 2: SettingsOverlay 빠른 ESC 닫기→재오픈 시 이전 닫힘 트윈이 새 창을 숨기지 않는지 검증
	var settings_ov := z00_room.get("_settings_overlay") as CanvasLayer
	if settings_ov != null:
		settings_ov.call("open_settings")
		settings_ov.call("close_settings")
		settings_ov.call("open_settings")
		await create_timer(0.22).timeout
		_check(
			bool(settings_ov.get("is_open")) and settings_ov.visible,
			"SettingsOverlay 빠른 ESC 재오픈 레이스 방지 (이전 닫힘 트윈이 새 창을 숨기지 않음)"
		)
		settings_ov.call("close_settings")
		await create_timer(0.20).timeout

	z00_room.queue_free()
	await process_frame

	# Phase 7-1 Day 3b: z01_03 및 z05_03 카일 NPC는 2D 잉크·셀 4f 시트(Sprite2D region 애니메이션, Linear, 발바닥 -80, NpcMirrorSprite 미노출)로 렌더링
	var npc_checks := [
		["res://scenes/rooms/pelagos/Z01Room03Shelter.tscn", "PelagosNpc_kyle_hub", "assets/inkcel/npcs/npc_kyle_idle_4f.png"],
		["res://scenes/rooms/pelagos/Z05Room03Antechamber.tscn", "PelagosNpc_kyle_canyon", "assets/inkcel/npcs/npc_kyle_idle_4f.png"],
	]
	for spec in npc_checks:
		var r := (load(str(spec[0])) as PackedScene).instantiate()
		root.add_child(r)
		await physics_frame
		var npc_node := r.get_node_or_null(str(spec[1])) as Node2D
		var npc_spr := npc_node.get_node_or_null("NpcSprite") as Sprite2D if npc_node else null
		var npc_mir := npc_node.get_node_or_null("NpcMirrorSprite") as Sprite2D if npc_node else null
		_check(
			npc_node != null and npc_spr != null and npc_spr.texture != null
			and npc_spr.texture.resource_path.ends_with(str(spec[2]))
			and npc_spr.scale == Vector2.ONE
			and npc_spr.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
			and npc_spr.position == Vector2(0.0, -80.0)
			and npc_spr.region_enabled and npc_spr.region_rect.size == Vector2(192.0, 192.0)
			and npc_mir == null,
			"%s binds 2D ink-cel %s (Linear, 192x192 4f, foot=-80, no legacy NpcMirrorSprite)" % [str(spec[1]), str(spec[2]).get_file()]
		)
		r.queue_free()
		await process_frame

	# 2. Nautilarch boss name branch (z01_05 vs legacy ch01_05) + zoom=1.3 framing
	var z01_boss := (load("res://scenes/rooms/pelagos/Z01Room05Boss.tscn") as PackedScene).instantiate()
	root.add_child(z01_boss)
	await physics_frame
	var wb_pelagos := z01_boss.get_node_or_null("WaveBoss")
	var wb_cam := z01_boss.get_node_or_null("Camera2D") as Camera2D
	_check(wb_pelagos != null and str(wb_pelagos.get("boss_name")) == "수문의 나선거수, 노틸라크", "z01_05 WaveBoss displays PELAGOS boss name '수문의 나선거수, 노틸라크'")
	if wb_pelagos != null and wb_cam != null:
		var wb_top := (wb_pelagos as Node2D).global_position.y - 10.0 - 128.0
		# Phase 7-12: zoom=1.3 (1280x720) 뷰포트 상단 = wb_cam.global_position.y - 360.0 / wb_cam.zoom.y
		var wb_cam_top := wb_cam.global_position.y - 360.0 / wb_cam.zoom.y
		_check(wb_top >= wb_cam_top + 26.0, "z01_05 Nautilarch top (%.0f) fits unclipped below HUD inside zoom=1.3 viewport (cam_top=%.0f)" % [wb_top, wb_cam_top])
	z01_boss.queue_free()
	await process_frame

	# 3. Enemy bullet translucent glow removed (hard-pixel NEAREST CometSprite, no BLEND_MODE_ADD)
	var bp := root.get_node_or_null("BulletPool")
	if bp:
		var eb := bp.call("spawn", Vector2(300, 300), Vector2(-300, 0), 1.0, 8.0, Color("FF6B5A"), false) as Area2D
		var comet := eb.get_node_or_null("CometSprite") as Sprite2D if eb else null
		# K4(도트 필터 제거) 전·후 모두 통과하도록 ParentNode(Inherit)/Linear/Nearest 허용 + 가산 반투명 글로우 0% 검증
		var filter_ok: bool = comet != null and (comet.texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE or comet.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR or comet.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
		_check(filter_ok and comet.material == null, "Boss/enemy bullet uses clean CometSprite with 0% additive translucent glow")
		bp.call("clear_active")
