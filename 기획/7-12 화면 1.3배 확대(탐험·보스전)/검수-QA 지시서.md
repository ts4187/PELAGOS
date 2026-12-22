# 7-12 검수·QA 지시서 — 테스트 11곳 갱신 · 보스 화면 안 테스트 추가 · 32방·보스 6명 실기 검수

> 받는 파트: **5. 검수·QA** (`qa-review`) · 보내는 곳: 1-B. 메인 기획 · 2026-12-22
> 모델 판정: **Opus** (새 테스트 추가 + 실기 판정 기준 포함)
> 함께 읽을 것: `./기획서.md`

![1.3배에서 보이는 넓이 (첫 보스방)](./시안/01_1.3배_보이는_넓이_첫_보스방.png)

## 1. 목표 (한 줄)

놀이 화면이 **1.3배**가 된 뒤에도 테스트가 모두 통과하게 고치고, 방 32곳과 보스 6명을 실기로 확인해 디렉터가 볼 결과.md를 만든다.

## 2. 왜 하나

- 디렉터가 탐험·보스전 화면을 1.3배로 확대하기로 했다 (12/22). 지금 테스트는 "배율이 1.0이어야 한다"고 확인하고, 화면 위 끝을 `카메라 y - 360`(1.0배 기준)으로 계산한다. 1.3배에서는 화면 위 끝이 `카메라 y - 360/1.3 ≈ 카메라 y - 277`이다.
- 보스방 카메라는 이제 보스 쪽으로 당겨진다 (월드 파트 작업). 보스가 화면 안에 들어오는지 **자동으로도** 확인해야 한다.

## 3. 1단계 — 테스트 고치기 (자기 브랜치, `tests/`만)

**손대는 곳**: `tests/` 아래 5개 파일. **그 밖은 전부 읽기 전용**이다 (`scripts/`, `scenes/`, `assets/`, `기획/`, `project.godot`, `AGENTS.md`, `PROGRESS.md`, `data/story/season1_ko.json`).

배율을 비교할 때는 `==` 대신 **`is_equal_approx`**를 쓴다 (1.3은 소수라 정확히 같지 않을 수 있다). 상수 하나를 파일 위쪽에 둔다:

```gdscript
const PLAY_ZOOM := Vector2(1.3, 1.3)  # Phase 7-12 놀이 화면 배율
```

### (가) 배율 확인 8곳

| 파일 | 줄(현재) | 지금 | 바꾼 뒤 |
|---|---|---|---|
| `tests/verify_phase4_17_polish.gd` | 69 | `cam1.zoom == Vector2(1.0, 1.0)` | `cam1.zoom.is_equal_approx(PLAY_ZOOM)` |
| 같은 파일 | 99 | `base_boss_zoom == Vector2(1.0, 1.0)` | `base_boss_zoom.is_equal_approx(PLAY_ZOOM)` |
| `tests/verify_phase5_1_pelagos.gd` | 105 | `zoom_v == Vector2(1.0, 1.0)` | `zoom_v.is_equal_approx(PLAY_ZOOM)` |
| `tests/verify_phase4_16_renewal.gd` | 49 | `... and cam1.zoom == Vector2(1.0, 1.0)` | `... and cam1.zoom.is_equal_approx(PLAY_ZOOM)` |
| 같은 파일 | 63 | `... and cam5.zoom == Vector2(1.0, 1.0)` | `... and cam5.zoom.is_equal_approx(PLAY_ZOOM)` |
| `tests/verify_phase5_4_level_graph_and_metrics.gd` | 102 | `cam_a.zoom == Vector2(1.0, 1.0)` | `cam_a.zoom.is_equal_approx(PLAY_ZOOM)` |
| 같은 파일 | 143 | `cam.zoom == Vector2(1.0, 1.0)` | `cam.zoom.is_equal_approx(PLAY_ZOOM)` |
| `tests/verify_phase5_2b_map_and_combat.gd` | 97 | `cam.zoom == Vector2(1.0, 1.0)` | `cam.zoom.is_equal_approx(PLAY_ZOOM)` |

- 각 줄의 **설명 글자**(예: `"... == Vector2(1.0, 1.0)"`, `"zoom=(1,1)"`, `"exact 1x zoom"`)도 1.3으로 고친다. 머리 주석(`zoom=1.0`, `zoom 1.0x`)도 같이 고친다.
- `tests/verify_phase4_15c_cinematics.gd` 84·100줄의 `room_cam.zoom == base_zoom`은 **방 값과 같은지**를 보는 것이라 숫자를 안 바꿔도 된다. 다만 `is_equal_approx`로 바꿔 둔다.

### (나) 화면 위 끝 계산 3곳 (`tests/verify_phase5_2b_map_and_combat.gd`)

| 줄(현재) | 지금 | 바꾼 뒤 |
|---|---|---|
| 146 | `var cam_top := cam.global_position.y - 360.0` | `var cam_top := cam.global_position.y - 360.0 / cam.zoom.y` |
| 347 | `var pel_cam_top := pel_cam.global_position.y - 360.0` | `var pel_cam_top := pel_cam.global_position.y - 360.0 / pel_cam.zoom.y` |
| 651 | `var wb_cam_top := wb_cam.global_position.y - 360.0` | `var wb_cam_top := wb_cam.global_position.y - 360.0 / wb_cam.zoom.y` |

- 위 주석 3곳(145·346·650줄 `zoom=1.0 (1280x720) 뷰포트 상단 = … - 360.0`)과 설명 글자의 `zoom=1.0`도 고친다.
- 작성자 계산: 1.3배에서 보스방 카메라 세로 중심은 352, 화면 위 끝은 75다. Pelagia 머리(326)와 Nautilarch 머리(327)는 `75 + 26 = 101`보다 아래라 **통과가 예상된다.** 실패하면 숫자를 고치지 말고 그대로 보고한다.

### (다) 새 테스트 1개 — 보스가 입장 직후 화면 안에 있다

새 파일 `tests/verify_phase7_12_zoom_framing.gd` (기존 테스트 파일 형식을 따른다)를 만들고, `tests/run_headless_verify.sh`의 목록에 넣는다.

보스방 6곳 (`scenes/rooms/pelagos/` 의 `Z01Room05Boss`, `Z04Room04Boss`, `Z05Room04Boss`, `Z08Room04Boss`, `Z09Room04Boss`, `Z13Room04Boss`) 각각:

1. 방을 불러와 `physics_frame` 2번 기다린다.
2. `Camera2D.zoom`이 `PLAY_ZOOM`과 같은지 본다.
3. 화면 사각형 = 가운데 `cam.global_position`, 반 크기 `(640 / zoom.x, 360 / zoom.y)`.
4. **보스 위치 x ± 80**이 화면 사각형 가로 안에 있는지 본다.
5. **주인공 위치 x ± 30**이 화면 사각형 가로 안에 있는지 본다.
6. 방 이름과 보스 x, 화면 왼쪽·오른쪽 끝을 출력한다.

> 이 테스트는 월드 파트의 보스 자리 이동(Z01·Z04 → x=900)과 보스 쪽 당김이 들어와야 통과한다. 자기 브랜치에서 실패하는 것은 정상이다.

### (라) 자기 브랜치 확인

`bash tests/run_headless_verify.sh`를 돌려 **문법 오류·`SCRIPT ERROR` 0건**만 확인한다. 배율 테스트 실패는 이 단계에선 정상이다 (공용 카메라 숫자는 총괄이 main에서 같은 시간에 바꾼다). 커밋하고 총괄에게 해시를 보낸다.

## 4. 2단계 — 병합 뒤 실기 검수 (총괄의 시작 신호를 받은 뒤)

### 자동

- [ ] `bash tests/run_headless_verify.sh` 100% 통과, `SCRIPT ERROR` 0건
- [ ] 새 테스트에서 보스 6곳 모두 보스·주인공이 화면 안
- [ ] `data/story/season1_ko.json` 무수정

### 실기 (godot-forge 또는 Web 빌드 캡처)

| 번호 | 볼 것 | 합격 |
|---|---|---|
| V1 | 탐험 방 32곳 입장 직후 1장씩 | 방 바깥 검은 빈 곳 0, 배경 그림 끝·이음매 0, 바닥이 화면 안에 보임 |
| V2 | 1280×720 방 중 3곳(Z00 항구, Z01 광장, Z04 발판 많은 방)에서 위·아래 끝까지 이동 | 위 0~75px 띠로 올라갔을 때도 배경이 비지 않음. 3단 발판이 한 화면에 들어오는지 기록 |
| V3 | 보스 6명 입장 직후 | 보스 몸 전체 + 주인공이 한 화면 |
| V4 | 보스 6명 싸움 중, 주인공이 보스 반대쪽 끝까지 이동 | 주인공이 화면 끝에 붙지 않음(약 90px 안쪽). 보스 몸이 잘린 순간이 있으면 **보스 이름·패턴 이름·캡처**를 기록 (불합격이 아니라 다음 단계 화살표 후보 자료) |
| V5 | 보스 등장 연출 건너뛰기 / 끝까지 보기, 격파 연출 | 끝난 뒤 배율 1.3으로 복귀 |
| V6 | 주인공 사망 → 부활 | 배율 1.3, 카메라가 주인공(보스방이면 당김 위치)으로 바로 맞춰짐 |
| V7 | 타이틀·HUD·메뉴·지도·대화창·벤치 | 7-11 때와 크기·위치가 같음 (나란히 비교) |
| V8 | 흔들림 100% / 50% / 0% | 0%에서 흔들림 0. 100%에서 너무 크게 느껴지는지 의견 기록 (숫자는 고치지 않음) |
| V9 | 주인공 확대 모습 | 7-11 시트가 1.3배에서 매끈한지, 머플러·눈·꼬리 방울이 보이는지 |
| V10 | 옛 그림(브론 NPC, 배경) | 흐림·자글거림 정도를 기록만 (범위 밖 메모 자료) |

## 5. 결과 보고

- 결과 파일: `게임 검수/2026-12-22/7-12 화면 1.3배 확대/결과.md`
- 맨 위에 **1.0배(7-11 결과) vs 1.3배 나란히 비교 그림** `00_1.0배_vs_1.3배.png`를 넣는다. 같은 방(Z01 광장)과 같은 보스방(Z01 보스) 2쌍.
- 그 아래 `01_*.png`~ 실기 캡처를 V 번호 순서로 넣는다.
- 판정 표: V1~V10 합격/불합격/기록, 자동 테스트 결과 숫자.
- 직접 확인한 것과 못 한 것(예: Web 빌드, 게임패드)을 나눠 쓴다.
- 완료 보고 때 비교 그림과 핵심 캡처를 아티팩트 갤러리로 디렉터에게 바로 보여 준다. **디렉터가 직접 보고 승인해야 끝난다.**
