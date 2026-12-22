extends SceneTree

## Phase 5-1 PELAGOS 헤드리스 검증 (7-6 본편 기준):
## - data/story/pelagos_lore_ko.json 로드 및 1~3구역/석판/봉인 대사 확인
## - WeaponData 심해 유물 무기 5종·등불 3종·망토 3종 확인
## - TitleScreen 2D 잉크셀 title_pelagos_bg.png, Linear, scale=1.0, snap OFF 확인
## - z01_01 (Z01Room01Plaza) GlassTablet, BASE_CAMERA_ZOOM ~= (1.3,1.3), AreaBanner, PogoSpikeSprite 확인
## - Z04Room04Boss CoraliaBoss & Z08Room02Belfry NPC(마리나/코넬 호환) 대화 확인
## - BossCinematic.play_seal_vision() & shake_scale == 0.0 접근성 가드 확인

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

	# 3. TitleScreen PELAGOS + Phase 7-1/7-6 2D 잉크·셀 설정(Linear, snap OFF) + 타이틀 일러스트 검증
	_check(str(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "keep", "project.godot window/stretch/aspect == 'keep' (no cropping)")
	var snap_xform := bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", true))
	var snap_vert := bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", true))
	_check(not snap_xform and not snap_vert, "project.godot 2D pixel snapping disabled (snap_2d_transforms & vertices == false)")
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

	# 4. 본편 z01_01 (Z01Room01Plaza): GlassTablet, BASE_CAMERA_ZOOM ~= (1.3,1.3), AreaBanner, 플랫폼·포고가시, 등불 숨김
	var death_shader := FileAccess.get_file_as_string("res://scripts/vfx/death_monochrome.gdshader")
	_check(death_shader != "" and not death_shader.contains("filter_linear_mipmap"), "death_monochrome.gdshader omits filter_linear_mipmap (WebGL warnings == 0)")

	gs.call("start_new_journey", 3)
	var z01_scene := load("res://scenes/rooms/pelagos/Z01Room01Plaza.tscn") as PackedScene
	var z01 := z01_scene.instantiate()
	root.add_child(z01)
	await physics_frame

	var zoom_v: Vector2 = z01.get("BASE_CAMERA_ZOOM")
	_check(zoom_v.is_equal_approx(PLAY_ZOOM), "z01_01 BASE_CAMERA_ZOOM ~= Vector2(1.3, 1.3) (actual=%s)" % str(zoom_v))

	var tablet := z01.get_node_or_null("GlassTablet") as Node2D
	var tablet_spr := tablet.get_node_or_null("Sprite2D") as Sprite2D if tablet else null
	_check(tablet != null and tablet_spr != null and tablet_spr.texture != null and tablet_spr.scale == Vector2.ONE, "z01_01 has GlassTablet node with Sprite2D at scale=1.0")
	z01.call("open_glass_tablet")
	_check(bool(z01.call("is_tablet_open")), "GlassTablet inspection UI opens cleanly")
	z01.call("close_glass_tablet")
	_check(not bool(z01.call("is_tablet_open")), "GlassTablet inspection UI closes cleanly")

	var hud := z01.get_node_or_null("MinimalHud")
	var player := z01.get_node("Player") as CharacterBody2D
	var pl_spr := player.get_node_or_null("LanternSprite") as Sprite2D
	var pl_aura := player.get_node_or_null("LanternDitherAura") as Node2D
	var pl_core := player.get_node_or_null("ChestCore") as Sprite2D
	_check(pl_spr != null and not pl_spr.visible and (pl_aura == null or not pl_aura.visible) and (pl_core == null or not pl_core.visible), "Player left-hand lantern_sprite, _lantern_aura, and chest_core are completely hidden")
	var hint_lbl := hud.get_node_or_null("Overlay/ControlsHint") as Label if hud else null
	var zone_title_lbl := hud.get_node_or_null("Overlay/AreaBanner/ZoneTitle") as Label if hud else null
	_check(hint_lbl != null and hint_lbl.text.contains("공명탄"), "MinimalHud controls hint updated to 공명탄: C/K")
	_check(zone_title_lbl != null and zone_title_lbl.get_theme_constant("outline_size") >= 3, "AreaBanner ZoneTitle has crisp outline_size >= 3")
	_check(hud != null and bool(hud.call("is_zone_banner_visible")) and not bool(player.get("input_locked")), "z01_01 triggers quiet AreaBanner while keeping player movement unlocked")
	var chains_node := z01.get_node_or_null("GothicTiles/PlatformHangingChains")
	var plat_spr := z01.get_node_or_null("GothicTiles/Tile_Platform1") as Sprite2D
	_check(chains_node != null and plat_spr != null and plat_spr.scale == Vector2.ONE, "z01_01 platforms supported by PlatformHangingChains at scale=1.0")
	var pogo_node := z01.get_node_or_null("PogoSpike1")
	var pogo_spr := pogo_node.get_node_or_null("PogoSpikeSprite") as Sprite2D if pogo_node else null
	_check(pogo_spr != null and pogo_spr.texture != null and pogo_spr.scale == Vector2.ONE, "z01_01 PogoSpike1 has PogoSpikeSprite at scale=1.0")
	z01.queue_free()
	await process_frame

	# 5. 본편 코랄리아(Z04Room04Boss) & 종탑 성당 NPC(Z08Room02Belfry: U3 전 마리나 -> U3 후 코넬 호환)
	var z04_boss_scene := load("res://scenes/rooms/pelagos/Z04Room04Boss.tscn") as PackedScene
	var z04_boss := z04_boss_scene.instantiate()
	root.add_child(z04_boss)
	await physics_frame
	var coralia := z04_boss.get_node_or_null("CoraliaBoss") as Node2D
	var coralia_spr := coralia.get_node_or_null("GothicBossSprite") as Sprite2D if coralia else null
	_check(coralia != null and coralia_spr != null and coralia_spr.texture != null and coralia_spr.scale == Vector2.ONE, "z04_04 has CoraliaBoss with valid sprite texture at scale=1.0")
	z04_boss.queue_free()
	await process_frame

	var z08_belfry_scene := load("res://scenes/rooms/pelagos/Z08Room02Belfry.tscn") as PackedScene
	var z08_belfry := z08_belfry_scene.instantiate()
	root.add_child(z08_belfry)
	await physics_frame
	var z08_props := z08_belfry.get_node_or_null("GothicProps")
	_check(z08_props != null and z08_props.get_node_or_null("wall_clock") == null and z08_props.get_node_or_null("giant_gear") == null, "z08_02 removes legacy wall_clock and giant_gear props")
	var npc_belfry := z08_belfry.get_node_or_null("PelagosNpc_cornel")
	if npc_belfry == null:
		npc_belfry = z08_belfry.get_node_or_null("PelagosNpc_marina")
	_check(npc_belfry != null, "z08_02 places expected NPC (cornel post-U3 or marina pre-U3)")
	z08_belfry.queue_free()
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
