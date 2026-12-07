extends Node2D

## 4-directional luminous slash arc VFX using assets/vfx/slash_arc.png.
## Supports Long Wave (+25% scale) and hit impact spark burst.

const DURATION := 0.14

var _age: float = 0.0
var _base_scale: float = 1.0
var _tint: Color = Color("9EF5F8")

@onready var arc_sprite: Sprite2D = $ArcSprite
@onready var core_sprite: Sprite2D = $CoreSprite


func setup(pos: Vector2, dir: Vector2, reach_mult: float = 1.0, tint_color: Color = Color("9EF5F8"), custom_tex_path: String = "", flip_v: bool = false) -> void:
	global_position = pos
	rotation = dir.angle()
	_base_scale = reach_mult
	_tint = tint_color
	_age = 0.0

	var tex_path := custom_tex_path if custom_tex_path != "" else "res://assets/vfx/slash_arc.png"
	var tex := load(tex_path) as Texture2D
	if tex == null:
		tex = load("res://assets/vfx/slash_arc.png") as Texture2D
	if tex:
		arc_sprite.texture = tex
		core_sprite.texture = tex
		arc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		core_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arc_sprite.flip_v = flip_v
	core_sprite.flip_v = flip_v

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	arc_sprite.material = add_mat
	core_sprite.material = add_mat

	arc_sprite.modulate = Color(_tint.r * 1.15, _tint.g * 1.15, _tint.b * 1.15, 0.95)
	core_sprite.modulate = Color(1.0, 1.0, 1.0, 0.90)
	scale = Vector2.ONE * (0.72 * _base_scale)


func spawn_impact_burst(world_pos: Vector2, tint_color: Color = Color("9EF5F8")) -> void:
	var spark := Sprite2D.new()
	var tex := load("res://assets/vfx/impact_spark.png") as Texture2D
	if tex:
		spark.texture = tex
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
	var p := clampf(_age / DURATION, 0.0, 1.0)
	scale = Vector2.ONE * (lerpf(0.72, 1.05, p) * _base_scale)
	arc_sprite.modulate.a = 1.0 - p
	core_sprite.modulate.a = maxf(0.0, 1.0 - p * 1.35)
	if _age >= DURATION:
		queue_free()
