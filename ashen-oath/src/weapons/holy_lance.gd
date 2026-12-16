class_name HolyLance
extends Weapon
## 빛의 창 (성직자): 가까운 적 쪽으로 곧은 빛줄기를 내리꽂는다 — 길이 LENGTH, 굵기 area, 닿는 적 모두 관통.
## 갈래: 심판의 창(피해·굵기) / 빛의 부채(창 +2, 부채꼴).
## 0.20.20 갇히거나 묶이거나 낙인 찍힌 적(AimedSkill.weak)이 RANGE 안에 있으면 그쪽을 먼저 노린다.
##   요정의 광폭 중엔 창이 사방으로 쏟아진다 (Weapon.frenzied)

const RANGE := 170.0
const LENGTH := 170.0


func fire() -> bool:
	var origin := player.body_center()
	var first := _weak_target(origin)
	if first == null:
		first = enemies.nearest(origin, RANGE)
	if first == null:
		return false
	var base := (first.body_center() - origin).normalized()
	aim = base
	var n := amount()
	var spread := _frenzy_dirs(origin, n, base) if frenzied() else []
	for i in n:
		var dir := base.rotated(0.0 if n == 1 else lerpf(-0.45, 0.45, float(i) / (n - 1)))
		if not spread.is_empty():
			dir = spread[i]  # 광폭: 창마다 다른 적에게, 남는 창은 사방으로
		var w := area()
		for e in enemies.enemies:
			if not is_instance_valid(e) or e.dead or e.def.prop != "":
				continue
			var rel := e.body_center() - origin
			var along := rel.dot(dir)
			if along < 0.0 or along > LENGTH:
				continue
			if absf(rel.cross(dir)) <= w + e.radius:
				RunStats.src = "holy_lance"
				e.take_damage(damage(), dir, knockback())
		BeamFx.spawn(world, origin, dir, LENGTH, w)
	Sfx.play("thunder")
	return true


## 광폭: 가까운 적들 쪽으로 하나씩, 남는 창은 고르게 사방으로
func _frenzy_dirs(origin: Vector2, n: int, base: Vector2) -> Array:
	var foes: Array = enemies.in_radius(origin, LENGTH).filter(func(e): return not e.dead and e.def.prop == "")
	foes.sort_custom(func(a, b): return a.body_center().distance_squared_to(origin) < b.body_center().distance_squared_to(origin))
	var out := []
	for e in foes.slice(0, n):
		out.append((e.body_center() - origin).normalized())
	var rest := n - out.size()
	for k in rest:
		out.append(base.rotated(TAU * (k + 0.5) / rest))
	return out


## 노릴 만한 약한 적 (갇힘·묶임·낙인) 중 가장 가까운 것
func _weak_target(origin: Vector2) -> Enemy:
	var best: Enemy = null
	var best_d := RANGE * RANGE
	for e in enemies.in_radius(origin, RANGE):
		if e.dead or e.untargetable or e.def.prop != "" or not AimedSkill.weak(e):
			continue
		var d := e.body_center().distance_squared_to(origin)
		if d < best_d:
			best_d = d
			best = e
	return best


## 빛줄기 (상대 화면에서도 같이 씀)
class BeamFx extends Node2D:
	var dir := Vector2.RIGHT
	var length := 170.0
	var width := 5.0
	var _t := 0.0

	static func spawn(parent: Node, from: Vector2, d: Vector2, l: float, w: float) -> void:
		var b := BeamFx.new()
		b.position = from
		b.dir = d
		b.length = l
		b.width = w
		parent.add_child(b)

	func _ready() -> void:
		z_index = 13

	func _process(delta: float) -> void:
		_t += delta
		if _t >= 0.25:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var a := 1.0 - _t / 0.25
		var end := dir * length
		draw_line(Vector2.ZERO, end, Color(2.0, 1.9, 1.2, 0.35 * a), width * 2.0)
		draw_line(Vector2.ZERO, end, Color(2.4, 2.3, 1.6, a), maxf(1.0, width * 0.5))
