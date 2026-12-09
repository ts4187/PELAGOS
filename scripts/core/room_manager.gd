extends Node

## Manages Chapter 1 room transitions with 0.25s fade, spawn points,
## BulletPool cleanup, and automatic Camera2D boundary limits.

const ROOM_SCENES := {
	# === PELAGOS Phase 5-2b: 4-Zone 16-Room Non-Linear Ant-Nest ===
	"z00_01": "res://scenes/rooms/pelagos/Z00Room01Dock.tscn",
	"z00_02": "res://scenes/rooms/pelagos/Z00Room02Well.tscn",
	"z01_01": "res://scenes/rooms/pelagos/Z01Room01Plaza.tscn",
	"z01_02": "res://scenes/rooms/pelagos/Z01Room02Hub.tscn",
	"z01_03": "res://scenes/rooms/pelagos/Z01Room03Shelter.tscn",
	"z01_04": "res://scenes/rooms/pelagos/Z01Room04Sluice.tscn",
	"z01_05": "res://scenes/rooms/pelagos/Z01Room05Boss.tscn",
	"z01_06": "res://scenes/rooms/pelagos/Z01Room06Return.tscn",
	"z04_01": "res://scenes/rooms/pelagos/Z04Room01Gate.tscn",
	"z04_02": "res://scenes/rooms/pelagos/Z04Room02Canopy.tscn",
	"z04_03": "res://scenes/rooms/pelagos/Z04Room03Bench.tscn",
	"z04_04": "res://scenes/rooms/pelagos/Z04Room04Boss.tscn",
	"z05_01": "res://scenes/rooms/pelagos/Z05Room01Descent.tscn",
	"z05_02": "res://scenes/rooms/pelagos/Z05Room02Lab.tscn",
	"z05_03": "res://scenes/rooms/pelagos/Z05Room03Antechamber.tscn",
	"z05_04": "res://scenes/rooms/pelagos/Z05Room04Boss.tscn",
	# === PELAGOS Phase 5-4: Mid-to-Late 4 Zones (+16 rooms = 32 total) ===
	"z08_01": "res://scenes/rooms/pelagos/Z08Room01Nave.tscn",
	"z08_02": "res://scenes/rooms/pelagos/Z08Room02Belfry.tscn",
	"z08_03": "res://scenes/rooms/pelagos/Z08Room03Bench.tscn",
	"z08_04": "res://scenes/rooms/pelagos/Z08Room04Boss.tscn",
	"z11_01": "res://scenes/rooms/pelagos/Z11Room01Geyser.tscn",
	"z11_02": "res://scenes/rooms/pelagos/Z11Room02Forge.tscn",
	"z11_03": "res://scenes/rooms/pelagos/Z11Room03Vault.tscn",
	"z11_04": "res://scenes/rooms/pelagos/Z11Room04Hammer.tscn",
	"z09_01": "res://scenes/rooms/pelagos/Z09Room01Spine.tscn",
	"z09_02": "res://scenes/rooms/pelagos/Z09Room02Marrow.tscn",
	"z09_03": "res://scenes/rooms/pelagos/Z09Room03Sanctuary.tscn",
	"z09_04": "res://scenes/rooms/pelagos/Z09Room04Boss.tscn",
	"z13_01": "res://scenes/rooms/pelagos/Z13Room01Stair.tscn",
	"z13_02": "res://scenes/rooms/pelagos/Z13Room02Hall.tscn",
	"z13_03": "res://scenes/rooms/pelagos/Z13Room03Bench.tscn",
	"z13_04": "res://scenes/rooms/pelagos/Z13Room04Boss.tscn",
	# === Legacy Ch01-Ch03 Vertical Slice Rooms (backward compatibility) ===
	"ch01_01": "res://scenes/rooms/Ch01Room01Entrance.tscn",
	"ch01_02": "res://scenes/rooms/Ch01Room02Practice.tscn",
	"ch01_03": "res://scenes/rooms/Ch01Room03Bench.tscn",
	"ch01_04": "res://scenes/rooms/Ch01Room04Gap.tscn",
	"ch01_05": "res://scenes/rooms/Ch01Room05Boss.tscn",
	"ch02_01": "res://scenes/rooms/Ch02Room01Corridor.tscn",
	"ch02_02": "res://scenes/rooms/Ch02Room02ClockHall.tscn",
	"ch02_03": "res://scenes/rooms/Ch02Room03Bench.tscn",
	"ch02_04": "res://scenes/rooms/Ch02Room04Belfry.tscn",
	"ch02_05": "res://scenes/rooms/Ch02Room05Boss.tscn",
	"ch03_01": "res://scenes/rooms/Ch03Room01Waiting.tscn",
	"ch03_02": "res://scenes/rooms/Ch03Room02MistCorridor.tscn",
	"ch03_03": "res://scenes/rooms/Ch03Room03Bench.tscn",
	"ch03_04": "res://scenes/rooms/Ch03Room04EcgShaft.tscn",
	"ch03_05": "res://scenes/rooms/Ch03Room05HiddenArchive.tscn",
	"ch03_06": "res://scenes/rooms/Ch03Room06Boss.tscn",
	"ch03_preview": "res://scenes/rooms/Ch03PreviewRoom.tscn",
}

const TITLE_SCENE := "res://scenes/ui/TitleScreen.tscn"
const FADE_DURATION := 0.25

var pending_spawn_name: String = "DefaultSpawn"
var _is_transitioning: bool = false
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 120
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.031, 0.055, 0.078, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


func is_transitioning() -> bool:
	return _is_transitioning


func get_room_scene_path(room_id: String) -> String:
	return str(ROOM_SCENES.get(room_id, ""))


func setup_camera_limits(camera: Camera2D, room_width: int, room_height: int = 720) -> void:
	if camera == null:
		return
	camera.limit_left = 0
	camera.limit_right = maxi(1280, room_width)
	camera.limit_top = 0
	camera.limit_bottom = maxi(720, room_height)


func change_room(room_id: String, spawn_name: String = "DefaultSpawn", instant: bool = false) -> void:
	var scene_path := get_room_scene_path(room_id)
	if scene_path == "" or _is_transitioning:
		return
	_is_transitioning = true
	get_tree().paused = false
	pending_spawn_name = spawn_name
	GameState.current_room_id = room_id
	GameState.mark_room_visited(room_id)

	if not instant:
		var tween_out := create_tween()
		tween_out.tween_property(_fade_rect, "color:a", 1.0, FADE_DURATION)
		await tween_out.finished

	if is_instance_valid(BulletPool):
		BulletPool.clear_active()
	if is_instance_valid(HitFeel):
		HitFeel.reset_effects()
	GameState.boss_stats_changed.emit("", 0.0, 1.0, false)
	GameState.state_banner_changed.emit("", "", false)

	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame

	if not instant:
		var tween_in := create_tween()
		tween_in.tween_property(_fade_rect, "color:a", 0.0, FADE_DURATION)
		await tween_in.finished
	else:
		_fade_rect.color.a = 0.0

	_is_transitioning = false


func respawn_player(instant: bool = false) -> void:
	get_tree().paused = false
	GameState.reset_run_stats()
	var target_room := GameState.respawn_room_id
	if not ROOM_SCENES.has(target_room):
		target_room = "z00_01"
	var target_spawn := GameState.respawn_spawn_name
	if target_spawn == "":
		target_spawn = "DefaultSpawn"
	await change_room(target_room, target_spawn, instant)


func go_to_title(instant: bool = false) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	get_tree().paused = false
	if not instant:
		var tween_out := create_tween()
		tween_out.tween_property(_fade_rect, "color:a", 1.0, FADE_DURATION)
		await tween_out.finished

	if is_instance_valid(BulletPool):
		BulletPool.clear_active()
	if is_instance_valid(HitFeel):
		HitFeel.reset_effects()
	GameState.boss_stats_changed.emit("", 0.0, 1.0, false)
	GameState.state_banner_changed.emit("", "", false)

	get_tree().change_scene_to_file(TITLE_SCENE)
	await get_tree().process_frame

	if not instant:
		var tween_in := create_tween()
		tween_in.tween_property(_fade_rect, "color:a", 0.0, FADE_DURATION)
		await tween_in.finished
	else:
		_fade_rect.color.a = 0.0

	_is_transitioning = false
