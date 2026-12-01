# 기억의 레인 — 전 8챕터 통합 팔레트 & 3장 ECG 비주얼 가이드

- **기준 문서:** `기획/실루엣 빛의 레인/아트 디렉션 설계서.md`, `기획/실루엣 빛의 레인/1장 비주얼 가이드.md`, `기획/3단계 메트로배니아 코어/디자인 지시서.md`
- **기준 시안:** `시안/1장 물빛 전투 시안.jpg` (1장), `시안/3장 네온 심전도 전투 시안.jpg` (3장)
- **개발 적용 대상:** `scripts/core/chapter_theme.gd`, `scenes/rooms/Ch03PreviewRoom.tscn`, 2D `WorldEnvironment` & 셰이더

---

## 1. 전 8챕터 감정선 색온도 흐름 & 통합 팔레트 테이블

감정 곡선: **1장 맑은 아침 물빛 → 2~5장 어두운 네온·심전도 펄스 → 6~8장 노을에서 열린 아침빛**
모든 챕터에서 **적 탄환은 순백 코어(`#FFFFFF`) + 대비 네온 테두리(배경 명도 대비 ≥ 4.5:1)**를 유지하며, **실루엣(`silhouette`)**은 배경 대비 명확한 암부를 유지합니다. (1장 수치는 `1장 비주얼 가이드.md`와 100% 동일)

### 1-1. 배경 · 대기 · 실루엣 팔레트 (HEX)

| 장 | 구역명 / 모티프 | `sky_top` | `sky_bottom` | `fog` | `silhouette` | `silhouette_mid` | `water_tint` |
| :---: | --- | :---: | :---: | :---: | :---: | :---: | :---: |
| **1장** | 첫 번째 레인 (아침 수영장) | `#395F68` | `#97C4C1` | `#567F85` | `#080E14` | `#152930` | `#1A393E` |
| **2장** | 멈춘 시계 (어둑한 복도) | `#121C2B` | `#2E4156` | `#223247` | `#060A10` | `#152030` | `#111B29` |
| **3장** | 끝나지 않은 검사 (안개 병원) | `#1B132E` | `#322B52` | `#2F3451` | `#080712` | `#1E1D36` | `#1A1D33` |
| **4장** | 내일로 이어지는 맥박 (새벽 병실) | `#09181D` | `#23474D` | `#173238` | `#050C0F` | `#10242A` | `#0D2024` |
| **5장** | 봉투를 여는 날 (결과지·책상) | `#16141C` | `#342B3E` | `#262030` | `#08070B` | `#1B1724` | `#15121D` |
| **6장** | 하루의 여력 (오후 창가 노을) | `#362138` | `#C7826E` | `#7A4E5D` | `#120B14` | `#2A1A2C` | `#2C1B28` |
| **7장** | 함께 걷는 복도 (가로수길) | `#1F3B36` | `#8EB59B` | `#527C6E` | `#0A1412` | `#182C27` | `#1B322C` |
| **8장** | 다음 레인의 아침 (열린 아침빛) | `#3D6A8A` | `#F2DFBA` | `#98BFC7` | `#0B131C` | `#1E3342` | `#274759` |

### 1-2. 발광 레인 · 코어 · 탄막 · Glow 강도 팔레트 (HEX & 수치)

| 장 | `lane_core` | `lane_glow` | `player_core` | `bullet_primary` | `bullet_secondary` | `telegraph` | `glow_intensity` | `glow_hdr_threshold` |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **1장** | `#9EF5F8` | `#84C5BF` | `#E8FFFF` | `#FA7066` | `#73F0F5` | `#FA7066` | `0.65` | `0.92` |
| **2장** | `#8CC8F5` | `#4E7FA8` | `#DCEEFF` | `#F5A64A` | `#64B5F6` | `#F5A64A` | `0.72` | `0.90` |
| **3장** | `#9CF7FF` | `#8B6BFF` | `#FFD27D` | `#FF2E97` | `#4DF4FF` | `#FF2E97` | `0.82` | `0.88` |
| **4장** | `#7CF5DC` | `#3BA89A` | `#FFE8B6` | `#F04458` | `#FFD166` | `#F04458` | `0.78` | `0.90` |
| **5장** | `#C4A3FF` | `#7C5CBF` | `#F5E6FF` | `#FF4760` | `#B57BFF` | `#FF4760` | `0.76` | `0.90` |
| **6장** | `#FFD08A` | `#E88D67` | `#FFF2C6` | `#E85454` | `#FFF099` | `#E85454` | `0.68` | `0.92` |
| **7장** | `#B8F2D8` | `#7CC4A8` | `#FFF5D6` | `#E87254` | `#7AF0F5` | `#E87254` | `0.64` | `0.92` |
| **8장** | `#FFF3C4` | `#B8E6F5` | `#FFFFFF` | `#FF7866` | `#FFE082` | `#FF7866` | `0.70` | `0.94` |

---

## 2. 개발 채팅 복붙용 `ChapterTheme` Godot `Color` 데이터

`scripts/core/chapter_theme.gd`에서 챕터 ID(`1..8`)로 즉시 조회할 수 있는 표준 RGBA 변환표입니다.

```gdscript
const CHAPTER_PALETTES := {
	1: {
		"name": "첫 번째 레인",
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
		"name": "멈춘 시계",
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
		"name": "끝나지 않은 검사",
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
```

---

## 3. 3장 「끝나지 않은 검사」 ECG 프리뷰 비주얼 스펙 (`Ch03PreviewRoom.tscn`)

시안 C(`시안/3장 네온 심전도 전투 시안.jpg`) 기준으로 1장의 맑은 물빛과 극명한 색온도 대비를 만듭니다.

### 3-1. 배경 · 병원 창문 3개 · 안개 레이어 (`1280×720`)
- **배경 그라데이션:** 상단 `#1B132E` → 중단 `#262044` → 바닥 직전 `#322B52`
- **병원 창문 3개 실루엣 (`Z = -25`, `motion_scale = (0.15, 0.05)`):**
  - 크기: 각 `164 × 258 px`, 상단 `y = 136px`, 중심 `x = 300px / 640px / 980px`
  - 창 내부 색: `#6D7194` (`alpha 0.36`, 상→하 미세 안개 페이드), 중앙 세로 창틀 `4px` `#121024`
- **하단 라벤더-인디고 안개 (`Z = -10`):** `y = 420 ~ 585px`, `#2F3451` (`alpha 0.0 → 0.55` 선형 그라데이션)
- **바닥 수면 반사 (`y = 585 ~ 720px`):** `tint_color = #1A1D33`, `tint_strength = 0.65`, `reflection_alpha_top = 0.36`, `wave_amp_x = 0.0028` (1장보다 잔잔하고 무거운 유리 복도 반사)

### 3-2. 시안-바이올렛 ECG 심전도 파형 레인 파라미터
시안 C에서 화면을 가로지르는 핵심 상징 요소입니다. `Line2D` 2중 레이어(외곽 글로우 + 내부 코어)로 렌더링합니다.

| 파라미터 | 권장 수치 | 설명 |
| --- | --- | --- |
| **기준 Y 좌표** | `y = 468 px` *(또는 바닥 `y = 585` 보조선 + 중단 `y = 468` 주 ECG)* | 캐릭터 활동 높이와 교차하며 심박 긴장감 형성 |
| **파형 주기 (`period_px`)** | `210.0 px` | 1280px 화면에 약 6개의 심박 펄스가 균일 배치 |
| **스크롤 속도 (`scroll_speed`)** | `95.0 px/s` (우→좌) | 보스전/위험 예고 시 `1.45×` (`138 px/s`) 가속 |
| **P-Q-R-S-T 상대 오프셋** | `P(0.18, -8px)`, `Q(0.28, +10px)`, **`R(0.34, -46px)`**, **`S(0.40, +26px)`**, `T(0.54, -12px)` | 주기 `0.0~1.0` 구간 정규화 좌표, 나머지 구간은 `0px` 평탄선 |
| **외곽 글로우 선** | 두께 `6.0 px`, `#8B6BFF` (`alpha 0.42`, `ADD` 블렌드) | 바이올렛 네온 번짐 |
| **내부 코어 선** | 두께 `2.2 px`, `#9CF7FF` (`modulate 1.35`) | R-S 피크 부근에서 `#FFFFFF`로 미세 보간 |

### 3-3. 주인공 앰버 코어 & 마젠타 광막 위험 예고
- **주인공 가슴 빛 코어 (3장 전용):** 어두운 남보라 배경에서 시안 대신 따뜻한 **앰버 골드**로 인간적 온기 강조
  - 코어 `#FFF4D2` (반경 `4.5px`), 오라 `#FFD27D` (반경 `14px`, `alpha 0.72`, `modulate 1.40`)
- **하단 네온 마젠타 광막 위험 예고 (`0.80s`):**
  - 형태: 시안 C 기준 우측에서 좌측 바닥으로 뻗는 사선/수평 광막 폴리곤 (`y = 468~585px`)
  - 채움: `#FF2E97`, `0.0s → 0.80s` 동안 `alpha 0.12 → 0.44` 가속 차오름 (`TRANS_QUAD`)
  - 경계선: `2.0 px` `#FFE0F2` (`modulate 1.45`), 발사 직전 `0.10s`간 `alpha 0.65` 백색-마젠타 플래시
- **적 탄환 3원칙 (3장):**
  - 순백 코어 `#FFFFFF` + 주 테두리 `#FF2E97` (네온 마젠타) 또는 보조 테두리 `#4DF4FF` (일렉트릭 시안)
  - 배경(`#1B132E`~`#322B52`) 대비 명도비 `> 7.5:1` 확보 (기준 `≥ 4.5:1` 충족)
