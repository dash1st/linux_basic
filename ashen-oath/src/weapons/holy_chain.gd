class_name HolyChain
extends Weapon
## 0.20.20 빛의 사슬 (성직자 시작 무기 — 성스러운 오라를 바꿈, 사용자 요청)
## 재사용마다 RANGE 안 가까운 적 amount()마리에게 빛의 사슬 → area()초 묶음(기절) + 피해.
## 아직 안 묶인 적부터 (같은 적만 계속 묶지 않게). 보스는 묶이지 않고 피해만.
## 갈래: gather 인도의 사슬 — 묶은 적을 한데 끌어 모음 (가까이 빛의 감옥이 있으면 그 안으로)
##       mark 심판의 사슬 — 묶인 적 MARK초 심판의 낙인(약점 노출)
## 요정의 광폭(FairyVisitor) 중엔 피해·개수·속도가 엄청 늘어난다 (Weapon.frenzied)

const RANGE := 150.0
const MARK := 3.0
const CAGE_REACH := 240.0


func fire() -> bool:
	var origin := player.body_center()
	var reach := RANGE * (1.5 if frenzied() else 1.0)
	var picks := targets(enemies, origin, reach, amount())
	if picks.is_empty():
		return false
	var bind := area()
	var dest := Vector2.INF
	if has("gather"):
		dest = _cage_spot(origin)
		if dest == Vector2.INF:
			var sum := Vector2.ZERO
			for e in picks:
				sum += e.global_position
			dest = sum / picks.size()
	act_pts = []
	for e in picks:
		if not e.is_boss_unit():
			e.stun(bind)
		if has("mark"):
			e.expose(MARK)
		RunStats.src = "holy_chain"
		e.take_damage(damage(), Vector2.ZERO, 0.0)
		if dest != Vector2.INF and not e.is_boss_unit() and not e.dead:
			var to := dest - e.global_position
			var d := to.length()
			if d > 6.0:
				# 밀림은 초당 600씩 줄어드니 거리만큼 딱 끌려가는 빠르기
				e.shove(to / d * minf(sqrt(2.0 * 600.0 * d), 460.0), 0.0, origin)
		ChainFx.spawn(world, player, e, maxf(bind, 0.35), frenzied())
		act_pts.append(e.body_center())
	aim = (picks[0].body_center() - origin).normalized()
	Sfx.play("ring")
	return true


## 묶을 적 고르기: 아직 안 묶인 적 먼저, 가까운 순 (지형지물 제외)
static func targets(mgr: EnemyManager, from: Vector2, reach: float, count: int) -> Array[Enemy]:
	var pool: Array[Enemy] = []
	for e in mgr.in_radius(from, reach):
		if e.dead or e.untargetable or e.def.prop != "":
			continue
		pool.append(e)
	pool.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var ab := a.stun_t > 0.0
		var bb := b.stun_t > 0.0
		if ab != bb:
			return bb
		return a.body_center().distance_squared_to(from) < b.body_center().distance_squared_to(from))
	return pool.slice(0, count)


## 가까이 놓인 빛의 감옥 가운데 (없으면 Vector2.INF)
func _cage_spot(from: Vector2) -> Vector2:
	for c in world.get_children():
		if c is LightCageSkill.Cage and not c.is_queued_for_deletion() and c.global_position.distance_to(from) < CAGE_REACH:
			return c.global_position
	return Vector2.INF


## 빛의 사슬 그림: 시전자와 적 사이 고리가 이어져 흔들린다 (둘 다 따라간다)
class ChainFx extends Node2D:
	var from_node: Node2D
	var from_pos := Vector2.ZERO
	var target: Node2D
	var to_pos := Vector2.ZERO
	var life := 0.6
	var wild := false
	var _t := 0.0

	static func spawn(parent: Node, src: Node2D, dst: Node2D, secs: float, frenzy: bool = false) -> ChainFx:
		var c := ChainFx.new()
		c.from_node = src
		c.target = dst
		c.life = secs
		c.wild = frenzy
		c.from_pos = src.global_position if src != null else Vector2.ZERO
		c.to_pos = dst.global_position if dst != null else Vector2.ZERO
		parent.add_child(c)
		return c

	## 협동 상대 화면: 자리만 알 때
	static func spawn_at(parent: Node, src: Node2D, at: Vector2, secs: float) -> void:
		var c := ChainFx.new()
		c.from_node = src
		c.to_pos = at
		c.life = secs
		parent.add_child(c)

	func _ready() -> void:
		z_index = 14

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		if from_node != null and is_instance_valid(from_node):
			from_pos = from_node.global_position + Vector2(0, -8)
		if target != null and is_instance_valid(target):
			var e := target as Enemy
			to_pos = e.body_center() if e != null else target.global_position
		queue_redraw()

	func _draw() -> void:
		var a := to_local(from_pos)
		var b := to_local(to_pos)
		var d := b - a
		var len := d.length()
		if len < 2.0:
			return
		var dir := d / len
		var side := dir.orthogonal()
		var fade := clampf((life - _t) / 0.2, 0.0, 1.0)
		var shoot := clampf(_t / 0.08, 0.0, 1.0)  # 처음 0.08초엔 날아가며 뻗는다
		var col := Color(2.4, 1.8, 0.8, fade) if wild else Color(2.0, 1.85, 1.1, fade)
		var links := int(len * shoot / 6.0)
		for i in links:
			var t := (i + 0.5) * 6.0
			var sway := sin(_t * 18.0 + i * 0.9) * (1.5 if wild else 0.8)
			var c := a + dir * t + side * sway
			var r := Vector2(2.2, 1.3) if i % 2 == 0 else Vector2(1.3, 2.2)
			draw_set_transform(c, dir.angle(), Vector2.ONE)
			draw_polyline(_oval(r), col, 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 묶인 쪽: 빛 고리
		if shoot >= 1.0:
			draw_arc(b, 6.0 + sin(_t * 12.0), 0, TAU, 14, Color(col, 0.8 * fade), 1.0)

	static func _oval(r: Vector2) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 9:
			var ang := TAU * k / 8.0
			pts.append(Vector2(cos(ang) * r.x, sin(ang) * r.y))
		return pts
