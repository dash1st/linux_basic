class_name PaidRevive
## 잿불 부활 (0.20.8, 사용자 요청): 쓰러진 결과 화면의 "다시 도전"(직업 선택과 같은 곳으로 가던 것) 대신
## 잿불 COST를 내고 그 층에서 다시 일어난다.
## - 혼자: 쓰러진 자리에서 체력 가득, 주변 적 밀치고 기절, 적 투사체 지움
## - 함께: 방장만 낼 수 있고, 내면 모두 살아나 그 층을 처음부터 (손님 화면엔 "방장이 부활시킬 수 있음")
## 기록: 판 결과는 쓰러질 때 이미 남았으므로 부활 뒤 다시 끝나면 판 수를 또 세지 않는다 (Main.revived_paid)

const COST := 100
## 혼자 쓰러질 때 적 생성이 켜져 있었나 (부활하면 그대로 되돌림 — 보스전 중 생성 등)
static var spawn_was := true


## 결과 화면 버튼 글자와 누를 수 있는지
static func button_state(m: Main) -> Array:
	if m.is_coop_guest():
		return ["방장이 부활시킬 수 있음", false]
	var have := Meta.embers()
	if have < COST:
		return ["부활 (잿불 %d · %d 모자람)" % [COST, COST - have], false]
	return ["잿불 %d 내고 부활" % COST + (" (모두)" if m.coop != null else ""), true]


static func request(m: Main) -> void:
	if not button_state(m)[1]:
		return
	if not Meta.spend(COST):
		return
	if m.coop != null:
		Net.inst.send(0, "rez_floor", [m.floor_num])
		restart_floor(m, m.floor_num)
	else:
		_solo(m)


static func _solo(m: Main) -> void:
	m.revived_paid = true
	m.game_over.close()
	m.get_tree().paused = false
	m.player.revive(1.0)
	m.spawner.enabled = spawn_was
	for e in m.enemies.in_radius(m.player.body_center(), 120.0):
		if e is Boss:
			continue
		e.stun(2.0)
		e.knock += (e.global_position - m.player.global_position).normalized() * 220.0 / e.def.mass
	for c in m.fx_layer.get_children():
		if c is EnemyProjectile and not c.friendly:
			c.queue_free()
	m.screen_fx.flash(Color(1, 0.6, 0.3, 0.7), 0.4)
	m.screen_fx.cutin("잿불로 되살아났다 (-%d)" % COST, Color("ff9a4d"), 0.9)
	Fx.ring(m.fx_layer, m.player.body_center(), 120.0, Color(2.0, 1.2, 0.5), 0.5)
	Sfx.play("levelup")


## 함께: 모두 살아나 이 층을 처음부터 (방장이 부르고, 손님은 "rez_floor"를 받아 부름)
static func restart_floor(m: Main, n: int) -> void:
	m.revived_paid = true
	m.game_over.close()
	if m.stage_stats.visible:
		m.stage_stats.close()  # 통계를 보던 손님 화면이 "고르는 중"으로 남아 모두 멈추지 않게
	m.get_tree().paused = false
	m.downed = false
	for id in m.remotes:
		if m.remotes[id] is ProxyPlayer:
			var pp: ProxyPlayer = m.remotes[id]
			pp.dead = false
			pp.hp = maxf(pp.hp, 1.0)
	m.party.downed.clear()
	m.party.stop_spectate()
	m.player.revive(1.0)
	m.player.input_enabled = false
	await m.screen_fx.fade_out(0.4)
	m._build_floor(n)  # 손님은 방장이 알려 준 층으로
	m.player.hp = m.player.max_hp()
	m.player.hp_changed.emit(m.player.hp, m.player.max_hp())
	await m.screen_fx.fade_in(0.4)
	m.player.input_enabled = true
	m.screen_fx.cutin("잿불로 모두 되살아났다 — %d층 처음부터" % m.floor_num, Color("ff9a4d"), 1.0)
