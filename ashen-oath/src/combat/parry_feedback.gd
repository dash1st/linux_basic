class_name ParryFeedback
## 패링 성공 연출과 반격 공간 (0.18): Main._on_parried가 부른다.
## - 히트스톱 → 슬로우 (혼자일 때만 — TimeFx가 협동이면 끔), 흰 번쩍임, 줌 펀치(1.0 → parry_zoom → 1.0), 흔들림
## - 충격파: 반경 안 **일반 적**을 밀쳐내고 잠깐 기절 (보스·미니보스·움직이지 않는 적은 제외 — 보스 기믹 보호)
##   협동 손님은 적이 꼭두각시라 방장에게 "shock" [중심, 반경]을 보내 방장이 적용한다.
## - 소리 3겹: 기존 금속음 + 오래 울리는 공명 + 저음 타격


static func play(main: Main, attacker: Node) -> void:
	var cfg := main.config
	var c := main.player.body_center()
	main.time_fx.hitstop_then_slowmo(cfg.parry_hitstop, cfg.parry_slowmo, cfg.parry_slowmo_scale)
	main.screen_fx.flash(Color(1, 1, 1, 0.55), 0.15)
	main.camera.punch(cfg.parry_zoom, cfg.parry_zoom_time)
	main.camera.shake(2.5)
	Fx.ring(main.fx_layer, c, 22.0, Color(1.8, 1.8, 2.2), 0.2)
	Fx.ring(main.fx_layer, c, cfg.parry_shock_radius, Color(1.4, 1.6, 2.4), 0.3)
	Fx.text(main.fx_layer, c - Vector2(0, 20), "패링!", Color("bfe3ff"))
	Sfx.play("parry")
	Sfx.play("parry_ring")
	Sfx.play("parry_thump")
	# 0.18: 상성 완충 (불리한 적에게도 잠깐 x1.0), 갈래 특수 (패링 때 즉시 발동)
	var weak_known := Affinity.enabled and not Affinity.breaking()
	Affinity.on_parry(cfg.affinity_break_time)
	if weak_known:
		Fx.text(main.fx_layer, c - Vector2(0, 32), "상성 돌파 %d초" % int(cfg.affinity_break_time), Color("ffc46b"), 9)
	main.loadout.on_trigger("parry")
	if Net.inst.active and not Net.inst.is_host():
		Net.inst.send(Net.inst.host_id, "shock", [main.player.global_position, cfg.parry_shock_radius])
	else:
		shockwave(main, main.player.global_position, cfg.parry_shock_radius, attacker)


## 반경 안 일반 적을 밀고 기절시킨다. 맞은 수를 돌려준다
static func shockwave(main: Main, center: Vector2, radius: float, skip: Node = null) -> int:
	var cfg := main.config
	var n := 0
	for e: Enemy in main.enemies.in_radius(center, radius):
		if e == skip or e.dead or e is Boss or e.def.stationary or e.def.hatch_time > 0.0:
			continue
		var d := e.global_position - center
		var dir := d.normalized() if d.length() > 0.5 else Vector2.from_angle(randf() * TAU)
		# 가까울수록 세게
		var k := 1.0 - clampf(d.length() / radius, 0.0, 1.0) * 0.5
		e.knock += dir * cfg.parry_shock_force * k / maxf(e.def.mass, 0.5)
		e.stun(cfg.parry_shock_stun)
		n += 1
	return n
