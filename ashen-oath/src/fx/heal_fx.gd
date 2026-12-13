class_name HealFx
extends Node2D
## 0.20.9 성직자 치유 효과: 성직자에서 대상까지 초록 빛줄기, 대상 위로 빛기둥과 떠오르는 십자, 퍼지는 고리, "+N"
## 대상이 움직여도 따라간다.

const LIFE := 0.9
const GREEN := Color(0.25, 1.0, 0.4)
const LIGHT := Color(0.7, 1.3, 0.75)

var target: Node2D
var from := Vector2.ZERO
var _t := 0.0
var _crosses: Array = []  # [x, 시작 지연, 속도]


static func play(parent: Node, src: Vector2, tgt: Node2D, amount: float) -> HealFx:
	var h := HealFx.new()
	h.target = tgt
	h.from = src
	h.z_index = 5
	parent.add_child(h)
	h.global_position = tgt.global_position
	var rng := RandomNumberGenerator.new()
	for i in 14:
		h._crosses.append([rng.randf_range(-14.0, 14.0), rng.randf_range(0.0, 0.35), rng.randf_range(26.0, 44.0)])
	Fx.ring(parent, tgt.global_position + Vector2(0, -6), 26.0, GREEN, 0.45)
	if amount >= 1.0:
		Fx.text(parent, tgt.global_position + Vector2(0, -30), "+%d" % roundi(amount), Color("5dff7a"), 12)
	return h


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	if is_instance_valid(target):
		global_position = target.global_position
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	# 빛줄기 (처음 0.3초)
	if _t < 0.3:
		var a := 1.0 - _t / 0.3
		var to_local := from - global_position + Vector2(0, -10)
		draw_line(to_local, Vector2(0, -8), Color(GREEN, 0.5 * a), 7.0)
		draw_line(to_local, Vector2(0, -8), Color(LIGHT, 0.95 * a), 2.0)
	# 빛기둥
	var pa := (1.0 - k) * 0.45
	draw_rect(Rect2(-12, -56, 24, 56), Color(GREEN, pa * 0.55))
	draw_rect(Rect2(-5, -56, 10, 56), Color(LIGHT, pa * 1.2))
	# 발밑 빛
	draw_circle(Vector2(0, 0), 16.0 * (0.6 + k * 0.7), Color(GREEN, (1.0 - k) * 0.45))
	# 떠오르는 십자
	for c in _crosses:
		var t: float = _t - c[1]
		if t <= 0.0:
			continue
		var y: float = -6.0 - t * c[2]
		var ca := clampf(1.0 - t / (LIFE - c[1]), 0.0, 1.0)
		var col := Color(0.45, 1.0, 0.55, ca)
		var p := Vector2(c[0], y)
		draw_line(p + Vector2(-3, 0), p + Vector2(3, 0), col, 2.0)
		draw_line(p + Vector2(0, -3), p + Vector2(0, 3), col, 2.0)
