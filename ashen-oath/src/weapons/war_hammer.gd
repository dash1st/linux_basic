class_name WarHammer
extends Weapon
## 전쟁 망치 (방패기사): 가까운 적 무리에 하늘에서 망치를 내리찍는다 — 원형 충격 피해 + 짧은 기절.
## 갈래: 지진(0.35초 뒤 더 넓은 여진) / 파쇄(맞은 적 약점 노출).

const RANGE := 150.0


func fire() -> bool:
	var first := enemies.nearest(player.global_position, RANGE)
	if first == null:
		return false
	var at := first.global_position
	_slam(at, area(), damage())
	act_pts.append(at)
	if has("aftershock"):
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_callback(func(): _slam(at, area() * 1.4, damage() * 0.5))
	return true


func _slam(at: Vector2, r: float, dmg: float) -> void:
	for e in enemies.in_radius(at, r):
		RunStats.src = "war_hammer"
		e.take_damage(dmg, e.global_position - at, knockback())
		if not e.is_boss_unit():  # 자동 무기 기절은 보스 제외
			e.stun(0.4)
		if has("shatter"):
			e.expose(3.0)
	HammerFx.spawn(world, at, r)
	Sfx.play("explode")


## 내리찍는 망치 그림 + 충격파 (상대 화면에서도 같이 씀)
class HammerFx extends Node2D:
	var radius := 24.0
	var _t := 0.0

	static func spawn(parent: Node, at: Vector2, r: float) -> void:
		var h := HammerFx.new()
		h.position = at
		h.radius = r
		parent.add_child(h)

	func _ready() -> void:
		z_index = 14

	func _process(delta: float) -> void:
		_t += delta
		if _t >= 0.4:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var drop := clampf(_t / 0.12, 0.0, 1.0)
		if drop < 1.0:
			# 떨어지는 망치 머리
			var y := lerpf(-60.0, -6.0, drop * drop)
			draw_rect(Rect2(-6, y - 5, 12, 9), Color(0.75, 0.7, 0.65))
			draw_rect(Rect2(-1, y - 18, 2, 13), Color(0.55, 0.38, 0.2))
		else:
			var k := (_t - 0.12) / 0.28
			draw_arc(Vector2.ZERO, radius * (0.4 + 0.6 * k), 0, TAU, 28, Color(1.8, 1.4, 0.9, 1.0 - k), 2.0)
			draw_circle(Vector2.ZERO, radius * 0.35 * (1.0 - k), Color(1.4, 1.1, 0.7, 0.5 * (1.0 - k)))
