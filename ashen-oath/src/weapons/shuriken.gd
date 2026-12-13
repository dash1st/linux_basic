class_name Shuriken
extends Weapon
## 표창 (그림자 사냥꾼): 가까운 적에게 날아가 맞으면 다음 적에게 튄다 (amount번 튐).
## 갈래: 칼날 폭풍(더 자주·한 번 더) / 그림자 표식(맞은 적 약점 노출).

const RANGE := 170.0
const JUMP := 90.0


func fire() -> bool:
	var first := enemies.nearest(player.body_center(), RANGE)
	if first == null:
		return false
	var s := Star.new()
	s.position = player.body_center()
	s.target = first
	s.bounces = amount()
	s.damage = damage()
	s.knockback = knockback()
	s.speed = def.stat("speed", level)
	s.mark = has("mark")
	s.enemies = enemies
	world.add_child(s)
	aim = (first.body_center() - player.body_center()).normalized()
	Sfx.play("swing")
	return true


## 튀어 다니는 표창. ghost = 상대 화면용 (피해 없이 겨냥 방향으로만 날아감)
class Star extends Node2D:
	var target: Enemy
	var bounces := 2
	var damage := 8.0
	var knockback := 20.0
	var speed := 260.0
	var mark := false
	var ghost := false
	var velocity := Vector2.ZERO
	var enemies: EnemyManager
	var _hit := {}
	var _life := 1.6
	var _spin := 0.0

	func _ready() -> void:
		z_index = 12

	func _physics_process(delta: float) -> void:
		_life -= delta
		_spin += delta * 20.0
		queue_redraw()
		if _life <= 0.0:
			queue_free()
			return
		if ghost or target == null:
			global_position += velocity * delta
			return
		if not is_instance_valid(target) or target.dead:
			_next()
			return
		var to := target.body_center() - global_position
		if to.length() < 6.0:
			_hit[target] = true
			RunStats.src = "shuriken"
			target.take_damage(damage, to, knockback)
			if mark:
				target.expose(3.0)
			bounces -= 1
			if bounces < 0:
				queue_free()
				return
			_next()
			return
		global_position += to.normalized() * speed * delta

	func _next() -> void:
		var best: Enemy = null
		var bd := Shuriken.JUMP
		for e in enemies.in_radius(global_position, Shuriken.JUMP):
			if _hit.has(e) or e.dead:
				continue
			var d := e.body_center().distance_to(global_position)
			if d < bd:
				bd = d
				best = e
		if best == null:
			queue_free()
			return
		target = best

	func _draw() -> void:
		for i in 4:
			var a := _spin + TAU * i / 4.0
			var p := Vector2.from_angle(a) * 4.0
			var side := Vector2.from_angle(a + PI / 2.0) * 1.5
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO + side, p, Vector2.ZERO - side]), Color(0.75, 0.7, 1.0))
		draw_circle(Vector2.ZERO, 1.2, Color(0.2, 0.15, 0.3))
