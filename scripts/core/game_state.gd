extends Node

## Global player progression, abilities, bench save/load, and story data loader.

signal stats_changed
signal boss_stats_changed(boss_name: String, hp: float, max_hp: float, active: bool)
signal state_banner_changed(title: String, subtitle: String, visible: bool)

const SAVE_PATH := "user://memory_lanes_save.json"
const STORY_KO_PATH := "res://data/story/season1_ko.json"

var max_hp: int = 5
var hp: int = 5
var max_energy: float = 100.0
var energy: float = 33.0

var abilities := {
	"wave_dash": true,     # Enabled in Phase 1 Graybox for immediate feel testing
	"air_leap": false,     # Unlocked in Zone 2
	"pulse_echo": false,   # Unlocked in Zone 3
	"light_glide": false,  # Unlocked in Zone 6
}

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


func rest_at_bench() -> void:
	hp = max_hp
	energy = maxf(energy, 33.0)
	stats_changed.emit()
	save_game()


func save_game() -> void:
	var payload := {
		"version": 1,
		"max_hp": max_hp,
		"abilities": abilities,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()
