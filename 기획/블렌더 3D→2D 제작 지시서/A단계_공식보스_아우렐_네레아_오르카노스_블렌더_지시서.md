# [블렌더 3순위-C · A단계] 공식 보스 3인 (아우렐 · 네레아 · 오르카노스) 제작 지시서

> [!WARNING]
> **폐기 (2026-12-16 디렉터 결정 "도트시절은 전부 삭제야 2d잉크.셀로 전부 새로 짤거야 일관성이 중요해").** 이 문서는 도트(픽셀) 시절 기준입니다. 새 작업에 쓰지 마세요.
> 현행 기준: `기획/7-6 도트 시절 전량 삭제 및 2D 잉크셀 전면 재제작/기획서.md` §4 D-5(일관성 기준). 남은 도트 파일은 같은 폴더 `교체 원장.md`로 추적합니다.

- **담당 파트:** 블렌더 파트 *(로컬 macOS 맥북 / Windows PC Blender + `blender-mcp`, 100% 무료 워크플로우)*
- **상태:** **진행 가능 (3인 확정 시안 완료 — 이 3체 완성 시 공식 보스 6인 100% 전원 완료!)**
- **선행 조건:** `git pull && git lfs pull` (`boss_pelagia.blend`의 `PELAGOS_DeepSea_Toon` 마스터 셰이더 그룹 존재 확인)
- **수정 허용 경로:**
  - `art_src/blend/boss_aurel.blend`, `art_src/blend/boss_nerea.blend`, `art_src/blend/boss_orkanos.blend`
  - `assets/sprites/bosses_gothic/boss_aurel_sheet.png`, `boss_aurel_pivot.json`
  - `assets/sprites/bosses_gothic/boss_nerea_sheet.png`, `boss_nerea_pivot.json`
  - `assets/sprites/bosses_gothic/boss_orkanos_sheet.png`, `boss_orkanos_pivot.json`
  - `PROGRESS.md`
- **수정 금지 경로:** `scenes/`, `scripts/`, `project.godot`, `기획/`, `게임 검수/`, `data/story/season1_ko.json`
- **참조 문서:** `기획/서사 및 세계관/PELAGOS 스토리/02_캐릭터별 스토리/보스 6인 및 심해 유물 무기 5종 서사.md`, `A단계_고퀄리티_파일럿_펠라기아_블렌더_지시서.md`

---

## 0. 최종 확정 컨셉 시안 3종 (필수 참조)

![보스 3-C 최종 확정 라인업 요약](./시안/11_boss_3c_blender_summary.png)

| ④ 폭우의 유리 대주교, 아우렐 (✦ 제2 봉인) | ⑤ 묘지의 등대지기, 네레아 (✦ 제3 봉인) | ⑥ 최종 보스, 오르카노스 (★ 거대 고래 괴수형) |
| :---: | :---: | :---: |
| ![아우렐 최종 시안](./시안/08_boss_04_aurel_final.jpg) | ![네레아 최종 시안](./시안/09_boss_05_nerea_final.jpg) | ![오르카노스 최종 시안](./시안/10_boss_06_orkanos_final.jpg) |

---

## 1. 전 보스 공통 A단계 규격 (100% 무료 · 유료 툴 금지)

- **셰이더 이식:** `art_src/blend/boss_pelagia.blend`의 **`PELAGOS_DeepSea_Toon` 노드 그룹 + 3점 심해 조명 리그**를 3개 파일 모두에 `Append`하여 화풍 100% 통일!
- **메쉬 밀도:** 원시 도형 조립 금지 — **유기적 고밀도 메쉬 (`≥ 15,000 ~ 35,000 tris`)**
- **P0 픽셀 규격:** **`18~28 / 28색`** (`--category boss`, `art_src/palettes/pelagos_master.gpl`), **`semi=0`**, **`iso ≤ 12%`**, **`outline_dark = 100%`** (`1px #040608`), **호러 해골 `0건`**
- **발밑 중앙 기준점 (`Ground_Center` / `feet_y` 표준 — `애니메이션 특강 3p` 반영):** 모든 `.blend`는 캐릭터·보스의 하단 정중앙 바닥 접지점을 `World (0,0,0)`에 맞추고, `pivot.json`에 **`Ground_Center` 본(또는 바닥 중앙 2D 픽셀 `feet_y`)** 좌표를 함께 기록해 Godot 수면 반사(`MirrorSprite`) 및 지면 접지가 자동 정렬되게 합니다.
- **작업 순서:** **④ 아우렐 → ⑤ 네레아 → ⑥ 오르카노스** 순으로 1체씩 완료·검증·커밋하거나 한 번에 묶어 푸시해도 됩니다. *(※ 마무리 Phase 5-4에서 전 디자인 에셋의 최종 B단계 ★★★★★ 고퀄리티 리터칭을 한 번 더 거칠 예정이므로, 지금은 구조·실루엣·애니메이션·컬렉션 분리를 완벽히 잡는 데 집중합니다!)*

---

## 2. 보스 ④ — ✦ 제2 봉인 「폭우의 유리 대주교, 아우렐 (Aurel)」

- **원본 / 출력:** `art_src/blend/boss_aurel.blend` → `assets/sprites/bosses_gothic/boss_aurel_sheet.png` (`768 × 896`, `4열 × 4행`, 셀 당 **`192 × 224`**) + `boss_aurel_pivot.json` (`Hand_R`, `Bell_Core`)
- **컬렉션 분리:**
  - `Body`: 날렵한 장신 대주교 본체 + 금 간 **상아·황금 무표정 주교관 가면**(해골 금지!) + 폭우에 길게 휘날리는 **찢어진 짙은 군청·금실 대주교 로브** + 좌측 어깨의 붉은 침묵의 산호 균열
  - `Halo_Bell_Wings`: 등 뒤 **거대하고 웅장한 금 간 황동 원형 광배 + 상단에 매달린 거대 균열 대성당 종** + 양옆으로 공중 부유·회전하는 **날카로운 청록·시안 스테인드글라스 날개 파편(좌우 각 6~8조각)**
  - `Weapon_Rapier`: 오른손(`Hand_R`)에 쥔 가느다란 **발광 백은·유리 공명 지휘검**
- **4×4 애니메이션 행 구성 (행 간 변화율 `≥ 20%`):**
  - `Row 0 (Idle Float)`: 폭우 속 부유 대기, 긴 로브 자락 물결 + 등 뒤 유리 날개 파편 천천히 호흡하듯 전개/수축 + 대성당 종 미세 흔들림
  - `Row 1 (Bell Telegraph)`: 지휘검을 위로 치켜들고 등 뒤 대성당 종이 크게 울리며(좌우 스윙) 황동 광배·유리 날개 일제히 발광 예고
  - `Row 2 (Storm Slash / Lunge)`: 고속 전방 대각 베기 및 찌르기 돌진, 유리 파편 날개가 뒤로 날카롭게 젖혀짐
  - `Row 3 (Phase 2 Downpour Barrage)`: 두 팔과 로브를 활짝 펼치며 유리 파편 날개가 방사형 사격 태세로 회전 전개

---

## 3. 보스 ⑤ — ✦ 제3 봉인 「묘지의 등대지기, 네레아 (Nerea)」

- **원본 / 출력:** `art_src/blend/boss_nerea.blend` → `assets/sprites/bosses_gothic/boss_nerea_sheet.png` (`896 × 1024`, `4열 × 4행`, 셀 당 **`224 × 256`**) + `boss_nerea_pivot.json` (`Hand_Staff`, `Beacon_Core`)
- **컬렉션 분리:**
  - `Body`: 장신의 고요한 심해 장례 여사제 + 어두운 수몰 상복·펄럭이는 해초 베일 + **매끈한 곡선 상아빛 고래 턱뼈 반가면** *(호러 해골 0건!)*
  - `Rib_Lighthouse`: 등 뒤 거대한 하얀 **고래 갈비뼈들이 성당 아치(왕관)처럼 감싸는 대형 황동 심해 등대** + 하단 뿌리에 기어오르는 붉은 침묵의 산호 + 등대 탑 내부 **호박빛·창백한 시안빛 회전 탐조등 코어** (`POINT` 라이트 포함!)
  - `Weapon_Staff`: 긴 **곡선 상아 고래뼈 지팡이 + 끝에 매달린 황동/상아 장례 종**
- **4×4 애니메이션 행 구성 (행 간 변화율 `≥ 20%`):**
  - `Row 0 (Idle Vigil)`: 위엄 있게 서서 해초 베일과 상복 자락이 천천히 나부끼고, 지팡이 종이 잔잔히 흔들리며 등대 코어 맥동
  - `Row 1 (Beacon Sweep Telegraph)`: 지팡이를 높이 세워 종을 울리며 등대 탑의 불꽃이 강렬하게 타오르는 탐조등 예고
  - `Row 2 (Bone Staff Slam)`: 지팡이를 바닥으로 크게 내려찍으며 갈비뼈 아치가 전방으로 긴장·팽창하는 파동 공격
  - `Row 3 (Phase 2 Dirge Flare)`: 상복과 베일이 위로 치솟고 붉은 산호가 빛나며 등대 양옆으로 강력한 만가 공명 방출

---

## 4. 보스 ⑥ — ★ 최종 보스 「묶인 심연의 노래, 오르카노스 (Orkanos · 거대 고래 괴수형)」

> **중요:** 시안 하단의 작은 잠수부 실루엣과 배경 암석은 제외하고, **오르카노스 거대 고래 보스 본체만 투명 배경(`RGBA`)**으로 렌더합니다!

- **원본 / 출력:** `art_src/blend/boss_orkanos.blend` → `assets/sprites/bosses_gothic/boss_orkanos_sheet.png` (`1280 × 1024`, `4열 × 4행`, 셀 당 **`320 × 256`** — 초대형 화면 압도 체급!) + `boss_orkanos_pivot.json` (`Mouth_Core`, `Crown_Core`, `Fin_L`, `Fin_R`)
- **컬렉션 분리 (3페이즈 변신 대응!):**
  - `Body_Whale`: 심연에서 정면으로 다가오는 **거대 고래 본체** — 장갑처럼 주름진 심해 청록 두부, 창백한 시안빛 두 눈, **발광하는 세로 주름 턱·목구멍(공명 기관)**, 양옆으로 넓게 펼친 **거대 가슴지느러미 2개**, 뒤로 굽어진 꼬리지느러미
  - `Gold_Chains`: 이마·턱·가슴지느러미를 조여 매는 두꺼운 **황금 사슬**과 몸체에 박힌 **균열 난 시안/백은 공명 쐐기들** *(2페이즈에서 사슬 절단 표현 가능)*
  - `Coral_Crown`: 이마와 등줄기를 뚫고 왕관처럼 거대하게 솟아오른 **붉은 침묵의 산호 가지 군체(「침묵의 왕관」)** *(3페이즈 진엔딩 핵심 약점!)*
- **4×4 애니메이션 행 구성 (행 간 변화율 `≥ 20%`):**
  - `Row 0 (Phase 1 Bound Hover)`: 사슬에 묶인 채 거대 가슴지느러미가 천천히 위아래로 유영하고, 발광 목주름이 숨쉬듯 명멸
  - `Row 1 (Resonance Roar Telegraph)`: 턱·목구멍 주름이 눈부시게 팽창·발광하고 공명 쐐기들이 진동하는 거대 탄막 예고
  - `Row 2 (Phase 2 Chains Shatter / Fin Sweep)`: 황금 사슬이 팽팽히 끊어지며 거대 가슴지느러미를 전방으로 크게 휘두르고 붉은 산호 왕관이 더욱 거세게 타오름
  - `Row 3 (Phase 3 Crown of Silence Exposed)`: 이마의 붉은 침묵의 산호 왕관과 균열 코어가 극대화되어 최후의 정화 탄막을 쏟아내는 절정 포즈

---

## 5. 검증 & 마감 루틴

```bash
# 3체 개별 및 전체 P0 게이트 검증 (모두 PASS, FAIL 0 필수!)
.venv/bin/python tools/p0_pixel_gate.py check \
  assets/sprites/bosses_gothic/boss_aurel_sheet.png \
  assets/sprites/bosses_gothic/boss_nerea_sheet.png \
  assets/sprites/bosses_gothic/boss_orkanos_sheet.png \
  --check-outline

.venv/bin/python tools/p0_pixel_gate.py check \
  assets/sprites assets/backgrounds assets/props_gothic assets/tiles assets/vfx \
  --exclude "assets/sprites/player/player_sheet.png" \
  --exclude "assets/vfx/bullet_comet.png" \
  --exclude "assets/vfx/impact_spark.png" \
  --exclude "assets/vfx/ripple_ring.png" \
  --exclude "assets/vfx/slash_arc.png" \
  --exclude "assets/vfx/soft_particle.png"
```

### 합격 기준 (DoD)
- [ ] `boss_aurel.blend`, `boss_nerea.blend`, `boss_orkanos.blend` 3종 모두 `PELAGOS_DeepSea_Toon` 셰이더 이식 + 고밀도 유기적 메쉬 완료
- [ ] 3종 스프라이트 시트 모두 `p0_pixel_gate.py check --check-outline` 통과 (`18~28/28색`, `semi=0`, `iso ≤ 12%`, `outline_dark = 100%`, 호러 해골 `0건`)
- [ ] `PROGRESS.md` 보스 6인 표 #4·#5·#6 체크박스 완료 표시 (6/6 전원 완료!) 및 「PC 이동 인수인계 메모」 갱신
- [ ] `git pull && git lfs pull && git add . && git commit -m "art(blender): Phase A boss_aurel, boss_nerea, boss_orkanos (all 6 main bosses complete)" && git push` 완료
