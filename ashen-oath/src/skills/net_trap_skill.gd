extends Skill
## 레인저 E — 그물 던지기: 앞쪽 70px에 그물 → 범위 안 적을 stun초 묶음(보스는 30%) + 약한 피해.
## 묶인 적은 화살·덫·용암으로 몰아 잡기 좋다.

func _activate() -> void:
	var p := kit.player
	var dir := p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT
	var at := p.global_position + dir * 70.0
	var f := LobFlask.new()
	f.from = p.body_center()
	f.to = at
	f.time = 0.3
	f.height = 18.0
	f.tint = Color(1.4, 1.3, 0.9)
	f.land = _land
	kit.world.add_child(f)
	Sfx.play("swing")


func _land(at: Vector2) -> void:
	var n := NetFx.new()
	n.position = at
	n.radius = area()
	n.life = def.stun
	kit.world.add_child(n)
	Sfx.play("parry_thump")
	for e in kit.enemies.in_radius(at, area()):
		if e.def.prop != "":
			continue
		e.stun(def.stun * (0.3 if e is Boss else 1.0))
		RunStats.src = "skill"
		e.take_damage(dmg(), Vector2.ZERO, 0.0, crit)


class NetFx extends Node2D:
	var radius := 50.0
	var life := 2.5
	var _t := 0.0

	func _ready() -> void:
		z_index = 3

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > life:
			queue_free()

	func _draw() -> void:
		var a := clampf((life - _t) / 0.4, 0.0, 1.0) * 0.8
		var r := radius * minf(1.0, _t * 8.0)
		var col := Color(0.9, 0.85, 0.65, a)
		draw_arc(Vector2.ZERO, r, 0, TAU, 24, col, 1.0)
		for k in 6:
			var ang := TAU * k / 6.0
			draw_line(Vector2.from_angle(ang) * r, Vector2.from_angle(ang + PI) * r, Color(col, a * 0.6), 1.0)
		draw_arc(Vector2.ZERO, r * 0.5, 0, TAU, 16, Color(col, a * 0.6), 1.0)
