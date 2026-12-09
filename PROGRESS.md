# PROGRESS.md — PELAGOS (펠라고스) 에셋 제작 & Win↔Mac 인수인계 보드

> **사용 방법:** Windows ↔ macOS 간 PC를 옮겨 작업하거나 새 AI 채팅을 시작할 때 **`AGENTS.md`와 이 문서를 가장 먼저 확인**합니다. 작업을 마칠 때는 아래 **「PC 이동 인수인계 메모」**와 제작 체크리스트를 갱신한 뒤 커밋·푸시해 주세요.

---

## 0. PC 이동 인수인계 메모 (Latest Handoff)

| 항목 | 내용 |
| --- | --- |
| **최근 갱신 일시** | 2026-12-09 |
| **작업 PC / OS** | macOS (Apple Silicon · Blender 5.3.0 + `blender-mcp`) |
| **현재 브랜치** | `main` |
| **완료된 작업** | - **Phase 5-3 키아트 B단계 1순위 배치 완료 (`pilgrim.blend`, `coralia.blend`):**<br/>&nbsp;&nbsp;• **주인공 (`cloak_wet_robe.png` + `pilgrim_pivot.json`):** 2등신 둥근 고래뼈 가면 + 청록 발광 눈 + 풍성한 붉은 스카프 + 찢긴 심해 로브 + 가죽 벨트 (**등불 0% 유지**, `21/24`색, `semi=0`, `iso=9.1%`, `outline=99.7%`, `weapons_sheet.png` 무수정)<br/>&nbsp;&nbsp;• **코랄리아 (`rival_coralia_sheet.png` + `coralia_pivot.json`):** 분기 적산호 사슴뿔 + 날카로운 청록 눈 + 넓은 청록 발광 지느러미 망토 + 은빛 진주 창 (`24/24`색, `semi=0`, `iso=15.7%`, `outline=100.0%`)<br/>- **긴급 CI 복구:** `art_src/.gdignore` 빈 파일 생성 (Godot 4 Web CI `.blend` 스캔 멈춤 해소)<br/>- **주인공 · 코랄리아 · 보스 6/6 전원 A단계 완성 (`PELAGOS_DeepSea_Toon` 통일)**<br/>- **4순위-A 심해 일반 적 5/5 A단계 리메이크 완성 (`d7bb10f`):** `enemies_{pilgrim,wave_knight,clock_fencer,lantern_priest,pulse_choir}.blend` + `assets/sprites/enemies_gothic/` 5종 시트(`≤ 24색`, `iso ≤ 12.1%`, `min_row_diff ≥ 75.1%`) & `*_pivot.json`<br/>- **4순위-B 핵심 NPC 4/4 A단계 완성 (`PELAGOS_DeepSea_Toon` · 발밑 중앙 `Ground_Center` 피벗):** `art_src/blend/npc_cast.blend` (`26,860 tris`, 4개 컬렉션 분리)<br/>&nbsp;&nbsp;• **오르페:** `npc_orphe_sheet.png` (`256×64`, 64×64×4 Idle, **`22/24`색**, `iso=5.9%`, `outline=100.0%`) + `npc_orphe_pivot.json`<br/>&nbsp;&nbsp;• **브론:** `npc_bron_sheet.png` (`576×80`, 96×80×6 열수 모루 망치질 루프, **`24/24`색**, `iso=4.1%`, `outline=100.0%`) + `npc_bron_pivot.json`<br/>&nbsp;&nbsp;• **카일:** `npc_kyle_sheet.png` (`256×128`, 64×64×4×2 Idle+Sit, **`17/24`색**, `iso=5.7%`, `outline=99.9%`, `min_row_diff=93.9%`) + `npc_kyle_pivot.json`<br/>&nbsp;&nbsp;• **마리나:** `npc_marina_sheet.png` (`256×64`, 64×64×4 Idle, **`22/24`색**, `iso=6.3%`, `outline=100.0%`) + `npc_marina_pivot.json`<br/>- CI 전체 P0 게이트 **`71 PNG PASS, FAIL 0`** 통과 |
| **진행 중 작업** | - **Phase 5-3 키아트 B단계 2~3순위 배치:** 공식 보스 4인(`boss_pelagia`, `boss_aurel`, `boss_nerea`, `boss_orkanos`) 및 NPC 2인(`npc_orphe`, `npc_marina`) 리모델링 진행 중 |
| **다음 PC에서 바로 이어할 일** | 1. `git pull && git lfs pull`로 심해 일반 적 5종 + 핵심 NPC 4인(`npc_cast.blend`, `assets/sprites/npcs_gothic/`) 전체 동기화<br/>2. 개발/검수 파트: 신규 심해 적 5종 실기 확인 및 NPC 4인(`npc_{orphe,bron,kyle,marina}_sheet.png`) 항구/단조소/쉼터 씬 배치<br/>3. 블렌더 파트: 확장 보스 6체 백로그 또는 Phase 5-4 B단계 리터칭 지시서 발행 시 착수 |
| **주의사항 / 블로커** | - **강제 푸시(`--force`) 금지** (`AGENTS.md` 규칙 준수)<br/>- 절대 경로 및 `.mcp_local.json`, `art_src/raw_renders/`, `.venv/` 커밋 금지 |

### 인수인계 로그 (최신순)
- **2026-12-09 (macOS #8 · Phase A Priority 4-B Core NPCs 4/4):** `art_src/blend/npc_cast.blend` (`26,860 tris`, 4개 컬렉션) 제작 + `assets/sprites/npcs_gothic/npc_{orphe,bron,kyle,marina}_sheet.png` (`≤ 24색`, `semi=0`, `iso ≤ 6.3%`, `outline ≥ 99.9%`) 및 `*_pivot.json`(`Ground_Center` 포함) 완료 (`71 PNG PASS`, `FAIL 0`).
- **2026-12-09 (macOS #7 · Phase A Priority 4-A Deep-Sea Enemies 5/5):** `enemies_pilgrim.blend`, `enemies_wave_knight.blend`, `enemies_clock_fencer.blend`, `enemies_lantern_priest.blend`, `enemies_pulse_choir.blend` 제작 + `assets/sprites/enemies_gothic/` 5종 시트(`≤ 24색`, `semi=0`, `iso ≤ 12.1%`, `min_row_diff ≥ 75.1%`) 및 `*_pivot.json`(`Ground_Center` 포함) 완료 (`67 PNG PASS`, `FAIL 0`).
- **2026-12-07 (macOS #6 · Phase A Bosses #4~#6 & 6/6 Complete):** `boss_aurel.blend`(`20,772 tris`), `boss_nerea.blend`(`22,272 tris`), `boss_orkanos.blend`(`40,160 tris`) 제작 + `boss_aurel_sheet.png`(`22/28`색), `boss_nerea_sheet.png`(`22/28`색), `boss_orkanos_sheet.png`(`19/28`색) 및 `*_pivot.json` 출력 완료 — **공식 보스 6인 A단계 100% 완성** (`54 PNG PASS`, `FAIL 0`).
- **2026-12-07 (macOS #5 · Phase A Boss #1 Nautilarch):** `art_src/blend/boss_nautilarch.blend` (`53,884 tris`, `PELAGOS_DeepSea_Toon`) 제작 + `wave_boss.png`(`256×256`, `21/28`색) 정식 교체 및 `boss_nautilarch_sheet.png`(`1024×1024`, `21/28`색) · `boss_nautilarch_pivot.json` 완료 (`51 PNG PASS`, `FAIL 0`).
- **2026-12-07 (macOS #4 · Phase A Hero & Coralia):** `pilgrim.blend`(`18,916 tris`) & `coralia.blend`(`17,816 tris`)에 `PELAGOS_DeepSea_Toon` + 3점 심해 조명 이식 및 고밀도 유기적 업그레이드(고래뼈 곡선 가면·주름 스카프·베벨 무기 5종 / 호넷형 지느러미 튜닉·분기 적산호 뿔·나선 진주 창) 완료 (`50 PNG PASS`, `FAIL 0`).
- **2026-12-07 (macOS #3 · Phase A Pilot):** `art_src/.gdignore` 생성 + `art_src/blend/boss_pelagia.blend` (`38,556 tris`, `PELAGOS_DeepSea_Toon` 셰이더 그룹) + `boss_pelagia_sheet.png` (`21/28`색, `50 PNG PASS`) + `boss_pelagia_pivot.json` 완료.
- **2026-12-07 (macOS #2):** 블렌더 2순위(`art_src/blend/coralia.blend`, `rival_coralia_sheet.png`, `coralia_pivot.json`) 제작 및 P0 게이트(`49 PNG PASS`)·행 간 변화율(`≥ 89.69%`) 검증 완료.
- **2026-12-07 (macOS #1):** 블렌더 1순위(`art_src/blend/pilgrim.blend`, `cloak_wet_robe.png`, `weapons_sheet.png`, `pilgrim_pivot.json`) 제작 및 P0 게이트(`49 PNG PASS`)·합성 정합 검증 완료.
- **2026-12-06 (Windows):** 클론 및 파이프라인 점검, `AGENTS.md` 보강, `PROGRESS.md` 생성, 로컬 P0 게이트 검증 완료.

---

## 1. 주인공 (고래뼈 가면의 순례자) — 64×64 본체 & 심해 유물 무기 5종

> **규격:** `≤ 24색` · 반투명 알파 `0%` · `1px` 잉크 외곽선(`#040608`) · 왼손 등불 삭제(2레이어 초슬림 실루엣) · `Body`/`Weapon` 컬렉션 분리 + `Hand_R` `pivot.json` 추출

### 1-1. 주인공 본체 (`64×64`)
- [x] 5-1b 2D 시트 프로토타입 제작 (`assets/sprites/player_gothic/cloak_*.png`)
- [x] Blender 3D 모델링 (`art_src/blend/pilgrim.blend` · `A단계 업그레이드` — `18,916 tris`, `PELAGOS_DeepSea_Toon`, 고래뼈 곡선 가면 + 2겹 주름 산호 스카프 + 주름 심해 로브)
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
| **1** | **수문의 나선거수, 노틸라크** *(Nautilarch)* | `① 깨진 유리 돔` | 첫 관문 · **조류 대시** | [ ] | [x] (`wave_boss.png` 정식 교체 + `boss_nautilarch_sheet.png`) | [x] (`boss_nautilarch.blend` · A단계) | [x] *(P0 본체 교체 완료 · 멀티프레임 확장 가능)* |
| **2** | **산호 뿔의 파수꾼, 코랄리아** *(Coralia)* | `④ 진주 해초 온실` | 라이벌 1:1 *(1·2차전)* | [x] | [x] (`rival_coralia_sheet.png`) | [x] (`coralia.blend` · A단계 업그레이드) | [ ] *(P0 시트·피벗 완료, 인게임 대기)* |
| **3** | **자장가의 베일, 펠라기아** *(Pelagia)* | `⑤ 안개 해파리 협곡` | ✦ 제1 봉인 · **해파리 활공** | [x] (`boss_03_pelagia.jpg`) | [x] (`boss_pelagia_sheet.png`) | [x] (`boss_pelagia.blend` · A단계 파일럿) | [ ] *(P0 시트·피벗 완료, 인게임 대기)* |
| **4** | **폭우의 유리 대주교, 아우렐** *(Aurel)* | `⑧ 수몰된 대성당` | ✦ 제2 봉인 · **② 찬가** | [x] (`08_boss_04_aurel_final.jpg`) | [x] (`boss_aurel_sheet.png`) | [x] (`boss_aurel.blend` · A단계) | [ ] *(P0 시트·피벗 완료, 인게임 대기)* |
| **5** | **묘지의 등대지기, 네레아** *(Nerea)* | `⑨ 거대 고래 뼈 묘지` | ✦ 제3 봉인 · **고래 음파** | [x] (`09_boss_05_nerea_final.jpg`) | [x] (`boss_nerea_sheet.png`) | [x] (`boss_nerea.blend` · A단계) | [ ] *(P0 시트·피벗 완료, 인게임 대기)* |
| **6** | **묶인 심연의 노래, 오르카노스** *(Orkanos)* | `★ 고래의 심장 성소` | ★ 최종 보스 · **3페이즈** | [x] (`10_boss_06_orkanos_final.jpg`) | [x] (`boss_orkanos_sheet.png`) | [x] (`boss_orkanos.blend` · A단계) | [ ] *(P0 시트·피벗 완료, 인게임 대기)* |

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

### 3-1. 일반 적 & 핵심 NPC (`assets/sprites/enemies_gothic/`, `assets/sprites/npcs_gothic/`, `≤ 24색`)
- [x] 5-1 프로토타입 적 5종 시트 (`pilgrim_sheet.png`, `lantern_priest_sheet.png`, `wave_knight_sheet.png`, `clock_fencer_sheet.png`, `pulse_choir_sheet.png`)
- [x] 심해 13구역 일반 적 5종 Blender 3D→2D A단계 리메이크 & P0 검증 (`enemies_{pilgrim,wave_knight,clock_fencer,lantern_priest,pulse_choir}.blend` + `*_pivot.json`, `67 PNG PASS`)
- [x] 핵심 NPC 4인 Blender 3D→2D A단계 제작 & P0 검증 (`npc_cast.blend` → `npc_{orphe,bron,kyle,marina}_sheet.png` + `*_pivot.json`, `71 PNG PASS`)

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
