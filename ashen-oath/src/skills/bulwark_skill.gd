extends Skill
## 방패기사 R(궁극기) — 성벽: duration초 동안 플레이어 주위에 원형 방벽.
## 방벽 안으로 들어온 적은 바깥으로 튕겨 나가며 피해, 적 공격은 막힌다.
## 성벽 중 패링하면 지속 +1초 (SkillSet이 처리).
## 0.20.10 (사용자 요청 — 거의 무적, 동료를 지키는 벽):
##  - 적 투사체는 성벽 안으로 못 들어온다, 안에 선 사람(나·동료)은 받는 피해 -90% (GuardZone)
##  - 안의 적은 방장 화면에서 늘 바깥으로 밀려난다 (손님이 친 성벽도)
##  - PULSE초마다 성벽 밀쳐 내기: 벽 바깥 PULSE_REACH까지의 적을 크게 튕겨 내고 피해·짧은 기절

const TOUCH_INTERVAL := 0.4
const PULSE := 1.5
const PULSE_REACH := 45.0

var _pulse := PULSE

var _fx: WallFx
var _touch := {}


func _activate() -> void:
	var p := kit.player
	p.walled = true
	_touch.clear()
	_pulse = PULSE
	GuardZone.add(p, area(), def.duration)
	_fx = WallFx.new()
	_fx.radius = area()
	p.add_child(_fx)
	kit.time_fx.hitstop(0.08)
	kit.screen_fx.vignette(Color(1.0, 0.75, 0.3, 0.7), def.duration - 0.4)
	kit.screen_fx.cutin("성벽", UiKit.GOLD)
	kit.camera.shake(4.0)
	# 펼쳐지는 순간 안쪽 적을 한 번 크게 밀어냄
	var c := p.global_position
	for e in kit.enemies.in_radius(c, area() + 6.0):
		var out := (e.global_position - c).normalized()
		RunStats.src = "skill"
		e.take_damage(dmg() * 2.0, out, def.knockback * 1.5, crit)
		_touch[e] = TOUCH_INTERVAL
	Fx.ring(kit.world, c - Vector2(0, 4), area() + 10.0, Color(2.0, 1.6, 0.7), 0.4)
	_clear_shots(c, area() + 4.0)
	Sfx.play("wall")


## 이미 안에 있던 적 투사체도 지움
func _clear_shots(c: Vector2, r: float) -> void:
	for n in kit.world.get_children():
		if n is EnemyProjectile and not (n as EnemyProjectile).friendly and n.global_position.distance_to(c) <= r:
			(n as EnemyProjectile)._blocked()


## 성벽 밀쳐 내기: 벽 바깥까지 닿는 충격파
func _push_wave(c: Vector2) -> void:
	var r := area()
	for e in kit.enemies.in_radius(c, r + PULSE_REACH):
		var out := e.global_position - c
		out = out.normalized() if out.length() > 0.5 else Vector2.RIGHT.rotated(randf() * TAU)
		RunStats.src = "skill"
		e.take_damage(dmg(), Vector2.ZERO, 0.0, crit)
		if not e.is_boss_unit():
			e.stun(0.4)
		e.shove(out * 380.0, 0.0, c)
	Fx.ring(kit.world, c - Vector2(0, 4), r + PULSE_REACH, Color(2.0, 1.6, 0.7), 0.3)
	Fx.ring(kit.world, c - Vector2(0, 4), r + 4.0, Color(2.2, 1.9, 1.0), 0.2)
	kit.camera.shake(2.0)
	Sfx.play("wall")


func _tick(delta: float) -> void:
	var c := kit.player.global_position
	GuardZone.add(kit.player, area(), active_t + 0.05)  # 패링으로 늘어난 시간까지
	_pulse -= delta
	if _pulse <= 0.0:
		_pulse = PULSE
		_push_wave(c)
	for e in _touch.keys():
		_touch[e] -= delta
		if _touch[e] <= 0.0 or not is_instance_valid(e):
			_touch.erase(e)
	var r := area()
	for e in kit.enemies.in_radius(c, r):
		var out := e.global_position - c
		out = out.normalized() if out.length() > 0.5 else Vector2.RIGHT.rotated(randf() * TAU)
		if not _touch.has(e):
			e.shove(out * def.knockback, 0.0, c)  # 손님이면 방장에게 (방장 화면은 EnemyManager도 밀어낸다)
			_touch[e] = TOUCH_INTERVAL
			RunStats.src = "skill"
			e.take_damage(dmg(), Vector2.ZERO, 0.0, crit)
	if is_instance_valid(_fx):
		_fx.left = active_t / maxf(def.duration, 0.01)


func _finish() -> void:
	kit.player.walled = false
	GuardZone.remove(kit.player)
	if is_instance_valid(_fx):
		_fx.collapse()


## 방벽 그림: 돌아가는 방패 조각 고리
class WallFx extends Node2D:
	var radius := 40.0
	var left := 1.0
	var _t := 0.0
	var _grow := 0.0

	func _ready() -> void:
		z_index = 8
		position = Vector2(0, -6)

	func _process(delta: float) -> void:
		_t += delta
		_grow = minf(1.0, _grow + delta * 6.0)
		queue_redraw()

	func collapse() -> void:
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.tween_callback(queue_free)

	func _draw() -> void:
		var r := radius * ease(_grow, 0.4)
		var blink := 1.0 if left > 0.2 else (0.5 + 0.5 * sin(_t * 30.0))
		draw_circle(Vector2.ZERO, r, Color(1.2, 0.9, 0.4, 0.10 * blink))
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(2.0, 1.6, 0.7, 0.8 * blink), 1.5)
		var n := 12
		for i in n:
			var a := _t * 1.6 + TAU * i / n
			var p := Vector2.from_angle(a) * r
			var tangent := Vector2.from_angle(a + PI / 2.0)
			var normal := Vector2.from_angle(a)
			var pts := PackedVector2Array([
				p - tangent * 4.0 - normal * 2.0, p + tangent * 4.0 - normal * 2.0,
				p + tangent * 3.0 + normal * 3.0, p - tangent * 3.0 + normal * 3.0,
			])
			draw_colored_polygon(pts, Color(1.4, 1.2, 0.8, blink))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.3, 0.2, 0.1, blink), 1.0)
