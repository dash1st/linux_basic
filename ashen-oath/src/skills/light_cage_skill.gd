class_name LightCageSkill
extends AimedSkill
## 0.20.19 성직자 E — 빛의 감옥 (신성한 방패를 바꿈, 사용자 요청: 적을 절대적으로 가둬 두는 우리)
##  누르고 당겨 조준(AimedSkill) → 떼면 조준한 곳(달라붙은 적, 없으면 앞 70~170px)에 빛기둥 우리가 내려꽂힌다.
##  당길수록 우리가 크다 (반경 radius x 0.7~1.05).
##  - 한쪽으로만 열린다: 밖에서 안으로는 들어갈 수 있지만(끌려 오거나 밀려 오거나 걸어 들어와도) 안의 적은 절대 못 나간다.
##    → 현자의 돌로 끌어 오기·기사 밀치기·레인저 그물과 이어진다. 플레이어는 자유롭게 드나든다
##  - 안에서 쏜 적 투사체는 빛의 벽에 막힌다
##  - 보스는 BOSS_HOLD초만 붙잡혀 있다가 깨고 나온다 (나올 때 비틀 — 잠깐 기절)
##  - duration초가 끝나면 우리가 무너지며 심판: 안의 적 모두에게 dmg x (1 + 갇힌 수 x 20%, 최대 10마리 = x3)
## 협동: 놓은 사람이 "cleric" ["cage", 자리, 반경, 시간]을 보냄 → 방장 화면에서 적을 가두고(판정은 방장), 손님은 모습만.
##       심판 피해는 놓은 사람 화면에서만 (손님이면 피해를 방장에게 보냄).

const MIN_RANGE := 70.0
const MAX_RANGE := 170.0


func _on_setup() -> void:
	aim_range = MAX_RANGE + 30.0


func cage_radius() -> float:
	return area() * lerpf(0.7, 1.05, charge_ratio())


func landing() -> Vector2:
	var p := kit.player
	var to := p.global_position + _dir * lerpf(MIN_RANGE, MAX_RANGE, charge_ratio())
	if target != null and is_instance_valid(target) and not target.dead:
		to = target.global_position
	if kit.dungeon != null and kit.dungeon.is_wall(to):
		var d := to - p.global_position
		to = p.global_position + d.normalized() * minf(d.length(), 40.0)
	return to


func preview_point() -> Vector2:
	return landing()


func preview_radius() -> float:
	return cage_radius()


func _fire(_aim: Vector2, _ratio: float) -> void:
	var at := landing()
	var c := Cage.new()
	c.position = at
	c.radius = cage_radius()
	c.life = def.duration
	c.damage = dmg()
	c.crit = crit
	c.enemies = kit.enemies
	c.camera = kit.camera
	c.enforce = Net.inst == null or not Net.inst.active or Net.inst.is_host()
	c.deal = true
	kit.world.add_child(c)
	if Net.inst != null and Net.inst.active:
		Net.inst.send(0, "cleric", ["cage", at, c.radius, c.life])
	kit.camera.shake(2.5)
	Sfx.play("wall")


## 다른 사람이 놓은 우리·성역 (CoopSync "cleric")
static func remote(world: Node2D, mgr: EnemyManager, kind: String, at: Vector2, radius: float, life: float, is_host: bool) -> void:
	var b: Barrier = Cage.new() if kind == "cage" else Sanctuary.new()
	b.position = at
	b.radius = radius
	b.life = life
	b.enemies = mgr
	b.enforce = is_host
	b.deal = false
	world.add_child(b)


## 빛의 벽 공통: 둥근 벽, 적 투사체 막기, 빛기둥 그림
class Barrier extends Node2D:
	var radius := 50.0
	var life := 5.0
	var damage := 20.0
	var crit := false
	var enemies: EnemyManager
	var camera: Node
	## 이 화면의 적을 막나 (방장·혼자)
	var enforce := true
	## 피해를 넣나 (놓은 사람)
	var deal := true
	var tint := Color(2.2, 2.0, 1.2)
	var _t := 0.0
	var _shots := {}  ## 적 투사체 → 지난 프레임에 안에 있었나

	func _ready() -> void:
		z_index = 9
		Fx.ring(get_parent(), global_position, radius, tint, 0.3)

	func _physics_process(delta: float) -> void:
		_t += delta
		if _t >= life:
			_end()
			queue_free()
			return
		if enforce and enemies != null:
			_hold(delta)
		_block_shots()
		queue_redraw()

	## 적 막기 (하위 클래스)
	func _hold(_delta: float) -> void:
		pass

	## 끝날 때 (하위 클래스)
	func _end() -> void:
		pass

	## 벽을 넘어가는(들어오거나 나가는) 적 투사체는 막힌다
	func _block_shots() -> void:
		var seen := {}
		for b in get_parent().get_children():
			if not (b is EnemyProjectile) or b.friendly or b.is_queued_for_deletion():
				continue
			var inside: bool = b.global_position.distance_to(global_position) < radius
			if _shots.has(b) and bool(_shots[b]) != inside and _blocks(bool(_shots[b])):
				Fx.ring(get_parent(), b.global_position, 5.0, tint, 0.15)
				b.queue_free()
				continue
			seen[b] = inside
		_shots = seen

	## was_inside 쪽에서 넘어가려는 투사체를 막나
	func _blocks(_was_inside: bool) -> bool:
		return true

	## 적을 벽 안(inside=true)이나 밖으로 밀어 둔다 — 벽 쪽으로 향한 밀림은 지운다
	func _keep(e: Enemy, inside: bool) -> void:
		var d := e.global_position - global_position
		var dist := d.length()
		var n := d / dist if dist > 0.01 else Vector2.RIGHT
		if inside:
			var r_in := maxf(radius - 3.0, 2.0)
			if dist > r_in:
				_put(e, global_position + n * r_in)
				var out := e.knock.dot(n)
				if out > 0.0:
					e.knock -= n * out
		else:
			var r_out := radius + e.radius + 2.0
			if dist < r_out:
				_put(e, global_position + n * r_out)
				var into := e.knock.dot(n)
				if into < 0.0:
					e.knock -= n * into

	## 벽(던전 벽) 속으로는 옮기지 않는다
	func _put(e: Enemy, to: Vector2) -> void:
		if enemies != null and enemies.dungeon != null and enemies.dungeon.is_wall(to):
			return
		e.global_position = to

	func _draw() -> void:
		var fade := clampf((life - _t) / 0.3, 0.0, 1.0) * clampf(_t / 0.12, 0.0, 1.0)
		var col := Color(tint, 0.8 * fade)
		draw_circle(Vector2.ZERO, radius, Color(1.4, 1.3, 0.8, 0.07 * fade))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 40, col, 1.5)
		draw_arc(Vector2.ZERO, radius - 3.0, 0, TAU, 40, Color(col, 0.35 * fade), 1.0)
		# 빛기둥: 둘레에 위로 솟은 빛줄기 (살짝 일렁임)
		var n := maxi(8, int(radius / 6.0))
		for i in n:
			var a := TAU * i / n
			var base := Vector2(cos(a) * radius, sin(a) * radius * 0.92)
			var h := 18.0 + 4.0 * sin(_t * 6.0 + i)
			draw_line(base, base - Vector2(0, h), Color(col, 0.55 * fade), 1.0)
			draw_circle(base - Vector2(0, h), 1.0, Color(col, 0.7 * fade))


## 빛의 감옥: 한 번 안에 들어온 적은 못 나간다 (밖→안은 열림). 보스는 BOSS_HOLD초만
class Cage extends Barrier:
	const BOSS_HOLD := 1.5
	const PER_FOE := 0.2
	const MAX_FOES := 10
	var caged := {}   ## 갇힌 적 → 갇힌 때
	var _freed := {}  ## 깨고 나간 보스 (다시 안 가둠)

	func _hold(_delta: float) -> void:
		for e in enemies.in_radius(global_position, radius + 40.0):
			if e.dead or e.def.prop != "" or _freed.has(e):
				continue
			if caged.has(e):
				if e.is_boss_unit() and _t - float(caged[e]) > BOSS_HOLD:
					caged.erase(e)
					_freed[e] = true
					e.stun(0.5)
					Fx.ring(get_parent(), e.body_center(), e.radius + 10.0, tint, 0.3)
					Fx.text(get_parent(), e.body_center() - Vector2(0, 20), "우리를 부숨!", Color("ffd34d"), 10)
					continue
				_keep(e, true)
			elif e.global_position.distance_to(global_position) <= radius:
				caged[e] = _t
		# 사라진 적 정리
		for e in caged.keys():
			if not is_instance_valid(e) or e.dead:
				caged.erase(e)

	func _blocks(was_inside: bool) -> bool:
		return was_inside  # 안에서 나가려는 것만 막는다

	## 무너지며 심판
	func _end() -> void:
		var inside: Array[Enemy] = []
		if enemies != null:
			for e in enemies.in_radius(global_position, radius + 4.0):
				if not e.dead and e.def.prop == "":
					inside.append(e)
		var n := inside.size()
		var w := get_parent()
		Fx.ring(w, global_position, radius, Color(2.6, 2.4, 1.4), 0.35)
		Fx.ring(w, global_position, radius * 0.5, Color(2.8, 2.8, 2.0), 0.25)
		Sfx.play("explode")
		if camera != null and is_instance_valid(camera):
			camera.shake(3.0 + minf(n, 10) * 0.3)
		if n >= 3:
			Fx.text(w, global_position - Vector2(0, radius * 0.6), "심판! x%d" % n, Color("ffe98a"), 12)
		if not deal:
			return
		var hit := damage * (1.0 + PER_FOE * mini(n, MAX_FOES))
		for e in inside:
			RunStats.src = "skill"
			e.take_damage(hit, e.body_center() - global_position, 60.0, crit)


## 성역 (부활의 기적): 적이 절대 못 들어온다 — 안에 있던 적은 벽 밖으로 밀려난다. 투사체도 못 들어옴
class Sanctuary extends Barrier:
	func _ready() -> void:
		tint = Color(1.6, 2.4, 1.6)
		super()

	func _hold(_delta: float) -> void:
		for e in enemies.in_radius(global_position, radius + 30.0):
			if e.dead or e.def.prop != "":
				continue
			_keep(e, false)

	func _blocks(was_inside: bool) -> bool:
		return not was_inside  # 밖에서 들어오려는 것만 막는다
