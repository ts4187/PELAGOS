# 5-4 PELAGOS `pixelfx` 하드 픽셀 VFX 10종 & 중후반 4구역 배경·프롭 2D 가이드

- **기준 지시서:** `기획/5-4 PELAGOS 중후반 4구역·보스 4~6인 통합 및 pixelfx VFX 확장/디자인 지시서.md`
- **팔레트 기준:** `art_src/palettes/pelagos_master.gpl` (PELAGOS Master Deep-Sea 32) 및 지시서 지정 `pixelfx` 팔레트 램프
- **보호 에셋 무결성:** `assets/sprites/`, `art_src/blend/`, `scripts/`, `scenes/`, `project.godot`, `기획/5-4 .../`, `data/story/season1_ko.json` **무수정 유지**

---

## 1. `pixelfx` 하드 픽셀 VFX 10종 (`assets/vfx/pixelfx/`, `≤ 16색`, `semi=0`, `1px #040608`)

![Phase 5-4 pixelfx 하드 픽셀 VFX 10종 프리뷰](./시안/5-4_pixelfx_10vfx_preview.png)

| # | 파일명 (`PNG` + `JSON`) | 원본 `pixelfx` | 프레임 / 셀 크기 | 색 수 | `semi` | `iso` | 최소 프레임 변화율 |
| :-: | --- | --- | :---: | :---: | :---: | :---: | :---: |
| 1 | `aurel_glass_shatter` | `ice/ice-shatter` | `6f` (`64×64`, `384×64`) | `5/16` | `0` | `16.1%` | `75.2%` |
| 2 | `aurel_rain_slash` | `melee/double-slash` | `5f` (`96×48`, `480×48`) | `4/16` | `0` | `13.8%` | `73.0%` |
| 3 | `nerea_bell_shockwave` | `water/ripples` + 이중 공명 링 | `6f` (`96×96`, `576×96`) | `5/16` | `0` | `12.4%` | `85.6%` |
| 4 | `nerea_searchlight_beam` | `arcane/arcane-beam` | `4f` (`128×48`, `512×48`) | `4/16` | `0` | `5.5%` | `18.3%` |
| 5 | `orkanos_whale_sonar` | `arcane/mana-burst` + 음파 링 | `6f` (`128×128`, `768×128`) | `5/16` | `0` | `14.7%` | `90.2%` |
| 6 | `orkanos_coral_eruption` | `ice/ice-spikes` | `6f` (`64×128`, `384×128`) | `5/16` | `0` | `1.9%` | `58.4%` |
| 7 | `buoyancy_double_jump` | `water/splash` | `5f` (`48×32`, `240×32`) | `4/16` | `0` | `16.8%` | `78.3%` |
| 8 | `whale_sonar_ping` | `arcane/mana-burst` + 소나 링 | `6f` (`96×96`, `576×96`) | `4/16` | `0` | `12.4%` | `88.4%` |
| 9 | `weapon_axe_thermal_cleave` | `melee/heavy-cleave` | `5f` (`96×64`, `480×64`) | `5/16` | `0` | `11.2%` | `78.5%` |
| 10 | `weapon_hammer_bell_quake` | `melee/hammer-smash` | `6f` (`96×48`, `576×48`) | `5/16` | `0` | `5.9%` | `59.9%` |

---

## 2. 중후반 4구역 패럴랙스 배경 8장 (`640×360`, 좌우 심리스, Bayer 4×4)

![Phase 5-4 중후반 4구역 패럴랙스 배경 프리뷰](./시안/5-4_4zone_backgrounds_preview.png)

| 파일 경로 | 구역 | 색 수 (상한 32) | `semi` | `iso` | `bright (L≥110)` | 시각 구성 요약 |
| --- | --- | :---: | :---: | :---: | :---: | --- |
| `assets/backgrounds/z08_cathedral_far.png` | **⑧ 수몰된 대성당** *(원경)* | `14/32` | `0` | `2.1%` | `5.85%` | 석조 벽체, 종탑 실루엣, 거대 원형 스테인드글라스 창(발광 해파리), Bayer 4×4 바닷물 빛줄기 |
| `assets/backgrounds/z08_cathedral_mid.png` | **⑧ 수몰된 대성당** *(중경)* | `9/32` | `0` | `0.1%` | `4.00%` | 고딕 석조 기둥, 황동 띠·청록 인레이 아치, 상부 균열에서 낙하하는 바닷물 빗줄기 |
| `assets/backgrounds/z11_forge_far.png` | **⑪ 열수 단조소** *(원경)* | `13/32` | `0` | `3.6%` | `6.88%` | 흑암 해구 바위 아치, Bayer 4×4 주황·황금 열수 플룸, 용광로 분출구, 압력 게이지, 녹슨 사슬 |
| `assets/backgrounds/z11_forge_mid.png` | **⑪ 열수 단조소** *(중경)* | `10/32` | `0` | `0.0%` | `7.48%` | 황동 파이프 내장 단조 지주, 쇠사슬에 매달린 용융 도가니, 흐르는 주황 용암 슬래그·불티 |
| `assets/backgrounds/z09_graveyard_far.png` | **⑨ 거대 고래 뼈 묘지** *(원경)* | `12/32` | `0` | `10.8%` | `8.50%` | 굽은 원경 고래 갈비뼈 실루엣, 하단 Bayer 4×4 뼈 안개, 원경 등대 + 대각선 황금 탐조등 광선 |
| `assets/backgrounds/z09_graveyard_mid.png` | **⑨ 거대 고래 뼈 묘지** *(중경)* | `8/32` | `0` | `0.0%` | `6.51%` | 전경~중경 상아빛 거대 고래 갈비뼈 아치 + 매달린 황동 묘지 등불 |
| `assets/backgrounds/z13_trench_far.png` | **⑬ 침묵의 해구 & 고래의 심장** *(원경)* | `12/32` | `0` | `5.1%` | `3.36%` | 70%+ 무광 심연, 중앙 고래 심장 성소 Bayer 4×4 청록 수직 광기둥·동심원 공명 링, 붉은 산호 뿌리 |
| `assets/backgrounds/z13_trench_mid.png` | **⑬ 침묵의 해구 & 고래의 심장** *(중경)* | `11/32` | `0` | `0.1%` | `3.61%` | 성소 외곽 고래뼈 늑골 프레임, 황금 봉인 사슬, 부유 발광 기포·포자, 바닥 붉은 침묵 산호 |

---

## 3. 중후반 핵심 심해 프롭 3종 (`assets/props_gothic/`, 바닥 완벽 접지)

![Phase 5-4 중후반 심해 프롭 3종 프리뷰](./시안/5-4_props_preview.png)

| 파일 경로 | 해상도 | 색 수 (상한 32) | `semi` | `iso` | 바닥 접지 (`y=H-1`) | 조형 요약 |
| --- | :---: | :---: | :---: | :---: | :---: | --- |
| `assets/props_gothic/thermal_vent.png` | `48×64` | `10/32` | `0` | `0.0%` | `y=63` (`38px`) | 현무암 열수 굴뚝 + 황동 클램프 + 주황/황금 마그마 균열 & 상승 불티 |
| `assets/props_gothic/whale_rib_arch.png` | `96×144` | `13/32` | `0` | `0.9%` | `y=143` (`85px`) | 석재 기단에 접지된 2본 거대 고래 갈비뼈 아치 + 황동 띠 + 중앙 걸이 등불 |
| `assets/props_gothic/truth_mural.png` | `128×96` | `16/32` | `0` | `0.2%` | `y=95` (`116px`) | 계단식 석재 제단 위 황동 아치 유리 벽화 — 고래 심장 프리즘이 3연 공명 봉인 빛줄기를 분할하는 진실 각인 |

---

## 4. 공식 P0 게이트 검증 로그 (`FAIL 0`)

```text
.venv/bin/python tools/p0_pixel_gate.py check assets/vfx/pixelfx assets/backgrounds assets/props_gothic --only-failures
-> TOTAL_FILES=52 TOTAL_FAILS=0

.venv/bin/python tools/p0_pixel_gate.py check --max-colors 16 --max-iso 18.0 --check-outline assets/vfx/pixelfx
-> TOTAL_FILES=10 TOTAL_FAILS=0

.venv/bin/python tools/p0_pixel_gate.py check --max-iso 15.0 assets/backgrounds/z08_* assets/backgrounds/z09_* assets/backgrounds/z11_* assets/backgrounds/z13_*
-> TOTAL_FILES=8 TOTAL_FAILS=0

.venv/bin/python tools/p0_pixel_gate.py check --max-iso 15.0 assets/props_gothic/thermal_vent.png assets/props_gothic/whale_rib_arch.png assets/props_gothic/truth_mural.png
-> TOTAL_FILES=3 TOTAL_FAILS=0
```

- **미검증 항목:** Godot 4 에디터 / WebGL 배포 URL 상의 신규 4구역 인게임 씬 통합 및 전투 중 VFX 재생(개발·검수 파트 연동 후 확인 예정).
