extends Node

## Autoload AudioManager for Phase 4-1.6:
## - 4-bus layout (Master -> BGM, SFX, Ambience)
## - Preloads 25 core WAV SFX into a 12-channel AudioStreamPlayer pool
## - Pitch jitter + oldest-channel recycling + headless-safe playback
## - Dual A/B BGM crossfade API hooks (play_bgm / stop_bgm / set_bgm_layer)

const SFX_POOL_SIZE := 12

const SFX_IDS: Array[String] = [
	"boss_phase2_drop",
	"dash_wave",
	"enemy_death_purify",
	"enemy_telegraph_flash",
	"energy_orb_absorb",
	"focus_complete",
	"jump",
	"land_heavy",
	"lantern_shot",
	"player_death",
	"player_hit",
	"step_stone",
	"step_wet",
	"ui_charm_equip",
	"ui_move",
	"wpn_armor_clink",
	"wpn_axe_hit",
	"wpn_axe_shatter",
	"wpn_dagger_hit",
	"wpn_great_hit",
	"wpn_great_swing",
	"wpn_hammer_slam",
	"wpn_pogo_hit",
	"wpn_rapier_hit",
	"wpn_rapier_swing",
]

var _sfx_streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0

var _bgm_a: AudioStreamPlayer = null
var _bgm_b: AudioStreamPlayer = null
var _bgm_active_is_a: bool = true
var _bgm_current_id: String = ""
var _bgm_layers: Dictionary = {}

var master_volume: float = 1.0
var bgm_volume: float = 0.85
var sfx_volume: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_preload_sfx()
	_build_pools()
	apply_volumes(master_volume, bgm_volume, sfx_volume)


func _ensure_buses() -> void:
	var required: Array[String] = ["BGM", "SFX", "Ambience"]
	for bname in required:
		if AudioServer.get_bus_index(bname) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")


func _preload_sfx() -> void:
	_sfx_streams.clear()
	for sfx_id in SFX_IDS:
		var path := "res://assets/audio/sfx/%s.wav" % sfx_id
		var stream := load(path) as AudioStream
		if stream != null:
			_sfx_streams[sfx_id] = stream


func _build_pools() -> void:
	var sfx_bus := "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxChannel%d" % i
		p.bus = sfx_bus
		add_child(p)
		_sfx_pool.append(p)

	var bgm_bus := "BGM" if AudioServer.get_bus_index("BGM") != -1 else "Master"
	_bgm_a = AudioStreamPlayer.new()
	_bgm_a.name = "BgmChannelA"
	_bgm_a.bus = bgm_bus
	add_child(_bgm_a)

	_bgm_b = AudioStreamPlayer.new()
	_bgm_b.name = "BgmChannelB"
	_bgm_b.bus = bgm_bus
	add_child(_bgm_b)


func get_loaded_sfx_count() -> int:
	return _sfx_streams.size()


func has_sfx(sfx_id: String) -> bool:
	return _sfx_streams.has(sfx_id) and _sfx_streams[sfx_id] != null


func get_bus_names() -> Array[String]:
	var names: Array[String] = []
	for i in range(AudioServer.bus_count):
		names.append(AudioServer.get_bus_name(i))
	return names


func play_sfx(sfx_id: String, pitch_jitter: float = 0.05, volume_db: float = 0.0, pitch_override: float = -1.0) -> bool:
	var stream: AudioStream = _sfx_streams.get(sfx_id, null)
	if stream == null or _sfx_pool.is_empty():
		return false

	var chosen: AudioStreamPlayer = null
	for p in _sfx_pool:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		chosen = _sfx_pool[_sfx_cursor % _sfx_pool.size()]
		_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()

	chosen.stream = stream
	chosen.volume_db = volume_db
	var jitter := clampf(pitch_jitter, 0.0, 0.35)
	if pitch_override > 0.0:
		chosen.pitch_scale = clampf(pitch_override, 0.25, 2.5)
	else:
		chosen.pitch_scale = randf_range(1.0 - jitter, 1.0 + jitter) if jitter > 0.0 else 1.0
	if DisplayServer.get_name() != "headless":
		chosen.play()
	return true


func play_bgm(bgm_id: String, stream: AudioStream = null, fade_sec: float = 0.8) -> bool:
	_bgm_current_id = bgm_id
	if stream == null:
		return true
	var incoming := _bgm_b if _bgm_active_is_a else _bgm_a
	var outgoing := _bgm_a if _bgm_active_is_a else _bgm_b
	_bgm_active_is_a = not _bgm_active_is_a
	if incoming == null:
		return false
	incoming.stream = stream
	incoming.volume_db = -36.0
	if DisplayServer.get_name() != "headless":
		incoming.play()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(incoming, "volume_db", 0.0, maxf(0.05, fade_sec))
	if outgoing and outgoing.playing:
		tw.parallel().tween_property(outgoing, "volume_db", -40.0, maxf(0.05, fade_sec))
		tw.finished.connect(outgoing.stop)
	return true


func stop_bgm(fade_sec: float = 0.6) -> void:
	_bgm_current_id = ""
	for ch in [_bgm_a, _bgm_b]:
		if ch and ch.playing:
			var tw := create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(ch, "volume_db", -40.0, maxf(0.05, fade_sec))
			tw.finished.connect(ch.stop)


func set_bgm_layer(layer_name: String, weight: float) -> void:
	_bgm_layers[layer_name] = clampf(weight, 0.0, 1.0)


func get_bgm_layer(layer_name: String) -> float:
	return float(_bgm_layers.get(layer_name, 0.0))


func get_current_bgm_id() -> String:
	return _bgm_current_id


func _set_bus_linear(bus_name: String, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear_val, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, clamped)))


func apply_volumes(master_v: float, bgm_v: float, sfx_v: float) -> void:
	master_volume = clampf(master_v, 0.0, 1.0)
	bgm_volume = clampf(bgm_v, 0.0, 1.0)
	sfx_volume = clampf(sfx_v, 0.0, 1.0)
	_set_bus_linear("Master", master_volume)
	_set_bus_linear("BGM", bgm_volume)
	_set_bus_linear("SFX", sfx_volume)
