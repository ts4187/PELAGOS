# [7-6 도트 시절 전량 삭제] 월드-맵-UI 지시서

## 0. 총괄용 발송 카드
| 항목 | 내용 |
| --- | --- |
| ① 대상 파트 & 순서 | `3. 월드·맵·UI` — **1차:** U2 · U3 · U4 (바로) → `main` M-1(사용자 승인 뒤) → U1a (5번 Q1 · M-1 병합 뒤, 2번 K2와 같은 날) → **2차:** U5 (4번 묶음 V 승인 뒤, 2번 K3와 같은 날) → **최종:** U1b (맵 2단계 뒤) |
| ② 지시서 경로 | `기획/7-6 도트 시절 전량 삭제 및 2D 잉크셀 전면 재제작/월드-맵-UI 지시서.md` |
| ③ 실기 캡처 씬 | `TitleScreen` · `Z00Room01Harbor`(유리병 HUD · 벤치 · 우물) · `Z01Room02Hub`(봉인문 · 유리판) · `Z08Room02Belfry`(마리나 → 세레나·코넬) · `Z04Room02Canopy`(도트 구역 회귀) — 확인: 빈 그림 0, 화면이 1차 전과 같음, 마리나 0 |
| ④ 머지 주의 | `scripts/core/room_manager.gd`는 공용 보호 → **M-1은 `main`에서 사용자 승인 후.** 7-5 M단계도 `room_manager.gd`를 고치므로 **7-5 M 먼저, M-1은 그 위에.** U1a는 시즌1 방 씬을 지우므로 **5번 Q1(테스트 정리) · M-1이 먼저 병합된 뒤.** `scripts/player/` · `scripts/vfx/`는 2번 담당 |
| ⑤ PROGRESS 초안 | "Phase 7-6 월드·UI: 시즌1 방 19개·이야기 오버레이 삭제, 잉크셀 예비 도트 경로 삭제(타이틀·z00·HUD·벤치·봉인문·유리판·NPC), 마리나 삭제(2.0), 도트 필터 제거." |

- **담당 파트:** `3. 월드·맵·UI` (`world-ui` · Claude)
- **모델 판정:** ① 새 결정 아니요 ② 여러 파트 아니요 ③ 수정·삭제 파일 4개 이상 **예(씬 19개 + 스크립트 약 10개)** → **Opus**
- **상태:** U2 · U3 · U4는 바로 가능 · M-1은 사용자 승인 대기 · U1a는 Q1 · M-1 대기 · U5는 묶음 V 대기
- **공통 규칙:** AGENTS.md §1·§5 준수 *(Git·LFS 동기화, 강제 푸시 금지, 공용 보호 영역은 `main`에서만·사용자 승인 후, 한국어 주석·커밋, 검증/미검증 구분)*
- **이번 작업 특별 금지:**
  - **세이브 키를 지우거나 바꾸지 않습니다** (`respawn_room_id` · `equipped_*` · `abilities` 등).
  - **부적(`ui/charms`) 아이콘 코드는 지우지 않습니다** — 7번 답(기획서 D-3) 대기.
  - **아직 잉크셀이 없는 구역(z04 · z05 · z08 · z09 · z11 · z13)의 도트 배경 · 바닥 타일 · 소품 코드는 지우지 않습니다** — 7-2 · 맵 2단계가 새 그림과 함께 바꿉니다. 지금 지우면 화면이 빕니다.
  - 새 코드에 "잉크셀이 없으면 도트로" 예비 경로를 쓰지 않습니다 (기획서 D-1).
  - `data/story/season1_ko.json` 영구 무수정. `pelagos_lore_ko.json`의 `marina` 항목은 **지우지 말고 남겨 둡니다** (6-1 서사 파트 결정 대기 · 대사 ID 보호) — 코드가 부르지만 않게 합니다.
- **상위 기준 문서:** [`기획서.md`](./기획서.md) §4 · §5 · [`교체 원장.md`](./교체%20원장.md) · `기획/서사 및 세계관/PELAGOS 2.0 스토리 인계서.md` 96 · 114줄(마리나 삭제)

## 1. 기준 시안
![삭제 순서도](./시안/02_삭제_순서도.png)

화면을 새로 그리는 작업이 아니라 **지우는 작업**입니다. 합격 기준은 "1차 전과 화면이 같다"입니다 — 5번이 전·후 캡처를 나란히 놓고 비교합니다.

## 2. 목표 및 이유
- 디렉터가 정했어요: **도트 시절은 전부 지운다. 일관성이 제일 중요하다.**
- 지금 본편 방 코드(`pelagos_room_base.gd`)의 엄마가 **시즌1 병원 방 코드**(`ch01_room_base.gd`)예요. 그리고 시즌1 방 19개가 아직 게임에 등록돼 있어요. 아무도 안 가는 방이에요.
- 잉크셀 그림이 이미 있는데도 "혹시 없으면 도트로" 하는 **예비 길**이 여기저기 남아 있어요. 잉크셀이 있으니 예비 길은 필요 없어요.
- 2.0 스토리에서 **마리나는 삭제**됐어요. 그런데 `Z08Room02Belfry`에 아직 마리나가 서 있어요.

## 3. 변경·생성 대상 파일
| 파일 경로 | 신규/수정/삭제 | 단계 | 역할 |
| --- | --- | --- | --- |
| `scenes/rooms/Ch01Room01Entrance.tscn` 외 `Ch0*.tscn` **19개** | **삭제** | U1a | 시즌1 방 |
| `scripts/rooms/ch03_preview_room.gd` | **삭제** | U1a | 시즌1 미리보기 방 |
| `scenes/ui/CinematicStoryOverlay.tscn` · `scripts/ui/cinematic_story_overlay.gd` | **삭제** | U1a | 시즌1 이야기 그림 오버레이 (`play_cutscene()` 호출 0곳 = 죽은 코드) |
| `scripts/rooms/ch01_room_base.gd` | 수정 (U1a) → 합친 뒤 **삭제** (U1b) | U1a · U1b | 본편 방의 부모 |
| `scripts/rooms/pelagos_room_base.gd` | 수정 | U2 · U3 · U4 · U5 · U1b | 예비 경로 · 마리나 · 필터 · 포고 가시 |
| `scripts/ui/title_screen.gd` | 수정 | U2 · U4 | 도트 타이틀 예비 무대 삭제 |
| `scripts/ui/minimal_hud.gd` | 수정 | U2 | 도트 유리병 예비 삭제 |
| `scripts/ui/memory_overlay.gd` | 수정 | U1a | 시즌1 삽화 경로 삭제 (그림 없으면 글만) |
| `scripts/ui/bench_overlay.gd` · `bench_menu.gd` | 수정 | U5 | 부드러운 입자 → 잉크셀 빛 셀 |
| `scripts/rooms/pelagos_late_features.gd` · `scripts/objects/memory_fragment.gd` | 수정 | U4 · U5 | 필터 · `InkFxPlayer` |
| `scenes/rooms/pelagos/Z08Room02Belfry.tscn` | 수정 | U3 | 마리나 → 세레나·코넬 |
| `scripts/core/room_manager.gd` | 수정 (`main`) | M-1 | 시즌1 방 등록 삭제 |

## 4. 단계별 작업 순서

### 시작 전 (매번)
```bash
git pull
git lfs pull
git status   # 남의 변경이 없는지 확인
```

---

### U2 — 잉크셀이 이미 있는 것의 도트 예비 길 지우기 (1차, 바로)
줄 번호는 12/16 `main` `9309fe4` 기준입니다. 바뀌었으면 `grep -n "<도트 경로>"`로 찾습니다.

| # | 파일 · 위치 | 지금 | 이렇게 |
| --- | --- | --- | --- |
| 1 | `pelagos_room_base.gd` `_get_zone_bg_paths()` 192줄 `"z00"` | 도트 `assets/backgrounds/z00_harbor_*.png` | `"z00"` 줄을 지웁니다 (z00은 `INKCEL_ZONE_BG`가 맡음) |
| 2 | 같은 함수 206~216줄 `ch01/ch02/ch03` 경로 | 시즌1 배경 | 시즌1 갈래를 지웁니다. 모르는 구역이면 `push_error` + 빈 배열 |
| 3 | `pelagos_room_base.gd` 687줄 `bench_path` | 도트 벤치 | 잉크셀 `INKCEL_BENCH`만. 없으면 `push_error` |
| 4 | 같은 파일 712줄 `door_path` | 도트 봉인문 | 잉크셀 `INKCEL_SEAL_DOOR`만 |
| 5 | 같은 파일 783줄 | 도트 유리판 | 잉크셀 `INKCEL_TABLET`만 |
| 6 | 같은 파일 20~26줄 `NPC_ASSET_MAP` + 944~945줄 | `"base"` 도트 시트 예비 | `orphe` · `kyle_hub` · `kyle_canyon` · `cornel` · `serena`의 `"base"` 예비를 쓰지 않게: `"ink"`가 있으면 잉크셀만, 도트로 돌아가지 않음. **`bron`은 잉크셀이 없으니 7-4가 들어올 때까지 그대로** |
| 7 | `minimal_hud.gd` 141~143줄 | 도트 유리병 3장 | 지웁니다 (16~18줄 잉크셀 유리병만) |
| 8 | `title_screen.gd` 90줄 `_setup_gothic_title_stage()` | 잉크셀 타이틀이 없으면 도트 무대(배경 · 망토 · 무기 시트, 95 · 109 · 110줄) | 도트 무대 부분을 지우고 잉크셀 무대만. 함수 이름도 `_setup_title_stage()`로 |

**끝났다는 표시:** 교체 원장 **A-2** 줄의 경로가 `scripts/`에 0곳 (단 `bron`과 2번 몫 제외).

### U3 — 마리나 삭제 (1차, 바로)
2.0 인계서 96줄: "`z08_02`에 마리나가 있고 세레나가 없음 → 마리나 삭제. 세레나를 항구 유리 서고에 배치하고 성당 안내는 코넬이 맡음."
1. 먼저 `기획/6-1 PELAGOS 2.0 스토리 전환/월드-맵-UI 지시서.md` **단계 4**가 이미 끝났는지 확인합니다. (12/16 기준 `Z08Room02Belfry.tscn` 42줄에 `npc_id = "marina"`가 남아 있어 **아직 안 됨**.)
2. 단계 4대로 합니다: `Z08Room02Belfry`의 마리나 NPC → **코넬**(성당 안내)로, 세레나는 **항구 유리 서고**(`z00`)에 둡니다. 대사는 `pelagos_lore_ko.json`의 코넬 · 세레나 항목을 씁니다.
3. `pelagos_room_base.gd` 24줄 `"marina"` 항목을 지웁니다. 23 · 26줄 `cornel` · `serena`의 `"base": "npc_marina"`는 U2-6에서 이미 안 쓰게 됐습니다 — 키째 지웁니다.
4. `grep -rn "marina" scripts scenes` → 0줄. (`pelagos_lore_ko.json`의 항목은 남김 — 특별 금지 참고)

### U4 — 도트 필터 지우기 (1차, 바로)
1. `grep -rn "TEXTURE_FILTER_NEAREST" scripts/rooms scripts/ui scripts/objects` (12/16 기준 `pelagos_room_base` 15 · `ch01_room_base` 14 · `title_screen` 5 · `pelagos_late_features` 4 · `memory_fragment` 1).
2. 줄을 **지웁니다** (프로젝트 기본 `Linear`를 따르게). `TEXTURE_FILTER_LINEAR`로 바꿔 쓰는 것은 부모가 다른 필터를 쓰는 특별한 경우만.
3. 아직 도트 그림을 쓰는 구역(z04 등)의 줄도 지금 지웁니다 (기획서 §5).
4. `scenes/rooms/` · `scenes/ui/` · `scenes/objects/`의 `texture_filter = 1`(Nearest) 지정도 찾아 지웁니다: `grep -rn "texture_filter = 1" scenes/rooms scenes/ui scenes/objects`.

### M-1 — 시즌1 방 등록 삭제 (`main`, 사용자 승인 뒤)
1. **7-5 M단계가 `main`에 들어간 뒤**에 합니다 (같은 파일).
2. `main` 워크트리에서 `git pull && git lfs pull`.
3. `scripts/core/room_manager.gd` 41줄 `# === Legacy Ch01-Ch03 Vertical Slice Rooms (backward compatibility) ===`부터 시즌1 방 등록 **18줄**(`"ch01_01"` ~ `"ch03_06"` 등)을 지웁니다.
4. `respawn_player`의 `target_room.begins_with("ch")` 처리(7-5 M2)는 **남깁니다** — 옛 세이브가 `ch01_01`을 들고 와도 `z00_01`로 보내 주는 안전장치입니다.
5. `grep -n '"ch0' scripts/core/room_manager.gd` → 0줄.
6. 커밋: `refactor(core): 7-6 M-1 시즌1 방 등록 18줄 삭제`

### U1a — 시즌1 방과 죽은 오버레이 지우기 (1차, Q1 · M-1 병합 뒤, 2번 K2와 같은 날)
1. **씬 삭제:** `scenes/rooms/Ch0*.tscn` 19개, `scripts/rooms/ch03_preview_room.gd`.
2. **이야기 오버레이 삭제:** `scenes/ui/CinematicStoryOverlay.tscn` · `scripts/ui/cinematic_story_overlay.gd`. 그리고 `ch01_room_base.gd`에서 이걸 부르는 줄을 지웁니다: 14줄 `CINEMATIC_STORY_SCENE`, 55줄 `_cinematic_story`, 768~770줄 생성, 1036줄 · 1193줄 `is_open` 확인.
3. **`ch01_room_base.gd`의 시즌1 전용 갈래 지우기** — 지금 `chapter_number` · `ch_num` · `room_id == "ch..."` 확인이 33곳입니다.
   - 판단법: 그 갈래가 **본편 방(`pelagos_room_base`가 `super`로 부르거나, 엔진이 부르는 `_ready` · `_process` 등)에서 실행될 수 있으면 남깁니다.** `room_id`가 `"ch"`로 시작할 때만 도는 갈래, 시즌1 장(章) 번호로만 도는 연출(역회전 시계 톱니 `_draw_reverse_clock_gear`, 병원 심전도 선, 수영장 물 반사 중 시즌1 전용 부분, `_setup_rival_coralia`의 `ch02_01` 갈래 등)은 지웁니다.
   - **도트 바닥 타일(`_setup_gothic_tiles`)은 남깁니다** — z04 등 아직 도트인 구역이 씁니다 (교체 원장 B-맵2).
   - 지운 함수 · 남긴 함수를 **표로 완료 보고에 적습니다** (U1b 때 그대로 씀).
4. **`memory_overlay.gd`:** 82줄 시즌1 삽화 경로(`assets/story/vignettes/ch%02d_p%d.jpg`)를 지우고, 삽화가 없으면 **글만** 보여 주게 합니다. 2.0 기억 조각 그림은 오브젝트 사전 단계에서 `assets/inkcel/story/`로 새로 들어옵니다 (교체 원장 B-사전). 3줄 · 4줄 영어 머리 주석도 한국어로.
5. 확인: `grep -rn "Ch0[0-9]Room\|ch03_preview\|CinematicStory\|cinematic_story\|assets/story/" scripts scenes` → **0줄**.
6. 그림 파일(`assets/story/` 등)은 **지우지 않습니다** — 4번 D1이 같은 날 지웁니다. 지운 경로 목록을 완료 보고에 적습니다.

---

### U5 — 묶음 V 경로 교체 (2차, 4번 묶음 V 승인 뒤, 2번 K3와 같은 날)
| 도트 → 잉크셀 | 고칠 곳 |
| --- | --- |
| `PixelFxPlayer.spawn` → `InkFxPlayer.spawn` (2번 K3가 만든 새 재생기, 부르는 모양 같음) | `pelagos_late_features.gd` 117 · 166 · 259줄 |
| `assets/tiles/pogo_spike.png` → `assets/inkcel/props/pogo_spike.png` | `pelagos_room_base.gd` 463줄 |
| `assets/vfx/soft_particle.png` → `assets/inkcel/vfx/glow_cell.png` | `bench_overlay.gd` 57줄 |

- 예비 경로 없이 한 번에 바꿉니다. 새 그림의 크기가 도트와 다르면 **크기를 줄이거나 늘리지 말고** 4번 표의 중심점에 맞춰 오프셋만 고칩니다 (기획서 D-5).

### U1b — 부모 스크립트 합치기 (최종 게이트 직전, 맵 2단계 병합 뒤)
- 맵 2단계로 도트 바닥 타일 · 도트 배경 갈래가 사라지면 `ch01_room_base.gd`에 남는 것은 **본편 방 공용 기능**(카메라 · 출구 · 오버레이 · 사망 · 입력)뿐입니다.
- 그때 `pelagos_room_base.gd` 1줄 `extends "res://scripts/rooms/ch01_room_base.gd"` → `extends Node2D`로 바꾸고, U1a 표에서 "남김"인 함수를 옮긴 뒤 `ch01_room_base.gd`를 지웁니다. 세부 지시는 그때 1-B가 이 파일에 덧붙입니다.
- **지금(1차)은 하지 않습니다** — 7-2 B · 7-5 B1(맵 3층)이 같은 파일을 고치고 있어 충돌 위험이 큽니다.

## 5. 합격 기준 (DoD)
- [ ] U2: 교체 원장 A-2 경로(3번 몫)가 `scripts/` · `scenes/`에 0곳
- [ ] U3: `grep -rn "marina" scripts scenes` 0줄, `Z08Room02Belfry`에 코넬, 항구에 세레나
- [ ] U4: 3번 폴더 `TEXTURE_FILTER_NEAREST` 0줄, 씬 `texture_filter = 1` 0곳
- [ ] M-1: `room_manager.gd`에 `"ch0` 0줄, `begins_with("ch")` 안전장치는 남음
- [ ] U1a: Ch 씬 0개, `CinematicStory` · `assets/story/` 0줄, 지운/남긴 함수 표 제출
- [ ] U5: `PixelFxPlayer` · `assets/tiles/pogo_spike` · `soft_particle` 0줄 (3번 몫)
- [ ] `bash tests/run_headless_verify.sh` 100% · `SCRIPT ERROR` 0건
- [ ] 실기 캡처: 1차 전 · 후 나란히 — 타이틀 · z00 · z01 · z08_02 · z04 화면이 같음 (마리나 자리만 다름)
- [ ] 세이브 키 무변경 · `data/story/season1_ko.json` 무수정

## 6. 완료 보고
1. 단계별 커밋 해시 (U2 · U3 · U4 / M-1 / U1a / U5)
2. **지운 그림 경로 목록** (교체 원장 줄 번호와 함께) — 4번이 같은 날 지울 수 있게
3. U1a 함수 표 (지움 / 남김 / 이유)
4. 실기 캡처 갤러리 (1차 전 · 후 나란히)
5. 직접 검증 / 미검증 구분
