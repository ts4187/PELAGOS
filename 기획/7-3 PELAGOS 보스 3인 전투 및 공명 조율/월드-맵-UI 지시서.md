# [7-3 PELAGOS 보스 3인 전투 및 공명 조율] 월드·맵·UI 지시서

## 0. 총괄용 발송 카드
| 항목 | 내용 |
| --- | --- |
| ① 대상 파트 & 순서 | `3. 월드·맵·UI` — W-1(설정 메뉴, main ② 후) ∥ W-2(물기둥 표식, 바로 가능) → W-3(대사 넣기, 6번 완료 후) |
| ② 지시서 경로 | `기획/7-3 PELAGOS 보스 3인 전투 및 공명 조율/월드-맵-UI 지시서.md` |
| ③ 실기 캡처 씬 | 설정 메뉴(타이틀 → 설정) · `Z05Room04Boss.tscn` (표식 위치) |
| ④ 머지 주의 | **main 선행 반영 필요:** W-1은 `scripts/core/game_state.gd`에 `show_attack_range`가 생긴 뒤(기획서 §4-1 ②). 이 파일을 이 워크트리에서 고치지 않습니다 |
| ⑤ PROGRESS 초안 | "7-3 월드·UI: 설정 '공격 범위 보기'(기본 꺼짐) 추가, z05_04 따뜻한 물기둥 표식 3개, 코랄리아·펠라기아·카일 2.0 대사 반영" |

- **담당 파트:** `3. 월드·맵·UI` (`world-ui` · Claude)
- **상태:** W-2 진행 가능 / W-1 보류(main ② 대기) / W-3 보류(6번 대사 대기)
- **선행 조건:** W-1: `main`에 `game_state.gd` ② 반영 · W-3: `6. 스토리·서사` 대사 확정본 커밋
- **공통 규칙:** AGENTS.md §5~6 준수
- **이번 작업 수정 파일:** `scripts/ui/settings_overlay.gd` · `scenes/rooms/pelagos/Z05Room04Boss.tscn` · `data/story/pelagos_lore_ko.json`
- **이번 작업 특별 금지:**
  - `scripts/core/` 전부 — `show_attack_range` 변수·저장은 main에서 1번 총괄이 넣습니다
  - **방의 충돌 모양·출구·스폰·방 연결 변경 금지** (7-2와 같은 규칙, BFS 32/32 유지). 표식은 `Marker2D`만
  - 아래 4가지는 **이번에 만들지 않습니다** — 디렉터 결정으로 1-B의 "오브젝트 사전" 배치표에서 정한 뒤 따로 지시합니다: `z04_04` 발판 산호 줄기 연결 · `z04_03`↔`z04_04` 산호문 지름길 · "노래하는 조개" 연습 장소 · 노틸라크 결투장 밖 대시 물살 통로
  - `data/story/season1_ko.json` 영구 무수정
- **상위 기준 문서:** [`기획서.md`](./기획서.md) · 수치 원본 [`PELAGOS 스킬·전투 설계 인계서 1차.md`](../스킬%20및%20전투%20설계/PELAGOS%20스킬·전투%20설계%20인계서%201차.md) §2-3, §10-5, §11

---

## 1. 기준 시안

![펠라기아 물기둥 표식](./시안/02_펠라기아_물기둥_표식.png)

![보스 공통 예고 타임라인](./시안/01_보스공통_예고_타임라인.png)

---

## 2. 목표 및 이유

- 설정 메뉴에 **"공격 범위 보기"**를 넣습니다. 평소에는 점선 없이 보스의 자세와 반짝임만으로 공격을 읽게 하고, 어려운 사람만 켜서 점선을 보게 하려는 것입니다 (기본 꺼짐).
- 펠라기아 2페이즈에서 **따뜻한 물기둥**이 솟을 자리를 방 안에 표시해 둡니다. 전투 파트가 이 표식 위치에서 물기둥을 세웁니다.
- 6번 스토리 파트가 쓴 **2.0 대사**를 게임 데이터에 넣습니다. 지금 코랄리아 대사는 1.0 설정('빈 그릇')이라 2.0과 맞지 않습니다.

---

## 3. 변경·생성 대상 파일

| 파일 경로 | 신규/수정 | 단계 | 역할 |
| --- | --- | --- | --- |
| `scripts/ui/settings_overlay.gd` | 수정 | W-1 | "공격 범위 보기" 줄 추가 |
| `scenes/rooms/pelagos/Z05Room04Boss.tscn` | 수정 | W-2 | `WarmColumns` 노드 + `Marker2D` 3개 |
| `data/story/pelagos_lore_ko.json` | 수정 | W-3 | 코랄리아 1차·펠라기아·카일 대사 |

---

## 4. 단계별 작업 순서

### W-1. 설정 메뉴 "공격 범위 보기" (main ② 반영 후)

1. `git pull`로 main의 `game_state.gd`에 아래 3가지가 있는지 먼저 확인합니다. 없으면 **멈추고** 1번 총괄에 "main ② 대기"로 보고합니다.
   - `var show_attack_range: bool = false`
   - `save_settings()` / `load_settings()`에 `"show_attack_range"` 키
   - `signal show_attack_range_changed(enabled: bool)`
2. `scripts/ui/settings_overlay.gd`의 `_build_rows()` 안 `defs` 배열에서 `{"id": "vibration", ...}` **바로 다음 줄**에 넣습니다.
   ```gdscript
   {"id": "attack_range", "label": "공격 범위 보기"},
   ```
3. `_adjust_current(dir)`의 `match row_id:`에 한 갈래를 더합니다. 좌우 어느 쪽을 눌러도 켬/끔이 뒤집힙니다.
   ```gdscript
   "attack_range":
       GameState.show_attack_range = not GameState.show_attack_range
       GameState.show_attack_range_changed.emit(GameState.show_attack_range)
   ```
4. `_refresh_rows()`의 `match row["id"]:`에 표시를 더합니다.
   ```gdscript
   "attack_range":
       val.text = "켬" if GameState.show_attack_range else "끔"
   ```
5. 설정 저장은 기존 흐름(메뉴를 닫을 때 `GameState.save_settings()`)을 그대로 씁니다. 따로 저장 호출을 넣지 마세요. 만약 지금 코드가 닫을 때 저장하지 않는다면, 그 사실을 보고만 하고 고치지 않습니다.
6. 기본값은 **끔**입니다. 새 저장 파일·기존 저장 파일(키 없음) 모두 끔으로 시작해야 합니다.

### W-2. 펠라기아 결투장 물기둥 표식 (바로 가능)

1. `scenes/rooms/pelagos/Z05Room04Boss.tscn`을 엽니다 (에디터 또는 텍스트).
2. 루트 `Z05Room04Boss` 아래에 `Node2D` 하나를 만들고 이름을 **`WarmColumns`**로 합니다.
3. 그 아래에 `Marker2D` 3개를 만듭니다. 이름과 위치는 정확히:

| 이름 | position |
| --- | --- |
| `WarmColumnMarker1` | `Vector2(425, 585)` |
| `WarmColumnMarker2` | `Vector2(845, 585)` |
| `WarmColumnMarker3` | `Vector2(1120, 585)` |

4. 왜 이 자리인가 (위 시안 참고):
   - 425: `Platform1`(220~380)과 `PlatformClimb1`(470~630) 사이 빈칸
   - 845: `PlatformClimb2`(650~810)와 `Platform2`(880~1040) 사이 빈칸
   - 1120: `Platform2` 오른쪽, `RightExit`(1244~)보다 왼쪽
   - 세 곳 모두 위로 막는 발판이 없어 물기둥(폭 68px, 바닥 → y=140)이 천장 근처 펠라기아까지 닿습니다.
5. **바닥(`Floor`)·발판·출구·스폰은 한 픽셀도 바꾸지 않습니다.** 물기둥 그림과 동작은 2번 전투 파트가 이 표식을 읽어 만듭니다.
6. 이 좌표는 오브젝트 사전 z05 배치표가 나오면 다시 확인될 수 있습니다 (그때 1-B가 지시).

### W-3. 2.0 대사 넣기 (6번 완료 후)

1. 6번 스토리 파트가 커밋한 대사 확정본 `기획/서사 및 세계관/PELAGOS 스토리/04_인게임 대사/7-3 보스 3인 대사 확정본.md`을 엽니다 (6번이 경로를 바꿨으면 완료 보고의 경로). **문구는 한 글자도 바꾸지 않고** 그대로 옮깁니다.
2. `data/story/pelagos_lore_ko.json`에서 아래 키를 바꾸거나 더합니다.

| JSON 경로 | 지금 | 할 일 |
| --- | --- | --- |
| `bosses.coralia_1.intro_line` | 1.0 '빈 그릇' 대사 | 6번 확정본 "코랄리아 1차 등장"으로 교체 |
| `bosses.coralia_1.retreat_line` | 1.0 대사 | 6번 확정본 "코랄리아 1차 퇴장(쌍단검을 꽂고 떠남)"으로 교체 |
| `rival.coralia_first.line` | 1.0 대사 | 6번 확정본에 "첫 조우" 대사가 있으면 교체, 없으면 그대로 두고 보고 |
| `bosses.pelagia.intro_line` | 있음 | 6번 확정본 "펠라기아 등장"으로 교체 |
| `bosses.pelagia.kyle_confession` | **없음** | **새 키.** 문자열 배열. 6번 확정본 "카일 고백"의 줄 순서대로 (약 3초 장면이라 1~3줄) |
| `bosses.pelagia.defeat_line` | 없음 | 6번 확정본에 "펠라기아 끝(용서)" 대사가 있으면 새 키로 추가 |
| `bosses.nautilarch` | | **바꾸지 않음** (노틸라크는 대사 없음) |

3. JSON 문법이 깨지지 않았는지 확인합니다 (`python3 -c "import json;json.load(open('data/story/pelagos_lore_ko.json'))"`).
4. 2번 전투 파트는 `GameState.get_pelagos_boss_lore("pelagia").get("kyle_confession", [])`로 읽습니다. 키 이름을 바꾸지 마세요.

---

## 5. 확정 수치

- 표식 좌표: (425, 585) · (845, 585) · (1120, 585) — 바닥 윗면 `y = 585`
- "공격 범위 보기" 기본값: **끔**, 저장 키 `"show_attack_range"`
- 설정 줄 위치: "패드 진동" 바로 아래

## 6. 합격 기준 (DoD)

- [ ] 설정 메뉴에 "공격 범위 보기 — 끔"이 "패드 진동" 아래에 보이고, 좌/우로 켬·끔이 바뀜
- [ ] 게임을 껐다 켜도 마지막 값이 유지됨 / 키가 없는 옛 설정 파일은 끔으로 시작
- [ ] `Z05Room04Boss.tscn`에 `WarmColumns/WarmColumnMarker1~3`이 정확한 좌표로 있음
- [ ] `Z05Room04Boss.tscn`의 `Floor`·`Platform*`·`*Exit`·`Spawns` 변경 0줄 (git diff로 확인)
- [ ] `pelagos_lore_ko.json` 파싱 OK, `bosses.pelagia.kyle_confession`이 배열
- [ ] `level-design` BFS 32/32방, 소프트락 0건
- [ ] `bash tests/run_headless_verify.sh` 전체 PASS · `SCRIPT ERROR 0건` · `data/story/season1_ko.json` 무수정
- [ ] `scripts/core/` 변경 0줄

## 7. 완료 보고

- 단계별 커밋 해시 (W-1 · W-2 · W-3).
- 직접 검증 / 미검증 표 (macOS 에디터 실기, 게임패드, Web).
- 실기 캡처(아티팩트만, 저장소 커밋 금지): 설정 메뉴 "공격 범위 보기" 줄 1장 · `Z05Room04Boss` 에디터 화면에 표식 3개가 보이는 1장.
- 보고는 `1. 총괄·PM`에게 합니다.
