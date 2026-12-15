# [7-4 PELAGOS 등장인물 7인 2.0 외형 및 스프라이트 교체] 월드·맵·UI 지시서

## 0. 총괄용 발송 카드
| 항목 | 내용 |
| --- | --- |
| ① 대상 파트 & 순서 | `3. 월드·맵·UI` — 아트 3단계 NPC 그림(`npc_bron_idle_4f.png`)이 `main`에 들어온 뒤 (**12/21 예정**) |
| ② 지시서 경로 | `기획/7-4 PELAGOS 등장인물 7인 2.0 외형 및 스프라이트 교체/월드-맵-UI 지시서.md` |
| ③ 실기 캡처 씬 | `scenes/rooms/pelagos/Z11Room02Forge.tscn`(브론) · `Z00Room01Dock.tscn`(오르페·세레나) · `Z01Room03Shelter.tscn`(카일) |
| ④ 머지 주의 | 아트 N5 파일이 없으면 코드가 옛 픽셀 그림으로 돌아가므로 깨지지는 않음. 그래도 **아트 머지 뒤에** 작업 |
| ⑤ PROGRESS 초안 | "7-4 월드: 브론 잉크 스프라이트 연결, 키 큰 NPC 겹침 점검" |

- **담당 파트:** `3. 월드·맵·UI` (`world-ui` · Claude)
- **상태:** 대기 (선행: 아트 3단계 NPC 승인·머지)
- **공통 규칙:** AGENTS.md §5~6 준수
- **이번 작업 수정 파일:** `scripts/rooms/pelagos_room_base.gd` **1줄**. 겹침이 발견되면 해당 방 `.tscn`의 NPC x 좌표만
- **이번 작업 특별 금지:**
  - `INKCEL_NPC_FRAME`(192) · `INKCEL_NPC_COLS`(4) · `INKCEL_NPC_FOOT`(80) **값을 바꾸지 않습니다.** 모든 NPC가 이 값을 같이 씁니다
  - 방의 충돌·출구·스폰 위치 변경 금지
  - 대사(`pelagos_lore_ko.json`) 변경 없음
  - `scripts/core/` 수정 금지
- **상위 기준 문서:** [`기획서.md`](./기획서.md) §3-2

---

## 1. 기준 시안

![현재 vs 체급 시트](./시안/02_현재스프라이트_vs_체급시트.png)

브론은 지금 **잉크 그림이 없어서 옛 픽셀 그림**으로 보입니다. 이번에 잉크 그림이 생기므로 연결합니다.

---

## 2. 목표 및 이유

- 브론을 다른 NPC처럼 2D 잉크 그림으로 보이게 합니다.
- 새 NPC들은 키가 지금보다 큽니다 (최대 브론 157px). 같은 방에 두 NPC가 있거나, 벤치·간판 옆에 서 있으면 겹칠 수 있어 점검합니다.

---

## 3. 단계별 작업

### 3-1. 브론 잉크 경로 연결

1. `scripts/rooms/pelagos_room_base.gd`를 엽니다.
2. 맨 위쪽 `NPC_ASSET_MAP`에서 25번째 줄 근처 이 줄을 찾습니다:
   ```gdscript
   "bron": {"base": "npc_bron", "action": "forge_loop"},
   ```
3. 다른 NPC 줄처럼 `"ink"`를 붙입니다:
   ```gdscript
   "bron": {"base": "npc_bron", "action": "forge_loop", "ink": "res://assets/inkcel/npcs/npc_bron_idle_4f.png"},
   ```
4. 끝. `_setup_pelagos_npc()`가 `ink` 파일이 있으면 잉크 그림을, 없으면 옛 픽셀 그림을 씁니다 (지금 코드 그대로).

### 3-2. 키 큰 NPC 겹침 점검

| 방 | NPC | 새 키 | 볼 것 |
| --- | --- | :---: | --- |
| `Z00Room01Dock.tscn` | 오르페(`npc_id`) + 세레나(`second_npc_id`) | 134 · 118 | 두 그림 사이 간격 ≥ 24px, 등불·음차가 서로 안 겹침 |
| `Z01Room03Shelter.tscn` | 카일(`kyle_hub`) | 123 | 벤치·간판과 겹침 |
| `Z05Room03Antechamber.tscn` | 카일(`kyle_canyon`) | 123 | 위와 같음 |
| `Z11Room02Forge.tscn` | 브론 | 157 | 머리·망치가 천장 장식·화덕 프롭과 겹침 |

- 겹치면 **그 방 `.tscn`의 NPC x 좌표만** 옮깁니다 (최대 ±64px). 그래도 안 되면 고치지 말고 1-B에 보고합니다.
- 코넬은 지금 어느 방에도 놓여 있지 않습니다 (`NPC_ASSET_MAP`에만 있음). 이번에 새로 놓지 않습니다 — 위치는 1-B 오브젝트 사전에서 정합니다.

---

## 4. 합격 기준 (DoD)

- [ ] `Z11Room02Forge`에서 브론이 잉크 그림으로 보이고 발이 바닥 `y=585`에 닿음
- [ ] §3-2 네 방에서 NPC끼리·프롭과 겹침 0
- [ ] `bash tests/run_headless_verify.sh` 100% 통과 · `SCRIPT ERROR` 0건
- [ ] `data/story/season1_ko.json` 무수정

## 5. 완료 보고

- 고친 줄(파일:줄번호)과 옮긴 NPC 좌표(전 → 후).
- 위 네 방 실기 캡처를 **아티팩트 이미지 갤러리**로 사용자에게 직접 출력 (임시 캡처 PNG 커밋 금지).
- 직접 검증 / 미검증 구분. 보고는 `1. 총괄·PM`에게.
