extends SceneTree

## Headless verification for Phase 4-1.5A (Protagonist AnimatedSprite2D, Combat VFX, Rich Minimal HUD & Charm Badges).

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

	# 1. 주인공 2D 잉크셀 시트 6장 및 현행 VFX/부적 에셋 로드 검증 (구 도트 player_sheet·slash_arc 제거)
	var inkcel_sheets: Array[String] = [
		"res://assets/inkcel/player/player_idle_4f.png",
		"res://assets/inkcel/player/player_run_6f.png",
		"res://assets/inkcel/player/player_jump_fall_6f.png",
		"res://assets/inkcel/player/player_attack_side_5f.png",
		"res://assets/inkcel/player/player_attack_vfx_5f.png",
		"res://assets/inkcel/player/player_hurt_4f.png",
	]
	for sp in inkcel_sheets:
		var st := load(sp) as Texture2D
		_check(st != null and st.get_width() > 0 and st.get_height() > 0, "2D ink-cel player sheet loads: %s" % sp.get_file())

	# 묶음 V 대상 VFX 4종은 Q4 교체 전까지(또는 잉크셀 경로 전환 후에도) 유효한 텍스처 존재 확인
	var vfx_paths: Array[Array] = [
		["res://assets/inkcel/vfx/impact_spark.png", "res://assets/vfx/impact_spark.png"],
		["res://assets/inkcel/vfx/ripple_ring.png", "res://assets/vfx/ripple_ring.png"],
		["res://assets/inkcel/vfx/glow_cell.png", "res://assets/vfx/soft_particle.png"],
		["res://assets/inkcel/vfx/bullet_comet.png", "res://assets/vfx/bullet_comet.png"],
	]
	for pair in vfx_paths:
		var chosen := str(pair[0]) if ResourceLoader.exists(str(pair[0])) else str(pair[1])
		var t := load(chosen) as Texture2D
		_check(t != null, "VFX texture loads: %s" % chosen.get_file())

	var charm_ids: Array[String] = ["long_wave", "pogo_rhythm", "clear_shot", "echo_shot", "deep_breath", "ripple_shield"]
	for cid in charm_ids:
		var cp := "res://assets/ui/charms/%s.png" % cid
		var ct := load(cp) as Texture2D
		_check(ct != null and ct.get_width() == 128 and ct.get_height() == 128, "Charm badge loads (128x128): %s.png" % cid)

	# 2. Verify Player.tscn visual nodes, hitbox preservation, constants & animation state machine
	var player_scene := load("res://scenes/player/Player.tscn") as PackedScene
	_check(player_scene != null, "Player.tscn loads")
	var host := Node2D.new()
	root.add_child(host)
	var player := player_scene.instantiate() as CharacterBody2D
	host.add_child(player)
	await process_frame

	var col_shape := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	_check(col_shape != null and col_shape.shape is RectangleShape2D, "Player CollisionShape2D exists")
	if col_shape and col_shape.shape is RectangleShape2D:
		var rect_s := col_shape.shape as RectangleShape2D
		_check(rect_s.size == Vector2(22, 42) and col_shape.position == Vector2(0, -3), "Player hitbox preserved (22x42 at (0,-3))")

	_check(is_equal_approx(float(player.get("MOVE_SPEED")), 280.0), "Phase 1 MOVE_SPEED == 280.0 preserved")
	_check(is_equal_approx(float(player.get("JUMP_VELOCITY")), -645.0), "Phase 1 JUMP_VELOCITY == -645.0 preserved")
	_check(is_equal_approx(float(player.get("COYOTE_TIME")), 0.10), "Phase 1 COYOTE_TIME == 0.10 preserved")
	_check(is_equal_approx(float(player.get("JUMP_BUFFER_TIME")), 0.10), "Phase 1 JUMP_BUFFER_TIME == 0.10 preserved")
	_check(is_equal_approx(float(player.get("MELEE_STARTUP_TIME")), 0.03), "Phase 1 MELEE_STARTUP_TIME == 0.03 preserved")
	_check(is_equal_approx(float(player.get("POGO_VELOCITY")), -380.0), "Phase 1 POGO_VELOCITY == -380.0 preserved")

	var anim_sprite := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var mirror_sprite := player.get_node_or_null("MirrorSprite") as Sprite2D
	var chest_core := player.get_node_or_null("ChestCore") as Sprite2D
	var wall_p := player.get_node_or_null("WallSlideParticles") as CPUParticles2D
	var focus_p := player.get_node_or_null("FocusParticles") as CPUParticles2D
	# Phase 7-6: _use_inkcel 예비 분기 제거 대응 — 잉크셀 시트 6장 + AnimatedSprite2D (0,-62) + Linear/Inherit 필터, 구 MirrorSprite 숨김 확인
	var all_inkcel_ready := true
	for sp in inkcel_sheets:
		if not ResourceLoader.exists(sp):
			all_inkcel_ready = false
			break
	var filter_ok: bool = anim_sprite != null and (anim_sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR or anim_sprite.texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE)
	_check(
		all_inkcel_ready and anim_sprite != null and anim_sprite.visible and anim_sprite.position == Vector2(0, -62) and filter_ok,
		"Player has 2D ink-cel AnimatedSprite2D at (0,-62) with Linear/Inherit filter"
	)
	_check(mirror_sprite != null and not mirror_sprite.visible, "Player hides legacy pixel MirrorSprite in 2D ink-cel mode")
	_check(chest_core != null and chest_core.texture != null, "Player has ChestCore Sprite2D with soft_particle texture")
	_check(wall_p != null and focus_p != null, "Player has WallSlideParticles and FocusParticles")

	var required_anims: Array[String] = [
		"idle", "run", "jump_rise", "fall", "land", "dash",
		"melee_side", "melee_up", "melee_down", "wall_slide",
		"focus_heal", "hurt", "shoot", "death"
	]
	var all_anims_ok := anim_sprite != null and anim_sprite.sprite_frames != null
	if all_anims_ok:
		for a_name in required_anims:
			if not anim_sprite.sprite_frames.has_animation(a_name) or anim_sprite.sprite_frames.get_frame_count(a_name) <= 0:
				all_anims_ok = false
				break
	_check(all_anims_ok, "Player SpriteFrames contains all 14 animations with frames")

	# State transitions & flip_h
	player.set("facing", -1)
	player.set("_dash_timer", 0.12)
	player.call("_update_visuals", 0.016)
	_check(str(player.call("get_current_anim_state")) == "dash" and anim_sprite.flip_h, "Dash animation state + flip_h on facing=-1")

	player.set("_dash_timer", 0.0)
	player.set("_melee_active_timer", 0.08)
	player.set("_melee_dir", Vector2.DOWN)
	player.call("_update_visuals", 0.016)
	_check(str(player.call("get_current_anim_state")) == "melee_down", "Melee down animation state resolves")

	player.set("_melee_dir", Vector2.UP)
	player.call("_update_visuals", 0.016)
	_check(str(player.call("get_current_anim_state")) == "melee_up", "Melee up animation state resolves")

	player.set("_melee_active_timer", 0.0)
	player.set("_hurt_anim_timer", 0.2)
	player.call("_update_visuals", 0.016)
	_check(str(player.call("get_current_anim_state")) == "hurt", "Hurt animation state resolves")

	player.set("_hurt_anim_timer", 0.0)
	player.set("is_dead", true)
	player.call("_update_visuals", 0.016)
	_check(str(player.call("get_current_anim_state")) == "death", "Death animation state resolves")

	# 3. Verify SlashEffect, DashGhost, and Echo-boosted BulletPool
	var slash_scene := load("res://scenes/vfx/SlashEffect.tscn") as PackedScene
	_check(slash_scene != null, "SlashEffect.tscn loads")
	if slash_scene:
		var slash := slash_scene.instantiate() as Node2D
		host.add_child(slash)
		slash.call("setup", Vector2(100, 100), Vector2.RIGHT, 1.25, Color("9EF5F8"))
		_check(is_equal_approx(slash.scale.x, 1.25), "SlashEffect applies Long Wave 1.25x ink-cel scale")
		slash.call("spawn_impact_burst", Vector2(120, 100), Color("9EF5F8"))
		slash.queue_free()

	var ghost_scene := load("res://scenes/vfx/DashGhost.tscn") as PackedScene
	_check(ghost_scene != null, "DashGhost.tscn loads")
	if ghost_scene and anim_sprite and anim_sprite.sprite_frames:
		var ghost := ghost_scene.instantiate() as Sprite2D
		host.add_child(ghost)
		var sample_tex := anim_sprite.sprite_frames.get_frame_texture("dash", 0)
		ghost.call("setup", Vector2(50, 50), sample_tex, true, Color("9EF5F8"), 4)
		_check(ghost.texture == sample_tex and ghost.flip_h, "DashGhost setup assigns frame texture and flip_h")
		ghost.queue_free()

	var bp := root.get_node_or_null("BulletPool")
	_check(bp != null, "BulletPool autoload exists")
	if bp:
		var b := bp.call("spawn", Vector2(200, 200), Vector2(660, 0), 15.4, 6.8, Color(0.96, 0.92, 0.65, 1.0), true, 4.0, true) as Area2D
		_check(b != null and bool(b.get("is_echo_boosted")), "BulletPool.spawn preserves pool and activates echo_boosted visual")
		bp.call("release", b)
		_check(not bool(b.get("is_echo_boosted")), "BulletPool.release resets echo_boosted state")

	# 4. Verify MinimalHud (top <= 52px, 5 HP pips, ECG shader, boss bar)
	var hud_scene := load("res://scenes/ui/MinimalHud.tscn") as PackedScene
	_check(hud_scene != null, "MinimalHud.tscn loads")
	if hud_scene:
		var hud := hud_scene.instantiate()
		root.add_child(hud)
		await process_frame
		var top_bottom := float(hud.call("get_top_hud_bottom"))
		_check(top_bottom <= 52.0, "MinimalHud top height <= 52px (actual: %.1f)" % top_bottom)
		_check(int(hud.call("get_hp_pip_count")) == 5, "MinimalHud renders 5 HP droplet pips")
		var ecg_bar := hud.get_node_or_null("Overlay/EcgBar") as ColorRect
		_check(ecg_bar != null and ecg_bar.material is ShaderMaterial and (ecg_bar.material as ShaderMaterial).shader != null, "MinimalHud EcgBar uses ecg_pulse.gdshader")
		hud.call("_on_boss_stats_changed", "테스트 보스", 180.0, 360.0, true)
		hud.call("_on_boss_phase_changed", 2)
		await process_frame
		_check(int(hud.get("_boss_phase")) == 2, "MinimalHud boss bar supports Phase 2 diamond tick & trail")
		hud.queue_free()

	# 5. Verify BenchOverlay loads all 6 charm PNG badges
	var bench_scene := load("res://scenes/ui/BenchOverlay.tscn") as PackedScene
	_check(bench_scene != null, "BenchOverlay.tscn loads")
	if bench_scene:
		var bench := bench_scene.instantiate()
		root.add_child(bench)
		await process_frame
		_check(int(bench.call("get_loaded_charm_badge_count")) == 6, "BenchOverlay loads all 6 charm PNG badges")
		var all_badges := true
		for cid in charm_ids:
			if not bool(bench.call("has_charm_badge", cid)):
				all_badges = false
				break
		_check(all_badges, "BenchOverlay has valid texture for every charm ID")
		bench.queue_free()

	# 6. Verify shake_scale=0% accessibility rule
	var hf := root.get_node_or_null("HitFeel")
	if hf:
		var cam := Camera2D.new()
		host.add_child(cam)
		hf.call("register_camera", cam)
		hf.set("shake_scale", 0.0)
		hf.set("_shake_intensity", 0.0)
		hf.set("_kick_offset", Vector2.ZERO)
		hf.call("trigger_shake", 8.0, 0.25, Vector2(6.0, 6.0))
		await process_frame
		_check(is_equal_approx(float(hf.get("_shake_intensity")), 0.0) and cam.offset == Vector2.ZERO, "Accessibility: shake_scale=0% guarantees zero shake offset")
		hf.set("shake_scale", 1.0)
		hf.call("register_camera", null)

	host.queue_free()
	await process_frame

	if _failures.is_empty():
		print("=== PHASE 4-1.5A VISUALS VERIFICATION PASSED ===")
		quit(0)
	else:
		print("=== PHASE 4-1.5A VISUALS VERIFICATION FAILED (%d) ===" % _failures.size())
		quit(1)
