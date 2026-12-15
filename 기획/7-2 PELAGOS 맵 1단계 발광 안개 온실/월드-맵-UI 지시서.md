# [7-2 PELAGOS 맵 1단계 · -350m 발광 안개 온실 4방 + -420m 안개 해파리 협곡 4방] 월드-맵-UI 지시서

## 0. 총괄용 발송 카드
| 항목 | 내용 |
| --- | --- |
| ① 대상 파트 & 순서 | `3. 월드·맵·UI` **A단계 즉시**(아트와 병렬) → **B단계**는 `아트-에셋 지시서.md` 산출물 `main` 병합 후 |
| ② 지시서 경로 | `기획/7-2 PELAGOS 맵 1단계 발광 안개 온실/월드-맵-UI 지시서.md` |
| ③ 실기 캡처 씬 | `Z04Room01Gate` · `Z04Room04Boss` · `Z05Room01Descent` · `Z05Room02Lab` — 확인: 잉크 배경 빈틈 0px, 프롭 접지, 봉인문·격파 후 쌍단검 제단 |
| ④ 머지 주의 | 공용 보호 영역 변경 없음 (`scripts/core/room_manager.gd` 손대지 않음) · `tests/`는 5번 담당이라 손대지 않음 |
| ⑤ PROGRESS 초안 | "Phase 7-2 월드: 온실·협곡 8방 2D 잉크 배경·구역 고유 프롭 9종·봉인문 연결, 수심 z04 350m·z05 420m, 쌍단검 제단 z04_02→z04_04 격파 보상 이전." |

- **담당 파트:** `3. 월드·맵·UI` (`world-ui` · Claude)
- **상태:** A단계 진행 가능 / B단계 보류(아트 병합 대기)
- **선행 조건:** A단계 없음 · B단계는 `assets/inkcel/backgrounds/z04_greenhouse_*.png`, `z05_mistcanyon_*.png`, `assets/inkcel/props/gh_*.png`(4) · `mc_*.png`(5), 모두 13개가 `main`에 있어야 함
- **공통 규칙:** AGENTS.md §5~6 준수 *(Git·LFS 동기화, 강제 푸시 금지, 공용 보호 영역, 2D 잉크·셀 규격, G-1~G-6, 검증/미검증 구분)*
- **이번 작업 수정 파일:** `scripts/rooms/pelagos_room_base.gd`, `scenes/rooms/pelagos/Z04Room02Canopy.tscn`, `scenes/rooms/pelagos/Z04Room04Boss.tscn`, `scripts/ui/map_overlay.gd`, `data/story/pelagos_lore_ko.json`
- **이번 작업 특별 금지:** 8방의 **충돌 모양·출구·스폰 좌표·방 연결은 바꾸지 않습니다** (BFS 32/32 통과 상태 유지). `z04_*`·`z05_*` 구역의 `tablet_lines` 문구는 바꾸지 않습니다. `scripts/enemies/` 보스 코드는 2번 담당이라 손대지 않습니다.
- **상위 기준 문서:** [`기획서.md`](./기획서.md)

> **개정 (2026-12-15):** 디렉터 결정 "z05는 안개 해파리 협곡으로 분리" · "같은 오브젝트를 다시 쓰면 안 돼"에 따라 ① z05 수심 `420m`(z04 `350m`) ② 프롭을 구역 고유 **9종**(z04 4 + z05 5)으로 나눴습니다. 폴더 이름은 링크 유지를 위해 그대로 둡니다.

## 1. 기준 시안 (필수)
![온실 8방 연결도](./시안/01_온실_8방_연결도.png)
![온실 8방 배치 도식](./시안/02_온실_8방_배치_도식.png)

## 2. 목표 및 이유
- 온실 8방의 옛 픽셀 그림을 새 **2D 잉크 배경과 소품**으로 바꿔요.
- 2.0 이야기에 맞게 바꿔요. 쌍단검은 길에서 줍지 않고 **코랄리아를 이기면** 받아요. 수심은 온실(z04) **350m**, 협곡(z05) **420m**예요. 두 구역은 소품도 서로 달라요.
- 왜 지금? 맵을 먼저 끝내기로 했고, 온실이 첫 번째 구역이에요. 전투 연출은 나중에 2번 파트가 붙여요.

## 3. 변경·생성 대상 파일
| 파일 경로 | 신규/수정 | 단계 | 역할 |
| --- | --- | --- | --- |
| `scenes/rooms/pelagos/Z04Room02Canopy.tscn` | 수정 | A | `WeaponAltarDagger` 노드 삭제 |
| `scenes/rooms/pelagos/Z04Room04Boss.tscn` | 수정 | A | `WeaponAltarDagger` 노드 추가 |
| `scripts/rooms/pelagos_room_base.gd` | 수정 | A·B | A: 격파 전 제단 숨김 / B: 잉크 배경·프롭·봉인문 |
| `scripts/ui/map_overlay.gd` | 수정 | A | 지도 라벨 정리 |
| `data/story/pelagos_lore_ko.json` | 수정 | A | z04·z05 이름·수심 |

## 4. 단계별 작업 순서

### A단계 — 에셋이 없어도 바로 할 수 있는 일

**A-1. 쌍단검 제단을 `z04_02`에서 빼기**
1. `scenes/rooms/pelagos/Z04Room02Canopy.tscn`을 엽니다.
2. `[node name="WeaponAltarDagger" parent="." instance=ExtResource("4")]` 블록을 통째로 지웁니다. 현재 위치 `(1080, 545)`, `item_id = "dagger"`인 블록입니다.
3. 이 씬에서 `ExtResource("4")`(`MemoryFragment.tscn`)를 쓰는 다른 노드가 없으면 그 `ext_resource` 줄도 지웁니다. 있으면 그대로 둡니다.
4. `UrgentThought` 등 다른 노드는 건드리지 않습니다.

**A-2. 쌍단검 제단을 `z04_04`에 넣기**
1. `scenes/rooms/pelagos/Z04Room04Boss.tscn`을 엽니다.
2. `MemoryFragment.tscn`을 `ext_resource`로 추가합니다. 새 id를 쓰고, 기존 id와 겹치면 안 됩니다.
3. 루트 아래에 노드를 추가합니다.
   ```
   [node name="WeaponAltarDagger" parent="." instance=ExtResource("<새 id>")]
   position = Vector2(1080, 545)
   fragment_type = 7
   chapter_index = 2
   page_index = 0
   item_id = "dagger"
   ```
4. 이 값들은 A-1에서 지운 블록과 **똑같습니다.** 획득 배너와 저장 처리는 `memory_fragment.gd`가 이미 해 줍니다.

**A-3. 코랄리아를 이기기 전에는 제단 숨기기** (`scripts/rooms/pelagos_room_base.gd`)
1. 새 함수 `_apply_boss_reward_altar_gate() -> void`를 만듭니다.
   - `room_id != "z04_04"`이면 바로 `return` 합니다.
   - `get_node_or_null("WeaponAltarDagger")`로 제단을 찾습니다. 없으면 `return` 합니다.
   - `GameState.is_boss_defeated(boss_id)`가 `false`이면 제단을 `visible = false`, `process_mode = Node.PROCESS_MODE_DISABLED`로 둡니다. 비활성 Area2D는 물리에서 빠지므로 닿아도 반응하지 않습니다.
   - `true`이면 `visible = true`, `process_mode = Node.PROCESS_MODE_INHERIT`로 둡니다.
2. **받침대도 같이 숨깁니다.** `_setup_gothic_props()`는 모든 `memory_fragment.gd` 노드 밑에 `MemoryShrinePedestal_<n>` 받침대를 그립니다.
   - 받침대를 만들 때 제단 노드에 `set_meta("pedestal", ped)`로 연결해 둡니다.
   - 1번 함수에서 받침대의 `visible`도 제단과 똑같이 맞춥니다.
3. 호출 위치는 두 곳입니다.
   - `_ready()`에서 `_setup_gothic_props()`와 `_setup_boss_room_if_needed()`가 끝난 뒤에 1번 부릅니다.
   - `_setup_boss_room_if_needed()`의 `boss.boss_defeated.connect(...)` 콜백 안, `GameState.mark_boss_defeated(boss_id)` **바로 다음 줄**에서 1번 부릅니다.
4. 이렇게 하면 다음처럼 동작합니다.
   - 격파 직후 제단이 나타납니다.
   - 다시 방에 들어오면 이미 격파한 상태이므로 제단이 보입니다.
   - 이미 주웠다면 `memory_fragment.gd`가 스스로 '획득 완료' 상태로 처리합니다.

**A-4. 수심·구역 이름** (`data/story/pelagos_lore_ko.json`)

| 키 | 바꾸기 전 | 바꾼 후 |
| --- | --- | --- |
| `z04.name` | `진주 해초 온실` | `발광 안개 온실` |
| `z04.depth_subtitle` | `수심 210m · 진주빛 해초가 잠든 유리 정원` | `수심 350m · 진주빛 해초가 잠든 유리 정원` |
| `z05.name` | `안개 해파리 협곡` | **그대로** (`안개 해파리 협곡`) |
| `z05.depth_subtitle` | `수심 310m · 기억이 잠든 청록빛 부유 계곡` | `수심 420m · 기억이 잠든 청록빛 안개 협곡` |

다른 키(`tablet_title`, `tablet_lines`, `seal_quote` 등)는 그대로 둡니다. JSON 문법(쉼표·따옴표)이 깨지지 않았는지 꼭 확인합니다.

**A-5. 지도 라벨** (`scripts/ui/map_overlay.gd`)
- `"z04_02"`의 `"label": "4-2 쌍단검"` → `"label": "4-2 해초 수관"`
- `"z04_04"`의 `"label": "4-4 코랄리아"` → `"label": "4-4 코랄리아·쌍단검"`
- `rect`, `exits`, `secret`, `boss` 같은 다른 값은 **바꾸지 않습니다**.

**A-6.** `bash tests/run_headless_verify.sh`로 전체 PASS를 확인한 뒤 A단계만 먼저 커밋·푸시합니다.
- 커밋 메시지 예: `feat(world-ui): 7-2 A단계 쌍단검 z04_04 격파 보상 이전 및 온실 350m·협곡 420m 수심 정리`

### B단계 — 아트 에셋이 `main`에 들어온 뒤

**B-1. 에셋 받기:** `git pull && git lfs pull`을 실행합니다. 그다음 아트 완료 보고의 **프롭 크기표**(가로×세로, 여백 px)를 엽니다.

**B-2. 잉크 배경 켜기** (`pelagos_room_base.gd`의 `INKCEL_ZONE_BG`)
```gdscript
"z04": ["res://assets/inkcel/backgrounds/z04_greenhouse_far.png", "res://assets/inkcel/backgrounds/z04_greenhouse_mid.png"],
"z05": ["res://assets/inkcel/backgrounds/z05_mistcanyon_far.png", "res://assets/inkcel/backgrounds/z05_mistcanyon_mid.png"],
```
- 이 두 줄만 넣으면 다음이 자동으로 바뀝니다. 기존 z00·z01과 같은 경로입니다.
  - `_is_inkcel_zone()`이 `true`가 됩니다.
  - 원경·중경 패럴랙스, 바닥 덮개, 공중 발판 텍스처(`y=602~646` 띠), 옛 픽셀 소품 끄기, 물 반사 끄기
- 옛 픽셀 배경 경로(`_get_zone_bg_paths()`의 `z04_kelp_*`, `z05_jellyfish_*`)는 **지우지 않습니다.** 잉크 파일이 없을 때 쓰는 폴백입니다.

**B-3. 프롭 상수 추가** (기존 `INKCEL_BENCH` 등 상수 아래)
```gdscript
const INKCEL_GH_KELP := "res://assets/inkcel/props/gh_pearl_kelp_pillar.png"
const INKCEL_GH_CORAL := "res://assets/inkcel/props/gh_red_coral_cluster.png"
const INKCEL_GH_DOME := "res://assets/inkcel/props/gh_glass_dome_rib.png"
const INKCEL_GH_SEAL := "res://assets/inkcel/props/gh_arena_seal_gate.png"
# z05 안개 해파리 협곡 전용 (z04 방에서 쓰지 않음)
const INKCEL_MC_JELLY := "res://assets/inkcel/props/mc_glow_jelly_vine.png"
const INKCEL_MC_TANK := "res://assets/inkcel/props/mc_research_glass_tank.png"
const INKCEL_MC_ROCK := "res://assets/inkcel/props/mc_canyon_rock_pillar.png"
const INKCEL_MC_NEST := "res://assets/inkcel/props/mc_jelly_nest_rock.png"
const INKCEL_MC_SEAL := "res://assets/inkcel/props/mc_canyon_seal_gate.png"
```
- 각 프롭의 `_FOOT` 값은 다음처럼 정합니다.
  - 바닥 프롭: `세로/2 - 아래 여백`
  - 천장 프롭: `세로/2 - 위 여백`
- 아트 크기표로 계산한 값을 상수로 둡니다. 추측한 값은 쓰지 않습니다.

**B-4. 방별 프롭 배치표** — 새 함수 `_setup_greenhouse_inkcel_props(floor_y: float)`
- `_setup_gothic_props()` 안, 벤치 그리기 바로 다음에서 부릅니다. 조건: `pelagos_zone_key`가 `z04`·`z05`이고 `_is_inkcel_zone()`이 `true`일 때만 부릅니다.
- 각 프롭은 `_uses_inkcel_prop(path)`로 파일이 있는지 확인한 뒤 `_add_inkcel_sprite(_gothic_props_root, ...)`로 놓습니다.
- 좌표 규칙:
  - 바닥 프롭: `Vector2(x, floor_y - FOOT)`
  - 천장 프롭: `Vector2(x, FOOT)` (꼭대기가 `y=0`)

| 방 | 바닥 프롭 (x, z) | 천장 해파리 덩굴 `MC_JELLY` (x) | 비워 둘 구역 (이유) |
| --- | --- | --- | --- |
| `z04_01` | 해초 기둥 `150, z=2` · 돔 골조 `1200, z=-10` · 산호 `1060, z=2` | — (z04는 천장 프롭 없음) | `540~780` 바닥 우물, `300~540` 천장 출구 |
| `z04_02` | 해초 기둥 `200, z=2` · 산호 `640, z=2` · 돔 골조 `900, z=-10` · 해초 기둥 `1320, z=2` | — | `1000~1240` 바닥 우물 |
| `z04_03` | 산호 `260, z=2` · 돔 골조 `880, z=-10` · 해초 기둥 `1100, z=2` | — | `470~610` 벤치, `520~760` 천장 출구 |
| `z04_04` | 해초 기둥 `110, z=2` · 돔 골조 `640, z=-10` | — | **`320~960` 아레나 바닥 프롭 금지** (전투 가독성), `1080` 제단 |
| `z05_01` | 둥지 바위 `200, z=2` · 암벽 기둥 `1180, z=-10` · 둥지 바위 `1250, z=2` | `260`, `760`, `1200` | `800~1040` 바닥 우물, `400~640` 천장 출구, `640` 레버 |
| `z05_02` | 둥지 바위 `180, z=2` · 연구 수조 `1100, z=2` | `640` | `370~510` 벤치, `860` 닻 대검 제단 |
| `z05_03` | 암벽 기둥 `160, z=-10` · 둥지 바위 `1080, z=2` | `700`, `1100` | `700~940` 바닥 우물, `340~580` 천장 출구 |
| `z05_04` | 둥지 바위 `110, z=2` · 암벽 기둥 `640, z=-10` | `180` | **`320~960` 아레나 바닥 프롭 금지** |

- `z=-10` 돔 골조·암벽 기둥은 중경(`z=-15`)보다 앞, 플레이어보다 뒤에 오는 장식입니다.
- 산호·해초·둥지 바위·수조는 `z=2`로, 기존 벤치·소품과 같은 층입니다.
- **z04 방에는 `GH_*`만, z05 방에는 `MC_*`만** 씁니다. 섞으면 검수 T11에서 불합격입니다.

**B-5. 보스방 봉인문** (`z04_04`·`z05_04`)
1. `is_boss_room`이 `true`이면 구역에 맞는 봉인문을 고릅니다: z04 → `INKCEL_GH_SEAL`(온실 봉인문), z05 → `INKCEL_MC_SEAL`(협곡 봉인문). 파일이 있으면 `SealGateSprite`를 `Vector2(1210, floor_y - <그 문의 FOOT>)`, `z=3`으로 놓습니다.
2. `GameState.is_boss_defeated(boss_id)`가 `true`면 처음부터 놓지 않습니다.
3. 격파 콜백(A-3과 같은 곳)에서 `create_tween()`으로 `modulate:a`를 `1 → 0`, `0.4초` 동안 줄인 뒤 `queue_free()` 합니다.
4. 이 그림은 **보기만** 하는 것입니다. 실제로 막는 것은 기존 `_right_exit_locked`가 맡으므로 충돌체는 추가하지 않습니다.

**B-6. 확인**
- Godot에서 8방을 하나씩 열어 다음 4가지를 눈으로 봅니다.
  - 배경 이음새, 빈틈 없음
  - 바닥 프롭이 `y=585`에 접지
  - 천장 프롭이 위쪽 끝에 붙어 있음
  - 프롭이 출구를 가리지 않음
- `bash tests/run_headless_verify.sh` 전체 PASS를 확인합니다.
- 확인이 끝나면 커밋·푸시합니다.

## 5. 확정 수치
- 바닥 윗면 `y=585`, 화면 `1280×720`, zoom 1.0, Linear 필터
- 쌍단검 제단 `(1080, 545)` · 봉인문 `x=1210` · 페이드 `0.4초`
- 아레나 바닥 프롭 금지 구간 `x=320~960`
- 수심 z04 `350m` · z05 `420m`

## 6. 합격 기준 (DoD)
- [ ] `z04_02`에 `WeaponAltarDagger` 없음, `z04_04`에 있음 (격파 전 숨김·비활성, 격파 후 표시)
- [ ] `z05_02` `WeaponAltarGreatsword` 그대로
- [ ] 배너 수심이 z04 `350m`·z05 `420m`, z05 이름 `안개 해파리 협곡`, 지도 라벨에 "쌍단검"은 `z04_04`에만 있음
- [ ] (B) 8방 모두 잉크 배경으로 그려지고 옛 픽셀 배경·소품이 보이지 않음
- [ ] (B) 부유 프롭 0건, 출구 가림 0건, 아레나 `320~960` 바닥 프롭 0건
- [ ] 충돌·출구·연결 변경 0건 → 기존 BFS 테스트 32/32 PASS
- [ ] `bash tests/run_headless_verify.sh` 전체 PASS · `SCRIPT ERROR 0건`

## 7. 완료 보고
- A·B 각 커밋 해시
- 직접 검증 / 미검증 표 (예: 게임패드, Web 내보내기는 미검증)
- 실기 캡처는 발송 카드 ③의 4개 씬으로 찍고, 아티팩트로만 보여 줍니다. 저장소에는 커밋하지 않습니다.
  - 그중 `Z04Room04Boss`는 **격파 전 봉인문** 1장과 **격파 후 제단** 1장, 2장을 찍습니다.
