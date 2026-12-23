extends SceneTree

## Phase 4-1.7 폴리싱 헤드리스 검증 (7-6 본편 기준):
## - 현행 2D 잉크셀 배경/타이틀 & 현존 타일 로드 확인
## - WebGL2 안전성: BackBufferCopy 0건, water_reflection.gdshader 내 hint_screen_texture 0건
## - 본편 탐험방(Z01Room01Plaza) 및 보스방(Z01Room05Boss) zoom=1.3, AreaBanner 비차단
## - TitleScreen 2D 잉크셀 title_pelagos_bg.png 사용
## - MapOverlay U+2726 미지원 글리프 0건
## - MinimalHud 하단 힌트 벤치(E/↑) 및 M/Tab 표시
## - Player 2D 잉크셀 AnimatedSprite2D (0,-62) 및 숨긴 MirrorSprite 확인

const Z1 := preload("res://tests/verify_phase7_14_zone1_replay.gd")  # 7-14 첫 구역 배치·길 확인 도구
const PLAY_ZOOM := Vector2(1.3, 1.3)  # Phase 7-12 놀이 화면 배율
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

	# 1. 현행 2D 잉크셀 배경/타이틀(z00, z01) + 아직 도트 구역인 z04 배경 및 공용 타일 로드 검증 (시즌1/예비본 제거)
	var ink_bg_files := [
		"res://assets/inkcel/ui/title_pelagos_bg.png",
		"res://assets/inkcel/backgrounds/z00_harbor_far.png",
		"res://assets/inkcel/backgrounds/z00_harbor_mid.png",
		"res://assets/inkcel/backgrounds/z01_corridor_far.png",
		"res://assets/inkcel/backgrounds/z01_corridor_mid.png",
	]
	for bf in ink_bg_files:
		var t := load(bf) as Texture2D
		_check(t != null, "2D ink-cel background loads: %s" % bf.get_file())

	# z04/타일은 7-2/맵 2단계 전환 전까지는 도트 에셋이, 전환 후에는 잉크셀이 존재할 수 있음
	var tile_files := [
		"floor_ch01.png", "floor_ch02.png", "floor_ch03.png",
		"platform_stone.png", "foreground_arch.png", "memory_relic.png",
	]
	for tf in tile_files:
		var t := load("res://assets/tiles/%s" % tf) as Texture2D
		_check(t != null, "Shared tile loads: %s" % tf)

	# 2. WebGL2 safety: water_reflection.gdshader must NOT use hint_screen_texture
	var water_src := FileAccess.get_file_as_string("res://scripts/rooms/water_reflection.gdshader")
	_check(water_src != "" and not water_src.contains("hint_screen_texture"), "WebGL2 safety: water_reflection.gdshader does NOT use hint_screen_texture")

	# 3. 본편 탐험방 (Z01Room01Plaza): zoom 1.3x, BackBufferCopy 0건, 타일·발판 배치, 조용한 AreaBanner
	gs.call("start_new_journey", 3)
	var z01_r1_scene := load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene
	var z01_r1 := z01_r1_scene.instantiate()
	root.add_child(z01_r1)
	await process_frame

	var cam1 := z01_r1.get_node("Camera2D") as Camera2D
	_check(cam1.zoom.is_equal_approx(PLAY_ZOOM), "Explore room Camera2D.zoom ~= Vector2(1.3, 1.3) (actual=%s)" % str(cam1.zoom))
	_check(z01_r1.get_node_or_null("WaterBackBufferCopy") == null, "WebGL2 safety: zero BackBufferCopy in explore room")
	# 7-14: GothicTiles 자식 수 대신, 새 지형의 땅·돌마다 보이는 그림이 있는지 본다
	var bare: Array[String] = Z1.undrawn_terrain(z01_r1)
	_check(bare.is_empty(), "Z01Room01Plaza 모든 땅·떠 있는 돌에 보이는 그림이 있음 (그림 없는 것: %s)" % ", ".join(bare))
	var hud_enter := z01_r1.get_node_or_null("MinimalHud")
	var p_enter := z01_r1.get_node("Player") as CharacterBody2D
	_check(hud_enter != null and bool(hud_enter.call("is_zone_banner_visible")) and not bool(p_enter.get("input_locked")), "Z01Room01Plaza shows Hollow Knight quiet AreaBanner without locking player input")

	# 주인공 2D 잉크셀 AnimatedSprite2D 및 숨긴 구 피벗 노드 확인
	var player := z01_r1.get_node("Player") as CharacterBody2D
	var anim_sp := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var cloak_sp := player.get_node_or_null("CloakSprite") as Sprite2D
	var mirror_sp := player.get_node_or_null("MirrorSprite") as Sprite2D
	_check(anim_sp != null and anim_sp.visible and anim_sp.position == Vector2(0, -62), "Player ink-cel AnimatedSprite2D active at (0,-62)")
	_check(cloak_sp != null and mirror_sp != null and not mirror_sp.visible and mirror_sp.scale.y < 0.0, "Player preserves hidden legacy MirrorSprite (scale.y < 0)")

	# MinimalHud 하단 힌트 확인
	var hud := z01_r1.get_node_or_null("MinimalHud")
	var hint_lbl := hud.get_node_or_null("Overlay/ControlsHint") as Label if hud else null
	_check(hint_lbl != null and hint_lbl.text.contains("벤치(E/↑)") and not hint_lbl.text.contains("Q/E") and hint_lbl.text.contains("M/Tab"), "MinimalHud controls hint replaces Q/E with 벤치(E/↑) and includes M/Tab")

	z01_r1.queue_free()
	await process_frame

	# 4. 본편 보스방 (Z01Room05Boss): zoom 1.3x, BackBufferCopy 0건
	var z01_boss_scene := load("res://scenes/rooms/pelagos/Z01Room05Boss.tscn") as PackedScene
	var z01_boss := z01_boss_scene.instantiate()
	root.add_child(z01_boss)
	await process_frame
	var base_boss_zoom: Vector2 = z01_boss.get("BASE_CAMERA_ZOOM")
	_check(base_boss_zoom.is_equal_approx(PLAY_ZOOM), "Boss room BASE_CAMERA_ZOOM ~= Vector2(1.3, 1.3) (actual=%s)" % str(base_boss_zoom))
	_check(z01_boss.get_node_or_null("WaterBackBufferCopy") == null, "WebGL2 safety: zero BackBufferCopy in boss room")
	z01_boss.queue_free()
	await process_frame

	# 5. TitleScreen: 2D ink-cel title_pelagos_bg.png & legacy "Chapter 1 Vertical Slice" removed
	var title_scene := load("res://scenes/ui/TitleScreen.tscn") as PackedScene
	var title := title_scene.instantiate()
	root.add_child(title)
	await process_frame
	var bg_sp := title.get_node_or_null("GothicTitleBg") as Sprite2D
	var title_hint := title.get_node_or_null("UiLayer/Root/HintLabel") as Label
	_check(bg_sp != null and bg_sp.texture != null and bg_sp.texture.resource_path.ends_with("title_pelagos_bg.png"), "TitleScreen renders 2D ink-cel title_pelagos_bg.png GothicTitleBg")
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
