extends Skill
## 0.20.19 레인저 R(궁극기) — 사냥의 표식 (폭풍 화살비를 바꿈):
##  둘레(radius) 안에서 가장 강한 적 value명(+투사체 개수 보너스)에게 표식 — 보스·정예 먼저, 그다음 체력 많은 순.
##  표식된 적은 6초 동안 약점 노출(받는 피해 +25%, 동료 공격 포함) → 관통 저격이 치명타로 꽂힌다.
##  duration초 뒤 차례로 하늘에서 큰 화살이 내리꽂힌다: 표식 적에게 dmg (보스·정예 x1.5),
##  둘레 SPLASH 안 다른 적엔 절반 + stun초 기절(보스 제외). 표식 적을 이걸로 잡으면 궁극기 게이지 20% 돌려받음.
##  노릴 적이 하나도 없으면 내 둘레 세 곳에 떨어진다.

const MARK_SECS := 6.0
const SPLASH := 40.0
const STAGGER := 0.15
const REFUND := 0.2

var _marks: Array[MarkFx] = []


func _activate() -> void:
	var p := kit.player
	var picks := pick_targets(kit.enemies, p.global_position, area(), int(def.value) + kit.stats.amount_bonus)
	_marks.clear()
	var i := 0
	for e in picks:
		e.expose(MARK_SECS)
		_marks.append(_make_mark(e, e.body_center(), def.duration + i * STAGGER))
		i += 1
	if picks.is_empty():
		for k in 3:
			var at := p.global_position + Vector2.from_angle(TAU * k / 3.0 + randf()) * 60.0
			_marks.append(_make_mark(null, at, def.duration + k * STAGGER))
	active_t = def.duration + _marks.size() * STAGGER + 0.2
	Fx.ring(kit.world, p.body_center(), 18.0, Color(2.0, 0.7, 0.5), 0.35)
	Fx.text(kit.world, p.body_center() - Vector2(0, 26), "사냥 개시!", Color("ff8a5c"), 12)
	Sfx.play("shout")


## 노릴 적 고르기: 보스·정예 먼저, 같으면 체력 많은 순 (지형지물·숨은 적 제외)
static func pick_targets(mgr: EnemyManager, pos: Vector2, r: float, count: int) -> Array[Enemy]:
	var pool: Array[Enemy] = []
	for e in mgr.in_radius(pos, r):
		if e.dead or e.untargetable or e.def.prop != "":
			continue
		pool.append(e)
	pool.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var pa := 2.0 if a.is_boss_unit() else (1.0 if a.elite else 0.0)
		var pb := 2.0 if b.is_boss_unit() else (1.0 if b.elite else 0.0)
		if pa != pb:
			return pa > pb
		return a.hp > b.hp)
	return pool.slice(0, count)


func _make_mark(e: Enemy, at: Vector2, delay: float) -> MarkFx:
	var m := MarkFx.new()
	m.target = e
	m.at = at
	m.delay = delay
	m.skill = self
	kit.world.add_child(m)
	return m


## 큰 화살이 꽂힌다 (MarkFx가 부름)
func strike(e: Enemy, at: Vector2) -> void:
	var big := e != null and (e.is_boss_unit() or e.elite)
	if e != null and is_instance_valid(e) and not e.dead:
		at = e.body_center()
		RunStats.src = "skill"
		e.take_damage(dmg() * (1.5 if big else 1.0), Vector2.ZERO, 0.0, true)
		if e.dead:
			kit.add_rage(kit.config.rage_max * REFUND)
			Fx.text(kit.world, at - Vector2(0, 20), "사냥 성공!", Color("ffd34d"), 11)
	for o in kit.enemies.in_radius(at, SPLASH):
		if o == e or o.dead:
			continue
		RunStats.src = "skill"
		o.take_damage(dmg() * 0.5, o.body_center() - at, 120.0, crit)
		if not o.is_boss_unit() and o.def.prop == "":
			o.stun(def.stun)
	Fx.ring(kit.world, at, SPLASH, Color(2.2, 1.4, 0.7), 0.3)
	Fx.ring(kit.world, at, SPLASH * 0.45, Color(2.4, 2.0, 1.2), 0.2)
	kit.camera.shake(3.0)
	Sfx.play("explode")


func _finish() -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.fire_now()
	_marks.clear()


## 표식: 적 위에 붉은 과녁이 따라다니며 조여 들다가, 하늘에서 큰 화살이 떨어진다
class MarkFx extends Node2D:
	const DROP := 0.22  ## 화살이 떨어지는 시간
	var target: Enemy
	var at := Vector2.ZERO
	var delay := 1.0
	var skill
	var _t := 0.0
	var _fired := false

	func _ready() -> void:
		z_index = 30

	func _physics_process(delta: float) -> void:
		_t += delta
		if target != null and is_instance_valid(target) and not target.dead:
			at = target.body_center()
		if not _fired and _t >= delay:
			fire_now()
		if _fired and _t >= delay + 0.25:
			queue_free()
		queue_redraw()

	func fire_now() -> void:
		if _fired:
			return
		_fired = true
		_t = maxf(_t, delay)
		if skill != null and is_instance_valid(skill):
			skill.strike(target if target != null and is_instance_valid(target) else null, at)

	func _draw() -> void:
		var c := at - global_position
		var k := clampf(_t / delay, 0.0, 1.0)
		if not _fired:
			var r := lerpf(22.0, 9.0, k)
			var col := Color(2.2, 0.5, 0.35, 0.55 + 0.4 * k)
			draw_arc(c, r, _t * 3.0, _t * 3.0 + TAU, 20, col, 1.0)
			for i in 4:
				var v := Vector2.from_angle(_t * 3.0 + i * PI / 2.0)
				draw_line(c + v * (r - 3.0), c + v * (r + 4.0), col, 1.0)
			# 하늘에서 내려오는 큰 화살 (마지막 DROP초)
			var drop := clampf((_t - (delay - DROP)) / DROP, 0.0, 1.0)
			if drop > 0.0:
				var tip := c + Vector2(0, lerpf(-140.0, 0.0, drop))
				draw_line(tip - Vector2(0, 26), tip, Color(1.0, 0.8, 0.5), 2.0)
				draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 4), tip + Vector2(-4, -4), tip + Vector2(4, -4)]), Color(2.4, 2.0, 1.2))
		else:
			# 꽂힌 화살
			var a := clampf(1.0 - (_t - delay) / 0.25, 0.0, 1.0)
			draw_line(c - Vector2(0, 22), c, Color(1.0, 0.8, 0.5, a), 2.0)
