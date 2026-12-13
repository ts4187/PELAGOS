# [Phase 7-1 Day 2] 5. 검수·QA 파트 작업 지시서 — 구 픽셀 테스트 어서션 2D 잉크·셀 기준 갱신 (웹 배포 CI 100% PASS)

- **담당 파트:** `5. 검수·QA` (`ts4187/qa-review` · Antigravity)
- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story`)
- **작업 일자:** Phase 7-1 Day 2 (`12/15 화` 웹 배포 직전 필수 게이트)
- **전제 조건:** `main`에 Day 1~2 전 파트(`main: bf7def1`, `art-pipeline` Day 1·2, `combat-core` Day 1·2, `world-ui` Day 2)가 머지된 최신 코드가 `ts4187/qa-review`에 동기화되어 있습니다.

---

## 1. 이번 작업의 목표와 이유 (왜 하는가?)

GitHub Actions 웹 배포 워크플로(`.github/workflows/deploy-web.yml`)는 `tests/run_headless_verify.sh` 14개 스위트가 **100% PASS**해야만 GitHub Pages(`https://ts4187.github.io/PELAGOS/`)에 빌드·배포됩니다.
현재 엔진이 공식적으로 **2D 잉크·셀 네이티브(`1280×720`, `Camera2D.zoom = Vector2(1.0, 1.0)`, `Linear` 필터, pixel snap OFF, 2D 잉크 주인공 `position.y = -62.0`, 구 픽셀 `MirrorSprite` 숨김)**로 전환되면서, 옛날 픽셀 아트 시절에 작성된 `tests/` 스위트 7개(`4_15a`, `4_15c`, `4_16`, `4_17`, `4_18`, `5_2b`, `5_4`)에서 **구 픽셀 어서션(`zoom=2.0`, `default_texture_filter == 0`, `snap_2d == true`, 구 주인공 위치 `(0,-8)`/물그림자 표시)** 때문에 실패가 발생하고 있습니다.

따라서 `5. 검수·QA` 파트가 **`tests/` 스크립트의 구 픽셀 어서션만 2D 잉크·셀 확정 규격으로 정확히 갱신**하고, **`tests/run_headless_verify.sh` 14개 스위트 전체 100% PASS**를 달성해 로컬 커밋해야 합니다!

---

## 2. 수정 허용/금지 범위

### 수정 허용 경로 (`ts4187/qa-review` 담당 범위)
- `tests/` 하위 테스트 스크립트 (실패하는 구 픽셀 어서션 갱신)
- `게임 검수/` (필요 시 검수 리포트)

### 절대 금지!
- **본편 코드(`scripts/`, `scenes/`), 에셋(`assets/`, `art_src/`), 기획서(`기획/`), 공용 보호 영역(`project.godot`, `scripts/core/`, `AGENTS.md`, `tools/`, `.github/`), 영구 보존 원본(`data/story/season1_ko.json`) 절대 수정 금지!**
- **진짜 버그를 테스트 삭제로 숨기지 마세요!**
  - 오직 **확정된 2D 잉크·셀 전환 스펙**(아래 5가지)과 충돌하는 구 픽셀 어서션만 새 스펙으로 갱신합니다.
  - 만약 구 픽셀 기준과 무관한 **진짜 코드/씬 버그**가 발견되면, 테스트를 억지로 통과시키지 말고 즉시 실패 원인을 리포트하세요!
- **`git push` 금지**, **`git add .` 절대 금지** (수정한 `tests/*.gd` 파일만 명시적 `git add`!)

---

## 3. 확정된 2D 잉크·셀 새 테스트 기준 (구 기준 → 신 기준)

| 항목 | 구 픽셀 아트 기준 (폐기) | **확정 2D 잉크·셀 기준 (갱신 대상)** |
| --- | --- | --- |
| **텍스처 필터** | `default_texture_filter == 0` (`Nearest`) | `default_texture_filter == 1` (`Linear`) |
| **픽셀 스냅** | `snap_2d_transforms_to_pixel == true`, `snap_2d_vertices_to_pixel == true` | `false` (`2D 잉크 선화 안티앨리어싱 유지`) |
| **카메라 기본 줌** | `zoom == Vector2(2.0, 2.0)` / `BASE_CAMERA_ZOOM == Vector2(2.0, 2.0)` / `>= 1.75` | `zoom == Vector2(1.0, 1.0)` / `BASE_CAMERA_ZOOM == Vector2(1.0, 1.0)` |
| **2D 잉크 주인공 비주얼** | 구 픽셀 `AnimatedSprite2D.position == Vector2(0, -8)` & 구 `MirrorSprite.visible == true` | 2D 잉크 모드(`USE_INKCEL_VISUALS` 활성 시) `AnimatedSprite2D.position == Vector2(0, -62)` (발바닥 `feet_y=176` 접지 오차 `0px`), `AnimatedSprite2D.texture_filter == TEXTURE_FILTER_LINEAR`, `MirrorSprite.visible == false` (구 픽셀 겹침 방지) |
| **방 뷰포트 프레이밍 / 배경 커버** | `zoom = 2.0` (`640×360` 뷰포트 기준 계산) | `zoom = 1.0` (`1280×720` 뷰포트 기준 — 단, Day 3~4주차 교체 예정인 `z01~z13` 구 픽셀 배경의 임시 크기 차이는 `z00`만 1280×720 풀커버 엄격 검증하고 미전환 구역은 씬 로드/노드 존재·에러 0건 검증으로 안전 전환!) |

---

## 4. 단계별 실행 절차

1. 현재 워크트리에서 전체 헤드리스 테스트 실행해 정확한 실패 목록 확보:
   ```bash
   HOME=/tmp/pelagos_godot_home GODOT_BIN=/opt/homebrew/bin/godot bash tests/run_headless_verify.sh
   ```
2. 실패가 난 테스트 스크립트(`verify_phase4_15a`, `4_15c`, `4_16`, `4_17`, `4_18`, `5_2b`, `5_4` 등)를 하나씩 열어, 실패 원인이 위 **확정 2D 잉크·셀 스펙 변경**인지 **실제 버그**인지 분류합니다.
   - 특히 `4_15c`(컷신·부활 2건), `5_2b`(보스/봉인문 상단 여백), `4_18`/`5_4`(배경 커버 4건)는 원인을 정확히 확인한 뒤 2D 잉크 `zoom=1.0` 기준으로 올바르게 갱신하세요!
   - 단, `z00_01` 등대 항구에서 2D 잉크 배경(`z00_harbor_far.png` `1280×720`), 심해 벤치, `오르페` + `세레나` 2인 배치, `settings_overlay.gd` 빠른 ESC 재오픈 레이스 방지가 정상인지 확인하는 검증도 포함/유지하세요.
3. 전체 스위트 재실행하여 **14개 스위트 전체 `EXIT 0`, FAIL `0건`, SCRIPT ERROR `0건`**을 직접 확인합니다.
4. `data/story/season1_ko.json` diff `0줄` 확인 후, 수정한 `tests/*.gd` 파일만 명시적으로 `git add` & 로컬 커밋:
   ```bash
   git add tests/
   git commit -m "test(qa-review): Phase 7-1 2D 잉크·셀 전환(zoom=1.0, Linear, 잉크 주인공) 기준 테스트 스위트 갱신"
   ```

---

## 5. 완료 보고 필수 항목
1. 수정된 테스트 파일 목록, 변경 요약, 로컬 커밋 해시
2. `bash tests/run_headless_verify.sh` 전체 14개 스위트 통과 수치 (`PASS / FAIL 0`, 스크립트 에러 `0건`)
3. 실제 버그 의심 항목 유무 (있다면 명확히 별도 보고)
4. 직접 검증한 항목 vs 미검증 항목 구분
