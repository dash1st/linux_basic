class_name BondLink
extends Node2D
## 협동 "함께 효과": 동료와 RANGE 안에 있으면 동료 직업에 따라 내게 효과가 붙는다 (여러 동료면 직업마다 하나씩 겹침).
## 바닥에 둘을 잇는 빛줄기를 그린다 (붙어 있으면 밝게 흐르고, 조금 멀면 흐리게).
##   방패기사 곁: 받는 피해 -20% / 원소술사 곁: 재사용 대기 -15% / 그림자 사냥꾼 곁: 치명타 +12% / 성직자 곁: 받는 회복량 +40%

const RANGE := 100.0
## 직업 → [짧은 설명, 받는 피해 배율, 재사용 배율, 치명타 +, 받는 회복 +]
const BONDS := {
	"knight": ["받는 피해 -20%", 0.8, 1.0, 0.0, 0.0],
	"elementalist": ["재사용 대기 -15%", 1.0, 0.85, 0.0, 0.0],
	"shadow": ["치명타 +12%", 1.0, 1.0, 0.12, 0.0],
	"cleric": ["받는 회복 +40%", 1.0, 1.0, 0.0, 0.4],
	"ranger": ["재사용 -8% · 치명타 +6%", 1.0, 0.92, 0.06, 0.0],
	"alchemist": ["받는 피해 -10% · 회복 +20%", 0.9, 1.0, 0.0, 0.2],
}

var me: Node2D
## 동료들 (2~4명 협동). 같은 직업 동료가 둘이어도 효과는 한 번만
var partners: Array = []
var active := false
var _linked := {}
var _t := 0.0


static func text_for(hero_id: String) -> String:
	return "함께: " + str(BONDS.get(hero_id, [""])[0])


## 이 동료와 함께 효과가 켜져 있나
func linked(p: Node2D) -> bool:
	return _linked.has(p)


## 동료 칸에 보일 글 (효과가 켜졌을 때만)
func text_with(p: Node2D) -> String:
	return text_for(p.hero.id) if linked(p) else ""


## 매 물리 프레임: 효과를 stats에 넣고 하나라도 켜졌는지 돌려준다
func update(stats: PlayerStats, my_dead: bool, delta: float) -> bool:
	_t += delta
	stats.bond_guard = 1.0
	stats.bond_cooldown = 1.0
	stats.bond_crit = 0.0
	stats.bond_heal = 0.0
	var before := _linked.duplicate()
	_linked.clear()
	partners = partners.filter(func(p): return p != null and is_instance_valid(p))
	visible = me != null and not partners.is_empty()
	if not visible:
		active = false
		return false
	var used := {}
	for p: Node2D in partners:
		if my_dead or p.hp <= 0.0 or me.global_position.distance_to(p.global_position) > RANGE:
			continue
		_linked[p] = true
		if used.has(p.hero.id):
			continue
		used[p.hero.id] = true
		var b: Array = BONDS.get(p.hero.id, ["", 1.0, 1.0, 0.0, 0.0])
		stats.bond_guard *= b[1]
		stats.bond_cooldown *= b[2]
		stats.bond_crit += b[3]
		stats.bond_heal += b[4]
		if not before.has(p):
			Fx.text(get_parent(), me.global_position - Vector2(0, 34 + 9 * used.size()), text_for(p.hero.id), p.hero.color, 8)
	active = not _linked.is_empty()
	queue_redraw()
	return active


func _draw() -> void:
	for p: Node2D in partners:
		if is_instance_valid(p):
			_draw_to(p)


func _draw_to(partner: Node2D) -> void:
	var color: Color = partner.hero.color
	var a := me.global_position - Vector2(0, 2)
	var b := partner.global_position - Vector2(0, 2)
	var d := a.distance_to(b)
	if d > RANGE * 1.6 or d < 1.0:
		return
	var dir := (b - a) / d
	if not linked(partner):
		# 조금 멀면 흐린 점선 — 가까이 가면 효과가 붙는다는 표시
		var k := 0.0
		while k < d:
			draw_line(a + dir * k, a + dir * minf(k + 3.0, d), Color(color, 0.18), 1.0)
			k += 8.0
		return
	draw_line(a, b, Color(color.r * 1.4, color.g * 1.4, color.b * 1.4, 0.22), 2.0)
	# 흐르는 빛 알갱이
	var n := int(d / 14.0) + 1
	for i in n:
		var f := fmod(float(i) / n + _t * 0.6, 1.0)
		draw_circle(a.lerp(b, f), 1.2, Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 0.7))
