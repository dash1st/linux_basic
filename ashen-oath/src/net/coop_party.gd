class_name CoopParty
extends Node
## 협동 2~4명 (0.19): 동료 여럿을 다루는 일 — Main에서 떼어 냄.
## - 동료 칸(왼쪽 위에 한 사람씩 쌓음), 함께 효과 대상
## - 쓰러진 동료(누가 쓰러졌나), 가까이 서서 일으키기, 모두 쓰러지면 판 끝(방장이 정함)
## - 성직자: 치료·방패는 범위 안 동료 모두, 기적은 쓰러진 동료 모두 일으킴
## - 카드 고르는 사람 (한 명이라도 고르는 중이면 모두 멈춤)
## - 쓰러져 있는 동안 관전 (Spectate)

const REVIVE_TIME := 2.5
const REVIVE_RANGE := 26.0
const PANEL_STEP := 36.0
const PANEL_STEP_TIGHT := 31.0
## 사람이 한 명 늘 때마다 적 체력 +45%, 생성 +20% (0.20.4: 예전엔 둘 다 +40%라 4명이면 적 수가 2.2배 —
## 저사양 휴대폰이 못 버텼다. 수는 덜 늘리고 대신 더 단단하게)
const SCALE_PER := 0.45
const SPAWN_PER := 0.2
## 이만큼 넘게 "고르는 중"이면 무시 (휴대폰이 잠들어 연결만 남은 사람 때문에 모두 멈추지 않게)
const CHOOSE_MAX := 45.0

var main: Main
## 쓰러진 동료 (번호 → true)
var downed := {}
## 카드 고르는 동료 (번호 → true)
var choosing := {}
var panels := {}
## 동료가 보낸 통계 요약 (번호 → {층(판 전체는 0): 요약})
var summaries := {}
var spectate: Spectate
var _revive_t := 0.0
var _revive_id := 0
## 쓰러져 있는 동안 받은 나눔 경험치 (일어나면 한꺼번에 — 관전 중에 카드가 뜨지 않게)
var xp_bank := 0.0


## 적 체력 배율
static func scale_for(players: int) -> float:
	return 1.0 + SCALE_PER * maxi(players - 1, 0)


## 적 생성 속도 배율
static func spawn_scale_for(players: int) -> float:
	return 1.0 + SPAWN_PER * maxi(players - 1, 0)


## 층 시작 자리: 사람 수에 맞춰 가운데 둘레로 나란히 (2명이면 예전처럼 -16, +16)
static func slot(id: int) -> Vector2:
	var ids: Array = Net.inst.order()
	return Vector2(32 * maxi(ids.find(id), 0) - 16 * (ids.size() - 1), 0)


func setup(m: Main) -> void:
	main = m
	name = "CoopParty"
	process_mode = Node.PROCESS_MODE_ALWAYS


var _hold_check := 0.0
var _was_choosing := false


## 멈춤 다시 보기: 오래 고르는 사람이 무시되기 시작하면 바로 풀리게 (0.5초마다)
func _process(delta: float) -> void:
	if xp_bank > 0.0 and not main.downed and not main.player.dead:
		var a := xp_bank
		xp_bank = 0.0
		main.add_xp(a)
	_hold_check -= delta
	if _hold_check > 0.0:
		return
	_hold_check = 0.5
	var now := any_choosing()
	if now != _was_choosing:
		_was_choosing = now
		main.coop_update_hold()


## 지금 카드·상점 등으로 고르는 동료 번호들 (나간 사람·너무 오래된 것은 뺌)
func choosing_ids() -> Array:
	var out := []
	var t := Time.get_ticks_msec()
	for id in choosing:
		if main.remotes.has(id) and t - int(choosing[id]) < CHOOSE_MAX * 1000.0:
			out.append(id)
	return out


## 화면에 쓰는 이름 "P2"
static func tag(id: int) -> String:
	return "P%d" % (Net.inst.order().find(id) + 1)


## 살아 있는 동료 노드들
func partners() -> Array:
	var out := []
	for p in main.remotes.values():
		if is_instance_valid(p):
			out.append(p)
	return out


func id_of(p: Node2D) -> int:
	var k: Variant = main.remotes.find_key(p)
	return int(k) if k != null else 0


## 동료 칸·함께 효과를 지금 동료들로 다시 맞춤 (들어오고 나갈 때)
func rebuild_ui() -> void:
	for id in panels.keys():
		if not main.remotes.has(id) and is_instance_valid(panels[id]):
			panels[id].queue_free()
	var keep := {}
	var ids: Array = Net.inst.order()
	var row := 0
	var step := PANEL_STEP if ids.size() <= 4 else PANEL_STEP_TIGHT  # 5~6명: 동료 칸 5개가 화면 아래로 넘치지 않게
	for id in ids:
		if not main.remotes.has(id) or not is_instance_valid(main.remotes[id]):
			continue
		var pn: PartnerPanel = panels.get(id)
		if pn == null or not is_instance_valid(pn):
			pn = PartnerPanel.new()
			pn.name = "PartnerPanel%d" % id
			main.hud.add_child(pn)
			pn.setup(main, main.remotes[id], "P%d" % (ids.find(id) + 1), id)
		UiKit.place(pn, Vector2(0, 0), Vector2(6, 44 + step * row), Vector2(110, 30))
		keep[id] = pn
		row += 1
	panels = keep
	main.partner_panel = panels.values()[0] if not panels.is_empty() else null
	if not is_instance_valid(main.bond):
		main.bond = BondLink.new()
		main.bond.name = "BondLink"
		main.bond.me = main.player
		main.floor_layer.add_child(main.bond)
	main.bond.partners = partners()


## 0.20.5: 사람 수가 바뀌면(나감·다시 들어옴·연결 끊김) 적 체력·생성 배율을 지금 인원에 맞춘다 (방장 화면만).
## 전엔 처음 인원 그대로라, 다 나가고 혼자 남아도 6명 몫의 적이 나왔다
func rescale() -> void:
	if main.coop == null or not main.coop.host:
		return
	var n := Net.inst.players.size() if Net.inst.active else 1
	var hp := scale_for(n)
	var pm := spawn_scale_for(n)
	var sp := main.spawner
	if sp.party_hp > 0.0:
		main.enemies.hp_mult *= hp / sp.party_hp
	if sp.party_mult > 0.0:
		sp.rate_mult *= pm / sp.party_mult
	sp.party_hp = hp
	sp.party_mult = pm
	if main.perf != null:
		main.perf.refresh_cap()


## 0.20.5: 판 도중 중계 서버와 연결이 끊김 (피드백 "다들 나가고 혼자 하다 보니 갑자기 보석·자석이 나왔다" —
## 전엔 아무 말 없이 혼자 하기 규칙으로 바뀌었다). 방장: 동료를 지우고 "혼자 하기로 이어감"을 크게 알림.
## 손님: 판이 방장 화면에서 돌아가므로 이어갈 수 없다 → 알리고 타이틀로
var _gone := false


func on_disconnected() -> void:
	if _gone or main.coop == null:
		return
	_gone = true
	if not main.coop.host:
		main._on_host_left()
		return
	for id in main.remotes.keys():
		main._on_peer_left(id)
	Net.inst.players.clear()
	rescale()
	choosing.clear()
	main.coop_update_hold()
	main.screen_fx.cutin("연결이 끊겼다 — 혼자 하기로 이어감", Color("ffb36b"), 1.6)


func on_left(id: int) -> void:
	downed.erase(id)
	choosing.erase(id)
	rebuild_ui()
	if spectate != null:
		spectate.on_partner_gone()
	check_all_down()


# ─── 쓰러짐·일으키기 ───

func on_downed(id: int) -> void:
	downed[id] = true
	# 상태(체력) 갱신보다 먼저 올 수 있어 대역도 바로 쓰러뜨린다 (적이 더는 안 노리게)
	if main.remotes.get(id) is ProxyPlayer:
		var pp: ProxyPlayer = main.remotes[id]
		pp.dead = true
		pp.hp = 0.0
	check_all_down()


func on_revived(id: int) -> void:
	downed.erase(id)


func any_downed() -> bool:
	return not downed.is_empty()


## 방장: 나와 동료 모두 쓰러졌으면 판 끝
func check_all_down() -> void:
	if not main.downed or main.is_coop_guest():
		return
	for id in main.remotes:
		if not downed.has(id):
			return
	Net.inst.send(0, "gameover", [])
	main.coop_game_over()


## 매 프레임: 쓰러진 동료 옆에 REVIVE_TIME초 서 있으면 일으킨다 (가장 가까운 한 명)
func tick(delta: float) -> void:
	if downed.is_empty() or main.player.dead:
		_revive_t = 0.0
		return
	var best: Node2D = null
	var best_id := 0
	var best_d := REVIVE_RANGE
	for id in downed:
		var r: Node2D = main.remotes.get(id)
		if r == null or not is_instance_valid(r):
			continue
		var d := r.global_position.distance_to(main.player.global_position)
		if d <= best_d:
			best_d = d
			best = r
			best_id = id
	if best == null:
		_revive_t = maxf(0.0, _revive_t - delta)
		return
	if best_id != _revive_id:
		_revive_id = best_id
		_revive_t = 0.0
	_revive_t += delta
	if int(_revive_t * 10.0) % 5 == 0:
		Fx.text(main.fx_layer, best.global_position - Vector2(0, 30), "일으키는 중 %d%%" % int(_revive_t / REVIVE_TIME * 100.0), Color("8fe3ff"), 8)
	if _revive_t >= REVIVE_TIME:
		_revive_t = 0.0
		revive(best_id)


func revive(id: int, frac: float = -1.0) -> void:
	var r: Node2D = main.remotes.get(id)
	downed.erase(id)
	Net.inst.send(id, "revive", [] if frac < 0.0 else [frac])
	if r != null and is_instance_valid(r):
		Fx.ring(main.fx_layer, r.global_position - Vector2(0, 8), 30.0 if frac < 0.0 else 40.0, Color(1.2, 2.2, 1.4), 0.4)
		if frac >= 0.0:
			Fx.text(main.fx_layer, r.global_position - Vector2(0, 34), "부활!", Color("7dffa0"), 12)


# ─── 성직자 ───

## 범위 안(radius < 0이면 어디든) 살아 있는 동료 모두 치료. 한 명이라도 치료했으면 true
func heal(amount: float, radius: float = -1.0, quiet: bool = false) -> bool:
	var any := false
	for p: Node2D in partners():
		if p.hp <= 0.0:
			continue
		if radius >= 0.0 and p.global_position.distance_to(main.player.global_position) > radius:
			continue
		any = true
		Net.inst.send(id_of(p), "heal", [amount, quiet])
		if not quiet:
			Fx.text(main.fx_layer, p.global_position - Vector2(0, 34), "+%d" % roundi(amount), Color("7dffa0"), 10)
			Fx.ring(main.fx_layer, p.global_position - Vector2(0, 8), 16.0, Color(1.0, 2.2, 1.2), 0.3)
	return any


func shield(seconds: float, mult: float, radius: float) -> void:
	for p: Node2D in partners():
		if p.hp <= 0.0 or p.global_position.distance_to(main.player.global_position) > radius:
			continue
		Net.inst.send(id_of(p), "buff", ["shield", seconds, mult])
		var fx := ShieldFx.new()
		p.add_child(fx)  # 내 화면에서 보이는 모습 (방어 판정은 동료 쪽에서)
		get_tree().create_timer(seconds, false).timeout.connect(func(): if is_instance_valid(fx): fx.queue_free())


## 궁극기: 쓰러진 동료는 모두 그 자리에서 일으키고, 서 있는 동료는 최대 체력 frac만큼 치료
func miracle(frac: float) -> void:
	for p: Node2D in partners():
		var id := id_of(p)
		if downed.has(id):
			revive(id, frac)
		elif p.hp > 0.0:
			_heal_one(p, PartnerPanel.max_hp_of(p) * frac)


func _heal_one(p: Node2D, amount: float) -> void:
	Net.inst.send(id_of(p), "heal", [amount, false])
	Fx.text(main.fx_layer, p.global_position - Vector2(0, 34), "+%d" % roundi(amount), Color("7dffa0"), 10)


# ─── 통계 ───

## 내 요약을 모두에게 (층 결과·판 통계 비교표)
func share_stats(key: int, s: Dictionary) -> void:
	Net.inst.send(0, "stats", [key, s])


func on_stats(id: int, key: int, s: Dictionary) -> void:
	if not summaries.has(id):
		summaries[id] = {}
	summaries[id][key] = s


# ─── 카드 고르기 ───

func set_choosing(id: int, on: bool) -> void:
	if on:
		choosing[id] = Time.get_ticks_msec()
	else:
		choosing.erase(id)


func any_choosing() -> bool:
	return not choosing_ids().is_empty()


## 판 도중 들어온 사람이 따라잡을 레벨: 나(방장)와 다른 동료 레벨의 평균 (들어온 사람 빼고)
func catchup_level(new_id: int) -> int:
	var sum := main.level
	var n := 1
	for id in main.remotes:
		if id == new_id or not is_instance_valid(main.remotes[id]):
			continue
		sum += int(main.remotes[id].net_level)
		n += 1
	return roundi(float(sum) / n)


# ─── 경험치 나눔 (0.20.7) ───
## 처치 경험치는 모두가 같은 양을 받는다 (잘하는 사람만 레벨이 오르지 않게).
## 처치 수·분노·흡혈 반지 같은 "잡은 보상"은 잡은 사람만.

## 방장: 적이 죽었다 → 모두에게 나눠 줌 (killer: 막타 친 사람 번호)
func share_kill(amount: float, killer: int) -> void:
	Net.inst.send(0, "xpall", [amount, killer])
	gain(amount, killer)


## 받은 나눔 경험치: 내가 잡았으면 처치 보상까지, 아니면 경험치만
func gain(amount: float, killer: int) -> void:
	if killer == Net.inst.my_id():
		main.coop_xp(amount)
		return
	var a := amount * main.stats.xp_mult
	if main.downed or main.player.dead:
		xp_bank += a
	else:
		main.add_xp(a)


# ─── 관전 ───

func start_spectate() -> void:
	if spectate == null or not is_instance_valid(spectate):
		spectate = Spectate.new()
		main.fx_layer.add_child(spectate)
		spectate.setup(main)


func stop_spectate() -> void:
	if spectate != null and is_instance_valid(spectate):
		spectate.finish()
	spectate = null
