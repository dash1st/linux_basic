class_name OathEvent
extends RefCounted
## 0.18 잿빛 서약: 2층부터 층에 들어갈 때 "손해 / 보상" 서약 둘 중 하나를 고르거나 거절한다.
## 효과는 그 층에서만 (다음 층으로 가면 풀림). 지킨 서약(층을 넘김)마다 잿불 +EMBERS.
## 나에게만 붙는 효과만 있어 협동에서도 각자 고른다 (고르는 동안은 카드 고르기와 같이 둘 다 멈춤).
## 화면은 레벨업 카드 화면을 그대로 쓴다 (kind "oath").

const MIN_FLOOR := 2
const EMBERS := 8
## id → [이름, 손해, 보상]
const LIST := {
	"blood": ["피의 서약", "받는 피해 +30%", "주는 피해 +30%"],
	"glass": ["유리 심장", "최대 체력 -25%", "재사용 대기 -25%"],
	"greed": ["탐욕의 서약", "받는 피해 +20%", "경험치 +40%"],
	"ascetic": ["금욕의 서약", "받는 회복 -50%", "치명타 +15%"],
	"heavy": ["무거운 발", "이동 속도 -15%", "공격 범위 +30%"],
	"fury": ["분노의 서약", "받는 피해 +25%", "분노 충전 x2"],
	"volley": ["칼날 서약", "받는 피해 +25%", "투사체·무기 개수 +1"],
}

var main: Node
## 지금 층의 서약 ("" = 없음)
var active := ""
## 지킨 서약 수, 그만큼의 잿불
var kept := 0
var embers := 0
var _label: Label
var _rng := RandomNumberGenerator.new()


func _init(m: Node) -> void:
	main = m
	_rng.randomize()
	_label = UiKit.label("", 9, Color("ff8a6a"))
	_label.visible = false
	main.hud.add_child(_label)
	UiKit.place(_label, Vector2(0, 0), Vector2(4, 28), Vector2(160, 12))


## 카드 3장: 서약 둘 + 거절
func roll() -> Array[Dictionary]:
	var ids := LIST.keys()
	ids.shuffle()
	var out: Array[Dictionary] = []
	for id in ids.slice(0, 2):
		var o: Array = LIST[id]
		out.append({kind = "oath", id = id, title = o[0], icon = "skull",
			desc = "손해: %s\n보상: %s\n지키면 잿불 +%d" % [o[1], o[2], EMBERS]})
	out.append({kind = "oath", id = "", title = "서약 거절", icon = "ui_heart_empty", desc = "아무 일도 없다"})
	return out


## 층에 들어설 때: 서약 화면을 띄웠으면 true (레벨업 카드는 고른 뒤 이어서)
func offer(floor_n: int) -> bool:
	if floor_n < MIN_FLOOR or main.level_up.visible or main.player.dead:
		return false
	main.get_tree().paused = true
	if main.coop != null:
		Net.inst.send(0, "choosing", [true])
		main.coop.show_hold(false)
	main.level_up.rerolls = 0
	main.level_up.open(roll(), main.level, "잿빛 서약 — %d층" % floor_n)
	return true


func apply(id: String) -> void:
	clear(false)
	if not LIST.has(id):
		return
	active = id
	_apply_fx(1.0)
	_label.text = "서약: %s (%s / %s)" % LIST[id]
	_label.visible = true
	Fx.text(main.fx_layer, main.player.global_position - Vector2(0, 30), LIST[id][0], Color("ff8a6a"), 11)


## 층을 떠날 때 (kept = 층을 넘겨 서약을 지켰나)
func clear(fulfilled: bool) -> void:
	if active == "":
		return
	_apply_fx(-1.0)
	if fulfilled:
		kept += 1
		embers += EMBERS
	active = ""
	_label.visible = false


func _apply_fx(s: float) -> void:
	var p: Player = main.player
	var st: PlayerStats = main.stats
	match active:
		"blood":
			st.taken_mult += 0.3 * s
			st.damage_mult += 0.3 * s
		"glass":
			st.max_hp_bonus -= p.hero.max_hp * 0.25 * s
			st.cooldown_mult *= 0.75 if s > 0.0 else 1.0 / 0.75
			p.hp = minf(p.hp, p.max_hp())
			p.hp_changed.emit(p.hp, p.max_hp())
		"greed":
			st.taken_mult += 0.2 * s
			st.xp_mult += 0.4 * s
		"ascetic":
			st.heal_mult -= 0.5 * s
			st.crit_chance += 0.15 * s
		"heavy":
			st.move_mult -= 0.15 * s
			st.area_mult += 0.3 * s
		"fury":
			st.taken_mult += 0.25 * s
			st.rage_mult += 1.0 * s
		"volley":
			st.taken_mult += 0.25 * s
			st.amount_bonus += int(s)
