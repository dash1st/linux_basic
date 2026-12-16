class_name WindBlade
extends Weapon
## 0.21.2 바람 칼날 (원소술사 4번째 무기): 초승달 바람 칼날 amount개가 가까운 적들 쪽으로 날아가며 모두 꿰뚫는다.
## 사거리 RANGE, 같은 칼날은 같은 적을 한 번만. 칼날 크기 = area().
## 갈래: "gust" 돌풍(맞은 적을 멀리 날림) / "skill_fire" 연속 칼날(스킬을 쓰면 즉시 한 번 더)

const RANGE := 220.0


func fire() -> bool:
	var c := player.global_position - Vector2(0, 8)
	var target := enemies.nearest(c, RANGE)
	if target == null:
		return false
	var n := amount()
	var base := (target.body_center() - c).angle()
	aim = Vector2.from_angle(base)
	for i in n:
		var off := 0.0 if n == 1 else lerpf(-0.35, 0.35, float(i) / (n - 1))
		var b := Blade.new()
		b.position = c
		b.dir = Vector2.from_angle(base + off)
		b.size = area()
		b.weapon = self
		world.add_child(b)
	Sfx.play("swing")
	return true


func hit(e: Enemy, dir: Vector2) -> void:
	RunStats.src = def.id
	e.take_damage(damage(), dir, knockback() * (3.0 if has("gust") else 1.0))


class Blade extends Node2D:
	const SPEED := 240.0
	var dir := Vector2.RIGHT
	var size := 8.0
	var weapon: WindBlade  ## null = 협동 상대 화면의 그림만
	var _gone := 0.0
	var _hit := {}

	func _physics_process(delta: float) -> void:
		position += dir * SPEED * delta
		_gone += SPEED * delta
		if _gone >= RANGE:
			queue_free()
			return
		if weapon != null and is_instance_valid(weapon):
			for e in weapon.enemies.in_radius(global_position, size):
				if not _hit.has(e):
					_hit[e] = true
					weapon.hit(e, dir)
		queue_redraw()

	func _draw() -> void:
		var a := dir.angle()
		var fade := clampf((RANGE - _gone) / 40.0, 0.0, 1.0)
		draw_arc(Vector2.ZERO, size, a - 1.1, a + 1.1, 10, Color(1.4, 2.2, 1.8, 0.9 * fade), 2.0)
		draw_arc(-dir * 3.0, size * 0.8, a - 0.9, a + 0.9, 8, Color(0.9, 1.8, 1.4, 0.5 * fade), 1.0)
