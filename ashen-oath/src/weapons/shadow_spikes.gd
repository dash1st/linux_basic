class_name ShadowSpikes
extends Weapon
## 암흑 가시 (그림자 사냥꾼): 주변 적 amount명의 발밑에 그림자가 번지고 0.35초 뒤 가시가 솟는다 — 피해 + 둔화.
## 갈래: 가시밭(가시 +1·범위) / 피의 가시(맞힌 적마다 체력 회복).

const RANGE := 160.0
const DELAY := 0.35


func fire() -> bool:
	var pool := enemies.in_radius(player.global_position, RANGE)
	if pool.is_empty():
		return false
	pool.shuffle()
	for i in mini(amount(), pool.size()):
		var at: Vector2 = pool[i].global_position
		act_pts.append(at)
		SpikeFx.spawn(world, at, area())
		var tw := create_tween()
		tw.tween_interval(DELAY)
		tw.tween_callback(func(): _erupt(at))
	return true


func _erupt(at: Vector2) -> void:
	var healed := 0
	for e in enemies.in_radius(at, area()):
		RunStats.src = "shadow_spikes"
		e.take_damage(damage(), e.global_position - at, knockback())
		e.slow_t = maxf(e.slow_t, 1.2)
		healed += 1
	if has("leech") and healed > 0 and player != null and not player.dead:
		player.heal(0.6 * mini(healed, 4))
	Sfx.play("hit")


## 바닥 그림자 → 솟는 가시 (상대 화면에서도 같이 씀)
class SpikeFx extends Node2D:
	var radius := 14.0
	var _t := 0.0

	static func spawn(parent: Node, at: Vector2, r: float) -> void:
		var s := SpikeFx.new()
		s.position = at
		s.radius = r
		parent.add_child(s)

	func _ready() -> void:
		z_index = 11

	func _process(delta: float) -> void:
		_t += delta
		if _t >= ShadowSpikes.DELAY + 0.3:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if _t < ShadowSpikes.DELAY:
			var k := _t / ShadowSpikes.DELAY
			draw_circle(Vector2.ZERO, radius * k, Color(0.25, 0.1, 0.4, 0.45))
			return
		var k2 := (_t - ShadowSpikes.DELAY) / 0.3
		var a := 1.0 - k2
		for i in 6:
			var dir := Vector2.from_angle(TAU * i / 6.0 + 0.3)
			var base := dir * radius * 0.5
			var h := 10.0 * (1.0 - absf(k2 - 0.3))
			draw_colored_polygon(PackedVector2Array([base - Vector2(2, 0), base + Vector2(2, 0), base - Vector2(0, h)]),
				Color(0.6, 0.3, 1.0, a))
