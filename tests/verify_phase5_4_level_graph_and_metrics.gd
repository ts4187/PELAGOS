extends SceneTree

const PELAGOS_CAMERA_SCRIPT := preload("res://scripts/core/pelagos_camera.gd")
const PELAGOS_LATE_SCRIPT := preload("res://scripts/rooms/pelagos_late_features.gd")
const Z1 := preload("res://tests/verify_phase7_14_zone1_replay.gd")  # 7-14 첫 구역 배치·길 확인 도구
const PLAY_ZOOM := Vector2(1.3, 1.3)  # Phase 7-12 놀이 화면 배율

## Headless verification suite for PELAGOS Phase 5-4:
## 1) measure_jump physics (single jump >= 115px vs 110px step, Buoyancy Leap double jump >= 195px)
## 2) 32-room load + pixel grid (zoom=2.0, Nearest, scale=1.0, 0 legacy props) + open BottomExit / TopExit platforms
## 3) level-design BFS goal_reachable() across all 32 rooms (softlock = 0) + bench pacing check
## 4) pelagos_camera frame-rate independence (30fps vs 144fps < 2px), reset_smoothing, shake_scale=0 guard
## 5) Bosses 4-6 (Aurel -> Seal2/Leap, Nerea -> Seal3/Sonar, Orkanos 3-phase + Coralia assist + Truth Mural + 3 Endings)
## 6) Weapons 4 & 5 (axe, hammer), thermal vents, NPCs (cornel, serena, bron), Final Seal Door, MapOverlay 32 rooms, Save/Load

const ALL_32_ROOMS := [
	"z00_01", "z00_02",
	"z01_01", "z01_02", "z01_03", "z01_04", "z01_05", "z01_06",
	"z04_01", "z04_02", "z04_03", "z04_04",
	"z05_01", "z05_02", "z05_03", "z05_04",
	"z08_01", "z08_02", "z08_03", "z08_04",
	"z11_01", "z11_02", "z11_03", "z11_04",
	"z09_01", "z09_02", "z09_03", "z09_04",
	"z13_01", "z13_02", "z13_03", "z13_04",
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
	print("=== PELAGOS Phase 5-4 Level Graph, Camera & Late-Game Verification ===")
	await process_frame

	_test_lore_and_archive()
	_test_pelagos_camera_metrics()
	var graph: Dictionary = await _test_all_32_rooms_and_build_graph()
	_test_level_graph_bfs_and_pacing(graph)
	await _test_jump_metrics_thermal_and_weapons()
	await _test_bosses_4_to_6_sonar_and_endings()
	_test_map_overlay_32_and_save_load()

	print("=== Phase 5-4 Verify Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_lore_and_archive() -> void:
	var gs := root.get_node_or_null("GameState")
	_check(gs != null, "GameState autoload loaded")
	if gs == null:
		return
	for zk in ["z08", "z11", "z09", "z13"]:
		var zinfo: Dictionary = gs.call("get_pelagos_zone_by_id", zk)
		_check(not zinfo.is_empty() and str(zinfo.get("name", "")) != "", "pelagos_lore_ko.json has zone %s" % zk)
	for tid in ["8", "11", "9", "13"]:
		var tinfo: Dictionary = gs.call("get_pelagos_tablet", tid)
		_check(not tinfo.is_empty(), "pelagos_lore_ko.json has tablet #%s" % tid)
	for nid in ["cornel", "serena", "bron"]:
		var ninfo: Dictionary = gs.call("get_pelagos_npc", nid)
		_check(not ninfo.is_empty(), "pelagos_lore_ko.json has NPC %s" % nid)
	for bk in ["aurel", "nerea", "orkanos"]:
		var binfo: Dictionary = gs.call("get_pelagos_boss_lore", bk)
		_check(not binfo.is_empty(), "pelagos_lore_ko.json has boss %s" % bk)
	for ek in ["ending_a_lighthouse", "ending_b_liberation", "ending_c_dawn_song"]:
		var einfo: Dictionary = gs.call("get_pelagos_ending", ek)
		_check(not einfo.is_empty(), "pelagos_lore_ko.json has ending %s" % ek)

	var story_text := FileAccess.get_file_as_string("res://data/story/season1_ko.json")
	var parsed: Variant = JSON.parse_string(story_text)
	_check(parsed is Dictionary and ((parsed as Dictionary).get("chapters", []) as Array).size() == 8, "season1_ko.json archive remains intact")


func _test_pelagos_camera_metrics() -> void:
	var gs := root.get_node_or_null("GameState")
	var cam_a: Camera2D = PELAGOS_CAMERA_SCRIPT.new() as Camera2D
	var cam_b: Camera2D = PELAGOS_CAMERA_SCRIPT.new() as Camera2D
	root.add_child(cam_a)
	root.add_child(cam_b)
	cam_a.call("configure_room", 1600, 720, 629)
	cam_b.call("configure_room", 1600, 720, 629)

	cam_a.call("snap_to_target", Vector2(240.0, 540.0), 1.0)
	cam_b.call("snap_to_target", Vector2(240.0, 540.0), 1.0)
	# Phase 7-12: 1280x720 화면에 놀이 화면 1.3x 고정 줌 검증
	_check(cam_a.zoom.is_equal_approx(PLAY_ZOOM), "PelagosCamera keeps exact 1.3x zoom (1280x720 ink-cel view)")

	var move_target := Vector2(680.0, 440.0)
	for _i in range(15):
		cam_a.call("follow_target", move_target, 1.0, 1.0 / 30.0, 280.0)
	for _j in range(72):
		cam_b.call("follow_target", move_target, 1.0, 1.0 / 144.0, 280.0)

	var fps_diff: float = cam_a.global_position.distance_to(cam_b.global_position)
	_check(fps_diff < 2.0, "PelagosCamera 30fps vs 144fps delta over 0.5s is < 2.0px (got %.3fpx)" % fps_diff)

	cam_a.call("snap_to_target", Vector2(1480.0, 540.0), -1.0)
	_check(cam_a.global_position.x <= 1280.0 and cam_a.global_position.y <= 449.0, "PelagosCamera clamps inside room viewport bounds")

	gs.set("shake_scale", 0.0)
	cam_a.call("set_additive_shake", Vector2(12.0, -9.0))
	_check(cam_a.offset == Vector2.ZERO, "PelagosCamera enforces offset == Vector2.ZERO when shake_scale == 0.0")
	gs.set("shake_scale", 1.0)

	cam_a.queue_free()
	cam_b.queue_free()


func _test_all_32_rooms_and_build_graph() -> Dictionary:
	var rm := root.get_node_or_null("RoomManager")
	var gs := root.get_node_or_null("GameState")
	gs.call("start_new_journey", 3)
	var graph: Dictionary = {}

	for rid in ALL_32_ROOMS:
		var path: String = str(rm.call("get_room_scene_path", rid))
		var packed := load(path) as PackedScene
		if packed == null:
			_check(false, "Room %s loads (%s)" % [rid, path])
			continue
		var inst := packed.instantiate()
		root.add_child(inst)
		await process_frame

		var cam := inst.get_node_or_null("Camera2D") as Camera2D
		# Phase 7-12: 1280x720 화면에 놀이 화면 1.3x 줌 검증
		var cam_ok: bool = cam != null and cam.get_script() == PELAGOS_CAMERA_SCRIPT and cam.zoom.is_equal_approx(PLAY_ZOOM)
		var no_legacy := true
		var props_root := inst.get_node_or_null("GothicProps")
		if props_root:
			for c in props_root.get_children():
				if str(c.name) in FORBIDDEN_PROPS:
					no_legacy = false

		var b_target := str(inst.get("bottom_target_room")) if inst.get("bottom_target_room") != null else ""
		var t_target := str(inst.get("top_target_room")) if inst.get("top_target_room") != null else ""
		var l_target := str(inst.get("left_target_room")) if inst.get("left_target_room") != null else ""
		var r_target := str(inst.get("right_target_room")) if inst.get("right_target_room") != null else ""
		var has_door := bool(inst.get("has_final_seal_door")) if inst.get("has_final_seal_door") != null else false

		var vertical_ok := true
		if rid in Z1.ZONE1_ROOMS:
			# 7-14: 첫 구역 8개 방은 노드 이름 대신 실제 구멍과 오르는 길로 확인한다 (나머지 24개 방은 그대로)
			await physics_frame
			var why := ""
			if b_target != "":
				why = Z1.bottom_exit_problem(inst, float(inst.get("room_width")))
			if why == "" and t_target != "":
				why = Z1.top_exit_problem(inst, float(inst.get("room_height")), not rid in Z1.ONE_WAY_DOWN_ROOMS)
			vertical_ok = why == ""
			if why != "":
				printerr("[FAIL] Room %s %s" % [rid, why])
		elif b_target != "":
			var floor_r := inst.get_node_or_null("FloorRight")
			vertical_ok = vertical_ok and (floor_r != null) and (inst.get_node_or_null("BottomExit") != null)
		if t_target != "" and not rid in Z1.ZONE1_ROOMS:
			vertical_ok = vertical_ok and (inst.get_node_or_null("PlatformClimb1") != null) and (inst.get_node_or_null("TopExit") != null)

		_check(cam_ok and no_legacy and vertical_ok, "Room %s valid (1.3x PelagosCamera, 0 legacy props, open vertical shafts)" % rid)

		var edges: Array[Dictionary] = []
		if l_target != "":
			edges.append({"to": l_target, "req": str(inst.get("left_shortcut_id")) if inst.get("left_shortcut_id") != null else ""})
		if r_target != "":
			var req_r := str(inst.get("right_shortcut_id")) if inst.get("right_shortcut_id") != null else ""
			if bool(inst.get("is_boss_room")):
				req_r = "boss:%s" % str(inst.get("boss_id"))
			edges.append({"to": r_target, "req": req_r})
		if t_target != "":
			var req_t := str(inst.get("top_shortcut_id")) if inst.get("top_shortcut_id") != null else ""
			if bool(inst.get("is_boss_room")):
				req_t = "boss:%s" % str(inst.get("boss_id"))
			edges.append({"to": t_target, "req": req_t})
		if b_target != "":
			var req_b := str(inst.get("bottom_shortcut_id")) if inst.get("bottom_shortcut_id") != null else ""
			if bool(inst.get("is_boss_room")):
				req_b = "boss:%s" % str(inst.get("boss_id"))
			edges.append({"to": b_target, "req": req_b})
		if bool(inst.get("has_dash_gate")):
			edges = edges.filter(func(e: Dictionary) -> bool: return str(e["to"]) != "z04_02")
			edges.append({"to": "z04_02", "req": "tide_dash"})
		if has_door:
			edges.append({"to": "z13_01", "req": "3_seals"})

		graph[rid] = {
			"edges": edges,
			"lever": str(inst.get("shortcut_lever_id")) if inst.get("shortcut_lever_id") != null else "",
			"boss": str(inst.get("boss_id")) if bool(inst.get("is_boss_room")) else "",
			"bench": inst.get_node_or_null("BenchArea") != null,
			"truth": bool(inst.get("has_truth_mural")) if inst.get("has_truth_mural") != null else false,
			"altar": bool(inst.get("has_ending_altar")) if inst.get("has_ending_altar") != null else false,
		}

		inst.queue_free()
		await process_frame

	_check(graph.size() == 32, "Loaded all 32 PELAGOS rooms into live graph")
	return graph


func _test_level_graph_bfs_and_pacing(graph: Dictionary) -> void:
	# Multi-pass progression BFS simulating unlocked abilities, bosses, seals & shortcut levers
	var visited_rooms: Dictionary = {}
	var unlocked_tokens: Dictionary = {}
	var progress := true
	while progress:
		progress = false
		var queue: Array[String] = ["z00_01"]
		var local_vis: Dictionary = {"z00_01": true}
		while not queue.is_empty():
			var cur: String = str(queue.pop_front())
			var node: Dictionary = graph.get(cur, {})
			var lever := str(node.get("lever", ""))
			if lever != "" and not unlocked_tokens.has(lever):
				unlocked_tokens[lever] = true
				progress = true
			var b := str(node.get("boss", ""))
			if b != "" and not unlocked_tokens.has("boss:%s" % b):
				unlocked_tokens["boss:%s" % b] = true
				if b == "z01_nautilarch":
					unlocked_tokens["tide_dash"] = true
				elif b == "z05_pelagia":
					unlocked_tokens["seal_1"] = true
				elif b == "z08_aurel":
					unlocked_tokens["seal_2"] = true
				elif b == "z09_nerea":
					unlocked_tokens["seal_3"] = true
				if unlocked_tokens.has("seal_1") and unlocked_tokens.has("seal_2") and unlocked_tokens.has("seal_3"):
					unlocked_tokens["3_seals"] = true
				progress = true
			for e_var in node.get("edges", []):
				var e: Dictionary = e_var
				var nxt: String = str(e["to"])
				var req: String = str(e["req"])
				if req != "" and not unlocked_tokens.has(req):
					continue
				if not local_vis.has(nxt):
					local_vis[nxt] = true
					queue.append(nxt)
		visited_rooms = local_vis

	_check(visited_rooms.size() == 32, "level-design BFS goal_reachable(): 32/32 rooms reachable with 0 softlocks (reached %d)" % visited_rooms.size())
	_check(visited_rooms.has("z09_03") and visited_rooms.has("z11_03") and visited_rooms.has("z11_04") and visited_rooms.has("z13_04"), "BFS reaches Truth Mural (z09_03), Axe/Hammer (z11_03/04), and Final Altar (z13_04)")

	# Return-path check from all deep seal bosses & forge back to Hub (z01_02)
	for deep_start in ["z05_04", "z08_04", "z11_04", "z09_04"]:
		var rqueue: Array[String] = [deep_start]
		var rvis: Dictionary = {deep_start: true}
		var reached_hub := false
		while not rqueue.is_empty():
			var c: String = str(rqueue.pop_front())
			if c == "z01_02":
				reached_hub = true
				break
			var c_node: Dictionary = graph[c]
			for e_var in c_node["edges"]:
				var e: Dictionary = e_var
				var nxt: String = str(e["to"])
				if not rvis.has(nxt):
					rvis[nxt] = true
					rqueue.append(nxt)
		_check(reached_hub, "Backtracking from %s returns cleanly to Hub z01_02 (0 dead-ends)" % deep_start)

	# Rest-before-climax pacing check for Bosses #1, #2, #3 & Final Boss #6
	for pair in [["z05_04", "z05_02"], ["z08_04", "z08_03"], ["z09_04", "z09_02"], ["z13_04", "z13_03"]]:
		var bench_room := str(pair[1])
		_check(bool(graph.get(bench_room, {}).get("bench", false)), "Pacing check: Bench %s rests player before boss %s" % [bench_room, str(pair[0])])


func _test_jump_metrics_thermal_and_weapons() -> void:
	var gs := root.get_node_or_null("GameState")
	var rm := root.get_node_or_null("RoomManager")
	gs.call("start_new_journey", 3)

	# 1) Measure single jump & Buoyancy Leap in Z08Room01Nave
	var r81 := (load(str(rm.call("get_room_scene_path", "z08_01"))) as PackedScene).instantiate()
	root.add_child(r81)
	await process_frame
	var player := r81.get_node_or_null("Player") as CharacterBody2D
	for _s in range(10):
		await physics_frame
	var floor_y := player.global_position.y
	player.velocity.y = float(player.get("JUMP_VELOCITY"))
	var min_y_single := floor_y
	for _i in range(28):
		await physics_frame
		min_y_single = minf(min_y_single, player.global_position.y)
	var single_h := floor_y - min_y_single
	_check(single_h >= 115.0, "measure_jump: single jump height >= 115px exceeds 110px step spacing (got %.1fpx)" % single_h)

	gs.call("unlock_buoyancy_leap")
	var leaped := bool(player.call("try_air_leap"))
	var min_y_double := min_y_single
	for _i in range(28):
		await physics_frame
		min_y_double = minf(min_y_double, player.global_position.y)
	var double_h := floor_y - min_y_double
	_check(leaped and double_h >= 195.0, "measure_jump: Buoyancy Leap double jump height >= 195px (got %.1fpx)" % double_h)
	r81.queue_free()
	await process_frame

	# 2) Thermal vent + Weapon 4 (Axe) in Z11Room03Vault + Weapon 5 (Hammer) in Z11Room04Hammer
	var r113 := (load(str(rm.call("get_room_scene_path", "z11_03"))) as PackedScene).instantiate()
	root.add_child(r113)
	await process_frame
	var p113 := r113.get_node_or_null("Player") as CharacterBody2D
	p113.global_position = Vector2(740.0, 540.0)
	p113.velocity = Vector2.ZERO
	for _v in range(10):
		await physics_frame
		await process_frame
	_check(p113.velocity.y < -150.0, "Thermal vent updraft lifts player smoothly in z11_03 (vy=%.1f)" % p113.velocity.y)
	var altar_axe := r113.get_node_or_null("WeaponAltar_axe")
	_check(altar_axe != null, "WeaponAltar_axe present in z11_03")
	if altar_axe:
		altar_axe.call("trigger_interact")
	_check("axe" in (gs.get("unlocked_weapons") as Array), "Picking up Axe altar unlocks axe")
	r113.call("activate_shortcut_lever")
	_check(bool(gs.call("is_shortcut_opened", "z11_03_to_hub")), "Shortcut lever z11_03_to_hub opens connection to Hub z01_02")
	r113.queue_free()
	await process_frame

	var r114 := (load(str(rm.call("get_room_scene_path", "z11_04"))) as PackedScene).instantiate()
	root.add_child(r114)
	await process_frame
	var altar_hammer := r114.get_node_or_null("WeaponAltar_hammer")
	_check(altar_hammer != null, "WeaponAltar_hammer present in z11_04")
	if altar_hammer:
		altar_hammer.call("trigger_interact")
	_check("hammer" in (gs.get("unlocked_weapons") as Array), "Picking up Hammer altar unlocks hammer")
	r114.queue_free()
	await process_frame


func _test_bosses_4_to_6_sonar_and_endings() -> void:
	var gs := root.get_node_or_null("GameState")
	var rm := root.get_node_or_null("RoomManager")
	gs.call("start_new_journey", 3)

	# 1) Boss 4: Aurel (z08_04 -> Seal #2 + Buoyancy Leap)
	var r84 := (load(str(rm.call("get_room_scene_path", "z08_04"))) as PackedScene).instantiate()
	root.add_child(r84)
	await process_frame
	var aurel := r84.get_node_or_null("AurelBoss")
	_check(aurel != null and "오렐" in str(aurel.get("boss_name")), "AurelBoss loaded in z08_04 with lore name")
	var seen_pats: Dictionary = {}
	var last_p := -1
	var repeat_ok := true
	for _k in range(8):
		var p := int(aurel.call("pick_next_pattern", -1, 3))
		if p == last_p:
			repeat_ok = false
		last_p = p
		seen_pats[p] = true
	_check(repeat_ok and seen_pats.size() >= 2, "Aurel weighted FSM forbids consecutive repeats & cycles patterns")
	aurel.call("apply_damage", 400.0, true)
	_check(int(aurel.get("phase")) == 2, "Aurel transitions to Phase 2 below 50% HP")
	aurel.call("apply_damage", 500.0, true)
	_check(bool(gs.call("is_seal_unlocked", "seal_2_hymn")) and bool(gs.get("has_buoyancy_leap")), "Defeating Aurel unlocks seal_2_hymn & has_buoyancy_leap")
	r84.queue_free()
	await process_frame

	# 2) Boss 5: Nerea (z09_04 -> Seal #3 + Whale Sonar)
	var r94 := (load(str(rm.call("get_room_scene_path", "z09_04"))) as PackedScene).instantiate()
	root.add_child(r94)
	await process_frame
	var nerea := r94.get_node_or_null("NereaBoss")
	_check(nerea != null and "네레아" in str(nerea.get("boss_name")), "NereaBoss loaded in z09_04")
	nerea.call("apply_damage", 900.0, true)
	_check(bool(gs.call("is_seal_unlocked", "seal_3_dirge")) and bool(gs.get("has_whale_sonar")), "Defeating Nerea unlocks seal_3_dirge & has_whale_sonar")
	r94.queue_free()
	await process_frame

	# 3) Truth Mural + Whale Sonar in z09_03
	var r93 := (load(str(rm.call("get_room_scene_path", "z09_03"))) as PackedScene).instantiate()
	root.add_child(r93)
	await process_frame
	var p93 := r93.get_node_or_null("Player") as CharacterBody2D
	p93.global_position = Vector2(960.0, 540.0)
	_check(not bool(gs.get("truth_awakened")), "truth_awakened starts false before Whale Sonar")
	var pinged := bool(p93.call("cast_whale_sonar"))
	_check(pinged and bool(gs.get("truth_awakened")), "Whale Sonar near Truth Mural awakens truth_awakened == true")
	r93.queue_free()
	await process_frame

	# 4) Unlock Seal #1 and check Final Seal Door in z01_02
	gs.call("unlock_seal", "seal_1_lullaby")
	_check(bool(gs.call("is_final_seal_open")), "GameState.is_final_seal_open() == true once 3 seals unlocked")

	# 5) Boss 6: Orkanos (3-phase + Coralia Assist + 3 Endings in z13_04)
	var r134 := (load(str(rm.call("get_room_scene_path", "z13_04"))) as PackedScene).instantiate()
	root.add_child(r134)
	await process_frame
	var orkanos := r134.get_node_or_null("OrkanosBoss")
	_check(orkanos != null and "오르카노스" in str(orkanos.get("boss_name")), "OrkanosBoss loaded in z13_04")
	orkanos.call("apply_damage", 400.0, true)
	_check(int(orkanos.get("phase")) == 2, "Orkanos enters Phase 2")
	orkanos.call("apply_damage", 380.0, true)
	_check(int(orkanos.get("phase")) == 3 and bool(orkanos.get("coralia_assisted")), "Orkanos enters Phase 3 and triggers Coralia Assist when truth_awakened == true")
	orkanos.call("apply_damage", 400.0, true)
	_check(bool(gs.call("is_boss_defeated", "z13_orkanos")), "Orkanos defeated unlocks Heart Altar")

	var late: Node2D = r134.call("get_late_features") as Node2D
	_check(late != null, "PelagosLateFeatures active on z13_04")
	if late:
		gs.set("truth_awakened", false)
		_check(not bool(late.call("choose_ending", "ending_c_dawn_song")), "True Ending C blocked when truth_awakened == false")
		gs.set("truth_awakened", true)
		_check(bool(late.call("choose_ending", "ending_a_lighthouse")) and str(gs.get("ending_reached")) == "ending_a_lighthouse", "Ending A selectable at Heart Altar")
		_check(bool(late.call("choose_ending", "ending_b_liberation")) and str(gs.get("ending_reached")) == "ending_b_liberation", "Ending B selectable at Heart Altar")
		_check(bool(late.call("choose_ending", "ending_c_dawn_song")) and str(gs.get("ending_reached")) == "ending_c_dawn_song", "True Ending C selectable when truth_awakened == true")
	r134.queue_free()
	await process_frame


func _test_map_overlay_32_and_save_load() -> void:
	var gs := root.get_node_or_null("GameState")
	gs.set("active_slot", 3)
	gs.call("save_game", 3)
	var loaded := bool(gs.call("load_game", 3))
	_check(loaded and bool(gs.get("has_buoyancy_leap")) and bool(gs.get("has_whale_sonar")) and bool(gs.get("truth_awakened")) and str(gs.get("ending_reached")) == "ending_c_dawn_song", "Phase 5-4 flags persist cleanly across save/load")

	var map_scene := load("res://scenes/ui/MapOverlay.tscn") as PackedScene
	var map := map_scene.instantiate()
	root.add_child(map)
	for rid in ALL_32_ROOMS:
		gs.call("mark_room_visited", rid)
	var rendered: Array = map.call("get_rendered_room_ids")
	_check(rendered.size() == 32, "MapOverlay renders all 32 visited PELAGOS rooms (got %d)" % rendered.size())
	map.queue_free()
