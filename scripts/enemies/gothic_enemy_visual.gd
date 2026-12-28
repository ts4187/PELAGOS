extends RefCounted
class_name GothicEnemyVisual

## Shared helper for Gothic Pixel enemy sprites (Nearest filter, 0% mixel),
## WebGL2-safe inverted water mirror, 4-stage enhanced windup telegraph
## (integer pixel vibration + 4-way cross glint + 4 converging 2x2 charge dots + dotted range line),
## and WaveKnight high-visibility pogo weakness chevron signifier.


const WHITE_FLASH_SHADER := preload("res://scripts/vfx/white_flash.gdshader")


static func compute_mirror_y(frame_size: int, feet_y: float = -1.0) -> float:
	if feet_y >= 0.0:
		return (feet_y - float(frame_size) * 0.5) * 1.65
	return float(frame_size) * 0.72


static func apply_white_flash_shader(spr: Sprite2D) -> ShaderMaterial:
	if spr == null:
		return null
	var mat := spr.material as ShaderMaterial
	if mat == null or mat.shader != WHITE_FLASH_SHADER:
		mat = ShaderMaterial.new()
		mat.shader = WHITE_FLASH_SHADER
		spr.material = mat
	mat.set_shader_parameter("flash_amount", 0.0)
	return mat


static func set_flash_amount(spr: Sprite2D, amount: float) -> void:
	if spr == null:
		return
	var mat := spr.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("flash_amount", clampf(amount, 0.0, 1.0))


static func attach_sprite(host: Node2D, sheet_path: String, frame_size: int, offset: Vector2, feet_y: float = -1.0) -> Sprite2D:
	var tex := load(sheet_path) as Texture2D
	var spr := Sprite2D.new()
	spr.name = "GothicSprite"
	spr.texture = tex
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, frame_size, frame_size)
	spr.position = offset
	spr.z_index = 4
	apply_white_flash_shader(spr)
	host.add_child(spr)

	var mirror := Sprite2D.new()
	mirror.name = "MirrorSprite"
	mirror.texture = tex
	mirror.region_enabled = true
	mirror.region_rect = Rect2(0, 0, frame_size, frame_size)
	mirror.position = Vector2(0.0, compute_mirror_y(frame_size, feet_y))
	mirror.scale = Vector2(1.0, -0.65)
	mirror.modulate = Color(0.62, 0.80, 0.84, 0.34)
	mirror.z_index = -2
	mirror.z_as_relative = false
	spr.add_child(mirror)
	return spr


static func update_sprite(spr: Sprite2D, frame_size: int, row: int, col: int, flip_h: bool, is_hit: bool, is_stunned: bool, is_dead: bool, anim_time: float = 0.0) -> void:
	if spr == null:
		return
	spr.visible = not is_dead
	spr.flip_h = flip_h
	var reg := Rect2((col % 4) * frame_size, clampi(row, 0, 5) * frame_size, frame_size, frame_size)
	spr.region_rect = reg
	set_flash_amount(spr, 1.0 if is_hit else 0.0)
	if is_stunned and not is_hit:
		spr.modulate = Color(0.85, 0.78, 0.55, 0.92)
	else:
		spr.modulate = Color.WHITE
	var mirror := spr.get_node_or_null("MirrorSprite") as Sprite2D
	if mirror:
		mirror.visible = not is_dead
		mirror.flip_h = flip_h
		mirror.region_rect = reg
		mirror.position.x = roundf(sin(anim_time * 4.5) * 1.0)


static func compute_windup_vibration(progress: float, anim_time: float = -1.0) -> float:
	# Escalating integer-pixel vibration on enemy sprite (independent of camera shake_scale!)
	var p := clampf(progress, 0.0, 1.0)
	if anim_time < 0.0:
		return 1.0 if p < 0.65 else 2.0
	if p < 0.65:
		return roundf(sin(anim_time * 32.0) * 1.0)
	return roundf(sin(anim_time * 55.0) * 2.0)


static func apply_windup_vibration(spr: Sprite2D, base_offset: Vector2, progress: float, anim_time: float) -> void:
	if spr == null:
		return
	if progress <= 0.0:
		spr.position = base_offset
	else:
		spr.position = Vector2(base_offset.x + compute_windup_vibration(progress, anim_time), base_offset.y)


static func apply_hit_juice(juice: AnimationJuice, knock_dir_x: float = 1.0) -> void:
	if juice == null:
		return
	var dir_sign := 1.0 if knock_dir_x >= 0.0 else -1.0
	juice.trigger_squash(0.86, 1.16, 16.0)
	juice.trigger_recoil(dir_sign * 3.0, 18.0)


static func apply_juice_to_sprite(spr: Sprite2D, base_offset: Vector2, juice: AnimationJuice, windup_progress: float = 0.0, anim_time: float = 0.0) -> void:
	if spr == null or juice == null:
		return
	var vib_x := compute_windup_vibration(windup_progress, anim_time) if windup_progress > 0.0 else 0.0
	spr.scale = juice.current_scale
	spr.rotation = juice.current_rot
	# 7-6 K6: 잉크셀(Linear 필터)이라 합산한 좌표를 정수로 반올림하지 않습니다. (반올림하면 1px씩 끊겨 보임)
	spr.position = Vector2(base_offset.x + vib_x + juice.get_recoil_px(), base_offset.y + juice.bob_offset_y)
	var mirror := spr.get_node_or_null("MirrorSprite") as Sprite2D
	if mirror:
		mirror.scale = Vector2(juice.current_scale.x, -0.65 * juice.current_scale.y)
		mirror.rotation = -juice.current_rot


static func draw_cross_glint(canvas: Node2D, pos: Vector2, progress: float, col: Color = Color("FFE4A8")) -> void:
	# 4-way crisp pixel cross-star glint (pure white core + warm gold outer, 0% neon)
	var p := clampf(progress, 0.0, 1.0)
	var size := roundf(lerpf(4.0, 16.0, sin(p * PI)))
	var px := roundf(pos.x)
	var py := roundf(pos.y)
	var c := Vector2(px, py)
	canvas.draw_line(c + Vector2(-size, 0.0), c + Vector2(size, 0.0), col, 2.0, false)
	canvas.draw_line(c + Vector2(0.0, -size), c + Vector2(0.0, size), col, 2.0, false)
	var inner := roundf(size * 0.55)
	canvas.draw_line(c + Vector2(-inner, 0.0), c + Vector2(inner, 0.0), Color.WHITE, 1.0, false)
	canvas.draw_line(c + Vector2(0.0, -inner), c + Vector2(0.0, inner), Color.WHITE, 1.0, false)
	canvas.draw_rect(Rect2(px - 1.0, py - 1.0, 2.0, 2.0), Color.WHITE)


static func draw_windup_telegraph(canvas: Node2D, glint_pos: Vector2, aim_dir: Vector2, range_px: float, progress: float, anim_time: float) -> void:
	var p := clampf(progress, 0.0, 1.0)
	var dir := aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2.LEFT

	# Stage 3: 4 converging 2x2 pixel charge particles (radius 18px -> 2px)
	var radius := lerpf(18.0, 2.0, p)
	for i in range(4):
		var ang := float(i) * (PI * 0.5) + anim_time * 3.5
		var pt := glint_pos + Vector2.from_angle(ang) * radius
		var dot_col := Color.WHITE if p >= 0.65 else Color("FFE4A8")
		canvas.draw_rect(Rect2(roundf(pt.x) - 1.0, roundf(pt.y) - 1.0, 2.0, 2.0), dot_col)

	# Stage 4: Dotted pixel range telegraph line + perpendicular end boundary marker
	draw_range_line(canvas, glint_pos, dir, range_px, p)

	# Stage 2: 4-way cross glint when progress > 0.30
	if p > 0.30:
		var gp := (p - 0.30) / 0.70
		draw_cross_glint(canvas, glint_pos, gp, Color("FFE4A8"))


## 공격이 닿는 거리를 보여 주는 점선 + 끝 표시. range_px는 실제 공격 거리와 같은 값을 넘겨야 합니다.
static func draw_range_line(canvas: Node2D, from: Vector2, dir: Vector2, range_px: float, progress: float) -> void:
	if range_px <= 8.0:
		return
	var p := clampf(progress, 0.0, 1.0)
	var dash_step := 12.0
	var dash_len := 6.0
	var dist := 6.0
	var line_col := Color(1.0, 1.0, 1.0, 0.85) if p >= 0.65 else Color(1.0, 0.894, 0.659, 0.65)
	while dist < range_px:
		var p0 := from + dir * dist
		var p1 := from + dir * minf(range_px, dist + dash_len)
		canvas.draw_line(p0, p1, line_col, 1.5, false)
		dist += dash_step
	var end_pt := from + dir * range_px
	var perp := Vector2(-dir.y, dir.x) * 6.0
	canvas.draw_line(end_pt - perp, end_pt + perp, Color.WHITE if p >= 0.65 else Color("FFE4A8"), 2.0, false)


static func draw_pogo_chevron_signifier(canvas: Node2D, pos: Vector2, anim_time: float, player_airborne: bool) -> void:
	# High-visibility downward chevron (▼) floating above WaveKnight helmet with 1px ink outline
	var bob := roundf(sin(anim_time * 4.0) * 2.0)
	var c := Vector2(roundf(pos.x), roundf(pos.y + bob))
	var fill_col := Color.WHITE if player_airborne else Color("FFE4A8")
	var ink_col := Color("040608")

	# 1px black ink outline behind downward triangle
	var outline := PackedVector2Array([
		c + Vector2(-7.0, -5.0),
		c + Vector2(7.0, -5.0),
		c + Vector2(0.0, 5.0),
	])
	canvas.draw_colored_polygon(outline, ink_col)

	# Inner crisp chevron fill
	var inner := PackedVector2Array([
		c + Vector2(-5.0, -4.0),
		c + Vector2(5.0, -4.0),
		c + Vector2(0.0, 3.0),
	])
	canvas.draw_colored_polygon(inner, fill_col)

	# Extra 2px side glint ticks when player is airborne for 0.1s pogo recognition
	if player_airborne:
		canvas.draw_rect(Rect2(c.x - 10.0, c.y - 3.0, 2.0, 2.0), Color.WHITE)
		canvas.draw_rect(Rect2(c.x + 8.0, c.y - 3.0, 2.0, 2.0), Color.WHITE)


static func play_sfx(sfx_id: String, jitter: float = 0.05, vol_db: float = 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		var am := tree.root.get_node_or_null("AudioManager")
		if am:
			am.call("play_sfx", sfx_id, jitter, vol_db)
