class_name Fx
## 가벼운 일회성 연출: 피해 숫자, 알림 글자, 사망 연기, 원형 충격파, 잔상.

static var enabled := true
## 피해 숫자 표시 (설정에서 끌 수 있음)
static var numbers := true
## 동시에 떠 있는 피해 숫자 상한 (넘으면 작은 숫자는 건너뜀 — 노드가 쌓여 느려지는 것 방지)
const MAX_NUMBERS := 40
static var _numbers_alive := 0
## 저사양 모드 (Settings.low): 사망 연기 끔, 피해 숫자 MAX_NUMBERS_LOW개까지
static var low := false
const MAX_NUMBERS_LOW := 12


static func damage_number(parent: Node, pos: Vector2, amount: float, color: Color = Color("fff3c4"), big: bool = false) -> void:
	if not enabled or not numbers or parent == null:
		return
	if _numbers_alive >= (MAX_NUMBERS_LOW if low else MAX_NUMBERS) and not big:
		return
	_numbers_alive += 1
	var l := Label.new()
	l.tree_exited.connect(func(): _numbers_alive -= 1)
	l.text = str(roundi(amount)) + ("!" if big else "")
	UiKit.apply_font(l, 12 if big else 8)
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
	if not enabled or low or parent == null:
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


## 머리 위로 떠오르는 짧은 글자 ("패링!", "회피!")
static func text(parent: Node, pos: Vector2, msg: String, color: Color = Color.WHITE, size: int = 12) -> void:
	if not enabled or parent == null:
		return
	var l := UiKit.label(msg, size, color)
	l.position = pos - Vector2(msg.length() * size * 0.3, 0)
	l.z_index = 60
	l.scale = Vector2(1.4, 1.4)
	l.pivot_offset = Vector2(msg.length() * size * 0.3, size * 0.5)
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.12)
	tw.tween_property(l, "position:y", l.position.y - 12, 0.5).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.2)
	tw.tween_callback(l.queue_free)


## 움직이는 캐릭터의 잔상 (현재 프레임을 복사해 서서히 사라짐)
static func afterimage(parent: Node, src: AnimatedSprite2D, color: Color = Color(0.6, 0.85, 1.6, 0.55)) -> void:
	if not enabled or parent == null or src == null:
		return
	var g := Sprite2D.new()
	g.texture = src.sprite_frames.get_frame_texture(src.animation, src.frame)
	g.global_position = src.global_position
	g.rotation = src.global_rotation
	g.flip_h = src.flip_h
	g.modulate = color
	g.z_index = 5
	parent.add_child(g)
	g.global_position = src.global_position
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.tween_callback(g.queue_free)


## 번개 (두 점을 지그재그로 잇는 빛)
static func bolt(parent: Node, a: Vector2, b: Vector2, color: Color = Color(1.6, 1.8, 2.4)) -> void:
	if not enabled or parent == null:
		return
	var l := Line2D.new()
	l.width = 1.5
	l.default_color = color
	l.z_index = 16
	var n := 5
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		if i > 0 and i < n:
			p += (b - a).orthogonal().normalized() * randf_range(-4.0, 4.0)
		l.add_point(p)
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.18)
	tw.tween_callback(l.queue_free)
