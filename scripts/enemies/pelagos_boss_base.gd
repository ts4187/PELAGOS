extends StaticBody2D
class_name PelagosBossBase

## Shared base for PELAGOS Bosses 4-6 (Aurel, Nerea, Orkanos).
## Enforces 0% hitstun + 0.09s 1-pass white_flash, weighted non-repeating FSM,
## Ground_Center pixel pivot alignment, and clean water MirrorSprite.

signal phase_changed(new_phase: int)
signal boss_defeated(defeat_position: Vector2)
signal boss_attack_fired(kind: String)

const HIT_FLASH_DURATION := 0.09

@export var max_hp: float = 680.0
@export var player_path: NodePath

var boss_id_key: String = "z08_aurel"
var lore_key: String = "aurel"
var boss_name: String = "PELAGOS Boss"
var hp: float = 680.0
var phase: int = 1
var is_defeated: bool = false
var cinematic_paused: bool = false

var _sheet_path: String = ""
var _frame_w: int = 192
var _frame_h: int = 224
var _cols: int = 4
var _sprite_offset: Vector2 = Vector2.ZERO
var _float_amp: float = 4.0
var _float_period: float = 2.8
var _glint_color: Color = Color("FFD27D")

var _last_pattern_id: int = -1
var _pattern_timer: float = 1.35
var _telegraph_kind: String = ""
var _telegraph_timer: float = 0.0
var _telegraph_duration: float = 0.72
var _attack_anim_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _boss_sprite: Sprite2D = null
var _juice: AnimationJuice = AnimationJuice.new()


func _init_boss_visuals(p_sheet: String, p_fw: int, p_fh: int, p_offset: Vector2, p_bob_amp: float, p_bob_period: float, p_glint: Color) -> void:
	_sheet_path = p_sheet
	_frame_w = p_fw
	_frame_h = p_fh
	_sprite_offset = p_offset
	_float_amp = p_bob_amp
	_float_period = p_bob_period
	_glint_color = p_glint

	var lore := GameState.get_pelagos_boss_lore(lore_key)
	boss_name = str(lore.get("name", boss_name))
	hp = max_hp
	phase = 1

	_boss_sprite = Sprite2D.new()
	_boss_sprite.name = "GothicBossSprite"
	_boss_sprite.texture = load(_sheet_path) as Texture2D if ResourceLoader.exists(_sheet_path) else null
	_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boss_sprite.region_enabled = true
	_boss_sprite.region_rect = Rect2(0, 0, _frame_w, _frame_h)
	_boss_sprite.position = _sprite_offset
	_boss_sprite.scale = Vector2.ONE
	_boss_sprite.z_index = 4
	GothicEnemyVisual.apply_white_flash_shader(_boss_sprite)
	add_child(_boss_sprite)

	if _boss_sprite.texture != null:
		var mirror := Sprite2D.new()
		mirror.name = "BossMirrorSprite"
		mirror.texture = _boss_sprite.texture
		mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mirror.region_enabled = true
		mirror.region_rect = Rect2(0, 0, _frame_w, _frame_h)
		mirror.position = Vector2(0.0, float(_frame_h) * 0.72)
		mirror.scale = Vector2(1.0, -0.55)
		mirror.modulate = Color(0.55, 0.85, 0.88, 0.26)
		mirror.z_index = -2
		mirror.z_as_relative = false
		_boss_sprite.add_child(mirror)

	GameState.boss_phase_changed.emit(1)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)


func get_animation_juice() -> AnimationJuice:
	return _juice


func get_last_pattern_id() -> int:
	return _last_pattern_id


func get_current_anim_row() -> int:
	if _attack_anim_timer > 0.0:
		return 2
	if _telegraph_timer > 0.0:
		return 1
	if phase >= 2:
		return 3
	return 0


func pick_next_pattern(rng_roll: int = -1, num_patterns: int = 3) -> int:
	var roll := rng_roll if (rng_roll >= 1 and rng_roll <= 100) else randi_range(1, 100)
	var step := maxi(1, 100 / maxi(2, num_patterns))
	var chosen: int = clampi((roll - 1) / step, 0, num_patterns - 1)
	if chosen == _last_pattern_id:
		chosen = (chosen + 1) % num_patterns
	_last_pattern_id = chosen
	return chosen


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_juice.step(delta)

	var bob_y := _juice.sample_float_bob(_anim_time, _float_amp, _float_period)
	if _boss_sprite:
		_boss_sprite.visible = not is_defeated
		var row := get_current_anim_row()
		var col := int(_anim_time * 6.0) % _cols
		var reg := Rect2(col * _frame_w, row * _frame_h, _frame_w, _frame_h)
		_boss_sprite.region_rect = reg
		_boss_sprite.scale = _juice.current_scale
		_boss_sprite.rotation = _juice.current_rot
		var base_pos := _sprite_offset + Vector2(_juice.get_recoil_px(), bob_y)
		if _telegraph_timer > 0.0:
			var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
			GothicEnemyVisual.apply_windup_vibration(_boss_sprite, base_pos, wp, _anim_time)
		else:
			_boss_sprite.position = base_pos
		GothicEnemyVisual.set_flash_amount(_boss_sprite, 1.0 if _hit_flash_timer > 0.0 else 0.0)
		var mirror := _boss_sprite.get_node_or_null("BossMirrorSprite") as Sprite2D
		if mirror:
			mirror.visible = not is_defeated
			mirror.region_rect = reg
			mirror.scale = Vector2(_boss_sprite.scale.x, -0.55 * _boss_sprite.scale.y)

	if is_defeated or cinematic_paused:
		queue_redraw()
		return

	_step_boss_extra(delta)

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_execute_attack()
	else:
		_pattern_timer -= delta
		if _pattern_timer <= 0.0:
			_start_next_pattern()

	queue_redraw()


func _step_boss_extra(_delta: float) -> void:
	pass


func _start_next_pattern() -> void:
	pass


func _execute_attack() -> void:
	pass


func _get_player() -> Node2D:
	var n := get_node_or_null(player_path) as Node2D
	if n == null and get_parent():
		n = get_parent().get_node_or_null("Player") as Node2D
	return n


func apply_damage(amount: float, is_heavy: bool) -> void:
	if is_defeated:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash_timer = HIT_FLASH_DURATION
	_juice.trigger_recoil(2.0, 18.0)
	GameState.boss_stats_changed.emit(boss_name, hp, max_hp, true)
	if is_heavy:
		HitFeel.trigger_shake(5.0, 0.12)
		HitFeel.trigger_hitstop(60, 160)
	_evaluate_phase_thresholds()
	if hp <= 0.0:
		_on_defeated()


func _evaluate_phase_thresholds() -> void:
	if phase == 1 and hp > 0.0 and hp <= max_hp * 0.5:
		phase = 2
		GameState.boss_phase_changed.emit(2)
		phase_changed.emit(2)


func _on_defeated() -> void:
	is_defeated = true
	collision_layer = 0
	collision_mask = 0
	_telegraph_timer = 0.0
	BulletPool.clear_active()
	HitFeel.trigger_boss_defeat()
	GameState.mark_boss_defeated(boss_id_key)
	GameState.boss_stats_changed.emit(boss_name, 0.0, max_hp, false)
	_on_boss_specific_rewards()
	boss_defeated.emit(global_position)


func _on_boss_specific_rewards() -> void:
	pass


func _draw() -> void:
	if is_defeated:
		return
	if _telegraph_timer > 0.0:
		var wp := 1.0 - clampf(_telegraph_timer / maxf(0.05, _telegraph_duration), 0.0, 1.0)
		GothicEnemyVisual.draw_cross_glint(self, _sprite_offset + Vector2(0.0, _juice.bob_offset_y - 12.0), wp, _glint_color)
