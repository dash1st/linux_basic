class_name HawkWeapon
extends Weapon
## 0.21.2 사냥매 (엘프 레인저 4번째 무기): 머리 위를 도는 매가 쿨타임마다 가까운 적 amount마리에게 차례로 내리꽂힌다.
## 매 공격은 피해 + 짧은 넉백. 사거리 RANGE.
## 갈래: "mark" 매의 눈(맞은 적 3초 약점 노출) / "flock" 매 떼(개수 +2, 내리꽂힌 자리 둘레 FLOCK_R에도 피해 절반)

const RANGE := 190.0
const DIVE := 0.18
const GAP := 0.12
const FLOCK_R := 18.0

var _t := 0.0


func fire() -> bool:
	var c := player.global_position
	var targets := enemies.in_radius(c, RANGE)
	if targets.is_empty():
		return false
	targets.sort_custom(func(a, b): return a.global_position.distance_squared_to(c) < b.global_position.distance_squared_to(c))
	act_pts = []
	for i in mini(amount(), targets.size()):
		var e: Enemy = targets[i]
		act_pts.append(e.global_position)
		get_tree().create_timer(GAP * i, false).timeout.connect(_dive.bind(e))
	return true


func _dive(e: Enemy) -> void:
	if not is_instance_valid(e) or e.dead or player == null or player.dead:
		return
	var d := Dive.new()
	d.position = _hawk_pos()
	d.from = _hawk_pos()
	d.to_node = e
	d.weapon = self
	world.add_child(d)


func strike(e: Enemy, dir: Vector2) -> void:
	RunStats.src = def.id
	e.take_damage(damage(), dir, knockback())
	if has("mark"):
		e.expose(3.0)
	if has("flock"):
		for o in enemies.in_radius(e.global_position, FLOCK_R):
			if o != e:
				o.take_damage(damage() * 0.5, o.global_position - e.global_position, knockback() * 0.5)


func _hawk_pos() -> Vector2:
	return player.global_position + Vector2(cos(_t * 2.2) * 14.0, -26.0 + sin(_t * 4.4) * 3.0)


func _physics_process(delta: float) -> void:
	super(delta)
	_t += delta
	queue_redraw()


func _draw() -> void:
	if player == null or player.dead:
		return
	draw_bird(self, _hawk_pos() - global_position, cos(_t * 2.2 + PI / 2.0) < 0.0, _t)


static func draw_bird(ci: CanvasItem, p: Vector2, left: bool, t: float) -> void:
	var s := -1.0 if left else 1.0
	var flap := sin(t * 14.0) * 2.0
	var body := Color(0.55, 0.38, 0.22)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-4 * s, 0), p + Vector2(-1 * s, -3 + flap), p + Vector2(1 * s, 0)]), body.darkened(0.2))
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(4 * s, 0), p + Vector2(1 * s, -3 + flap), p + Vector2(-1 * s, 0)]), body)
	ci.draw_rect(Rect2(p + Vector2(-1.5, -1), Vector2(3, 2.5)), body.lightened(0.2))
	ci.draw_rect(Rect2(p + Vector2(1.5 * s - 0.5, -1.5), Vector2(1, 1)), Color("facb3e"))


class Dive extends Node2D:
	var from := Vector2.ZERO
	var to_node: Node2D
	var to := Vector2.ZERO
	var weapon: HawkWeapon  ## null = 협동 상대 화면의 그림만
	var _t := 0.0
	var _done := false

	func _physics_process(delta: float) -> void:
		_t += delta
		if to_node != null and is_instance_valid(to_node):
			to = (to_node as Node2D).global_position - Vector2(0, 6)
		var k := clampf(_t / DIVE, 0.0, 1.0)
		global_position = from.lerp(to, k * k)
		if k >= 1.0 and not _done:
			_done = true
			if weapon != null and is_instance_valid(weapon) and to_node is Enemy and is_instance_valid(to_node) and not (to_node as Enemy).dead:
				weapon.strike(to_node as Enemy, to - from)
			Fx.ring(get_parent(), to, 8.0, Color(1.8, 1.4, 0.8), 0.15)
		if _t >= DIVE + 0.1:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var back := (from - to).normalized() * 6.0
		draw_line(Vector2.ZERO, back, Color(1.6, 1.3, 0.9, 0.6), 1.0)
		HawkWeapon.draw_bird(self, Vector2.ZERO, to.x < from.x, _t * 3.0)
