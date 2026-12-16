# [블렌더 A단계 퀄리티 업그레이드 파일럿] ✦ 제1 봉인 「자장가의 베일, 펠라기아」 제작 지시서

> [!WARNING]
> **폐기 (2026-12-16 디렉터 결정 "도트시절은 전부 삭제야 2d잉크.셀로 전부 새로 짤거야 일관성이 중요해").** 이 문서는 도트(픽셀) 시절 기준입니다. 새 작업에 쓰지 마세요.
> 현행 기준: `기획/7-6 도트 시절 전량 삭제 및 2D 잉크셀 전면 재제작/기획서.md` §4 D-5(일관성 기준). 남은 도트 파일은 같은 폴더 `교체 원장.md`로 추적합니다.

- **담당 파트:** 블렌더 파트 *(로컬 macOS 맥북 / Windows PC Blender + `blender-mcp`)*
- **상태:** **진행 가능 (A단계 퀄리티 파일럿 최우선!)**
- **선행 조건:** `git pull && git lfs pull`
- **수정 허용 경로:** `art_src/.gdignore` *(신규 필수!)*, `art_src/blend/boss_pelagia.blend`, `assets/sprites/bosses_gothic/boss_pelagia_sheet.png`, `assets/sprites/bosses_gothic/boss_pelagia_pivot.json`, `PROGRESS.md`
- **수정 금지 경로:** `scenes/`, `scripts/`, `project.godot`, `기획/`, `게임 검수/`, `data/story/season1_ko.json`
- **참조 문서:** `README_PELAGOS_PIPELINE.md`, `기획/블렌더 3D→2D 제작 지시서/3순위_공식_보스_5인_블렌더_지시서.md`, `기획/서사 및 세계관/PELAGOS 스토리/02_캐릭터별 스토리/보스 6인 및 심해 유물 무기 5종 서사.md`

---

## 0. 기준 시안 & A단계 목표 밀도 (필수 참조)

![A단계 펠라기아 셰이더 및 목표 192x224 픽셀 밀도 블루프린트](./시안/06_phaseA_pelagia_shader_spec.png)
![펠라기아 확정 컨셉 시안 원본](./시안/03_boss_pelagia_concept.jpg)

---

## 1. 이번 파일럿의 핵심 목적 (기존 1~2순위와의 결정적 차이)

기존 `pilgrim.blend`(192KB)와 `coralia.blend`(161KB)는 파이프라인 연동·피벗 정합은 훌륭했으나, **단순 원기둥·구 조합 + 평면 11~17색 단색 음영**이라 장난감·막대기 인상이 강했습니다.  
이번 **A단계 파일럿(펠라기아)**에서는 아래 3가지를 도입해 **상용 인디 명작(《데드 셀》/《블라스퍼머스》)급 3D→2D 픽셀 밀도**를 달성하고, 이후 주인공·코랄리아·나머지 보스 5인 전체의 마스터 표준으로 삼습니다.

1. **원시 도형 조립 금지 → 고디테일 유기적 메쉬 (`≥ 5,000 tris`):** Image-to-3D(`.glb`) 또는 고해상도 서브디비전·주름·곡선 스컬프팅으로 면사포 주름·찢어진 로브·산호 가지를 실제 조각처럼 조형
2. **재사용 마스터 셰이더 `PELAGOS_DeepSea_Toon` 구축:** **3~4단 Constant 셀 음영 + Ambient Occlusion(주름 암부) + Layer Weight 발광 청록 림라이트(`#54E8D0`) + 가슴 구체 포인트 라이트** 조합으로 **18~28색의 풍부한 입체 명암** 구현
3. **긴급 CI 복구 포함:** `art_src/.gdignore` 빈 파일 생성으로 Godot 4 Web 배포 CI 멈춤 현상 즉시 해소!

---

## 2. STEP 0 — 긴급 CI 복구 (가장 먼저 실행!)

현재 `art_src/blend/*.blend` 파일 때문에 GitHub Actions `Build & Deploy Godot 4 Web`의 `godot --headless --import` 단계가 멈춰 있습니다.  
작업 시작 직후 아래 빈 파일 1개를 반드시 생성하세요:

```bash
touch art_src/.gdignore
```
*(Godot 4는 `.gdignore`가 있는 폴더를 리소스 스캔에서 완전히 건너뜁니다. 로컬 Godot 에디터 속도도 빨라집니다.)*

---

## 3. STEP 1 — 100% 무료(0원) 고디테일 3D 메쉬 확보 (유료 툴 절대 금지!)

> **비용 원칙:** Tripo3D·Meshy·Hyper3D Rodin 유료 크레딧 등 **결제가 필요한 툴은 사용하지 않습니다.** 아래 **100% 무료·오픈소스 경로**만 사용합니다.  
> **금지 규칙:** 단순 `Cylinder` / `UV Sphere` / `Cone` 몇 개만 이어 붙이는 로우폴리 원시 조형은 이번 파일럿에서 **불합격** 처리합니다. 반드시 옷 주름·해파리 갓 주름·나뭇가지형 산호·물결치는 촉수가 입체적으로 드러나는 **유기적 메쉬(`≥ 5,000 tris`)**로 제작하세요.

### 경로 1 (최우선 · 100% 무료 · MIT 상업 이용 가능): Microsoft `TRELLIS.2` Hugging Face Space
- 공식 무료 웹 데모: `https://huggingface.co/spaces/microsoft/TRELLIS.2` *(회원가입/결제 불필요, MIT 라이선스)*
- **사용법 (1분 컷):**
  1. `기획/블렌더 3D→2D 제작 지시서/시안/03_boss_pelagia_concept.jpg` 업로드
  2. **`Generate GLB`** 클릭 → 완료 후 **`Download GLB`**
  3. 내려받은 파일을 `art_src/raw_renders/pelagia_raw.glb`에 저장
  4. Blender에서 `bpy.ops.import_scene.gltf(filepath="art_src/raw_renders/pelagia_raw.glb")`로 임포트 후 `PELAGOS_DeepSea_Toon` 셰이더·리깅 적용!

### 경로 2 (100% 무료 백업 — TRELLIS.2 대기열이 길 때): Tencent `Hunyuan3D-2.1` Hugging Face Space
- 공식 무료 웹 데모: `https://huggingface.co/spaces/tencent/Hunyuan3D-2.1` *(또는 `tencent/Hunyuan3D-2`)*
- 동일하게 `03_boss_pelagia_concept.jpg` 업로드 → `.glb` 무료 다운로드 → `art_src/raw_renders/pelagia_raw.glb`로 임포트.
- *(※ 블렌더 채팅은 시작 시 `art_src/raw_renders/pelagia_raw.glb`가 이미 있는지 먼저 확인하고, 없으면 사용자에게 위 무료 Hugging Face 링크에서 1분간 `.glb`를 받아 넣어줄지, 아니면 바로 경로 3의 100% 오프라인 Blender 고밀도 모델링으로 진행할지 짧게 확인하세요!)*

### 경로 3 (100% 무료 · 완전 오프라인 Blender 고밀도 프로시저럴·스컬프팅 조형)
- 외부 웹 없이 Blender 내부에서 0원으로 제작할 경우, 단순 원시 도형 대신 반드시 아래 기법을 조합합니다:
  - **해파리 면사포(`Veil_Coral`):** 고분할(`Subdivision 3+`) 벨 돔에 방사형 주름(`Wave`/`Displace` + `Solidify`) + 양어깨로 흘러내리는 **주름진 베일 커튼 메쉬** + `Skin` / `Curve(Bevel)` 분기형 **붉은 침묵의 산호 가지 2다발**(비대칭 우측 돌파)
  - **진주 반가면 & 손(`Body`):** 매끈한 곡선 얼굴 조형 + 이마 진주 보석 + 두 손바닥이 가슴 앞 구체를 감싸는 형태(호러 해골 0건!)
  - **찢어진 심해 로브 & 하부 촉수(`Body`):** 주름진 긴 소매 + 불규칙하게 찢어진 밑단(`Displace`/컷아웃) + 하부로 길게 물결치는 **리본형 발광 해파리 촉수 10~14가닥**(`Curve` + `Taper` + `Wave`)
  - **공전 탄막 고리(`Orb_Rings`):** 가슴 앞 발광 구체 + 허리를 감싸는 **기울어진 이중 공전 궤도 링 + 순백 코어 탄환 구체 12~16개** *(3D 회전 애니메이션 전용 별도 컬렉션)*

---

## 4. STEP 2 — 재사용 마스터 셰이더 `PELAGOS_DeepSea_Toon` & 3점 심해 조명

> **핵심:** 이 노드 그룹(`PELAGOS_DeepSea_Toon`)을 `boss_pelagia.blend`에 깔끔하게 만들어 두면, 추후 `pilgrim.blend`, `coralia.blend`, 나머지 보스 4체에도 그대로 Append해 전 게임의 화풍을 통일할 수 있습니다!

### 4-1. 셰이더 노드 레시피 (EEVEE Next 기준 — `View Transform = Standard`, `Look = None`)
1. **3~4단 하드 셀 음영:**
   - `Diffuse BSDF` → `Shader to RGB` → **`ColorRamp` (Interpolation: `CONSTANT`)**
   - 부위별 팔레트 매핑 (`art_src/palettes/pelagos_master.gpl` 엄수):
     - **해파리 면사포 & 발광 촉수:** `#2B5A68` (암부) → `#5BA4AD` (중간) → `#BFE8EC` (명부) → `#F4FCFD` (상단 하이라이트)
     - **진주 반가면:** `#8EA3AD` → `#BACFD6` → `#D8ECF0` → `#F4FCFD`
     - **심해 찢어진 로브:** `#040608` (주름 틈) → `#0B1C26` (암부) → `#163644` (중간) → `#1E3E48` (외곽 하이라이트)
     - **붉은 침묵의 산호 가시관:** `#5E1D24` → `#A83238` → `#E05C4E`
     - **가슴 자장가 구체 & 탄막 코어:** `Emission` 순백 `#F4FCFD` (강도 `2.5`) + 외곽 림 `#54E8D0` (강도 `1.6`)
2. **주름·틈새 깊은 암부 (`Ambient Occlusion`):**
   - `Ambient Occlusion` 노드(`Samples = 8`, `Distance = 0.35`) 출력값을 `ColorRamp(Constant, 0.45)`로 걸러 로브 주름·베일 안쪽·눈구멍·산호 뿌리에 `#0B121E`/`#040608` 깊은 그림자 강조!
3. **발광 청록 림라이트 (`Layer Weight`):**
   - `Layer Weight (Facing)` → `ColorRamp(Constant, 0.72~0.80)` → 로브·베일·촉수 가장자리에 **`#54E8D0` 발광 림라이트**(`Mix Shader` + `Emission`) 1~2px 두께로 엣지 조각!
4. **3점 심해 조명 리그 (`Camera_Lights` 컬렉션):**
   - `Key_Skylight`: 상단 우측 전방 `45°` 방향성 조명 (`#BFE8EC`, 상단 갓·어깨 하이라이트 형성)
   - `Rim_Biolume`: 후방 좌측 강렬한 역광 (`#54E8D0`, 실루엣 분리)
   - `Core_Orb_Light`: 가슴 구체 위치 `POINT` 라이트 (`#54E8D0`, 반가면 아래쪽과 손가락을 밑에서 신비롭게 비춤 — 위 기준 시안의 핵심 포인트!)

---

## 5. STEP 3 — 애니메이션 & 스프라이트 시트 규격

- **출력 파일:** `assets/sprites/bosses_gothic/boss_pelagia_sheet.png`
- **전체 크기:** **`768 × 896`** (`4열 × 4행`, 셀 당 **`192 × 224`**)
- **컬렉션 분리:** `Body`, `Veil_Coral`, `Orb_Rings` *(본체+베일+고리 통합 합성본을 메인 시트로 패킹하고, `boss_pelagia_pivot.json`에 가슴 구체(`Orb_Core`)·머리(`Head`) 좌표 기록)*

| 행 (`row`) | 액션명 | 프레임 수 (`col 0..3`) | 모션 연출 핵심 (행 간 변화율 `≥ 15%`) |
| :---: | --- | :---: | --- |
| `0` | `idle_float` (부유 대기) | 4프레임 | 상하 완만한 부유 + 해파리 갓 숨쉬듯 팽창/수축 + 하부 촉수 파동 + 공전 고리 90°씩 등속 회전 |
| `1` | `telegraph` (공격 예고) | 4프레임 | 두 손이 가슴 구체를 조이며 구체 확대·발광 강화 + 붉은 산호 끝이 경고성으로 붉게 점멸 + 공전 고리 수축 |
| `2` | `lullaby_barrage` (탄막 전개) | 4프레임 | 두 팔과 면사포를 양옆으로 우아하게 활짝 펼침 + 공전 고리가 넓게 확장·기울어지며 탄막 방출 |
| `3` | `phase2_coral` (2P 산호 폭주) | 4프레임 | 붉은 침묵의 산호 가지가 더 크고 날카롭게 치솟고, 면사포와 촉수가 격렬히 휘날리는 절정 포즈 |

---

## 6. STEP 4 — P0 후처리 · 검증 · 마감 루틴

```bash
# 1. Blender 정투영 렌더 (Filter Size=0.01, Standard View, 192x224)
blender --background art_src/blend/boss_pelagia.blend \
  --python tools/export_pelagos_sprite.py -- \
  --output art_src/raw_renders/boss_pelagia \
  --collections ALL \
  --bones Orb_Core,Head \
  --resolution 192x224 \
  --frame-start 1 --frame-end 16

# 2. P0 후처리 (보스 규격: <=28색, 이진 알파, 1px #040608 외곽선)
# (※ 내부 색 계조를 살리기 위해 --dither none 기본, 해파리 갓 그라데이션 필요 시 --dither bayer4 --dither-strength 12 비교 선택)
.venv/bin/python tools/p0_pixel_gate.py process \
  --input art_src/raw_renders/boss_pelagia \
  --output art_src/raw_renders/boss_pelagia_p0 \
  --palette art_src/palettes/pelagos_master.gpl \
  --category boss \
  --outline

# 3. 768x896 (4x4) 시트 패킹 후 CI 동일 P0 게이트 검증
.venv/bin/python tools/p0_pixel_gate.py check \
  assets/sprites/bosses_gothic/boss_pelagia_sheet.png \
  --check-outline
```

---

## 7. 합격 기준 (DoD)

- [ ] `art_src/.gdignore` 빈 파일 생성 완료 *(Godot CI Web 배포 멈춤 해소)*
- [ ] `art_src/blend/boss_pelagia.blend` 저장 완료 (`≥ 5,000 tris` 유기적 메쉬, `PELAGOS_DeepSea_Toon` 재사용 노드 그룹 포함, 원시 도형 조립 금지)
- [ ] `assets/sprites/bosses_gothic/boss_pelagia_sheet.png` (`768×896`, 4×4, `192×224`/셀) 완성
- [ ] `p0_pixel_gate.py check --check-outline` 통과: **`18~28 / 28색`**(풍부한 다단 명암 필수!), **`semi=0`**, **`iso ≤ 18%`**, **`outline_dark ≥ 90%`**, 호러 해골 `0건`
- [ ] 기준 시안(`06_phaseA_pelagia_shader_spec.png` Panel 2)과 나란히 비교해 **실루엣·면사포 주름·가슴 구체 상향 조명·적산호 가시관** 밀도 일치 확인
- [ ] `PROGRESS.md` 보스 #3 (`펠라기아`) 체크 및 「PC 이동 인수인계 메모」 갱신
- [ ] `git add . && git commit -m "art(blender): Phase A high-detail pilot boss_pelagia.blend + Toon/Rim shader + art_src/.gdignore" && git push` 완료
