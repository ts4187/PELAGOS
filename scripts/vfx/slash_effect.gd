extends Node2D

## 4-directional hard-pixel slash arc VFX using assets/vfx/slash_arc.png, weapon slash textures,
## and 4-frame pixel_smear_charge.png for charged strikes.
## Supports follow-target tracking so airborne jump attacks stay locked to Hand_R weapon height.

const DURATION := 0.14
const CHARGE_DURATION := 0.20
const CHARGE_SMEAR_PATH := "res://assets/vfx/pixel_smear_charge.png"

var _age: float = 0.0
var _duration: float = DURATION
var _base_scale: float = 1.0
var _tint: Color = Color("9EF5F8")
var _is_charged: bool = false
var _charge_frames: int = 1
var _charge_frame_size: Vector2 = Vector2.ZERO
var _follow_target: Node2D = null
var _follow_offset: Vector2 = Vector2.ZERO

@onready var arc_sprite: Sprite2D = $ArcSprite
@onready var core_sprite: Sprite2D = $CoreSprite


func setup(
	pos: Vector2,
	dir: Vector2,
	reach_mult: float = 1.0,
	tint_color: Color = Color("9EF5F8"),
	custom_tex_path: String = "",
	flip_v: bool = false,
	is_charged: bool = false,
	follow_target: Node2D = null,
	follow_offset: Vector2 = Vector2.ZERO
) -> void:
	global_position = pos
	rotation = dir.angle()
	_base_scale = reach_mult
	_tint = tint_color
	_age = 0.0
	_is_charged = is_charged
	_duration = CHARGE_DURATION if is_charged else DURATION
	_follow_target = follow_target
	_follow_offset = follow_offset
	_charge_frames = 1
	_charge_frame_size = Vector2.ZERO

	var tex: Texture2D = null
	if is_charged and ResourceLoader.exists(CHARGE_SMEAR_PATH):
		tex = load(CHARGE_SMEAR_PATH) as Texture2D
		if tex:
			var tw := tex.get_width()
			var th := tex.get_height()
			if tw >= th * 2:
				_charge_frames = 4
				_charge_frame_size = Vector2(float(tw) / 4.0, float(th))
	if tex == null:
		var tex_path := custom_tex_path if custom_tex_path != "" else "res://assets/vfx/slash_arc.png"
		if ResourceLoader.exists(tex_path):
			tex = load(tex_path) as Texture2D
		if tex == null:
			tex = load("res://assets/vfx/slash_arc.png") as Texture2D

	if tex:
		arc_sprite.texture = tex
		core_sprite.texture = tex
		arc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		core_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _charge_frames > 1:
			arc_sprite.region_enabled = true
			core_sprite.region_enabled = true
			arc_sprite.region_rect = Rect2(Vector2.ZERO, _charge_frame_size)
			core_sprite.region_rect = Rect2(Vector2.ZERO, _charge_frame_size)
		else:
			arc_sprite.region_enabled = false
			core_sprite.region_enabled = false

	arc_sprite.flip_v = flip_v
	core_sprite.flip_v = flip_v

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	arc_sprite.material = add_mat
	core_sprite.material = add_mat

	if is_charged:
		arc_sprite.modulate = Color(1.0, 0.88, 0.56, 0.98)
		core_sprite.modulate = Color(0.96, 0.99, 1.0, 0.95)
	else:
		arc_sprite.modulate = Color(_tint.r * 1.15, _tint.g * 1.15, _tint.b * 1.15, 0.95)
		core_sprite.modulate = Color(1.0, 1.0, 1.0, 0.90)
	scale = Vector2.ONE * (0.72 * _base_scale)


func spawn_impact_burst(world_pos: Vector2, tint_color: Color = Color("9EF5F8")) -> void:
	var spark := Sprite2D.new()
	var tex := load("res://assets/vfx/impact_spark.png") as Texture2D
	if tex:
		spark.texture = tex
	spark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spark.material = mat
	spark.global_position = world_pos
	spark.rotation = randf_range(0.0, TAU)
	spark.scale = Vector2.ONE * 0.35
	spark.modulate = Color(tint_color.r * 1.3, tint_color.g * 1.3, tint_color.b * 1.3, 1.0)
	spark.z_index = 22
	var parent_node := get_parent()
	if parent_node:
		parent_node.add_child(spark)
		var tw := spark.create_tween()
		tw.tween_property(spark, "scale", Vector2.ONE * 1.15, 0.18).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(spark, "modulate:a", 0.0, 0.18)
		tw.finished.connect(spark.queue_free)


func _process(delta: float) -> void:
	_age += delta
	if is_instance_valid(_follow_target):
		global_position = _follow_target.global_position + _follow_offset
	var p := clampf(_age / maxf(0.01, _duration), 0.0, 1.0)
	if _charge_frames > 1:
		var fi := clampi(int(p * float(_charge_frames)), 0, _charge_frames - 1)
		var reg := Rect2(Vector2(float(fi) * _charge_frame_size.x, 0.0), _charge_frame_size)
		arc_sprite.region_rect = reg
		core_sprite.region_rect = reg
	scale = Vector2.ONE * (lerpf(0.72, 1.05, p) * _base_scale)
	arc_sprite.modulate.a = 1.0 - p
	core_sprite.modulate.a = maxf(0.0, 1.0 - p * 1.35)
	if _age >= _duration:
		queue_free()
