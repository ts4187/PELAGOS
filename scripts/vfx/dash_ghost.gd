extends Sprite2D

## Wave Dash translucent cyan silhouette afterimage (0.22s fade-out, auto-freed).

const FADE_DURATION := 0.22

var _age: float = 0.0
var _start_alpha: float = 0.48


func setup(pos: Vector2, tex: Texture2D, flip: bool, tint: Color, target_z: int = 4, src_region: Rect2 = Rect2(), src_scale: Vector2 = Vector2.ONE, src_rot: float = 0.0) -> void:
	global_position = pos
	texture = tex
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if src_region.size.x > 0.0 and src_region.size.y > 0.0:
		region_enabled = true
		region_rect = src_region
	else:
		region_enabled = false
	flip_h = flip
	scale = src_scale
	rotation = src_rot
	z_index = target_z
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_mat
	modulate = Color(tint.r * 1.15, tint.g * 1.15, tint.b * 1.15, _start_alpha)
	_age = 0.0


func _process(delta: float) -> void:
	_age += delta
	var p := clampf(_age / FADE_DURATION, 0.0, 1.0)
	modulate.a = _start_alpha * (1.0 - p)
	if _age >= FADE_DURATION:
		queue_free()
