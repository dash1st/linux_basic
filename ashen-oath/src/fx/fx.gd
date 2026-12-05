class_name Fx
## 가벼운 일회성 연출: 피해 숫자, 사망 연기, 원형 충격파.

static var enabled := true


static func damage_number(parent: Node, pos: Vector2, amount: float, color: Color = Color("fff3c4")) -> void:
	if not enabled or parent == null:
		return
	var l := Label.new()
	l.text = str(roundi(amount))
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	l.position = pos + Vector2(randf_range(-4, 2), -10)
	l.z_index = 50
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 10, 0.45).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.15)
	tw.tween_callback(l.queue_free)


static func death_puff(parent: Node, pos: Vector2) -> void:
	if not enabled or parent == null:
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 20
	p.one_shot = true
	p.emitting = true
	p.amount = 10
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 55.0
	p.gravity = Vector2(0, 40)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color("d9d2c3")
	parent.add_child(p)
	p.finished.connect(p.queue_free)


## 퍼져 나가는 원 (폭발, 충격파)
static func ring(parent: Node, pos: Vector2, radius: float, color: Color, duration: float = 0.25) -> void:
	if not enabled or parent == null:
		return
	var r := RingFx.new()
	r.position = pos
	r.max_radius = radius
	r.color = color
	r.duration = duration
	parent.add_child(r)
