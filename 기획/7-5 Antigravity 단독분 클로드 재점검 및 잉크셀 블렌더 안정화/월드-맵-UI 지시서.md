# [7-5 Antigravity 단독분 클로드 재점검 · 맵 3층] 월드-맵-UI 지시서

## 0. 총괄용 발송 카드
| 항목 | 내용 |
| --- | --- |
| ① 대상 파트 & 순서 | `3. 월드·맵·UI` **A단계 즉시**(A1~A3) → **A4**는 전투·코어 M1이 `main`에 들어간 뒤 → **B단계**(3층 시차)는 ⓐ 7-2 B단계 병합 + ⓑ 아트 파일럿 ② **사용자 승인** + ⓒ `assets/inkcel/backgrounds/rooms/z01_01_*.png` 3장이 `main`에 있을 때 |
| ② 지시서 경로 | `기획/7-5 Antigravity 단독분 클로드 재점검 및 잉크셀 블렌더 안정화/월드-맵-UI 지시서.md` |
| ③ 실기 캡처 씬 | `Z13Room04Boss`(엔딩 제단 패널) · `Z09Room03Sanctuary`(진실 벽화 문구) · `Z01Room01Plaza`(3층 — 카메라 왼끝·가운데·오른끝 3장) |
| ④ 머지 주의 | 공용 보호 영역 변경 없음 · `pelagos_room_base.gd`는 **7-2 B단계와 같은 파일** → B단계는 7-2 병합 **뒤에** 시작 · `tests/`는 5번 담당 |
| ⑤ PROGRESS 초안 | "Phase 7-5 월드: 엔딩 제단 2.0 이름·본문, 지름길 재진입 보정, z01_01 원경·중경·근경 3층 시차(Parallax2D, 방별 폭·반복 0) 파일럿." |

- **담당 파트:** `3. 월드·맵·UI` (`world-ui` · Claude)
- **모델 판정:** ① 새 결정 아니요(기획서 D-2·D-3에서 확정) ② 여러 파트 아니요 ③ 수정 파일 4개 이상 **예(4개)** → **Opus**
- **상태:** A1~A3 진행 가능 / A4 M1 대기 / B단계 보류(위 ⓐⓑⓒ)
- **공통 규칙:** AGENTS.md §1·§5~6 준수 *(Git·LFS 동기화, 강제 푸시 금지, 공용 보호 영역, 2D 잉크·셀 `1280×720`·`zoom=1.0`·`Linear`, G-1~G-6, 검증/미검증 구분, 한국어 주석·커밋)*
- **이번 작업 수정 파일:** `scripts/rooms/pelagos_late_features.gd` · `data/story/pelagos_lore_ko.json` · `scripts/rooms/pelagos_room_base.gd` · `scripts/ui/map_overlay.gd`
- **이번 작업 특별 금지:** 엔딩 **ID**(`ending_a_lighthouse`·`ending_b_liberation`·`ending_c_dawn_song`)는 바꾸지 않습니다(세이브). 엔딩 C **조건**은 바꾸지 않습니다(R-18 — 공명 음차를 얻을 길이 아직 없음). 32방의 충돌 모양·출구·스폰·연결은 바꾸지 않습니다. 옛 픽셀 구역(z04~z13)의 `ParallaxBackground` 경로는 이번에 건드리지 않습니다. `season1_ko.json` 영구 무수정.
- **상위 기준 문서:** [`기획서.md`](./기획서.md) §5 D-2·D-3 · [`재점검 점검표.md`](./재점검%20점검표.md) R-02·R-08·R-09·R-10·R-14

## 1. 기준 시안 (필수)
![맵 3층 구조도](./시안/01_맵_3층_구조도.png)
![근경 허용 구역](./시안/02_근경_허용구역.png)
![블렌더 3층 시험 렌더](./시안/03_블렌더_3층_시험렌더.png)

## 2. 목표 및 이유
- **엔딩 이름이 옛날 거예요.** 게임 안 엔딩 제단은 아직 "꺼지지 않는 등대 / 심연의 해방 / 여명의 노래"라고 써요. 2.0 이야기에서는 **"영원한 온실 / 정직한 겨울 / 새벽의 첫 숨결"** 이에요. 화면 글자만 바꿔요.
- **지름길 문이 한 번 더 밟아야 열려요.** 문 안에 선 채로 레버를 열면 바로 안 넘어가요. 바로 넘어가게 해요.
- **맵을 3장으로 겹쳐요.** 지금은 그림 2장(원경·중경)뿐이고 1280px마다 똑같이 반복돼요. 원경·중경·**근경(화면 앞)** 3장을 방 폭에 딱 맞게 깔아서, 걸을 때 앞뒤 깊이가 느껴지게 해요. 먼저 `z01_01` 광장 1방에서만 해 봐요.

## 3. 변경·생성 대상 파일
| 파일 경로 | 신규/수정 | 단계 | 역할 |
| --- | --- | --- | --- |
| `scripts/rooms/pelagos_late_features.gd` | 수정 | A1 | 엔딩 패널·벽화 문구 2.0, 죽은 코드 정리 |
| `data/story/pelagos_lore_ko.json` | 수정 | A1 | `endings` 3개 제목·부제·본문 |
| `scripts/rooms/pelagos_room_base.gd` | 수정 | A2·A4·B1 | 지름길 재진입 · 대시 관문 판정 · 3층 시차 |
| `scripts/ui/map_overlay.gd` | 수정 | A3 | 머리 주석 |

## 4. 단계별 작업 순서

### 시작 전 (매번)
```bash
git pull
git lfs pull
git status
```

### A1. 엔딩 2.0 이름·본문 (R-10 · R-14)

**① `data/story/pelagos_lore_ko.json` → `"endings"` 안 3개** — 본문은 `기획/서사 및 세계관/PELAGOS 2.0 스토리 인계서.md` §3 엔딩 표 '내용'을 그대로 나눈 문장이에요. 새로 지어 쓰지 마세요.

| ID (그대로) | `title` | `subtitle` | `lines` (2줄) |
| --- | --- | --- | --- |
| `ending_a_lighthouse` | `엔딩 A · 영원한 온실` | `제4화음을 바친 순례자` | `"제0호의 제4화음을 새로운 사슬이자 동력으로 바친다."` · `"4만 명은 살지만 고래의 고통은 영원하다."` |
| `ending_b_liberation` | `엔딩 B · 정직한 겨울` | `고래의 숨을 끊은 순례자` | `"고래의 숨을 끊는다."` · `"온실은 꺼지고, 사체가 100년간 생태계를 되살린다."` |
| `ending_c_dawn_song` | `엔딩 C (진엔딩) · 새벽의 첫 숨결` | `원념을 달랜 순례자` | `"동료의 원념을 달랜다."` · `"늙은 고래가 눈을 감으며 어린 고래에게 노래를 물려주고, 어린 고래는 온기를 스스로 나눈다."` |

- `subtitle` 3개는 1-B가 인계서 문장에서 줄인 임시 문구예요. 6번 스토리 파트가 나중에 다듬을 수 있어요 (그때는 6번 인계서를 따라요).

- JSON 문법(쉼표·따옴표)이 깨지지 않게 조심해요. 고친 뒤 `python3 -c "import json;json.load(open('data/story/pelagos_lore_ko.json'))"`로 열리는지 확인해요.

**② `scripts/rooms/pelagos_late_features.gd`**
| 대략 줄 | 지금 | 바꾼 뒤 |
| --- | --- | --- |
| 119 | `gs.call("acquisition_banner_requested_emit") if false else gs.emit_signal(` | `gs.emit_signal(` (앞의 죽은 코드 삭제, 들여쓰기 유지) |
| 123 | `"코랄리아가 최종 결전(오르카노스)에 동행하며 진 엔딩 C가 개방됩니다!"` | `"고래 심장 제단에서 엔딩 C '새벽의 첫 숨결'을 고를 수 있습니다"` |
| 184 | `"✦ 각성한 진실의 벽화 (진 엔딩 조건 달성)"` | `"✦ 각성한 진실의 벽화 (엔딩 C 개방)"` |
| 338 | `"[1] 엔딩 A · 꺼지지 않는 등대 — 스스로 등불이 되어 유리 도시를 지킨다"` | `"[1] 엔딩 A · 영원한 온실 — 4만 명은 살지만 고래의 고통은 영원하다"` |
| 339 | `"[2] 엔딩 B · 심연의 해방 — 천 년의 속박을 끊고 고래를 외해로 돌려보낸다"` | `"[2] 엔딩 B · 정직한 겨울 — 고래의 숨을 끊고, 사체가 바다를 되살린다"` |
| 340 (깨어 있을 때) | `"[3] 엔딩 C (진 엔딩) · 여명의 노래 — 코랄리아와 함께 도시와 고래를 함께 구원한다"` | `"[3] 엔딩 C · 새벽의 첫 숨결 — 원념을 달래고, 노래를 물려준다"` |
| 340 (잠김) | 그대로 | 그대로 |

- 왜 '코랄리아와 함께'를 지우나요? 2.0에서 코랄리아는 **끝까지 맞서는 라이벌**이라 동행하지 않아요.
- 패널 폭(780px, 17px 글자)을 넘지 않는지 실기에서 확인해요. 넘치면 " — " 뒤를 더 짧게 줄이되 **뜻은 바꾸지 않아요.**
- `choose_ending()`·키 입력의 **조건**(`awake`)은 건드리지 않아요.

### A2. 지름길 문 재진입 (R-08) — `pelagos_room_base.gd`
- 왜? 출구(`LeftExit` 등)는 `body_entered`(들어오는 순간 1번)만 봐요. 문 안에 이미 서 있으면 레버를 열어도 신호가 다시 안 와요.
- 할 일:
  1. 출구 4개의 "넘어가도 되나?" 판단(바리어·잠금·지름길 확인)을 **함수 하나**로 뽑아요. 예: `_try_exit(side: String) -> void`. 기존 `body_entered` 람다는 이 함수를 부르게 바꿔요. **판단 내용은 그대로** 옮겨요.
  2. `_refresh_pelagos_gates()` 맨 끝에 "플레이어가 지금 출구 영역 안에 있으면 `_try_exit()`" 를 넣어요: `exit_area.overlaps_body(player)`.
  3. 단, `RoomManager.is_transitioning()`이면 아무것도 안 해요 (두 번 넘어가기 방지).
- 바꾸지 않는 것: 출구 위치·크기, 지름길 ID, 레버 배너 문구.

### A3. 지도 머리 주석 (R-09) — `map_overlay.gd`
- 3~4줄을 한국어로: `## 무테두리 선화 월드맵 오버레이 (PROCESS_MODE_ALWAYS). PELAGOS 32방(z00~z13) + 옛 Ch01~03 16방(레거시, 지도에 안 나옴).`
- 옛 Ch 칸 데이터(`ch01_01`…)는 지우지 않아요.

### A4. 대시 관문 판정 (R-02) — 전투·코어 **M1이 `main`에 들어간 뒤**
- `pelagos_room_base.gd` `_refresh_pelagos_gates()`의 `var unlocked := GameState.has_tide_dash or bool(GameState.abilities.get("wave_dash", false))` → `var unlocked := GameState.has_tide_dash`
- 다 하면 `grep -rn "abilities.get" scripts/rooms/pelagos_room_base.gd` 결과 0줄. *(`ch01_room_base.gd`·`breakable_wall.gd`·`memory_fragment.gd`는 레거시라 이번엔 두어요 — R-03 재설계 때 함께.)*

**A단계 마무리**
```bash
bash tests/run_headless_verify.sh
git status
git add scripts/rooms/pelagos_late_features.gd data/story/pelagos_lore_ko.json scripts/rooms/pelagos_room_base.gd scripts/ui/map_overlay.gd
git commit -m "fix(world): 7-5 A단계 — 엔딩 2.0 이름·본문, 지름길 재진입, 대시 관문 판정 단일화, 지도 주석"
git push
```

### B1. 맵 3층 시차 — `z01_01` 파일럿 (보류 조건 ⓐⓑⓒ가 모두 풀린 뒤)

**층 규격 (기획서 D-3 — 숫자를 바꾸지 마세요)**
| 층 | 파일 | 노드 | `scroll_scale` | `repeat_size` | `z_index` | 그림 폭 (`z01_01` 방 폭 1440) |
| --- | --- | --- | :---: | :---: | :---: | :---: |
| ① 원경 | `assets/inkcel/backgrounds/rooms/z01_01_far.png` | `Parallax2D` "InkFar" | `(0.2, 0.0)` | `(0, 0)` | -25 | 1312 |
| ② 중경(플레이) | `…/rooms/z01_01_mid.png` | `Parallax2D` "InkMid" | `(1.0, 1.0)` | `(0, 0)` | -15 | 1440 |
| ③ 근경 | `…/rooms/z01_01_near.png` | `Parallax2D` "InkNear" | `(1.35, 1.0)` | `(0, 0)` | **10** | 1496 |

- 그림 폭 공식: `1280 + (방 폭 − 1280) × scroll_scale`. 높이는 모두 720.
- `z_index 10`인 이유: 플레이어(5)·공격 범위 힌트(7)·패링 줄(8)보다 **앞**, 적 탄환(20)·보스 섬광(12)·피격 링(18~22)보다 **뒤** → 근경이 탄막을 가리지 않아요.

**할 일**
1. **방별 3층 파일이 있는지** 보는 함수를 만들어요:
   ```gdscript
   ## 이 방 전용 원경·중경·근경 3장이 모두 있으면 경로 3개를, 하나라도 없으면 빈 배열을 돌려준다 (7-5 D-3).
   func _get_room_layer_paths() -> Array[String]:
   	var base := "res://assets/inkcel/backgrounds/rooms/%s_" % room_id
   	var out: Array[String] = [base + "far.png", base + "mid.png", base + "near.png"]
   	for p in out:
   		if not ResourceLoader.exists(p):
   			return []
   	return out
   ```
2. **중경 경로를 한곳에서 고르게** 해요. 지금 `INKCEL_ZONE_BG[pelagos_zone_key][1]`을 직접 쓰는 곳이 4군데예요(바닥 덮개 `_setup_inkcel_floor_cover`, 공중 발판 `_setup_inkcel_platforms`, 우물 벽 `_draw_inkcel_well`, 레이어 깔기). `_get_inkcel_mid_path()` 하나를 만들어 **방별 중경이 있으면 그것, 없으면 구역 중경**을 돌려주고, 4군데 모두 이 함수를 부르게 바꿔요.
3. `_setup_parallax_layers()`에서 `_is_inkcel_zone()` 분기 안에:
   - 방별 3층이 있으면 → 새 함수 `_setup_room_three_layers(paths)` 실행 후 `return`
   - 없으면 → 지금의 `_setup_inkcel_zone_layers()` (2장 반복) 그대로
4. `_setup_room_three_layers(paths)`:
   - 위 표대로 `Parallax2D` 3개를 **방 노드의 자식**으로 붙여요 (`ParallaxBackground` 아래가 아님 — `Parallax2D`는 일반 2D 노드라 `z_index`로 앞뒤를 정해요).
   - 각 `Parallax2D` 안에 `Sprite2D` 하나: `centered = false`, `position = Vector2.ZERO`, `texture_filter = LINEAR`(기존 `_add_inkcel_sprite` 사용), `z_index`는 `Parallax2D` 쪽에 줘요.
   - 반복 없음: `repeat_size = Vector2.ZERO`.
   - 근경에는 그림자·빛 효과를 더하지 않아요 (그림 그대로).
5. `_exit_tree()`에 따로 끊을 시그널은 없어요 (새로 연결하는 시그널이 없음).
6. **하지 않는 것:** 다른 방·다른 구역에 3층 적용, God Rays 셰이더 추가(파일럿 승인 뒤 별도 지시), 옛 픽셀 구역 코드 변경.

**B1 마무리**
```bash
bash tests/run_headless_verify.sh
git add scripts/rooms/pelagos_room_base.gd
git commit -m "feat(world): 7-5 B1 — z01_01 원경·중경·근경 3층 시차(Parallax2D, 방별 폭·반복 0), 중경 경로 단일화"
git push
```

## 5. 합격 기준 (DoD)
**A단계**
- [ ] `Z13Room04Boss` 엔딩 패널에 "영원한 온실 / 정직한 겨울 / 새벽의 첫 숨결" — 옛 이름 0, "코랄리아와 함께" 0, 글자 넘침 0
- [ ] 엔딩을 고른 뒤 나오는 제목·본문이 위 표와 글자 하나까지 같음
- [ ] 진실 벽화 해독 배너 2번째·3번째 줄이 새 문구
- [ ] 엔딩 C는 지금처럼 **진실 각성만으로** 열림 (조건 변화 0)
- [ ] 지름길 출구 영역 안에 서서 레버를 열면 **바로** 다음 방으로 넘어감 · 한 번만 넘어감
- [ ] `grep -n "if false else" scripts/rooms/pelagos_late_features.gd` 0줄 · `pelagos_room_base.gd`의 `abilities.get` 0줄(A4 뒤)

**B단계**
- [ ] `Z01Room01Plaza`에서 카메라 왼끝·가운데·오른끝 3위치 모두 원경·중경·근경 **빈틈 0px**, 반복 이음새 0
- [ ] 카메라가 오른쪽으로 100px 갈 때 원경 20px · 중경 100px · 근경 135px 이동 (±2px)
- [ ] 바닥 윗면 `y=585`에 플레이어 발 접지 오차 0px (중경 기준), 공중 발판 무늬가 방별 중경에서 잘려 나옴
- [ ] 근경이 적 탄환·보스 공격 예고를 **가리지 않음** (탄막 지점 캡처로 확인)
- [ ] 다른 31방은 화면 변화 0 (방별 파일이 없으니 예전 방식)
- [ ] `shake_scale = 0%`에서 3층 모두 흔들림 0
- [ ] `bash tests/run_headless_verify.sh` 100% · WebGL 콘솔 에러 0 · `season1_ko.json` 무수정

## 6. 완료 보고
- 단계별 커밋 해시 · 바뀐 파일 · 위 체크리스트.
- **직접 검증 / 미검증** 구분 (예: 헤드리스=검증 / Web 실기 3층 손맛·Steam Deck=미검증).
- godot-forge `godot_screenshot`으로 **엔딩 패널 1장 + `z01_01` 카메라 3위치 3장**을 아티팩트 갤러리로 사용자에게 보여 주기 (저장소 커밋 금지).
