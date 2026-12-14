extends Skill
## 0.20.11 원소술사 Q — 파이어월 (옛 순간이동을 바꿈). duration초 동안 걸어간 자리를 따라 불길이 깔린다 —
## 움직인 거리만큼 길어지는 불벽. 불길 한 점은 value초 동안 탄다. 지나가는 적은 계속 피해 + 화상.
## 쓰는 동안 이동 +25% (SPEED_BOOST). def: damage = 한 번 데는 피해, radius = 불길 폭

const SPEED_BOOST := 0.25

var _wall: FireWall


func _activate() -> void:
	var p := kit.player
	_wall = FireWall.new()
	_wall.follow = p
	_wall.lay_t = def.duration
	_wall.seg_life = def.value
	_wall.width = area()
	_wall.damage = dmg()
	_wall.crit = crit
	_wall.enemies = kit.enemies
	var parent: Node = kit.enemies.floor_layer if kit.enemies.floor_layer != null and is_instance_valid(kit.enemies.floor_layer) else kit.world
	parent.add_child(_wall)
	_wall.lay(p.global_position)
	p.stats.move_mult += SPEED_BOOST
	Fx.ring(kit.world, p.body_center(), 16.0, Color(2.0, 0.8, 0.3), 0.25)
	Sfx.play("fireball")


func _finish() -> void:
	kit.player.stats.move_mult -= SPEED_BOOST
