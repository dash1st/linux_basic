extends SceneTree
## 2인 협동 중계 서버. PC에서 창 없이 돌린다:
##   godot --headless --path . -s res://tools/net/relay.gd -- [포트]
## 휴대폰은 같은 주소의 웹소켓으로 접속 (Net.default_url). 판은 손님끼리 주고받고, 여기서는 넘겨주기만 한다.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var port := int(args[0]) if args.size() > 0 else 8061
	var net: Node = root.get_node_or_null("NetLink")
	if net == null:
		push_error("NetLink 자동 로드가 없다")
		quit(1)
		return
	if args.size() > 1:
		net.timeout_s = float(args[1])  # 테스트: 소식 없음 시간 초과를 짧게
	if args.size() > 2:
		net.max_players = int(args[2])  # 테스트: 최대 인원을 줄여 "가득"을 만든다
	var err: int = net.start_relay(port)
	if err != OK:
		print("중계 서버 시작 실패 (포트 %d, 오류 %d)" % [port, err])
		quit(1)
		return
	print("중계 서버: ws://0.0.0.0:%d" % port)
	net.multiplayer.peer_connected.connect(func(id): print("접속 %d" % id))
	net.multiplayer.peer_disconnected.connect(func(id): print("나감 %d" % id))
