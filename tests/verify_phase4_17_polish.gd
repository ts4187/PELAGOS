extends SceneTree

## Phase 4-1.7 Headless Verification Script:
## - 7 gothic backgrounds & 6 gothic tiles load cleanly
## - WebGL2 safety: zero BackBufferCopy nodes and zero hint_screen_texture in water_reflection.gdshader
## - Dynamic close-up camera: Explore rooms = 2.15x, Boss rooms = 1.85x
## - Ch01Room01Entrance auto-triggers ch01_intro cutscene on fresh journey
## - TitleScreen uses title_gothic_pool.png & removes legacy "Chapter 1 Vertical Slice" text
## - MapOverlay contains zero U+2726 star glyphs
## - MinimalHud controls hint includes Q/E weapon swap & M/Tab map
## - Player 3-layer hand pivots aligned to (0,-8) + MirrorSprite present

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
	_check(gs != null, "GameState autoload loaded")
	if gs == null:
		quit(1)
		return

	# 1. Verify all 7 gothic backgrounds & 6 gothic tiles load
	var bg_files := [
		"title_gothic_pool.png",
		"ch01_far.png", "ch01_mid.png",
		"ch02_far.png", "ch02_mid.png",
		"ch03_far.png", "ch03_mid.png",
	]
	for bf in bg_files:
		var t := load("res://assets/backgrounds/%s" % bf) as Texture2D
		_check(t != null, "Gothic background loads: %s" % bf)

	var tile_files := [
		"floor_ch01.png", "floor_ch02.png", "floor_ch03.png",
		"platform_stone.png", "foreground_arch.png", "memory_relic.png",
	]
	for tf in tile_files:
		var t := load("res://assets/tiles/%s" % tf) as Texture2D
		_check(t != null, "Gothic tile loads: %s" % tf)

	# 2. WebGL2 safety: water_reflection.gdshader must NOT use hint_screen_texture
	var water_src := FileAccess.get_file_as_string("res://scripts/rooms/water_reflection.gdshader")
	_check(water_src != "" and not water_src.contains("hint_screen_texture"), "WebGL2 safety: water_reflection.gdshader does NOT use hint_screen_texture")

	# 3. Explore room (Ch01Room01Entrance): zoom 4.0x, no BackBufferCopy, GothicTiles present, quiet AreaBanner
	gs.call("start_new_journey", 3)
	var ch1_r1_scene := load("res://scenes/rooms/Ch01Room01Entrance.tscn") as PackedScene
	var ch1_r1 := ch1_r1_scene.instantiate()
	root.add_child(ch1_r1)
	await process_frame

	var cam1 := ch1_r1.get_node("Camera2D") as Camera2D
	# Phase 7-1: 2D 잉크·셀 1280x720 네이티브 1.0x 기본 줌 검증
	_check(cam1.zoom == Vector2(1.0, 1.0), "Explore room Camera2D.zoom == Vector2(1.0, 1.0) (actual=%s)" % str(cam1.zoom))
	_check(ch1_r1.get_node_or_null("WaterBackBufferCopy") == null, "WebGL2 safety: zero BackBufferCopy in explore room")
	var tiles1 := ch1_r1.get_node_or_null("GothicTiles")
	_check(tiles1 != null and tiles1.get_node_or_null("GothicStoneFloor") != null and tiles1.get_node_or_null("ForegroundArchLeft") != null, "GothicTiles floor & foreground arches instantiated")
	_check(bool(gs.call("is_cutscene_seen", "ch01_intro")), "Ch01Room01Entrance marks ch01_intro progression without blocking")
	var hud_enter := ch1_r1.get_node_or_null("MinimalHud")
	var p_enter := ch1_r1.get_node("Player") as CharacterBody2D
	_check(hud_enter != null and bool(hud_enter.call("is_zone_banner_visible")) and not bool(p_enter.get("input_locked")), "Ch01Room01Entrance shows Hollow Knight quiet AreaBanner without locking player input")

	# Check Player 3-layer hand pivots + MirrorSprite
	var player := ch1_r1.get_node("Player") as CharacterBody2D
	var cloak_sp := player.get_node_or_null("CloakSprite") as Sprite2D
	var lantern_sp := player.get_node_or_null("LanternSprite") as Sprite2D
	var weapon_sp := player.get_node_or_null("WeaponSprite") as Sprite2D
	var mirror_sp := player.get_node_or_null("MirrorSprite") as Sprite2D
	_check(cloak_sp.position == Vector2(0, -8) and lantern_sp.position == Vector2(0, -8) and weapon_sp.position == Vector2(0, -8), "Player 3-layer hand pivots aligned to (0,-8)")
	_check(mirror_sp != null and mirror_sp.scale.y < 0.0, "Player has inverted water MirrorSprite")

	# Check MinimalHud bottom hint updated with Bench(E/↑) and M/Tab (no Q/E)
	var hud := ch1_r1.get_node_or_null("MinimalHud")
	var hint_lbl := hud.get_node_or_null("Overlay/ControlsHint") as Label if hud else null
	_check(hint_lbl != null and hint_lbl.text.contains("벤치(E/↑)") and not hint_lbl.text.contains("Q/E") and hint_lbl.text.contains("M/Tab"), "MinimalHud controls hint replaces Q/E with 벤치(E/↑) and includes M/Tab")

	ch1_r1.queue_free()
	await process_frame

	# 4. Boss room (Ch01Room05Boss): integer zoom 4.0x, no BackBufferCopy
	var ch1_boss_scene := load("res://scenes/rooms/Ch01Room05Boss.tscn") as PackedScene
	var ch1_boss := ch1_boss_scene.instantiate()
	root.add_child(ch1_boss)
	await process_frame
	var base_boss_zoom: Vector2 = ch1_boss.get("BASE_CAMERA_ZOOM")
	# Phase 7-1: 보스방도 1280x720 네이티브 1.0x 기본 줌 유지
	_check(base_boss_zoom == Vector2(1.0, 1.0), "Boss room BASE_CAMERA_ZOOM == Vector2(1.0, 1.0) (actual=%s)" % str(base_boss_zoom))
	_check(ch1_boss.get_node_or_null("WaterBackBufferCopy") == null, "WebGL2 safety: zero BackBufferCopy in boss room")
	ch1_boss.queue_free()
	await process_frame

	# 5. TitleScreen: GothicTitleBg loaded & legacy "Chapter 1 Vertical Slice" removed
	var title_scene := load("res://scenes/ui/TitleScreen.tscn") as PackedScene
	var title := title_scene.instantiate()
	root.add_child(title)
	await process_frame
	var bg_sp := title.get_node_or_null("GothicTitleBg") as Sprite2D
	var title_hint := title.get_node_or_null("UiLayer/Root/HintLabel") as Label
	_check(bg_sp != null and bg_sp.texture != null, "TitleScreen renders title_gothic_pool.png GothicTitleBg")
	_check(title_hint != null and not title_hint.text.contains("Vertical Slice"), "TitleScreen removed legacy 'Chapter 1 Vertical Slice' text")
	title.queue_free()
	await process_frame

	# 6. MapOverlay: zero unsupported U+2726 star glyphs in scene or script
	var map_tscn := FileAccess.get_file_as_string("res://scenes/ui/MapOverlay.tscn")
	var map_gd := FileAccess.get_file_as_string("res://scripts/ui/map_overlay.gd")
	var star_char := String.chr(0x2726)
	_check(not map_tscn.contains(star_char) and not map_gd.contains(star_char), "MapOverlay contains zero unsupported U+2726 star glyphs")

	gs.call("delete_slot", 3)

	if _failed > 0:
		print("=== PHASE 4-1.7 POLISH VERIFICATION FAILED (%d failures) ===" % _failed)
		quit(1)
	else:
		print("=== PHASE 4-1.7 POLISH VERIFICATION PASSED ===")
		quit(0)
