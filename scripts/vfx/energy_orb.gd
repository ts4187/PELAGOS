extends Node2D

## Luminous energy orb dropped by defeated enemies.
## Phase 1 (0.18s): Radial pop-out from death origin.
## Phase 2 (0.35s): Quadratic Bezier homing into player chest core + arrival flash -> queue_free().

const POP_DURATION := 0.18
const HOMING_DURATION := 0.35

var _origin: Vector2 = Vector2.ZERO
var _pop_pos: Vector2 = Vector2.ZERO
var _ctrl_pos: Vector2 = Vector2.ZERO
var _target: Node2D = null
var _fallback_target: Vector2 = Vector2.ZERO
var _tint: Color = Color("9EF5F8")
var _age: float = 0.0
var _arrived: bool = false

@onready var orb_sprite: Sprite2D = $OrbSprite


func setup(origin_pos: Vector2, target_node: Node2D, angle_rad: float, tint_color: Color = Color("9EF5F8")) -> void:
	_origin = origin_pos
	global_position = origin_pos
	_target = target_node
	_fallback_target = target_node.global_position + Vector2(0.0, 2.0) if is_instance_valid(target_node) else origin_pos + Vector2(0.0, -40.0)
	_tint = tint_color
	_age = 0.0
	_arrived = false

	var pop_dist := randf_range(38.0, 72.0)
	_pop_pos = _origin + Vector2.from_angle(angle_rad) * pop_dist
	var perp := Vector2.from_angle(angle_rad + (PI * 0.5 if randf() > 0.5 else -PI * 0.5))
	_ctrl_pos = (_pop_pos + _fallback_target) * 0.5 + perp * randf_range(40.0, 95.0)

	var soft_tex := load("res://assets/vfx/soft_particle.png") as Texture2D
	if orb_sprite:
		if soft_tex:
			orb_sprite.texture = soft_tex
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		orb_sprite.material = mat
		orb_sprite.modulate = Color(_tint.r * 1.25, _tint.g * 1.25, _tint.b * 1.25, 0.95)
		orb_sprite.scale = Vector2.ONE * 0.24


func _process(delta: float) -> void:
	if _arrived:
		return
	_age += delta
	if _age <= POP_DURATION:
		var t := clampf(_age / POP_DURATION, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 2.0)
		global_position = _origin.lerp(_pop_pos, ease_t)
	else:
		var t := clampf((_age - POP_DURATION) / HOMING_DURATION, 0.0, 1.0)
		var dest := (_target.global_position + Vector2(0.0, 2.0)) if is_instance_valid(_target) else _fallback_target
		var omt := 1.0 - t
		global_position = (omt * omt) * _pop_pos + (2.0 * omt * t) * _ctrl_pos + (t * t) * dest
		if orb_sprite:
			orb_sprite.scale = Vector2.ONE * lerpf(0.24, 0.14, t)
		if t >= 1.0:
			_on_arrive(dest)
	queue_redraw()


func _on_arrive(dest: Vector2) -> void:
	_arrived = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", "energy_orb_absorb", 0.08, -6.0)
	var host := get_parent()
	if host:
		var flash := Sprite2D.new()
		var tex := load("res://assets/vfx/impact_spark.png") as Texture2D
		if tex:
			flash.texture = tex
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		flash.material = mat
		flash.global_position = dest
		flash.scale = Vector2.ONE * 0.22
		flash.modulate = Color(_tint.r * 1.3, _tint.g * 1.3, _tint.b * 1.3, 0.9)
		flash.z_index = 22
		host.add_child(flash)
		var tw := flash.create_tween()
		tw.tween_property(flash, "scale", Vector2.ONE * 0.65, 0.14).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.14)
		tw.finished.connect(flash.queue_free)
	queue_free()


func _draw() -> void:
	if _arrived:
		return
	draw_circle(Vector2.ZERO, 4.2, Color(_tint.r, _tint.g, _tint.b, 0.85))
	draw_circle(Vector2.ZERO, 2.1, Color.WHITE)
