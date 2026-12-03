extends RefCounted
class_name EnemyDeathFx

## Shared normal enemy death sequence for Phase 4-1.5C:
## 35ms hitstop + 0.10s white overglow + 16 luminous shards + ripple ring + 3-5 homing EnergyOrbs.

const ENERGY_ORB_SCENE := preload("res://scenes/vfx/EnergyOrb.tscn")


static func trigger_death_sequence(enemy: Node2D, center_offset: Vector2 = Vector2.ZERO, tint: Color = Color("9EF5F8"), orb_count: int = 4) -> Array[Node2D]:
	var spawned_orbs: Array[Node2D] = []
	if enemy == null:
		return spawned_orbs
	var host := enemy.get_parent()
	if host == null:
		return spawned_orbs

	var origin := enemy.global_position + center_offset
	var player := host.get_node_or_null("Player") as Node2D

	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		var hf := tree.root.get_node_or_null("HitFeel")
		if hf:
			hf.call("trigger_hitstop", 35, 60)
		var am := tree.root.get_node_or_null("AudioManager")
		if am:
			am.call("play_sfx", "enemy_death_purify", 0.05, -2.0)

	# 1. 0.10s White Overglow Flash
	var soft_tex := load("res://assets/vfx/soft_particle.png") as Texture2D
	if soft_tex:
		var glow := Sprite2D.new()
		glow.texture = soft_tex
		var gmat := CanvasItemMaterial.new()
		gmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = gmat
		glow.global_position = origin
		glow.scale = Vector2.ONE * 0.55
		glow.modulate = Color(2.2, 2.2, 2.2, 1.0)
		glow.z_index = 20
		host.add_child(glow)
		var gtw := glow.create_tween()
		gtw.tween_property(glow, "scale", Vector2.ONE * 1.35, 0.10).set_trans(Tween.TRANS_QUAD)
		gtw.parallel().tween_property(glow, "modulate:a", 0.0, 0.10)
		gtw.finished.connect(glow.queue_free)

	# 2. Expanding Ripple Ring
	var ripple_tex := load("res://assets/vfx/ripple_ring.png") as Texture2D
	if ripple_tex:
		var ring := Sprite2D.new()
		ring.texture = ripple_tex
		var rmat := CanvasItemMaterial.new()
		rmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		ring.material = rmat
		ring.global_position = origin
		ring.scale = Vector2.ONE * 0.22
		ring.modulate = Color(tint.r * 1.2, tint.g * 1.2, tint.b * 1.2, 0.9)
		ring.z_index = 19
		host.add_child(ring)
		var rtw := ring.create_tween()
		rtw.tween_property(ring, "scale", Vector2.ONE * 1.05, 0.26).set_trans(Tween.TRANS_CUBIC)
		rtw.parallel().tween_property(ring, "modulate:a", 0.0, 0.26)
		rtw.finished.connect(ring.queue_free)

	# 3. 16 Luminous Light Shards (GL Compatibility-safe CPUParticles2D)
	var burst := CPUParticles2D.new()
	burst.global_position = origin
	burst.z_index = 20
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 16
	burst.lifetime = 0.34
	burst.spread = 180.0
	burst.initial_velocity_min = 85.0
	burst.initial_velocity_max = 225.0
	burst.gravity = Vector2(0.0, 110.0)
	burst.scale_amount_min = 0.10
	burst.scale_amount_max = 0.22
	burst.color = tint
	if soft_tex:
		burst.texture = soft_tex
	var bmat := CanvasItemMaterial.new()
	bmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	burst.material = bmat
	burst.emitting = true
	host.add_child(burst)
	burst.finished.connect(burst.queue_free)

	# 4. Spawn 3-5 Homing EnergyOrbs
	var count := clampi(orb_count, 3, 5)
	for i in range(count):
		var orb := ENERGY_ORB_SCENE.instantiate() as Node2D
		if orb == null:
			continue
		host.add_child(orb)
		var ang := (TAU / float(count)) * float(i) + randf_range(-0.35, 0.35)
		orb.call("setup", origin, player, ang, tint)
		spawned_orbs.append(orb)

	return spawned_orbs
