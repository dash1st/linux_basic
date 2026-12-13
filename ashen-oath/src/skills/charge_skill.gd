extends Skill
## 방패기사 Q — 돌진: 바라보는 방향으로 돌진, 부딪힌 적을 밀쳐내며 기절.
## 밀려난 적이 벽·기둥에 부딪히면 value배 피해 (벽꿍).

var _dir := Vector2.RIGHT
var _hit := {}


func _activate() -> void:
	var p := kit.player
	var input := p.read_input()
	_dir = (input if input != Vector2.ZERO else p.facing).normalized()
	_hit.clear()
	p.start_dash(_dir, def.speed, def.duration)
	Fx.ring(kit.world, p.global_position - Vector2(0, 3), 12.0, Color(1.4, 1.2, 0.9))
	Sfx.play("charge")


func _tick(_delta: float) -> void:
	var p := kit.player
	var first := _hit.is_empty()
	for e in kit.enemies.in_radius(p.body_center() + _dir * 4.0, area()):
		if _hit.has(e):
			continue
		_hit[e] = true
		var d := dmg()
		e.stun(def.stun)
		e.knock = Vector2.ZERO
		RunStats.src = "skill"
		e.take_damage(d, _dir, def.knockback, crit)
		if not e.dead:
			e.slam_damage = d * (def.value - 1.0)
	if first and not _hit.is_empty():
		kit.time_fx.hitstop(0.035)
		kit.camera.shake(2.5)
		Sfx.play("hit_heavy")
