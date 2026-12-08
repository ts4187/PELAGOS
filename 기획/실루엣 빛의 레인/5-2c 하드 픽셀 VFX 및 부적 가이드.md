# 5-2c PELAGOS 하드 픽셀 VFX 7종 & 부적 6종 비주얼 가이드

- **기준 지시서:** `기획/5-2c PELAGOS 애니메이션 생동감(Juice) 및 전투 연출 보정/디자인 지시서.md`
- **팔레트 기준:** `art_src/palettes/pelagos_master.gpl` (PELAGOS Master Deep-Sea 32, 100% 준수)
- **보호 에셋 무결성:** `assets/sprites/` (블렌더 A단계 최신본), `art_src/blend/`, `scripts/`, `scenes/`, `data/story/season1_ko.json` **무수정 유지**

---

## 1. 제작 결과 프리뷰 (암부 심해 · 밝은 유리 돔 배경 합성)

![Phase 5-2c 하드 픽셀 VFX 및 부적 프리뷰](./시안/5-2c_vfx_and_charms_preview.png)

---

## 2. 하드 픽셀 VFX 7종 규격 및 P0 실측 결과 (`assets/vfx/`)

| 파일명 | 해상도 | 프레임 | 색 수 (상한 16) | `semi` | `iso` | 주요 디자인 구성 |
| --- | :---: | :---: | :---: | :---: | :---: | --- |
| `bullet_comet.png` | `32×16` | 1f | `7/16` | `0` | `4.5%` | 순백 코어(`#F4FCFD`) + 청록 재킷(`#54E8D0`) + 계단식 픽셀 꼬리 + `1px #040608` 외곽선 |
| `impact_spark.png` | `32×32` | 1f | `6/16` | `0` | `4.2%` | 4방향 날카로운 십자 섬광 + 대각 황금/시안 비산 파편 + `1px #040608` 외곽선 |
| `ripple_ring.png` | `48×48` | 1f | `5/16` | `0` | `10.3%` | `1px` 외·내곽 잉크 + 2px 청록 공명 링 + 순백 내곽 하이라이트 + 4방위 각인 |
| `slash_arc.png` | `64×64` | 1f | `7/16` | `0` | `2.6%` | 순백 앞날 초승달 스미어 + 청록 본체 + 곡선 후속 바람 궤적 + `1px #040608` 외곽선 |
| `soft_particle.png` | `16×16` | 1f | `6/16` | `0` | `13.2%` | 선명한 8×8 심해 발광 기포/포자 도트 + 좌상단 순백 하이라이트 + `1px #040608` 외곽선 |
| `pixel_smear_charge.png` | `384×48` | 4f (`96×48`) | `8/16` | `0` | `4.0%` | 차지 일격·보스 강타용 황금(`#FFD27D`)·순백·시안 4단계 스미어(`F1 폭발 → F2 최대 호 → F3 3분리 → F4 소멸 불꽃`) |
| `water_land_splash.png` | `192×24` | 4f (`48×24`) | `7/16` | `0` | `3.0%` | 바닥(`y=23`) 접지 좌우 대칭 물보라 4단계(`F1 충격 → F2 비산 → F3 낙하 → F4 잔물결`) |

---

## 3. 부적(Charm) 메달리온 6종 P0 정규화 결과 (`assets/ui/charms/`)

- 기존 고해상도 반투명 일러스트(`semi=10,447~10,833`, `colors=67~360`, `iso=90.8~100%`)를 `verify_phase4_15a_visuals.gd` 자동 테스트 규격(`128×128`)을 유지하면서 `64×64` 네이티브 픽셀 격자 기반 2× Nearest 심해 유리·황동 메달리온으로 전면 정규화했습니다.

| 파일명 | 해상도 | 색 수 (상한 24) | `semi` | `iso` | 상징 도안 |
| --- | :---: | :---: | :---: | :---: | --- |
| `clear_shot.png` | `128×128` | `12/24` | `0` | `0.0%` | 8방위 발광 나침반 성좌 + 중앙 진주 렌즈 |
| `deep_breath.png` | `128×128` | `12/24` | `0` | `0.0%` | 4방향 심해 연화/말미잘 개화 + 동심원 파동 |
| `echo_shot.png` | `128×128` | `14/24` | `0` | `0.0%` | 3연 사선 공명 혜성 궤적 + 황동 테두리 |
| `long_wave.png` | `128×128` | `13/24` | `0` | `0.0%` | 말아 오르는 심해 해일 파고 + 순백 포말 |
| `pogo_rhythm.png` | `128×128` | `14/24` | `0` | `0.0%` | 수면 동심원을 관통하는 하향 작살날 |
| `ripple_shield.png` | `128×128` | `18/24` | `0` | `0.0%` | 황동 초승달 받침 위 구형 공명 방벽 |

---

## 4. 공식 P0 게이트 검증 로그

```text
python3 tools/p0_pixel_gate.py check assets/vfx assets/ui/charms
-> TOTAL_FILES=19 TOTAL_FAILS=0

python3 tools/p0_pixel_gate.py check --max-colors 16 --max-iso 15.0 \
  assets/vfx/bullet_comet.png assets/vfx/impact_spark.png assets/vfx/ripple_ring.png \
  assets/vfx/slash_arc.png assets/vfx/soft_particle.png \
  assets/vfx/pixel_smear_charge.png assets/vfx/water_land_splash.png
-> TOTAL_FILES=7 TOTAL_FAILS=0
```
