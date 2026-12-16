# [7-2 PELAGOS 맵 1단계 · -350m 발광 안개 온실 4방 + -420m 안개 해파리 협곡 4방] 검수-QA 지시서

## 0. 총괄용 발송 카드
| 항목 | 내용 |
| --- | --- |
| ① 대상 파트 & 순서 | `5. 검수·QA` — `3. 월드·맵·UI` B단계 `main` 병합 후 *(테스트 파일 초안은 A단계 병합 후 먼저 작성 가능)* |
| ② 지시서 경로 | `기획/7-2 PELAGOS 맵 1단계 발광 안개 온실/검수-QA 지시서.md` |
| ③ 실기 캡처 씬 | `Z04Room01Gate` · `Z04Room04Boss`(격파 전/후) · `Z05Room01Descent` · `Z05Room02Lab` — 확인: 이음새·접지·봉인문·제단 |
| ④ 머지 주의 | `tests/run_headless_verify.sh`에 1줄 추가 (5번만 수정) · 본편 코드·에셋 수정 없음 |
| ⑤ PROGRESS 초안 | "Phase 7-2 검수: 온실 8방 G-1~G-6 판정 + `verify_phase7_2_greenhouse.gd` 추가, 헤드리스 100% PASS." |

- **담당 파트:** `5. 검수·QA` (`qa-review` · Antigravity)
- **상태:** 보류 (3번 B단계 병합 대기) · **개정 (2026-12-16): 'B-중 하드 셀·잉크' 패스 검사 추가 (G-2 · T12·T13)**
- **선행 조건:** `아트-에셋 지시서.md` → `월드-맵-UI 지시서.md` A·B단계가 모두 `main`에 병합됨
- **공통 규칙:** AGENTS.md §5~6 준수 *(Git·LFS 동기화, 강제 푸시 금지, 공용 보호 영역, 2D 잉크·셀 규격, G-1~G-6, 검증/미검증 구분)*
- **이번 작업 수정 파일:** `tests/verify_phase7_2_greenhouse.gd`(신규), `tests/run_headless_verify.sh`(1줄 추가), `게임 검수/2026-12-<일>/7-2 발광 안개 온실/결과.md` 및 캡처 PNG
- **이번 작업 특별 금지:** 기존 `tests/verify_phase5_4_level_graph_and_metrics.gd`의 BFS 기대값(32/32)은 **바꾸지 않습니다.** 실패하면 테스트가 아니라 월드 파트에 이슈로 돌려보냅니다.
- **상위 기준 문서:** [`기획서.md`](./기획서.md)

## 1. 기준 시안 (필수)
![온실 8방 연결도](./시안/01_온실_8방_연결도.png)
![온실 8방 배치 도식](./시안/02_온실_8방_배치_도식.png)
- 그림 기준: `기획/실루엣 빛의 레인/시안/7-2_온실_프리뷰.png` (아트 파트가 커밋)

## 2. 목표 및 이유
- 온실 8방이 새 잉크 그림으로 **깨짐 없이** 보이는지, 쌍단검이 **코랄리아를 이긴 뒤에만** 나오는지, 길이 막힌 곳이 **0곳**인지 확인해요.
- 이 확인을 테스트로 남겨 두면, 다음 구역 작업 때 온실이 몰래 망가져도 바로 알 수 있어요.

## 3. 검수 범위
- 기준: 3번 B단계 병합 직후 `main` 커밋
- 씬: `scenes/rooms/pelagos/Z04Room01Gate.tscn` ~ `Z05Room04Boss.tscn` 8개
- 기능: 잉크 배경·구역 고유 프롭·봉인문, 쌍단검 제단 이전, 수심 z04 350m·z05 420m, 지도 라벨, BFS

## 4. 게이트 체크리스트
- [ ] **G-1** `1280×720` · `Camera2D.zoom == Vector2(1, 1)` · `Linear` 필터 · 픽셀 스냅 OFF
- [ ] **G-2** 배경 4장·프롭 9종 누끼 할로/구멍 0%, 바닥 프롭 `y=585` 접지 오차 0px, 등불·글자·육상 소품 0% · **프롭 9종은 하드셀 패스 적용**(알파 0/255 · 둘레 균일 `#040A10` 외곽선) · **배경 4장은 미적용이 맞음** · AI 에어브러시/점토 광택 0% · 하드셀 프롭·주인공이 배경 위에서 스티커처럼 떠 보이는지 메모 (적용 범위: [7-4 기획서 §3-4](../7-4%20PELAGOS%20등장인물%207인%202.0%20외형%20및%20스프라이트%20교체/기획서.md))
- [ ] **G-4** 8방 실기 캡처를 확인합니다.
  - 배경 좌우 이음새, 상단 빈 여백, 배경 이탈 0건
  - 부유 프롭 0건 (천장 해파리 덩굴은 위쪽 끝에 붙어 있어야 함)
  - 프롭이 출구를 가린 곳 0건, 아레나 `x=320~960` 바닥 프롭 0건
- [ ] **G-5** `bash tests/run_headless_verify.sh` 100% PASS · `SCRIPT ERROR 0건` · `data/story/season1_ko.json` 무수정 (`git diff --stat`으로 확인)
- [ ] **G-6** Before(옛 픽셀 온실)와 After(2D 잉크 온실)를 비교합니다. `z04_01`·`z04_04`·`z05_01`·`z05_02` 4컷과 프리뷰 시트 대 실기 1:1 비교 1장을 만듭니다.
- (G-3 애니메이션은 이번 작업에 새 캐릭터 시트가 없으므로 해당 없음)

## 5. 신규 자동 테스트 `tests/verify_phase7_2_greenhouse.gd`
기존 `tests/verify_phase5_4_level_graph_and_metrics.gd`와 같은 형식으로 씁니다(`_check(cond, label)`, 끝에 PASS/FAIL 집계 후 종료 코드).

| # | 확인 내용 | 방법 |
| --- | --- | --- |
| T1 | `z04_02`에 `WeaponAltarDagger` **없음** | `Z04Room02Canopy.tscn` 인스턴스 → `get_node_or_null("WeaponAltarDagger") == null` |
| T2 | `z04_04`에 `WeaponAltarDagger` **있음**, `item_id == "dagger"` | `Z04Room04Boss.tscn` 인스턴스 |
| T3 | 코랄리아 **격파 전**: 제단 `visible == false` | `start_new_journey(3)` 후 방을 트리에 넣고 1프레임 대기 |
| T4 | 코랄리아 **격파 후**: 제단 `visible == true` | `GameState.mark_boss_defeated("z04_coralia_1")` 후 방을 다시 넣고 확인 |
| T5 | `z05_02`에 `WeaponAltarGreatsword` 그대로 있음 | 씬 인스턴스 |
| T6 | `pelagos_lore_ko.json`의 z04 `depth_subtitle`에 `350m`, z05에 `420m` 포함 · `210m`·`310m` 없음 · z05 `name == "안개 해파리 협곡"` | JSON 파싱 |
| T7 | 배경 4장이 있고 모두 `1280×720` | `load()` → `get_size()` |
| T8 | 프롭 9장이 있음: `gh_pearl_kelp_pillar` · `gh_red_coral_cluster` · `gh_glass_dome_rib` · `gh_arena_seal_gate` · `mc_glow_jelly_vine` · `mc_research_glass_tank` · `mc_canyon_rock_pillar` · `mc_jelly_nest_rock` · `mc_canyon_seal_gate` | `ResourceLoader.exists()` |
| T9 | z04·z05 방에서 `_is_inkcel_zone() == true` | 방 인스턴스에서 `call("_is_inkcel_zone")` |
| T10 | 지도 라벨: `z04_02` 라벨에 "쌍단검" 없음 | `map_overlay.gd` 상수 읽기 |
| T11 | **구역 고유 프롭:** z04 4방의 프롭 스프라이트 텍스처 경로에 `/mc_` 0개, z05 4방에 `/gh_` 0개 | 방 인스턴스 → `GothicProps` 아래 `Sprite2D.texture.resource_path` 전수 검사 |
| T12 | **하드셀 ① 하드 알파:** 프롭 9장 모든 픽셀 알파 0 또는 255 | `Image.load_from_file()` → 픽셀 전수 |
| T13 | **하드셀 ② 균일 외곽선:** 프롭 9장 바깥 테두리 픽셀(불투명 + 상하좌우 중 하나가 투명)의 90% 이상이 R·G·B 모두 `≤ 40` · 배경 4장은 검사하지 않음 | 같은 방법 |

- `run_headless_verify.sh` 맨 끝 테스트 줄 다음에 같은 형식으로 1줄 추가합니다.
  - `"$BIN" --headless --audio-driver Dummy --path "$ROOT_DIR" --script res://tests/verify_phase7_2_greenhouse.gd`
- 테스트 사이에 `GameState` 상태가 남지 않도록, 각 테스트 시작 전에 기존 테스트와 같이 `gs.call("start_new_journey", 3)`을 부릅니다.

## 6. 결과 기록
- `게임 검수/2026-12-<일>/7-2 발광 안개 온실/결과.md` 본문에 아래 이미지를 임베드합니다.
  - `![시안 vs 실기](./00_mockup_vs_live.png)`
  - 실기 캡처 `01_z04_01.png` ~ `05_z05_02.png`. `Z04Room04Boss`는 격파 전·후 2장입니다.
- 직접 검증 / 미검증(macOS 에디터, 게임패드, Web, Steam Deck 등)은 표를 나눠 적습니다.
- FAIL 항목은 재현 절차, 기대 동작, 실제 동작, 심각도(P0/P1/P2)로 적습니다. 담당 파트(아트=4, 월드=3)도 함께 적어 총괄에 보고합니다.

## 7. 완료 보고
- 커밋 해시, 게이트별 PASS/FAIL 표, 신규 테스트 PASS 수
- `결과.md` 이미지를 아티팩트 갤러리로 바로 보여 주기
