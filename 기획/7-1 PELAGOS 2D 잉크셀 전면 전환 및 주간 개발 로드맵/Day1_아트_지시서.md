# [Phase 7-1 Day 1] 4. 아트·에셋 파트 작업 지시서 — 주인공 MVP 1차 6종 누끼·정규화·스프라이트 시트 제작

- **담당 파트:** `4. 아트·에셋` (`ts4187/art-pipeline` · Antigravity)
- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story`)
- **작업 일자:** Phase 7-1 Day 1 (`12/14 월` 스프린트)
- **전제 조건:** `main` 공용 전환 커밋(`bf7def1`, `1280×720` · `Linear` 필터 · `Camera2D.zoom=1.0`)이 `ts4187/art-pipeline`에 이미 동기화되어 있습니다.

---

## 1. 이번 작업의 목표와 이유 (왜 하는가?)

이미 육안 검수 `PASS`를 받고 Google Drive에 저장된 **2D 잉크·셀 주인공(`A-2c` 벨루가 고래 가면 순례자) MVP 1차 6종 원본 시안**은 아직 어두운 심해 남색(`#07131E` 계열) 단색 배경이 붙은 JPEG 가로 시트입니다.
이 6장을 Godot 4.7 게임 안에 바로 넣어 주인공이 2D 잉크·셀 화풍으로 걷고·점프하고·베고·피격되게 만들려면:
1. **배경만 깔끔하게 투명(알파 0)으로 제거(누끼)**하고,
2. **프레임 하나하나를 정확한 크기로 잘라 균일한 칸(`192×192` / VFX `256×192`) 안에 발바닥 기준선(`feet_y = 176`)을 맞춰 정렬**한 뒤,
3. **`assets/inkcel/player/` 폴더에 인게임 스프라이트 시트 PNG 6종 + 메타데이터 JSON + 눈으로 확인하는 검수 프리뷰 시트**를 만들어 로컬 커밋해야 합니다.

---

## 2. 열어야 할 파일 & 수정 허용/금지 범위

### 입력 원본 (읽기 전용 — 6장 모두 `1344×756` RGB JPEG)
- 폴더: `/Users/ts4187/Library/Application Support/orca/agy-sessions/b9afe46eb3f93aba52aec0f8a75b87df/brain/1b76f697-1cc5-4e74-81c5-a1ec77c73431/scratch/mvp1/`
  1. `mvp1_01_idle_1797160606493.jpg` (4프레임 · 대기)
  2. `mvp1_02_run_1797160615874.jpg` (6프레임 · 달리기)
  3. `mvp1_03_jump_fall_1797160588676.jpg` (6프레임 · 도약/하강)
  4. `mvp1_04a_attack_side_char_1797160572122.jpg` (5프레임 · 기본 횡공격 캐릭터)
  5. `mvp1_04b_attack_side_vfx_1797160574756.jpg` (5프레임 · 기본 횡공격 참격 VFX 단독)
  6. `mvp1_05_hurt_1797160592809.jpg` (4프레임 · 피격)

### 수정·생성 허용 경로 (`ts4187/art-pipeline` 워크트리 내부)
- `assets/inkcel/player/player_idle_4f.png`
- `assets/inkcel/player/player_run_6f.png`
- `assets/inkcel/player/player_jump_fall_6f.png`
- `assets/inkcel/player/player_attack_side_5f.png`
- `assets/inkcel/player/player_attack_vfx_5f.png`
- `assets/inkcel/player/player_hurt_4f.png`
- `assets/inkcel/player/player_inkcel_meta.json`
- `기획/실루엣 빛의 레인/시안/7-1_day1_player_inkcel_preview.png`

### 절대 건드리면 안 되는 파일 (금지!)
- 코드·씬(`scripts/`, `scenes/`), 공용 보호 영역(`project.godot`, `scripts/core/`, `AGENTS.md`, `tools/`, `.github/`), 영구 보존 원본(`data/story/season1_ko.json`)
- 기존 픽셀 스프라이트(`assets/sprites/player/` 등) 삭제·덮어쓰기 금지!
- **`git push` 금지** (로컬 커밋까지만 진행)
- **`git add .` 절대 금지!** (기존 Git LFS `M` 표시 오디오 파일 등이 섞이므로, 반드시 신규 생성한 위 8개 파일 경로만 정확히 지정해서 `git add`하세요!)

---

## 3. 단계별 제작 절차 (순서대로 그대로 따라 하세요)

### 단계 1. Python(Pillow) 환경 확인
- Pillow가 설치된 파이썬 실행 파일:
  `/Users/ts4187/Desktop/PELAGOS 게임 개발/.venv/bin/python3`
- *(참고: `rembg`·`numpy`는 설치되어 있지 않으므로, Pillow 순수 파이썬으로 외곽 Flood-Fill + 색상 거리 부드러운 알파(데프린지) 누끼 스크립트를 작성해 임시 경로(`/tmp/` 또는 아티팩트 `scratch/`)에서 실행하세요. 작업 스크립트는 저장소에 커밋하지 마세요!)*

### 단계 2. 6장 원본 육안 확인 및 프레임 분리
- 먼저 `read_file`로 원본 6장의 프레임 배치(특히 `jump_fall`의 포물선 높이 차, `attack_side`의 무기 돌출, `attack_vfx`의 밝은 청록·순백 발광 참격)를 확인하세요.
- 배경 제거(누끼) 핵심 규칙:
  1. **캐릭터 5종 (`idle`, `run`, `jump_fall`, `attack_side`, `hurt`):**
     - 각 이미지 네 모서리에서 배경 기준 RGB(약 `(8~11, 20~22, 29~33)`)를 샘플링합니다.
     - **반드시 이미지 외곽(테두리 4변)에서 시작하는 BFS Flood-Fill**로 배경 영역을 제거하세요. *(전역 색상 치환을 쓰면 캐릭터의 어두운 잉크 선화 `#040A10`이나 심해 로브 안쪽에 구멍이 뚫립니다!)*
     - 다리 사이나 팔 아래처럼 바깥과 단절된 작은 배경 틈(닫힌 배경 구멍)은, **배경색과 유클리드 거리 `≤ 26`이면서 바깥 잉크선과 맞닿은 작은 저채도 남색 영역**만 제한적으로 제거하세요.
     - 잉크 외곽선 바깥 1~2px의 남색 프린지(할로)는 알파 페더링 + 색상 디프린지(어두운 잉크 `#060E16` 쪽으로 수축)로 깨끗이 제거하되, 순백 벨루가 가면·청록 눈·적산호 스카프·검은 잉크선은 100% 보존하세요.
  2. **참격 VFX 단독 시트 (`attack_vfx`):**
     - 발광 참격 효과이므로, 배경 기준색 `(5, 17, 29)` 대비 밝기·채도 차이(최대 채널 차 또는 휘도 차)를 기반으로 부드러운 그라데이션 알파를 계산해 어두운 남색 배경은 완전 투명(`alpha = 0`), 청록·순백 참격 빛줄기는 선명하고 매끄럽게 유지하세요.

### 단계 3. 프레임별 크롭 · 크기 통일 · 발바닥 피벗(`Ground_Center`) 정규화
- 배경을 제거한 뒤, 가로 방향 투영(X축 불투명 픽셀 열) 또는 연결 컴포넌트 병합으로 정확히 지정된 프레임 개수(`4 / 6 / 6 / 5 / 5 / 4`)를 분리합니다. *(원본 시트 하단에 바닥 그림자나 미세 먼지가 남으면 제거해 정확한 캐릭터 바운딩 박스만 추출하세요!)*
- **캐릭터 5종 셀 규격 (절대 준수):**
  - **셀 크기:** `192 × 192` px
  - **목표 캐릭터 키(발바닥~가면 꼭대기):** 기준 동작(`idle` 평균 높이)을 **`112px`**로 고정하고, 같은 스케일 비율(`target_scale = 112.0 / idle_median_height`)을 전 동작에 기준 적용하되, 각 프레임의 머리/체격 비율이 튀지 않도록 `run`·`jump_fall`·`attack_side`·`hurt`도 개별 바운딩 박스 높이 대비 `106~124px` 범위 안에서 일관된 체격을 유지하세요 (`Image.Resampling.LANCZOS` 사용).
  - **발바닥 피벗(`feet_y`):** 모든 셀에서 캐릭터 최하단(발바닥)이 **`y = 176`** (하단 여백 `16px`)에 딱 닿도록 맞추고, 캐릭터 수평 중심을 **`x = 96`**에 배치합니다.
  - **`jump_fall` 6프레임 특별 규칙:** 원본 이미지에 점프 포물선 높이 차가 그려져 있으나, 인게임에서는 엔진 물리(`velocity.y`)가 캐릭터를 직접 띄우므로 **스프라이트 자체에는 포물선 오프셋을 넣지 마세요!** 6프레임 모두 캐릭터의 몸통 중심/발바닥 기준선이 부드럽게 이어지도록(`feet_y = 174~176` 근처) Y피벗을 정규화하세요.
  - **최종 시트 해상도:**
    - `player_idle_4f.png`: `768 × 192` (4열 × 1행)
    - `player_run_6f.png`: `1152 × 192` (6열 × 1행)
    - `player_jump_fall_6f.png`: `1152 × 192` (6열 × 1행)
    - `player_attack_side_5f.png`: `960 × 192` (5열 × 1행)
    - `player_hurt_4f.png`: `768 × 192` (4열 × 1행)
- **참격 VFX 시트 규격:**
  - **셀 크기:** `256 × 192` px, 5프레임 → `player_attack_vfx_5f.png`: `1280 × 192` (5열 × 1행)
  - 각 프레임 참격을 가로 `≤ 220px`, 세로 `≤ 156px` 비율 유지 리사이즈 후 셀 중앙(`x = 128, y = 96`) 배치.

### 단계 4. 메타데이터 JSON 저장
`assets/inkcel/player/player_inkcel_meta.json`에 아래 구조로 저장하세요 (절대 경로 기록 절대 금지!):
```json
{
  "style": "2d_ink_cel",
  "character_id": "beluga_pilgrim_a2c",
  "target_height_px": 112,
  "feet_y": 176,
  "animations": {
    "idle": { "path": "res://assets/inkcel/player/player_idle_4f.png", "frames": 4, "cell_w": 192, "cell_h": 192, "fps": 6, "loop": true },
    "run": { "path": "res://assets/inkcel/player/player_run_6f.png", "frames": 6, "cell_w": 192, "cell_h": 192, "fps": 11, "loop": true },
    "jump_fall": { "path": "res://assets/inkcel/player/player_jump_fall_6f.png", "frames": 6, "cell_w": 192, "cell_h": 192, "fps": 10, "loop": false },
    "attack_side": { "path": "res://assets/inkcel/player/player_attack_side_5f.png", "frames": 5, "cell_w": 192, "cell_h": 192, "fps": 18, "loop": false },
    "attack_vfx": { "path": "res://assets/inkcel/player/player_attack_vfx_5f.png", "frames": 5, "cell_w": 256, "cell_h": 192, "fps": 18, "loop": false },
    "hurt": { "path": "res://assets/inkcel/player/player_hurt_4f.png", "frames": 4, "cell_w": 192, "cell_h": 192, "fps": 10, "loop": false }
  }
}
```

### 단계 5. 검수 프리뷰 시트 생성 및 직접 육안 검수 (필수!)
- `기획/실루엣 빛의 레인/시안/7-1_day1_player_inkcel_preview.png`를 생성하세요.
  - 상단 절반: 어두운 심해 배경(`#0A1926`) 위에 6개 시트 전체를 세로로 나열하고, 각 행에 발바닥 기준선(`y = 176`)을 빨간 점선으로 표시.
  - 하단(또는 우측): 밝은 회색 체크무늬 배경 위에 대표 프레임 1개씩 확대 배치해 **남색 테두리 할로/배경 잔여물/구멍 뚫림 여부**를 육안 확인!
- 반드시 `read_file`로 `7-1_day1_player_inkcel_preview.png`를 직접 열어 육안 검수하고, 배경 잔여물·잘림·크기 튐·발바닥 어긋남이 보이면 즉시 파라미터를 조정해 재출력하세요.

### 단계 6. 로컬 커밋
- 아래 8개 파일만 명시적으로 `git add` 후 커밋하세요 (`git push` 금지):
  ```bash
  git add \
    assets/inkcel/player/player_idle_4f.png \
    assets/inkcel/player/player_run_6f.png \
    assets/inkcel/player/player_jump_fall_6f.png \
    assets/inkcel/player/player_attack_side_5f.png \
    assets/inkcel/player/player_attack_vfx_5f.png \
    assets/inkcel/player/player_hurt_4f.png \
    assets/inkcel/player/player_inkcel_meta.json \
    "기획/실루엣 빛의 레인/시안/7-1_day1_player_inkcel_preview.png"
  git commit -m "feat(art-pipeline): Phase 7-1 Day 1 2D 잉크·셀 주인공 MVP 1차 6종 누끼·정규화 시트 제작"
  ```

---

## 4. 완료 보고 필수 항목

작업이 끝나면 아래 4가지를 한국어로 간결하게 보고하세요:
1. 생성된 8개 파일 목록과 해상도·프레임 수 + 로컬 커밋 해시
2. 육안 검수 3줄 요약: ① 가면·비율 일관성, ② 발바닥 기준선(`feet_y=176`) 및 프레임 정렬 오차, ③ 누끼 경계(할로/구멍 뚫림 0%)
3. `2. 전투·코어`에 넘길 수 있는지 `PASS / RETRY` 판정
4. 직접 검증한 항목 vs 미검증 항목 구분
