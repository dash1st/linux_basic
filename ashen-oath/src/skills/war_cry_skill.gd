extends Skill
## 방패기사 E — 도발 함성: 주변 적을 밀쳐내고 잠깐 겁먹게(기절) 하며,
## duration초 동안 받는 피해를 value만큼 줄인다.

var _aura: Node2D


func _activate() -> void:
	var p := kit.player
	var c := p.body_center()
	for e in kit.enemies.in_radius(c, area()):
		e.stun(def.stun)
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	p.damage_taken_mult = 1.0 - def.value
	Fx.ring(kit.world, c, area(), Color(2.0, 0.9, 0.5), 0.35)
	Fx.text(kit.world, c - Vector2(0, 18), "도발!", Color("ff9a5a"))
	kit.camera.shake(2.0)
	Sfx.play("shout")
	_aura = GuardAura.new()
	p.add_child(_aura)


func _finish() -> void:
	kit.player.damage_taken_mult = 1.0
	if is_instance_valid(_aura):
		_aura.queue_free()


## 함성 지속 중 플레이어 주위의 붉은 기운
class GuardAura extends Node2D:
	var _t := 0.0

	func _ready() -> void:
		show_behind_parent = true  # 플레이어 그림 뒤 (z_index -1이면 바닥 아래로 숨어 안 보였음)
		position = Vector2(0, -2)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var a := 0.35 + 0.15 * sin(_t * 8.0)
		draw_arc(Vector2.ZERO, 11.0, 0, TAU, 20, Color(2.0, 0.8, 0.4, a), 1.5)
		draw_circle(Vector2.ZERO, 10.0, Color(1.5, 0.5, 0.3, a * 0.25))
