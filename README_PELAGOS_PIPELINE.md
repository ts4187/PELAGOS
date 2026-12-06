# PELAGOS 3D→2D 픽셀아트 파이프라인 & P0 품질 게이트 가이드

이 문서는 **「PELAGOS (펠라고스)」** (Godot 4.3+, 루트 `project.godot`) 프로젝트에서 **Blender 4.x 정투영 3D→2D 렌더링, Pillow 기반 P0 픽셀아트 후처리/품질 검증, Git LFS 협업, GitHub Actions 자동 게이트**를 Windows / macOS 팀원이 동일하게 사용할 수 있도록 정리한 가이드입니다.

---

## 1. 실제 저장소 폴더 구조

```text
memory-lanes-mv/
├── project.godot                        # Godot 4.3+ 프로젝트 루트
├── .gitattributes                       # LF 줄바꿈 + Git LFS 바이너리 추적 규칙
├── .gitignore                           # .venv/, raw_renders/, *.blend1~2, .mcp_local.json 제외
├── art_src/
│   ├── palettes/
│   │   └── pelagos_master.gpl           # 32색 심해·발광 생물 공식 마스터 팔레트
│   └── raw_renders/                     # (Git 무시) Blender 원본 임시 렌더 출력
├── assets/                              # Godot 본편 인게임 에셋
│   ├── sprites/
│   │   ├── player_gothic/               # 주인공·무기 시트 (<= 24색)
│   │   ├── enemies_gothic/              # 일반 적·라이벌 시트 (<= 24색)
│   │   └── bosses_gothic/               # 보스 파츠·시트 (<= 28색)
│   ├── backgrounds/                     # 배경·타이틀 (<= 32색)
│   ├── props_gothic/                    # 심해 프롭·유리 석판 (<= 32색)
│   ├── tiles/                           # 바닥·발판·포고 가시 (<= 32색)
│   └── vfx/                             # 픽셀 베기 이펙트·고래 봉인 비전
├── tools/
│   ├── requirements.txt                 # Pillow 단일 의존성
│   ├── p0_pixel_gate.py                 # P0 후처리기(process) & 검증기(check)
│   ├── export_pelagos_sprite.py         # Blender 4.x 헤드리스 정투영 렌더 + pivot.json 추출
│   └── mcp_config.example.json          # ahujasid/mcp-for-blender 예시 설정
└── .github/workflows/
    ├── pelagos-p0-gate.yml              # PR / main push 시 P0 픽셀 게이트 자동 검증
    └── deploy-web.yml                   # 헤드리스 테스트 + Web 빌드/Pages 배포 (LFS 활성화)
```

---

## 2. PELAGOS P0 품질 게이트 규격

| 항목 | 확정 기준 |
| --- | --- |
| **네이티브 격자 & 믹셀 0%** | `320×180` 정수 픽셀 격자 (`1280×720` 기준 `Camera2D.zoom=4.0`, `stretch/mode="canvas_items"`, `stretch/aspect="keep"`, `default_texture_filter=0 (Nearest)`, `snap_2d_transforms_to_pixel=true`, `snap_2d_vertices_to_pixel=true`) |
| **반투명 알파** | `0 < alpha < 255` **0% (0건)** — 완전 투명(`0`) 또는 완전 불투명(`255`) 이진 알파만 허용 |
| **색 수 상한** | 캐릭터·적·무기 `≤ 24색`, 보스 `≤ 28색`, 배경·프롭·타일 `≤ 32색` |
| **1px 잉크 외곽선** | 캐릭터·적·무기·보스 기본 ON (`#040608`), 배경·프롭은 `--no-outline` 선택 |
| **해수 빛줄기·배경 그라데이션** | Ordered Bayer 4×4 디더링 (`--dither bayer4`) 지원 |
| **크로스 플랫폼 협업** | Git LFS 적용 + 텍스트 `eol=lf` + 머신 절대 경로 커밋 금지 |

---

## 3. 최초 1회 팀원 환경 세팅 (Windows / macOS)

### 3-1. Git LFS 설치 및 활성화
**macOS (Homebrew):**
```bash
brew install git-lfs
git lfs install
git lfs pull
```

**Windows (Winget 또는 Git for Windows 설치 후 PowerShell):**
```powershell
winget install -e --id GitHub.GitLFS
git lfs install
git lfs pull
```

### 3-2. Python 가상환경(`.venv`) 및 Pillow 설치
**macOS / Linux:**
```bash
python3 -m venv .venv
.venv/bin/pip install -r tools/requirements.txt
```

**Windows (PowerShell):**
```powershell
py -3 -m venv .venv
.\.venv\Scripts\pip.exe install -r tools/requirements.txt
```

### 3-3. Blender MCP 연동 (선택, `ahujasid/mcp-for-blender`)
1. `uv` 설치 후 `tools/mcp_config.example.json`을 참고해 로컬 설정 파일 `.mcp_local.json`을 생성합니다. (`.mcp_local.json`은 `.gitignore` 처리되어 절대 커밋되지 않습니다.)
2. Blender 4.x에서 `blender-mcp` 애드온 서버를 포트 `9876`으로 실행한 뒤 `uvx blender-mcp`로 연결합니다.

---

## 4. 3D → 2D 픽셀아트 제작 워크플로

### Step 1. Blender 4.x 헤드리스 정투영 렌더 + 피벗 추출
- 필수 규칙: `Filter Size = 0.01`, `View Transform = Standard`, 정투영 카메라(`ORTHO`), 투명 배경(`RGBA`), `Body`/`Weapon` 컬렉션 분리, `Hand_R` 등 본 피벗 추출.

**macOS / Linux:**
```bash
blender --background art_src/blend/pilgrim.blend \
  --python tools/export_pelagos_sprite.py -- \
  --output art_src/raw_renders/pilgrim \
  --collections Body,Weapon \
  --bones Hand_R \
  --resolution 64x64 \
  --frame-start 1 --frame-end 6
```

**Windows (PowerShell):**
```powershell
blender --background art_src\blend\pilgrim.blend `
  --python tools\export_pelagos_sprite.py -- `
  --output art_src\raw_renders\pilgrim `
  --collections Body,Weapon `
  --bones Hand_R `
  --resolution 64x64 `
  --frame-start 1 --frame-end 6
```

실행이 끝나면 `art_src/raw_renders/pilgrim/` 안에 레이어별 PNG 프레임(`body/`, `weapon/`)과 좌상단 픽셀 좌표 기반 `pivot.json`이 생성됩니다.

> **원스톱 실행 팁:** `--postprocess-python .venv/bin/python --postprocess-output assets/sprites/player_gothic/new_frames --category character` 옵션을 추가하면 렌더 직후 P0 후처리까지 자동으로 이어집니다.

### Step 2. P0 후처리 (`tools/p0_pixel_gate.py process`)

**캐릭터·적·무기 (이진 알파 + 마스터 팔레트 양자화 + 1px 잉크 외곽선, `≤ 24색`):**
```bash
# macOS / Linux (Windows는 .\.venv\Scripts\python.exe 사용)
.venv/bin/python tools/p0_pixel_gate.py process \
  --input art_src/raw_renders/pilgrim/body \
  --output assets/sprites/player_gothic/pilgrim_frames \
  --palette art_src/palettes/pelagos_master.gpl \
  --category character \
  --outline
```

**배경·해수 빛줄기 (Ordered Bayer 4×4 디더링 + 외곽선 OFF, `≤ 32색`):**
```bash
.venv/bin/python tools/p0_pixel_gate.py process \
  --input art_src/raw_renders/zone01_bg.png \
  --output assets/backgrounds/ch01_far.png \
  --palette art_src/palettes/pelagos_master.gpl \
  --category background \
  --dither bayer4 \
  --dither-strength 24 \
  --no-outline
```

### Step 3. 커밋 전 로컬 P0 품질 게이트 검증 (`check`)
CI(`.github/workflows/pelagos-p0-gate.yml`)와 동일한 명령어로 커밋 전에 위반이 없는지 확인합니다.

```bash
.venv/bin/python tools/p0_pixel_gate.py check \
  assets/sprites \
  assets/backgrounds \
  assets/props_gothic \
  assets/tiles \
  assets/vfx \
  --exclude "assets/sprites/player/player_sheet.png" \
  --exclude "assets/vfx/bullet_comet.png" \
  --exclude "assets/vfx/impact_spark.png" \
  --exclude "assets/vfx/ripple_ring.png" \
  --exclude "assets/vfx/slash_arc.png" \
  --exclude "assets/vfx/soft_particle.png"
```

- 특정 파일만 검사할 때:
  ```bash
  .venv/bin/python tools/p0_pixel_gate.py check assets/sprites/player_gothic/weapons_sheet.png --check-outline
  ```

---

## 5. 기존 커밋 바이너리의 Git LFS 전환 주의사항

이 저장소는 `.gitattributes` 도입 이전부터 `.png`, `.wav`, `.ttf`, `.otf` 바이너리가 일반 Git 오브젝트로 커밋되어 있습니다.

1. **강제 푸시 금지 원칙 준수 (권장 — 비파괴 전환):**
   - 과거 히스토리를 재작성(`git lfs migrate import --everything`)하면 강제 푸시(`git push --force`)와 전 팀원 재클론이 필요해 `AGENTS.md` 규칙과 충돌합니다.
   - 대신 `git lfs install`이 완료된 머신에서 **일반 커밋 1회로 현재 HEAD의 기존 파일만 LFS 포인터로 정규화**할 수 있습니다:
     ```bash
     git add --renormalize .
     git commit -m "chore(lfs): renormalize existing binary assets into Git LFS"
     git push origin main
     ```
2. **히스토리 용량까지 완전히 줄여야 하는 경우 (예외적 팀 전원 합의 시):**
   - 별도 백업 브랜치 확보 후 `git lfs migrate import --everything --include="*.blend,*.aseprite,*.ase,*.png,*.wav,*.ogg,*.ttf,*.otf"`를 실행해야 하며, 팀 전원이 저장소를 새로 클론해야 합니다.
