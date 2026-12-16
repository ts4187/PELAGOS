extends SceneTree

## Phase 7-6 Q2 도트 잔재 자동 검사 (Pixel Purge Guard).
## 1~3번은 "늘어나면 실패, 줄어들면 통과" 방식입니다.
## 각 묶음(1차·D1·7-2·7-3·7-4·묶음 V·묶음 W·맵 2단계·C) 병합 후 아래 기준값을 낮춥니다.
## 4번("없는 파일을 부르는 곳 0")과 5번(원본 보호)은 항상 0 / 일치를 강제합니다.

# 12/16 1차(2206571: K1·K4·K6 + U2·U3·U4) 병합 후 실측 기준값으로 잠금 (90건[84줄] / NEAREST 0줄 / 파일 158개)
const MAX_DOT_CODE_REFS: int = 90
const MAX_NEAREST_FILTERS: int = 0
const MAX_DOT_ASSET_FILES: int = 158

# U1a 병합 전에는 17, U1a 병합 후 0으로 낮춤
const MAX_CH_ROOM_SCENES: int = 17

# data/story/season1_ko.json 원본 SHA-256 (AGENTS.md 영구 무수정 규칙)
const SEASON1_SHA256: String = "02ef947da5ddee15d7e5e2140cd45ca8263c58f3899fc7e7eb97082bbab10f98"

const DOT_ASSET_DIRS: Array[String] = [
	"res://assets/sprites",
	"res://assets/backgrounds",
	"res://assets/props_gothic",
	"res://assets/tiles",
	"res://assets/vfx",
	"res://assets/ui/gothic_hud",
	"res://assets/ui/charms",
	"res://assets/story",
]

var _passed: int = 0
var _failed: int = 0
var _skipped: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _skip(label: String) -> void:
	_skipped += 1
	print("[SKIP] %s" % label)


func _collect_files(dir_path: String, extensions: Array[String], exclude_import: bool = false) -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(dir_path)
	if da == null:
		return out
	da.list_dir_begin()
	while true:
		var fname := da.get_next()
		if fname == "":
			break
		if fname.begins_with("."):
			continue
		var full := dir_path.path_join(fname)
		if da.current_is_dir():
			out.append_array(_collect_files(full, extensions, exclude_import))
		else:
			if exclude_import and fname.ends_with(".import"):
				continue
			if extensions.is_empty():
				out.append(full)
			else:
				for ext in extensions:
					if fname.ends_with(ext):
						out.append(full)
						break
	da.list_dir_end()
	return out


func _run_all() -> void:
	print("=== PELAGOS Phase 7-6 Pixel Purge Guard ===")
	await process_frame

	var code_files: Array[String] = []
	code_files.append_array(_collect_files("res://scripts", [".gd", ".tscn"]))
	code_files.append_array(_collect_files("res://scenes", [".gd", ".tscn"]))
	var script_files: Array[String] = _collect_files("res://scripts", [".gd"])

	# 1. 코드·씬 내 도트 8개 폴더 경로 수 세기 (늘어나면 FAIL, 줄어들면 PASS)
	var dot_re := RegEx.new()
	dot_re.compile("res://assets/(?:sprites|backgrounds|props_gothic|tiles|vfx|ui/gothic_hud|ui/charms|story)/")
	var dot_ref_count: int = 0
	var dot_ref_lines: int = 0
	for fpath in code_files:
		var text := FileAccess.get_file_as_string(fpath)
		for line in text.split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			var hits := dot_re.search_all(line)
			if not hits.is_empty():
				dot_ref_lines += 1
				dot_ref_count += hits.size()
	_check(
		dot_ref_count <= MAX_DOT_CODE_REFS,
		"1) 코드·씬 도트 폴더 참조 수 <= %d (현재=%d건 / %d줄)" % [MAX_DOT_CODE_REFS, dot_ref_count, dot_ref_lines]
	)

	# 2. scripts/ 내 TEXTURE_FILTER_NEAREST 수 세기
	var nearest_count: int = 0
	for spath in script_files:
		var text := FileAccess.get_file_as_string(spath)
		for line in text.split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			if line.contains("TEXTURE_FILTER_NEAREST"):
				nearest_count += 1
	_check(
		nearest_count <= MAX_NEAREST_FILTERS,
		"2) scripts/ TEXTURE_FILTER_NEAREST <= %d (현재=%d줄)" % [MAX_NEAREST_FILTERS, nearest_count]
	)

	# 3. 도트 8개 폴더 파일 수 세기 (.import 제외)
	var dot_file_count: int = 0
	for dpath in DOT_ASSET_DIRS:
		dot_file_count += _collect_files(dpath, [], true).size()
	_check(
		dot_file_count <= MAX_DOT_ASSET_FILES,
		"3) 도트 8개 폴더 에셋 파일 수 <= %d (현재=%d개)" % [MAX_DOT_ASSET_FILES, dot_file_count]
	)

	# 4. 없는 파일을 부르는 곳 0개 검증 (항상 0)
	var res_re := RegEx.new()
	res_re.compile("\"(res://[^\"]+\\.(?:png|jpg|json|tscn|gd))\"")
	var missing_refs: Array[String] = []
	for fpath in code_files:
		var text := FileAccess.get_file_as_string(fpath)
		var lines := text.split("\n")
		for i in range(lines.size()):
			var line := lines[i]
			if line.strip_edges().begins_with("#"):
				continue
			for m: RegExMatch in res_re.search_all(line):
				var target := m.get_string(1)
				if target.contains("%") or target.contains("{"):
					continue
				if not ResourceLoader.exists(target) and not FileAccess.file_exists(target):
					missing_refs.append("%s:%d -> %s" % [fpath, i + 1, target])
	if not missing_refs.is_empty():
		for mr in missing_refs:
			printerr("[MISSING] %s" % mr)
	_check(missing_refs.is_empty(), "4) scripts/·scenes/ 내 없는 파일 참조 0건 (발견=%d)" % missing_refs.size())

	# 5a. 시즌1 방 씬(Ch0*.tscn) 수 검사 (U1a 병합 후 MAX_CH_ROOM_SCENES=0 전환)
	var ch_rooms := _collect_files("res://scenes/rooms", [".tscn"]).filter(func(p: String) -> bool:
		return p.get_file().begins_with("Ch0")
	)
	if MAX_CH_ROOM_SCENES > 0:
		_skip("5a) Ch0*.tscn 0개 강제는 U1a 병합 후 활성화 (현재=%d개, 상한=%d)" % [ch_rooms.size(), MAX_CH_ROOM_SCENES])
		_check(ch_rooms.size() <= MAX_CH_ROOM_SCENES, "5a-guard) Ch0*.tscn 수가 기준치(%d) 이하 유지 (현재=%d)" % [MAX_CH_ROOM_SCENES, ch_rooms.size()])
	else:
		_check(ch_rooms.is_empty(), "5a) 시즌1 방 Ch0*.tscn 0개 (현재=%d)" % ch_rooms.size())

	# 5b. data/story/season1_ko.json 원본 무수정 해시 검사
	var actual_hash := FileAccess.get_sha256("res://data/story/season1_ko.json")
	_check(
		actual_hash == SEASON1_SHA256,
		"5b) data/story/season1_ko.json 원본 SHA-256 일치 (%s)" % actual_hash.substr(0, 12)
	)

	print("=== Phase 7-6 Pixel Purge Summary: %d passed, %d skipped, %d failed ===" % [_passed, _skipped, _failed])
	quit(0 if _failed == 0 else 1)
