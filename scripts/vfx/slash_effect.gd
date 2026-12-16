extends Node2D

## 주인공 베기 이펙트 (4방향). 2D 잉크·셀 참격 시트 1장(5프레임)을 그대로 틉니다.
## 7-6 K1: 도트 베기 그림(옛 호 그림 · 무기별 도트 베기 · 차지 도트 번짐) 갈래는 지웠습니다. 차지 베기도 같은 시트를 씁니다.
## 공중 베기는 따라갈 대상(주인공)을 정해 두면 오른손 높이에 붙어서 같이 움직입니다.

# Phase 7-1: 2D 잉크·셀 참격 시트 (256x192 5프레임)
const INKCEL_SHEET_PATH := "res://assets/inkcel/player/player_attack_vfx_5f.png"
const INKCEL_FRAMES := 5
const INKCEL_FPS := 18.0
const INKCEL_CELL := Vector2(256.0, 192.0)

var _age: float = 0.0
var _duration: float = float(INKCEL_FRAMES) / INKCEL_FPS
var _base_scale: float = 1.0
var _follow_target: Node2D = null
var _follow_offset: Vector2 = Vector2.ZERO

@onready var arc_sprite: Sprite2D = $ArcSprite
@onready var core_sprite: Sprite2D = $CoreSprite


## _tint_color · _is_charged는 부르는 쪽 모양을 지키려고 남긴 자리입니다. 잉크셀 시트에 색이 다 있어 쓰지 않습니다.
func setup(
	pos: Vector2,
	dir: Vector2,
	reach_mult: float = 1.0,
	_tint_color: Color = Color("9EF5F8"),
	flip_v: bool = false,
	_is_charged: bool = false,
	follow_target: Node2D = null,
	follow_offset: Vector2 = Vector2.ZERO
) -> void:
	global_position = pos
	rotation = dir.angle()
	_base_scale = reach_mult
	_age = 0.0
	_follow_target = follow_target
	_follow_offset = follow_offset
	_setup_inkcel(dir, flip_v)


## 시트 자체에 색·흰 심지·외곽선이 다 있으므로 색을 덧입히거나 빛을 더하지 않고 그대로 보여 줍니다.
func _setup_inkcel(dir: Vector2, flip_v: bool) -> void:
	_duration = float(INKCEL_FRAMES) / INKCEL_FPS
	var is_side := absf(dir.x) >= absf(dir.y)
	# 옆 공격은 돌리지 않고 좌우로만 뒤집습니다. 위는 -90도, 아래는 +90도 돌립니다.
	rotation = 0.0 if is_side else dir.angle()
	scale = Vector2.ONE * _base_scale
	core_sprite.visible = false
	var sheet := load(INKCEL_SHEET_PATH) as Texture2D
	if sheet == null:
		push_error("잉크셀 참격 시트가 없습니다: %s" % INKCEL_SHEET_PATH)
	arc_sprite.texture = sheet
	arc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	arc_sprite.region_enabled = true
	arc_sprite.region_rect = Rect2(Vector2.ZERO, INKCEL_CELL)
	arc_sprite.position = Vector2.ZERO
	arc_sprite.scale = Vector2.ONE
	arc_sprite.material = null
	arc_sprite.modulate = Color.WHITE
	arc_sprite.flip_h = is_side and dir.x < 0.0
	arc_sprite.flip_v = flip_v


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
	var ink_frame := mini(int(_age * INKCEL_FPS), INKCEL_FRAMES - 1)
	arc_sprite.region_rect = Rect2(Vector2(float(ink_frame) * INKCEL_CELL.x, 0.0), INKCEL_CELL)
	if _age >= _duration:
		queue_free()
