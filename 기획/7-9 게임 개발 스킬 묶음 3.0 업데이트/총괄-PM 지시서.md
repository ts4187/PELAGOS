# 7-9 게임 개발 스킬 묶음 3.0 업데이트 — 총괄-PM 지시서

> **받는 파트:** 1. 총괄·PM (`plan-story`)
> **쓴 파트:** 1-B. 메인 기획 (`lead-design`)
> **작성일:** 2026-12-17
> **사용자 승인:** 2026-12-17 채팅에서 "좋아 총괄한테 넘겨"로 승인
> **모델 판정:** ① 새 결정 있음(넣을 스킬 선정) ② 전 파트에 영향 있음 ③ 수정 파일 1개 → **Opus 5.5**

---

## 0. 한 줄 요약

우리 프로젝트의 `.agents/skills/`에는 공개 저장소 **`gamedev-skills/awesome-gamedev-agent-skills`의 옛 버전**이 깔려 있습니다. 이 저장소가 **3.0(2026-12-14)**으로 올라가면서 우리에게 쓸모 있는 스킬 4개가 새로 생겼습니다. **새 스킬 4개를 넣고, 이미 깔린 같은 이름 스킬들을 새 버전으로 바꿔 주세요.** 혼자 만들고 고치기를 반복하는 `game-loop`은 **넣지 않습니다.**

---

## 1. 왜 하나요?

- 이 저장소는 AI 코딩 도구(Claude Code, Codex 등)에게 게임 개발 요령을 알려 주는 "스킬" 묶음입니다.
  - 스킬 82개, 엔진 12개(고도 포함), 라이선스는 Apache-2.0(무료, 상업적 사용 가능)입니다.
  - 별 약 1만 6천 개이고 2026-12-16에도 업데이트됐을 만큼 관리가 활발합니다.
  - 주소: https://github.com/gamedev-skills/awesome-gamedev-agent-skills
- 우리는 커밋 `7935378`(2026-12-09)에서 이 저장소의 스킬을 `.agents/skills/`에 설치했습니다.
  - 고도 16개, 공통 기술 15개, `platformer`, `router`가 들어 있고, 다른 출처 스킬과 합쳐 모두 53개입니다.
  - 설치한 뒤로 이 폴더는 **한 번도 고친 적이 없습니다.** 그래서 새 버전으로 덮어써도 우리가 직접 고친 내용이 사라질 걱정은 없습니다.
- 3.0에서 새로 생긴 스킬 가운데 아래 4개가 PELAGOS에 바로 쓸모 있습니다.

| 새로 넣을 스킬 | 하는 일 | 누가 쓰나요 |
|---|---|---|
| `game-docs` | 한 장짜리 기획서와 기능별 메모를 쓰고, 문서가 코드와 어긋나는지 점검 스크립트(`check_docs.py`, 읽기만 함)로 확인 | 1-B 메인 기획, 6·7번 기획 파트 |
| `steam-publish` | 스팀 업로드(SteamPipe), 베타 배포, 스팀덱 인증 절차 | 1 총괄 (정식 출시 플랫폼이 스팀) |
| `web-game-playtest` | 웹 빌드를 실제로 조작해 보고 화면 캡처, 게임 상태, 브라우저 오류를 확인 | 5 검수, 1 총괄 (웹 내보내기 검사) |
| `game-visuals` | "물이 반짝이게" 같은 요청을 조명, 입자 효과, 렌더링 설정으로 바꿔 줌 | 2 전투(VFX), 3 월드 (심해 빛줄기, 발광 연출) |

### 넣지 않는 것과 그 이유

| 스킬 | 넣지 않는 이유 |
|---|---|
| `game-loop` | AI 혼자 엔진을 고르고, 게임을 만들고, 고치기를 반복합니다. 우리는 9개 파트가 지시서대로 나눠 일하므로 이 방식과 충돌합니다. |
| `prototype-fast`, `game-jam` | 빨리 버리는 시제품이나 마감용이라 본편 개발과 맞지 않습니다. |
| `itch-publish` | 출시처가 스팀이라 필요 없습니다. |
| 다른 엔진 스킬(Unity, Unreal, Roblox 등), 장르 스킬(`rpg`, `card-game` 등) | 쓰지 않는 엔진과 장르입니다. 많이 깔수록 AI가 보는 스킬 설명 목록이 길어져 정작 필요한 스킬을 못 고를 수 있습니다. |

---

## 2. 어디서 작업하나요?

- **`main` 워크트리에서만** 작업하세요.
  - `.agents/skills/`는 모든 파트가 함께 쓰는 폴더입니다. 파트 워크트리에서 고치면 병합 충돌이 납니다.
- **새로 생기거나 바뀌어도 되는 것**
  - `.agents/skills/` 안의 스킬 폴더
  - 설치 도구가 만드는 잠금 파일(예: `skills-lock.json`). 생기면 함께 커밋해도 됩니다.
- **절대 건드리면 안 되는 것**
  - `scripts/`, `scenes/`, `assets/`, `art_src/`, `tests/`, `project.godot`, `scripts/core/`, `.github/`, `.gitattributes`, `.gitignore`, `tools/`
  - `data/story/season1_ko.json` (영구 무수정)
  - `AGENTS.md`는 아래 "5. 선택 사항"에서 사용자가 따로 승인할 때만 고칩니다.
- **다른 출처 스킬은 그대로 둡니다.** `brainstorming`, `writing-plans`, `systematic-debugging`, `pixelfx`, `graphify`, `humanizer` 같은 스킬은 이 저장소 것이 아니니 지우거나 바꾸지 마세요.

---

## 3. 단계별 순서

1. **최신으로 맞추기**
   ```bash
   git pull
   git lfs pull
   git status
   ```
   사용자의 변경 사항이 있으면 덮어쓰지 말고 먼저 확인하세요.

2. **설치할 수 있는 스킬 이름 확인하기** (아무것도 바꾸지 않는 명령입니다)
   ```bash
   npx skills add gamedev-skills/awesome-gamedev-agent-skills --list
   ```

3. **새 스킬 4개 넣기.** `-y`를 붙여 전체를 한꺼번에 깔지 **마세요.** 그러면 82개가 모두 들어옵니다. 하나씩 이름을 지정합니다.
   ```bash
   npx skills add gamedev-skills/awesome-gamedev-agent-skills --skill game-docs
   npx skills add gamedev-skills/awesome-gamedev-agent-skills --skill steam-publish
   npx skills add gamedev-skills/awesome-gamedev-agent-skills --skill web-game-playtest
   npx skills add gamedev-skills/awesome-gamedev-agent-skills --skill game-visuals
   ```

4. **이미 깔린 같은 이름 스킬들을 3.0으로 바꾸기.** 3번과 같은 방법으로, 아래 이름을 하나씩 `--skill <이름>`으로 다시 설치합니다.
   - 라우터: `router` (꼭 바꿔야 합니다. 3.0 라우터라야 새 스킬 4개를 골라 줄 수 있습니다.)
   - 고도 16개: `godot-2d-movement`, `godot-3d-essentials`, `godot-animation`, `godot-audio`, `godot-csharp`, `godot-export`, `godot-gdscript`, `godot-gdscript-headless-testing`, `godot-multiplayer`, `godot-nodes-scenes`, `godot-physics`, `godot-resources`, `godot-shaders`, `godot-signals-groups`, `godot-tilemap`, `godot-ui-control`
   - 공통 기술 15개: `ai-behavior-trees-utility-ai`, `audio-design`, `camera-systems`, `create-game-assets`, `dialogue-systems`, `game-ai`, `game-feel`, `game-ui-ux`, `input-systems`, `level-design`, `performance-optimization`, `physics-tuning`, `procedural-gen`, `save-systems`, `shader-programming`
   - 장르 1개: `platformer`

5. **들어간 위치 확인하기**
   - 새 스킬 4개가 `.agents/skills/<이름>/SKILL.md`에 있어야 합니다.
   - 설치 도구가 다른 폴더(예: 사용자 전역 폴더)에 깔았다면 `.agents/skills/`로 옮기고 원래 자리의 복사본은 지우세요. 저장소에는 `.agents/skills/` 한 곳만 남깁니다.
   - 설치 도구가 `.claude/skills/` 같은 곳에 바로가기(심볼릭 링크)를 만들었다면 커밋하지 말고 사용자에게 먼저 알리세요.

6. **권한 밖 변경이 없는지 확인하기**
   ```bash
   git status
   git diff --stat -- data/story/season1_ko.json   # 아무것도 나오지 않아야 합니다
   ```
   `.agents/skills/`와 잠금 파일 말고 다른 파일이 바뀌었으면 커밋하지 말고 되돌리세요.

7. **커밋하기.** 바뀐 경로만 지정해서 add합니다. 강제 푸시(`--force`, `--force-with-lease`)는 절대 하지 마세요.
   ```bash
   git add .agents/skills
   git commit -m "chore(skills): 게임 개발 스킬 묶음 3.0 업데이트 — game-docs·steam-publish·web-game-playtest·game-visuals 추가, 기존 33종 갱신"
   ```

---

## 4. 완료 확인 기준

- [ ] `.agents/skills/`에 `game-docs`, `steam-publish`, `web-game-playtest`, `game-visuals` 4개 폴더가 있다.
- [ ] `.agents/skills/router/SKILL.md` 본문 첫 제목이 `# Game development router`다. 옛 버전은 `# Master Router — Game-Development Skill Dispatcher`였다.
- [ ] `game-loop`, `prototype-fast`, `game-jam`, `itch-publish`, 다른 엔진·장르 스킬은 들어오지 않았다.
- [ ] 다른 출처 스킬(`brainstorming`, `pixelfx`, `graphify` 등)이 그대로 있다.
- [ ] `.agents/skills/` 폴더 수가 53 + 4 = **57개**다.
- [ ] `.agents/skills/`와 잠금 파일 외에 바뀐 파일이 없고, `season1_ko.json`도 바뀌지 않았다.
- [ ] 새 채팅을 열고 "웹 빌드 플레이 검사해 줘"라고 했을 때 라우터가 `web-game-playtest`를 고르는지 한 번 확인했다. 확인하지 못했다면 보고서에 "미검증"이라고 적는다.

---

## 5. 선택 사항 — 사용자 승인이 있어야만 합니다

아래 두 가지는 `AGENTS.md`(공용 보호 영역) 수정입니다. **사용자가 따로 승인했을 때만** `main`에서 고치세요. 승인이 없으면 하지 말고 보고서에 "보류"라고 적으세요.

1. **라우터 안내 한 줄 넣기.** 저장소 설명서는 AI가 스킬을 알아서 고르게 하려면 `AGENTS.md`에 아래 문장을 넣으라고 권합니다.
   > For any game-development task, load the `router` skill first and follow the skill it points to.

   우리 `AGENTS.md`에는 지금 이 줄이 없습니다. 한국어 규칙에 맞춰 넣는다면 다음처럼 씁니다.
   > 게임 개발 작업을 할 때는 먼저 `router` 스킬을 읽고, 라우터가 가리키는 스킬을 따른다.
2. **스킬 개수 문구 고치기.** `AGENTS.md` §6의 "53종 스킬 표준"을 "57종"으로 바꿉니다.

---

## 6. 완료 보고 방법

1-B 메인 기획에게 아래 내용을 답장으로 보내 주세요.

- 커밋 해시
- 새로 들어온 스킬 4개와 갱신한 스킬 수
- 완료 확인 기준 각 항목의 결과를 **검증함 / 미검증**으로 나눠서
- 선택 사항(AGENTS.md 두 줄)을 했는지, 보류했는지
- 설치 도구가 예상과 다르게 움직였다면 무엇이 달랐는지 (예: 설치 위치, 바로가기 생성)
