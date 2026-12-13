# [Phase 7-1 Day 3] 2. 전투·코어 파트 작업 지시서 — `wave_boss.gd` 노틸라크 2D 잉크·셀 시트 연동

- **담당 파트:** `2. 전투·코어` (`ts4187/combat-core` · Claude)
- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story`)
- **작업 일자:** Phase 7-1 Day 3 (`12/16 수` 스프린트)
- **전제 조건:** `4. 아트·에셋` Day 3 커밋(`assets/inkcel/bosses/boss_nautilarch_4f.png`, `1280×320`, 4프레임, 셀 `320×320`, `feet_y=300`)이 `ts4187/combat-core`에 머지된 상태에서 시작합니다.

---

## 1. 이번 작업의 목표와 이유 (왜 하는가?)

1주차 버티컬 슬라이스의 클라이맥스인 `-150m 균열된 유리 회랑` 보스전(`z01_05`)에서 **노틸라크**가 기존 픽셀 시트(`boss_nautilarch_sheet.png`) 대신 **2D 잉크·셀 4프레임 시트(`assets/inkcel/bosses/boss_nautilarch_4f.png`)**로 등장하고, 공격 예고 섬광·진동·2페이즈 연출·순백 화이트 블로우가 선명하게 작동하도록 연동합니다.

---

## 2. 수정 허용/금지 범위

### 수정 허용 파일 (`ts4187/combat-core`)
- `scripts/enemies/wave_boss.gd`

### 절대 금지!
- 공용 보호 영역(`project.godot`, `scripts/core/`, `AGENTS.md`, `tools/`, `.github/`), 타 파트(`scripts/rooms/`, `scripts/ui/`, `assets/`, `tests/`, `기획/`), `data/story/season1_ko.json`
- **`git push` 금지**, **`git add .` 절대 금지** (`scripts/enemies/wave_boss.gd`만 명시적 `git add`!)

---

## 3. 단계별 구현 지침

1. **2D 잉크 노틸라크 자동 감지 & 안전한 폴백:**
   - `const INKCEL_NAUTILARCH_PATH := "res://assets/inkcel/bosses/boss_nautilarch_4f.png"`
   - `_is_pelagos_context()`가 `true`이고 `ResourceLoader.exists(INKCEL_NAUTILARCH_PATH)`일 때 2D 잉크 모드를 활성화합니다. (구 챕터 `ch01_05`나 에셋 부재 시에는 기존 픽셀 시트로 자동 폴백!)
2. **프레임 매핑 & 텍스처 필터 (`1280×320`, 셀 `320×320`, `Linear`):**
   - `_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR`
   - `_boss_sprite.region_enabled = true`, `scale = Vector2(1.0, 1.0)`
   - 상태별 4프레임 매핑(`col = 0..3`, `Rect2(col * 320, 0, 320, 320)`):
     - `0`: 기본 대기 (Idle — 부드러운 수중 부유 호흡 `sin` 미세 진폭 유지)
     - `1`: 공격 예고 (`_telegraph_timer > 0.0` — 점증 진동 + 4방향 섬광 + 사거리 광막)
     - `2`: 공격 발사 (`_attack_anim_timer > 0.0`)
     - `3`: 2페이즈 전환 스태거 또는 2페이즈 폭주 상태(대기 시 `0`/`3` 교대 또는 2페이즈 대기 `3` + 미세 청록 발광)
3. **바닥 접지 및 상단 HUD 여백 정합 (`zoom=1.0`, `1280×720`):**
   - `Z01Room05Boss.tscn`에서 `WaveBoss` 노드의 실제 `global_position.y`와 바닥 `y=585`를 확인하세요!
   - `boss_nautilarch_4f.png`는 셀 높이 `320px`(중심 `160`), 발바닥 `feet_y=300`이므로 중심에서 발바닥까지 `+140px`입니다.
   - 보스 발바닥이 바닥(`y=585`) 근처에 자연스럽게 서고, 보스 꼭대기가 상단 HUD(`y=52`)에 절대 잘리지 않도록 `_boss_sprite.position` 오프셋을 정확히 계산해 맞추세요!
   - 부채꼴 예고 섬광 위치(`FAN_GLINT_POS`)도 커진 2D 잉크 노틸라크 실루엣 바깥(창끝 앞)에서 가리지 않고 선명히 보이도록 필요 시 2D 잉크 모드 전용 오프셋(예: `Vector2(-128.0, -40.0)`)을 적용하세요.
   - 보스 **피격 경직 0% + 1-pass 순백 화이트 블로우** 및 **인트로 무적 가드**는 절대 손상 없이 유지하세요!
4. **테스트 & 로컬 커밋:**
   - `HOME=/tmp/pelagos_godot_home GODOT_BIN=/opt/homebrew/bin/godot bash tests/run_headless_verify.sh` 전체 14개 스위트 **`100% PASS (FAIL 0, SCRIPT ERROR 0)`** 확인!
   - `data/story/season1_ko.json` 무수정 확인 후 커밋:
     ```bash
     git add scripts/enemies/wave_boss.gd
     git commit -m "feat(combat-core): Phase 7-1 Day 3 노틸라크 2D 잉크·셀 4프레임 시트 및 예고 연출 연동"
     ```

---

## 4. 완료 보고 필수 항목
1. 수정 내용·오프셋 계산·로컬 커밋 해시
2. `run_headless_verify.sh` 전체 14개 스위트 통과 결과 (`PASS / FAIL 0`)
3. 직접 검증한 항목 vs 미검증 항목 구분
