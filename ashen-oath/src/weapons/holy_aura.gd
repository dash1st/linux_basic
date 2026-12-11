class_name HolyAura
extends Weapon
## 성스러운 오라: 플레이어 주위 원 안의 적에게 쿨타임마다 피해 (항상 켜져 있음).

var _ring: AuraRing


func _ready() -> void:
	_ring = AuraRing.new()
	add_child(_ring)


func fire() -> bool:
	var c := player.global_position - Vector2(0, 4)
	_ring.radius = area()
	_ring.pulse()
	for e in enemies.in_radius(c, area()):
		RunStats.src = "holy_aura"
		e.take_damage(damage(), e.body_center() - c, knockback())
	if has("bless"):
		player.heal(1.5)
		if Weapon.main_ref != null and is_instance_valid(Weapon.main_ref):
			Weapon.main_ref.heal_partner(1.5, area(), true)
	return true


class AuraRing extends Node2D:
	var radius := 30.0
	var _t := 0.0
	var _pulse := 0.0

	func _ready() -> void:
		# z_index -1이면 바닥 타일 아래에 그려져 안 보였다 → 기본 층(반투명이라 캐릭터 위여도 괜찮다)
		position = Vector2(0, -4)

	func pulse() -> void:
		_pulse = 1.0

	func _process(delta: float) -> void:
		_t += delta
		_pulse = maxf(0.0, _pulse - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		var a := 0.35 + 0.45 * _pulse
		draw_circle(Vector2.ZERO, radius, Color(1.8, 1.6, 0.8, 0.10 + 0.12 * _pulse))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(2.2, 2.0, 1.0, a + 0.15), 1.5)
		# 안쪽에서 퍼지는 고리
		if _pulse > 0.0:
			draw_arc(Vector2.ZERO, radius * (1.0 - _pulse * 0.4), 0, TAU, 40, Color(2.2, 2.0, 1.0, _pulse * 0.6), 1.0)
