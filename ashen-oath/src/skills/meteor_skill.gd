extends Skill
## 원소술사 R(궁극기) — 유성우 (0.20.11 다시 만듦): duration초 동안 value개의 큰 유성이 화면의 아무 적에게나 떨어진다.
## 반경 radius(100) 안의 적은 **즉사**. 단 버티는 적:
##   - 보스·엘리트 (언제나), 악몽·지옥·심연 난이도에선 센 몹(기본 체력 STRONG_HP 이상·그 난이도 전용 적)도
##   - 버티는 적은 이번 유성우에서 처음 맞을 때 최대 체력의 [첫 비율], 그 뒤로 [다음 비율], 한 번의 유성우로 [상한]까지만 (TOUGH)
## 떨어질 자리에 WARN초 예고 원이 보인다.

const SEEK := 260.0          # 이 안(화면쯤)의 적에게 떨어진다
const STRONG_HP := 60.0
## [처음 맞을 때, 그 뒤 한 번마다, 이번 유성우 전체 상한] (최대 체력 비율)
const TOUGH := {"boss": [0.06, 0.01, 0.12], "elite": [0.35, 0.05, 0.6], "strong": [0.45, 0.05, 0.7]}

var _left := 0
var _gap := 0.2
var _timer := 0.0
## 이번 유성우에서 버티는 적이 받은 피해 (instance id → 합)
var _struck := {}


func _activate() -> void:
	_left = int(def.value)
	_gap = def.duration / maxf(def.value, 1.0)
	_timer = 0.0
	_struck = {}
	var col := Color(2.0, 0.8, 0.3)
	kit.time_fx.hitstop(0.08)
	kit.screen_fx.vignette(Color(0.9, 0.3, 0.1, 0.6), def.duration - 0.3)
	kit.screen_fx.cutin("유성우", Color(1.0, 0.4, 0.15))
	Sfx.play("wall")


func _tick(delta: float) -> void:
	_timer -= delta
	while _timer <= 0.0 and _left > 0:
		_timer += _gap
		_left -= 1
		_drop()


## 버티는 적인가 → "boss" / "elite" / "strong" / "" (즉사)
static func toughness(e: Enemy, difficulty: int) -> String:
	if e.is_boss_unit():
		return "boss"
	if e.elite:
		return "elite"
	if difficulty >= Difficulty.NIGHTMARE and (e.def.max_hp >= STRONG_HP or e.def.min_difficulty > 0):
		return "strong"
	return ""


## 유성 하나가 e에게 줄 피해
func impact_damage(e: Enemy) -> float:
	var t := toughness(e, Difficulty.active)
	if t == "":
		return maxf(e.hp, 1.0) + 1.0  # 즉사: 남은 체력만큼 (proc 없이 넣어 상성·치명타 배율이 안 붙는다)
	var id := e.get_instance_id()
	var rule: Array = TOUGH[t]
	var so_far: float = _struck.get(id, -1.0)
	var amt: float = e.spawn_hp * float(rule[1] if so_far >= 0.0 else rule[0])
	amt = minf(amt, e.spawn_hp * float(rule[2]) - maxf(so_far, 0.0))
	if amt <= 0.0:
		return 0.0
	_struck[id] = maxf(so_far, 0.0) + amt
	return amt


func _drop() -> void:
	var p := kit.player
	var pool := kit.enemies.in_radius(p.global_position, SEEK)
	var at: Vector2
	if pool.is_empty():
		at = p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 150.0)
	else:
		at = (pool.pick_random() as Enemy).global_position
	var m := Meteor.new()
	m.position = at
	m.radius = area()
	m.crit = crit
	m.knockback = def.knockback
	m.kit = kit
	m.skill = self
	kit.world.add_child(m)


class Meteor extends Node2D:
	const WARN := 0.5
	var radius := 100.0
	var crit := false
	var knockback := 100.0
	var kit: SkillSet
	var skill
	var _t := 0.0

	func _ready() -> void:
		z_index = 14

	func _process(delta: float) -> void:
		_t += delta
		if _t >= WARN:
			_impact()
			queue_free()
			return
		queue_redraw()

	func _impact() -> void:
		for e in kit.enemies.in_radius(global_position, radius):
			if not is_instance_valid(e) or e.dead:
				continue
			RunStats.src = "skill"
			var amt: float = skill.impact_damage(e) if is_instance_valid(skill) else 60.0
			if amt > 0.0:
				# 버티는 적은 원소(화상)·치명타 없이 정해진 만큼만 — 유성우 뒤 화상으로 죽지 않게
				# 즉사·버팀 모두 원소·치명타·상성 없이 정해진 만큼 (버티는 적이 화상으로 죽지 않게, 즉사 숫자가 남은 체력으로 보이게)
				e.take_damage(amt, e.global_position - global_position, knockback, false, false)
		RunStats.src = ""
		var par := get_parent()
		Fx.ring(par, global_position, radius, Color(2.2, 0.9, 0.3), 0.4)
		Fx.ring(par, global_position, radius * 0.6, Color(2.4, 1.5, 0.5), 0.3)
		Fx.ring(par, global_position, radius * 0.25, Color(2.6, 2.2, 1.2), 0.2)
		Fx.death_puff(par, global_position)
		kit.camera.shake(4.0)
		Sfx.play("explode")

	func _draw() -> void:
		var k := _t / WARN
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(2.0, 0.6, 0.2, 0.85), 1.5)
		draw_circle(Vector2.ZERO, radius * k, Color(1.8, 0.5, 0.15, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 떨어지는 큰 불덩이 (꼬리)
		var fall := Vector2(-70, -200) * (1.0 - k)
		var r := 7.0 + 5.0 * k
		draw_line(fall, fall + Vector2(-22, -62), Color(2.0, 0.7, 0.2, 0.45), r * 1.2)
		draw_circle(fall, r * 1.4, Color(2.0, 0.6, 0.15, 0.6))
		draw_circle(fall, r, Color(2.4, 1.4, 0.4))
		draw_circle(fall, r * 0.5, Color(2.6, 2.3, 1.4))
