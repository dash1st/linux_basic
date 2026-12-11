extends Skill
## 원소술사 R(궁극기) — 유성우: duration초 동안 value개의 유성이 주변 적에게 떨어진다 (현재 원소).
## 떨어질 자리에 0.35초 예고 원이 보인다.

var _left := 0
var _gap := 0.2
var _timer := 0.0


func _activate() -> void:
	_left = int(def.value)
	_gap = def.duration / maxf(def.value, 1.0)
	_timer = 0.0
	var col := Elements.color(Enemy.element)
	kit.time_fx.hitstop(0.08)
	kit.screen_fx.vignette(Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.6), def.duration - 0.3)
	kit.screen_fx.cutin("유성우", Color(col.r * 0.5, col.g * 0.5, col.b * 0.5))
	Sfx.play("wall")


func _tick(delta: float) -> void:
	_timer -= delta
	while _timer <= 0.0 and _left > 0:
		_timer += _gap
		_left -= 1
		_drop()


func _drop() -> void:
	var p := kit.player
	var pool := kit.enemies.in_radius(p.global_position, 170.0)
	var at: Vector2
	if pool.is_empty():
		at = p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(30.0, 110.0)
	else:
		at = (pool.pick_random() as Enemy).global_position
	var m := Meteor.new()
	m.position = at
	m.radius = area()
	m.damage = dmg()
	m.crit = crit
	m.knockback = def.knockback
	m.kit = kit
	m.color = Elements.color(Enemy.element)
	kit.world.add_child(m)


class Meteor extends Node2D:
	const WARN := 0.35
	var radius := 22.0
	var damage := 20.0
	var crit := false
	var knockback := 100.0
	var color := Color.WHITE
	var kit: SkillSet
	var _t := 0.0

	func _ready() -> void:
		z_index = 14

	func _process(delta: float) -> void:
		_t += delta
		if _t >= WARN:
			for e in kit.enemies.in_radius(global_position, radius):
				RunStats.src = "skill"
				e.take_damage(damage, e.global_position - global_position, knockback, crit)
			Fx.ring(get_parent(), global_position, radius, color, 0.3)
			kit.camera.shake(1.5)
			Sfx.play("explode")
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / WARN
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 24, Color(color, 0.8), 1.0)
		draw_circle(Vector2.ZERO, radius * k, Color(color, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 떨어지는 불덩이
		var fall := Vector2(-40, -120) * (1.0 - k)
		draw_circle(fall, 4.0, color)
		draw_line(fall, fall + Vector2(-10, -30), Color(color, 0.5), 2.0)
