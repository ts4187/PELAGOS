extends Node

## Global player progression, abilities, 6 charms + slot system, 3-slot JSON save/load,
## separated user://settings.json (P2-1), broken walls, slot expansions, visited rooms,
## and read-only season1_ko.json story data loader.

signal stats_changed
signal boss_stats_changed(boss_name: String, hp: float, max_hp: float, active: bool)
signal boss_phase_changed(phase: int)
signal state_banner_changed(title: String, subtitle: String, visible: bool)
signal chapter_intro_requested(title: String, beat: String)
signal zone_banner_requested(zone_name: String, depth_subtitle: String)
signal acquisition_banner_requested(category: String, item_name: String, description: String)
signal memory_overlay_requested(chapter_index: int, page_index: int)
signal cinematic_story_requested(cutscene_id: String, chapter_index: int, is_clear: bool)
signal demo_completed_requested
signal charm_changed(charm_id: String, enabled: bool)
signal equipment_changed(slot_type: String, item_id: String)
signal ability_unlocked(ability_id: String)
signal room_visited(room_id: String)
signal seal_unlocked(seal_id: String)
signal shortcut_opened(shortcut_id: String)
signal show_attack_range_changed(enabled: bool)

const LEGACY_SAVE_PATH := "user://memory_lanes_save.json"
const SAVE_SLOT_PREFIX := "user://save_slot_"
const SETTINGS_PATH := "user://settings.json"
const SAVE_VERSION := 5
const MAX_SLOTS := 3
const MAX_CHARM_SLOTS_CAP := 8
const STORY_KO_PATH := "res://data/story/season1_ko.json"
const PELAGOS_LORE_PATH := "res://data/story/pelagos_lore_ko.json"

const CHARM_ORDER: Array[String] = [
	"long_wave",
	"pogo_rhythm",
	"clear_shot",
	"echo_shot",
	"deep_breath",
	"ripple_shield",
]

const CHARM_DEFS := {
	"long_wave": {
		"id": "long_wave",
		"name": "긴 물결",
		"cost": 1,
		"summary": "근접 빛베기 사거리 +25%",
		"flavor": "팔을 한 번 더 뻗을 때마다 물결이 조금 더 멀리 닿던 오후의 기억.",
	},
	"pogo_rhythm": {
		"id": "pogo_rhythm",
		"name": "포고의 리듬",
		"cost": 1,
		"summary": "하단 포고 명중 시 여력 획득 12 → 18 (+6)",
		"flavor": "흔들리는 수면 위에서도 박자를 잃지 않고 다시 뛰어오르는 감각.",
	},
	"clear_shot": {
		"id": "clear_shot",
		"name": "맑은 빛탄",
		"cost": 2,
		"summary": "원거리 빛탄 속도 +25% · 피해 +25%",
		"flavor": "수경 너머로 맑게 갈라지던 아침 햇살처럼 선명한 한 줄기 빛.",
	},
	"echo_shot": {
		"id": "echo_shot",
		"name": "잔향 사격",
		"cost": 1,
		"summary": "근접 명중 후 3초 내 다음 빛탄 1발 피해 ×1.40",
		"flavor": "물속에 남은 진동이 다음 한 걸음의 빛을 밀어 올려 준다.",
	},
	"deep_breath": {
		"id": "deep_breath",
		"name": "깊은 숨",
		"cost": 2,
		"summary": "여력 집중 회복 시간 0.80초 → 0.60초 (-25%)",
		"flavor": "잠시 멈춰 숨을 고르는 일도 레인을 끝까지 건너는 방법이다.",
	},
	"ripple_shield": {
		"id": "ripple_shield",
		"name": "잔물결 방패",
		"cost": 2,
		"summary": "피격 후 무적 시간 1.05초 → 1.45초 (+0.40초)",
		"flavor": "파도에 흔들린 직후, 잠시나마 숨을 돌릴 수 있는 잔잔한 여백.",
	},
}

var active_slot: int = 1
var max_hp: int = 5
var hp: int = 5
var max_energy: float = 100.0
var energy: float = 33.0
var max_charm_slots: int = 3

var abilities := {
	"wave_dash": false,    # Unlocked in Zone 1 Boss (Nautilarch -> has_tide_dash)
	"air_leap": false,     # Unlocked in Zone 2 Boss
	"pulse_echo": false,   # Unlocked in Zone 3 Boss
	"light_glide": false,  # Unlocked in Zone 5 Boss (Pelagia -> has_jellyfish_glide)
}

# Phase 5-2b, Phase 5-4 및 PELAGOS 2.0 영구 진행 플래그
var has_tide_dash: bool = false
var has_jellyfish_glide: bool = false
var has_buoyancy_leap: bool = false
var has_whale_sonar: bool = false
var truth_awakened: bool = false
var has_resonance_fork: bool = false       # PELAGOS 2.0: 공명 음차 보유 여부 (z13_03 코랄리아 2차전 보상)
var kyle_confessed: bool = false           # PELAGOS 2.0: 선배 카일 진실 고백 및 항구 복귀 완료 여부
var coralia_final_defeated: bool = false   # PELAGOS 2.0: z13_03 코랄리아 2차전 격파 여부
var subject17_defeated: bool = false       # PELAGOS 2.0: z08_02 히든 보스 제17호 격파 여부
var ending_reached: String = ""
var unlocked_seals: Array[String] = []
var opened_shortcuts: Array[String] = []
var is_at_bench: bool = false

var unlocked_charms := {
	"long_wave": false,
	"pogo_rhythm": false,
	"clear_shot": false,
	"echo_shot": false,
	"deep_breath": false,
	"ripple_shield": false,
}
var equipped_charms: Array[String] = []
var charms := {
	"long_wave": false,
	"pogo_rhythm": false,
	"clear_shot": false,
	"echo_shot": false,
	"deep_breath": false,
	"ripple_shield": false,
}

var boss_defeated := {
	"ch_01_wave": false,
	"ch_02_clock": false,
	"ch_03_signal": false,
	"z01_nautilarch": false,
	"z04_coralia_1": false,
	"z05_pelagia": false,
	"z08_subject17": false,
	"z08_aurel": false,
	"z09_nerea": false,
	"z13_coralia_2": false,
	"z13_orkanos": false,
}
var boss_intro_seen := {
	"ch_01_wave": false,
	"ch_02_clock": false,
	"ch_03_signal": false,
	"z01_nautilarch": false,
	"z04_coralia_1": false,
	"z05_pelagia": false,
	"z08_subject17": false,
	"z08_aurel": false,
	"z09_nerea": false,
	"z13_coralia_2": false,
	"z13_orkanos": false,
}
var cutscenes_seen: Array[String] = []

var unlocked_weapons: Array[String] = ["rapier"]
var equipped_weapon: String = "rapier"
var unlocked_lanterns: Array[String] = ["glass_lantern"]
var equipped_lantern: String = "glass_lantern"
var unlocked_cloaks: Array[String] = ["wet_robe"]
var equipped_cloak: String = "wet_robe"

var read_memory_pages: Array[String] = []
var visited_rooms: Array[String] = []
var broken_walls: Array[String] = []
var slot_expansions: Array[String] = []
var respawn_room_id: String = "z00_01"
var respawn_spawn_name: String = "DefaultSpawn"
var current_room_id: String = "z00_01"
var master_volume: float = 1.0
var bgm_volume: float = 0.85
var sfx_volume: float = 1.0
# 보스·적 공격 범위 점선 표시 토글(기본 꺼짐 — 7-3 인계서 §2-3 확정)
var show_attack_range: bool = false:
	set(value):
		if show_attack_range == value:
			return
		show_attack_range = value
		show_attack_range_changed.emit(show_attack_range)
var chapter_intro_shown: bool = false
var last_banner_chapter: int = 0

var story_data: Dictionary = {}
var pelagos_lore: Dictionary = {}

var shake_scale: float:
	get:
		return HitFeel.shake_scale if is_instance_valid(HitFeel) else 1.0
	set(value):
		if is_instance_valid(HitFeel):
			HitFeel.shake_scale = clampf(value, 0.0, 1.0)
			if HitFeel.shake_scale <= 0.0:
				HitFeel.clear_shake()
			HitFeel.shake_scale_changed.emit(HitFeel.shake_scale)


func _ready() -> void:
	load_story_data()
	load_pelagos_lore()
	load_settings()
	migrate_legacy_save_if_needed()


func load_story_data() -> void:
	if not FileAccess.file_exists(STORY_KO_PATH):
		return
	var text := FileAccess.get_file_as_string(STORY_KO_PATH)
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		story_data = parsed


func load_pelagos_lore() -> void:
	if not FileAccess.file_exists(PELAGOS_LORE_PATH):
		return
	var text := FileAccess.get_file_as_string(PELAGOS_LORE_PATH)
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		pelagos_lore = parsed


func get_pelagos_zone(chapter_index: int) -> Dictionary:
	var zones: Variant = pelagos_lore.get("zones", {})
	if zones is Dictionary:
		var key := "ch%02d" % clampi(chapter_index, 1, 3)
		if (zones as Dictionary).has(key):
			return (zones as Dictionary)[key] as Dictionary
	return {}


func get_pelagos_zone_by_id(zone_key: String) -> Dictionary:
	var zones: Variant = pelagos_lore.get("zones", {})
	if zones is Dictionary and (zones as Dictionary).has(zone_key):
		return (zones as Dictionary)[zone_key] as Dictionary
	return {}


func get_pelagos_tablet(tablet_id: String) -> Dictionary:
	var tablets: Variant = pelagos_lore.get("tablets", {})
	if tablets is Dictionary and (tablets as Dictionary).has(tablet_id):
		return (tablets as Dictionary)[tablet_id] as Dictionary
	return {}


func get_pelagos_npc(npc_id: String) -> Dictionary:
	var npcs: Variant = pelagos_lore.get("npcs", {})
	if npcs is Dictionary and (npcs as Dictionary).has(npc_id):
		return (npcs as Dictionary)[npc_id] as Dictionary
	return {}


func get_pelagos_boss_lore(boss_key: String) -> Dictionary:
	var bosses: Variant = pelagos_lore.get("bosses", {})
	if bosses is Dictionary and (bosses as Dictionary).has(boss_key):
		return (bosses as Dictionary)[boss_key] as Dictionary
	return {}


func get_pelagos_ending(ending_id: String) -> Dictionary:
	var endings: Variant = pelagos_lore.get("endings", {})
	if endings is Dictionary and (endings as Dictionary).has(ending_id):
		return (endings as Dictionary)[ending_id] as Dictionary
	return {}


func get_pelagos_rival_encounter(encounter_id: String = "coralia_first") -> Dictionary:
	var rivals: Variant = pelagos_lore.get("rival", {})
	if rivals is Dictionary and (rivals as Dictionary).has(encounter_id):
		return (rivals as Dictionary)[encounter_id] as Dictionary
	return {}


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


func save_settings() -> void:
	var payload := {
		"shake_scale": HitFeel.shake_scale if is_instance_valid(HitFeel) else 1.0,
		"vibration_enabled": HitFeel.vibration_enabled if is_instance_valid(HitFeel) else true,
		"master_volume": master_volume,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"show_attack_range": show_attack_range,
	}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("apply_volumes", master_volume, bgm_volume, sfx_volume)


func load_settings() -> bool:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return false
	var text := FileAccess.get_file_as_string(SETTINGS_PATH)
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	master_volume = clampf(float(parsed.get("master_volume", 1.0)), 0.0, 1.0)
	bgm_volume = clampf(float(parsed.get("bgm_volume", 0.85)), 0.0, 1.0)
	sfx_volume = clampf(float(parsed.get("sfx_volume", 1.0)), 0.0, 1.0)
	show_attack_range = bool(parsed.get("show_attack_range", false))
	if is_instance_valid(HitFeel):
		HitFeel.shake_scale = float(parsed.get("shake_scale", 1.0))
		HitFeel.vibration_enabled = bool(parsed.get("vibration_enabled", true))
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("apply_volumes", master_volume, bgm_volume, sfx_volume)
	return true


func get_slot_path(slot: int) -> String:
	var clamped := clampi(slot, 1, MAX_SLOTS)
	return "%s%d.json" % [SAVE_SLOT_PREFIX, clamped]


func select_slot(slot: int) -> void:
	active_slot = clampi(slot, 1, MAX_SLOTS)


func has_slot_save(slot: int) -> bool:
	return FileAccess.file_exists(get_slot_path(slot))


func has_save() -> bool:
	for s in range(1, MAX_SLOTS + 1):
		if has_slot_save(s):
			return true
	return false


func migrate_legacy_save_if_needed() -> bool:
	if has_slot_save(1) or not FileAccess.file_exists(LEGACY_SAVE_PATH):
		return false
	var text := FileAccess.get_file_as_string(LEGACY_SAVE_PATH)
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	var prev_slot := active_slot
	active_slot = 1
	_apply_save_dict(parsed)
	save_game(1)
	active_slot = prev_slot
	return true


func get_slot_summary(slot: int) -> Dictionary:
	if not has_slot_save(slot):
		return {"exists": false, "slot": slot}
	var text := FileAccess.get_file_as_string(get_slot_path(slot))
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {"exists": false, "slot": slot}
	var saved_abilities: Dictionary = parsed.get("abilities", {})
	var ability_count := 0
	for v in saved_abilities.values():
		if bool(v):
			ability_count += 1
	var saved_visited: Array = parsed.get("visited_rooms", [])
	var saved_pages: Array = parsed.get("read_memory_pages", [])
	var saved_unlocked: Dictionary = parsed.get("unlocked_charms", {})
	var charm_count := 0
	for v in saved_unlocked.values():
		if bool(v):
			charm_count += 1
	var room_id := str(parsed.get("respawn_room_id", "z00_01"))
	var zone_name := "0구역 · 등대 항구"
	if room_id.begins_with("z01") or room_id.begins_with("ch01"):
		zone_name = "1구역 · 균열된 유리 회랑"
	elif room_id.begins_with("z04"):
		zone_name = "4구역 · 진주 해초 온실"
	elif room_id.begins_with("z05"):
		zone_name = "5구역 · 안개 해파리 협곡"
	elif room_id.begins_with("z08"):
		zone_name = "8구역 · 침몰한 종탑 대성당"
	elif room_id.begins_with("z11"):
		zone_name = "11구역 · 지열 단조 공동"
	elif room_id.begins_with("z09"):
		zone_name = "9구역 · 거대 고래의 뼈 묘지"
	elif room_id.begins_with("z13"):
		zone_name = "13구역 · 무광의 심연 — 심장부"
	elif room_id.begins_with("ch02"):
		zone_name = "2구역 · 발광 산호 정원"
	elif room_id.begins_with("ch03"):
		zone_name = "3구역 · 거대 고래 뼈 묘지"
	return {
		"exists": true,
		"slot": slot,
		"zone_name": zone_name,
		"visited_count": saved_visited.size(),
		"ability_count": ability_count,
		"memory_count": saved_pages.size(),
		"charm_count": charm_count,
		"saved_at": str(parsed.get("saved_at", "")),
	}


func delete_slot(slot: int) -> bool:
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return err == OK


func start_new_journey(slot: int = -1) -> void:
	if slot >= 1 and slot <= MAX_SLOTS:
		active_slot = slot
	max_hp = 5
	hp = max_hp
	energy = 33.0
	max_charm_slots = 3
	abilities = {
		"wave_dash": false,
		"air_leap": false,
		"pulse_echo": false,
		"light_glide": false,
	}
	has_tide_dash = false
	has_jellyfish_glide = false
	has_buoyancy_leap = false
	has_whale_sonar = false
	truth_awakened = false
	has_resonance_fork = false
	kyle_confessed = false
	coralia_final_defeated = false
	subject17_defeated = false
	ending_reached = ""
	unlocked_seals.clear()
	opened_shortcuts.clear()
	is_at_bench = false
	for k in CHARM_ORDER:
		unlocked_charms[k] = false
		charms[k] = false
	equipped_charms.clear()
	boss_defeated = {
		"ch_01_wave": false,
		"ch_02_clock": false,
		"ch_03_signal": false,
		"z01_nautilarch": false,
		"z04_coralia_1": false,
		"z05_pelagia": false,
		"z08_subject17": false,
		"z08_aurel": false,
		"z09_nerea": false,
		"z13_coralia_2": false,
		"z13_orkanos": false,
	}
	boss_intro_seen = {
		"ch_01_wave": false,
		"ch_02_clock": false,
		"ch_03_signal": false,
		"z01_nautilarch": false,
		"z04_coralia_1": false,
		"z05_pelagia": false,
		"z08_subject17": false,
		"z08_aurel": false,
		"z09_nerea": false,
		"z13_coralia_2": false,
		"z13_orkanos": false,
	}
	cutscenes_seen.clear()
	unlocked_weapons = ["rapier"]
	equipped_weapon = "rapier"
	unlocked_lanterns = ["glass_lantern"]
	equipped_lantern = "glass_lantern"
	unlocked_cloaks = ["wet_robe"]
	equipped_cloak = "wet_robe"
	read_memory_pages.clear()
	visited_rooms.clear()
	broken_walls.clear()
	slot_expansions.clear()
	respawn_room_id = "z00_01"
	respawn_spawn_name = "DefaultSpawn"
	current_room_id = "z00_01"
	chapter_intro_shown = false
	last_banner_chapter = 0
	stats_changed.emit()
	for k in CHARM_ORDER:
		charm_changed.emit(k, false)
	state_banner_changed.emit("", "", false)
	boss_stats_changed.emit("", 0.0, 1.0, false)


func enable_graybox_mode() -> void:
	abilities["wave_dash"] = true
	has_tide_dash = true
	for k in CHARM_ORDER:
		unlocked_charms[k] = false
		charms[k] = false
	equipped_charms.clear()
	reset_run_stats()
	for k in CHARM_ORDER:
		charm_changed.emit(k, false)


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
	if ability_id == "wave_dash":
		has_tide_dash = true
	elif ability_id == "light_glide":
		has_jellyfish_glide = true
	ability_unlocked.emit(ability_id)
	stats_changed.emit()
	save_game()


func unlock_tide_dash() -> void:
	has_tide_dash = true
	unlock_ability("wave_dash")


func unlock_jellyfish_glide() -> void:
	has_jellyfish_glide = true
	unlock_ability("light_glide")


func unlock_buoyancy_leap() -> void:
	has_buoyancy_leap = true
	unlock_ability("air_leap")


func unlock_whale_sonar() -> void:
	has_whale_sonar = true
	unlock_ability("pulse_echo")


func awaken_truth() -> void:
	if not truth_awakened:
		truth_awakened = true
		stats_changed.emit()
		save_game()


func unlock_resonance_fork() -> void:
	if not has_resonance_fork:
		has_resonance_fork = true
		acquisition_banner_requested.emit("유물", "공명 음차", "오르카노스의 노래에 진심으로 응답하는 심해의 조율 음차")
		stats_changed.emit()
		save_game()


func mark_kyle_confessed() -> void:
	if not kyle_confessed:
		kyle_confessed = true
		stats_changed.emit()
		save_game()


func mark_coralia_final_defeated() -> void:
	var changed := false
	if not coralia_final_defeated:
		coralia_final_defeated = true
		changed = true
	if not bool(boss_defeated.get("z13_coralia_2", false)):
		boss_defeated["z13_coralia_2"] = true
		changed = true
	if changed:
		stats_changed.emit()
		save_game()


func mark_subject17_defeated() -> void:
	var changed := false
	if not subject17_defeated:
		subject17_defeated = true
		changed = true
	if not bool(boss_defeated.get("z08_subject17", false)):
		boss_defeated["z08_subject17"] = true
		changed = true
	if changed:
		stats_changed.emit()
		save_game()


func record_ending(ending_id: String) -> void:
	if ending_id != "":
		ending_reached = ending_id
		stats_changed.emit()
		save_game()


func is_final_seal_open() -> bool:
	return (
		is_seal_unlocked("seal_1_lullaby")
		and is_seal_unlocked("seal_2_hymn")
		and is_seal_unlocked("seal_3_dirge")
	)


func unlock_seal(seal_id: String) -> bool:
	if seal_id == "":
		return false
	if seal_id in unlocked_seals:
		return false
	unlocked_seals.append(seal_id)
	seal_unlocked.emit(seal_id)
	stats_changed.emit()
	save_game()
	return true


func is_seal_unlocked(seal_id: String) -> bool:
	return seal_id in unlocked_seals


func get_unlocked_seal_count() -> int:
	return unlocked_seals.size()


func open_shortcut(shortcut_id: String) -> bool:
	if shortcut_id == "":
		return false
	if shortcut_id in opened_shortcuts:
		return false
	opened_shortcuts.append(shortcut_id)
	shortcut_opened.emit(shortcut_id)
	stats_changed.emit()
	save_game()
	return true


func is_shortcut_opened(shortcut_id: String) -> bool:
	return shortcut_id in opened_shortcuts


func get_charm_cost(charm_id: String) -> int:
	var def: Dictionary = CHARM_DEFS.get(charm_id, {})
	return int(def.get("cost", 1))


func get_used_charm_slots() -> int:
	var total := 0
	for cid in equipped_charms:
		total += get_charm_cost(cid)
	return total


func is_charm_unlocked(charm_id: String) -> bool:
	return bool(unlocked_charms.get(charm_id, false))


func is_charm_equipped(charm_id: String) -> bool:
	return charm_id in equipped_charms


func _sync_charm_mirror() -> void:
	for k in CHARM_ORDER:
		charms[k] = k in equipped_charms


func unlock_charm(charm_id: String, auto_equip: bool = true) -> void:
	if not CHARM_DEFS.has(charm_id):
		return
	unlocked_charms[charm_id] = true
	if auto_equip:
		equip_charm(charm_id)
	else:
		save_game()


func equip_charm(charm_id: String) -> bool:
	if not CHARM_DEFS.has(charm_id):
		return false
	if not is_charm_unlocked(charm_id):
		return false
	if charm_id in equipped_charms:
		return true
	var cost := get_charm_cost(charm_id)
	if get_used_charm_slots() + cost > max_charm_slots:
		return false
	equipped_charms.append(charm_id)
	_sync_charm_mirror()
	charm_changed.emit(charm_id, true)
	stats_changed.emit()
	save_game()
	return true


func unequip_charm(charm_id: String) -> bool:
	var idx := equipped_charms.find(charm_id)
	if idx == -1:
		return false
	equipped_charms.remove_at(idx)
	_sync_charm_mirror()
	charm_changed.emit(charm_id, false)
	stats_changed.emit()
	save_game()
	return true


func toggle_charm(charm_id: String) -> bool:
	if is_charm_equipped(charm_id):
		return unequip_charm(charm_id)
	return equip_charm(charm_id)


func expand_charm_slots(expansion_id: String, amount: int = 1) -> bool:
	if expansion_id != "" and expansion_id in slot_expansions:
		return false
	if expansion_id != "":
		slot_expansions.append(expansion_id)
	max_charm_slots = mini(MAX_CHARM_SLOTS_CAP, max_charm_slots + maxi(1, amount))
	stats_changed.emit()
	save_game()
	return true


func is_slot_expansion_collected(expansion_id: String) -> bool:
	return expansion_id in slot_expansions


func unlock_all_charms_for_test() -> void:
	for k in CHARM_ORDER:
		unlocked_charms[k] = true
	stats_changed.emit()


func mark_wall_broken(wall_id: String) -> void:
	if wall_id == "":
		return
	if wall_id not in broken_walls:
		broken_walls.append(wall_id)
		save_game()


func is_wall_broken(wall_id: String) -> bool:
	return wall_id in broken_walls


func mark_room_visited(room_id: String) -> void:
	if room_id == "":
		return
	if room_id not in visited_rooms:
		visited_rooms.append(room_id)
		room_visited.emit(room_id)


func is_room_visited(room_id: String) -> bool:
	return room_id in visited_rooms


func mark_boss_defeated(boss_id: String) -> void:
	boss_defeated[boss_id] = true
	save_game()


func is_boss_defeated(boss_id: String) -> bool:
	return bool(boss_defeated.get(boss_id, false))


func mark_boss_intro_seen(boss_id: String) -> void:
	if boss_id == "":
		return
	boss_intro_seen[boss_id] = true
	save_game()


func is_boss_intro_seen(boss_id: String) -> bool:
	return bool(boss_intro_seen.get(boss_id, false))


func mark_cutscene_seen(cutscene_id: String) -> void:
	if cutscene_id == "":
		return
	if cutscene_id not in cutscenes_seen:
		cutscenes_seen.append(cutscene_id)
		save_game()


func is_cutscene_seen(cutscene_id: String) -> bool:
	return cutscene_id in cutscenes_seen


func is_weapon_unlocked(weapon_id: String) -> bool:
	return weapon_id in unlocked_weapons


func unlock_weapon(weapon_id: String, auto_equip: bool = true) -> void:
	if not WeaponData.WEAPONS.has(weapon_id):
		return
	if weapon_id not in unlocked_weapons:
		unlocked_weapons.append(weapon_id)
	if auto_equip:
		equip_weapon(weapon_id)
	else:
		save_game()


func equip_weapon(weapon_id: String) -> bool:
	if not WeaponData.WEAPONS.has(weapon_id) or not is_weapon_unlocked(weapon_id):
		return false
	equipped_weapon = weapon_id
	equipment_changed.emit("weapon", weapon_id)
	stats_changed.emit()
	save_game()
	return true


func cycle_weapon(dir: int = 1) -> String:
	if unlocked_weapons.size() <= 1:
		return equipped_weapon
	var idx := unlocked_weapons.find(equipped_weapon)
	if idx == -1:
		idx = 0
	var next_idx := (idx + dir + unlocked_weapons.size()) % unlocked_weapons.size()
	var next_id := unlocked_weapons[next_idx]
	equip_weapon(next_id)
	return next_id


func is_lantern_unlocked(lantern_id: String) -> bool:
	return lantern_id in unlocked_lanterns


func unlock_lantern(lantern_id: String, auto_equip: bool = false) -> void:
	if not WeaponData.LANTERNS.has(lantern_id):
		return
	if lantern_id not in unlocked_lanterns:
		unlocked_lanterns.append(lantern_id)
	if auto_equip:
		equip_lantern(lantern_id)
	else:
		save_game()


func equip_lantern(lantern_id: String) -> bool:
	if not WeaponData.LANTERNS.has(lantern_id) or not is_lantern_unlocked(lantern_id):
		return false
	equipped_lantern = lantern_id
	equipment_changed.emit("lantern", lantern_id)
	stats_changed.emit()
	save_game()
	return true


func is_cloak_unlocked(cloak_id: String) -> bool:
	return cloak_id in unlocked_cloaks


func unlock_cloak(cloak_id: String, auto_equip: bool = false) -> void:
	if not WeaponData.CLOAKS.has(cloak_id):
		return
	if cloak_id not in unlocked_cloaks:
		unlocked_cloaks.append(cloak_id)
	if auto_equip:
		equip_cloak(cloak_id)
	else:
		save_game()


func equip_cloak(cloak_id: String) -> bool:
	if not WeaponData.CLOAKS.has(cloak_id) or not is_cloak_unlocked(cloak_id):
		return false
	equipped_cloak = cloak_id
	equipment_changed.emit("cloak", cloak_id)
	stats_changed.emit()
	save_game()
	return true


func unlock_all_equipment_for_test() -> void:
	unlocked_weapons = WeaponData.WEAPON_ORDER.duplicate()
	unlocked_lanterns = WeaponData.LANTERN_ORDER.duplicate()
	unlocked_cloaks = WeaponData.CLOAK_ORDER.duplicate()
	stats_changed.emit()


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


func save_game(slot: int = -1) -> void:
	var target_slot := active_slot if slot < 1 else clampi(slot, 1, MAX_SLOTS)
	var payload := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"max_hp": max_hp,
		"max_charm_slots": max_charm_slots,
		"abilities": abilities,
		"has_tide_dash": has_tide_dash,
		"has_jellyfish_glide": has_jellyfish_glide,
		"has_buoyancy_leap": has_buoyancy_leap,
		"has_whale_sonar": has_whale_sonar,
		"truth_awakened": truth_awakened,
		"has_resonance_fork": has_resonance_fork,
		"kyle_confessed": kyle_confessed,
		"coralia_final_defeated": coralia_final_defeated,
		"subject17_defeated": subject17_defeated,
		"ending_reached": ending_reached,
		"unlocked_seals": unlocked_seals,
		"opened_shortcuts": opened_shortcuts,
		"unlocked_charms": unlocked_charms,
		"equipped_charms": equipped_charms,
		"unlocked_weapons": unlocked_weapons,
		"equipped_weapon": equipped_weapon,
		"unlocked_lanterns": unlocked_lanterns,
		"equipped_lantern": equipped_lantern,
		"unlocked_cloaks": unlocked_cloaks,
		"equipped_cloak": equipped_cloak,
		"boss_defeated": boss_defeated,
		"boss_intro_seen": boss_intro_seen,
		"cutscenes_seen": cutscenes_seen,
		"read_memory_pages": read_memory_pages,
		"visited_rooms": visited_rooms,
		"broken_walls": broken_walls,
		"slot_expansions": slot_expansions,
		"respawn_room_id": respawn_room_id,
		"respawn_spawn_name": respawn_spawn_name,
	}
	var file := FileAccess.open(get_slot_path(target_slot), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()


func load_game(slot: int = -1) -> bool:
	var target_slot := active_slot if slot < 1 else clampi(slot, 1, MAX_SLOTS)
	active_slot = target_slot
	var path := get_slot_path(target_slot)
	if not FileAccess.file_exists(path):
		return false
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	_apply_save_dict(parsed)
	return true


func _apply_save_dict(parsed: Dictionary) -> void:
	max_hp = int(parsed.get("max_hp", 5))
	hp = max_hp
	energy = 33.0
	max_charm_slots = clampi(int(parsed.get("max_charm_slots", 3)), 3, MAX_CHARM_SLOTS_CAP)

	var saved_abilities = parsed.get("abilities", {})
	if saved_abilities is Dictionary:
		for k in abilities.keys():
			abilities[k] = bool(saved_abilities.get(k, false))
	has_tide_dash = bool(parsed.get("has_tide_dash", abilities.get("wave_dash", false)))
	if has_tide_dash:
		abilities["wave_dash"] = true
	has_jellyfish_glide = bool(parsed.get("has_jellyfish_glide", abilities.get("light_glide", false)))
	if has_jellyfish_glide:
		abilities["light_glide"] = true
	has_buoyancy_leap = bool(parsed.get("has_buoyancy_leap", abilities.get("air_leap", false)))
	if has_buoyancy_leap:
		abilities["air_leap"] = true
	has_whale_sonar = bool(parsed.get("has_whale_sonar", abilities.get("pulse_echo", false)))
	if has_whale_sonar:
		abilities["pulse_echo"] = true
	truth_awakened = bool(parsed.get("truth_awakened", false))
	has_resonance_fork = bool(parsed.get("has_resonance_fork", false))
	kyle_confessed = bool(parsed.get("kyle_confessed", false))
	coralia_final_defeated = bool(parsed.get("coralia_final_defeated", false))
	subject17_defeated = bool(parsed.get("subject17_defeated", false))
	ending_reached = str(parsed.get("ending_reached", ""))

	unlocked_seals.clear()
	var saved_seals = parsed.get("unlocked_seals", [])
	if saved_seals is Array:
		for s in saved_seals:
			var ss := str(s)
			if ss != "" and ss not in unlocked_seals:
				unlocked_seals.append(ss)

	opened_shortcuts.clear()
	var saved_sc = parsed.get("opened_shortcuts", [])
	if saved_sc is Array:
		for sc in saved_sc:
			var scs := str(sc)
			if scs != "" and scs not in opened_shortcuts:
				opened_shortcuts.append(scs)

	for k in CHARM_ORDER:
		unlocked_charms[k] = false
	equipped_charms.clear()

	if parsed.has("unlocked_charms"):
		var saved_u = parsed.get("unlocked_charms", {})
		if saved_u is Dictionary:
			for k in CHARM_ORDER:
				unlocked_charms[k] = bool(saved_u.get(k, false))
		var saved_e = parsed.get("equipped_charms", [])
		if saved_e is Array:
			for cid in saved_e:
				var s := str(cid)
				if CHARM_DEFS.has(s) and unlocked_charms.get(s, false) and s not in equipped_charms:
					if get_used_charm_slots() + get_charm_cost(s) <= max_charm_slots:
						equipped_charms.append(s)
	elif parsed.has("charms"):
		var legacy_c = parsed.get("charms", {})
		if legacy_c is Dictionary:
			for k in CHARM_ORDER:
				if bool(legacy_c.get(k, false)):
					unlocked_charms[k] = true
					if get_used_charm_slots() + get_charm_cost(k) <= max_charm_slots:
						equipped_charms.append(k)
	_sync_charm_mirror()

	# Equipment (v4 with v3 backward-compatible defaults)
	unlocked_weapons = ["rapier"]
	var saved_wpns = parsed.get("unlocked_weapons", [])
	if saved_wpns is Array:
		for w in saved_wpns:
			var ws := str(w)
			if WeaponData.WEAPONS.has(ws) and ws not in unlocked_weapons:
				unlocked_weapons.append(ws)
	var eq_w := str(parsed.get("equipped_weapon", "rapier"))
	equipped_weapon = eq_w if eq_w in unlocked_weapons else "rapier"

	unlocked_lanterns = ["glass_lantern"]
	var saved_lants = parsed.get("unlocked_lanterns", [])
	if saved_lants is Array:
		for l in saved_lants:
			var ls := str(l)
			if WeaponData.LANTERNS.has(ls) and ls not in unlocked_lanterns:
				unlocked_lanterns.append(ls)
	var eq_l := str(parsed.get("equipped_lantern", "glass_lantern"))
	equipped_lantern = eq_l if eq_l in unlocked_lanterns else "glass_lantern"

	unlocked_cloaks = ["wet_robe"]
	var saved_cloaks = parsed.get("unlocked_cloaks", [])
	if saved_cloaks is Array:
		for c in saved_cloaks:
			var cs := str(c)
			if WeaponData.CLOAKS.has(cs) and cs not in unlocked_cloaks:
				unlocked_cloaks.append(cs)
	var eq_c := str(parsed.get("equipped_cloak", "wet_robe"))
	equipped_cloak = eq_c if eq_c in unlocked_cloaks else "wet_robe"

	var saved_bosses = parsed.get("boss_defeated", {})
	if saved_bosses is Dictionary:
		for k in boss_defeated.keys():
			boss_defeated[k] = bool(saved_bosses.get(k, false))

	var saved_intros = parsed.get("boss_intro_seen", {})
	for k in boss_intro_seen.keys():
		boss_intro_seen[k] = bool(saved_intros.get(k, false)) if saved_intros is Dictionary else false

	cutscenes_seen.clear()
	var saved_cutscenes = parsed.get("cutscenes_seen", [])
	if saved_cutscenes is Array:
		for cs in saved_cutscenes:
			var cid := str(cs)
			if cid != "" and cid not in cutscenes_seen:
				cutscenes_seen.append(cid)

	read_memory_pages.clear()
	var saved_pages = parsed.get("read_memory_pages", [])
	if saved_pages is Array:
		for p in saved_pages:
			read_memory_pages.append(str(p))

	visited_rooms.clear()
	var saved_visited = parsed.get("visited_rooms", [])
	if saved_visited is Array:
		for r in saved_visited:
			var rid := str(r)
			if rid != "" and rid not in visited_rooms:
				visited_rooms.append(rid)

	broken_walls.clear()
	var saved_walls = parsed.get("broken_walls", [])
	if saved_walls is Array:
		for w in saved_walls:
			var wid := str(w)
			if wid != "" and wid not in broken_walls:
				broken_walls.append(wid)

	slot_expansions.clear()
	var saved_exp = parsed.get("slot_expansions", [])
	if saved_exp is Array:
		for ex in saved_exp:
			var eid := str(ex)
			if eid != "" and eid not in slot_expansions:
				slot_expansions.append(eid)

	respawn_room_id = str(parsed.get("respawn_room_id", "ch01_01"))
	respawn_spawn_name = str(parsed.get("respawn_spawn_name", "DefaultSpawn"))

	stats_changed.emit()
	for k in CHARM_ORDER:
		charm_changed.emit(k, is_charm_equipped(k))
	equipment_changed.emit("weapon", equipped_weapon)
	equipment_changed.emit("lantern", equipped_lantern)
	equipment_changed.emit("cloak", equipped_cloak)
