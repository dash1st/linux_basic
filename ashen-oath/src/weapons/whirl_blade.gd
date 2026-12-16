class_name WhirlBlade
extends Weapon
## 0.21.2 회전 베기 (방패기사 4번째 무기, 점검 17번: 직업 무기가 3개뿐이라 칸이 남았다).
## 쿨타임마다 몸 둘레 area() 반경을 한 바퀴 베고, 맞은 적을 바깥으로 민다. 둘레에 적이 없으면 기다린다.
## 갈래: "twice" 회오리(0.25초 뒤 한 번 더, 피해 x0.7) / "parry_fire" 칼바람(밀기 2배, 패링 성공 시 즉시)

const SECOND := 0.25


func fire() -> bool:
	var c := player.global_position - Vector2(0, 6)
	if enemies.in_radius(c, area()).is_empty():
		return false
	_spin(c, 1.0)
	if has("twice"):
		get_tree().create_timer(SECOND, false).timeout.connect(func():
			if is_instance_valid(self) and player != null and not player.dead:
				_spin(player.global_position - Vector2(0, 6), 0.7))
	return true


func _spin(c: Vector2, mult: float) -> void:
	var push := knockback() * (2.0 if has("parry_fire") else 1.0)
	for e in enemies.in_radius(c, area()):
		RunStats.src = def.id
		e.take_damage(damage() * mult, e.global_position - c, push)
	spawn_fx(world, c, area(), player.facing.angle())
	Sfx.play("swing")


## 칼 궤적 (협동 상대 화면에서도 씀)
static func spawn_fx(parent: Node, at: Vector2, radius: float, start: float) -> void:
	if parent == null:
		return
	var s := Sweep.new()
	s.position = at
	s.radius = radius
	s.start = start
	parent.add_child(s)


class Sweep extends Node2D:
	const LIFE := 0.22
	var radius := 30.0
	var start := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE + 0.12:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / LIFE, 0.0, 1.0)
		var head := start + TAU * k
		var fade := clampf(1.0 - (_t - LIFE) / 0.12, 0.0, 1.0)
		# 꼬리가 길게 흐려지는 은빛 호 (y는 0.62로 눌러 바닥에 누운 원처럼)
		for i in 10:
			var a0 := head - 0.32 * (i + 1)
			var a1 := head - 0.32 * i
			var col := Color(1.6, 1.7, 2.0, (0.9 - i * 0.08) * fade)
			draw_line(_p(a0), _p(a1), col, 2.0 if i < 3 else 1.0)
		draw_circle(_p(head), 1.5, Color(2.0, 2.0, 2.2, fade))

	func _p(a: float) -> Vector2:
		return Vector2(cos(a) * radius, sin(a) * radius * 0.62)
