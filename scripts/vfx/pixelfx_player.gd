extends Node2D
class_name PixelFxPlayer

## Hard-pixel VFX player for Phase 5-4 (supports assets/vfx/pixelfx/*.png sheets + 0%-blur fallback bursts).
## Zero alpha gradients / zero blur: strictly 1px ink outline + crisp PELAGOS palette rects.

const SHEET_SPECS := {
	"buoyancy_double_jump": {"file": "buoyancy_double_jump", "frames": 5},
	"whale_sonar_ping": {"file": "whale_sonar_ping", "frames": 6},
	"aurel_glass_shatter": {"file": "aurel_glass_shatter", "frames": 6},
	"aurel_stained_shard": {"file": "aurel_glass_shatter", "frames": 6},
	"aurel_rain_slash": {"file": "aurel_rain_slash", "frames": 5},
	"nerea_bell_shockwave": {"file": "nerea_bell_shockwave", "frames": 6},
	"nerea_abyssal_mist": {"file": "nerea_bell_shockwave", "frames": 6},
	"nerea_searchlight_beam": {"file": "nerea_searchlight_beam", "frames": 4},
	"orkanos_coral_eruption": {"file": "orkanos_coral_eruption", "frames": 6},
	"coralia_assist_ribbon": {"file": "orkanos_coral_eruption", "frames": 6},
	"orkanos_whale_sonar": {"file": "orkanos_whale_sonar", "frames": 6},
	"orkanos_resonance_nova": {"file": "orkanos_whale_sonar", "frames": 6},
	"weapon_axe_thermal_cleave": {"file": "weapon_axe_thermal_cleave", "frames": 5},
	"weapon_hammer_bell_quake": {"file": "weapon_hammer_bell_quake", "frames": 6},
	"anchor_hammer_shockwave": {"file": "weapon_hammer_bell_quake", "frames": 6},
	"tide_slash_trail": {"file": "aurel_rain_slash", "frames": 5},
}

const PALETTES := {
	"tide_slash_trail": [Color("54E8D0"), Color("F4FCFD")],
	"anchor_hammer_shockwave": [Color("FFD27D"), Color("90C5D2")],
	"weapon_hammer_bell_quake": [Color("FFD27D"), Color("90C5D2")],
	"weapon_axe_thermal_cleave": [Color("FF6B5A"), Color("FFD27D")],
	"buoyancy_double_jump": [Color("54E8D0"), Color("BFE8EC")],
	"whale_sonar_ping": [Color("66E6F2"), Color("F4FCFD")],
	"aurel_stained_shard": [Color("FFD27D"), Color("FF6B5A")],
	"aurel_glass_shatter": [Color("FFD27D"), Color("FF6B5A")],
	"aurel_rain_slash": [Color("FFD27D"), Color("F4FCFD")],
	"thermal_vent_updraft": [Color("FF6B5A"), Color("FFD27D")],
	"nerea_abyssal_mist": [Color("8A79D6"), Color("54E8D0")],
	"nerea_bell_shockwave": [Color("8A79D6"), Color("54E8D0")],
	"nerea_searchlight_beam": [Color("8A79D6"), Color("F4FCFD")],
	"orkanos_resonance_nova": [Color("F4FCFD"), Color("54E8D0")],
	"orkanos_whale_sonar": [Color("F4FCFD"), Color("54E8D0")],
	"orkanos_coral_eruption": [Color("FF6B5A"), Color("FFD27D")],
	"coralia_assist_ribbon": [Color("FF6B5A"), Color("FFD27D")],
	"ending_dawn_rays": [Color("FFD27D"), Color("F4FCFD")],
}

var _vfx_name: String = "whale_sonar_ping"
var _elapsed: float = 0.0
var _duration: float = 0.36
var _scale_mul: float = 1.0
var _sprite: Sprite2D = null
var _frame_count: int = 1
var _primary: Color = Color("54E8D0")
var _secondary: Color = Color("F4FCFD")


static func spawn(host: Node, vfx_name: String, world_pos: Vector2, scale_val: float = 1.0, duration: float = 0.36) -> Node2D:
	if host == null:
		return null
	var fx := PixelFxPlayer.new()
	fx.name = "PixelFx_%s" % vfx_name
	fx.global_position = world_pos.round()
	fx.z_index = 20
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx._vfx_name = vfx_name
	fx._scale_mul = maxf(0.5, scale_val)
	fx._duration = maxf(0.12, duration)
	var pal: Array = PALETTES.get(vfx_name, [Color("54E8D0"), Color("F4FCFD")])
	fx._primary = pal[0] as Color
	fx._secondary = pal[1] as Color
	host.add_child(fx)
	fx._try_bind_sheet()
	return fx


func _try_bind_sheet() -> void:
	var spec: Dictionary = SHEET_SPECS.get(_vfx_name, {})
	var file_key: String = str(spec.get("file", _vfx_name))
	var path := "res://assets/vfx/pixelfx/%s.png" % file_key
	if not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var tex_w := tex.get_width()
	var tex_h := maxi(1, tex.get_height())
	_frame_count = int(spec.get("frames", maxi(1, tex_w / tex_h)))
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE
	_sprite.hframes = _frame_count
	_sprite.frame = 0
	add_child(_sprite)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	var progress: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if _sprite != null:
		_sprite.frame = mini(_frame_count - 1, int(floor(progress * float(_frame_count))))
	else:
		queue_redraw()


func _draw() -> void:
	if _sprite != null:
		return
	var ink := Color("040608")
	var progress: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var radius := roundf((10.0 + progress * 34.0) * _scale_mul)
	var segs := 16
	if _vfx_name == "thermal_vent_updraft" or _vfx_name == "ending_dawn_rays":
		for i in range(-2, 3):
			var ox := float(i) * 8.0 * _scale_mul
			var top_y := roundf(-24.0 - progress * 56.0)
			draw_rect(Rect2(ox - 2.0, top_y - 1.0, 4.0, 14.0), ink)
			draw_rect(Rect2(ox - 1.0, top_y, 2.0, 12.0), _primary if (i % 2 == 0) else _secondary)
		return
	for i in range(segs):
		var a := (float(i) / float(segs)) * TAU + progress * 0.8
		var pt := Vector2(roundf(cos(a) * radius), roundf(sin(a) * radius * 0.72))
		var col: Color = _primary if (i % 2 == 0) else _secondary
		draw_rect(Rect2(pt.x - 2.0, pt.y - 2.0, 4.0, 4.0), ink)
		draw_rect(Rect2(pt.x - 1.0, pt.y - 1.0, 2.0, 2.0), col)
