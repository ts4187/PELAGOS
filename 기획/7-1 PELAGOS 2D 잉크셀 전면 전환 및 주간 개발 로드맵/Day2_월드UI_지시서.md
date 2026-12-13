# [Phase 7-1 Day 2] 3. 월드·맵·UI 파트 작업 지시서 — `0m 등대 항구` 2D 잉크 조립 · NPC 세레나/오르페 · 설정창 버그 수정

- **담당 파트:** `3. 월드·맵·UI` (`ts4187/world-ui` · Claude)
- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story`)
- **작업 일자:** Phase 7-1 Day 2 (`12/15 화` 스프린트)
- **전제 조건:** `main(bf7def1)`과 `4. 아트·에셋` Day 2 2D 잉크·셀 등대 항구 에셋(`assets/inkcel/backgrounds/z00_harbor_*.png`, `assets/inkcel/props/*.png`, `assets/inkcel/npcs/npc_*.png`)이 `ts4187/world-ui`에 머지된 상태에서 시작합니다.

---

## 1. 이번 작업의 목표와 이유 (왜 하는가?)

Day 1에서 엔진이 `1280×720` (`zoom=1.0`, `Linear`)으로 전환되고 2D 잉크·셀 주인공이 등장했지만, `0m 등대 항구` (`z00_01`, `z00_02`)에는 아직 구버전 `640×360` 픽셀 배경·벤치·오르페가 그대로 있어서 화면 상단 절반이 검게 비어 보입니다.
이번 Day 2에서 아래 4가지를 완료해 **화면을 꽉 채우는 2D 잉크·셀 `0m 등대 항구`**와 **코어 잔여 설정창 버그 수정**을 마무리합니다!

1. **카메라 기본 줌 통일 (`ch01_room_base.gd`):**
   - `scripts/rooms/ch01_room_base.gd` 19~20줄에 남아 있는 `EXPLORE_CAMERA_ZOOM := Vector2(2.0, 2.0)`, `BOSS_CAMERA_ZOOM := Vector2(2.0, 2.0)`을 `PelagosCamera.FIXED_ZOOM`과 동일한 **`Vector2(1.0, 1.0)`**으로 전환합니다.
2. **`0m 등대 항구` (`z00_01`, `z00_02`) 2D 잉크·셀 풀사이즈(`1280×720`) 조립:**
   - `z00` 구역에서 `assets/inkcel/backgrounds/z00_harbor_far.png` (`1280×720`)와 `z00_harbor_mid.png` (`1280×720` RGBA)가 존재하면 **화면 전체(`0,0` ~ `1280,720`, `Linear` 필터, `scale=1.0`)를 빈틈없이 꽉 채우는 2D 잉크 패럴랙스**로 렌더링하세요! (상단 검은 여백 `0%`!)
   - `z00_01` (`Z00Room01Dock.tscn`)의 **심해 벤치**(`BenchArea`, `x=460`)에 `assets/inkcel/props/bench_deep_sea.png` (`192×128`, 바닥 `y=585` 접지, `Linear`)를, 항구 우측 또는 좌측 서고 위치(예: `x=960`, 바닥 `y=585` 접지)에 **항구 유리 서고**(`assets/inkcel/props/harbor_glass_archive.png`, `160×192`, `Linear`)를 배치하세요!
   - 구버전 픽셀 항구 촛대/부유 장식/구 `npc_orphe_sheet.png`가 2D 잉크 항구 위에 겹치지 않도록 `z00` 2D 잉크 모드일 때 깔끔하게 대체(숨김/분기)하세요! (※ 다른 구역 `z01~z13`은 Day 3~4주차 교체 전까지 기존 폴백을 깨지 않게 유지!)
3. **PELAGOS 2.0 항구 NPC 2인 배치 — `오르페` + `세레나` (신규!):**
   - `z00_01` (`0m 등대 항구`)에 **`오르페`**(`x=280`, `assets/inkcel/npcs/npc_orphe_idle_4f.png`, `192×192` 4f, `feet_y=176`, 바닥 `y=585` 접지, `Linear`)와 **`세레나`**(`x=960` 유리 서고 앞, `assets/inkcel/npcs/npc_serena_idle_4f.png`, `192×192` 4f, `feet_y=176`, 바닥 `y=585` 접지, `Linear`)를 함께 배치하고 둘 다 `[E / ↑]`로 말을 걸 수 있게 연결하세요!
   - `data/story/pelagos_lore_ko.json`에:
     - `z00` 구역 부제를 `"해수면 0m · 꺼져가는 마지막 항구"` → **`"수심 0m · 꺼져가는 등대 항구"`** (100% 수중 2.0 표현!)로 교정하세요.
     - **`serena`** NPC 대사 항목을 추가하세요 (유리 서고의 바다천사 사서, 300년 전 대동결의 밤과 침묵한 고래의 기록을 지키는 짧은 2~3줄 한국어 대사).
4. **잔여 버그 마감 — `scripts/ui/settings_overlay.gd` 닫힘 트윈 레이스 수정:**
   - 3단계 작업 중 발견된 버그: `close_settings()` 실행 후 `0.16초` 트윈이 끝나기 전에 ESC로 다시 `open_settings()`를 호출하면, 이전 닫힘 트윈의 `finished` 콜백이 새 창을 `visible = false`로 덮어 투명하게 열립니다.
   - `bench_menu.gd`에서 해결한 것과 동일하게 `_fade_tween: Tween` 멤버 변수를 두고, `open_settings()` / `close_settings()` 시작 시 이전 트윈을 `kill()`하고 닫힘 콜백에서도 `if not is_open:` 가드를 걸어 레이스를 100% 차단하세요!

---

## 2. 수정 허용/금지 범위

### 수정 허용 경로 (`ts4187/world-ui`)
- `scripts/rooms/ch01_room_base.gd`
- `scripts/rooms/pelagos_room_base.gd`
- `scenes/rooms/pelagos/Z00Room01Dock.tscn`
- `scenes/rooms/pelagos/Z00Room02Well.tscn`
- `scripts/ui/settings_overlay.gd`
- `data/story/pelagos_lore_ko.json`

### 절대 금지!
- 공용 보호 영역(`project.godot`, `scripts/core/`, `AGENTS.md`, `tools/`, `.github/`)
- 전투·아트·QA 영역(`scripts/player/`, `scripts/combat/`, `scripts/enemies/`, `scripts/vfx/`, `assets/`, `tests/`, `기획/`)
- 영구 보존 원본(`data/story/season1_ko.json`) — **절대 수정 금지!**
- **`git push` 금지**, **`git add .` 절대 금지** (반드시 본인이 수정한 파일 경로만 명시적 `git add`!)

---

## 3. 발바닥/바닥 접지 정합 계산 (필수 확인!)

- `Z00Room01Dock.tscn`과 `Z00Room02Well.tscn`의 `Floor`는 `position.y = 655`, `height = 140`이므로 **실제 걸어 다니는 바닥 윗면은 `y = 585.0`**입니다.
- **2D 잉크 NPC (`192×192`, `feet_y = 176`, `centered = true`):**
  - 발바닥은 스프라이트 중심에서 `+80px` 아래(`176 - 96 = 80`)에 있으므로, 바닥(`y = 585.0`)에 정확히 딛으려면 **스프라이트 중심 Y = `585.0 - 80.0 = 505.0`**!
- **2D 잉크 심해 벤치 (`192×128`, 바닥 하단 `y = 124`, `centered = true`):**
  - 바닥 하단은 중심(`64`)에서 `+60px` 아래(`124 - 64 = 60`)이므로, 중심 Y = **`585.0 - 60.0 = 525.0`**!
- **2D 잉크 유리 서고 (`160×192`, 바닥 하단 `y = 188`, `centered = true`):**
  - 바닥 하단은 중심(`96`)에서 `+92px` 아래(`188 - 96 = 92`)이므로, 중심 Y = **`585.0 - 92.0 = 493.0`**!
- **배경 (`1280×720`):** `centered = false`, `position = Vector2(0, 0)`, `scale = Vector2(1, 1)`, `texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR`로 배치해 상단 검은 여백 `0px`을 확인하세요!
- *(참고: 만약 `z00_harbor_mid.png` 등 일부 에셋이 쿼터 제한으로 미생성된 경우에는 `ResourceLoader.exists(...)` 체크로 안전 폴백 처리하세요!)*

---

## 4. 검증 및 로컬 커밋

1. `Z00Room01Dock.tscn`과 `Z00Room02Well.tscn` 로드 에러 `0건`, `settings_overlay.gd` 빠른 ESC 재오픈 레이스 테스트(닫기 직후 0.05초 내 재오픈 → `is_open == true` 및 `visible == true` 유지 확인) 통과.
2. `pelagos_lore_ko.json` JSON 파싱 정상, `serena` 대사 조회 정상, `season1_ko.json` diff `0줄` 확인.
3. 수정한 파일만 명시적 `git add` 후 로컬 커밋 (`git push` 금지):
   ```bash
   git add scripts/rooms/ch01_room_base.gd scripts/rooms/pelagos_room_base.gd scenes/rooms/pelagos/Z00Room01Dock.tscn scenes/rooms/pelagos/Z00Room02Well.tscn scripts/ui/settings_overlay.gd data/story/pelagos_lore_ko.json
   git commit -m "feat(world-ui): Phase 7-1 Day 2 0m 등대 항구 2D 잉크 조립(배경·벤치·세레나·오르페) 및 설정창 트윈 레이스 수정"
   ```

---

## 5. 완료 보고 필수 항목
1. 수정 파일 목록·변경 요약·로컬 커밋 해시
2. `z00_01`·`z00_02` 2D 잉크 배경·프롭·NPC(`오르페`+`세레나`) 배치 좌표 및 상단 여백 0px 확인 결과
3. `settings_overlay.gd` 0.05초 재오픈 레이스 테스트 결과
4. 직접 검증한 항목 vs 미검증 항목 구분
