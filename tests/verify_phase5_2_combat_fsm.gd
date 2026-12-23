extends SceneTree

const Z1 := preload("res://tests/verify_phase7_14_zone1_replay.gd")  # 7-14 첫 구역 배치·보스 확인 도구

## Headless verification suite for Phase 5-2:
## 1) WaveBoss (Nautilarch) 4x4 spritesheet state animation + 0% boss hitstun
## 2) 1-pass WebGL2-safe white_flash.gdshader on all bosses & GothicEnemyVisual enemies
## 3) Boss weighted probability FSM + strict no-consecutive-repeat guard
## 4) Hero 2-hit alternating melee combo & 1% rare whale resonance Idle FSM
## 5) GothicEnemyVisual feet_y automatic water mirror offset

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
	print("=== PELAGOS Phase 5-2 Combat & Animation FSM Headless Verification ===")
	await process_frame

	_test_white_flash_shader_source()
	_test_gothic_enemy_feet_y_mirror()
	await _test_nautilarch_boss_sheet_and_fsm()
	await _test_other_bosses_white_flash()
	await _test_hero_combo_and_idle_fsm()

	print("=== Phase 5-2 Verify Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_white_flash_shader_source() -> void:
	var sh := load("res://scripts/vfx/white_flash.gdshader") as Shader
	_check(sh != null, "white_flash.gdshader loads cleanly")
	if sh:
		var code := sh.code
		_check(code.find("shader_type canvas_item") != -1, "white_flash.gdshader is canvas_item shader")
		_check(code.find("uniform float flash_amount") != -1, "white_flash.gdshader declares flash_amount uniform")
		_check(code.find("hint_screen_texture") == -1 and code.find("SCREEN_TEXTURE") == -1, "white_flash.gdshader uses 0 screen-reading ops (WebGL2 safe)")


func _test_gothic_enemy_feet_y_mirror() -> void:
	var host := Node2D.new()
	root.add_child(host)

	var spr_default := GothicEnemyVisual.attach_sprite(host, "res://assets/sprites/enemies_gothic/pilgrim_sheet.png", 80, Vector2.ZERO)
	var mirror_default := spr_default.get_node_or_null("MirrorSprite") as Sprite2D
	_check(mirror_default != null and is_equal_approx(mirror_default.position.y, 57.6), "GothicEnemyVisual default MirrorSprite.y keeps 80 * 0.72 = 57.6")
	_check(spr_default.material is ShaderMaterial, "GothicEnemyVisual attaches white_flash ShaderMaterial to GothicSprite")

	GothicEnemyVisual.update_sprite(spr_default, 80, 0, 0, false, true, false, false, 0.0)
	var smat := spr_default.material as ShaderMaterial
	_check(smat != null and is_equal_approx(float(smat.get_shader_parameter("flash_amount")), 1.0), "GothicEnemyVisual.update_sprite sets flash_amount=1.0 on hit")
	GothicEnemyVisual.update_sprite(spr_default, 80, 0, 0, false, false, false, false, 0.0)
	_check(smat != null and is_equal_approx(float(smat.get_shader_parameter("flash_amount")), 0.0), "GothicEnemyVisual.update_sprite resets flash_amount=0.0")

	var spr_feet := GothicEnemyVisual.attach_sprite(host, "res://assets/sprites/enemies_gothic/pilgrim_sheet.png", 80, Vector2.ZERO, 60.0)
	var mirror_feet := spr_feet.get_node_or_null("MirrorSprite") as Sprite2D
	_check(mirror_feet != null and is_equal_approx(mirror_feet.position.y, 33.0), "GothicEnemyVisual feet_y=60 auto-computes MirrorSprite.y = (60-40)*1.65 = 33.0")

	host.queue_free()


func _test_nautilarch_boss_sheet_and_fsm() -> void:
	var room_scene := load("res://scenes/rooms/pelagos/Z01Room05Boss.tscn") as PackedScene
	_check(room_scene != null, "Z01Room05Boss.tscn loads")
	if room_scene == null:
		return

	var room := room_scene.instantiate()
	root.add_child(room)
	await process_frame

	var boss := room.get_node_or_null("WaveBoss")
	_check(boss != null, "WaveBoss exists in Z01Room05Boss")
	if boss == null:
		room.queue_free()
		return

	var spr := boss.get_node_or_null("GothicBossSprite") as Sprite2D
	var mirror := spr.get_node_or_null("BossMirrorSprite") as Sprite2D if spr else null
	_check(spr != null and spr.texture != null and spr.texture.resource_path.ends_with("boss_nautilarch_sheet.png"), "WaveBoss binds boss_nautilarch_sheet.png")
	_check(spr != null and spr.region_enabled and spr.region_rect.size == Vector2(256, 256), "WaveBoss uses 256x256 spritesheet regions")
	var filter_ok: bool = spr != null and (spr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST or spr.texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE or spr.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
	_check(spr != null and spr.scale == Vector2.ONE and filter_ok, "WaveBoss maintains scale=(1,1) and valid texture filter")
	_check(mirror != null and mirror.region_enabled and mirror.region_rect.size == Vector2(256, 256), "WaveBoss mirror uses synced 256x256 region")

	# 대기: 물결에 흔들림 ±3px, 2.2초 주기 (Phase 7-6 K6) — 값 그대로
	boss._physics_process(0.1)
	var idle_y := spr.position.y
	boss._physics_process(0.37)
	var idle_row := int(spr.region_rect.position.y)
	_check(spr.position.y >= -13.0 and spr.position.y <= -7.0 and not is_equal_approx(idle_y, spr.position.y), "WaveBoss idle hydro float bob moves smoothly within [-13, -7]")

	# 7-14: 옛 공격 이름("lane")을 억지로 넣지 않고, 예고가 저절로 시작될 때까지 보스 시계를 돌린다
	Z1.skip_boss_intro(room)
	var fired: Array[String] = []
	boss.connect("boss_attack_fired", func(k: String) -> void: fired.append(k))
	var kind: String = Z1.step_to_telegraph(boss)
	boss._physics_process(0.02)
	var tg_row := int(spr.region_rect.position.y)
	_check(kind != "" and tg_row != idle_row, "WaveBoss telegraph (%s) shows a different sheet row from idle (y=%d vs %d)" % [kind, tg_row, idle_row])

	# 예고 중에 맞아도 멈추지 않음(피격 경직 0%) + 0.09초 화이트 플래시
	var tg_before: float = Z1.telegraph_clock(boss)
	boss.apply_damage(10.0, true)
	_check(is_equal_approx(Z1.telegraph_clock(boss), tg_before) and Z1.telegraph_kind(boss) == kind, "WaveBoss retains 0% hitstun on damage during telegraph")
	_check(is_equal_approx(boss._hit_flash_timer, 0.09), "WaveBoss sets 0.09s hit flash on damage")
	boss._physics_process(0.01)
	var bmat := spr.material as ShaderMaterial
	_check(bmat != null and is_equal_approx(float(bmat.get_shader_parameter("flash_amount")), 1.0), "WaveBoss white_flash shader flash_amount=1.0 during 0.09s hit window")
	boss._physics_process(0.09)
	_check(bmat != null and is_equal_approx(float(bmat.get_shader_parameter("flash_amount")), 0.0), "WaveBoss white_flash shader resets flash_amount=0.0 after 0.09s")

	# 맞은 뒤에도 같은 공격이 실제로 나가고, 공격 그림은 예고 그림과 다름
	for _i in range(90):
		if not fired.is_empty():
			break
		boss._physics_process(1.0 / 60.0)
	boss._physics_process(0.02)
	var atk_row := int(spr.region_rect.position.y)
	_check(not fired.is_empty() and fired[0] == kind and atk_row != tg_row and atk_row != idle_row, "WaveBoss attack (%s) fires after the hit and shows its own sheet row (y=%d)" % [str(fired), atk_row])

	# 2페이즈: 체력 675 아래로 내려가면 바뀌고, 대기 그림도 1페이즈와 다름
	for _i in range(60):
		boss._physics_process(1.0 / 60.0)
	boss.apply_damage(676.0, false)
	for _i in range(30):
		boss._physics_process(1.0 / 60.0)
	_check(boss.phase == 2 and int(spr.region_rect.position.y) != idle_row, "WaveBoss Phase 2 idle shows a different sheet row from Phase 1 idle (y=%d)" % int(spr.region_rect.position.y))

	# 같은 공격 연속 금지: 페이즈마다 120번 뽑기. 공격 종류 수(1페이즈 3종·2페이즈 5종)는 verify_phase7_14가 실제 싸움에서 센다
	for ph in [1, 2]:
		boss.phase = ph
		var prev_p := -1
		var repeats := 0
		var seen := {}
		for i in range(120):
			var p: int = int(boss.call("pick_next_pattern"))
			repeats += 1 if p == prev_p else 0
			prev_p = p
			seen[p] = true
		_check(repeats == 0 and seen.size() >= 3, "WaveBoss weighted FSM produces 0 consecutive repeats over 120 Phase %d draws (%d kinds)" % [ph, seen.size()])

	# 같은 주사위 값을 계속 넣어도 연속되지 않음
	var no_repeat_forced := true
	var last_p := -1
	for i in range(25):
		var p: int = int(boss.call("pick_next_pattern", 15))
		if p == last_p:
			no_repeat_forced = false
			break
		last_p = p
	_check(no_repeat_forced, "WaveBoss weighted FSM blocks consecutive repeats even under identical roll=15")

	var bp := root.get_node_or_null("BulletPool")
	if bp:
		bp.call("clear_active")
	room.queue_free()
	await process_frame


func _test_other_bosses_white_flash() -> void:
	for entry in [
		{"scene": "res://scenes/rooms/pelagos/Z05Room04Boss.tscn", "node": "PelagiaBoss"},
		{"scene": "res://scenes/rooms/pelagos/Z08Room04Boss.tscn", "node": "AurelBoss"},
	]:
		var packed := load(str(entry["scene"])) as PackedScene
		if packed == null:
			_check(false, "Load %s" % str(entry["scene"]))
			continue
		var room := packed.instantiate()
		root.add_child(room)
		await process_frame
		var boss := room.get_node_or_null(str(entry["node"]))
		var spr := boss.get_node_or_null("GothicBossSprite") as Sprite2D if boss else null
		var mat := spr.material as ShaderMaterial if spr else null
		_check(mat != null and mat.shader.resource_path.ends_with("white_flash.gdshader"), "%s binds white_flash.gdshader" % str(entry["node"]))
		if boss:
			boss.apply_damage(5.0, false)
			boss._physics_process(0.01)
			_check(mat != null and is_equal_approx(float(mat.get_shader_parameter("flash_amount")), 1.0), "%s sets flash_amount=1.0 on damage" % str(entry["node"]))
		var bp := root.get_node_or_null("BulletPool")
		if bp:
			bp.call("clear_active")
		room.queue_free()
		await process_frame


func _test_hero_combo_and_idle_fsm() -> void:
	var room_scene := load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene
	_check(room_scene != null, "Z01Room01Plaza.tscn loads for Player combo & Idle FSM check")
	if room_scene == null:
		return

	var room := room_scene.instantiate()
	root.add_child(room)
	await process_frame

	var player := room.get_node_or_null("Player")
	_check(player != null, "Player found in Z01Room01Plaza")
	if player == null:
		room.queue_free()
		return

	# 1) 2-Hit Alternating Combo
	player.call("_start_melee", Vector2.RIGHT)
	_check(player.call("get_melee_combo_step") == 0, "Hero Melee Hit 1 sets combo step == 0")
	player.call("_tick_timers", 0.04)
	var slash1 := player._active_slash as Node2D
	var arc1 := slash1.get_node_or_null("ArcSprite") as Sprite2D if slash1 else null
	_check(arc1 != null and not arc1.flip_v, "Hero Melee Hit 1 slash ArcSprite flip_v == false")

	# Hit 2 within 0.75s combo window
	player.call("_start_melee", Vector2.RIGHT)
	_check(player.call("get_melee_combo_step") == 1, "Hero Melee Hit 2 alternates combo step == 1")
	player.call("_tick_timers", 0.04)
	var slash2 := player._active_slash as Node2D
	var arc2 := slash2.get_node_or_null("ArcSprite") as Sprite2D if slash2 else null
	_check(arc2 != null and arc2.flip_v, "Hero Melee Hit 2 slash ArcSprite flip_v == true")

	# Hit 3 alternates back to 0
	player.call("_start_melee", Vector2.RIGHT)
	_check(player.call("get_melee_combo_step") == 0, "Hero Melee Hit 3 alternates back to combo step == 0")

	# Combo window expiry resets to 0 even after step 1
	player.call("_start_melee", Vector2.RIGHT)
	_check(player.call("get_melee_combo_step") == 1, "Hero combo reaches step 1 before window expiry")
	player.call("_tick_timers", 0.85)
	player.call("_start_melee", Vector2.RIGHT)
	_check(player.call("get_melee_combo_step") == 0, "Hero combo resets to step 0 after >0.75s idle")

	# 2) Probabilistic Idle FSM (1..85 breathe, 86..99 adjust/nod, 100 rare resonance)
	var res_breathe: String = str(player.call("trigger_idle_loop_transition", 42))
	_check(res_breathe == "idle_breathe" and player.rare_idle_count == 0, "Idle roll 42 -> idle_breathe (0 rare triggers)")

	var res_adjust: String = str(player.call("trigger_idle_loop_transition", 90))
	_check(res_adjust == "idle_adjust", "Idle roll 90 -> idle_adjust secondary animation")
	var res_revert1: String = str(player.call("trigger_idle_loop_transition", 90))
	_check(res_revert1 == "idle_breathe", "Secondary idle reverts to 1-shot idle_breathe on next cycle")

	var children_before := room.get_child_count()
	var res_rare: String = str(player.call("trigger_idle_loop_transition", 100))
	var children_after := room.get_child_count()
	_check(res_rare == "idle_rare_resonance" and player.rare_idle_count == 1, "Idle roll 100 -> 1% rare whale resonance triggered")
	_check(children_after > children_before, "1% rare idle spawns cyan resonance ripple ring node")
	var res_revert2: String = str(player.call("trigger_idle_loop_transition", 100))
	_check(res_revert2 == "idle_breathe" and player.rare_idle_count == 1, "1% rare idle reverts to idle_breathe after 1 cycle")

	room.queue_free()
	await process_frame
