extends Skill
## 그림자 사냥꾼 R — 처형 (궁극기): radius 안 가까운 적 8마리 사이를 차례로 순간이동하며 벤다.
## 체력 value(30%) 이하 일반 적은 즉사. 도는 동안 무적. 끝난 자리가 벽 안이면 출발 자리로.

const HOPS := 8
const HOP_TIME := 0.12

var _targets: Array[Enemy] = []
var _start := Vector2.ZERO
var _hop_t := 0.0
var _i := 0


func _activate() -> void:
	var p := kit.player
	_start = p.global_position
	_targets.clear()
	var pool := kit.enemies.in_radius(p.body_center(), area())
	pool.sort_custom(func(a: Enemy, b: Enemy): return a.global_position.distance_squared_to(_start) < b.global_position.distance_squared_to(_start))
	for e in pool:
		if _targets.size() >= HOPS:
			break
		_targets.append(e)
	_i = 0
	_hop_t = 0.0
	p.grant_iframes(def.duration + 0.3)
	p.input_enabled = false
	kit.screen_fx.vignette(Color(0.4, 0.2, 0.9, 0.5), def.duration, 0.3)
	kit.screen_fx.cutin("처형", Color("b9a2ff"), 0.4)
	Sfx.play("charge")


func _tick(delta: float) -> void:
	_hop_t -= delta
	if _hop_t > 0.0:
		return
	_hop_t = HOP_TIME
	var p := kit.player
	while _i < _targets.size() and (not is_instance_valid(_targets[_i]) or _targets[_i].dead):
		_i += 1
	if _i >= _targets.size():
		active_t = minf(active_t, 0.01)
		return
	var e := _targets[_i]
	_i += 1
	Fx.afterimage(kit.world, p.sprite, Color(0.6, 0.4, 1.6, 0.6))
	var side := (e.global_position - p.global_position).normalized()
	p.global_position = e.global_position - side * (e.radius + 6.0)
	Fx.bolt(kit.world, p.body_center(), e.body_center(), Color(1.4, 1.0, 2.2))
	var amount := dmg()
	if not (e is Boss) and e.hp <= e.spawn_hp * def.value:
		amount = maxf(amount, e.hp + 1.0)
		Fx.text(kit.world, e.body_center() - Vector2(0, 14), "처형!", Color("ff6b9a"), 10)
	RunStats.src = "skill"
	e.take_damage(amount, side, def.knockback, true)
	kit.time_fx.hitstop_then_slowmo(0.03, 0.05, 0.6)
	kit.camera.shake(1.5)


func _finish() -> void:
	var p := kit.player
	p.input_enabled = true
	if kit.dungeon == null or not kit.dungeon.is_blocked(p.global_position, 6.0):
		return
	p.global_position = _start  # 벽 안에 끼면 출발 자리로
