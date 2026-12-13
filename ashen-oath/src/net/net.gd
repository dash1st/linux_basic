class_name Net
extends Node
## 2인 협동 연결. 자동 로드 노드 이름은 "NetLink"(/root/NetLink), 코드에서는 Net.inst로 쓴다
## (자동 로드 이름을 전역 이름으로 쓰면 테스트 스크립트(-s)에서 컴파일이 안 돼서).
## 구조: PC가 중계 서버(헤드리스 Godot, tools/net/relay.gd)를 돌리고, 휴대폰 브라우저 두 대가 웹소켓으로 접속한다.
## 브라우저는 서버가 될 수 없어서, 서버는 중계만 하고 판은 손님들끼리 주고받는다 (방장 = 먼저 들어온 사람).
## RPC는 모두 이 노드(/root/NetLink)에 둔다 — 중계 서버에는 게임 화면이 없어 다른 노드 경로가 없기 때문.
##
## 1단계: 대기실(접속·직업·방장 시작) + 각자 자기 캐릭터 위치를 보내 서로 보이기.
##
## 0.20.5 같은 와이파이 (중계 서버 없이): 방장 기기(PC·안드로이드 앱 — 브라우저는 서버가 될 수 없다)가 직접
## 웹소켓 서버(번호 1)가 되고 플레이어도 된다 (lan_host). 중계 서버가 하던 대기실·시작·나감 처리를 방장이 그대로 하고,
## 손님끼리 오가는 RPC는 Godot 서버 중계(server_relay)가 넘긴다. 손님은 초대 코드(LanCode)로 방장 주소를 찾는다.

signal players_changed
signal game_started
signal state_received(peer_id: int, data: Dictionary)
signal peer_left(peer_id: int)
## 판 중에 누가 다시 들어옴 (방장 화면: 동료를 다시 만든다)
signal peer_joined(peer_id: int)
## 판 중에 방장이 나감 (손님은 판을 이어갈 수 없다 — 판은 방장 화면에서 돌아가므로)
signal host_left
## "connecting" / "connected" / "failed" / "closed"
signal status_changed(status: String)
## 판 중 사건 (2단계~): 적 상태·피해·패링·경험치·카드 고르기 등. kind별 args는 CoopSync 참고
signal event(from_id: int, kind: String, args: Array)

## 자동 로드된 하나뿐인 연결 노드
static var inst: Net

const PORT := 8061
## https 페이지에서는 같은 주소의 이 경로로 (Tailscale serve가 중계 서버로 넘긴다)
const WSS_PATH := "/mp"
const MAX_PLAYERS := 6
## 같은 와이파이 방장이 여는 포트
const LAN_PORT := 8062
## 중계 서버가 받는 최대 인원 (테스트는 줄여서 "가득"을 만든다)
var max_players := MAX_PLAYERS
## 살아 있음 신호 간격 / 이만큼 아무 소식이 없으면 중계 서버가 내보낸다 (휴대폰 화면이 꺼지거나 탭이 잠들면
## 웹소켓이 Tailscale 중계 뒤에서 닫히지 않고 남아, 방이 "가득 참"으로 막히던 문제)
const HEARTBEAT := 2.0
const TIMEOUT := 20.0
## 방이 가득일 때 이만큼 조용한 사람은 바로 내보내고 새 사람을 받는다
const STALE_ON_JOIN := 6.0

## 협동 판 진행 중
var active := false
var is_relay := false
## 같은 와이파이 방장 (서버이면서 플레이어)
var lan_host := false
var status := "closed"
## peer_id → {"hero": 직업 id, "name": 이름}
var players := {}
var host_id := 0
var seed_value := 0
## 중계 서버: 판이 진행 중인가 (중간에 다시 들어오면 바로 판으로), 사람마다 마지막 소식 시각(ms)
var game_on := false
var _seen := {}
## 살아 있음 신호를 보내는 사람 (0.18.1부터). 예전 단계 빌드는 신호가 없어 시간 초과로 내보내지 않는다
var _hb_ok := {}
var _hb_t := 0.0
## 시간 초과 (테스트에서 줄일 수 있게)
var timeout_s := TIMEOUT


func _enter_tree() -> void:
	inst = self
	process_mode = Node.PROCESS_MODE_ALWAYS  # 카드 고르기 등으로 판이 멈춰도 살아 있음 신호는 계속


func my_id() -> int:
	return multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0


func is_host() -> bool:
	return my_id() != 0 and my_id() == host_id


func connected() -> bool:
	return status == "connected"


## 순서: 방장이 P1, 나머지는 들어온 순서 (번호·시작 자리)
func order() -> Array:
	var ids: Array = players.keys()
	ids.sort()
	if ids.has(host_id):
		ids.erase(host_id)
		ids.push_front(host_id)
	return ids


## 다른 플레이어들 (나 빼고)
func others() -> Array:
	return players.keys().filter(func(id): return id != my_id())


## 접속할 기본 주소: 웹이면 페이지 주소에서, 아니면 이 PC
static func default_url() -> String:
	if OS.has_feature("web"):
		var proto: String = str(JavaScriptBridge.eval("location.protocol"))
		var host: String = str(JavaScriptBridge.eval("location.hostname"))
		if proto == "https:":
			return "wss://%s%s" % [host, WSS_PATH]
		return "ws://%s:%d" % [host, PORT]
	return "ws://127.0.0.1:%d" % PORT


# ─── 중계 서버 ───

func start_relay(port: int = PORT) -> int:
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_server(port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	is_relay = true
	_set_status("connected")
	if not multiplayer.peer_disconnected.is_connected(_on_relay_peer_left):
		multiplayer.peer_disconnected.connect(_on_relay_peer_left)
	return OK


## 같은 와이파이: 이 기기가 방을 연다 (서버 + 방장 플레이어). 웹에서는 안 된다
func host_lan(hero: String, nick: String = "", port: int = LAN_PORT) -> int:
	leave()
	if OS.has_feature("web"):
		_set_status("failed")
		return ERR_UNAVAILABLE
	var err := start_relay(port)
	if err != OK:
		_set_status("failed")
		return err
	lan_host = true
	game_on = false
	players.clear()
	players[my_id()] = {"hero": hero, "name": nick}
	host_id = my_id()
	players_changed.emit()
	return OK


## 같은 와이파이 방장: 나에게는 RPC 대신 바로 부른다 (call_local이 아닌 RPC는 나 자신에게 보낼 수 없다)
func _is_me(pid: int) -> bool:
	return lan_host and pid == my_id()


func _on_relay_peer_left(id: int) -> void:
	_seen.erase(id)
	_hb_ok.erase(id)
	if not players.has(id):
		return  # 이미 내보냄 (시간 초과 → 끊김 신호가 뒤늦게 또 옴)
	players.erase(id)
	if host_id == id:
		host_id = players.keys().min() if not players.is_empty() else 0
	if lan_host:
		host_id = my_id()
	if players.is_empty():
		game_on = false  # 모두 나가면 방도 없어진다 (다음 사람은 새 대기실)
		host_id = 0
	for pid in players:
		if _is_me(pid):
			_left(id)
		else:
			_left.rpc_id(pid, id)  # 남은 사람에게만 (끊기는 사람에게 보내면 오류)
	_broadcast_lobby()


## 중계 서버: 소식이 끊긴 사람 내보내기
func _kick(id: int) -> void:
	_on_relay_peer_left(id)  # 남은 사람에게 먼저 알리고
	var peer := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if peer != null:
		peer.disconnect_peer(id)


func _touch() -> void:
	if is_relay:
		_seen[multiplayer.get_remote_sender_id()] = Time.get_ticks_msec()


func _process(delta: float) -> void:
	_hb_t -= delta
	if _hb_t > 0.0:
		return
	_hb_t = HEARTBEAT if not is_relay else 1.0
	if is_relay:
		var now := Time.get_ticks_msec()
		for id in players.keys():
			if _hb_ok.has(id) and now - int(_seen.get(id, now)) > timeout_s * 1000.0:
				print("소식 없음 → 내보냄 %d" % id)
				_kick(id)
	elif connected() and multiplayer.has_multiplayer_peer():
		_hb.rpc_id(1)


@rpc("any_peer", "unreliable")
func _hb() -> void:
	_touch()
	if is_relay:
		_hb_ok[multiplayer.get_remote_sender_id()] = true


@rpc("any_peer", "reliable")
func _register(hero: String, nick: String) -> void:
	if not is_relay:
		return
	var id := multiplayer.get_remote_sender_id()
	_touch()
	if players.size() >= max_players and not players.has(id):
		# 가득이면 조용한 사람(잠든 휴대폰)부터 정리
		var now := Time.get_ticks_msec()
		for old in players.keys():
			if _hb_ok.has(old) and now - int(_seen.get(old, 0)) > STALE_ON_JOIN * 1000.0:
				print("가득 — 조용한 사람 내보냄 %d" % old)
				_kick(old)
	if players.size() >= max_players and not players.has(id):
		_full.rpc_id(id)
		return
	var rejoin := game_on and not players.has(id)
	players[id] = {"hero": hero, "name": nick}
	if host_id == 0 or not players.has(host_id):
		host_id = id
	_broadcast_lobby()
	if rejoin:
		# 판 진행 중에 들어옴 → 바로 그 판으로 (방장이 층을 알려 준다)
		_begin.rpc_id(id, players, host_id, seed_value)
		_joined.rpc(id)
		if lan_host:
			_joined(id)


@rpc("any_peer", "reliable")
func _start_request() -> void:
	_touch()
	if is_relay and multiplayer.get_remote_sender_id() == host_id:
		_do_start()


func _do_start() -> void:
	seed_value = randi()
	game_on = true
	for pid in players:
		if _is_me(pid):
			_begin(players.duplicate(), host_id, seed_value)
		else:
			_begin.rpc_id(pid, players, host_id, seed_value)  # 방이 가득이라 못 들어온 사람은 빼고


func _broadcast_lobby() -> void:
	for pid in players:
		if _is_me(pid):
			_lobby(players.duplicate(), host_id)
		else:
			_lobby.rpc_id(pid, players, host_id)


# ─── 손님 (휴대폰) ───

func join(url: String, hero: String, nick: String = "") -> int:
	leave()
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_client(url)
	if err != OK:
		_set_status("failed")
		return err
	multiplayer.multiplayer_peer = peer
	_set_status("connecting")
	multiplayer.connected_to_server.connect(func():
		_set_status("connected")
		_hb.rpc_id(1)  # 바로 한 번 (중계 서버가 "신호 보내는 판"으로 알게)
		_hb_t = HEARTBEAT
		_register.rpc_id(1, hero, nick), CONNECT_ONE_SHOT)
	multiplayer.connection_failed.connect(func(): _set_status("failed"), CONNECT_ONE_SHOT)
	multiplayer.server_disconnected.connect(func():
		active = false
		_set_status("closed"), CONNECT_ONE_SHOT)
	return OK


func leave() -> void:
	active = false
	players.clear()
	host_id = 0
	if lan_host:
		# 같은 와이파이 방장: 서버를 닫는다 (손님들은 "방장이 나갔다")
		lan_host = false
		is_relay = false
		game_on = false
		_seen.clear()
		_hb_ok.clear()
		if multiplayer.peer_disconnected.is_connected(_on_relay_peer_left):
			multiplayer.peer_disconnected.disconnect(_on_relay_peer_left)
		if multiplayer.has_multiplayer_peer():
			multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	elif multiplayer.has_multiplayer_peer() and not is_relay:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for c in multiplayer.connected_to_server.get_connections():
		multiplayer.connected_to_server.disconnect(c.callable)
	for c in multiplayer.connection_failed.get_connections():
		multiplayer.connection_failed.disconnect(c.callable)
	for c in multiplayer.server_disconnected.get_connections():
		multiplayer.server_disconnected.disconnect(c.callable)
	if status != "closed":
		_set_status("closed")


## 대기실에서 직업을 바꿨을 때
func set_hero(hero: String) -> void:
	if lan_host:
		if players.has(my_id()):
			players[my_id()]["hero"] = hero
		_broadcast_lobby()
	elif connected():
		_register.rpc_id(1, hero, "")


func request_start() -> void:
	if lan_host:
		_do_start()
	elif is_host():
		_start_request.rpc_id(1)


@rpc("authority", "reliable")
func _lobby(p: Dictionary, h: int) -> void:
	players = p
	host_id = h
	players_changed.emit()


@rpc("authority", "reliable")
func _begin(p: Dictionary, h: int, s: int) -> void:
	players = p
	host_id = h
	seed_value = s
	active = true
	game_started.emit()


@rpc("authority", "reliable")
func _left(id: int) -> void:
	var was_host := id == host_id
	players.erase(id)
	peer_left.emit(id)
	if was_host and active:
		host_left.emit()


@rpc("authority", "reliable")
func _joined(id: int) -> void:
	if id != my_id() and active:
		peer_joined.emit(id)


@rpc("authority", "reliable")
func _full() -> void:
	_set_status("full")


# ─── 0.20.6 밀림 막기 ───
# 웹소켓(TCP)은 "빠져도 되는" 것도 버리지 않고 줄을 세운다. 4~5명이면 느린 휴대폰 쪽 줄에 옛 적 위치가 쌓여
# 몇 초 늦게 한꺼번에 도착 → 적이 멈췄다가 순간이동, 움직이던 적이 갑자기 죽음. 그래서 자주 보내는 것
# (적 상태 snap · 캐릭터 상태 · 무기 act)은 받을 사람 쪽 보낼 줄이 BACKLOG 바이트를 넘으면 이번 것은 건너뛴다
# (다음 것이 더 새것). 모두에게 보내는 것은 중계 서버(또는 같은 와이파이 방장)가 한 사람씩 줄을 보고 나눠 준다.
const BACKLOG := 12000
## 건너뛴 수 (통계·테스트)
var skipped := 0
## 보낸 바이트 어림 (snap만, 통계)
var snap_bytes := 0


## 이 사람에게 아직 못 보내고 쌓인 바이트 (모르면 0)
func backlog(pid: int) -> int:
	var mp := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if mp == null or pid == my_id():
		return 0
	if is_relay and not players.has(pid):
		return 0
	var wp := mp.get_peer(pid)
	return wp.get_current_outbound_buffered_amount() if wp != null else 0


## 판 중 사건 보내기. to = 0이면 모두에게 (중계 서버가 넘겨줌)
func send(to: int, kind: String, args: Array = [], reliable: bool = true) -> void:
	if not (active and connected()) or (is_relay and not lan_host) or to == my_id():
		return
	if reliable:
		if to == 0:
			_ev.rpc(kind, args)
		else:
			_ev.rpc_id(to, kind, args)
		return
	_send_fast(to, kind, args)


## 빠져도 되는 것: 줄이 밀려 있으면 건너뜀
func _send_fast(to: int, kind: String, args: Array) -> void:
	if lan_host:
		if to == 0:
			_fan_out(my_id(), kind, args)
		elif backlog(to) <= BACKLOG:
			_evf.rpc_id(to, my_id(), kind, args)
		else:
			skipped += 1
		return
	if backlog(1) > BACKLOG:
		skipped += 1  # 내 쪽 줄부터 밀림 (내 인터넷이 느림)
		return
	if to == 0:
		_fan.rpc_id(1, kind, args)
	else:
		_evu.rpc_id(to, kind, args)


## 중계 서버(또는 같은 와이파이 방장): 보낸 사람 빼고 한 사람씩, 줄이 밀린 사람은 건너뜀
func _fan_out(from: int, kind: String, args: Array) -> void:
	for pid in players:
		if pid == from or pid == my_id():
			continue
		if backlog(pid) > BACKLOG:
			skipped += 1
			continue
		_evf.rpc_id(pid, from, kind, args)


@rpc("any_peer", "unreliable_ordered")
func _fan(kind: String, args: Array) -> void:
	_touch()
	if not is_relay:
		return
	var from := multiplayer.get_remote_sender_id()
	_fan_out(from, kind, args)
	if lan_host:
		_deliver(from, kind, args)


@rpc("authority", "unreliable_ordered")
func _evf(from: int, kind: String, args: Array) -> void:
	_deliver(from, kind, args)


func _deliver(from: int, kind: String, args: Array) -> void:
	if kind == "__state":
		state_received.emit(from, args[0])
	else:
		event.emit(from, kind, args)


## 손님 → 방장: 내 공격이 이 적을 맞혔다
func send_hit(id: int, amount: float, dir: Vector2, force: float, crit: bool, elem: String) -> void:
	send(host_id, "hit", [id, amount, dir, force, crit, elem])


## 손님 → 방장: 이 적을 기절시켰다 (패링·함성 등)
func send_stun(id: int, seconds: float) -> void:
	send(host_id, "stun", [id, seconds])


@rpc("any_peer", "reliable")
func _ev(kind: String, args: Array) -> void:
	_touch()
	if not is_relay or lan_host:
		event.emit(multiplayer.get_remote_sender_id(), kind, args)


@rpc("any_peer", "unreliable_ordered")
func _evu(kind: String, args: Array) -> void:
	_touch()
	if not is_relay or lan_host:
		event.emit(multiplayer.get_remote_sender_id(), kind, args)


## 내 캐릭터 상태를 모두에게 (중계 서버가 다른 손님에게 넘겨준다)
func send_state(data: Dictionary) -> void:
	if active and connected():
		_send_fast(0, "__state", [data])


@rpc("any_peer", "unreliable_ordered")
func _state(data: Dictionary) -> void:
	_touch()
	if is_relay and not lan_host:
		return
	state_received.emit(multiplayer.get_remote_sender_id(), data)


func _set_status(s: String) -> void:
	status = s
	status_changed.emit(s)
