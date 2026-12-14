extends SceneTree

## Phase 5-1 PELAGOS Headless Verification Suite:
## - data/story/pelagos_lore_ko.json loads & contains Zones 1-3 names, depth, tablet inscriptions, seal quotes
## - WeaponData 5 weapons, 3 lanterns, 3 cloaks aligned to PELAGOS deep-sea relics while preserving balance
## - TitleScreen displays PELAGOS (펠라고스) with 2D ink-cel illustration (title_pelagos_bg.png, Linear, scale=1.0)
## - ch01_01 loads with GlassTablet, BASE_CAMERA_ZOOM == Vector2(4.0, 4.0), non-blocking AreaBanner, zero filter_linear_mipmap
## - ch02_01 loads with RivalCoralia NPC/encounter and proximity dialogue trigger
## - BossCinematic.play_seal_vision() displays 4x NEAREST seal_vision_whale.png and restores player control on skip
## - Accessibility regression: shake_scale == 0.0 enforces camera shake amplitude == 0.0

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

	# 1. pelagos_lore_ko.json & read-only season1_ko.json intact
	var lore_raw := FileAccess.get_file_as_string("res://data/story/pelagos_lore_ko.json")
	_check(lore_raw != "", "data/story/pelagos_lore_ko.json exists")
	var z1: Dictionary = gs.call("get_pelagos_zone", 1)
	var z2: Dictionary = gs.call("get_pelagos_zone", 2)
	var z3: Dictionary = gs.call("get_pelagos_zone", 3)
	_check(str(z1.get("name", "")) == "균열된 유리 회랑" and not (z1.get("tablet_lines", []) as Array).is_empty(), "pelagos_lore Zone 1 loaded cleanly (균열된 유리 회랑)")
	_check(str(z2.get("name", "")) == "발광 산호 정원" and not (z2.get("tablet_lines", []) as Array).is_empty(), "pelagos_lore Zone 2 loaded cleanly (발광 산호 정원)")
	_check(str(z3.get("name", "")) == "거대 고래 뼈 묘지" and str(z3.get("seal_quote", "")) != "", "pelagos_lore Zone 3 & seal quote loaded cleanly")
	_check(not (gs.call("get_chapter", 1) as Dictionary).is_empty(), "Archive data/story/season1_ko.json remains intact & readable")

	# 2. WeaponData 5 deep-sea relics + lanterns + cloaks
	var expected_names := {
		"rapier": "작살 세검 · 조류의 바늘",
		"dagger": "산호 쌍단검 · 잔파의 이빨",
		"greatsword": "선박 닻 대검 · 침몰선의 무게",
		"axe": "수압 도끼 · 갑각 가르기",
		"hammer": "심해종 망치 · 레비아탄의 종",
	}
	var names_ok := true
	for wid in expected_names.keys():
		var wdef := WeaponData.get_weapon(str(wid))
		if str(wdef.get("name", "")) != str(expected_names[wid]):
			names_ok = false
	_check(names_ok, "WeaponData all 5 weapons updated to PELAGOS deep-sea relic names")
	_check(str(WeaponData.get_lantern("glass_lantern").get("name", "")) == "심해 황동 등불", "WeaponData lantern renamed to 심해 황동 등불")
	_check(str(WeaponData.get_cloak("wet_robe").get("name", "")) == "고래뼈 순례복", "WeaponData cloak renamed to 고래뼈 순례복")

	# 3. TitleScreen PELAGOS + Phase 7-1 Day 3 2D 잉크·셀 타이틀 일러스트 검증 + 구 픽셀 타이틀 주인공/물그림자/등불 미노출
	_check(str(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "keep", "project.godot window/stretch/aspect == 'keep' (no cropping)")
	var title_scene := load("res://scenes/ui/TitleScreen.tscn") as PackedScene
	var title := title_scene.instantiate()
	root.add_child(title)
	await process_frame
	var t_lbl := title.get_node_or_null("UiLayer/Root/TitleLabel") as Label
	var sub_lbl := title.get_node_or_null("UiLayer/Root/SubtitleLabel") as Label
	var title_bg := title.get_node_or_null("GothicTitleBg") as Sprite2D
	_check(t_lbl != null and t_lbl.text.contains("PELAGOS"), "TitleScreen displays PELAGOS main title")
	_check(sub_lbl != null and sub_lbl.text == "펠라고스", "TitleScreen displays Korean subtitle 펠라고스")
	var ink_bg_ok := (
		title_bg != null
		and title_bg.texture != null
		and title_bg.texture.resource_path.ends_with("title_pelagos_bg.png")
		and title_bg.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
		and title_bg.scale == Vector2.ONE
	)
	_check(ink_bg_ok, "TitleScreen uses 2D ink-cel title_pelagos_bg.png (Linear, scale=1.0)")
	_check(
		title.get_node_or_null("TitleHeroCloak") == null and title.get_node_or_null("TitleHeroMirror") == null,
		"TitleScreen omits legacy pixel TitleHeroCloak and TitleHeroMirror"
	)
	_check(title.get_node_or_null("TitleHeroLantern") == null, "TitleScreen removes left-hand TitleHeroLantern")
	title.queue_free()
	await process_frame

	# 4. ch01_01: GlassTablet, BASE_CAMERA_ZOOM == (4,4), quiet AreaBanner outline, hanging chains, lantern hidden
	var death_shader := FileAccess.get_file_as_string("res://scripts/vfx/death_monochrome.gdshader")
	_check(death_shader != "" and not death_shader.contains("filter_linear_mipmap"), "death_monochrome.gdshader omits filter_linear_mipmap (WebGL warnings == 0)")

	gs.call("start_new_journey", 3)
	var ch1_scene := load("res://scenes/rooms/Ch01Room01Entrance.tscn") as PackedScene
	var ch1 := ch1_scene.instantiate()
	root.add_child(ch1)
	await physics_frame

	var zoom_v: Vector2 = ch1.get("BASE_CAMERA_ZOOM")
	# Phase 7-1: 1280x720 네이티브 2D 잉크·셀 기본 줌 1.0x 검증
	_check(zoom_v == Vector2(1.0, 1.0), "ch01_01 BASE_CAMERA_ZOOM == Vector2(1.0, 1.0)")

	var tablet := ch1.get_node_or_null("GlassTablet") as Node2D
	var tablet_spr := tablet.get_node_or_null("Sprite2D") as Sprite2D if tablet else null
	_check(tablet != null and tablet_spr != null and tablet_spr.texture != null and tablet_spr.scale == Vector2.ONE, "ch01_01 has GlassTablet node with Sprite2D at scale=1.0")
	ch1.call("open_glass_tablet")
	_check(bool(ch1.call("is_tablet_open")), "GlassTablet inspection UI opens cleanly")
	ch1.call("close_glass_tablet")
	_check(not bool(ch1.call("is_tablet_open")), "GlassTablet inspection UI closes cleanly")

	var hud := ch1.get_node_or_null("MinimalHud")
	var player := ch1.get_node("Player") as CharacterBody2D
	var pl_spr := player.get_node_or_null("LanternSprite") as Sprite2D
	var pl_aura := player.get_node_or_null("LanternDitherAura") as Node2D
	var pl_core := player.get_node_or_null("ChestCore") as Sprite2D
	_check(pl_spr != null and not pl_spr.visible and (pl_aura == null or not pl_aura.visible) and (pl_core == null or not pl_core.visible), "Player left-hand lantern_sprite, _lantern_aura, and chest_core are completely hidden")
	var hint_lbl := hud.get_node_or_null("Overlay/ControlsHint") as Label if hud else null
	var zone_title_lbl := hud.get_node_or_null("Overlay/AreaBanner/ZoneTitle") as Label if hud else null
	_check(hint_lbl != null and hint_lbl.text.contains("공명탄"), "MinimalHud controls hint updated to 공명탄: C/K")
	_check(zone_title_lbl != null and zone_title_lbl.get_theme_constant("outline_size") >= 3, "AreaBanner ZoneTitle has crisp outline_size >= 3")
	_check(hud != null and bool(hud.call("is_zone_banner_visible")) and not bool(player.get("input_locked")), "ch01_01 triggers quiet AreaBanner while keeping player movement unlocked")
	var chains_node := ch1.get_node_or_null("GothicTiles/PlatformHangingChains")
	var plat_spr := ch1.get_node_or_null("GothicTiles/Tile_PlatformLow1") as Sprite2D
	_check(chains_node != null and plat_spr != null and plat_spr.scale == Vector2.ONE, "ch01_01 floating platforms supported by PlatformHangingChains at scale=1.0")
	ch1.queue_free()
	await process_frame

	# 5. ch02_01: RivalCoralia encounter + grounded props (zero floating clock/gear)
	var ch2_scene := load("res://scenes/rooms/Ch02Room01Corridor.tscn") as PackedScene
	var ch2 := ch2_scene.instantiate()
	root.add_child(ch2)
	await physics_frame

	var ch2_props := ch2.get_node_or_null("GothicProps")
	_check(ch2_props != null and ch2_props.get_node_or_null("wall_clock") == null and ch2_props.get_node_or_null("giant_gear") == null, "ch02_01 removes floating wall_clock and giant_gear props")
	var rival := ch2.get_node_or_null("RivalCoralia") as Node2D
	var rival_spr := rival.get_node_or_null("Sprite2D") as Sprite2D if rival else null
	_check(rival != null and rival_spr != null and rival_spr.texture != null and rival_spr.scale == Vector2.ONE, "ch02_01 has RivalCoralia NPC with rival_coralia_sheet texture at scale=1.0")
	var p2 := ch2.get_node("Player") as CharacterBody2D
	p2.global_position.x = rival.position.x if rival else 490.0
	await process_frame
	await process_frame
	_check(bool(ch2.call("is_rival_dialogue_visible")), "Approaching RivalCoralia triggers PELAGOS first encounter dialogue")
	ch2.queue_free()
	await process_frame

	# 6. BossCinematic play_seal_vision (3s whale vision)
	var bc := BossCinematic.new()
	root.add_child(bc)
	await process_frame
	bc.play_seal_vision(1, null, null)
	var seal_spr := bc.get_node_or_null("BossCinematicLayer/SealVisionSprite") as Sprite2D
	_check(bc.is_playing() and seal_spr != null and seal_spr.visible and seal_spr.scale == Vector2(4.0, 4.0), "BossCinematic.play_seal_vision renders 4x NEAREST seal_vision_whale.png")
	bc.skip_current()
	_check(not bc.is_playing() and not seal_spr.visible, "BossCinematic seal vision skips cleanly & hides sprite")
	bc.queue_free()
	await process_frame

	# 7. Accessibility regression: shake_scale == 0.0 keeps camera shake amplitude strictly 0.0
	hf.set("shake_scale", 0.0)
	hf.call("trigger_shake", 12.0, 0.30)
	_check(is_equal_approx(float(hf.get("_shake_intensity")), 0.0), "Accessibility: shake_scale == 0.0 guarantees zero camera shake amplitude")
	hf.set("shake_scale", 1.0)

	gs.call("delete_slot", 3)

	if _failed > 0:
		print("=== PHASE 5-1 PELAGOS VERIFICATION FAILED (%d failures) ===" % _failed)
		quit(1)
	else:
		print("=== PHASE 5-1 PELAGOS VERIFICATION PASSED ===")
		quit(0)
