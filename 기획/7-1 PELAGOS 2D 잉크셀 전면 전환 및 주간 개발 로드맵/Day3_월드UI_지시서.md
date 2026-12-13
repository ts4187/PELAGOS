# [Phase 7-1 Day 3] 3. 월드·맵·UI 파트 작업 지시서 — `-150m 균열된 유리 회랑` · 우물 방 마무리 · 2D 잉크 타이틀/HUD/벤치 UI · 여백 보정 · NPC `E/↑` 통일

- **담당 파트:** `3. 월드·맵·UI` (`ts4187/world-ui` · Claude)
- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story`)
- **작업 일자:** Phase 7-1 Day 3 (`12/16 수` 스프린트)
- **전제 조건:** `4. 아트·에셋` Day 3 에셋(`assets/inkcel/backgrounds/z01_corridor_*.png`, `props/*.png`, `npcs/npc_kyle_idle_4f.png`, `npc_cornel_idle_4f.png`, `ui/title_pelagos_bg.png`, `ui/hud_vial_*.png`)이 `ts4187/world-ui`에 머지된 상태에서 시작합니다.

---

## 1. 이번 작업의 목표와 이유 (왜 하는가?)

Day 3에서 아래 **6가지**를 완료해 **1주차 버티컬 슬라이스(`2D 잉크 타이틀 → 0m 등대 항구/우물 → -150m 균열된 유리 회랑 6방 → 노틸라크 보스전`)**와 **사용자 확정 후속 요청 3건(A1·A2·A3)**을 한 번에 완성합니다!

1. **`-150m 균열된 유리 회랑` (`z01_01` ~ `z01_06`) 2D 잉크·셀 풀사이즈(`1280×720`) 조립:**
   - `pelagos_room_base.gd`에서 `pelagos_zone_key == "z01"`일 때 `assets/inkcel/backgrounds/z01_corridor_far.png` + `z01_corridor_mid.png` (`1280×720`, `Linear`, 상단 여백 `0px`)를 `z00`과 동일한 2D 잉크 풀커버 패럴랙스로 렌더링!
   - `z01` 구역의 인터랙티브 프롭 3종을 신규 2D 잉크 에셋(`Linear`, `y=585` 바닥 접지)으로 교체:
     - 유리 비석(`glass_tablet.png`, `112×144`, 바닥 `y=140`) — `z01_01`, `z01_02` + **`z00_02` 우물 방에도 적용!**
     - 숏컷 밸브 레버(`shortcut_lever.png`, `96×112`, 바닥 `y=108`) — `z01_06`
     - ★최종 봉인문(`final_seal_door.png`, `224×240`, 바닥 `y=236`) — `z01_02` (3봉인 점등 문양 유지!)
   - `z01_03` 심해 벤치도 `assets/inkcel/props/bench_deep_sea.png`로 교체, NPC **`카일`**(`kyle_hub`)은 `assets/inkcel/npcs/npc_kyle_idle_4f.png` (`192×192`, `feet_y=176`, `Linear`)로 교체! (`cornel` 매핑도 `npc_cornel_idle_4f.png` 존재 시 우선 사용하도록 `NPC_ASSET_MAP` 확장!)
   - `data/story/pelagos_lore_ko.json`의 `z01` 구역 부제를 PELAGOS 2.0 수심(`"-150m"`) 기준으로 정합화(`"수심 150m · 균열된 유리 회랑"` 등 — 1.0 육상/금지어 0%).
2. **`z00_02` 우물 방 마무리 (사용자 확정 A1):**
   - `z00_02` 유리 비석 → `assets/inkcel/props/glass_tablet.png` 교체!
   - `z00_02` 승강 우물 → 임시 코드 그림(`_draw_inkcel_well()`) 위/주변에 `assets/inkcel/props/harbor_well_frame.png` (`192×128`, `Linear`, 바닥 `y=585` 접지, 우물 구멍 중앙 `x=640`)을 2D 잉크 프레임으로 배치해 항구 2방 완성도 100%!
3. **미전환 구역(`z04` ~ `z13`) 상단 검은 여백 임시 채우기 (사용자 확정 A2):**
   - `z00`·`z01`은 2D 잉크 풀커버(`1280×720`)로 렌더링하고, 아직 Day 3 시점에 구 픽셀 배경(`640×360`)을 쓰는 `z04` ~ `z13` 구역은 카메라 `zoom=1.0`에서 화면 위쪽이 시커멓게 비지 않도록 **임시로 구역별 심해 그라데이션 배경(또는 배경 스프라이트 `scale=Vector2(2.0, 2.0)` 풀커버)**을 깔아 웹 빌드 체험 품질을 보호하세요! *(주의: 기존 테스트 `verify_phase5_4` 등이 `z04~z13` 로드 시 에러나지 않게 확인!)*
4. **전 구역 NPC 대화 방식 `E / ↑` 통일 (사용자 확정 A3):**
   - `pelagos_room_base.gd`에서 항구(`z00`)에만 적용돼 있던 `[E / ↑]` NPC 대화 열기·닫기 방식을 **전 구역 모든 NPC(`z00~z13`)에 동일하게 통일**하세요! (지나가기만 하면 팝업이 자동으로 화면을 가리는 구 방식 제거, NPC 근처에 가면 `[E / ↑] 대화` 안내만 뜨고 누르면 열림/ESC·거리 이탈 시 닫힘!)
5. **2D 잉크·셀 타이틀 화면 교체 (`scripts/ui/title_screen.gd`):**
   - `assets/inkcel/ui/title_pelagos_bg.png` (`1280×720`, `Linear`, `scale=Vector2(1.0, 1.0)`)가 존재하면 구 픽셀 배경(`title_gothic_pool.png`)과 구 픽셀 주인공(`TitleHeroMirror`, `cloak_wet_robe`, `weapons_sheet`) 대신 **2D 잉크·셀 풀 일러스트 배경**으로 표시!
   - 타이틀 로고(`PELAGOS` · `펠라고스`)와 메뉴(`새 여정` / `이어하기` / `설정`)가 일러스트 위에서 가독성 높게 읽히도록 은은한 심해 드롭섀도·황동/옥색 잉크 구분선 폴리싱 (기존 키보드·Enter·ESC·3슬롯 세이브 동작 100% 유지!).
6. **2D 잉크·셀 HUD & 벤치 UI 폴리싱 (`minimal_hud.gd`, `bench_menu.gd`):**
   - `minimal_hud.gd`: `assets/inkcel/ui/hud_vial_full.png` / `hud_vial_empty.png` / `hud_vial_cracked.png` (`72×96`, `Linear`)이 존재하면 구 픽셀 유리병 대신 2D 잉크 유리병으로 표시! (상단 `y <= 52px` 전장 시야 85%+ 유지!)
   - `bench_menu.gd`: 짙은 반투명 심해 남색(`rgba(7, 19, 30, 0.92)`) + 깔끔한 얇은 황동/옥색 2D 잉크 이중 테두리로 2D 잉크·셀 톤 통일!

---

## 2. 수정 허용/금지 범위

### 수정 허용 경로 (`ts4187/world-ui`)
- `scripts/rooms/pelagos_room_base.gd`
- `scripts/rooms/ch01_room_base.gd` *(필요 시 최소 수정)*
- `scenes/rooms/pelagos/Z01Room01Plaza.tscn` ~ `Z01Room06Return.tscn` *(필요 시)*
- `scripts/ui/title_screen.gd`
- `scripts/ui/minimal_hud.gd`
- `scripts/ui/bench_menu.gd`
- `data/story/pelagos_lore_ko.json`

### 절대 금지!
- 공용 보호 영역(`project.godot`, `scripts/core/`, `AGENTS.md`, `tools/`, `.github/`, `.gitignore`)
- 전투·아트·QA 영역(`scripts/player/`, `scripts/combat/`, `scripts/enemies/`, `scripts/vfx/`, `assets/`, `tests/`, `기획/`)
- 영구 보존 원본(`data/story/season1_ko.json`) — **절대 수정 금지!**
- **`git push` 금지**, **`git add .` 절대 금지** (본인이 수정한 파일 경로만 명시적 `git add`!)

---

## 3. 검증 및 로컬 커밋

1. `HOME=/tmp/pelagos_godot_home GODOT_BIN=/opt/homebrew/bin/godot bash tests/run_headless_verify.sh`를 실행해 결과를 확인하세요. *(만약 구 픽셀 프롭/NPC 자동 팝업 등 테스트 어서션과 충돌하는 항목이 있으면 `tests/`를 건드리지 말고 정확히 어느 테스트 몇 줄인지 QA 전달 메모에 적어 주세요!)*
2. `data/story/season1_ko.json` diff `0줄` 확인 후 수정한 파일만 명시적 `git add` & 로컬 커밋:
   ```bash
   git add scripts/rooms/ scripts/ui/ data/story/pelagos_lore_ko.json
   git commit -m "feat(world-ui): Phase 7-1 Day 3 유리 회랑·우물 방·타이틀·HUD 2D 잉크 적용, z04~z13 여백 보정 및 NPC E/↑ 통일"
   ```

---

## 4. 완료 보고 필수 항목
1. 수정 파일 목록·변경 요약·로컬 커밋 해시
2. `z01_01~06`·`z00_02`·타이틀·HUD·벤치 2D 잉크 적용 및 `z04~z13` 여백 보정·전 구역 NPC `E/↑` 통일 확인 결과
3. `run_headless_verify.sh` 결과 (QA 전달 사항이 있다면 명시)
4. 직접 검증한 항목 vs 미검증 항목 구분
