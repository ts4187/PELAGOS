extends SceneTree

## Phase 7-5 재점검·잉크셀 3층 시차 회귀 검증 스위트 (Q0 선작성):
## - T1: 새 GameState 초기 상태 -> can_wall_cling() == false (M1)
## - T2: unlock_whale_sonar() 뒤 can_wall_cling() · abilities["pulse_echo"] == true (M1)
## - T3: unlock_ability("air_leap") 뒤 has_buoyancy_leap == true (M1)
## - T4: 옛 세이브 JSON(abilities.pulse_echo = true, has_whale_sonar 키 없음) 로드 -> has_whale_sonar == true
## - T5: 세이브 respawn_room_id = "ch01_03" 로드 -> respawn_room_id == "z00_01" (M2)
## - T6: pelagos_lore_ko.json endings 제목 3개(영원한 온실·정직한 겨울·새벽의 첫 숨결) 및 옛 이름 0건 (월드 A1)
## - T7: scripts/player/player.gd · scripts/rooms/pelagos_room_base.gd 원문에 abilities.get 0회 (전투 A1 / 월드 A4)
## - T8: AudioManager.play_bgm("a", s1) 직후 play_bgm("b", s2) -> 트윈 완료 후 활성 채널 stream == s2 및 stop 안 됨 (M3)
## - T9: z01_01 3층 Parallax2D(InkFar/InkMid/InkNear) 규격 및 z01_03 InkNear 없음 (월드 B1)
## - 엔딩 C 조건 (R-18 보류): truth_awakened == true만으로 개방(공명 음차 불필요) 불변 회귀 확인

var _passed: int = 0
var _skipped: int = 0
var _failed: int = 0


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


func _count_occurrences(haystack: String, needle: String) -> int:
	if needle == "":
		return 0
	var count := 0
	var idx := haystack.find(needle)
	while idx != -1:
		count += 1
		idx = haystack.find(needle, idx + needle.length())
	return count


func _run_all() -> void:
	print("=== PELAGOS Phase 7-5 Recheck & 3-Layer Parallax Verification ===")
	await process_frame

	var gs := root.get_node_or_null("GameState")
	var rm := root.get_node_or_null("RoomManager")
	var am := root.get_node_or_null("AudioManager")
	_check(gs != null and rm != null and am != null, "공용 오토로드(GameState, RoomManager, AudioManager) 로드 확인")
	if gs == null or rm == null or am == null:
		quit(1)
		return

	_test_t1_to_t3_ability_flags(gs)
	_test_t4_legacy_sonar_save(gs)
	_test_t5_legacy_respawn_blocked(gs)
	_test_t6_endings_2_0_titles(gs)
	_test_t7_abilities_get_removed(gs)
	await _test_t8_bgm_crossfade_and_ambience(am)
	await _test_t9_three_layer_parallax(rm)
	await _test_ending_c_truth_only_guard(gs, rm)

	# 테스트용 슬롯 3 상태 정리
	gs.call("start_new_journey", 3)
	print("=== Phase 7-5 Recheck Verify Summary: %d passed, %d skipped, %d failed ===" % [_passed, _skipped, _failed])
	quit(0 if _failed == 0 else 1)


func _test_t1_to_t3_ability_flags(gs: Node) -> void:
	var has_m1 := gs.has_method("can_wall_cling") and gs.has_method("_sync_ability_flags")
	if not has_m1:
		_skip("T1: GameState.can_wall_cling() 초기값 false 확인 (전투·코어 M1 병합 대기)")
		_skip("T2: unlock_whale_sonar() 뒤 can_wall_cling()·pulse_echo true 확인 (전투·코어 M1 병합 대기)")
		_skip("T3: unlock_ability('air_leap') 뒤 has_buoyancy_leap true 확인 (전투·코어 M1 병합 대기)")
		return

	# T1: 새 GameState 초기 상태 -> can_wall_cling() == false
	gs.call("start_new_journey", 3)
	_check(not bool(gs.call("can_wall_cling")), "T1: 새 GameState 초기 상태에서 can_wall_cling() == false")

	# T2: unlock_whale_sonar() 뒤 can_wall_cling() · abilities["pulse_echo"] 둘 다 true
	gs.call("unlock_whale_sonar")
	var ab: Dictionary = gs.get("abilities")
	_check(
		bool(gs.call("can_wall_cling")) and bool(ab.get("pulse_echo", false)),
		"T2: unlock_whale_sonar() 뒤 can_wall_cling() 및 abilities['pulse_echo'] 모두 true"
	)

	# T3: unlock_ability("air_leap") 뒤 has_buoyancy_leap == true
	gs.call("start_new_journey", 3)
	gs.call("unlock_ability", "air_leap")
	_check(bool(gs.get("has_buoyancy_leap")), "T3: unlock_ability('air_leap') 뒤 has_buoyancy_leap == true")


func _test_t4_legacy_sonar_save(gs: Node) -> void:
	# T4: 옛 세이브 JSON(abilities.pulse_echo = true, has_whale_sonar 키 없음) 로드 -> has_whale_sonar == true
	gs.call("start_new_journey", 3)
	var slot_path := str(gs.call("get_slot_path", 3))
	var legacy_payload := {
		"version": 3,
		"abilities": {
			"wave_dash": false,
			"air_leap": false,
			"pulse_echo": true,
			"light_glide": false,
		},
	}
	var f := FileAccess.open(slot_path, FileAccess.WRITE)
	_check(f != null, "T4: 테스트용 옛 세이브 JSON 파일 쓰기 성공")
	if f == null:
		return
	f.store_string(JSON.stringify(legacy_payload))
	f.close()

	var loaded := bool(gs.call("load_game", 3))
	_check(
		loaded and bool(gs.get("has_whale_sonar")),
		"T4: 옛 세이브(abilities.pulse_echo=true, has_whale_sonar 키 없음) 로드 시 has_whale_sonar == true"
	)


func _test_t5_legacy_respawn_blocked(gs: Node) -> void:
	var gs_src := FileAccess.get_file_as_string("res://scripts/core/game_state.gd")
	var rm_src := FileAccess.get_file_as_string("res://scripts/core/room_manager.gd")
	var has_m2 := (
		gs_src.contains("\"respawn_room_id\", \"z00_01\"")
		and gs_src.contains("begins_with(\"ch\")")
		and rm_src.contains("target_room.begins_with(\"ch\")")
	)
	if not has_m2:
		_skip("T5: 세이브 ch01_03 로드 시 z00_01 리다이렉트 확인 (전투·코어 M2 병합 대기)")
		return

	gs.call("start_new_journey", 3)
	var slot_path := str(gs.call("get_slot_path", 3))
	var legacy_respawn := {
		"version": 4,
		"respawn_room_id": "ch01_03",
		"respawn_spawn_name": "BenchSpawn",
	}
	var f := FileAccess.open(slot_path, FileAccess.WRITE)
	_check(f != null, "T5: ch01_03 부활 테스트용 세이브 파일 쓰기 성공")
	if f == null:
		return
	f.store_string(JSON.stringify(legacy_respawn))
	f.close()

	var loaded := bool(gs.call("load_game", 3))
	_check(
		loaded and str(gs.get("respawn_room_id")) == "z00_01",
		"T5: 세이브 respawn_room_id='ch01_03' 로드 시 'z00_01'로 차단·보정"
	)


func _test_t6_endings_2_0_titles(gs: Node) -> void:
	var ea: Dictionary = gs.call("get_pelagos_ending", "ending_a_lighthouse")
	var eb: Dictionary = gs.call("get_pelagos_ending", "ending_b_liberation")
	var ec: Dictionary = gs.call("get_pelagos_ending", "ending_c_dawn_song")
	var all_titles := "%s %s %s" % [str(ea.get("title", "")), str(eb.get("title", "")), str(ec.get("title", ""))]
	var a1_started := (
		all_titles.contains("영원한 온실")
		or all_titles.contains("정직한 겨울")
		or all_titles.contains("새벽의 첫 숨결")
	)
	if not a1_started:
		_skip("T6: pelagos_lore_ko.json 엔딩 2.0 제목 3개 확인 (월드·맵·UI A1 병합 대기)")
		return

	var has_new_titles := (
		str(ea.get("title", "")).contains("영원한 온실")
		and str(eb.get("title", "")).contains("정직한 겨울")
		and str(ec.get("title", "")).contains("새벽의 첫 숨결")
	)
	var serialized := JSON.stringify({"a": ea, "b": eb, "c": ec})
	var legacy_zero := (
		not serialized.contains("꺼지지 않는 등대")
		and not serialized.contains("심연의 해방")
		and not serialized.contains("여명의 노래")
		and not serialized.contains("코랄리아와 함께")
	)
	_check(has_new_titles and legacy_zero, "T6: pelagos_lore_ko.json endings 제목 3종(영원한 온실·정직한 겨울·새벽의 첫 숨결) 및 옛 이름 0건")


func _test_t7_abilities_get_removed(gs: Node) -> void:
	var player_src := FileAccess.get_file_as_string("res://scripts/player/player.gd")
	var room_src := FileAccess.get_file_as_string("res://scripts/rooms/pelagos_room_base.gd")
	var late_src := FileAccess.get_file_as_string("res://scripts/rooms/pelagos_late_features.gd")

	# T7-a: 전투·코어 A1 (player.gd)
	if not player_src.contains("can_wall_cling"):
		_skip("T7-a: scripts/player/player.gd abilities.get 0회 확인 (전투·코어 A1 병합 대기)")
	else:
		var p_cnt := _count_occurrences(player_src, "abilities.get")
		_check(p_cnt == 0, "T7-a: scripts/player/player.gd 원문에 abilities.get 0회 (현재 %d회)" % p_cnt)

	# T7-b: 월드·맵·UI A4 (pelagos_room_base.gd — M1 이후 월드 A단계에서 정리)
	var world_a_started := room_src.contains("_try_exit") or late_src.contains("영원한 온실")
	if not (gs.has_method("can_wall_cling") and world_a_started):
		_skip("T7-b: scripts/rooms/pelagos_room_base.gd abilities.get 0회 확인 (전투 M1 + 월드 A4 병합 대기)")
	else:
		var r_cnt := _count_occurrences(room_src, "abilities.get")
		_check(r_cnt == 0, "T7-b: scripts/rooms/pelagos_room_base.gd 원문에 abilities.get 0회 (현재 %d회)" % r_cnt)


func _test_t8_bgm_crossfade_and_ambience(am: Node) -> void:
	var am_src := FileAccess.get_file_as_string("res://scripts/core/audio_manager.gd")
	if not am_src.contains("_bgm_tween"):
		_skip("T8: AudioManager.play_bgm 크로스페이드 무음 버그 수정 확인 (전투·코어 M3 병합 대기)")
		return

	var s1 := load("res://assets/audio/sfx/jump.wav") as AudioStream
	var s2 := load("res://assets/audio/sfx/dash_wave.wav") as AudioStream
	_check(s1 != null and s2 != null, "T8: 테스트용 오디오 스트림 s1·s2 로드 성공")
	if s1 == null or s2 == null:
		return

	am.call("play_bgm", "recheck_bgm_a", s1, 0.15)
	am.call("play_bgm", "recheck_bgm_b", s2, 0.15)
	await create_timer(0.28).timeout

	var active_is_a := bool(am.get("_bgm_active_is_a"))
	var active_ch := (am.get("_bgm_a") if active_is_a else am.get("_bgm_b")) as AudioStreamPlayer
	var inactive_ch := (am.get("_bgm_b") if active_is_a else am.get("_bgm_a")) as AudioStreamPlayer
	_check(
		active_ch != null and active_ch.stream == s2 and active_ch.volume_db >= -1.0 and str(am.call("get_current_bgm_id")) == "recheck_bgm_b",
		"T8: play_bgm('a', s1) 직후 play_bgm('b', s2) 트윈 완료 후 활성 채널 stream == s2 및 음소거(stop) 안 됨"
	)
	_check(
		inactive_ch == null or inactive_ch.volume_db <= -35.0,
		"T8: 비활성 BGM 채널은 페이드아웃 상태 유지"
	)

	# 3연속 빠른 전환 시 이전 트윈이 같은 채널의 새 곡을 덮어쓰지 않는지도 함께 검증
	am.call("play_bgm", "recheck_bgm_c", s1, 0.15)
	await create_timer(0.28).timeout
	var active_is_a_2 := bool(am.get("_bgm_active_is_a"))
	var active_ch_2 := (am.get("_bgm_a") if active_is_a_2 else am.get("_bgm_b")) as AudioStreamPlayer
	_check(
		active_ch_2 != null and active_ch_2.stream == s1 and active_ch_2.volume_db >= -1.0,
		"T8: 연속 3회 전환 뒤에도 새 활성 채널 stream == s1 및 볼륨 유지 (이전 트윈 덮어쓰기 0건)"
	)

	# Ambience 버스 볼륨 연동 검증
	var prev_master := float(am.get("master_volume"))
	var prev_bgm := float(am.get("bgm_volume"))
	var prev_sfx := float(am.get("sfx_volume"))
	am.call("apply_volumes", 1.0, 0.85, 0.0)
	var amb_idx := AudioServer.get_bus_index("Ambience")
	_check(amb_idx != -1 and AudioServer.is_bus_mute(amb_idx), "T8: SFX 볼륨 0 설정 시 Ambience 버스 자동 음소거")
	am.call("apply_volumes", prev_master, prev_bgm, prev_sfx)
	am.call("stop_bgm", 0.05)


func _test_t9_three_layer_parallax(rm: Node) -> void:
	var has_assets := (
		ResourceLoader.exists("res://assets/inkcel/backgrounds/rooms/z01_01_far.png")
		and ResourceLoader.exists("res://assets/inkcel/backgrounds/rooms/z01_01_mid.png")
		and ResourceLoader.exists("res://assets/inkcel/backgrounds/rooms/z01_01_near.png")
	)
	var room_src := FileAccess.get_file_as_string("res://scripts/rooms/pelagos_room_base.gd")
	if not (has_assets and room_src.contains("_setup_room_three_layers")):
		_skip("T9: z01_01 3층 시차(InkFar/InkMid/InkNear) 및 z01_03 근경 미노출 확인 (아트 파일럿 ② + 월드 B1 병합 대기)")
		return

	var p01 := load(str(rm.call("get_room_scene_path", "z01_01"))) as PackedScene
	var p03 := load(str(rm.call("get_room_scene_path", "z01_03"))) as PackedScene
	_check(p01 != null and p03 != null, "T9: z01_01 및 z01_03 씬 로드 성공")
	if p01 == null or p03 == null:
		return

	var r01 := p01.instantiate()
	root.add_child(r01)
	await process_frame
	var ink_far := r01.get_node_or_null("InkFar")
	var ink_mid := r01.get_node_or_null("InkMid")
	var ink_near := r01.get_node_or_null("InkNear")
	var parallax_ok := (
		ink_far is Parallax2D
		and ink_mid is Parallax2D
		and ink_near is Parallax2D
		and (ink_far as Parallax2D).scroll_scale.is_equal_approx(Vector2(0.2, 0.0))
		and (ink_mid as Parallax2D).scroll_scale.is_equal_approx(Vector2(1.0, 1.0))
		and (ink_near as Parallax2D).scroll_scale.is_equal_approx(Vector2(1.35, 1.0))
		and (ink_far as Parallax2D).repeat_size == Vector2.ZERO
		and (ink_mid as Parallax2D).repeat_size == Vector2.ZERO
		and (ink_near as Parallax2D).repeat_size == Vector2.ZERO
		and (ink_near as Parallax2D).z_index == 10
	)
	_check(parallax_ok, "T9: z01_01 InkFar/InkMid/InkNear Parallax2D 규격(scroll_scale 0.2/1.0/1.35, repeat=0, 근경 z_index=10)")
	r01.queue_free()
	await process_frame

	var r03 := p03.instantiate()
	root.add_child(r03)
	await process_frame
	_check(r03.get_node_or_null("InkNear") == null, "T9: 다른 방(z01_03)에는 InkNear 없음")
	r03.queue_free()
	await process_frame


func _test_ending_c_truth_only_guard(gs: Node, rm: Node) -> void:
	# R-18 보류: 엔딩 C 개방 조건이 truth_awakened 단독인지 불변 확인 (공명 음차 유무와 무관해야 함)
	gs.call("start_new_journey", 3)
	var p134 := load(str(rm.call("get_room_scene_path", "z13_04"))) as PackedScene
	_check(p134 != null, "엔딩 C 조건 확인용 Z13Room04Boss 씬 로드 성공")
	if p134 == null:
		return

	var r134 := p134.instantiate()
	root.add_child(r134)
	await process_frame
	var late: Node2D = r134.call("get_late_features") as Node2D
	_check(late != null, "PelagosLateFeatures 인스턴스 존재 확인")
	if late != null:
		gs.set("truth_awakened", true)
		gs.set("has_resonance_fork", false)
		_check(
			bool(late.call("choose_ending", "ending_c_dawn_song")),
			"엔딩 C 조건 (R-18 보류): has_resonance_fork=false여도 truth_awakened=true만으로 개방"
		)
		gs.set("truth_awakened", false)
		gs.set("has_resonance_fork", true)
		_check(
			not bool(late.call("choose_ending", "ending_c_dawn_song")),
			"엔딩 C 조건 (R-18 보류): truth_awakened=false이면 has_resonance_fork=true여도 차단"
		)
	r134.queue_free()
	await process_frame
