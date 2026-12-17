class_name DeepPerks
## 0.22 깊은 테크 트리 효과를 한곳에서: 2차 갈래(DeepTree)·갈래 진화 perk와 직업 공명(Resonance).
## Enemy.take_damage가 맞기 전(pre_hit: 배율·치명타·처형)과 맞은 뒤(post_hit: 상태·추가 피해·처치 효과)에 부른다.
## 어느 무기가 때렸는지는 RunStats.src(무기가 take_damage 바로 앞에 정함)로 안다.
## 추가 피해는 proc = false로 넣고 _busy로 막아 효과가 다시 효과를 부르지 않는다.

const CRIT_CHANCE := 0.25
const EXECUTE_AT := 0.15
const PROC_CHANCE := 0.3
const HEAL_CAP := 4.0  ## 초당 효과 회복 한도
const BURN_SECS := 2.0

static var loadout: Loadout
## 무기 id → [perk …]
static var perks := {}
## 켜진 공명 효과 이름들
static var res: Array = []
static var res_names: Array = []
static var active := false
static var _busy := false
static var _rage_until := 0
static var _heal_sec := 0
static var _heal_used := 0.0
## 테스트용: pre_hit에 들어온 무기 id (출처가 제대로 잡히는지)
static var seen := {}


## Loadout이 바뀔 때마다 (Loadout.apply·setup)
static func refresh(l: Loadout) -> void:
	loadout = l
	perks = {}
	var before := res_names.duplicate()
	res = []
	res_names = []
	if l == null:
		active = false
		return
	for id: String in l.weapons:
		var w: Weapon = l.weapons[id]
		var arr: Array = []
		if w.deep_perk != "":
			arr.append(w.deep_perk)
		if w.evo_perk != "" and not (w.evo_perk in arr):
			arr.append(w.evo_perk)
		if not arr.is_empty():
			perks[id] = arr
	var hero := l.player.hero.id if l.player != null and l.player.hero != null else ""
	for r: Dictionary in Resonance.active(hero, l.weapons):
		res.append(r.effect)
		res_names.append(r.name)
		if not (r.name in before):
			_announce(r)
	active = not perks.is_empty() or not res.is_empty()


static func reset() -> void:
	loadout = null
	perks = {}
	res = []
	res_names = []
	active = false
	_busy = false
	_rage_until = 0


static func _announce(r: Dictionary) -> void:
	var m: Node = Weapon.main_ref
	if m != null and is_instance_valid(m) and m.get("screen_fx") != null:
		m.screen_fx.cutin("공명: %s — %s" % [r.name, r.desc], Color("c9a2ff"), 1.6)
	Sfx.play("evolve")


static func _mine(src: String) -> bool:
	return active and not _busy and src != "" and loadout != null and is_instance_valid(loadout) and loadout.weapons.has(src)


static func _cc(e: Enemy) -> bool:
	return e.stun_t > 0.0 or e.slow_t > 0.0 or e.freeze_t > 0.0


static func _dot(e: Enemy) -> bool:
	return e.burn_t > 0.0


static func _weak(e: Enemy) -> bool:
	return e.is_boss_unit() or e.elite


## 맞기 전: [피해, 치명타]
static func pre_hit(e: Enemy, src: String, amount: float, crit: bool) -> Array:
	if not _mine(src):
		return [amount, crit]
	seen[src] = true
	for p: String in perks.get(src, []):
		match p:
			"execute":
				if not _weak(e) and e.hp - amount <= e.spawn_hp * EXECUTE_AT and e.hp > 0.0:
					amount = maxf(amount, e.hp + 1.0)
			"crit":
				if not crit and randf() < CRIT_CHANCE:
					amount *= 2.0
					crit = true
			"boss":
				if _weak(e):
					amount *= 1.4
			"first":
				if e.hp >= e.spawn_hp * 0.99:
					amount *= 1.8
			"cc_bonus":
				if _cc(e):
					amount *= 1.5
	for fx: String in res:
		match fx:
			"cc30":
				if _cc(e):
					amount *= 1.3
			"rage":
				if Time.get_ticks_msec() < _rage_until:
					amount *= 1.15
			"finisher":
				if e.hp < e.spawn_hp * 0.3:
					amount *= 1.4
			"toxic_crit":
				if not crit and _dot(e) and randf() < 0.2:
					amount *= 2.0
					crit = true
			"overflow":
				if loadout.player != null and loadout.player.hp >= loadout.player.max_hp() - 0.01:
					amount *= 1.2
			"far":
				if loadout.player != null and loadout.player.global_position.distance_to(e.global_position) > 120.0:
					amount *= 1.3
			"catalyst":
				if _dot(e) or e.slow_t > 0.0:
					amount *= 1.35
	return [amount, crit]


## 맞은 뒤: 상태·추가 피해·처치 효과 (killed: 이 공격으로 쓰러졌나)
static func post_hit(e: Enemy, src: String, amount: float, killed: bool) -> void:
	if not _mine(src):
		return
	_busy = true
	var at := e.body_center()
	var burning := _dot(e)
	for p: String in perks.get(src, []):
		match p:
			"bleed":
				if not killed and not e.puppet:
					e.burn_t = maxf(e.burn_t, BURN_SECS)
					e.burn_dps = maxf(e.burn_dps, amount * 0.3)
			"chill":
				if not killed and not e.puppet:
					e.slow_t = maxf(e.slow_t, 1.5)
			"stun":
				if not killed and not e.is_boss_unit() and randf() < 0.25:
					e.stun(0.5)
			"expose":
				if not killed:
					e.expose(2.0)
			"chain":
				if randf() < PROC_CHANCE:
					var o := _nearest_other(e, at, 70.0)
					if o != null:
						Fx.bolt(loadout.fx_layer, at, o.body_center())
						_hit(o, src, amount * 0.5)
			"splash":
				if randf() < PROC_CHANCE:
					_area(e, src, at, 30.0, amount * 0.4, Color(2.0, 1.6, 0.9))
			"lifesteal":
				_heal(amount * 0.03)
			"burst":
				if killed:
					_area(e, src, at, 36.0, amount * 0.6, Color(2.2, 1.3, 0.6))
			"heal_kill":
				if killed:
					_heal(1.0)
			"haste_kill":
				if killed:
					var w: Weapon = loadout.weapons[src]
					w._timer = maxf(0.05, w._timer - 0.2)
			"spread":
				if killed and burning:
					var n := 0
					for o: Enemy in loadout.enemies.in_radius(at, 50.0):
						if o != e and not o.dead and not o.puppet:
							o.burn_t = maxf(o.burn_t, BURN_SECS)
							o.burn_dps = maxf(o.burn_dps, maxf(e.burn_dps, amount * 0.25))
							n += 1
							if n >= 3:
								break
					if n > 0:
						Fx.ring(loadout.fx_layer, at, 50.0, Color(2.2, 1.0, 0.4), 0.3)
	for fx: String in res:
		match fx:
			"rage":
				if killed:
					_rage_until = Time.get_ticks_msec() + 3000
			"ignite_boom":
				if burning and randf() < 0.2:
					_area(e, src, at, 28.0, amount * 0.5, Color(2.4, 1.2, 0.5))
			"ice_shatter":
				if killed and (e.slow_t > 0.0 or e.stun_t > 0.0 or e.freeze_t > 0.0):
					var hit := _area(e, src, at, 32.0, amount * 0.5, Color(1.2, 1.8, 2.6))
					for o: Enemy in hit:
						if not o.puppet:
							o.slow_t = maxf(o.slow_t, 1.5)
			"judge":
				if killed and e.vuln_t > 0.0:
					_area(e, src, at, 40.0, amount * 0.7, Color(2.4, 2.2, 1.4))
			"hunt":
				if not killed and e.vuln_t > 0.0 and randf() < 0.2:
					Fx.text(loadout.fx_layer, at + Vector2(0, -10), "매!", Color("ffd34d"), 8)
					_hit(e, src, amount * 0.6)
			"chain_react":
				if killed and randf() < 0.15:
					_area(e, src, at, 40.0, amount * 0.7, Color(2.4, 1.4, 0.6))
	_busy = false


static func _nearest_other(e: Enemy, at: Vector2, r: float) -> Enemy:
	var best: Enemy = null
	var bd := r * r
	for o: Enemy in loadout.enemies.in_radius(at, r):
		if o == e or o.dead:
			continue
		var d := o.body_center().distance_squared_to(at)
		if d < bd:
			bd = d
			best = o
	return best


static func _area(e: Enemy, src: String, at: Vector2, r: float, dmg: float, col: Color) -> Array:
	Fx.ring(loadout.fx_layer, at, r, col, 0.25)
	var out := []
	for o: Enemy in loadout.enemies.in_radius(at, r):
		if o != e and not o.dead:
			_hit(o, src, dmg)
			out.append(o)
	return out


static func _hit(o: Enemy, src: String, dmg: float) -> void:
	if dmg <= 0.0 or o.dead:
		return
	RunStats.src = src
	o.take_damage(dmg, Vector2.ZERO, 0.0, false, false)


static func _heal(v: float) -> void:
	var p: Player = loadout.player
	if p == null or p.dead or v <= 0.0:
		return
	var sec := Time.get_ticks_msec() / 1000
	if sec != _heal_sec:
		_heal_sec = sec
		_heal_used = 0.0
	var give := minf(v, HEAL_CAP - _heal_used)
	if give <= 0.0:
		return
	_heal_used += give
	p.heal(give)
