class_name Net
extends Node
## 2인 협동 연결. 자동 로드 노드 이름은 "NetLink"(/root/NetLink), 코드에서는 Net.inst로 쓴다
## (자동 로드 이름을 전역 이름으로 쓰면 테스트 스크립트(-s)에서 컴파일이 안 돼서).
## 구조: PC가 중계 서버(헤드리스 Godot, tools/net/relay.gd)를 돌리고, 휴대폰 브라우저 두 대가 웹소켓으로 접속한다.
## 브라우저는 서버가 될 수 없어서, 서버는 중계만 하고 판은 손님들끼리 주고받는다 (방장 = 먼저 들어온 사람).
## RPC는 모두 이 노드(/root/NetLink)에 둔다 — 중계 서버에는 게임 화면이 없어 다른 노드 경로가 없기 때문.
##
## 1단계: 대기실(접속·직업·방장 시작) + 각자 자기 캐릭터 위치를 보내 서로 보이기.

signal players_changed
signal game_started
signal state_received(peer_id: int, data: Dictionary)
signal peer_left(peer_id: int)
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
const MAX_PLAYERS := 2

## 협동 판 진행 중
var active := false
var is_relay := false
var status := "closed"
## peer_id → {"hero": 직업 id, "name": 이름}
var players := {}
var host_id := 0
var seed_value := 0


func _enter_tree() -> void:
	inst = self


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
	multiplayer.peer_disconnected.connect(_on_relay_peer_left)
	return OK


func _on_relay_peer_left(id: int) -> void:
	players.erase(id)
	if host_id == id:
		host_id = players.keys().min() if not players.is_empty() else 0
	_left.rpc(id)
	_broadcast_lobby()


@rpc("any_peer", "reliable")
func _register(hero: String, nick: String) -> void:
	if not is_relay:
		return
	var id := multiplayer.get_remote_sender_id()
	if players.size() >= MAX_PLAYERS and not players.has(id):
		_full.rpc_id(id)
		return
	players[id] = {"hero": hero, "name": nick}
	if host_id == 0 or not players.has(host_id):
		host_id = id
	_broadcast_lobby()


@rpc("any_peer", "reliable")
func _start_request() -> void:
	if is_relay and multiplayer.get_remote_sender_id() == host_id:
		_begin.rpc(players, host_id, randi())


func _broadcast_lobby() -> void:
	_lobby.rpc(players, host_id)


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
	if multiplayer.has_multiplayer_peer() and not is_relay:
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
	if connected():
		_register.rpc_id(1, hero, "")


func request_start() -> void:
	if is_host():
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
func _full() -> void:
	_set_status("full")


## 판 중 사건 보내기. to = 0이면 모두에게 (중계 서버가 넘겨줌)
func send(to: int, kind: String, args: Array = [], reliable: bool = true) -> void:
	if not (active and connected()) or is_relay or to == my_id():
		return
	if reliable:
		if to == 0:
			_ev.rpc(kind, args)
		else:
			_ev.rpc_id(to, kind, args)
	else:
		if to == 0:
			_evu.rpc(kind, args)
		else:
			_evu.rpc_id(to, kind, args)


## 손님 → 방장: 내 공격이 이 적을 맞혔다
func send_hit(id: int, amount: float, dir: Vector2, force: float, crit: bool, elem: String) -> void:
	send(host_id, "hit", [id, amount, dir, force, crit, elem])


## 손님 → 방장: 이 적을 기절시켰다 (패링·함성 등)
func send_stun(id: int, seconds: float) -> void:
	send(host_id, "stun", [id, seconds])


@rpc("any_peer", "reliable")
func _ev(kind: String, args: Array) -> void:
	if not is_relay:
		event.emit(multiplayer.get_remote_sender_id(), kind, args)


@rpc("any_peer", "unreliable_ordered")
func _evu(kind: String, args: Array) -> void:
	if not is_relay:
		event.emit(multiplayer.get_remote_sender_id(), kind, args)


## 내 캐릭터 상태를 모두에게 (중계 서버가 다른 손님에게 넘겨준다)
func send_state(data: Dictionary) -> void:
	if active and connected():
		_state.rpc(data)


@rpc("any_peer", "unreliable_ordered")
func _state(data: Dictionary) -> void:
	if is_relay:
		return
	state_received.emit(multiplayer.get_remote_sender_id(), data)


func _set_status(s: String) -> void:
	status = s
	status_changed.emit(s)
