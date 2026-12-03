extends RefCounted
class_name GothicEnemyVisual

## Shared helper for Gothic Pixel enemy sprites (Nearest filter),
## 3-beat telegraph cross-glint ('팅!' + enemy_telegraph_flash SFX), and stun/shatter visuals.


static func attach_sprite(host: Node2D, sheet_path: String, frame_size: int, offset: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = "GothicSprite"
	spr.texture = load(sheet_path) as Texture2D
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, frame_size, frame_size)
	spr.position = offset
	spr.z_index = 4
	host.add_child(spr)
	return spr


static func update_sprite(spr: Sprite2D, frame_size: int, row: int, col: int, flip_h: bool, is_hit: bool, is_stunned: bool, is_dead: bool) -> void:
	if spr == null:
		return
	spr.visible = not is_dead
	spr.flip_h = flip_h
	spr.region_rect = Rect2((col % 4) * frame_size, clampi(row, 0, 5) * frame_size, frame_size, frame_size)
	if is_hit:
		spr.modulate = Color(2.2, 2.2, 2.2, 1.0)
	elif is_stunned:
		spr.modulate = Color(0.85, 0.78, 0.55, 0.92)
	else:
		spr.modulate = Color.WHITE


static func draw_cross_glint(canvas: Node2D, pos: Vector2, progress: float, col: Color = Color(1.0, 0.92, 0.72, 0.98)) -> void:
	# 3-beat telegraph beat 2: sharp cross-star glint ('팅!')
	var size := lerpf(6.0, 22.0, sin(clampf(progress, 0.0, 1.0) * PI))
	canvas.draw_line(pos + Vector2(-size, 0.0), pos + Vector2(size, 0.0), col, 2.2, true)
	canvas.draw_line(pos + Vector2(0.0, -size), pos + Vector2(0.0, size), col, 2.2, true)
	canvas.draw_circle(pos, size * 0.22, Color.WHITE)


static func play_sfx(sfx_id: String, jitter: float = 0.05, vol_db: float = 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		var am := tree.root.get_node_or_null("AudioManager")
		if am:
			am.call("play_sfx", sfx_id, jitter, vol_db)
