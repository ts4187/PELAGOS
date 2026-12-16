# [블렌더 A단계 업그레이드] 주인공(`pilgrim.blend`) & 라이벌 코랄리아(`coralia.blend`) 고퀄리티 리마스터 지시서

> [!WARNING]
> **폐기 (2026-12-16 디렉터 결정 "도트시절은 전부 삭제야 2d잉크.셀로 전부 새로 짤거야 일관성이 중요해").** 이 문서는 도트(픽셀) 시절 기준입니다. 새 작업에 쓰지 마세요.
> 현행 기준: `기획/7-6 도트 시절 전량 삭제 및 2D 잉크셀 전면 재제작/기획서.md` §4 D-5(일관성 기준). 남은 도트 파일은 같은 폴더 `교체 원장.md`로 추적합니다.

- **담당 파트:** 블렌더 파트 *(로컬 macOS 맥북 / Windows PC Blender + `blender-mcp`, 100% 무료 워크플로우)*
- **상태:** **진행 가능 (최우선 — 펠라기아 A단계 파일럿 통과 후 수평 전개 1호!)**
- **선행 조건:** `git pull && git lfs pull` (`boss_pelagia.blend`의 `PELAGOS_DeepSea_Toon` 마스터 셰이더 그룹 존재 확인)
- **수정 허용 경로:**
  - `art_src/blend/pilgrim.blend`, `assets/sprites/player_gothic/cloak_wet_robe.png`, `assets/sprites/player_gothic/weapons_sheet.png`, `assets/sprites/player_gothic/pilgrim_pivot.json`
  - `art_src/blend/coralia.blend`, `assets/sprites/enemies_gothic/rival_coralia_sheet.png`, `assets/sprites/enemies_gothic/coralia_pivot.json`
  - `PROGRESS.md`
- **수정 금지 경로:** `scenes/`, `scripts/`, `project.godot`, `기획/`, `게임 검수/`, `data/story/season1_ko.json`
- **기준 레퍼런스:** `art_src/blend/boss_pelagia.blend` (`38,556 tris` + `PELAGOS_DeepSea_Toon` 마스터 셰이더), `1순위_주인공_및_무기5종_블렌더_지시서.md`, `2순위_라이벌_코랄리아_블렌더_지시서.md`

---

## 0. 업그레이드 기준 시안 & 펠라기아 벤치마크 (필수 참조)

![주인공 및 코랄리아 A단계 업그레이드 블루프린트](./시안/07_phaseA_hero_coralia_upgrade_spec.png)
![주인공 64x64 피벗 및 행렬 규격](./시안/01_pilgrim_weapons_blender_spec.png)

---

## 1. 업그레이드 목표 (왜 1~2순위를 A단계로 다시 끌어올리는가?)

방금 완료된 **펠라기아 A단계 파일럿(`ccb7d4d`)**이 100% 무료 블렌더만으로 **`38,556 tris` + `PELAGOS_DeepSea_Toon` 4단 셀/AO/`#54E8D0` 림라이트(`21/28색`)**를 달성하며 압도적인 퀄리티 도약을 증명했습니다.  
이제 게임 내내 화면 중앙에 서 있는 **주인공(`pilgrim.blend`)**과 **라이벌(`coralia.blend`)**의 기존 1차 원시 도형·평면 음영을 **펠라기아급 입체 조형·주름·발광 림라이트**로 업그레이드합니다.

- **절대 유지 (회귀 금지):**
  - 주인공: `64×64` 프레임 (`cloak_wet_robe.png` `384×640` 6×10 / `weapons_sheet.png` `256×320` 4×5), **왼손 등불 0%**, `Hand_R` 오른손 정합(`x=35..38, y=38..41`), 공격 4프레임(`Atk 0..3`) 팔-무기 동기화
  - 코랄리아: `80×80` 프레임 (`rival_coralia_sheet.png` `320×480` 4×6), 주인공(`49px`) 대비 약 30% 큰 날렵한 체급(`~64px`), 행 간 변화율 `≥ 10%`
- **공통 셰이더 이식:**
  - `art_src/blend/boss_pelagia.blend`에 이미 구축된 **`PELAGOS_DeepSea_Toon` 노드 그룹 + 3점 심해 조명 리그(`Key_Skylight` + `Rim_Biolume #54E8D0` + `AO dist=0.35`)**를 두 파일에 그대로 `Append`하여 전 게임 화풍을 100% 통일합니다!

---

## 2. Part 1 — 주인공 & 유물 무기 5종 업그레이드 (`art_src/blend/pilgrim.blend`)

### 2-1. 유기적 고밀도 메쉬 업그레이드 (`≥ 5,000 tris`, 원시 원기둥·구 금지!)
1. **고래뼈 곡선 가면 (`Head`):**
   - 단순 구 형태 탈피 → **곡선형 고래뼈 광대·턱 윤곽 + 이마 미세 능선 + 깊은 AO 눈구멍 음영 + 정수리 유려한 쌍곡선 뿔/지느러미 장식** (`#D8ECF0` / `#BACFD6` / `#8EA3AD` 3단 음영 + `#F4FCFD` 상단 하이라이트)
2. **산호 스카프 (`Scarf`):**
   - 단순 목 링 탈피 → **목에 두 겹 감긴 입체 주름 스카프 + 등 뒤로 길게 물결치는 2갈래 천 자락** (`Subdivision + Wave/Displace`, 달리기/점프/대시 시 역동적으로 휘날림, `#5E1D24` → `#A83238` → `#E05C4E` 3단 셀 음영)
3. **심해 순례 로브 (`Body`):**
   - 단순 원뿔 탈피 → **펠라기아처럼 세로 천 주름(Pleats)과 불규칙하게 찢어진 해초형 밑단(Tattered Hem)이 살아 있는 입체 망토 + 어깨 케이프 레이어** (`#0B121E` AO 주름 틈 → `#101B29` → `#163644` → `#1D3347` + 가장자리 은은한 `#54E8D0` 해수 림라이트!)
4. **오른손 유물 무기 5종 (`Weapon` 컬렉션 — `Hand_R` 부착 유지):**
   - 단순 납작 판/원기둥 탈피 → 베벨링된 입체 도신, 황동 세공 가드, 시안 공명 룬 하이라이트 강화:
     - `row 0` **작살 세검 · 조류의 바늘:** 각진 백은 세신 + 황동 곡선 가드 + 끝 역갈고리
     - `row 1` **산호 쌍단검 · 잔파의 이빨:** 유기적 산호 자루 + 비대칭 곡선 진주날 + 엣지 `#8CE2DA` 광택
     - `row 2` **선박 닻 대검 · 침몰선의 무게:** 두꺼운 강철 도신 + 입체 황동 닻 십자가드 + 묵직한 갈고리 끝
     - `row 3` **수압 도끼 · 갑각 가르기:** 단철 자루 + 초승달 이중 베벨 날 + 열수구 홈 `#54E8D0` 포인트
     - `row 4` **심해종 망치 · 오르카노스의 종:** 입체 해저 종 실루엣 + 황동 테두리 + 고래 공명 문양 `#54E8D0` 발광

### 2-2. 출력 & 목표 지표 (Part 1)
- `assets/sprites/player_gothic/cloak_wet_robe.png` (`384×640`, 6×10, `64×64`/셀) — **`16~24 / 24색`**(기존 평면 11색 → 풍부한 4단 음영+림라이트!), `semi=0`, `iso ≤ 14%`, `outline_dark ≥ 95%`, `run` 인접 변화율 `≥ 15%`
- `assets/sprites/player_gothic/weapons_sheet.png` (`256×320`, 4×5, `64×64`/셀) — **`14~24 / 24색`**, `semi=0`, `iso ≤ 14%`, `outline_dark ≥ 95%`, `Hand_R` 정합 100%

---

## 3. Part 2 — 라이벌 「코랄리아」 업그레이드 (`art_src/blend/coralia.blend`)

### 3-1. 유기적 고밀도 메쉬 업그레이드 (`≥ 6,000 tris` — **얇은 막대기 팔다리 완전 해결!**)
1. **하체 실루엣 & 팔다리 볼륨 대폭 보강 (최우선 수정!):**
   - 기존 v1의 얇은 2px 흰 막대기 팔다리를 완전히 교체합니다.
   - **호넷(Hornet) 스타일의 넓게 퍼지는 짙은 청록·상아 지느러미 튜닉(주름 스커트)**을 허리~무릎 아래로 자연스럽게 추가하고, 팔다리도 매끈하게 테이퍼링된 입체 조형 + 발목/손목 산호 밴드로 무게감 확보!
2. **적산호 뿔 2개 (`Body`):**
   - 단순 직선 막대 탈피 → **펠라기아의 산호 가시관처럼 `Curve/Skin`으로 유기적으로 분기하는 입체 적산호 뿔 2개** (`#5E1D24` → `#A83238` → `#E05C4E`)
3. **청록 지느러미 망토 (`Body`):**
   - 반투명해 보이는 다중 겹 주름 지느러미 망토(`Subdivision + Wave`) + 바깥 가장자리 **선명한 `#54E8D0` 발광 림라이트** + 안쪽 깊은 AO 그림자 (`#0B1C26` → `#1B646C` → `#3E7E8A` → `#54E8D0`)
4. **진주 바늘 창 (`Weapon` — `Hand_R` 부착):**
   - 매끈한 나선 조각 자루 + 날 밑부분에 **발광 진주 구체 칼라(`#F4FCFD` + `#54E8D0`)** + 길고 날카로운 백은 창날

### 3-2. 출력 & 목표 지표 (Part 2)
- `assets/sprites/enemies_gothic/rival_coralia_sheet.png` (`320×480`, 4×6, `80×80`/셀) — **`18~24 / 24색`**, `semi=0`, `iso ≤ 14%`, `outline_dark ≥ 95%`, 행 간 변화율 `≥ 15%`
- `assets/sprites/enemies_gothic/coralia_pivot.json` 갱신 (상대 경로만 기록)

---

## 4. 검증 & 마감 루틴

```bash
# 1. 주인공·무기·코랄리아 3종 집중 P0 검증
.venv/bin/python tools/p0_pixel_gate.py check \
  assets/sprites/player_gothic/cloak_wet_robe.png \
  assets/sprites/player_gothic/weapons_sheet.png \
  assets/sprites/enemies_gothic/rival_coralia_sheet.png \
  --check-outline

# 2. 전체 저장소 CI 동일 P0 검증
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
- [ ] `pilgrim.blend` (`≥ 5,000 tris`) & `coralia.blend` (`≥ 6,000 tris`) 모두 `PELAGOS_DeepSea_Toon` 셰이더 이식 완료
- [ ] 주인공: `16~24/24색`, 주름·찢어진 로브 밑단·입체 스카프·5종 무기 오른손 정합 100%, 등불 0%
- [ ] 코랄리아: `18~24/24색`, 얇은 막대기 팔다리 제거(호넷형 지느러미 튜닉 + 유기적 분기 적산호 뿔), 행 간 변화율 `≥ 15%`
- [ ] 전체 P0 게이트 `0 FAIL` 확인 + `PROGRESS.md` 갱신
- [ ] `git add . && git commit -m "art(blender): Phase A upgrade pilgrim.blend & coralia.blend with PELAGOS_DeepSea_Toon & organic sculpt" && git push` 완료
