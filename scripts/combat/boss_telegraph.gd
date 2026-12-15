extends RefCounted
class_name BossTelegraph

## 보스 공통 공격 예고 시계 (7-3 A-1).
## 모든 보스 공격은 "자세 → 반짝임 → 정확히 0.3초 → 공격" 순서로 나갑니다.
## 보스 스크립트는 공격을 시작할 때 start()를 한 번 부르고, 매 프레임 step()이 돌려주는 글자를 보고 행동합니다.
##   "pose"   : 자세 중 (반짝임 뒤 공격 전까지도 "pose")
##   "flash"  : 이번 프레임에 반짝임이 시작됨 (한 번만) → 반짝임 그림과 소리를 냄
##   "attack" : 반짝임 뒤 0.3초가 된 프레임 (한 번만) → 공격을 실행
##   "idle"   : 예고 없음
## 반짝임 → 공격 0.3초와 예고 전체 0.6초 이상은 어떤 보스·페이즈에서도 바꾸지 않습니다. (덮어쓰기 금지)

const FLASH_TO_ATTACK := 0.3
const MIN_TOTAL := 0.6
## 소수 계산 오차 때문에 0.3초 프레임을 한 프레임 늦게 잡지 않도록 두는 아주 작은 여유
const TIME_EPSILON := 0.0001

## 소리 이름 → 지금 있는 효과음으로 대신 내는 표.
## 지시서의 새 소리("철컥!", "치잉!", "쉬이—", "뽀글…", "우웅—", "팅…", "띵—", "쨍그랑")가 들어오면 여기만 바꿉니다.
## 값: [효과음 ID, 음높이 배율(-1이면 기본), 음량 dB]
const CUE_SFX := {
	"nautilarch_flash": ["wpn_armor_clink", 0.85, 0.0],     # "철컥!" 대신
	"coralia_flash": ["enemy_telegraph_flash", 1.15, 0.0],  # "치잉!" 대신
	"pelagia_flash": ["enemy_telegraph_flash", 0.70, -3.0], # "쉬이—" 대신
	"opening_bubbles": ["energy_orb_absorb", 1.35, -9.0],   # "뽀글…" 대신
	"note_spawn": ["focus_complete", 0.60, -6.0],           # 음표탄 "우웅—" 대신
	"parry_pose": ["ui_move", 1.40, -8.0],                  # 줄 "팅…" 대신
	"parry_success": ["focus_complete", 1.50, 0.0],         # 유리 종 "띵—" 대신
	"parry_break": ["wpn_axe_shatter", 1.30, -4.0],         # "쨍그랑" 대신
}

## 보스별 반짝임 테 모양 → 소리 이름
const RIM_CUE := {
	"brass_ring": "nautilarch_flash",
	"none": "coralia_flash",
	"pearl_ring": "pelagia_flash",
}

var attack_id: String = ""
var flash_local_pos: Vector2 = Vector2.ZERO
var pose_time: float = 0.0

var _active: bool = false
var _elapsed: float = 0.0
var _flash_fired: bool = false
var _flash_at: float = 0.0


## 예고를 시작합니다. pose_time은 자세 길이(초)입니다.
## 자세 + 0.3초가 0.6초보다 짧으면 자세를 0.3초로 늘려 예고 전체 0.6초를 지킵니다.
func start(p_pose_time: float, p_attack_id: String, p_flash_local_pos: Vector2) -> void:
	pose_time = maxf(0.0, p_pose_time)
	if pose_time + FLASH_TO_ATTACK < MIN_TOTAL:
		pose_time = MIN_TOTAL - FLASH_TO_ATTACK
	attack_id = p_attack_id
	flash_local_pos = p_flash_local_pos
	_elapsed = 0.0
	_flash_fired = false
	_flash_at = 0.0
	_active = true


## 매 프레임 한 번 부릅니다. 한 프레임에 글자는 하나만 돌려줍니다.
## (프레임이 아주 길어 반짝임과 공격 시각을 한꺼번에 넘겨도, 반짝임 → 다음 프레임 공격 순서를 지킵니다.)
func step(delta: float) -> String:
	if not _active:
		return "idle"
	_elapsed += maxf(0.0, delta)
	if not _flash_fired:
		if _elapsed + TIME_EPSILON >= pose_time:
			_flash_fired = true
			_flash_at = _elapsed
			return "flash"
		return "pose"
	# 0.3초는 "반짝임이 실제로 나온 프레임"부터 잽니다. 그래서 프레임 길이와 상관없이 반짝임 → 공격 간격이 0.3초로 같습니다.
	if _elapsed - _flash_at + TIME_EPSILON >= FLASH_TO_ATTACK:
		_active = false
		return "attack"
	return "pose"


## 공격 전에 예고를 멈춥니다. (보스 쓰러짐·2페이즈 전환 등)
func cancel() -> void:
	_active = false
	_flash_fired = false


func is_active() -> bool:
	return _active


func has_flashed() -> bool:
	return _active and _flash_fired


## 예고 전체 길이 (자세 + 0.3초)
func get_total_time() -> float:
	return pose_time + FLASH_TO_ATTACK


func get_elapsed() -> float:
	return _elapsed


## 0(자세 시작) ~ 1(공격 직전). 보스 몸 떨림 세기에 씁니다.
func get_progress() -> float:
	if not _active:
		return 0.0
	return clampf(_elapsed / maxf(0.001, get_total_time()), 0.0, 1.0)


## 효과음 대신 표(CUE_SFX)로 소리를 냅니다. AudioManager가 없으면 조용히 넘어갑니다.
static func play_cue(cue_id: String) -> void:
	if not CUE_SFX.has(cue_id):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var am := tree.root.get_node_or_null("AudioManager")
	if am == null:
		return
	var row: Array = CUE_SFX[cue_id]
	am.call("play_sfx", str(row[0]), 0.04, float(row[2]), float(row[1]))


## 반짝임 테 모양에 맞는 보스 소리를 냅니다.
static func play_flash_cue(rim_style: String) -> void:
	play_cue(str(RIM_CUE.get(rim_style, "coralia_flash")))
