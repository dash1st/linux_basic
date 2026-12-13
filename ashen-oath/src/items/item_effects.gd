class_name ItemEffects
## 아이템·주문서 효과 (0.19 Phase 3). 쓴 사람 화면에서 처리한다.
## 적에게 주는 피해·기절·밀침·속성은 Enemy.take_damage / stun을 거치므로 손님이 써도 방장에게 그대로 간다.
## 타임 스톱만 모든 화면이 함께 멈춰야 해서 "timestop"으로 모두에게 알린다 (적을 멈추는 건 방장).
## 피해는 층이 깊을수록 커진다 (적 체력 배율을 따름).

const BOMB_R := 62.0
const MINE_R := 54.0
const MAX_MINES := 3
const TIME_STOP := 5.0


static func power(main: Main) -> float:
	return maxf(1.0, main.enemies.hp_mult)


## 아이템 사용. 주문서는 컷인이 끝난 뒤 불린다
static func cast(main: Main, id: String) -> void:
	var p := main.player
	var at := p.global_position
	var dir := p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT
	match id:
		"potion":
			p.heal(p.max_hp() * 0.5)
			main.skills.add_rage(main.config.rage_max * 0.3)
			Fx.ring(main.fx_layer, p.body_center(), 18.0, Color(2.0, 0.6, 0.7), 0.3)
			Fx.text(main.fx_layer, at - Vector2(0, 26), "기력 회복!", Color("ff8a9a"), 9)
			Sfx.play("gem")
			_send_fx(main, "potion", at, Vector2.ZERO)
		"bomb":
			var b := Bomb.new()
			b.main = main
			b.from = p.body_center()
			b.to = at + dir * 70.0
			if main.dungeon.is_wall(b.to):
				b.to = at + dir * 20.0
			main.fx_layer.add_child(b)
			Sfx.play("swing")
			_send_fx(main, "bomb", b.to, b.from)
		"mine":
			var mines := main.floor_layer.get_children().filter(func(c): return c is Mine)
			if mines.size() >= MAX_MINES:
				_send_fx(main, "mine_off", mines[0].global_position, Vector2.ZERO)
				mines[0].queue_free()
			var m := Mine.new()
			m.main = main
			m.position = at
			main.floor_layer.add_child(m)
			Sfx.play("charge")
			_send_fx(main, "mine", at, Vector2.ZERO)
		"s_shield":
			p.give_shield(8.0, 0.4)
			main.shield_partner(8.0, 0.4, 140.0)
			Fx.ring(main.fx_layer, p.body_center(), 140.0, Color(0.8, 1.6, 2.4, 0.8), 0.5)
			_send_fx(main, "shield", at, Vector2.ZERO)
		"s_spirit":
			for k in 2:
				var s := Spirit.new()
				s.main = main
				s.phase = k * PI
				main.fx_layer.add_child(s)
			_send_fx(main, "spirit", at, Vector2.ZERO)
		"s_fire":
			for k in 8:
				var q := at + Vector2.from_angle(TAU * k / 8.0) * 70.0
				main.get_tree().create_timer(0.06 * k, false).timeout.connect(_fire_pillar.bind(main, q))
		"s_water":
			_water(main, at, dir)
		"s_wind":
			_wind(main, at + dir * 60.0)
		"s_time":
			if Net.inst.active:
				Net.inst.send(0, "timestop", [TIME_STOP])
			time_stop(main, TIME_STOP)
	RunStats.src = ""


## 범위 피해 (속성: "fire" 화상 / "ice" 느리게 / "" 없음)
static func blast(main: Main, at: Vector2, r: float, dmg: float, knock: float, elem: String = "", stun_s: float = 0.0) -> int:
	var n := 0
	for e: Enemy in main.enemies.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.untargetable:
			continue
		if e.body_center().distance_to(at) > r + e.radius:
			continue
		if stun_s > 0.0 and e.def.prop == "" and not (e is Boss):
			e.stun(stun_s)
		Enemy.element = elem
		RunStats.src = "item"
		e.take_damage(dmg, e.body_center() - at, knock, false, true)
		Enemy.element = ""
		n += 1
	RunStats.src = ""
	return n


static func _fire_pillar(main: Main, q: Vector2) -> void:
	if not is_instance_valid(main):
		return
	Fx.ring(main.fx_layer, q, 26.0, Color(2.6, 1.0, 0.3), 0.4)
	Fx.ring(main.fx_layer, q - Vector2(0, 10), 12.0, Color(2.8, 1.8, 0.6), 0.3)
	Fx.death_puff(main.fx_layer, q)
	blast(main, q, 30.0, 45.0 * power(main), 60.0, "fire")
	Sfx.play("fireball")
	_send_fx(main, "fire", q, Vector2.ZERO)


static func _water(main: Main, at: Vector2, dir: Vector2) -> void:
	var d := WaterDragon.new()
	d.main = main
	d.position = at
	d.dir = dir
	main.fx_layer.add_child(d)
	_send_fx(main, "water", at, dir)
	main.camera.shake(4.0)
	Sfx.play("thunder")


static func _wind(main: Main, center: Vector2) -> void:
	var w := Whirl.new()
	w.position = center
	main.fx_layer.add_child(w)
	_send_fx(main, "wind", center, Vector2.ZERO)
	for e: Enemy in main.enemies.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.untargetable or e.def.prop != "" or e is Boss:
			continue
		var to := center - e.global_position
		if to.length() > 170.0 or to.length() < 6.0:
			continue
		e.stun(0.8)
		RunStats.src = "item"
		e.take_damage(20.0 * power(main), to.normalized(), clampf(to.length() * 3.2, 80.0, 420.0), false, false)
	RunStats.src = ""
	Sfx.play("roll")


## 타임 스톱: 모든 화면에서 투사체·화면이 멈추고, 방장(혼자)이면 적을 멈춘다
static func time_stop(main: Main, seconds: float) -> void:
	TimeStop.until_ms = Time.get_ticks_msec() + int(seconds * 1000.0)
	main.screen_fx.vignette(Color(0.55, 0.45, 1.0, 0.45), seconds, 0.3)
	main.screen_fx.flash(Color(0.8, 0.7, 1.0, 0.5), 0.2)
	Sfx.play("evolve")
	if main.is_coop_guest():
		return
	var ts := TimeStop.new()
	ts.main = main
	ts.left = seconds
	main.add_child(ts)
	ts.freeze()  # 바로 (다음 프레임까지 기다리면 한 걸음 더 감)


## 다른 화면에도 보이는 연출
static func _send_fx(main: Main, kind: String, at: Vector2, dir: Vector2) -> void:
	if main.coop != null:
		Net.inst.send(0, "item_fx", [kind, at, dir])


## 다른 사람이 쓴 아이템 연출 (피해는 쓴 사람이 넣는다). who = 쓴 사람 캐릭터 (정령이 따라다님)
## 0.19 피드백: 예전엔 불기둥·폭발·수룡·바람만 보이고 물약·폭탄 날아감·지뢰·방패·정령은 쓴 사람에게만 보였음
static func play_remote(main: Main, kind: String, at: Vector2, dir: Vector2, who: Node2D = null) -> void:
	var has_who := who != null and is_instance_valid(who)
	match kind:
		"potion":
			var c := (who.global_position - Vector2(0, 8)) if has_who else at
			Fx.ring(main.fx_layer, c, 18.0, Color(2.0, 0.6, 0.7), 0.3)
			Fx.text(main.fx_layer, c - Vector2(0, 18), "기력 회복!", Color("ff8a9a"), 9)
		"bomb":
			var b := Bomb.new()
			b.main = main
			b.from = dir  # 던진 자리 (dir 칸에 실어 보냄)
			b.to = at
			b.visual_only = true
			main.fx_layer.add_child(b)
		"mine":
			var m := Mine.new()
			m.main = main
			m.position = at
			m.visual_only = true
			main.floor_layer.add_child(m)
		"mine_off":
			_drop_ghost_mine(main, at)
		"shield":
			if has_who:
				Fx.ring(main.fx_layer, who.global_position - Vector2(0, 8), 140.0, Color(0.8, 1.6, 2.4, 0.8), 0.5)
				var fx := ShieldFx.new()
				who.add_child(fx)
				main.get_tree().create_timer(8.0, false).timeout.connect(func(): if is_instance_valid(fx): fx.queue_free())
		"spirit":
			if has_who:
				for k in 2:
					var s := Spirit.new()
					s.main = main
					s.phase = k * PI
					s.follow = who
					s.visual_only = true
					main.fx_layer.add_child(s)
		"fire":
			Fx.ring(main.fx_layer, at, 26.0, Color(2.6, 1.0, 0.3), 0.4)
			Fx.death_puff(main.fx_layer, at)
		"boom":
			_drop_ghost_mine(main, at)
			Fx.ring(main.fx_layer, at, BOMB_R, Color(2.4, 1.2, 0.4), 0.35)
			Fx.death_puff(main.fx_layer, at)
			Sfx.play("explode")
		"water":
			var d := WaterDragon.new()
			d.main = main
			d.position = at
			d.dir = dir
			d.visual_only = true
			main.fx_layer.add_child(d)
		"wind":
			var w := Whirl.new()
			w.position = at
			main.fx_layer.add_child(w)


static func _drop_ghost_mine(main: Main, at: Vector2) -> void:
	for c in main.floor_layer.get_children():
		if c is Mine and c.visual_only and c.global_position.distance_to(at) < 6.0:
			c.queue_free()
			return


## 타임 스톱 동안 켜짐 (투사체가 멈춤 — 모든 화면)
class TimeStop extends Node:
	static var until_ms := 0
	var main: Main
	var left := 5.0

	static func active() -> bool:
		return Time.get_ticks_msec() < until_ms

	func _physics_process(delta: float) -> void:
		left -= delta
		if left <= 0.0 or not is_instance_valid(main):
			queue_free()
			return
		freeze()

	func freeze() -> void:
		for e: Enemy in main.enemies.enemies:
			if is_instance_valid(e) and not e.dead and e.def.prop == "":
				e.stun_t = maxf(e.stun_t, minf(left, 0.2) + 0.05)  # 보스도 멈춤
				e.windup_t = 0.0
				e.knock = Vector2.ZERO
				e.velocity = Vector2.ZERO


## 던진 폭탄: 포물선으로 날아가 1초 뒤 폭발
class Bomb extends Node2D:
	var main: Main
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## 다른 사람 화면용 (날아가는 모습만 — 폭발은 쓴 사람이 "boom"으로 알림)
	var visual_only := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var k := clampf(_t / 0.45, 0.0, 1.0)
		position = from.lerp(to, k) - Vector2(0, sin(k * PI) * 26.0)
		queue_redraw()
		if _t >= 1.0 and visual_only:
			queue_free()
			return
		if _t >= 1.0:
			Fx.ring(main.fx_layer, to, BOMB_R, Color(2.4, 1.2, 0.4), 0.35)
			Fx.ring(main.fx_layer, to, BOMB_R * 0.5, Color(2.6, 2.0, 0.8), 0.25)
			Fx.death_puff(main.fx_layer, to)
			main.camera.shake(4.0)
			Sfx.play("explode")
			ItemEffects.blast(main, to, BOMB_R, 70.0 * ItemEffects.power(main), 220.0, "fire")
			ItemEffects._send_fx(main, "boom", to, Vector2.ZERO)
			queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 5.0, Color(0.12, 0.12, 0.16))
		var blink := 1.0 if int(_t * 10.0) % 2 == 0 else 0.4
		draw_circle(Vector2(3, -4), 1.6, Color(2.0, 1.2, 0.4, blink))


## 지뢰: 바닥에 두고 적이 가까이 오면 터짐 (60초)
class Mine extends Node2D:
	var main: Main
	## 다른 사람 화면용 (그림만 — 터지면 쓴 사람이 "boom"으로 알려 지움)
	var visual_only := false
	var _t := 0.0
	var _armed := 0.6

	func _physics_process(delta: float) -> void:
		_t += delta
		_armed -= delta
		queue_redraw()
		if _t > 60.0:
			queue_free()
			return
		if _armed > 0.0 or visual_only:
			return
		for e: Enemy in main.enemies.in_radius(global_position, 14.0):
			if e.def.prop == "" and not e.def.hover:
				Fx.ring(main.fx_layer, global_position, MINE_R, Color(2.4, 1.6, 0.4), 0.35)
				Fx.death_puff(main.fx_layer, global_position)
				main.camera.shake(3.0)
				Sfx.play("explode")
				ItemEffects.blast(main, global_position, MINE_R, 80.0 * ItemEffects.power(main), 160.0, "", 1.0)
				ItemEffects._send_fx(main, "boom", global_position, Vector2.ZERO)
				queue_free()
				return

	func _draw() -> void:
		draw_rect(Rect2(-5, -1, 10, 3), Color(0.35, 0.33, 0.28))
		draw_circle(Vector2(0, -1), 3.0, Color(0.5, 0.47, 0.38))
		var on := _armed <= 0.0 and int(_t * 3.0) % 2 == 0
		draw_circle(Vector2(0, -2), 1.2, Color(2.0, 0.3, 0.2) if on else Color(0.4, 0.1, 0.1))


## 정령: 15초 동안 플레이어 둘레를 돌며 가까운 적에게 빛 화살
class Spirit extends Node2D:
	var main: Main
	var phase := 0.0
	## 따라다닐 캐릭터 (없으면 나). visual_only = 다른 사람 화면용 (빛 화살 그림만, 피해 없음)
	var follow: Node2D
	var visual_only := false
	var _t := 0.0
	var _cd := 0.3

	func _process(delta: float) -> void:
		_t += delta
		var owner_gone := (follow != null and not is_instance_valid(follow)) or (follow == null and main.player.dead)
		if _t > 15.0 or not is_instance_valid(main) or owner_gone:
			queue_free()
			return
		var a := phase + _t * 2.4
		var c := (follow.global_position - Vector2(0, 8)) if follow != null else main.player.body_center()
		position = c + Vector2(cos(a) * 22.0, sin(a) * 12.0 - 6.0)
		queue_redraw()
		_cd -= delta
		if _cd > 0.0:
			return
		var e := main.enemies.nearest(global_position, 150.0)
		if e == null:
			return
		_cd = 0.45
		Fx.bolt(main.fx_layer, global_position, e.body_center(), Color(1.4, 2.4, 1.2))
		if visual_only:
			return
		RunStats.src = "item"
		e.take_damage(14.0 * ItemEffects.power(main), e.body_center() - global_position, 40.0, false, false)
		RunStats.src = ""

	func _draw() -> void:
		var f := 1.0 if _t < 13.5 else 0.5 + 0.5 * sin(_t * 20.0)
		draw_circle(Vector2.ZERO, 4.0, Color(0.6, 1.6, 0.8, 0.35 * f))
		draw_circle(Vector2.ZERO, 2.2, Color(1.6, 2.4, 1.4, f))


## 수룡: 앞쪽으로 휘며 나아가는 물줄기 (닿은 적 피해·밀침·느리게, 한 번씩)
class WaterDragon extends Node2D:
	var main: Main
	var dir := Vector2.RIGHT
	var visual_only := false
	var _t := 0.0
	var _hit := {}

	func _physics_process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > 0.9:
			queue_free()
			return
		if visual_only or _t > 0.6:
			return
		var head := global_position + _offset(_t / 0.6)
		for e: Enemy in main.enemies.in_radius(head, 30.0):
			if _hit.has(e.get_instance_id()):
				continue
			_hit[e.get_instance_id()] = true
			Enemy.element = "ice"
			RunStats.src = "item"
			e.take_damage(60.0 * ItemEffects.power(main), dir, 300.0, false, true)
			Enemy.element = ""
		RunStats.src = ""

	func _offset(k: float) -> Vector2:
		return dir * k * 240.0 + dir.orthogonal() * sin(k * TAU * 1.5) * 22.0

	func _draw() -> void:
		var head := clampf(_t / 0.6, 0.0, 1.0)
		var a := 1.0 if _t < 0.6 else clampf(1.0 - (_t - 0.6) / 0.3, 0.0, 1.0)
		var n := 18
		for i in n:
			var k := head * float(i) / n
			if k < head - 0.55:
				continue
			var w := 5.0 + 9.0 * (k / maxf(head, 0.01))
			draw_circle(_offset(k), w, Color(0.3, 0.7, 1.6, 0.35 * a))
			draw_circle(_offset(k), w * 0.5, Color(0.8, 1.4, 2.2, 0.6 * a))
		var h := _offset(head)
		draw_circle(h, 10.0, Color(0.5, 1.0, 2.0, 0.8 * a))
		draw_circle(h + dir * 6.0 + dir.orthogonal() * 4.0, 2.0, Color(2.4, 2.4, 2.4, a))


## 바람 소용돌이 그림
class Whirl extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > 0.9:
			queue_free()

	func _draw() -> void:
		var a := clampf(1.0 - _t / 0.9, 0.0, 1.0)
		for k in 4:
			var r := 70.0 * (1.0 - fmod(_t * 1.6 + k * 0.25, 1.0))
			draw_arc(Vector2.ZERO, r, _t * 8.0 + k, _t * 8.0 + k + 4.0, 24, Color(0.9, 1.0, 0.95, 0.6 * a), 2.0)
