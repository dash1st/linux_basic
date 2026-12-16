extends Skill
## 성직자 R(궁극기) — 부활의 기적: 나를 최대 체력 value만큼 치료하고, 동료는 거리와 상관없이
## 같은 비율로 치료(쓰러져 있으면 그 자리에서 일으킨다). 주변 적은 큰 피해 + 기절, 적 투사체는 사라진다.
## 0.20.19 그 자리에 SANCT초 동안 성역 — 적이 절대 못 들어오고(안의 적은 밖으로 밀려남), 적 투사체도 막힌다.
##   (빛의 감옥과 반대: 감옥은 적을 가두고, 성역은 우리를 지킨다. 협동이면 방장 화면 적에게도)

const SANCT := 3.0
const SANCT_R := 70.0


func _activate() -> void:
	var p := kit.player
	var c := p.body_center()
	var amount := p.max_hp() * def.value
	p.heal(amount)
	for e in kit.enemies.in_radius(c, area()):
		e.stun(def.stun if not e.is_boss_unit() else def.stun * 0.3)
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	for b in kit.world.get_children():
		if b is EnemyProjectile and not b.friendly and b.global_position.distance_to(c) < area() * 1.5:
			b.queue_free()
	var sz := SANCT_R * kit.stats.area_mult
	var sa := LightCageSkill.Sanctuary.new()
	sa.position = p.global_position
	sa.radius = sz
	sa.life = SANCT
	sa.enemies = kit.enemies
	sa.enforce = Net.inst == null or not Net.inst.active or Net.inst.is_host()
	sa.deal = false
	kit.world.add_child(sa)
	if Net.inst != null and Net.inst.active:
		Net.inst.send(0, "cleric", ["sanct", p.global_position, sz, SANCT])
	kit.time_fx.hitstop(0.08)
	kit.screen_fx.flash(Color(0.8, 1.0, 0.8, 0.5), 0.35)
	kit.screen_fx.cutin("부활의 기적", Color("9dffb0"))
	kit.camera.shake(3.0)
	Fx.ring(kit.world, c, area(), Color(1.6, 2.4, 1.6), 0.5)
	Fx.ring(kit.world, c, area() * 1.4, Color(2.0, 2.2, 1.4), 0.7)
	Fx.text(kit.world, c - Vector2(0, 22), "+%d" % roundi(amount), Color("7dffa0"), 12)
	if kit.main != null and kit.main.has_method("miracle_partner"):
		kit.main.miracle_partner(def.value)
	Sfx.play("wall")
