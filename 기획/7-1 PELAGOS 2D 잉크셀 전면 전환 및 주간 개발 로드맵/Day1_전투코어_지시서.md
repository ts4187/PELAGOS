# [Phase 7-1 Day 1] 2. 전투·코어 파트 작업 지시서 — 2D 잉크·셀 주인공 `AnimatedSprite2D` + 참격 VFX 연동

- **담당 파트:** `2. 전투·코어` (`ts4187/combat-core` · Claude)
- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story`)
- **작업 일자:** Phase 7-1 Day 1 (`12/14 월` 스프린트)
- **전제 조건:**
  1. `main` 공용 전환 커밋(`bf7def1`, `1280×720` · `Linear` 필터 · `Camera2D.zoom=1.0` · `GameState` 2.0 플래그 4종)이 `ts4187/combat-core`에 동기화되어 있습니다.
  2. `4. 아트·에셋`이 제작한 2D 잉크·셀 주인공 MVP 1차 6종 시트(`assets/inkcel/player/player_*.png` + `player_inkcel_meta.json`)가 `ts4187/combat-core`에 머지되어 있습니다.

---

## 1. 이번 작업의 목표와 이유 (왜 하는가?)

기존 주인공은 `64×64` 픽셀 스프라이트(`player_sheet.png` + `CloakSprite` + `WeaponSprite` + `LanternSprite`)로 표시되고 있었고, 카메라 `zoom=2.0` 확대에 의존했습니다.
이제 엔진이 **2D 잉크·셀 네이티브(`1280×720`, `zoom=1.0`, `Linear` 필터)**로 전환되었으므로, 주인공(`scripts/player/player.gd` 및 필요 시 `scripts/vfx/slash_effect.gd`)이 **`assets/inkcel/player/`의 2D 잉크·셀 벨루가 순례자 시트(`192×192` 셀, 발바닥 `feet_y=176`, 캐릭터 키 `112px`)**로 화면에 선명하게 등장해 걷고·점프·하강·기본 공격(+ 2D 잉크 참격 VFX)·피격까지 매끄럽게 재생되도록 연결해야 합니다.

---

## 2. 열어야 할 파일 & 수정 허용/금지 범위

### 참조할 신규 에셋 (읽기 전용)
- `assets/inkcel/player/player_inkcel_meta.json`
- `assets/inkcel/player/player_idle_4f.png` (4f · `192×192`)
- `assets/inkcel/player/player_run_6f.png` (6f · `192×192`)
- `assets/inkcel/player/player_jump_fall_6f.png` (6f · `192×192`)
- `assets/inkcel/player/player_attack_side_5f.png` (5f · `192×192`)
- `assets/inkcel/player/player_attack_vfx_5f.png` (5f · `256×192`)
- `assets/inkcel/player/player_hurt_4f.png` (4f · `192×192`)

### 수정 허용 경로 (`ts4187/combat-core` 담당 범위)
- `scripts/player/player.gd`
- `scripts/vfx/slash_effect.gd` *(필요 시 2D 잉크 참격 VFX 시트 재생 지원 추가)*
- `scenes/player/Player.tscn` *(필요 시 최소 수정 — 가급적 `player.gd` 코드로 제어해 씬 충돌 방지)*

### 절대 건드리면 안 되는 파일 (금지!)
- 공용 보호 영역: `project.godot`, `scripts/core/`, `AGENTS.md`, `tools/`, `.github/`
- 타 파트 영역: `scripts/rooms/`, `scripts/objects/`, `scripts/ui/`, `scenes/rooms/`, `scenes/objects/`, `scenes/ui/`, `assets/`, `기획/`, `tests/`
- 영구 보존 원본: `data/story/season1_ko.json`
- **`git push` 금지** (로컬 커밋까지만 진행)
- **`git add .` 절대 금지!** (기존 `.import` 파일 및 LFS `M` 표시 파일이 섞이지 않도록, 반드시 본인이 수정한 `.gd`/`.tscn` 파일 경로만 명시해 `git add`하세요!)

---

## 3. 단계별 구현 지침 (3살 아이도 따라 할 수 있게 세세하게!)

### 단계 1. 기존 `player.gd` 비주얼 구조 파악
- `scripts/player/player.gd`에서 `_setup_visuals()`, `_build_sprite_frames()`, `_apply_equipment_visuals()`, `_update_visuals()`와 `FEET_PIVOT_DIST` (`26.0`), `CollisionShape2D` 발바닥 위치를 먼저 읽으세요.
- **발바닥 정합 핵심 계산 (매우 중요!):**
  - 기존 `Player.tscn`의 `CollisionShape2D` 바닥(실제 땅에 닿는 Y좌표)이 `y = +26.0` (즉 `FEET_PIVOT_DIST = 26.0`)인지 정확히 확인하세요.
  - 신규 2D 잉크 셀은 높이 `192px` (중심 `y = 96px`)이고, 캐릭터 발바닥은 셀 상단 기준 `feet_y = 176px`에 있습니다.
  - 따라서 `AnimatedSprite2D.centered = true`일 때, 발바닥은 스프라이트 원점에서 아래로 `176 - 96 = +80px` 지점에 있습니다.
  - `AnimatedSprite2D.scale = Vector2(1.0, 1.0)` 기준, 캐릭터 발바닥이 정확히 땅(`y = FEET_PIVOT_DIST`, 예: `+26.0`)에 닿으려면:
    `animated_sprite.position = Vector2(0.0, FEET_PIVOT_DIST - 80.0)` (예: `26 - 80 = -54.0`!)
  - *(주의: 만약 `Player.tscn`의 바닥 콜라이더 하단이 `+26.0`이 아니라 다른 값이면 실제 `CollisionShape2D` 하단 Y값을 그대로 사용해 `ground_y - (feet_y - cell_h * 0.5)`로 정확히 맞추세요! 발이 공중에 뜨거나 바닥에 파묻히면 안 됩니다!)*

### 단계 2. 2D 잉크·셀 `SpriteFrames` 구성 및 구 픽셀 레이어 정리
1. `player.gd`에 상수 `USE_INKCEL_VISUALS := true` 및 6개 시트 경로(`res://assets/inkcel/player/...`)를 정의하고, 시트 파일이 존재할 때(`ResourceLoader.exists(...)`) 자동으로 2D 잉크·셀 모드를 활성화하세요.
2. `_build_inkcel_sprite_frames()` 함수에서 `AtlasTexture`로 각 시트를 정확히 슬라이싱해 `SpriteFrames`에 등록하세요:
   - `"idle"`: `player_idle_4f.png`, 4프레임 (`192×192`), `6 FPS`, `loop = true`
   - `"run"`: `player_run_6f.png`, 6프레임 (`192×192`), `11 FPS`, `loop = true`
   - `"jump"`: `player_jump_fall_6f.png`, 앞 3프레임(인덱스 `0, 1, 2`), `10 FPS`, `loop = false`
   - `"fall"`: `player_jump_fall_6f.png`, 뒤 3프레임(인덱스 `3, 4, 5`), `10 FPS`, `loop = false`
   - `"land"`: `player_jump_fall_6f.png`, 마지막 프레임(인덱스 `5`) 1프레임, `12 FPS`, `loop = false`
   - `"attack"`: `player_attack_side_5f.png`, 5프레임 (`192×192`), `18 FPS`, `loop = false`
   - `"hurt"`: `player_hurt_4f.png`, 4프레임 (`192×192`), `10 FPS`, `loop = false`
   - `"dash"`: *(Day 1 임시 매핑 — MVP 2차 전까지)* `player_run_6f.png` 빠른 달리기 프레임(`2, 3`) `16 FPS` + 기존 대시 잔상/기울기 유지
   - `"death"`: *(Day 1 임시 매핑 — MVP 2차 전까지)* `player_hurt_4f.png` 마지막 프레임(`3`)
   - `"shoot"` / `"focus"`: *(Day 1 임시 매핑)* `"attack"` 앞 프레임 / `"idle"`
3. **텍스처 필터 & 구 픽셀 레이어 처리:**
   - 2D 잉크·셀 모드일 때 `animated_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR`, `animated_sprite.visible = true`로 설정합니다.
   - 기존 픽셀 겹침 방지: `cloak_sprite`, `lantern_sprite`, `weapon_sprite`, `chest_core`, `mirror_sprite`는 2D 잉크·셀 모드에서 `visible = false`로 숨기세요! **(※ 단, 노드 자체를 삭제하지 마세요! 기존 테스트나 장비 교체 메서드가 노드 참조 시 null 크래시가 나지 않도록 `visible = false`만 유지하고, 왼손 등불 `lantern_sprite`는 영구 비표시!)**
   - `flip_h`: 모든 원본 시트가 오른쪽을 보므로 `animated_sprite.flip_h = (facing < 0)`으로 좌우 반전합니다.
   - 피격 화이트 플래시(`_hit_flash_timer`) 및 스쿼시·스트레치(`scale`) 연출이 `animated_sprite`의 발바닥 피벗을 해치지 않고 자연스럽게 동작하게 유지하세요.

### 단계 3. 2D 잉크 참격 VFX (`player_attack_vfx_5f.png`) 연동
- `scripts/vfx/slash_effect.gd` (또는 `player.gd`의 근접 공격 연출 호출부)에서 근접 공격 시 `player_attack_vfx_5f.png`(5프레임, `256×192`, `18 FPS`, `Linear` 필터)를 재생하도록 연결하세요!
- 방향별 처리:
  - 횡공격(우/좌): 캐릭터 전방(`facing * 48px`, `y = -20px` 가슴 높이)에 `flip_h = (facing < 0)`로 표시
  - 상단 공격: `-90도` 회전(`rotation = -PI * 0.5`)
  - 하단 포고 공격: `+90도` 회전(`rotation = PI * 0.5`)
- 기존 `SlashEffect`의 히트박스·판정·2타 콤보·포고 반동·여력 획득 수치는 **단 1%도 변경하지 마세요** (시각 연출만 2D 잉크·셀 업그레이드!).

### 단계 4. 테스트 및 무결성 검증
1. `player.gd`와 `slash_effect.gd`의 문법/런타임 에러 `0건`을 확인하세요.
2. 기존 전투 관련 헤드리스 테스트 실행:
   - `godot --headless --path . --script tests/verify_combat_core.gd` (또는 존재하는 전투 테스트 스크립트)
   - `tests/run_headless_verify.sh`를 실행해 결과를 확인하세요.
   - *(참고: 기존 픽셀 시절 테스트인 `verify_phase4_16/17/18`, `5_1`, `5_2b`, `5_4`에서 `default_texture_filter == 0` 또는 `zoom == Vector2(2, 2)`를 체크하는 구버전 픽셀 어서션이 실패할 수 있습니다. **절대 `tests/`나 `project.godot`을 임의로 고치지 말고**, 전투·조작·보스·벤치·세이브 로직 자체의 통과 여부와 구 픽셀 어서션으로 인한 실패 건수를 투명하게 분리 보고하세요!)*
3. `data/story/season1_ko.json`이 무수정인지 확인하세요.

### 단계 5. 로컬 커밋
- 본인이 수정한 파일(`scripts/player/player.gd`, `scripts/vfx/slash_effect.gd` 등)만 명시적으로 `git add` 후 커밋하세요 (`git push` 금지):
  ```bash
  git add scripts/player/player.gd scripts/vfx/slash_effect.gd
  git commit -m "feat(combat-core): Phase 7-1 Day 1 2D 잉크·셀 주인공 AnimatedSprite2D 및 참격 VFX 연동"
  ```

---

## 4. 완료 보고 필수 항목

작업이 끝나면 아래 4가지를 한국어로 간결하게 보고하세요:
1. 수정 파일 목록·변경 요약·로컬 커밋 해시
2. `AnimatedSprite2D` 발바닥 피벗 계산값(`position.y`), 6종 시트 로딩 상태, 참격 VFX 연동 확인
3. 헤드리스 테스트 결과 (전투/코어 로직 통과 현황 vs 구 픽셀 어서션 실패 분리 표기)
4. 직접 검증한 항목 vs 미검증 항목 구분
