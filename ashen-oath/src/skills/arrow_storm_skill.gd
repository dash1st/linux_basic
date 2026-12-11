extends Skill
## 레인저 R(궁극기) — 폭풍 화살비: duration초 동안 value발이 둘레(radius) 적에게 쏟아진다. 한 발 = 작은 범위 피해.

var _left := 0
var _gap := 0.1
var _timer := 0.0


func _activate() -> void:
	_left = int(def.value) + kit.stats.amount_bonus * 3
	_gap = def.duration / maxf(_left, 1.0)
	_timer = 0.0
	kit.time_fx.hitstop(0.08)
	kit.screen_fx.vignette(Color(0.3, 0.5, 0.2, 0.5), def.duration - 0.3)
	kit.screen_fx.cutin("폭풍 화살비", Color("b8ff9a"))
	Sfx.play("wall")


func _tick(delta: float) -> void:
	_timer -= delta
	while _timer <= 0.0 and _left > 0:
		_timer += _gap
		_left -= 1
		_drop()


func _drop() -> void:
	var p := kit.player
	var pool := kit.enemies.in_radius(p.global_position, area())
	var at: Vector2 = (pool.pick_random() as Enemy).global_position if not pool.is_empty() else p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(30.0, area())
	var r := ArrowVolley.Rain.new()
	r.position = at
	r.radius = 18.0
	r.damage = dmg() / 3.0  # 세 번 쏟아짐
	r.enemies = kit.enemies
	kit.world.add_child(r)
