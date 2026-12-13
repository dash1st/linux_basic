extends Skill
## 방패기사 Q — 돌진: 바라보는 방향으로 방패를 앞세워 돌진, 부딪힌 적을 밀쳐내며 기절.
## 밀려난 적이 벽·기둥에 부딪히면 value배 피해 (벽꿍).
## 0.20.10 (사용자 요청):
##  - 키를 누르고 있으면 벽에 닿을 때까지 (최대 HOLD_MAX초) 계속 밀고 나간다. 짧게 누르면 예전처럼 짧게
##  - 앞에 큰 방패가 보이고, 앞의 적은 방패에 붙어 함께 밀려 간다 (벽에 닿으면 벽꿍)
##  - 처음 부딪힘·벽 충돌은 멈칫·흔들림·충격 고리로 크게

const HOLD_MAX := 1.6
const ACTION := "skill_1"

var _dir := Vector2.RIGHT
var _hit := {}
var _elapsed := 0.0
var _held := true
var _last_pos := Vector2.ZERO
var _fx: RamFx
## 테스트·터치용: true면 키를 누르고 있는 것으로 본다
var hold_override := false


func _activate() -> void:
	var p := kit.player
	var input := p.read_input()
	_dir = (input if input != Vector2.ZERO else p.facing).normalized()
	_hit.clear()
	_elapsed = 0.0
	_held = true
	_last_pos = p.global_position
	p.start_dash(_dir, def.speed, def.duration)
	Fx.ring(kit.world, p.global_position - Vector2(0, 3), 14.0, Color(1.6, 1.3, 0.8))
	kit.camera.shake(1.5)
	Sfx.play("charge")
	if is_instance_valid(_fx):
		_fx.queue_free()
	_fx = RamFx.new()
	_fx.dir = _dir
	p.add_child(_fx)


func _holding() -> bool:
	return hold_override or Input.is_action_pressed(ACTION)


func _tick(delta: float) -> void:
	var p := kit.player
	_elapsed += delta
	# 누르고 있는 동안은 돌진을 늘린다
	_held = _held and _holding()
	if _held and _elapsed < HOLD_MAX and p.is_dashing():
		active_t = maxf(active_t, 0.06)
		p.start_dash(_dir, def.speed, 0.06)
	# 벽에 막혔나 (거의 안 움직였으면)
	var moved := p.global_position.distance_to(_last_pos)
	_last_pos = p.global_position
	if _elapsed > 0.05 and moved < def.speed * delta * 0.25:
		_crash()
		return
	var first := _hit.is_empty()
	var front := p.body_center() + _dir * 6.0
	for e in kit.enemies.in_radius(front, area() + 4.0):
		if _hit.has(e):
			# 이미 부딪힌 적은 방패 앞에 붙여 함께 밀고 간다
			if not e.dead and is_instance_valid(e):
				e.knock = _dir * def.speed * 1.05
			continue
		_hit[e] = true
		var d := dmg()
		e.stun(def.stun)
		RunStats.src = "skill"
		e.take_damage(d, _dir, def.knockback, crit)
		if not e.dead:
			e.slam_damage = d * (def.value - 1.0)
		Fx.ring(kit.world, e.body_center(), 10.0, Color(2.0, 1.7, 0.9), 0.15)
	if first and not _hit.is_empty():
		kit.time_fx.hitstop(0.06)
		kit.camera.shake(4.0)
		Fx.ring(kit.world, front, 20.0, Color(2.2, 1.8, 1.0), 0.25)
		Fx.text(kit.world, front - Vector2(0, 16), "쾅!", Color("ffd38a"), 11)
		Sfx.play("hit_heavy")


## 벽에 부딪혀 멈춤
func _crash() -> void:
	var p := kit.player
	var at := p.body_center() + _dir * 8.0
	Fx.ring(kit.world, at, 22.0, Color(2.0, 1.6, 0.8), 0.3)
	Fx.ring(kit.world, at, 10.0, Color(2.4, 2.0, 1.2), 0.18)
	kit.camera.shake(5.0)
	kit.time_fx.hitstop(0.05)
	Sfx.play("hit_heavy")
	# 벽 앞의 적은 벽꿍
	for e in kit.enemies.in_radius(at, area() + 10.0):
		if not e.dead and e.slam_damage > 0.0:
			RunStats.src = "skill"
			e.take_damage(e.slam_damage, Vector2.ZERO, 0.0, true)
			e.slam_damage = 0.0
	p.start_dash(_dir, 0.0, 0.0)
	active_t = 0.0
	_finish()


func _finish() -> void:
	if is_instance_valid(_fx):
		_fx.fade()
		_fx = null


## 돌진 중 앞에 드는 큰 방패 + 뒤로 흐르는 속도선
class RamFx extends Node2D:
	var dir := Vector2.RIGHT
	var _t := 0.0
	var _out := -1.0

	func _ready() -> void:
		z_index = 6
		position = Vector2(0, -7)
		scale = Vector2(1.5, 1.5)

	func fade() -> void:
		_out = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _out >= 0.0:
			_out += delta
			if _out > 0.18:
				queue_free()
				return
		queue_redraw()

	func _draw() -> void:
		var a := 1.0 if _out < 0.0 else 1.0 - _out / 0.18
		var n := dir.orthogonal()
		var c := dir * 9.0
		# 속도선
		for i in 5:
			var off := n * (float(i) - 2.0) * 4.0
			var len := 10.0 + 6.0 * sin(_t * 40.0 + i * 1.7)
			draw_line(off - dir * 6.0, off - dir * (6.0 + len), Color(1.6, 1.4, 1.0, 0.45 * a), 1.0)
		# 앞의 빛 (부딪히는 면)
		draw_circle(c + dir * 2.0, 9.0, Color(2.0, 1.6, 0.8, 0.18 * a))
		# 방패 (연 모양: 위가 넓고 아래가 뾰족)
		var pts := PackedVector2Array([
			c + n * 7.0, c + n * 6.0 + dir * 2.5, c - n * 6.0 + dir * 2.5, c - n * 7.0,
			c - n * 4.0 - dir * 2.0, c + n * 4.0 - dir * 2.0,
		])
		draw_colored_polygon(pts, Color(0.75, 0.62, 0.42, a))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1.8, 1.5, 0.8, a), 1.5)
		draw_line(c + n * 5.0 + dir * 1.0, c - n * 5.0 + dir * 1.0, Color(1.4, 1.1, 0.6, a), 1.0)
