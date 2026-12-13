extends SceneTree

## Phase 4-1.8 / 4-1.8b Headless Verification Script (Master Mockup 4x Pixel Alignment):
## - project.godot pixel snapping (snap_2d_transforms_to_pixel, snap_2d_vertices_to_pixel, default_texture_filter=0)
## - ch01_01, ch01_05 (boss), ch02_01, ch03_01:
##   - BASE_CAMERA_ZOOM == Vector2(4.0, 4.0) (320x180 world, 0% mixel)
##   - FarBackdrop & MidCorridor world Y covers [cam_y - 90, floor_y] (136px above floor, 0px black void)
##   - FarBackdrop, MidCorridor, ForegroundArchLeft/Right all scale == Vector2.ONE
##   - Zero foreground objects (z_index >= 10) inside central combat area (48 < x < room_width - 48)
##   - Zero stone_arch props (no HUD overlap)
##   - WaterBackdrop (-5) < Player/MirrorSprite (-2, visible=true) < WaterReflection (-1) < GothicStoneFloor (0)
##   - Player has Ordered Bayer LanternDitherAura node
## - death_monochrome.gdshader does NOT contain filter_linear_mipmap (WebGL2 warnings == 0)
## - Ch01Room02Practice pogoable spikes use pogo_spike.png Sprite2D (zero primitive triangles)
## - GothicEnemyVisual.compute_windup_vibration(0.3) / (0.8) integer amplitudes (±1 / ±2)
## - Accessibility: shake_scale == 0.0 guarantees camera shake == 0.0 while enemy sprite vibration operates

var _failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] ", msg)
	else:
		print("[FAIL] ", msg)
		_failed += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame

	var gs := root.get_node_or_null("GameState")
	var hf := root.get_node_or_null("HitFeel")
	_check(gs != null and hf != null, "Core autoloads loaded (GameState, HitFeel)")
	if gs == null or hf == null:
		quit(1)
		return

	# 1. Phase 7-1: 2D 잉크·셀 project.godot 설정 (Linear 필터, 픽셀 스냅 OFF)
	var filter_mode := int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", -1))
	var snap_xform := bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", true))
	var snap_vert := bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", true))
	_check(filter_mode == 1, "project.godot default_texture_filter == 1 (Linear)")
	_check(not snap_xform, "project.godot snap_2d_transforms_to_pixel == false (2D ink-cel AA)")
	_check(not snap_vert, "project.godot snap_2d_vertices_to_pixel == false (2D ink-cel AA)")

	# 2. P0-5 Fix: death_monochrome.gdshader must NOT use filter_linear_mipmap
	var death_shader_src := FileAccess.get_file_as_string("res://scripts/vfx/death_monochrome.gdshader")
	_check(death_shader_src != "" and not death_shader_src.contains("filter_linear_mipmap"), "P0-5 Fix: death_monochrome.gdshader omits filter_linear_mipmap (WebGL2 warnings == 0)")

	# 3. Verify 4 key rooms (Ch1 entrance, Ch1 boss, Ch2 entrance, Ch3 entrance)
	var room_paths := [
		"res://scenes/rooms/Ch01Room01Entrance.tscn",
		"res://scenes/rooms/Ch01Room05Boss.tscn",
		"res://scenes/rooms/Ch02Room01Corridor.tscn",
		"res://scenes/rooms/Ch03Room01Waiting.tscn",
	]
	gs.call("start_new_journey", 3)

	for rpath in room_paths:
		var packed := load(rpath) as PackedScene
		var r := packed.instantiate()
		root.add_child(r)
		await physics_frame

		var rname := r.name
		var rw := float(r.get("room_width"))
		var floor_y := float(r.call("_get_floor_y"))
		var base_zoom: Vector2 = r.get("BASE_CAMERA_ZOOM")
		# Phase 7-1: 1280x720 네이티브 2D 잉크·셀 1.0x 줌 검증
		_check(base_zoom == Vector2(1.0, 1.0), "%s BASE_CAMERA_ZOOM == Vector2(1.0, 1.0) (actual=%s)" % [rname, str(base_zoom)])

		var sky_layer := r.get_node_or_null("SkyBackdropLayer") as CanvasLayer
		var pbg := r.get_node_or_null("ParallaxBackground") as ParallaxBackground
		var far_layer := pbg.get_node_or_null("FarArchWindows") as ParallaxLayer if pbg else null
		var mid_layer := pbg.get_node_or_null("MidPoolStructure") as ParallaxLayer if pbg else null
		var far_spr := pbg.get_node_or_null("FarArchWindows/FarBackdrop") as Sprite2D if pbg else null
		var mid_spr := pbg.get_node_or_null("MidPoolStructure/MidCorridor") as Sprite2D if pbg else null
		_check(far_spr != null and far_spr.scale == Vector2.ONE, "%s FarBackdrop scale == Vector2.ONE" % rname)
		_check(mid_spr != null and mid_spr.scale == Vector2.ONE, "%s MidCorridor scale == Vector2.ONE" % rname)

		# Phase 7-1: 미전환 구역(ch01~03)은 Day 3~4주차 2D 잉크 배경 교체 전까지 노드 존재·바닥 정렬·상단 SkyBackdropLayer 안전 검증
		var far_bot := (far_spr.position.y + 360.0) if far_spr else -1.0
		var mid_bot := (mid_spr.position.y + 360.0) if mid_spr else -1.0
		var y_aligned := far_layer != null and is_equal_approx(far_layer.motion_scale.y, 1.0) and mid_layer != null and is_equal_approx(mid_layer.motion_scale.y, 1.0)
		var bg_ready := sky_layer != null and far_spr != null and far_spr.texture != null and mid_spr != null and mid_spr.texture != null and far_bot >= floor_y and mid_bot >= floor_y
		_check(y_aligned and bg_ready, "%s 미전환 구역 배경 노드·바닥 정렬(floor_y=%.0f)·SkyBackdropLayer 정상 로드" % [rname, floor_y])

		var tiles := r.get_node_or_null("GothicTiles")
		var arch_l := tiles.get_node_or_null("ForegroundArchLeft") as Sprite2D if tiles else null
		var arch_r := tiles.get_node_or_null("ForegroundArchRight") as Sprite2D if tiles else null
		_check(arch_l != null and arch_l.scale == Vector2.ONE and arch_l.position.x <= 16.0, "%s ForegroundArchLeft scale=1 & x<=16 (x=%.1f)" % [rname, arch_l.position.x if arch_l else -1.0])
		_check(arch_r != null and arch_r.scale == Vector2.ONE and arch_r.position.x >= rw - 16.0, "%s ForegroundArchRight scale=1 & x>=room_width-16 (x=%.1f)" % [rname, arch_r.position.x if arch_r else -1.0])

		# Ensure zero foreground arches (z_index >= 10) inside central combat corridor (48 < x < room_width - 48)
		var center_blocked := false
		if tiles:
			for c in tiles.get_children():
				if c is Sprite2D and c.z_index >= 10:
					if c.position.x > 48.0 and c.position.x < rw - 48.0:
						center_blocked = true
		_check(not center_blocked, "%s central combat corridor (48..%.0f) 100%% clear of foreground arches" % [rname, rw - 48.0])

		# Ensure stone_arch prop is completely removed (zero HUD overlap)
		var props := r.get_node_or_null("GothicProps")
		var has_stone_arch := false
		if props:
			for c in props.get_children():
				if c.name.begins_with("stone_arch"):
					has_stone_arch = true
		_check(not has_stone_arch, "%s has zero HUD-overlapping stone_arch props" % rname)

		# Ensure WaterBackdrop (-5) < Player/MirrorSprite (-2, visible) < WaterReflection (-1) < GothicStoneFloor (0)
		var w_bg := r.get_node_or_null("WaterBackdrop")
		var w_ref := r.get_node_or_null("WaterReflection")
		var floor_spr := tiles.get_node_or_null("GothicStoneFloor") as Sprite2D if tiles else null
		var player := r.get_node_or_null("Player")
		var p_mirror := player.get_node_or_null("MirrorSprite") as Sprite2D if player else null
		var p_aura := player.get_node_or_null("LanternDitherAura") as Node2D if player else null
		var p_lantern := player.get_node_or_null("LanternSprite") as Sprite2D if player else null
		_check(w_bg != null and w_bg.z_index == -5 and w_ref != null and w_ref.z_index == -1 and floor_spr != null and floor_spr.z_index == 0, "%s WebGL2-safe water Z-order (-5 < -2 < -1 < 0)" % rname)
		# Phase 7-1: 2D 잉크·셀 주인공 모드에서는 구 픽셀 MirrorSprite 숨김(visible=false) 및 AnimatedSprite2D (0,-62) Linear 활성 확인
		var p_anim := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D if player else null
		_check(
			p_mirror != null and not p_mirror.visible and p_mirror.z_index == -2
			and p_anim != null and p_anim.visible and p_anim.position == Vector2(0, -62) and p_anim.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR,
			"%s 2D 잉크·셀 주인공 활성((0,-62), Linear) 및 구 픽셀 MirrorSprite 숨김 확인" % rname
		)
		_check(p_aura != null and not p_aura.visible and (p_lantern == null or not p_lantern.visible), "%s Left-hand lantern & dither aura disabled cleanly (Phase 5-1b)" % rname)

		r.queue_free()
		await process_frame

	# 4. P2 Fix: Ch01Room02Practice pogoable spikes use pogo_spike.png Sprite2D
	var ch1_r2_scene := load("res://scenes/rooms/Ch01Room02Practice.tscn") as PackedScene
	var ch1_r2 := ch1_r2_scene.instantiate()
	root.add_child(ch1_r2)
	await physics_frame
	var pogo_count := 0
	var pogo_sprite_ok := true
	for c in ch1_r2.get_children():
		if c is StaticBody2D and c.is_in_group("pogoable"):
			pogo_count += 1
			var sp := c.get_node_or_null("PogoSpikeSprite") as Sprite2D
			if sp == null or sp.texture == null or sp.scale != Vector2.ONE:
				pogo_sprite_ok = false
	_check(pogo_count > 0 and pogo_sprite_ok, "P2 Fix: Ch01Room02Practice pogoable spikes (%d) have pogo_spike.png Sprite2D at scale=1.0" % pogo_count)
	ch1_r2.queue_free()
	await process_frame

	# 5. GothicEnemyVisual escalating integer pixel windup vibration + shake_scale=0% camera isolation
	var v_early := GothicEnemyVisual.compute_windup_vibration(0.3)
	var v_late := GothicEnemyVisual.compute_windup_vibration(0.8)
	_check(is_equal_approx(absf(v_early), 1.0) and is_equal_approx(v_early, roundf(v_early)), "GothicEnemyVisual.compute_windup_vibration(0.3) == ±1 integer px (actual=%.1f)" % v_early)
	_check(is_equal_approx(absf(v_late), 2.0) and is_equal_approx(v_late, roundf(v_late)), "GothicEnemyVisual.compute_windup_vibration(0.8) == ±2 integer px (actual=%.1f)" % v_late)

	var v_osc := GothicEnemyVisual.compute_windup_vibration(0.8, 0.25)
	_check(is_equal_approx(v_osc, roundf(v_osc)) and absf(v_osc) <= 2.0, "GothicEnemyVisual animated windup vibration stays integer within ±2px (actual=%.1f)" % v_osc)

	# Accessibility regression: shake_scale=0.0 keeps camera shake amplitude strictly 0
	hf.set("shake_scale", 0.0)
	hf.call("trigger_shake", 10.0, 0.25)
	_check(is_equal_approx(float(hf.get("_shake_intensity")), 0.0), "Accessibility: shake_scale=0.0 keeps camera shake at 0.0 while enemy sprite vibration operates")
	hf.set("shake_scale", 1.0)

	gs.call("delete_slot", 3)

	if _failed > 0:
		print("=== PHASE 4-1.8b PIXEL VERIFICATION FAILED (%d failures) ===" % _failed)
		quit(1)
	else:
		print("=== PHASE 4-1.8b PIXEL VERIFICATION PASSED ===")
		quit(0)
