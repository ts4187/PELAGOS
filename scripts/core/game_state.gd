extends Node

## Global player progression, abilities, charms, bench save/load, and story data loader.
## Reads data/story/season1_ko.json read-only without mutating source text.

signal stats_changed
signal boss_stats_changed(boss_name: String, hp: float, max_hp: float, active: bool)
signal boss_phase_changed(phase: int)
signal state_banner_changed(title: String, subtitle: String, visible: bool)
signal chapter_intro_requested(title: String, beat: String)
signal acquisition_banner_requested(category: String, item_name: String, description: String)
signal memory_overlay_requested(chapter_index: int, page_index: int)
signal demo_completed_requested
signal charm_changed(charm_id: String, enabled: bool)
signal ability_unlocked(ability_id: String)

const SAVE_PATH := "user://memory_lanes_save.json"
const STORY_KO_PATH := "res://data/story/season1_ko.json"

var max_hp: int = 5
var hp: int = 5
var max_energy: float = 100.0
var energy: float = 33.0

var abilities := {
	"wave_dash": false,    # Unlocked by defeating Chapter 1 Boss in Room 5
	"air_leap": false,     # Unlocked in Zone 2
	"pulse_echo": false,   # Unlocked in Zone 3
	"light_glide": false,  # Unlocked in Zone 6
}

var charms := {
	"long_wave": false,    # Unlocked in Chapter 1 Room 4 hidden dash-gate area (+25% melee reach)
}

var boss_defeated := {
	"ch_01_wave": false,
}

var read_memory_pages: Array[String] = []
var respawn_room_id: String = "ch01_01"
var respawn_spawn_name: String = "DefaultSpawn"
var current_room_id: String = "ch01_01"
var master_volume: float = 1.0
var chapter_intro_shown: bool = false

var story_data: Dictionary = {}


func _ready() -> void:
	load_story_data()


func load_story_data() -> void:
	if not FileAccess.file_exists(STORY_KO_PATH):
		return
	var text := FileAccess.get_file_as_string(STORY_KO_PATH)
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		story_data = parsed


func get_chapter(index: int) -> Dictionary:
	var chapters = story_data.get("chapters", [])
	if index >= 1 and index <= chapters.size():
		return chapters[index - 1]
	return {}


func get_chapter_page(chapter_index: int, page_index: int) -> Dictionary:
	var chapter := get_chapter(chapter_index)
	var pages = chapter.get("pages", [])
	if page_index >= 0 and page_index < pages.size():
		return pages[page_index]
	return {}


func start_new_journey() -> void:
	max_hp = 5
	hp = max_hp
	energy = 33.0
	abilities = {
		"wave_dash": false,
		"air_leap": false,
		"pulse_echo": false,
		"light_glide": false,
	}
	charms = {
		"long_wave": false,
	}
	boss_defeated = {
		"ch_01_wave": false,
	}
	read_memory_pages.clear()
	respawn_room_id = "ch01_01"
	respawn_spawn_name = "DefaultSpawn"
	current_room_id = "ch01_01"
	chapter_intro_shown = false
	stats_changed.emit()
	charm_changed.emit("long_wave", false)
	state_banner_changed.emit("", "", false)
	boss_stats_changed.emit("", 0.0, 1.0, false)


func enable_graybox_mode() -> void:
	abilities["wave_dash"] = true
	charms["long_wave"] = false
	reset_run_stats()
	charm_changed.emit("long_wave", false)


func reset_run_stats() -> void:
	hp = max_hp
	energy = 33.0
	stats_changed.emit()
	state_banner_changed.emit("", "", false)


func add_energy(amount: float) -> void:
	energy = clampf(energy + amount, 0.0, max_energy)
	stats_changed.emit()


func consume_energy(amount: float) -> bool:
	if energy < amount:
		return false
	energy -= amount
	stats_changed.emit()
	return true


func take_damage(amount: int) -> bool:
	hp = maxi(0, hp - amount)
	stats_changed.emit()
	return hp <= 0


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	stats_changed.emit()


func unlock_ability(ability_id: String) -> void:
	abilities[ability_id] = true
	ability_unlocked.emit(ability_id)
	stats_changed.emit()
	save_game()


func unlock_charm(charm_id: String) -> void:
	charms[charm_id] = true
	charm_changed.emit(charm_id, true)
	stats_changed.emit()
	save_game()


func mark_boss_defeated(boss_id: String) -> void:
	boss_defeated[boss_id] = true
	save_game()


func is_boss_defeated(boss_id: String) -> bool:
	return bool(boss_defeated.get(boss_id, false))


func mark_memory_read(chapter_index: int, page_index: int) -> void:
	var key := "ch_%02d_%d" % [chapter_index, page_index]
	if key not in read_memory_pages:
		read_memory_pages.append(key)
		save_game()


func is_memory_read(chapter_index: int, page_index: int) -> bool:
	var key := "ch_%02d_%d" % [chapter_index, page_index]
	return key in read_memory_pages


func rest_at_bench(room_id: String = "", spawn_name: String = "BenchSpawn") -> void:
	hp = max_hp
	energy = maxf(energy, 33.0)
	if room_id != "":
		respawn_room_id = room_id
		respawn_spawn_name = spawn_name
	stats_changed.emit()
	save_game()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var payload := {
		"version": 2,
		"max_hp": max_hp,
		"abilities": abilities,
		"charms": charms,
		"boss_defeated": boss_defeated,
		"read_memory_pages": read_memory_pages,
		"respawn_room_id": respawn_room_id,
		"respawn_spawn_name": respawn_spawn_name,
		"shake_scale": HitFeel.shake_scale if is_instance_valid(HitFeel) else 1.0,
		"vibration_enabled": HitFeel.vibration_enabled if is_instance_valid(HitFeel) else true,
		"master_volume": master_volume,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	max_hp = int(parsed.get("max_hp", 5))
	hp = max_hp
	energy = 33.0
	var saved_abilities = parsed.get("abilities", {})
	if saved_abilities is Dictionary:
		for k in abilities.keys():
			abilities[k] = bool(saved_abilities.get(k, abilities[k]))
	var saved_charms = parsed.get("charms", {})
	if saved_charms is Dictionary:
		for k in charms.keys():
			charms[k] = bool(saved_charms.get(k, charms[k]))
	var saved_bosses = parsed.get("boss_defeated", {})
	if saved_bosses is Dictionary:
		for k in boss_defeated.keys():
			boss_defeated[k] = bool(saved_bosses.get(k, boss_defeated[k]))
	read_memory_pages.clear()
	var saved_pages = parsed.get("read_memory_pages", [])
	if saved_pages is Array:
		for p in saved_pages:
			read_memory_pages.append(str(p))
	respawn_room_id = str(parsed.get("respawn_room_id", "ch01_01"))
	respawn_spawn_name = str(parsed.get("respawn_spawn_name", "DefaultSpawn"))
	master_volume = clampf(float(parsed.get("master_volume", 1.0)), 0.0, 1.0)
	if is_instance_valid(HitFeel):
		HitFeel.shake_scale = float(parsed.get("shake_scale", 1.0))
		HitFeel.vibration_enabled = bool(parsed.get("vibration_enabled", true))
	stats_changed.emit()
	charm_changed.emit("long_wave", bool(charms.get("long_wave", false)))
	return true
