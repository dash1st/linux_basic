extends Skill
## 그림자 사냥꾼 Q — 칼날 폭풍: 사방으로 단검 value자루(+투사체 개수 보너스). 단검마다 적 2마리 관통.

func _activate() -> void:
	var p := kit.player
	var n := int(def.value) + kit.stats.amount_bonus * 2
	var off := p.facing.angle()
	for i in n:
		var b := Blade.new()
		b.position = p.body_center()
		b.velocity = Vector2.from_angle(off + TAU * i / n) * def.speed
		b.damage = dmg()
		b.crit = crit
		b.knockback = def.knockback
		b.enemies = kit.enemies
		kit.world.add_child(b)
	Fx.ring(kit.world, p.body_center(), 16.0, Color(1.6, 1.6, 1.8), 0.2)
	Sfx.play("swing")


class Blade extends Node2D:
	var velocity := Vector2.ZERO
	var damage := 10.0
	var crit := false
	var knockback := 60.0
	var enemies: EnemyManager
	var _life := 0.55
	var _pierce := 2
	var _hit := {}

	func _ready() -> void:
		z_index = 12
		rotation = velocity.angle()

	func _physics_process(delta: float) -> void:
		_life -= delta
		global_position += velocity * delta
		if _life <= 0.0:
			queue_free()
			return
		for e in enemies.in_radius(global_position, 6.0):
			if _hit.has(e):
				continue
			_hit[e] = true
			RunStats.src = "skill"
			e.take_damage(damage, velocity, knockback, crit)
			_pierce -= 1
			if _pierce <= 0:
				queue_free()
				return

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_line(Vector2(-5, 0), Vector2(4, 0), Color(1.8, 1.8, 2.0), 2.0)
		draw_line(Vector2(-9, 0), Vector2(-5, 0), Color(0.8, 0.8, 1.2, 0.4), 1.0)
