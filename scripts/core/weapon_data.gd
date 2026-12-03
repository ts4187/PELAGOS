extends RefCounted
class_name WeaponData

## Gothic Pixel Equipment Data Table for Phase 4-1.6:
## - 5 Right-hand Weapons (rapier, dagger, greatsword, axe, hammer)
## - 3 Left-hand Lanterns (glass_lantern, brass_clock_lantern, moon_ward_lantern)
## - 3 Cloaks (wet_robe, corridor_coat, mist_mantle)

const WEAPON_ORDER: Array[String] = ["rapier", "dagger", "greatsword", "axe", "hammer"]
const LANTERN_ORDER: Array[String] = ["glass_lantern", "brass_clock_lantern", "moon_ward_lantern"]
const CLOAK_ORDER: Array[String] = ["wet_robe", "corridor_coat", "mist_mantle"]

const WEAPONS := {
	"rapier": {
		"id": "rapier",
		"name": "세검 · 물결의 바늘",
		"summary": "균형 잡힌 찌르기 · 빠른 반응",
		"damage": 24.0,
		"startup": 0.03,
		"cooldown": 0.26,
		"reach_mult": 1.00,
		"knockback_mult": 1.0,
		"hitstop_ms": 30,
		"double_hit": false,
		"shield_break": false,
		"shockwave": false,
		"sheet_row": 0,
		"icon": "res://assets/ui/gothic_hud/icon_rapier.png",
		"slash_tex": "res://assets/vfx/pixel_slash_rapier.png",
		"swing_sfx": "wpn_rapier_swing",
		"hit_sfx": "wpn_rapier_hit",
	},
	"dagger": {
		"id": "dagger",
		"name": "쌍단검 · 잔파의 이빨",
		"summary": "초고속 2연타 (14×2) · 0.08초 후속타",
		"damage": 14.0,
		"startup": 0.02,
		"cooldown": 0.20,
		"reach_mult": 0.78,
		"knockback_mult": 0.65,
		"hitstop_ms": 20,
		"double_hit": true,
		"shield_break": false,
		"shockwave": false,
		"sheet_row": 1,
		"icon": "res://assets/ui/gothic_hud/icon_dagger.png",
		"slash_tex": "res://assets/vfx/pixel_slash_dagger.png",
		"swing_sfx": "wpn_rapier_swing",
		"hit_sfx": "wpn_dagger_hit",
	},
	"greatsword": {
		"id": "greatsword",
		"name": "대검 · 멈춘 시계의 추",
		"summary": "피해 42 · 사거리 ×1.40 광역 베기 · 강한 넉백",
		"damage": 42.0,
		"startup": 0.08,
		"cooldown": 0.48,
		"reach_mult": 1.40,
		"knockback_mult": 1.8,
		"hitstop_ms": 55,
		"double_hit": false,
		"shield_break": false,
		"shockwave": false,
		"sheet_row": 2,
		"icon": "res://assets/ui/gothic_hud/icon_greatsword.png",
		"slash_tex": "res://assets/vfx/pixel_slash_greatsword.png",
		"swing_sfx": "wpn_great_swing",
		"hit_sfx": "wpn_great_hit",
	},
	"axe": {
		"id": "axe",
		"name": "전투 도끼 · 파도 가르기",
		"summary": "피해 36 · 방패 100% 관통 및 1.5초 파쇄",
		"damage": 36.0,
		"startup": 0.07,
		"cooldown": 0.42,
		"reach_mult": 1.15,
		"knockback_mult": 1.35,
		"hitstop_ms": 45,
		"double_hit": false,
		"shield_break": true,
		"shockwave": false,
		"sheet_row": 3,
		"icon": "res://assets/ui/gothic_hud/icon_axe.png",
		"slash_tex": "res://assets/vfx/pixel_slash_axe.png",
		"swing_sfx": "wpn_great_swing",
		"hit_sfx": "wpn_axe_hit",
	},
	"hammer": {
		"id": "hammer",
		"name": "전투 망치 · 심장박동의 종",
		"summary": "피해 48 · 반경 96px 충격파(18) + 0.9초 기절",
		"damage": 48.0,
		"startup": 0.10,
		"cooldown": 0.56,
		"reach_mult": 1.10,
		"knockback_mult": 1.65,
		"hitstop_ms": 60,
		"double_hit": false,
		"shield_break": false,
		"shockwave": true,
		"sheet_row": 4,
		"icon": "res://assets/ui/gothic_hud/icon_hammer.png",
		"slash_tex": "res://assets/vfx/pixel_slash_hammer.png",
		"swing_sfx": "wpn_great_swing",
		"hit_sfx": "wpn_hammer_slam",
	},
}

const LANTERNS := {
	"glass_lantern": {
		"id": "glass_lantern",
		"name": "유리 등불",
		"summary": "따뜻한 호박빛 기본 등불 · 안정된 빛탄",
		"sheet_row": 0,
		"light_color": Color(0.95, 0.72, 0.40, 1.0),
		"icon": "res://assets/ui/gothic_hud/icon_lantern_glass.png",
	},
	"brass_clock_lantern": {
		"id": "brass_clock_lantern",
		"name": "황동 시계 등불",
		"summary": "2장 보스 격파 기념 · 황금빛 잔광",
		"sheet_row": 1,
		"light_color": Color(0.96, 0.78, 0.44, 1.0),
		"icon": "res://assets/ui/gothic_hud/icon_lantern_brass.png",
	},
	"moon_ward_lantern": {
		"id": "moon_ward_lantern",
		"name": "달빛 병동 등불",
		"summary": "3장 보스 격파 기념 · 창백한 은청빛",
		"sheet_row": 2,
		"light_color": Color(0.76, 0.88, 0.96, 1.0),
		"icon": "res://assets/ui/gothic_hud/icon_lantern_moon.png",
	},
}

const CLOAKS := {
	"wet_robe": {
		"id": "wet_robe",
		"name": "젖은 순례복",
		"summary": "첫 번째 레인의 물기를 머금은 어두운 외투",
		"sheet": "res://assets/sprites/player_gothic/cloak_wet_robe.png",
		"icon": "res://assets/ui/gothic_hud/icon_cloak_wet.png",
	},
	"corridor_coat": {
		"id": "corridor_coat",
		"name": "회랑 외투",
		"summary": "멈춘 시계탑의 먼지를 견디는 두꺼운 외투",
		"sheet": "res://assets/sprites/player_gothic/cloak_corridor_coat.png",
		"icon": "res://assets/ui/gothic_hud/icon_cloak_coat.png",
	},
	"mist_mantle": {
		"id": "mist_mantle",
		"name": "안개 망토",
		"summary": "병동의 찬 공기를 가르는 은빛 테두리 망토",
		"sheet": "res://assets/sprites/player_gothic/cloak_mist_mantle.png",
		"icon": "res://assets/ui/gothic_hud/icon_cloak_mist.png",
	},
}


static func get_weapon(weapon_id: String) -> Dictionary:
	return WEAPONS.get(weapon_id, WEAPONS["rapier"])


static func get_lantern(lantern_id: String) -> Dictionary:
	return LANTERNS.get(lantern_id, LANTERNS["glass_lantern"])


static func get_cloak(cloak_id: String) -> Dictionary:
	return CLOAKS.get(cloak_id, CLOAKS["wet_robe"])
