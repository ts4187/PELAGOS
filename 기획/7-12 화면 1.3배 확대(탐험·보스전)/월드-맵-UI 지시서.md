# 7-12 월드·맵·UI 지시서 — 방 배율 1.3 · 보스방 카메라 당김 · 보스 시작 자리

> 받는 파트: **3. 월드·맵·UI** (`world-ui`) · 보내는 곳: 1-B. 메인 기획 · 2026-12-22
> 모델 판정: **Opus** (보스방 카메라 식은 새 로직이고 전투·검수와 맞물림)
> 함께 읽을 것: `./기획서.md` (이 지시서만으로도 착수할 수 있게 썼다)

![1.3배에서 보이는 넓이 (첫 보스방)](./시안/01_1.3배_보이는_넓이_첫_보스방.png)

## 1. 목표 (한 줄)

탐험과 보스전 화면을 **1.3배로 확대**한다. 보스방에서는 카메라가 **보스 쪽으로 조금 당겨져서** 보스와 주인공이 늘 같이 보이게 한다.

## 2. 왜 하나

- 지금은 1280×720 방이 화면에 통째로 보여 주인공이 작다. 디렉터가 1.0·1.3·1.5배를 실기로 비교해 **1.3배**로 정했다 (12/22).
- 1.3배에서 보이는 넓이는 **약 985×554**다. 방 끝에 주인공이 서 있으면 반대쪽 보스가 화면 밖으로 나가 **공격 예고 자세를 못 볼 수 있다.** 그래서 보스방은 카메라를 보스 쪽으로 당긴다 (디렉터 선택).

## 3. 열 파일과 손대면 안 되는 파일

**고칠 파일 (이 4개만)**

| 파일 | 할 일 |
|---|---|
| `scripts/rooms/ch01_room_base.gd` | 방 배율 숫자 1.3, 보스방 카메라 당김 |
| `scripts/rooms/pelagos_room_base.gd` | 안전 지점 되돌림 때도 당김 목표로 스냅 (1곳) |
| `scenes/rooms/pelagos/Z01Room05Boss.tscn` | WaveBoss 시작 x 980 → 900 |
| `scenes/rooms/pelagos/Z04Room04Boss.tscn` | CoraliaBoss 시작 x 940 → 900 |

**절대 손대지 않는 파일**

- `scripts/core/pelagos_camera.gd` — 공용 보호 영역. 배율 숫자 `FIXED_ZOOM`은 **총괄이 main에서** 바꾼다. 여기서 바꾸지 않는다.
- `project.godot`, `AGENTS.md`, `tests/`, `scripts/enemies/`, `assets/`, `PROGRESS.md`, `data/story/season1_ko.json`
- HUD·타이틀·메뉴·지도·대화창 (`scripts/ui/`, `scenes/ui/`) — 화면 위에 붙는 층이라 배율을 받지 않는다. **고칠 것이 없다.**

## 4. 단계별 순서

### 1단계. 방 배율 숫자 (`scripts/rooms/ch01_room_base.gd` 19~21줄)

지금:
```gdscript
# PelagosCamera.FIXED_ZOOM과 같은 1280x720 네이티브 배율 (Phase 7-1 2D 잉크·셀 전환)
const EXPLORE_CAMERA_ZOOM := Vector2(1.0, 1.0)
const BOSS_CAMERA_ZOOM := Vector2(1.0, 1.0)
```
바꾼 뒤:
```gdscript
# PelagosCamera.FIXED_ZOOM과 같은 값이어야 한다 (Phase 7-12: 놀이 화면 1.3배, 보이는 넓이 약 985x554)
const EXPLORE_CAMERA_ZOOM := Vector2(1.3, 1.3)
const BOSS_CAMERA_ZOOM := Vector2(1.3, 1.3)
```
- 탐험과 보스가 **같은 값**이다 (디렉터 결정).
- `_setup_camera`의 바닥 한계 식(`view_h = ceil(720 / BASE_CAMERA_ZOOM.y)`)은 **그대로 둔다.** 1.3이면 `view_h = 554`, 바닥 y=585인 방의 바닥 한계는 629가 되어 바닥이 보인다.

### 2단계. 보스방 카메라 당김 (`scripts/rooms/ch01_room_base.gd`)

**(1) 상수와 함수 하나를 더한다** (1단계 상수 바로 아래 또는 카메라 함수 근처)

```gdscript
# Phase 7-12: 보스방에서 카메라 목표를 주인공과 보스의 가운데 쪽으로 당긴다
const BOSS_FRAME_PULL := 0.5          # 0 = 주인공만, 0.5 = 둘의 가운데
const BOSS_FRAME_PLAYER_KEEP := 280.0 # 목표가 주인공에게서 가로로 이만큼까지만 멀어진다


func _get_camera_follow_target() -> Vector2:
	var p := player.global_position
	if not is_boss_room:
		return p
	var boss := _find_boss_node() as Node2D
	if boss == null or not is_instance_valid(boss) or boss.get("is_defeated") == true:
		return p
	var mid_x := lerpf(p.x, boss.global_position.x, BOSS_FRAME_PULL)
	var x := clampf(mid_x, p.x - BOSS_FRAME_PLAYER_KEEP, p.x + BOSS_FRAME_PLAYER_KEEP)
	return Vector2(x, p.y)
```

- 가로만 당긴다. 세로는 주인공 그대로다 (보스는 모두 화면 세로 안에 들어온다).
- `280`의 이유: 화면 반 폭 약 492px에서 카메라 앞보기(64px)와 데드존(54px)을 빼고도 주인공이 화면 끝에서 **약 90px 안쪽**에 남는 값이다. 숫자를 바꾸지 않는다.
- 보스가 쓰러지면(`is_defeated == true`) 바로 주인공만 따라가는 방식으로 돌아간다.
- 보스 6명 스크립트에 모두 `is_defeated`가 있는 것을 확인했다. 옛 Ch01~Ch03 보스처럼 이 변수가 없는 보스는 `get`이 `null`을 돌려주므로 `== true` 비교로 쓴다 (`bool(...)`로 바꾸지 않는다). `_find_boss_node()`는 `pelagos_room_base.gd`(1383줄)가 이미 보스 이름 목록으로 찾아 준다.

**(2) 카메라에 주인공 위치를 넘기던 곳 4곳을 이 함수로 바꾼다**

| 위치 (지금 줄) | 지금 | 바꾼 뒤 |
|---|---|---|
| `ch01_room_base.gd` 800줄 근처 `_setup_camera` 안 | `pcam.snap_to_target(player.global_position, ...)` | `pcam.snap_to_target(_get_camera_follow_target(), ...)` |
| `ch01_room_base.gd` 1085줄 근처 `reset_death_visuals` 안 | `snap_to_target(player.global_position, ...)` | `snap_to_target(_get_camera_follow_target(), ...)` |
| `ch01_room_base.gd` 1123줄 근처 `follow_target` 호출 | `follow_target(player.global_position, float(player.facing), delta, player.velocity.x)` | `follow_target(_get_camera_follow_target(), float(player.facing), delta, player.velocity.x)` |
| `pelagos_room_base.gd` 1379줄 근처 안전 지점 되돌림 | `snap_to_target(player.global_position, ...)` | `snap_to_target(_get_camera_follow_target(), ...)` |

- 둘째 인자 `player.facing`과 넷째 인자 `player.velocity.x`는 **그대로** 둔다.
- 보스 등장·격파 연출 중에는 지금처럼 카메라를 따라가지 않는다 (`_boss_cinematic.is_playing()` 조건 그대로).
- 탐험 방은 함수가 `player.global_position`을 그대로 돌려주므로 **동작이 지금과 똑같다.**

### 3단계. 보스 시작 자리 2곳

방 왼쪽 끝에서 들어오면 카메라가 더 왼쪽으로 갈 수 없어서 화면 오른쪽 끝이 x≈985다. 보스 몸이 그보다 오른쪽이면 잘린다. 입장 간격(주인공 시작 x=180 ↔ 보스)을 **720px 이하**로 맞춘다.

| 파일 | 노드 | 지금 | 바꾼 뒤 |
|---|---|---|---|
| `scenes/rooms/pelagos/Z01Room05Boss.tscn` | `WaveBoss` | `position = Vector2(980, 465)` | `position = Vector2(900, 465)` |
| `scenes/rooms/pelagos/Z04Room04Boss.tscn` | `CoraliaBoss` | `position = Vector2(940, 560)` | `position = Vector2(900, 560)` |

- y는 바꾸지 않는다. 나머지 4개 보스방(Z05 860, Z08 840, Z09 860, Z13 840)은 그대로다.
- 옮긴 뒤 보스가 벽·발판에 끼지 않는지, 보스 패턴이 벽에 막히지 않는지 에디터에서 눈으로 본다. 끼면 **멈추고 보고한다** (임의로 다른 값으로 바꾸지 않는다).

### 4단계. 스스로 확인

1. `bash tests/run_headless_verify.sh`를 돌린다. **이 브랜치만으로는 배율과 관련된 테스트(검수 지시서 §3의 11곳, 연출 뒤 배율 복귀 확인 2곳)가 실패하는 것이 정상이다** (공용 카메라 숫자와 테스트는 다른 파트가 같은 시간에 넣는다). 그것들 **말고 다른 실패가 0건**이어야 한다. `SCRIPT ERROR` 0건.
2. 가능하면 로컬에서 `scripts/core/pelagos_camera.gd`의 `FIXED_ZOOM`을 **임시로** 1.3으로 바꿔 실행해 보고, 확인 뒤 **반드시 되돌린다** (커밋에 넣지 않는다). 볼 것:
   - Z01 보스방 입장 직후 보스 몸 전체와 주인공이 함께 보이는가
   - 보스 반대쪽 끝까지 걸어가도 주인공이 화면 끝에 붙지 않는가
   - 1280 탐험 방에서 화면 끝에 방 바깥(검은 빈 곳)이나 배경 그림 끝이 보이지 않는가
3. `git status`로 고친 파일이 §3의 4개뿐인지 확인한다. `scripts/core/`가 바뀌어 있으면 되돌린다.

## 5. 합격 기준

- [ ] `EXPLORE_CAMERA_ZOOM`과 `BOSS_CAMERA_ZOOM`이 모두 `Vector2(1.3, 1.3)`
- [ ] `_get_camera_follow_target()` 하나로 4곳이 바뀌었고, 탐험 방은 결과가 주인공 위치와 같다
- [ ] Z01·Z04 보스 시작 x가 900
- [ ] 배율 관련 테스트 외 실패 0건, `SCRIPT ERROR` 0건
- [ ] 고친 파일 4개뿐, `scripts/core/`·`data/story/season1_ko.json` 무수정

## 6. 완료 보고 (총괄에게)

- 커밋 해시 (한국어 커밋 메시지, push는 총괄 지시에 따름)
- 고친 줄 목록
- 직접 확인한 것 / 못 한 것을 나눠서 (예: 임시 1.3 실행을 했는지, 캡처했다면 아티팩트로)
- 보스가 벽에 끼는 등 이상이 있으면 그 방 이름과 캡처
