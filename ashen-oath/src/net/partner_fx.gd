class_name PartnerFx
## 협동: 상대가 무기를 쏘거나 스킬을 쓴 모습을 내 화면에 그린다 (보여 주기만 — 피해는 쏜 쪽 화면에서 정해진다).
## who = 상대 캐릭터 노드(방장 쪽 ProxyPlayer, 손님 쪽 RemotePlayer). 둘 다 원점이 발 위치.

const BULWARK := preload("res://src/skills/bulwark_skill.gd")
const SPELL := preload("res://src/skills/element_spell_skill.gd")
const FLAME := preload("res://src/skills/flamethrower_skill.gd")


## 무기 한 번 발사: [무기 id, 겨냥, 범위, 개수, 맞힌 자리들, 재사용, 레벨]
static func weapon(world: Node2D, enemies: EnemyManager, who: Node2D, args: Array) -> void:
	if who == null or not is_instance_valid(who):
		return
	var id: String = args[0]
	var aim: Vector2 = args[1]
	var area: float = args[2]
	var n: int = maxi(1, int(args[3]))
	var pts: Array = args[4]
	var cd: float = args[5]
	var sp: String = args[7] if args.size() > 7 else ""
	var feet := who.global_position
	var body := feet - Vector2(0, 8)
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	match id:
		"fireball":
			for i in n:
				var spread := 0.0 if n == 1 else lerpf(-0.25, 0.25, float(i) / (n - 1))
				var fb := Fireball.new()
				fb.ghost = true
				fb.enemies = enemies
				fb.position = feet - Vector2(0, 12)
				fb.velocity = aim.rotated(spread) * 170.0
				fb.radius = area
				fb.leave_pool = sp == "pool"
				world.add_child(fb)
		"throwing_axe":
			for i in n:
				var spread := 0.0 if n == 1 else lerpf(-0.35, 0.35, float(i) / (n - 1))
				var axe := ThrowingAxe.AxeProjectile.new()
				axe.ghost = true
				axe.enemies = enemies
				axe.position = body
				axe.velocity = aim.rotated(spread) * 220.0
				axe.radius = area
				world.add_child(axe)
		"dagger":
			# 연달아 던지는 단검: 던진 사람 몸에서 GAP초 간격으로 하나씩 (예전엔 한꺼번에 만들어 뒤에서부터 날아왔음)
			for i in n:
				var throw := func() -> void:
					if not is_instance_valid(world):
						return
					var k := DaggerWeapon.Knife.new()
					k.ghost = true
					k.enemies = enemies
					k.velocity = aim.rotated(randf_range(-0.08, 0.08)) * 320.0
					k.position = (who.global_position - Vector2(0, 8)) if is_instance_valid(who) else body
					world.add_child(k)
				if i == 0:
					throw.call()
				else:
					world.get_tree().create_timer(DaggerWeapon.GAP * i, false).timeout.connect(throw)
		"holy_chain":  # 0.20.20 동료의 빛의 사슬 (모습만)
			for p in pts:
				HolyChain.ChainFx.spawn_at(world, who, p, 0.45)
		"shield_bash":
			var fx := SwooshFx.new()
			fx.position = body
			fx.radius = area
			fx.direction = aim
			world.add_child(fx)
		"lightning":
			for p in pts:
				Fx.bolt(world, p + Vector2(randf_range(-10, 10), -90), p, Color(1.8, 1.8, 2.6))
				Fx.ring(world, p, area, Color(1.6, 1.7, 2.4), 0.15)
		"holy_aura":
			var ring := who.get_node_or_null("PartnerAura") as HolyAura.AuraRing
			if ring == null:
				ring = HolyAura.AuraRing.new()
				ring.name = "PartnerAura"
				who.add_child(ring)
			ring.radius = area
			ring.pulse()
		"war_hammer":
			for p in pts:
				WarHammer.HammerFx.spawn(world, p, area)
		"shuriken":
			var s := Shuriken.Star.new()
			s.ghost = true
			s.position = body
			s.velocity = aim * 300.0
			s._life = 0.5
			world.add_child(s)
		"shadow_spikes":
			for p in pts:
				ShadowSpikes.SpikeFx.spawn(world, p, area)
		"holy_lance":
			for i in n:
				var d := aim.rotated(0.0 if n == 1 else lerpf(-0.45, 0.45, float(i) / (n - 1)))
				HolyLance.BeamFx.spawn(world, body, d, HolyLance.LENGTH, area)
		"longbow":
			Longbow.shoot(world, enemies, body, aim, n, 0.0, 0.0, Longbow.PIERCE_BRANCH if sp == "pierce" else 1, 380.0, true)
		"snare":
			for p in pts:
				var tr := SnareTrap.Trap.new()
				tr.ghost = true
				tr.position = p
				tr.poison = sp == "mark"
				world.add_child(tr)
		"volley":
			for p in pts:
				var r := ArrowVolley.Rain.new()
				r.ghost = true
				r.position = p
				r.radius = area
				r.fire = sp == "fire"
				world.add_child(r)
		"flask_bomb":
			for p in pts:
				FlaskBomb.throw(world, body, p, area, 0.0, 0.0, null, sp == "big", true)
		"acid_flask":
			for p in pts:
				AcidFlask.throw(world, body, p, area, 0.0, null, false, true)
		"elixir":
			Elixir.burst(world, feet, area, Color(2.0, 1.8, 0.6))
		# 0.21.2 4번째 무기들 (weapon = null → 그림만)
		"whirl_blade":
			WhirlBlade.spawn_fx(world, feet - Vector2(0, 6), area, aim.angle())
		"wind_blade":
			for i in n:
				var b := WindBlade.Blade.new()
				b.position = body
				b.dir = aim.rotated(0.0 if n == 1 else lerpf(-0.35, 0.35, float(i) / (n - 1)))
				b.size = area
				world.add_child(b)
		"poison_cloud":
			for p in pts:
				PoisonCloud.spawn_cloud(world, p, area, PoisonCloud.LIFE * (1.5 if sp == "fog" else 1.0), null)
		"holy_bell":
			var wv := HolyBell.Wave.new()
			wv.position = feet - Vector2(0, 6)
			wv.radius = area
			world.add_child(wv)
		"hawk":
			for p in pts:
				var d := HawkWeapon.Dive.new()
				d.position = body - Vector2(0, 18)
				d.from = d.position
				d.to = p - Vector2(0, 6)
				world.add_child(d)
		"tesla_coil":
			TeslaCoil.spawn_coil(world, feet, area, null)
		"holy_water":
			for p in pts:
				var pool := HolyWater.Pool.new()
				pool.ghost = true
				pool.position = p
				pool.radius = area
				world.add_child(pool)
		"frost_orbit":
			var orb := who.get_node_or_null("PartnerOrbit") as OrbitFx
			if orb == null:
				orb = OrbitFx.new()
				orb.name = "PartnerOrbit"
				who.add_child(orb)
			orb.radius = area
			orb.count = n
			orb.period = maxf(cd, 0.3)
			orb.left = cd + 0.6


## 스킬 사용: [스킬 id, 이름, 범위, 바라보는 방향, 지속, 슬롯]
static func skill(world: Node2D, who: Node2D, color: Color, args: Array) -> void:
	if who == null or not is_instance_valid(who):
		return
	var id: String = args[0]
	var title: String = args[1]
	var area: float = args[2]
	var dur: float = args[4]
	var slot: int = args[5]
	var c := who.global_position - Vector2(0, 8)
	Fx.text(world, c - Vector2(0, 22), title + ("!" if slot == SkillSet.ULT else ""), color, 12 if slot == SkillSet.ULT else 10)
	match id:
		"bulwark":
			var w = BULWARK.WallFx.new()
			w.radius = area
			who.add_child(w)
			GuardZone.add(who, area, dur)  # 0.20.10 동료 성벽도 내 화면에서 투사체를 막고 나를 지킨다
			var tw := w.create_tween()
			tw.tween_interval(maxf(dur - 0.25, 0.1))
			tw.tween_callback(w.collapse)
		"fire_wall":  # 0.20.11 동료가 걸어간 자리에 불길 (모습만 — 피해는 동료 화면에서 보내 옴)
			var w := FireWall.new()
			w.follow = who
			w.lay_t = dur
			w.width = area
			w.visual_only = true
			world.add_child(w)
			w.lay(who.global_position)
		"flamethrower":  # 0.20.14 동료 화염방사기 (모습만 — 피해는 동료 화면에서 보내 옴)
			var fl = FLAME.Flame.new()
			fl.follow = who
			fl.length = area
			fl.life = dur
			world.add_child(fl)
		"element_spell":
			_partner_spell(world, who, title)
		"war_cry", "heal_light", "light_cage":
			Fx.ring(world, c, area, Color(color.r * 2.0, color.g * 1.6, color.b * 1.2), 0.35)
		"meteor", "miracle", "hunter_mark", "panacea":
			Fx.ring(world, c, area, Color(2.0, 1.5, 0.8), 0.5)
			Fx.ring(world, c, area * 0.6, Color(2.0, 1.8, 1.0), 0.35)
		_:
			Fx.ring(world, c, maxf(area, 16.0), Color(color.r * 1.6, color.g * 1.6, color.b * 1.6), 0.25)


## 0.20.11 동료의 원소 마법 (모습 + 골렘은 내 화면에서도 적을 끌고 맞아 준다)
static func _partner_spell(world: Node2D, who: Node2D, title: String) -> void:
	var mgr := Enemy.manager
	var fl := 1
	if mgr != null and mgr.get_parent() != null and "floor_num" in mgr.get_parent():
		fl = int(mgr.get_parent().floor_num)
	match title:
		"화염 장판":
			var f := FireField.new()
			f.rx = SPELL.FIRE_RX
			f.ry = SPELL.FIRE_RY
			f.life = SPELL.FIRE_LIFE
			f.visual_only = true
			var parent: Node = mgr.floor_layer if mgr != null and mgr.floor_layer != null and is_instance_valid(mgr.floor_layer) else world
			parent.add_child(f)
			f.global_position = who.global_position
		"블리자드":
			var b := Blizzard.new()
			world.add_child(b)
			b.global_position = who.global_position
			if mgr != null:  # 얼음빛만 (멈춤은 동료가 보낸 기절로)
				var rect := Rect2(who.global_position - Blizzard.HALF, Blizzard.HALF * 2.0)
				for e in mgr.enemies:
					if is_instance_valid(e) and not e.dead and rect.has_point(e.global_position):
						e.freeze_t = SPELL.FREEZE_BOSS if e.is_boss_unit() else SPELL.FREEZE
		"골렘 소환":
			if mgr != null:
				var hp: float = SPELL.GOLEM_HP * (1.0 + 0.35 * (fl - 1)) * float(Difficulty.info()["dmg"])
				GuardianGolem.summon(who, mgr, hp, 0.0, SPELL.GOLEM_LIFE, true)


## 서리 고리 (상대 쪽 모습): left초 뒤 사라진다 — 계속 발사 알림이 오면 이어진다
class OrbitFx extends Node2D:
	var radius := 30.0
	var count := 2
	var period := 1.5
	var left := 2.0
	var _angle := 0.0

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
			return
		_angle += TAU / period * delta
		queue_redraw()

	func _draw() -> void:
		for i in count:
			var a := _angle + TAU * i / count
			var p := Vector2(0, -6) + Vector2.from_angle(a) * radius
			var f := Vector2.from_angle(a + PI / 2.0) * 4.0
			var s := Vector2.from_angle(a) * 2.0
			draw_colored_polygon(PackedVector2Array([p + f, p + s, p - f, p - s]), Color(0.8, 1.4, 2.2))
			draw_line(p - f, p + f, Color(1.8, 2.0, 2.4), 1.0)
