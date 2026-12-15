# PROGRESS.md — PELAGOS (펠라고스) 에셋 제작 & Win↔Mac 인수인계 보드

> **사용 방법:** Windows ↔ macOS 간 PC를 옮겨 작업하거나 새 AI 채팅을 시작할 때 **`AGENTS.md`와 이 문서를 가장 먼저 확인**합니다. 작업을 마칠 때는 아래 **「PC 이동 인수인계 메모」**와 제작 체크리스트를 갱신한 뒤 커밋·푸시해 주세요.

---

## 0. PC 이동 인수인계 메모 (Latest Handoff)

| 항목 | 내용 |
| --- | --- |
| **최근 갱신 일시** | 2026-12-15 |
| **작업 PC / OS** | macOS (Apple Silicon · Antigravity + Claude 9개 파트 병렬 운영) |
| **현재 브랜치** | `main` / `ts4187/plan-story` *(기준 커밋: `898f9ad` — 7번 인계서 1차 + 1-B `7-2/7-3/7-4` + `main` 선행 3건 반영)* |
| **완료된 작업** | - **Phase 7-1 Day 1~3b & 1차 주간 체크포인트 완료 (2026-12-14):** 2D 잉크·셀(`1280×720`, `zoom=1.0`, `Linear`) 1주차 버티컬 슬라이스(타이틀·0m 항구·-150m 균열된 유리 회랑·카일/코넬/노틸라크 4f) · 14개 스위트 `755 PASS` · 6컷 Before/After 비교 갤러리 · Google Drive 동기화<br/>- **9개 파트 체제 개편 & 표준 템플릿 현행화 (`7c775e9`, `422f9e5`):** `1-B. 메인 기획`·`8. PPT·발표자료` 독립 워크트리 신설 및 `0. 총괄용 발송 카드`·핫픽스 패스트트랙 도입<br/>- **7번 스킬·전투기획 1차 인계 (`7771785` → `0a11770`):** 공명 조율(패링)·무기 5종·주문 3종·이펙트 28종과 노틸라크·코랄리아 1차·펠라기아 전투 설계 확정, 콘티 시안 6장<br/>- **1-B 메인 기획 지시서 3묶음 확정 (`483a9a5`):** `7-2 개정`(z04 350m 온실 + z05 420m 협곡 분리·구역 고유 프롭 9종), `7-3`(보스 3인 전투·공명 조율 5종), `7-4`(등장인물 7인 외형 교체 3종), 구역별 오브젝트 사전(`z04` 4종 승인)<br/>- **`7-3 main` 공용 보호 영역 선행 3건 반영 (`898f9ad`, 디렉터 승인):** `weapon_data.gd` 무기 5종 수치·`CHARGE_TIME`, `game_state.gd` `show_attack_range` 저장·신호, `AGENTS.md` §4-2 가독성 문구·§5 파일명 정합화 |
| **진행 중 작업** | - **1차 병렬 발송 가동 (2026-12-15):**<br/>&nbsp;&nbsp;• `4. 아트·에셋`: **7-4 1단계(수정 추천서 Q1~Q11)** → 디렉터 판정 → **7-2 온실·협곡 2D 잉크 배경·프롭**<br/>&nbsp;&nbsp;• `3. 월드·맵·UI`: **7-2 A단계**(에셋 무관 씬·수심·쌍단검 제단)<br/>&nbsp;&nbsp;• `6. 스토리·서사`: **7-2 수심 정정(`z04 350m · z05 420m`) + 7-3 보스 3인 대사 확정본**<br/>&nbsp;&nbsp;• `2. 전투·코어`: **7-3 A·B단계**(보스 공통 예고·공명 조율 패링)<br/>&nbsp;&nbsp;• `5. 검수·QA`: `tests/verify_phase4_1_6_gothic_pixel.gd` `dagger.damage=10.0` 핫픽스 패스트트랙 |
| **다음 PC에서 바로 이어할 일** | 1. `git pull && git lfs pull`로 최신 `main` 동기화<br/>2. `4. 아트·에셋` 7-4 1단계 수정 추천서 디렉터 판정 → 7-4 2단계 정면 라인업 & 7-2 아트 순차 진행 *(모든 아트 프리뷰는 디렉터 직접 승인 필수)*<br/>3. 1차 병렬 작업 완료본 `main` 병합 → 7-2 B단계 · 7-3 C·D단계 → 실기 캡처 6컷 비교 갤러리 보고 |
| **주의사항 / 블로커** | - **강제 푸시(`--force`) 금지** (`AGENTS.md` 규칙 준수)<br/>- **공용 보호 영역(`AGENTS.md`, `scripts/core/`, `project.godot` 등)**은 파트 워크트리 수정 금지 → 반드시 `main`에서 사용자 사전 승인 후 수정<br/>- `data/story/season1_ko.json` 영구 무수정, 절대 경로 및 `.mcp_local.json`, `art_src/raw_renders/`, `.venv/` 커밋 금지 |

### 인수인계 로그 (최신순)
- **2026-12-15 (macOS #12 · 9개 파트 체제 개편 · 7번 인계서 1차 · 1-B 7-2/7-3/7-4 확정 · `main` 선행 3건 반영):**
  - 9개 파트 체제(`1-B. 메인 기획`·`8. PPT·발표자료` 신설, `7c775e9`) 및 `0. 총괄용 발송 카드` 표준 템플릿(`422f9e5`) 병합.
  - 7번 스킬·전투기획 1차 인계서(`7771785` → `0a11770`)와 1-B `7-2 개정 · 7-3 · 7-4` 지시서(`483a9a5`) `main` 병합 완료.
  - 디렉터 승인 하에 `main` 공용 보호 영역 3건(`weapon_data.gd`, `game_state.gd`, `AGENTS.md`, `898f9ad`) 반영 및 `origin/main` 푸시, 1차 병렬 발송 가동.
- **2026-12-13 (macOS #11 · Phase 7-1 2D 잉크·셀 전면 전환 기획 & 주간 체크포인트 로드맵 확정 + 3단계 완료):**
  - 3단계 + 2단계 보류(A·B) 8건 완료(`combat-core` `8bb0679` / `world-ui` `285ed60`, 전체 헤드리스 테스트 100% PASS) 및 Godot 4.7.2 실제 인게임 6컷 캡처 완료.
  - `기획/7-1 PELAGOS 2D 잉크셀 전면 전환 및 주간 개발 로드맵/` 마스터 기획서(캐릭터·맵·오브젝트·게임 디자인 4대 영역), 시각 로드맵 차트 PNG, 주간 체크포인트·하루별 로드맵(`12/17 · 12/24 · 12/31 · 1/7` 매주 목요일 체크) 발행.
- **2026-12-13 (macOS #10 · PELAGOS 2.0 스토리 전환 등록 및 6-1 지시서 발행):**
  - `ts4187/story` 커밋 `756a98e`(`기획/서사 및 세계관/PELAGOS 2.0 스토리 인계서.md`)를 공식 스토리 최상위 기준으로 채택하고 `PROGRESS.md` 섹션 5 등록.
  - `기획/5-5 .../` 기획서·지시서 5종을 2.0 카일 설정 및 진엔딩(`새벽의 첫 숨결`: 균열 1줄 → 가면을 스스로 내려놓고 생존)으로 개정.
  - `기획/6-1 PELAGOS 2.0 스토리 전환/` 마스터 기획서 + 32방 재편·소프트락 검증 흐름도 + 4개 파트 자급자족 지시서(`전투-코어`, `월드-맵-UI`, `아트-에셋`, `검수-QA`) 발행 완료.
- **2026-12-09 (macOS #9 · Phase 5-3 Master Keyart B-Stage 1~3순위 전체 완료):**
  - 1순위(`3dc7fba`): `pilgrim.blend` → `cloak_wet_robe.png`(`21/24`색, 등불 0%, 2등신 고래뼈 가면+청록 눈+붉은 스카프) & `coralia.blend` → `rival_coralia_sheet.png`(`24/24`색, 분기 적산호+청록 지느러미 망토). `weapons_sheet.png` 무수정.
  - 2~3순위: `boss_{pelagia,aurel,nerea,orkanos}.blend` → `boss_*_sheet.png`(4종 `≤ 26/28`색) & `npc_cast.blend` → `npc_{orphe,marina}_sheet.png`(`20/24`, `22/24`색). 8종 전체 P0 게이트 `PASS 8 / FAIL 0` 통과.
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

## 2. 대형 보스 6종 + 히든 1종 (2.0 메인 스토리 척추, `≤ 28색`)

> **규격:** `≤ 28색` · 반투명 알파 `0%` · `1px` 잉크 외곽선(`#040608`) · 호러 해골 `0건` · 공격 예고 `0.6~1.0초` 정수 픽셀 진동
> **2.0 전환 안내:** 32방을 **등대 항구(0m) + 5구역(-150m~-1,200m)**으로 재편하고, 대성당 배수관(`z08_02`)에 히든 보스 **제17호**를 추가합니다.

| # | 보스명 | 2.0 배치 구역 *(기존 방 ID 유지)* | 역할 / 해금 | 컨셉 시안 | 2D 프로토타입 | Blender `.blend` | P0 스프라이트 & 인게임 |
| :---: | --- | --- | --- | :---: | :---: | :---: | :---: |
| **1** | **수문의 나선거수, 노틸라크** *(Nautilarch)* | `균열된 유리 회랑` (`z01_05`, -150m) | 첫 관문 · **조류 대시** | [ ] | [x] (`wave_boss.png` 정식 교체 + `boss_nautilarch_sheet.png`) | [x] (`boss_nautilarch.blend` · A단계) | [x] *(P0 본체 교체 완료 · 멀티프레임 확장 가능)* |
| **2** | **산호 뿔의 파수꾼, 코랄리아** *(Coralia)* | `발광 안개 온실` (`z04_04`, -350m) / `심장문` (`z13_03`, -1,200m) | 끝까지 맞서는 라이벌 *(1차전: 쌍단검 / 2차전: 공명 음차, 지원 공격 삭제)* | [x] | [x] (`rival_coralia_sheet.png`) | [x] (`coralia.blend` · A단계 업그레이드) | [ ] *(P0 시트·피벗 완료, 2.0 2차전 연동 대기)* |
| **3** | **자장가의 베일, 펠라기아** *(Pelagia)* | `발광 안개 온실 최심부` (`z05_04`, -350m) | ✦ 제1 봉인(`① 자장가`) · **해파리 활공** *(카일 난입·고백)* | [x] (`boss_03_pelagia.jpg`) | [x] (`boss_pelagia_sheet.png`) | [x] (`boss_pelagia.blend` · A단계 파일럿) | [ ] *(P0 시트·피벗 완료, 2.0 카일 이벤트 대기)* |
| **4** | **폭우의 유리 대주교, 아우렐** *(Aurel)* | `소금비 대성당` (`z08_04`, -580m) | ✦ 제2 봉인(`② 찬가`) · **부력 도약** *(단조소 이후 대결)* | [x] (`08_boss_04_aurel_final.jpg`) | [x] (`boss_aurel_sheet.png`) | [x] (`boss_aurel.blend` · A단계) | [ ] *(P0 시트·피벗 완료, 2.0 순서·이름 교정 대기)* |
| **5** | **묘지의 등대지기, 네레아** *(Nerea)* | `고래 낙하 영묘` (`z09_04`, -850m) | ✦ 제3 봉인(`③ 만가`) · **고래 음파** + **심해종 망치** | [x] (`09_boss_05_nerea_final.jpg`) | [x] (`boss_nerea_sheet.png`) | [x] (`boss_nerea.blend` · A단계) | [ ] *(P0 시트·피벗 완료, 2.0 망치 보상 대기)* |
| **6** | **오르카노스 & 침묵의 합창** *(Orkanos)* | `침묵의 잠수 해구 · 심장 성소` (`z13_04`, -1,200m) | ★ 최종 보스 · **1·2페이즈 → 선택 → C전용 3페이즈(음차 패링)** | [x] (`10_boss_06_orkanos_final.jpg`) | [x] (`boss_orkanos_sheet.png`) | [x] (`boss_orkanos.blend` · A단계) | [ ] *(P0 시트·피벗 완료, 2.0 분기 개편 대기)* |
| **H** | **제17호** *(히든 보스 · 골각족 전우)* | `소금비 대성당 배수관` (`z08_02`, -580m) | 진실 복선 · `'심연 강타'` 경직 · **인식표 보상** | [ ] | [ ] | [ ] | [ ] *(6-1 신규 제작·구현 대기)* |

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
- [x] 핵심 NPC 4인 Blender 3D→2D A단계 제작 & P0 검증 (`npc_cast.blend` → `npc_{orphe,bron,kyle,marina}_sheet.png` + `*_pivot.json`, `71 PNG PASS`) *(※ 2.0 확정: `마리나` 삭제 → 항구 유리 서고 신규 NPC **`세레나`(바다천사·클리오네)** 교체 예정)*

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

---

## 5. PELAGOS 2.0 스토리 전환 마스터 체크리스트 (`Phase 6-1`)

> **최상위 기준 문서:** `기획/서사 및 세계관/PELAGOS 2.0 스토리 인계서.md` (`ts4187/story` 커밋 `756a98e`, 2026-12-13 사용자 확정)
> **기획·지시서 위치:** `기획/6-1 PELAGOS 2.0 스토리 전환/`
> **영구 보호 원칙:** `data/story/season1_ko.json` 영구 무수정 · 기존 방 ID(`z00_01`~`z13_04`) 및 엔딩 ID(`ending_a_lighthouse` / `ending_b_liberation` / `ending_c_dawn_song`) 유지(화면 표시명·수심·연출만 2.0으로 교체)

### 5-1. 확정된 결정 5건 + 배치 확정 1건
- [x] **주인공 외형:** 5-5 `A-2c` 벨루가 고래 가면 유지, 등불 `0%` *(PPT 9·21장 원화 미사용)*
- [x] **규모:** 기존 32방을 **등대 항구(0m) + 5구역(-150m~-1,200m)**으로 재편, 무기 5종 유지(핵심 3 + 히든 2)
- [x] **최종전 순서:** 1·2페이즈 → 심장 앞 선택 → **C 선택 시에만 3페이즈 '침묵의 합창' 시작**(공명 음차 패링)
- [x] **NPC 개편:** `마리나` 삭제 → 항구 유리 서고 **`세레나`** 배치(성당 안내는 `코넬`)
- [x] **무기 교체:** 벤치 교체 유지
- [x] **신규 보스 배치(2026-12-13 확정):** 히든 보스 `제17호` = `z08_02` 배수관 구역 / 코랄리아 최종 결전 = `z13_03` 심장문 *(기존 32방 내 통합, `room_manager.gd` 수정 0건)*

### 5-2. 기획·총괄 산출물 (`1. 기획·총괄`)
- [x] `PROGRESS.md` 스토리 2.0 전환 등록
- [x] `기획/5-5 PELAGOS 대표 캐릭터 벨루가 고래 가면 리뉴얼/` 기획서·지시서 5종 2.0 교정(카일·진엔딩 C)
- [x] `기획/6-1 PELAGOS 2.0 스토리 전환/` 마스터 기획서·흐름도·파트별 지시서 4종 발행

### 5-3. 공용 보호 영역 (`main` 워크트리 반영 완료 · 커밋 `bf7def1`)
- [x] `AGENTS.md`: `'13구역'` → 항구 + 5구역(32방), 코랄리아 `'라이벌/조력자'` → 끝까지 맞서는 라이벌, 2D 잉크·셀 화풍 및 2.0/7-1 기준 링크 반영 (`bf7def1`)
- [x] `scripts/core/game_state.gd`: 2.0 영구 진행 플래그 4종(`has_resonance_fork`, `kyle_confessed`, `coralia_final_defeated`, `subject17_defeated`) 및 `z08_subject17`/`z13_coralia_2` 보스 키 추가 (`bf7def1`)
- [x] `project.godot` & `scripts/core/pelagos_camera.gd`: 2D 잉크·셀 네이티브(`1280×720`, `Linear` 필터, `zoom=1.0`) 전환 완료 (`bf7def1`)

### 5-4. 파트별 전환 실행 체크리스트 (인계서 4-2 표 기준)
- [ ] **소프트락 0건 선행 검증 (`3. 월드·맵·UI`):** 방 재연결 전 능력 해금 순서(`조류 대시 → 해파리 활공 → 부력 도약 → 고래 음파`) BFS 도달성 확인
- [ ] **구역·수심·브론→아우렐 순서 재편 (`3. 월드·맵·UI`):** 32방→항구+5구역(`0/150/350/580/850/1,200m`), `z05_04 → z11(브론) → z08(아우렐) → z11_04 → z09` 연결
- [ ] **무기 획득 경로 재편 (`3. 월드·맵·UI` + `2. 전투·코어`):** 쌍단검=코랄리아 1차전 / 도끼=브론 직접 전달 / 망치=네레아 / 닻 대검=`z05_02` 히든 유지
- [ ] **진실 각성 위치 이동 (`3. 월드·맵·UI`):** `z09_03` 벽화 제거 → 해구 `z13_02` 거짓 벽 너머 잠수부대의 무덤(`고래 음파` 발견)
- [ ] **코랄리아 2차전·지원 삭제·공명 음차 (`2. 전투·코어` + `3. 월드·맵·UI`):** `z13_03` 심장문 최종 결전, 오르카노스전 지원 공격 삭제, 공명 음차 보상(소프트락 방지 안전장치 포함)
- [ ] **오르카노스 2페이즈→선택→C전용 3페이즈 & 엔딩 3종 (`2. 전투·코어` + `3. 월드·맵·UI`):** 엔딩 C 조건(`진실 각성 + 공명 음차`), 엔딩명 3종, 진엔딩 가면 균열→내려놓기(생존)
- [ ] **히든 보스 제17호 (`2. 전투·코어` + `3. 월드·맵·UI` + `4. 아트·에셋`):** `z08_02` 배수관, `'심연 강타'` 경직(고래 음파 강화), 인식표 보상
- [ ] **NPC 개편 & 카일 난입·복귀 (`2. 전투·코어` + `3. 월드·맵·UI` + `4. 아트·에셋`):** 마리나 삭제→항구 세레나 배치, 성당 코넬, 펠라기아전 카일 난입·고백·항구 복귀
- [ ] **이름·대사·물속 표현 교체 (`3. 월드·맵·UI` ← `6. 스토리·서사` 대사집 연동):** 아우렐·네레아 칭호, 1.0 금지어·육상 표현 0건
- [ ] **BGM 레이어 봉인 연동 (`2. 전투·코어` 호출 + `3. 월드·맵·UI` 방 로드 복원):** `AudioManager.set_bgm_layer()` 봉인 1~3 해제 연동
- [ ] **교차 검수 & 회귀 테스트 (`5. 검수·QA`):** 소프트락 0건·금지어 0건·13항목 회귀·P0 실기 캡처 완료

---

## 6. Phase 7-1 — 2D 잉크·셀 전면 전환 & 주간 체크포인트 보드 (`12/13 ~ 1/7`)

> **기준 문서:** `기획/7-1 PELAGOS 2D 잉크셀 전면 전환 및 주간 개발 로드맵/`
> **운영 규칙:** 모든 파트 작업 전·후 `/compact` 실행 · 매 단계 완료 시 실제 인게임 캡처 첨부 · 매주 목요일 6컷 Before/After 비교 체크포인트

| 주차 | 기간 | 주간 체크포인트 | 핵심 완성 목표 (2D 잉크·셀 + 2.0 통합) | 상태 |
| :---: | :---: | :---: | --- | :---: |
| **1주차 (단축)** | `12/13(일) ~ 12/17(목)` | **★ `12/17(목)`** | 엔진 2D 잉크 전환 + 주인공 + **`0m 등대 항구`** + **`-150m 균열된 유리 회랑(카일·코넬·노틸라크 4f)`** + 2D 잉크 HUD/벤치/타이틀 | `[x]` *(Day 0~3b 완료 · 1차 주간 체크포인트 6컷 비교 완료 · 노틸라크 보스전 연동/새 패턴은 7번 파트 인계 조율 중)* |
| **2주차 (7일)** | `12/18(금) ~ 12/24(목)` | **★ `12/24(목)`** | **`-350m 발광 안개 온실`** (8방) + 코랄리아 1차(쌍단검) · 펠라기아(해파리 활공·BGM1) · 카일 난입/항구 복귀 | `[ ]` |
| **3주차 (7일)** | `12/25(금) ~ 12/31(목)` | **★ `12/31(목)`** | **`-580m 열수 단조소 · 소금비 대성당`** (8방) + 브론→아우렐 순서 재편(BFS 0건) + 히든 보스 **`제17호`** + 코넬 | `[ ]` |
| **4주차 (7일)** | `1/1(금) ~ 1/7(목)` | **★ `1/7(목)`** | **`-850m 영묘` + `-1,200m 해구`** (8방) + 네레아 · 진실 각성 · 코랄리아 2차 · 오르카노스 C전용 3P · **엔딩 3종 본편 완주** | `[ ]` |

### 6-1. Phase 7-1 Day 1 완료 기록 (`2026-12-13` 실행 완료)
- [x] **`main` 공용 전환 (`bf7def1`):** `project.godot`(`Linear`, pixel snap OFF) · `pelagos_camera.gd`(`zoom=1.0`, `1280×720` 클램프) · `game_state.gd`(2.0 플래그 4종 + 보스 2종 키) · `AGENTS.md` 갱신 → `plan-story`/`art-pipeline`/`combat-core` 동기화
- [x] **`4. 아트·에셋` (`dbb29bc` · `/compact` 완료):** 2D 잉크·셀 주인공 MVP 1차 6종(`idle/run/jump_fall/attack_side/attack_vfx/hurt`, `192×192`·VFX `256×192`, `feet_y=176`, 키 `112px`) 누끼·정규화 시트 + `player_inkcel_meta.json` + 검수 프리뷰 제작·육안 `PASS` · Google Drive `MVP_1차_누끼정규화_인게임시트/` 8개 파일 업로드 검증 완료
- [x] **`2. 전투·코어` (`0d1b59d` · `/compact` 완료):** `player.gd`(`position.y=-62.0`, 발바닥 접지 오차 `0px`, Linear, 구 픽셀 레이어 숨김/폴백 유지) + `slash_effect.gd`(2D 잉크 참격 VFX 5f 연동), 전투·조작·보스·연출 테스트 실패 `0건` · 스크립트 에러 `0건`
- [x] **실제 인게임 캡처 4컷 검증:** Godot 4.7.2(`1280×720`, `ERROR 0건`) 등대 항구 대기·달리기·점프·횡공격(+청록 참격 VFX) 육안 `PASS`

### 6-2. Phase 7-1 Day 2 완료 기록 (`2026-12-14` 실행 완료 · 웹 배포 반영)
- [x] **`4. 아트·에셋` (`385e5c1` · `/compact` 완료):** `0m 등대 항구` 100% 수중 2D 잉크·셀 6종(`z00_harbor_far/mid.png` `1280×720`, `bench_deep_sea.png`, `harbor_glass_archive.png`, NPC `세레나`/`오르페` 4f `768×192`, 프리뷰 시트) 쿼터 에러 0건 제작·육안 `PASS` · Google Drive(`캐릭터이미지/NPC_세레나·NPC_오르페`, `배경및오브젝트/0m_등대_항구`) 동기화 완료
- [x] **`2. 전투·코어` (`7cca603` · `/compact` 완료):** `urgent_thought.gd` 예고 시간 `0.45→0.65초` 보정 + `player.gd` 2D 잉크 `fall`/`land` 프레임 분리(신규 실패 `0건`)
- [x] **`3. 월드·맵·UI` (`487f848` · `/compact` 완료):** `ch01_room_base.gd`(`zoom=1.0` 통일), `z00_01`·`z00_02` 2D 잉크 등대 항구 풀커버 조립(여백 `0px`, 오르페·심해 벤치·세레나·유리 서고 `y=585` 접지, E/↑ 대화), `pelagos_lore_ko.json`(`수심 0m · 꺼져가는 등대 항구`, 세레나 대사 추가), `settings_overlay.gd` 닫힘 트윈 레이스 버그 수정
- [x] **`5. 검수·QA` (`tests/` 2D 잉크 기준 갱신 · `/compact` 완료):** 구 픽셀 어서션(`zoom=2.0`, `Nearest`, pixel snap, 구 오르페/주인공 위치) 7개 스크립트 갱신 → `bash tests/run_headless_verify.sh` 14개 스위트 **`754 PASS / 0 FAIL / 0 SCRIPT ERROR`** 달성
- [x] **통합 `main` 실제 인게임 4컷 검증:** Godot 4.7.2(`1280×720`, `zoom=1.0`, `Linear`) 등대 항구 완성 전경 · 세레나 대화(겹침 0%) · 횡공격 참격 VFX · 우물 방 육안 `PASS`
### 6-3. Phase 7-1 Day 3 완료 기록 (`2026-12-14` 실행 완료 · 웹 배포 반영)
- [x] **`4. 아트·에셋` (`49835e1` · `/compact` 완료):** `-150m 균열된 유리 회랑` 원경/중경(`z01_corridor_far/mid.png`, `y=585` 바닥 합성), 2D 잉크 타이틀(`title_pelagos_bg.png`), 핵심 프롭 4종(`glass_tablet`, `harbor_well_frame`, `shortcut_lever`, `final_seal_door`), 2D 잉크 유리병 HUD 3종(`hud_vial_full/empty/cracked.png`), 통합 프리뷰 제작·육안 `PASS` · Google Drive 11개 파일 업로드 완료 *(③ 노틸라크 4f · ④ 카일 4f · ⑤ 코넬 4f 3종은 `HTTP 429` 쿼터 소진으로 리셋 후 Day 4 초반 이월)*
- [x] **`3. 월드·맵·UI` (`e8e2b55` · `/compact` 완료):** `z01_01~06` 유리 회랑 풀커버 + 프롭 4종/벤치 교체 + `z00_02` 우물 방 마무리(유리 비석·승강 우물 프레임) + 2D 잉크 타이틀·유리병 HUD·이중 테두리 심해 벤치 UI + `z04~z13` 24방 상단 여백 0px 임시 보정 + 전 구역 NPC `E/↑` 대화 통일 + `pelagos_lore_ko.json` `-150m` 부제 정합화
- [x] **`5. 검수·QA` (`/compact` 완료):** `tests/verify_phase5_1_pelagos.gd` 타이틀 검사 2D 잉크 기준 갱신 → `bash tests/run_headless_verify.sh` 14개 스위트 전체 **`100% PASS (FAIL 0, SCRIPT ERROR 0)`**
- [x] **통합 `main` 실제 인게임 6컷 검증:** Godot 4.7.2(`1280×720`, `zoom=1.0`, `Linear`) 타이틀·우물 방·유리 회랑 입구·최종 봉인문 허브·이중 테두리 벤치 메뉴·`z04` 여백 보정 육안 `PASS`
### 6-4. Phase 7-1 Day 3b & 1차 주간 체크포인트 완료 기록 (`2026-12-14` 실행 완료 · 웹 배포 반영)
- [x] **`main` 공용 정합화 (`c56bbef`):** `AGENTS.md` 7개 파트 표 및 2D 잉크·셀(`1280×720`, `zoom=1.0`, `Linear`) 현행 기준 정합화 + `scripts/core/`(`game_state.gd`, `chapter_theme.gd`, `weapon_data.gd`) `z01` 구역명 `"균열된 유리 회랑"` 통일
- [x] **`3. 월드·맵·UI` (`763bace`, `00e751c` · `/compact` 완료):** UI·방·HUD·로어 6개 파일 `z01` 구역명 `"균열된 유리 회랑"` 100% 통일 및 `z01` 부제 제목 중복 해소(`수심 150m · 금 간 유리 너머 심해가 비치는 수몰 회랑`)
- [x] **`4. 아트·에셋` (`3d88c44` · `/compact` 완료):** Day 3 이월 3종(`npc_kyle_idle_4f.png` `768×192`, `npc_cornel_idle_4f.png` `768×192`, `boss_nautilarch_4f.png` `1280×320` 좌측 방향) + 통합 검수 프리뷰(`7-1_day3b_boss_npc_preview.png`) 쿼터 에러 0건 제작·육안 `PASS` · Google Drive 업로드(`item-id` 발급 완료) 검증
- [x] **`5. 검수·QA` (`e14779a` · `/compact` 완료):** `verify_phase5_1_pelagos.gd`(`균열된 유리 회랑`) 및 `verify_phase5_2b_map_and_combat.gd`(2D 잉크 카일 2건) 갱신 → `bash tests/run_headless_verify.sh` 14개 스위트 전체 **`755 PASS / 0 FAIL / 0 SCRIPT ERROR`** (`data/story/season1_ko.json` 무수정)
- [x] **1차 주간 체크포인트 6컷 Before/After 비교 완료:** Godot 4.7.2(`1280×720`, `ERROR 0건`) 타이틀·등대 항구·우물 방·`z01_01` 균열된 유리 회랑 배너·`z01_02` 최종 봉인문·`z01_03` 2D 잉크 카일 실기 6컷 1:1 비교 갤러리 육안 `PASS`
- [ ] **다음 단계 (`7. 스킬·전투기획` 노틸라크 인계 조율 및 2주차 진입):**
  1. `7. 스킬·전투기획` handoff(`msg_5981678fd7dd`): 노틸라크 전투 보강이 다음 차례로 앞당겨졌으며, 기존 `boss_nautilarch_4f.png`(`3d88c44`)는 재작업 없이 유지 + 추가 예고 자세(아트) 및 새 패턴·예고 방식(전투·코어)은 7번 인계서 확정 후 착수.
  2. 디렉터 확인 대기: ① 기존 `boss_nautilarch_4f.png` 4f 시트만 먼저 `wave_boss.gd`에 연결해 1차 체크포인트에 포함할지, ② 7번 인계서 확정 후 새 패턴과 한 번에 연결할지 확정 후 `msg_5981678fd7dd` 회신.
  3. 2주차 진입 준비: `-350m 발광 안개 온실` 배경·프롭(스킬 무관 아트 선행 가능) + 후속 폴리싱 백로그(벽 타기 전용 시트, 2D 잉크 착지 물보라, 2D 잉크 근접 판정 거리 패스, 유리 회랑 가시·기억 받침대·일반 적 2D 잉크화).
