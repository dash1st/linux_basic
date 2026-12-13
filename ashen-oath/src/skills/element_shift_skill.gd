extends Skill
## 원소술사 E — 원소 전환: 불 → 얼음 → 번개. 모든 공격에 원소 효과가 붙는다
## (불: 화상, 얼음: 둔화, 번개: 연쇄). 바꾸는 순간 주변에 새 원소 파동.

func _on_setup() -> void:
	Enemy.element = Elements.ORDER[0]


func _activate() -> void:
	Enemy.element = Elements.next(Enemy.element)
	var p := kit.player
	var c := p.body_center()
	var col := Elements.color(Enemy.element)
	for e in kit.enemies.in_radius(c, area()):
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	Fx.ring(kit.world, c, area(), col, 0.3)
	Fx.text(kit.world, c - Vector2(0, 18), Elements.NAMES[Enemy.element] + "!", Color(col.r * 0.5, col.g * 0.5, col.b * 0.5))
	Sfx.play("shout")


## HUD 칸 이름: 지금 원소
func current_name() -> String:
	return Elements.NAMES.get(Enemy.element, "")
