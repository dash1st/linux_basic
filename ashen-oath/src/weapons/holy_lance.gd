class_name HolyLance
extends Weapon
## 빛의 창 (성직자): 가까운 적 쪽으로 곧은 빛줄기를 내리꽂는다 — 길이 LENGTH, 굵기 area, 닿는 적 모두 관통.
## 갈래: 심판의 창(피해·굵기) / 빛의 부채(창 +2, 부채꼴).

const RANGE := 170.0
const LENGTH := 170.0


func fire() -> bool:
	var origin := player.body_center()
	var first := enemies.nearest(origin, RANGE)
	if first == null:
		return false
	var base := (first.body_center() - origin).normalized()
	aim = base
	var n := amount()
	for i in n:
		var dir := base.rotated(0.0 if n == 1 else lerpf(-0.45, 0.45, float(i) / (n - 1)))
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
