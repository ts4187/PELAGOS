# [Phase 7-1 Day 2] 2. 전투·코어 파트 작업 지시서 — 잔여 예고 시간 보정 & 2D 잉크 낙하 자세 폴리싱

- **담당 파트:** `2. 전투·코어` (`ts4187/combat-core` · Claude)
- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story`)
- **작업 일자:** Phase 7-1 Day 2 (`12/15 화` 스프린트)
- **전제 조건:** Day 1 2D 잉크·셀 주인공 연동 커밋(`0d1b59d`) 완료 상태.

---

## 1. 이번 작업의 목표와 이유 (왜 하는가?)

Day 2에서 2D 잉크·셀 등대 항구 통합 및 첫 웹 배포(`origin/main`)를 진행하기 전에, **전투·코어 파트의 마지막 잔여 버그 1건과 Day 1에서 직접 발견해 주신 시각 폴리싱 1건**을 깔끔하게 마감합니다.

1. **`scripts/enemies/urgent_thought.gd` 예고 시간 보정 (`0.45초 → 0.65초`):**
   - `AGENTS.md` §4 가독성 3원칙은 모든 적·보스 공격 예고를 **`0.6~1.0초`**로 규정합니다. 현재 `TELEGRAPH_TIME := 0.45`로 0.15초 짧아 플레이어가 반응하기 버거우므로 **`0.65`초**로 교정합니다.
2. **`scripts/player/player.gd` 2D 잉크 `fall` 애니메이션 폴리싱:**
   - Day 1 보고에서 짚어 주신 대로, `player_jump_fall_6f.png`의 마지막 프레임(인덱스 `5`)은 착지 웅크림 자세라서 긴 낙하 중에 공중에서 웅크린 채로 보입니다.
   - `"fall"` 애니메이션을 인덱스 **`3, 4`만 사용**하고(필요 시 loop=false로 인덱스 `4` 공중 낙하 자세 유지), 인덱스 **`5`는 `"land"` 전용**으로 깔끔하게 분리하세요!
   - *(※ 근접 공격 판정 거리 `MELEE_OFFSET_BASE`/`MELEE_RADIUS_BASE`는 기존 전투·포고 테스트 수치와 연동되어 있으므로, 이번 Day 2에서는 밸런스 회귀 위험을 막기 위해 수치를 건드리지 않고 유지합니다. Day 3 보스전 2D 잉크화 시점에 일괄 밸런스 패스 진행 예정!)*

---

## 2. 수정 허용/금지 범위

### 수정 허용 파일 (`ts4187/combat-core`)
- `scripts/enemies/urgent_thought.gd`
- `scripts/player/player.gd`

### 절대 금지!
- 공용 보호 영역(`project.godot`, `scripts/core/`, `AGENTS.md`, `tools/`, `.github/`), 타 파트(`scripts/rooms/`, `scripts/objects/`, `scripts/ui/`, `assets/`, `tests/`), 영구 보존 원본(`data/story/season1_ko.json`)
- **`git push` 금지**, **`git add .` 절대 금지** (반드시 수정한 2개 `.gd` 파일만 명시적 `git add`!)

---

## 3. 단계별 수행 절차

1. **`scripts/enemies/urgent_thought.gd` 수정:**
   - `const TELEGRAPH_TIME := 0.65`로 변경 (기존 `0.45`)
   - 파일 상단 주석도 한국어 + `0.65초` 기준으로 정리
   - `urgent_thought`가 포함된 테스트(예: `verify_phase2_combat.gd`, `verify_phase5_2c_animation_juice.gd` 등)에서 `0.45` 하드코딩 타임아웃으로 깨지지 않는지 직접 실행해 확인하세요!
2. **`scripts/player/player.gd` 수정:**
   - `_build_inkcel_sprite_frames()`에서 `"fall"` 등록 시 `jump_fall` 프레임 인덱스 **`[3, 4]`**만 추가하고(`loop = false`, 마지막 공중 하강 자세 `4` 유지), `"land"`는 인덱스 **`[5]`** 유지.
   - 벽 타기 임시 프레임도 공중 하강 자세(`fall` 인덱스 `3` 또는 `4`)가 자연스럽게 나오는지 확인.
3. **테스트 & 무결성 검증:**
   - 전투·조작·보스·연출 관련 헤드리스 스위트 실행해 실패 `0건` · 스크립트 에러 `0건` 확인 (`urgent_thought.gd` `0.65초` 변경 후 회귀 `0건` 확인!).
   - `data/story/season1_ko.json` 무수정 확인.
4. **로컬 커밋:**
   ```bash
   git add scripts/enemies/urgent_thought.gd scripts/player/player.gd
   git commit -m "fix(combat-core): Phase 7-1 Day 2 급박한 생각 예고 시간 0.65초 보정 및 2D 잉크 낙하 프레임 분리"
   ```

---

## 4. 완료 보고 필수 항목
1. 수정 파일 2개 변경 요약 & 로컬 커밋 해시
2. `urgent_thought.gd` 0.65초 변경 후 관련 테스트 통과 여부 및 `player.gd` 낙하/착지 분리 확인
3. 직접 검증한 항목 vs 미검증 항목 구분
