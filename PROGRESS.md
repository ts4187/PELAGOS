# PROGRESS.md — PELAGOS (펠라고스) 에셋 제작 & Win↔Mac 인수인계 보드

> **사용 방법:** Windows ↔ macOS 간 PC를 옮겨 작업하거나 새 AI 채팅을 시작할 때 **`AGENTS.md`와 이 문서를 가장 먼저 확인**합니다. 작업을 마칠 때는 아래 **「PC 이동 인수인계 메모」**와 제작 체크리스트를 갱신한 뒤 커밋·푸시해 주세요.

---

## 0. PC 이동 인수인계 메모 (Latest Handoff)

| 항목 | 내용 |
| --- | --- |
| **최근 갱신 일시** | 2026-12-07 |
| **작업 PC / OS** | macOS (Apple Silicon · Blender 5.3.0 + `blender-mcp`) |
| **현재 브랜치** | `main` |
| **완료된 작업** | - **블렌더 1순위 완료:** `art_src/blend/pilgrim.blend`, `cloak_wet_robe.png` (`384×640`), `weapons_sheet.png` (`256×320`), `pilgrim_pivot.json` 제작 및 P0 게이트 통과<br/>- **블렌더 2순위 완료:** `art_src/blend/coralia.blend` 제작 (상아 정령 얼굴 + 적산호 뿔 2개 + 3단 리깅 청록 지느러미 망토 `#54E8D0` 림 + `Hand_R` 진주 바늘 창)<br/>- `rival_coralia_sheet.png` (`320×480`, 4열×6행, 80×80/셀, 17/24색, 행 간 변화율 최소 `89.69%`) + `coralia_pivot.json` (상대 경로) 출력 및 P0 게이트(`49 PNG PASS, FAIL 0`) 통과 |
| **진행 중 작업** | - 기존 커밋 바이너리 Git LFS 정규화 여부 확인 (`git add --renormalize .`)<br/>- `project.godot` 뷰포트 스트레치 모드(`canvas_items` vs `viewport`) 최종 확정 대기 |
| **다음 PC에서 바로 이어할 일** | 1. `git pull && git lfs pull`로 `coralia.blend` 및 최신 P0 시트 동기화<br/>2. 블렌더 3순위 작업: `기획/블렌더 3D→2D 제작 지시서/3순위_수문보스_노틸라크_블렌더_지시서.md` 착수<br/>3. 개발/검수 파트: Godot 실기 플레이에서 주인공·코랄리아 P0 시트 정합 및 왼손 등불 미노출 검수 |
| **주의사항 / 블로커** | - **강제 푸시(`--force`) 금지** (`AGENTS.md` 규칙 준수)<br/>- 절대 경로 및 `.mcp_local.json`, `art_src/raw_renders/`, `.venv/` 커밋 금지 |

### 인수인계 로그 (최신순)
- **2026-12-07 (macOS #2):** 블렌더 2순위(`art_src/blend/coralia.blend`, `rival_coralia_sheet.png`, `coralia_pivot.json`) 제작 및 P0 게이트(`49 PNG PASS`)·행 간 변화율(`≥ 89.69%`) 검증 완료.
- **2026-12-07 (macOS #1):** 블렌더 1순위(`art_src/blend/pilgrim.blend`, `cloak_wet_robe.png`, `weapons_sheet.png`, `pilgrim_pivot.json`) 제작 및 P0 게이트(`49 PNG PASS`)·합성 정합 검증 완료.
- **2026-12-06 (Windows):** 클론 및 파이프라인 점검, `AGENTS.md` 보강, `PROGRESS.md` 생성, 로컬 P0 게이트 검증 완료.

---

## 1. 주인공 (고래뼈 가면의 순례자) — 64×64 본체 & 심해 유물 무기 5종

> **규격:** `≤ 24색` · 반투명 알파 `0%` · `1px` 잉크 외곽선(`#040608`) · 왼손 등불 삭제(2레이어 초슬림 실루엣) · `Body`/`Weapon` 컬렉션 분리 + `Hand_R` `pivot.json` 추출

### 1-1. 주인공 본체 (`64×64`)
- [x] 5-1b 2D 시트 프로토타입 제작 (`assets/sprites/player_gothic/cloak_*.png`)
- [x] Blender 3D 모델링 (`art_src/blend/pilgrim.blend` — `Body` 컬렉션, 고래뼈 곡선 가면 + 산호 스카프 + 심해 로브)
- [x] 리깅 및 `Hand_R` 피벗 본 세팅 + `pivot.json` 추출 검증
- [x] 핵심 애니메이션 렌더 & P0 후처리 (Idle / Run / Jump / Fall / Dash / Attack / Focus Heal / Hurt / Death)
- [ ] Godot 씬 연동 및 레거시 `assets/sprites/player/player_sheet.png` 완전 제거

### 1-2. 오른손 심해 유물 무기 5종 (`Weapon` 컬렉션, `≤ 24색`)
| 행 (`row`) | ID | 공식 명칭 *(연결 인물)* | 2D 프로토타입 | Blender `.blend` | P0 렌더 & 피벗 연동 | 인게임 검수 |
| :---: | --- | --- | :---: | :---: | :---: | :---: |
| `0` | `rapier` | **작살 세검 · 조류의 바늘** *(오르페)* | [x] (`weapons_sheet.png`) | [x] (`Wpn_0_Rapier`) | [x] | [ ] |
| `1` | `dagger` | **산호 쌍단검 · 잔파의 이빨** *(코랄리아)* | [x] (`weapons_sheet.png`) | [x] (`Wpn_1_Dagger`) | [x] | [ ] |
| `2` | `greatsword` | **선박 닻 대검 · 침몰선의 무게** *(아우렐)* | [x] (`weapons_sheet.png`) | [x] (`Wpn_2_Greatsword`) | [x] | [ ] |
| `3` | `axe` | **수압 도끼 · 갑각 가르기** *(브론)* | [x] (`weapons_sheet.png`) | [x] (`Wpn_3_Axe`) | [x] | [ ] |
| `4` | `hammer` | **심해종 망치 · 오르카노스의 종** *(네레아)* | [x] (`weapons_sheet.png`) | [x] (`Wpn_4_Hammer`) | [x] | [ ] |

---

## 2. 대형 보스 6종 (메인 스토리 척추, `≤ 28색`)

> **규격:** `≤ 28색` · 반투명 알파 `0%` · `1px` 잉크 외곽선(`#040608`) · 호러 해골 `0건` · 공격 예고 `0.6~1.0초` 정수 픽셀 진동

| # | 보스명 | 배치 구역 | 역할 / 해금 | 컨셉 시안 | 2D 프로토타입 | Blender `.blend` | P0 스프라이트 & 인게임 |
| :---: | --- | --- | --- | :---: | :---: | :---: | :---: |
| **1** | **수문의 나선거수, 노틸라크** *(Nautilarch)* | `① 깨진 유리 돔` | 첫 관문 · **조류 대시** | [ ] | [x] (`wave_boss.png`) | [ ] | [ ] |
| **2** | **산호 뿔의 파수꾼, 코랄리아** *(Coralia)* | `④ 진주 해초 온실` | 라이벌 1:1 *(1·2차전)* | [x] | [x] (`rival_coralia_sheet.png`) | [x] (`coralia.blend`) | [ ] *(P0 시트·피벗 완료, 인게임 대기)* |
| **3** | **자장가의 베일, 펠라기아** *(Pelagia)* | `⑤ 안개 해파리 협곡` | ✦ 제1 봉인 · **해파리 활공** | [x] (`boss_03_pelagia.jpg`) | [ ] | [ ] | [ ] |
| **4** | **폭우의 유리 대주교, 아우렐** *(Aurel)* | `⑧ 수몰된 대성당` | ✦ 제2 봉인 · **② 찬가** | [ ] | [x] (`signal_boss_body.png` 참고) | [ ] | [ ] |
| **5** | **묘지의 등대지기, 네레아** *(Nerea)* | `⑨ 거대 고래 뼈 묘지` | ✦ 제3 봉인 · **고래 음파** | [ ] *(참고 시안 2종)* | [ ] | [ ] | [ ] |
| **6** | **묶인 심연의 노래, 오르카노스** *(Orkanos)* | `★ 고래의 심장 성소` | ★ 최종 보스 · **3페이즈** | [x] (`seal_vision_whale.png`) | [ ] | [ ] | [ ] |

<details>
<summary>참고: Phase 5-2 ~ 5-3 확장 보스 6체 백로그 (13구역 확장)</summary>

- [ ] **산호 갑각 군주** (`⑦ 발광 산호 황무지`)
- [ ] **광염 수정 채굴거신** (`③ 소금 수정 봉우리`)
- [ ] **열수 수압의 파수꾼** (`⑪ 해구 끝자락 & 열수 단조소`, 부력 도약 해금)
- [ ] **꺼진 등불의 형제 (버려진 그릇)** (`⑩ 녹슨 수압 수로`, 숨겨진 보스)
- [ ] **잠긴 정원의 근위대장** (`⑥ 잠긴 여왕의 산호숲`, 숨겨진 보스)
- [ ] **황금 벌집 여왕** (`⑫ 숨겨진 황금 산호 벌집`, 숨겨진 보스)

</details>

---

## 3. 일반 적 · 배경 · 타일셋 · 프롭 (`≤ 24색` / `≤ 32색`)

### 3-1. 일반 적 (`assets/sprites/enemies_gothic/`, `≤ 24색`)
- [x] 5-1 프로토타입 적 5종 시트 (`pilgrim_sheet.png`, `lantern_priest_sheet.png`, `wave_knight_sheet.png`, `clock_fencer_sheet.png`, `pulse_choir_sheet.png`)
- [ ] 심해 13구역 신규 적종 Blender 3D→2D 리뉴얼 및 P0 검증

### 3-2. 배경 & 해수 빛줄기 (`assets/backgrounds/`, `≤ 32색`, Bayer 4×4 디더링)
- [x] `title_gothic_pool.png` (타이틀 화면)
- [x] `ch01_far.png` / `ch01_mid.png` (`① 깨진 유리 돔` 1차 배경)
- [x] `ch02_far.png` / `ch02_mid.png` (중층 프로토타입 배경)
- [x] `ch03_far.png` / `ch03_mid.png` (심층 프로토타입 배경)
- [ ] 13구역 구역별 정투영 배경 확장 (Ordered Bayer 4×4 해수 빛줄기, 채광창 밝기 `≥ 3.0%`)

### 3-3. 타일셋 & 심해 프롭 (`assets/tiles/`, `assets/props_gothic/`, `≤ 32색`)
- [x] 바닥 타일 3종 (`floor_ch01.png`, `floor_ch02.png`, `floor_ch03.png`)
- [x] 발판·포고 가시·전경 아치·기억 유물 (`platform_stone.png`, `pogo_spike.png`, `foreground_arch.png`, `memory_relic.png`)
- [x] 기본 프롭 13종 (`glass_tablet.png`, `stone_arch.png`, `candelabra.png`, `giant_gear.png` 등)
- [ ] 구버전 병원/수영장 현대 일상 프롭(`ecg_monitor.png`, `iv_stand.png`, `folded_towel.png`, `ward_curtain.png`, `starting_block.png` 등) 심해 유적 프롭으로 완전 교체

### 3-4. VFX & UI
- [x] 무기 5종 픽셀 베기 VFX (`assets/vfx/pixel_slash_*.png`) & 고래 봉인 비전 (`seal_vision_whale.png`)
- [x] 무테두리 유리병 HUD 아이콘 (`assets/ui/gothic_hud/`)
- [ ] 레거시 반투명 소프트 VFX 5종(`bullet_comet.png`, `impact_spark.png`, `ripple_ring.png`, `slash_arc.png`, `soft_particle.png`) 하드 픽셀 이펙트 교체 검토
- [ ] 부적 아이콘 (`assets/ui/charms/`) P0 팔레트·색수 정렬 검토

---

## 4. 파이프라인 & 크로스 플랫폼 인프라 체크리스트

- [x] `.gitattributes` (Git LFS 바이너리 + `eol=lf`)
- [x] `.gitignore` (`.godot/`, `.venv/`, `*.blend1~2`, `art_src/raw_renders/`, `.mcp_local.json` 등)
- [x] `art_src/palettes/pelagos_master.gpl` (32색 공식 심해 팔레트)
- [x] `tools/p0_pixel_gate.py` & `tools/requirements.txt` (`Pillow` 단일 의존성)
- [x] `tools/export_pelagos_sprite.py` (Blender 4.x 정투영 + `Body`/`Weapon` 분리 + `pivot.json`)
- [x] `tools/mcp_config.example.json` (`ahujasid/mcp-for-blender`)
- [x] `.github/workflows/pelagos-p0-gate.yml` (PR / `main` push P0 자동 검증)
- [x] `README_PELAGOS_PIPELINE.md` (실제 저장소 경로 반영 팀원 가이드)
- [x] `AGENTS.md` (PELAGOS P0 규격 + Blender 3D→2D 워크플로 + Win↔Mac 협업 규칙)
- [x] `PROGRESS.md` (제작 체크리스트 + PC 이동 인수인계 보드)
- [ ] 기존 커밋 바이너리 Git LFS 포인터 정규화 (`git add --renormalize .`)
