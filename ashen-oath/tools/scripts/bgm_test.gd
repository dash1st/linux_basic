extends SceneTree
## 0.20.17 배경음악: 곡 파일(정확한 길이·이음매·반복), 장면별 곡 고르기(타이틀·1층·4층·보스·보스 뒤), 위기·일시정지·패배 연출, 소리 끔, 드론 줄이기

var _fails := 0
const SPEC := {"bgm_lobby": [120, 16], "bgm_dungeon_early": [136, 32], "bgm_dungeon_deep": [144, 32], "bgm_boss": [152, 32], "bgm_story": [76, 16]}


func _check(ok: bool, what: String) -> void:
	print(("ok: " if ok else "FAIL: ") + what)
	if not ok:
		_fails += 1


func _initialize() -> void:
	GameState.records_path = "user://test_records_bgm.cfg"
	RunSave.path = "user://test_run_bgm.cfg"
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## 원본 wav의 16비트 표본 (처음 k개, 끝 k개)
func _edges(path: String, k: int) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	var b := f.get_buffer(f.get_length())
	var data := b.slice(44)
	var n := data.size() / 2
	var head := []
	var tail := []
	for i in k:
		head.append(data.decode_s16(i * 2) / 32768.0)
		tail.append(data.decode_s16((n - k + i) * 2) / 32768.0)
	return [head, tail, n]


func _run() -> void:
	var bgm: BgmManager = root.get_node("Bgm")
	_check(bgm != null and BgmManager.inst == bgm, "자동 로드 Bgm")
	_check(AudioServer.get_bus_index("Music") >= 0, "Music 버스")

	# ---- 곡 파일
	for t: String in SPEC:
		var s: AudioStreamWAV = bgm.stream_for(t)
		var bpm: int = SPEC[t][0]
		var bars: int = SPEC[t][1]
		var want := int(round(22050.0 * 60.0 / bpm / 4.0 * 16.0 * bars))
		_check(s != null and s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s 반복 재생" % t)
		var e := _edges("res://assets/audio/bgm/%s.wav" % t, 64)
		_check(int(e[2]) == want, "%s 길이 = %d마디 정확히 (%d / %d 표본)" % [t, bars, e[2], want])
		var head: Array = e[0]
		var tail: Array = e[1]
		var seam: float = absf(float(head[0]) - float(tail[63]))
		var typical := 0.0
		for i in 63:
			typical = maxf(typical, absf(float(head[i + 1]) - float(head[i])))
			typical = maxf(typical, absf(float(tail[i + 1]) - float(tail[i])))
		_check(seam <= typical * 1.5 + 0.01, "%s 이음매 매끄러움 (끝→처음 %.4f, 주변 최대 %.4f)" % [t, seam, typical])
		var peak := 0.0
		for v in head + tail:
			peak = maxf(peak, absf(float(v)))
		_check(peak <= 0.51, "%s 헤드룸 (최고점 -6dBFS 이하)" % t)

	# ---- 타이틀 → 대기실 곡
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await _frames(3)
	_check(bgm.current == "bgm_lobby", "타이틀: 대기실 곡 (%s)" % bgm.current)
	# 0.21.1 인트로를 보면 이야기 곡, 끝나면 다시 대기실 곡
	Story.no_save = true
	title.open_story()
	await _frames(3)
	_check(bgm.current == "bgm_story", "인트로: 이야기 곡 (%s)" % bgm.current)
	title._story.skip()
	await create_timer(0.5).timeout
	await _frames(3)
	_check(bgm.current == "bgm_lobby", "인트로 끝나면 대기실 곡으로 (%s)" % bgm.current)
	Story.no_save = false
	title.queue_free()
	await process_frame

	# ---- 판
	LevelUpScreen.auto_secs = 0.05
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in 5:
		await physics_frame
	await _frames(2)
	_check(bgm.current == "bgm_dungeon_early", "1층: 던전 곡 (%s)" % bgm.current)
	var drone_with := main.ambience._drone_db()
	_check(is_equal_approx(drone_with, Ambience.DRONE_DB - BgmManager.MUSIC_DRONE_DROP), "음악이 나오면 드론 %.0fdB" % drone_with)
	main._build_floor(4)
	await _frames(2)
	_check(bgm.current == "bgm_dungeon_deep", "4층: 심층 곡 (%s)" % bgm.current)
	main.phase = Main.Phase.BOSS
	await _frames(2)
	_check(bgm.current == "bgm_boss", "보스전: 보스 곡 (%s)" % bgm.current)
	main.phase = Main.Phase.CLEARED
	await _frames(2)
	_check(bgm.current == "bgm_dungeon_deep", "보스 처치 뒤: 층 곡으로 (%s)" % bgm.current)
	# 겹쳐 바꾸기가 끝나면 지금 곡만 들림
	await create_timer(1.8, true, false, true).timeout
	var act: AudioStreamPlayer = bgm._players[bgm._active]
	var other: AudioStreamPlayer = bgm._players[1 - bgm._active]
	_check(act.playing and absf(act.volume_db - BgmManager.BASE_DB["bgm_dungeon_deep"]) < 1.0, "겹쳐 바꾼 뒤 음량 %.1fdB" % act.volume_db)
	_check(not other.playing, "앞 곡은 멈춤")
	_check(act.playback_type == AudioServer.PLAYBACK_TYPE_STREAM and other.playback_type == AudioServer.PLAYBACK_TYPE_STREAM,
		"웹에서도 Music 버스·로우패스가 먹게 스트림 재생")

	# ---- 위기: 심장박동 → 먹먹하게
	main.spawner.enabled = false  # 위기 중에 적에게 죽지 않게
	main.enemies.clear()
	main.player.hp = main.player.max_hp() * 0.1
	await create_timer(1.2, true, false, true).timeout
	_check(main.ambience.heartbeat_on and bgm.mood == "danger", "위기: 분위기 danger (%s)" % bgm.mood)
	_check(bgm._lowpass.cutoff_hz < 3000.0 and act.volume_db < BgmManager.BASE_DB["bgm_dungeon_deep"] - 2.0,
		"위기: 로우패스 %.0fHz · 음량 %.1fdB" % [bgm._lowpass.cutoff_hz, act.volume_db])
	main.player.hp = main.player.max_hp()
	await create_timer(1.5, true, false, true).timeout
	_check(bgm.mood == "normal" and bgm._lowpass.cutoff_hz > 10000.0, "회복하면 다시 맑게 (%.0fHz)" % bgm._lowpass.cutoff_hz)

	# ---- 일시정지
	paused = true
	await _frames(30)
	_check(bgm.mood == "paused" and bgm._lowpass.cutoff_hz < 12000.0, "일시정지: 살짝 먹먹 (%.0fHz)" % bgm._lowpass.cutoff_hz)
	paused = false

	# ---- 소리 끔
	Sfx.muted = true
	await _frames(2)
	_check(act.volume_db <= -79.0 and BgmManager.drone_drop() == 0.0, "소리 끔: 음악도 끔")
	Sfx.muted = false
	await _frames(2)
	_check(act.volume_db > -30.0, "소리 켬: 다시 들림")

	# ---- 패배
	main.player.dead = true
	await create_timer(1.5, true, false, true).timeout
	_check(bgm.mood == "defeat" and act.pitch_scale < 0.97 and bgm._lowpass.cutoff_hz < 2000.0,
		"쓰러짐: 어둡고 느리게 (음높이 %.2f, %.0fHz)" % [act.pitch_scale, bgm._lowpass.cutoff_hz])
	main.player.dead = false

	# ---- 강제로 끄기
	BgmManager.force = "none"
	await _frames(2)
	_check(bgm.current == "", "force=none: 음악 끔")
	BgmManager.force = ""
	main.queue_free()
	await process_frame
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
