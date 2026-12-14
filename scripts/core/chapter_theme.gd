extends Node

## All 8 chapters emotional color-temperature palettes & glow settings.
## Matches 기획/실루엣 빛의 레인/8챕터 팔레트 및 3장 ECG 가이드.md verbatim.

signal theme_changed(chapter: int)

const CHAPTER_PALETTES := {
	1: {
		"name": "균열된 유리 회랑",
		"sky_top": Color("395F68"),
		"sky_bottom": Color("97C4C1"),
		"fog": Color("567F85"),
		"silhouette": Color("080E14"),
		"silhouette_mid": Color("152930"),
		"water_tint": Color("1A393E"),
		"lane_core": Color("9EF5F8"),
		"lane_glow": Color("84C5BF"),
		"player_core": Color("E8FFFF"),
		"bullet_primary": Color("FA7066"),
		"bullet_secondary": Color("73F0F5"),
		"telegraph": Color(0.980, 0.439, 0.400, 0.28),
		"glow_intensity": 0.65,
		"glow_hdr_threshold": 0.92,
	},
	2: {
		"name": "발광 산호 정원",
		"sky_top": Color("121C2B"),
		"sky_bottom": Color("2E4156"),
		"fog": Color("223247"),
		"silhouette": Color("060A10"),
		"silhouette_mid": Color("152030"),
		"water_tint": Color("111B29"),
		"lane_core": Color("8CC8F5"),
		"lane_glow": Color("4E7FA8"),
		"player_core": Color("DCEEFF"),
		"bullet_primary": Color("F5A64A"),
		"bullet_secondary": Color("64B5F6"),
		"telegraph": Color(0.961, 0.651, 0.290, 0.30),
		"glow_intensity": 0.72,
		"glow_hdr_threshold": 0.90,
	},
	3: {
		"name": "거대 고래 뼈 묘지",
		"sky_top": Color("1B132E"),
		"sky_bottom": Color("322B52"),
		"fog": Color("2F3451"),
		"silhouette": Color("080712"),
		"silhouette_mid": Color("1E1D36"),
		"water_tint": Color("1A1D33"),
		"lane_core": Color("9CF7FF"),
		"lane_glow": Color("8B6BFF"),
		"player_core": Color("FFD27D"),
		"bullet_primary": Color("FF2E97"),
		"bullet_secondary": Color("4DF4FF"),
		"telegraph": Color(1.000, 0.180, 0.592, 0.34),
		"glow_intensity": 0.82,
		"glow_hdr_threshold": 0.88,
	},
	4: {
		"name": "내일로 이어지는 맥박",
		"sky_top": Color("09181D"),
		"sky_bottom": Color("23474D"),
		"fog": Color("173238"),
		"silhouette": Color("050C0F"),
		"silhouette_mid": Color("10242A"),
		"water_tint": Color("0D2024"),
		"lane_core": Color("7CF5DC"),
		"lane_glow": Color("3BA89A"),
		"player_core": Color("FFE8B6"),
		"bullet_primary": Color("F04458"),
		"bullet_secondary": Color("FFD166"),
		"telegraph": Color(0.941, 0.267, 0.345, 0.32),
		"glow_intensity": 0.78,
		"glow_hdr_threshold": 0.90,
	},
	5: {
		"name": "봉투를 여는 날",
		"sky_top": Color("16141C"),
		"sky_bottom": Color("342B3E"),
		"fog": Color("262030"),
		"silhouette": Color("08070B"),
		"silhouette_mid": Color("1B1724"),
		"water_tint": Color("15121D"),
		"lane_core": Color("C4A3FF"),
		"lane_glow": Color("7C5CBF"),
		"player_core": Color("F5E6FF"),
		"bullet_primary": Color("FF4760"),
		"bullet_secondary": Color("B57BFF"),
		"telegraph": Color(1.000, 0.278, 0.376, 0.32),
		"glow_intensity": 0.76,
		"glow_hdr_threshold": 0.90,
	},
	6: {
		"name": "하루의 여력",
		"sky_top": Color("362138"),
		"sky_bottom": Color("C7826E"),
		"fog": Color("7A4E5D"),
		"silhouette": Color("120B14"),
		"silhouette_mid": Color("2A1A2C"),
		"water_tint": Color("2C1B28"),
		"lane_core": Color("FFD08A"),
		"lane_glow": Color("E88D67"),
		"player_core": Color("FFF2C6"),
		"bullet_primary": Color("E85454"),
		"bullet_secondary": Color("FFF099"),
		"telegraph": Color(0.910, 0.329, 0.329, 0.28),
		"glow_intensity": 0.68,
		"glow_hdr_threshold": 0.92,
	},
	7: {
		"name": "함께 걷는 복도",
		"sky_top": Color("1F3B36"),
		"sky_bottom": Color("8EB59B"),
		"fog": Color("527C6E"),
		"silhouette": Color("0A1412"),
		"silhouette_mid": Color("182C27"),
		"water_tint": Color("1B322C"),
		"lane_core": Color("B8F2D8"),
		"lane_glow": Color("7CC4A8"),
		"player_core": Color("FFF5D6"),
		"bullet_primary": Color("E87254"),
		"bullet_secondary": Color("7AF0F5"),
		"telegraph": Color(0.910, 0.447, 0.329, 0.28),
		"glow_intensity": 0.64,
		"glow_hdr_threshold": 0.92,
	},
	8: {
		"name": "다음 레인의 아침",
		"sky_top": Color("3D6A8A"),
		"sky_bottom": Color("F2DFBA"),
		"fog": Color("98BFC7"),
		"silhouette": Color("0B131C"),
		"silhouette_mid": Color("1E3342"),
		"water_tint": Color("274759"),
		"lane_core": Color("FFF3C4"),
		"lane_glow": Color("B8E6F5"),
		"player_core": Color("FFFFFF"),
		"bullet_primary": Color("FF7866"),
		"bullet_secondary": Color("FFE082"),
		"telegraph": Color(1.000, 0.471, 0.400, 0.26),
		"glow_intensity": 0.70,
		"glow_hdr_threshold": 0.94,
	},
}

var current_chapter: int = 1


func get_palette(chapter: int = -1) -> Dictionary:
	var ch := current_chapter if chapter < 1 else clampi(chapter, 1, 8)
	return CHAPTER_PALETTES.get(ch, CHAPTER_PALETTES[1])


func set_current_chapter(chapter: int) -> void:
	var clamped := clampi(chapter, 1, 8)
	if current_chapter != clamped:
		current_chapter = clamped
		theme_changed.emit(current_chapter)


func get_chapter_count() -> int:
	return CHAPTER_PALETTES.size()
