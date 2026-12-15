extends SceneTree
## 0.20.15 안드로이드 뒤로 가기: 타이틀 첫 화면에서만 앱 종료, 대기실은 닫힘, 판 중엔 일시정지. PC 대기실은 중계 서버 그대로

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print(("ok: " if ok else "FAIL: ") + what)
	if not ok:
		_fails += 1


func _initialize() -> void:
	GameState.records_path = "user://test_records_androidback.cfg"
	RunSave.path = "user://test_run_android_back.cfg"
	_run.call_deferred()


func _back() -> void:
	root.get_node("PlatformSetup")._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	for i in 4:
		await process_frame


func _run() -> void:
	_check(not ProjectSettings.get_setting("application/config/quit_on_go_back", true), "뒤로 가기로 바로 꺼지지 않음 (quit_on_go_back 끔)")
	_check(not LobbyScreen.app_lan_only(), "PC는 대기실이 중계 서버 그대로")
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	for i in 3:
		await process_frame
	_check(root.get_node("PlatformSetup").back_quits(title), "타이틀 첫 화면: 뒤로 가기 = 앱 종료")
	title.open_lobby()
	await process_frame
	_check(title._lobby != null and not root.get_node("PlatformSetup").back_quits(title), "대기실이 열려 있으면 종료 안 함")
	await _back()
	await process_frame
	_check(title._lobby == null or not is_instance_valid(title._lobby), "뒤로 가기 = 대기실 닫기")
	# 앱 대기실: 중계 서버에 붙지 않고 바로 같은 와이파이, 거기서 뒤로 = 대기실 닫기
	LobbyScreen.force_app = true
	title.open_lobby()
	await process_frame
	var lb: LobbyScreen = title._lobby
	_check(lb != null and lb._lan_panel != null and Net.inst.status != "connecting", "앱 대기실: 바로 같은 와이파이 (중계 서버 접속 안 함, %s)" % Net.inst.status)
	await _back()
	await process_frame
	_check(title._lobby == null or not is_instance_valid(title._lobby), "앱: 같은 와이파이 창에서 뒤로 = 대기실 닫기")
	LobbyScreen.force_app = false
	title.queue_free()
	await process_frame

	LevelUpScreen.auto_secs = 0.05
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in 5:
		await physics_frame
	_check(not root.get_node("PlatformSetup").back_quits(main), "판 중: 종료 안 함")
	await _back()
	_check(main.pause_menu.is_open(), "판 중 뒤로 가기 = 일시정지")
	main.queue_free()
	await process_frame
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
