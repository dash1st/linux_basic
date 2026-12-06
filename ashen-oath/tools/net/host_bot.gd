extends SceneTree
## 혼자 협동을 시험할 때 쓰는 방장 대신(창 없음). 중계 서버에 방장으로 들어가 두 번째 사람이 오면 바로 시작하고,
## 가만히 서서 판을 계산한다 (무적). 브라우저·휴대폰으로 손님 화면을 볼 수 있다.
##   godot --headless --path . -s res://tools/net/host_bot.gd -- [중계 주소] [초]
## 예: ... -- ws://127.0.0.1:8061 120


func _initialize() -> void:
	GameState.records_path = "user://host_bot_records.cfg"
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var url := args[0] if args.size() > 0 else "ws://127.0.0.1:8061"
	var seconds := float(args[1]) if args.size() > 1 else 120.0
	var net := Net.inst
	net.join(url, "knight")
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	print("방장 대신: %s 접속, 손님을 기다림" % url)
	while not started[0]:
		if net.players.size() >= 2 and net.is_host():
			net.request_start()
			await create_timer(1.0).timeout
		await create_timer(0.2).timeout
	print("판 시작")
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var t := 0.0
	while t < seconds and net.active:
		main.player.hp = main.player.max_hp()
		if main.level_up.visible:
			main.level_up._pick(0)
		await create_timer(0.1, true, false, true).timeout
		t += 0.1
	print("끝")
	net.leave()
	quit()
