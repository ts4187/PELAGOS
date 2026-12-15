# [PELAGOS] 8번 `PPT·발표자료` 파트 신설안 & 탈-AI(De-AI) 플러그인·MCP 조사 보고서

- **작성 파트:** `1. 기획·총괄` (`ts4187/plan-story` · Antigravity)
- **작성 일자:** 2026-12-15
- **목적:** PELAGOS 게임 소개서·퍼블리셔 피치덱·공모전/인디게임쇼 제출용 발표자료를 **“AI가 만든 티(AI Slop) 0%”**의 상용 인디게임 스튜디오 퀄리티로 제작하기 위한 전담 파트(`8. PPT·발표자료`) 구성, 최적 에이전트·프롬프트, 그리고 필수 MCP·플러그인·로컬 검증 파이프라인 정리.

---

## 1. 신규 `8. PPT·발표자료` 파트 설계 & 에이전트 추천

### 1-1. 파트 권한 및 운영 규격
| 항목 | 확정 제안 |
| --- | --- |
| **파트 표시 이름 / 브랜치** | **`8. PPT·발표자료`** (`ts4187/pitch-deck`, `--no-parent` 독립 워크트리) |
| **담당 역할** | 게임 피치덱(퍼블리셔/심사위원용), 주간 마일스톤 발표자료, 세계관·전투·로드맵 소개서, `DESIGN_SYSTEM.md` 관리 및 `.pptx` / `.pdf` 빌드·시각 검수 |
| **수정 허용 경로** | `기획/PPT 및 발표자료/` *(전용 폴더)* |
| **읽기 전용 참조 경로** | `기획/` (스토리 2.0 인계서, 스킬·전투기획서, 7-1 로드맵), `assets/inkcel/`, `PROGRESS.md`, `게임 검수/` (실기 캡처) |
| **절대 금지 경로** | `scripts/`, `scenes/`, `assets/`, `art_src/`, `tests/`, `data/story/season1_ko.json`, 공용 보호 영역(`project.godot`, `scripts/core/`, `AGENTS.md`, `.github/`, `tools/`) |
| **운영 루틴** | 작업 시작 전·후 `/compact` 실행 · 매 덱 완성 시 슬라이드 전수 PNG 렌더링 육안 검수 + 사용자 확인용 프리뷰 갤러리 제출 |

### 1-2. 에이전트 추천 및 선정 이유

| 순위 | 추천 에이전트 / 모델 | 역할 적합도 | 선정 이유 |
| :---: | --- | :---: | --- |
| **★ 1순위 (강력 추천)** | **Claude · `Opus 5.5` (`--effort high`)** | **★★★★★** | ① 한국어 발표 카피·스토리텔링 설득력 최상 (AI 특유의 번역투·과장체 억제 능력 우수)<br />② `PptxGenJS` / `HTML→PPTX` / `python-pptx` 정밀 좌표 코드 작성 능력 최강<br />③ Anthropic 공식 `pptx` 스킬 + 워크스페이스 내장 `humanizer` 스킬 + `pdftoppm` 이미지 육안 검수 루프와 호환성 100%<br />④ `6. 스토리·서사`, `7. 스킬·전투기획`과 동일 모델 계열이라 서사·전투 의도를 손실 없이 발표 문장으로 전환 |
| **보조 협업 (필요 시)** | **Antigravity (`4. 아트·에셋`)** | 아트 공급 전용 | PPT에 새 일러스트나 심해 다이어그램 아이콘이 추가로 필요할 때만 `4. 아트·에셋`에 의뢰해 `assets/inkcel/` 2D 잉크·셀 화풍으로 통일 공급받음 *(PPT 파트가 임의로 이질적인 AI 이미지를 생성하는 것 금지!)* |

> **토큰 절약 팁:**
> - **기획 구조·카피 탈-AI 리라이팅·레이아웃 설계·최종 시각 검수**는 `Opus 5.5 (high)`로 진행하고, 단순 오타 수정이나 문구 교체만 필요할 때는 작업 전 `/compact`로 컨텍스트를 줄인 뒤 진행하면 비용을 크게 아낄 수 있습니다.

---

## 2. 왜 AI PPT는 딱 봐도 “AI 티(AI Slop)”가 나는가? — 6대 원인 분석

| # | AI 티 유형 | 전형적인 증상 (절대 금지 대상) | PELAGOS 탈-AI 해법 |
| :---: | --- | --- | --- |
| **1** | **문구 티** *(Prose Slop)* | “단순한 X가 아니라 Y입니다”, 강제 3단 나열, “혁신적인·몰입감 넘치는·차세대”, 불릿 앞 이모지 도배(`🚀✨💡`), 모든 줄 앞 `**라벨:**` | 내장 **`humanizer` 스킬** 의무 통과 + 구어체/실무 기획자 어조 + 구체적 숫자·게임 실제 기믹만 서술 |
| **2** | **레이아웃 티** *(Layout Slop)* | 10장 내내 똑같은 `[제목 + 둥근 박스 3개 나열]`, 의미 없는 장식 도형·전구 아이콘, 사방 좁은 여백 | **연속 2장 동일 레이아웃 금지** + 최소 여백 `≥ 40px` + 풀블리드 이미지/비대칭 2단/단독 임팩트 컷 교차 배치 |
| **3** | **색감·폰트 티** *(Color/Font Slop)* | 보라·파랑 네온 그라데이션, 기본 `Arial`/`맑은 고딕`, 슬라이드마다 제각각인 6~8색 | **`DESIGN_SYSTEM.md` 3색 락**(`#07131E` 심해 남색 · `#EDE8DC` 고래뼈 상아 · `#D94E4E`/`#58D8E0` 포인트) + 프로젝트 보유 **`GowunBatang` + `Pretendard` 2폰트 고정** |
| **4** | **이미지 티** *(Asset Slop)* | 슬라이드마다 톤이 다른 AI 스톡 이미지·유광 3D 아이콘 삽입 | 외부 AI 스톡 이미지 생성 **0% 금지** → 우리 게임 실제 **`assets/inkcel/` 원본 아트 + `1280×720` 실기 캡처 + Before/After 비교컷**만 사용 |
| **5** | **제목 티** *(Topic Title)* | “게임 개요”, “핵심 특징”, “보스 소개” 같은 밋밋한 목차 제목 | **Action Title 원칙:** 제목만 읽어도 결론이 보이게 작성 *(예: “300년 잠든 고래의 악몽, 32방 비선형 수중 개미굴로 풀다”)* |
| **6** | **눈감고 출력** *(Blind Export)* | `.pptx`만 코드로 뽑고 실제 화면을 안 봐서 한글 줄바꿈 깨짐·박스 넘침·글자 겹침 방치 | **LibreOffice → PDF → `pdftoppm` PNG → 멀티모달 육안 검수 루프** 의무화 (전 슬라이드 오차 0건 통과 후 납품) |

---

## 3. 탈-AI(De-AI)를 위한 플러그인 · 스킬 · MCP · 로컬 도구 조사 보고서

### 3-1. 현재 로컬 환경 실측 현황 (`2026-12-15` 직접 확인)
- **이미 설치·보유 완료 (즉시 사용 가능):**
  - **스킬:** `humanizer` (v4.0.0, `.agents/skills/humanizer/SKILL.md`), `gemini-frontend-design`, `create-game-assets`
  - **MCP:** `stitch` (UI/인포그래픽 프로토타이핑), `chrome-devtools` (브라우저 `1920×1080` 렌더링 검수)
  - **런타임 & 폰트:** `node` (`node@22`), `npx`, `uv`, `python3`, `Pretendard-SemiBold.otf`, `Pretendard-Regular.otf`, `GowunBatang-Regular.ttf`
- **현재 미설치 (추가 설치 권장):**
  - `libreoffice` (`soffice`), `poppler` (`pdftoppm`), `pptxgenjs` / `python-pptx`, Anthropic 공식 `pptx` 스킬

### 3-2. 필수 스킬 · 로컬 도구 (무료 · 오픈소스 — 1순위 권장)

| 도구 / 플러그인 | 종류 | 핵심 역할 (탈-AI 기여도) | 설치 방법 |
| --- | :---: | --- | --- |
| **`humanizer` (보유 중)** | Agent Skill | **문장 AI 티 100% 제거.** `not-X-but-Y`, 강제 3단 나열, 대시 남발, 과장 수식어, 볼드 라벨 도배를 자동 탐지·교정 | 이미 `.agents/skills/humanizer/` 설치 완료 |
| **Anthropic 공식 `pptx` 스킬** (`anthropics/skills`) | Claude Code Plugin / Skill | **프로덕션급 `.pptx` 제작 표준.** `html2pptx` / `PptxGenJS` 정밀 좌표 레이아웃 + **시각 검수 루프(LibreOffice → pdftoppm → 멀티모달 점검)** 워크플로 제공 | Claude Code: `/plugin marketplace add anthropics/skills` *(또는 `skills/pptx` 로컬 복사)* |
| **`LibreOffice` + `Poppler` (`pdftoppm`)** | 로컬 시각 QA 엔진 | 생성한 `.pptx`를 헤드리스로 PDF→슬라이드별 고해상도 PNG로 변환해 **에이전트가 직접 눈으로 겹침·한글 줄바꿈·여백을 검수**하게 만듦 *(탈-AI 시각 완성도의 핵심!)* | `brew install --cask libreoffice`<br />`brew install poppler` |
| **`PptxGenJS`** (Node 22 보유) | 네이티브 PPTX 빌더 | PowerPoint에서 글자·도형·이미지를 바로 편집할 수 있는 **순정 `.pptx`**를 픽셀/인치 정밀 좌표로 생성. HTML/CSS 설계를 그대로 네이티브 PPTX로 이식 가능 | `npm install -D pptxgenjs` *(전용 빌드 스크립트 폴더)* |
| **PELAGOS `DESIGN_SYSTEM.md`** | 프로젝트 브랜드 규칙 | 색상 3종·폰트 2종·여백·그리드·금지어·레이아웃 로테이션을 고정해 **AI가 매번 평균적 템플릿으로 회귀하는 현상 차단** | `기획/PPT 및 발표자료/DESIGN_SYSTEM.md` 신규 작성 |

### 3-3. PPT 전용 MCP 서버 비교 및 선택 가이드

| MCP 서버 | 기반 기술 | 장점 | 단점 / 제약 | PELAGOS 추천도 |
| --- | --- | --- | --- | :---: |
| **① `Figma MCP` (공식)** | Figma Auto Layout · Design Tokens | **탈-AI 최종 병기!** 사람이 1회 정교하게 잡은 Figma Slides 마스터(Auto Layout·그리드·타이포)를 MCP로 읽어 내용·이미지만 주입 → **디자이너 작업물과 구별 불가** | Figma 계정 + 마스터 슬라이드 6~8종 사전 제작 1회 필요 | **★★★★★**<br />*(대회·퍼블리셔 정식 제출 최강)* |
| **② `pptx-mcp-server`** *(FastMCP)* | `python-pptx` + `Pillow` + `LibreOffice` | 완전 로컬·오프라인 동작, 기존 `.pptx` 템플릿 마스터 유지 편집, 슬라이드→이미지 시각 QA 내장 | 복잡한 비정형 디자인은 `PptxGenJS`/`HTML→PPTX` 스크립트보다 자유도 낮음 | **★★★★☆**<br />*(로컬 `.pptx` 템플릿 재사용 시 1순위)* |
| **③ `PPT-MCP`** | Node.js `PptxGenJS` | 이미 설치된 Node 22로 즉시 실행, Python 의존성 0, 네이티브 `.pptx` 출력 | 시각 QA(`soffice`+`pdftoppm`)는 별도 연동 필요 | **★★★★☆**<br />*(가벼운 네이티브 `.pptx` 생성)* |
| **④ `Marp` CLI** (`@marp-team/marp-cli`) | Markdown + Custom CSS | CSS로 PELAGOS 다크 심해 테마·고운바탕/프리텐다드 폰트 100% 정밀 제어, Git diff 관리 최상, PDF/PPTX 모두 출력 | `.pptx` 변환 시 텍스트 세부 재편집성은 `PptxGenJS`보다 제한적 | **★★★★☆**<br />*(PDF 제출·내부 리뷰 최강)* |
| **⑤ `Slidev` 내장 MCP** | Vue + Markdown (`localhost:3030/__mcp`) | 실시간 브라우저 프리뷰 + `slidev-goto-slide` 라이브 시각 점검 + 웹 링크 공유 가능 | 오프라인 PowerPoint(`.pptx`) 수정 제출이 필요한 행사에는 부적합 | **★★★☆☆**<br />*(웹 기반 라이브 피칭용)* |
| **⑥ `Canva MCP` (공식)** | Canva Brand Kit + Template Autofill | 브랜드 킷 고정 후 비디자이너도 빠르게 문구 수정 가능 | 유료 브랜드 킷 의존, 다크 심해 잉크 감성의 미세 여백 제어 한계 | **★★★☆☆**<br />*(SNS/홍보 카드뉴스 겸용 시)* |

### 3-4. PELAGOS 최종 추천 파이프라인 (2단계 하이브리드)
1. **1단계 — 로컬 무료 즉시 가동 스택 (지금 바로 시작 가능):**
   - **에이전트:** `8. PPT·발표자료` (`Claude Opus 5.5 · high`)
   - **문체 탈-AI:** 내장 **`humanizer` 스킬** + PELAGOS `DESIGN_SYSTEM.md`
   - **제작 엔진:** **Anthropic `pptx` 스킬 (`PptxGenJS` / `html2pptx`)** + PELAGOS 보유 폰트(`GowunBatang` + `Pretendard`) + 실제 `assets/inkcel/` 아트 & 실기 캡처
   - **시각 검수:** **`LibreOffice` + `pdftoppm`**으로 전 슬라이드 PNG 변환 → 에이전트 멀티모달 육안 검수(`0px` 겹침·여백·한글 줄바꿈 확인)
2. **2단계 — 퍼블리셔·공모전 최종 제출 업그레이드 (선택):**
   - **Figma Slides**에 PELAGOS 마스터 레이아웃 6종(표지·섹션 디바이더·풀블리드 실기 컷·좌우 4:6 비교·타임라인·엔딩/연락처)을 1회 잡아 두고 **`Figma MCP`**로 연결하면, 매번 디자인 일관성 100%·AI 티 0%의 스튜디오급 발표자료를 10분 만에 생산할 수 있습니다.

---

## 4. 바로 복사해서 쓰는 `8. PPT·발표자료` 파트 초기 프롬프트

> 아래 프롬프트 블록 전체를 신규 **`8. PPT·발표자료` (`ts4187/pitch-deck`)** Claude (`Opus 5.5 · high`) 채팅 첫 메시지로 그대로 붙여넣으면 됩니다.

```text
너는 Godot 4 심해 메트로배니아 게임 「PELAGOS (펠라고스)」 프로젝트의 [8. PPT·발표자료 (pitch-deck)] 파트 전담 디자이너 겸 발표 전략가야.

작업을 시작하기 전에 아래 4개 기준 문서를 먼저 읽고 프로젝트의 현재 완성도·세계관·화풍을 정확히 파악해 줘.
1. AGENTS.md (프로젝트 전체 규칙 및 2D 잉크·셀 화풍 기준)
2. PROGRESS.md (현재 실제 개발·아트 진행 현황)
3. 기획/서사 및 세계관/PELAGOS 2.0 스토리 인계서.md (스토리 최상위 기준)
4. 기획/PPT 및 발표자료/8번_PPT파트_구성_및_탈AI_플러그인_MCP_조사보고서.md (탈-AI 디자인 기준)

[필수 작업 범위 및 보호 규칙]
- 모든 응답, 발표 문안, 주석, 커밋 메시지는 한국어로 작성할 것.
- 수정 허용 경로: 기획/PPT 및 발표자료/ (전용 폴더)
- 읽기 전용 참조: 기획/, assets/inkcel/, 게임 검수/, PROGRESS.md
- 절대 수정 금지: scripts/, scenes/, assets/, art_src/, tests/, data/story/season1_ko.json 및 공용 보호 영역(project.godot, scripts/core/, .github/, .gitattributes, .gitignore, tools/, AGENTS.md).
- 강제 푸시(--force) 절대 금지, 파일 수정·생성 전에는 먼저 슬라이드 목차(스토리라인)와 디자인 시스템을 제안하고 내 확인을 받을 것.
- 작업이 길어지거나 큰 단위가 끝나면 /compact를 실행해 컨텍스트를 깔끔히 유지할 것.

[절대 준수: "AI 느낌 0% (탈-AI)" 8대 제작 철칙]
1. 문구 탈-AI (humanizer 필수):
   - 모든 슬라이드 문안은 워크스페이스의 .agents/skills/humanizer/SKILL.md 규칙으로 자체 검수한다.
   - 금지 표현: "단순한 X가 아니라 Y입니다", "혁신적인 / 몰입감 넘치는 / 차세대 / 완벽한", 불릿 앞 이모지(🚀✨💡 등), 모든 항목 앞 "**라벨:**" 반복, 의미 없는 3단 나열 강박.
   - 모든 슬라이드 제목은 "게임 개요" 같은 목차 제목 대신 핵심 결론이 드러나는 Action Title(한 줄 메시지)로 쓴다.
2. 디자인 시스템 고정 (DESIGN_SYSTEM.md 선행 작성):
   - 색상 3원색 락: 깊은 심해 남색(#07131E ~ #0E2233), 상아빛 고래뼈(#EDE8DC), 포인트 적산호(#D94E4E) 또는 발광 옥색(#58D8E0). AI 특유의 보라/파랑 네온 그라데이션 절대 금지.
   - 폰트 2종 락: 프로젝트 보유 assets/fonts/GowunBatang-Regular.ttf(감성 헤드라인·인용) + assets/fonts/Pretendard-SemiBold.otf & Regular.otf(본문·수치).
3. 레이아웃 AI 티 금지:
   - 같은 레이아웃(특히 "둥근 카드 3개 나열")을 연속 2장 이상 절대 쓰지 말 것.
   - 슬라이드 사방 여백 최소 40px 이상 확보, 장식용 떠다니는 도형·추상 전구/로켓 아이콘 0% 금지.
   - 한 슬라이드에는 핵심 메시지 1개만 담고, 텍스트 밀도는 전체 면적의 35% 이하로 유지한다.
4. 100% 실제 게임 자산만 사용 (AI 스톡 이미지 0%):
   - 외부 AI 스톡 이미지·유광 3D 아이콘을 절대 생성/삽입하지 않는다.
   - 반드시 우리 게임의 실제 assets/inkcel/ 2D 잉크·셀 원본 아트와 1280×720 실제 인게임 캡처(Before/After 비교 포함)만 사용한다. 새 아트가 꼭 필요하면 1. 기획·총괄을 통해 4. 아트·에셋에 요청한다.
5. 거짓 지표·미구현 과장 금지:
   - PROGRESS.md와 실제 코드·에셋 기준으로 "구현 완료"와 "개발 예정(로드맵)"을 투명하게 구분 표기한다.
6. 닫힌 루프 시각 검수(Visual QA) 필수:
   - .pptx 또는 .pdf를 코드로 생성한 뒤 절대 눈감고 제출하지 않는다.
   - 반드시 LibreOffice(soffice) + pdftoppm(또는 브라우저 1920×1080 렌더)으로 모든 슬라이드를 PNG로 변환해 직접 이미지로 열어 텍스트 넘침, 한글 줄바꿈 깨짐, 겹침, 대비 부족을 0건까지 수정한 뒤 납품한다.
7. 검증/미검증 투명 보고:
   - 완료 보고 시 직접 확인한 항목(슬라이드별 PNG 육안 검수 결과, 폰트 임베딩 여부 등)과 미검증 항목(Windows PowerPoint/Keynote 실기 열람 등)을 명확히 구분해 적는다.
8. 첫 작업은 항상 "인터뷰 → 덱 설계" 순서로:
   - 바로 슬라이드를 만들지 말고, 대상 청중(퍼블리셔 / 공모전 심사위원 / 팀 내부 / 스팀 페이지용), 목표 분량, 발표 시간, 강조할 핵심 포인트를 먼저 확인한 뒤 목차·디자인 시스템부터 확정한다.

[첫 응답 지시]
지금은 어떤 파일도 만들거나 수정하지 말고, 위 기준 문서들을 읽은 뒤:
1) PELAGOS 프로젝트의 현재 상태와 PPT에 가장 강력하게 쓸 수 있는 시각 자산(아트/캡처) 요약 3줄,
2) [8. PPT·발표자료] 파트 준비 완료 여부,
3) 첫 번째로 만들 PPT의 목적·대상 청중·분량을 묻는 짧은 질문 3가지만 한국어로 답하고 내 지시를 기다려 줘.
```

---

## 5. 검증 / 미검증 구분
- **직접 검증한 항목:**
  - 현재 macOS 로컬 환경의 도구 설치 현황(`node@22`, `npx`, `uv`, `python3`, `humanizer` v4.0.0, `stitch`, `chrome-devtools` 보유 확인 / `soffice`, `libreoffice`, `pdftoppm` 미설치 확인).
  - 최신 PPT용 MCP 서버(`pptx-mcp-server`, `PPT-MCP`, `Figma MCP`, `Canva MCP`, `Slidev MCP`, `Marp`), Anthropic 공식 `pptx` 스킬(`anthropics/skills`), 탈-AI 디자인 원칙 웹 조사 완료.
- **미검증 항목:**
  - `libreoffice`, `poppler`, `pptxgenjs`, `Figma MCP` 등의 실제 설치 후 한글 폰트(`Pretendard`/`GowunBatang`) `.pptx` → PDF 변환 렌더링 테스트 (설치 승인 후 8번 파트 첫 테스트에서 검증 예정).
