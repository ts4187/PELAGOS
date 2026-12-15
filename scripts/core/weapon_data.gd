extends RefCounted
class_name WeaponData

## Gothic Pixel Equipment Data Table for Phase 4-1.6:
## - 5 Right-hand Weapons (rapier, dagger, greatsword, axe, hammer)
## - 3 Left-hand Lanterns (glass_lantern, brass_clock_lantern, moon_ward_lantern)
## - 3 Cloaks (wet_robe, corridor_coat, mist_mantle)

const WEAPON_ORDER: Array[String] = ["rapier", "dagger", "greatsword", "axe", "hammer"]
const LANTERN_ORDER: Array[String] = ["glass_lantern", "brass_clock_lantern", "moon_ward_lantern"]
const CLOAK_ORDER: Array[String] = ["wet_robe", "corridor_coat", "mist_mantle"]

# 무기 모으기(차지) 공통 완료 시간(초) — 7-3 인계서 §4-1 확정
const CHARGE_TIME := 0.65

const WEAPONS := {
	"rapier": {
		"id": "rapier",
		"name": "작살 세검 · 조류의 바늘",
		"summary": "균형 잡힌 찌르기 · 빠른 반응 · 심해 순례자의 표준 작살검",
		"damage": 24.0,
		"energy_gain": 12,
		"charge_damage": [30, 20],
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
		"name": "산호 쌍단검 · 잔파의 이빨",
		"summary": "초고속 2연타 (10×2) · 0.08초 후속타 · 발광 산호를 깎아 만든 쌍날",
		"damage": 10.0,
		"energy_gain": 5,
		"charge_damage": [16, 28],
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
		"name": "선박 닻 대검 · 침몰선의 무게",
		"summary": "피해 42 · 사거리 ×1.40 광역 베기 · 강한 넉백",
		"damage": 42.0,
		"energy_gain": 18,
		"charge_damage": [38, 38],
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
		"name": "수압 도끼 · 갑각 가르기",
		"summary": "피해 36 · 방패 100% 관통 및 1.5초 파쇄",
		"damage": 36.0,
		"energy_gain": 16,
		"charge_damage": [40, 24],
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
		"name": "심해종 망치 · 레비아탄의 종",
		"summary": "피해 48 · 반경 96px 충격파(18) + 0.9초 기절",
		"damage": 48.0,
		"energy_gain": 20,
		"charge_damage": [56, 30],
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
		"name": "심해 황동 등불",
		"summary": "따뜻한 호박빛 기본 등불 · 고래 기름으로 타오르는 안정된 빛탄",
		"sheet_row": 0,
		"light_color": Color(0.95, 0.72, 0.40, 1.0),
		"icon": "res://assets/ui/gothic_hud/icon_lantern_glass.png",
	},
	"brass_clock_lantern": {
		"id": "brass_clock_lantern",
		"name": "공명 황금 등불",
		"summary": "2구역 봉인 기념 · 발광 산호를 비추는 황금빛 공명 등불",
		"sheet_row": 1,
		"light_color": Color(0.96, 0.78, 0.44, 1.0),
		"icon": "res://assets/ui/gothic_hud/icon_lantern_brass.png",
	},
	"moon_ward_lantern": {
		"id": "moon_ward_lantern",
		"name": "진주 달빛 등불",
		"summary": "3구역 봉인 기념 · 무광의 해구를 밝히는 진주빛 등불",
		"sheet_row": 2,
		"light_color": Color(0.76, 0.88, 0.96, 1.0),
		"icon": "res://assets/ui/gothic_hud/icon_lantern_moon.png",
	},
}

const CLOAKS := {
	"wet_robe": {
		"id": "wet_robe",
		"name": "고래뼈 순례복",
		"summary": "균열된 유리 회랑의 물기를 견디는 깊은 청록 방수 로브",
		"sheet": "res://assets/sprites/player_gothic/cloak_wet_robe.png",
		"icon": "res://assets/ui/gothic_hud/icon_cloak_wet.png",
	},
	"corridor_coat": {
		"id": "corridor_coat",
		"name": "산호 정원 망토",
		"summary": "발광 산호의 포자를 튕겨내는 두꺼운 심해 외투",
		"sheet": "res://assets/sprites/player_gothic/cloak_corridor_coat.png",
		"icon": "res://assets/ui/gothic_hud/icon_cloak_coat.png",
	},
	"mist_mantle": {
		"id": "mist_mantle",
		"name": "심연의 각성 망토",
		"summary": "거대 고래 뼈 묘지의 한기를 가르는 진주 테두리 망토",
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
