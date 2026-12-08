extends Node2D
class_name WaterLandSplash

## 4-frame hard-pixel water landing splash VFX (assets/vfx/water_land_splash.png: 192x24, 48x24 x 4).
## Automatically falls back to a crisp 1px-snapped hard-pixel procedural splash if PNG is absent.

const SHEET_PATH := "res://assets/vfx/water_land_splash.png"
const DURATION := 0.22
const FRAME_COUNT := 4

var _age: float = 0.0
var _sprite: Sprite2D = null
var _frame_size: Vector2 = Vector2(48.0, 24.0)
var _use_sheet: bool = false


func setup(world_pos: Vector2, tint: Color = Color("54E8D0")) -> void:
	global_position = Vector2(roundf(world_pos.x), roundf(world_pos.y))
	z_index = 18
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate = Color.WHITE
	_age = 0.0

	if ResourceLoader.exists(SHEET_PATH):
		var tex := load(SHEET_PATH) as Texture2D
		if tex != null and tex.get_width() >= 4:
			_use_sheet = true
			_frame_size = Vector2(float(tex.get_width()) / float(FRAME_COUNT), float(tex.get_height()))
			_sprite = Sprite2D.new()
			_sprite.name = "SplashSprite"
			_sprite.texture = tex
			_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_sprite.region_enabled = true
			_sprite.region_rect = Rect2(Vector2.ZERO, _frame_size)
			_sprite.position = Vector2(0.0, -_frame_size.y * 0.5)
			_sprite.scale = Vector2.ONE
			add_child(_sprite)
			return
	_use_sheet = false
	set_meta("tint", tint)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	var p := clampf(_age / DURATION, 0.0, 1.0)
	var frame_idx := clampi(int(p * float(FRAME_COUNT)), 0, FRAME_COUNT - 1)
	if _use_sheet and _sprite:
		_sprite.region_rect = Rect2(Vector2(float(frame_idx) * _frame_size.x, 0.0), _frame_size)
	else:
		queue_redraw()
	if _age >= DURATION:
		queue_free()


func _draw() -> void:
	if _use_sheet:
		return
	var p := clampf(_age / DURATION, 0.0, 1.0)
	var fi := clampi(int(p * float(FRAME_COUNT)), 0, FRAME_COUNT - 1)
	var ink := Color("040608")
	var cyan: Color = get_meta("tint", Color("54E8D0"))
	var core := Color("F4FCFD")
	var spreads: Array[float] = [6.0, 12.0, 17.0, 21.0]
	var heights: Array[float] = [4.0, 10.0, 7.0, 2.0]
	var spread: float = spreads[fi]
	var height: float = heights[fi]
	var pts: Array[Vector2] = [
		Vector2(-spread, -height),
		Vector2(-spread * 0.5, -height - 3.0),
		Vector2(spread * 0.5, -height - 3.0),
		Vector2(spread, -height),
	]
	for pt in pts:
		var rx := roundf(pt.x)
		var ry := roundf(pt.y)
		draw_rect(Rect2(rx - 2.0, ry - 2.0, 4.0, 4.0), ink)
		draw_rect(Rect2(rx - 1.0, ry - 1.0, 2.0, 2.0), core if fi <= 1 else cyan)
	var bar_w := roundf(spread * 2.0)
	draw_rect(Rect2(-bar_w * 0.5 - 1.0, -2.0, bar_w + 2.0, 3.0), ink)
	draw_rect(Rect2(-bar_w * 0.5, -1.0, bar_w, 1.0), cyan)
