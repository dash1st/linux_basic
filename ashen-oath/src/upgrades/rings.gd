class_name Rings
extends Node
## 반지: 미니보스가 떨군 반지 상자에서 3개 중 하나 고른다 (최대 MAX개). 판 안에서만 유지.
## 효과는 Main이 여기 hook을 불러 적용한다.

signal changed

const MAX := 3
## [id, 이름, 설명, 색]
const LIST := [
	["vampire", "흡혈의 반지", "적을 쓰러뜨릴 때마다 체력 0.6 회복", Color("e0466a")],
	["echo", "메아리 반지", "Q·E를 쓰면 30% 확률로 바로 다시 쓸 수 있다", Color("8fe3ff")],
	["thorns", "가시 반지", "맞으면 주변 적에게 피해 25를 되돌린다", Color("9bd16b")],
	["time", "시간의 반지", "패링하면 분노 +10, 슬로우 +0.3초, 기절 +0.5초", Color("d9b4ff")],
	["greed", "탐욕의 반지", "경험치 +20%, 판이 끝날 때 잿불 +25%", Color("ffd36b")],
	["storm", "폭풍 반지", "5초마다 가까운 적 3마리에게 낙뢰 (피해 22)", Color("7fb6ff")],
]

## 0.20.13 보물 고블린만 떨구는 특별한 반지: 3개와 따로 끼는 4번째 칸 (반지 상자에서는 안 나옴)
const SPECIAL := ["thief", "도둑의 반지", "4번째 칸 · 이동 +10%, 처치할 때 5% 확률로 잿불 +2", Color("ffcf4a")]
const THIEF_CHANCE := 0.05

var owned: Array[String] = []
var main: Main
var _storm_t := 5.0


static func info(id: String) -> Array:
	if id == SPECIAL[0]:
		return SPECIAL
	for r: Array in LIST:
		if r[0] == id:
			return r
	return []


func has(id: String) -> bool:
	return id in owned


## 아직 없는 반지 중 n개 (레벨업 카드와 같은 모양의 사전)
func roll_choices(n: int = 3) -> Array[Dictionary]:
	var pool: Array = LIST.filter(func(r): return not (r[0] in owned))
	pool.shuffle()
	var out: Array[Dictionary] = []
	for r: Array in pool.slice(0, n):
		out.append({"kind": "ring", "id": r[0], "title": r[1], "desc": r[2], "icon": "", "texture": ProcArt.ring_texture(r[3]), "level": 0})
	return out


## 반지 상자 반지 3칸이 다 찼나 (특별한 반지는 세지 않는다)
func full() -> bool:
	return owned.filter(func(r): return r != SPECIAL[0]).size() >= MAX


func add(id: String) -> void:
	if has(id) or (id != SPECIAL[0] and full()):
		return
	owned.append(id)
	Sfx.play("ring")
	if id == "greed":
		main.stats.xp_mult += 0.2
	if id == SPECIAL[0]:
		main.stats.move_mult += 0.1
	changed.emit()


# --- hook (Main이 부름) ---

func on_kill() -> void:
	if has("vampire"):
		main.player.heal(0.6)
	if has(SPECIAL[0]) and randf() < THIEF_CHANCE:
		Meta.add_embers(2)
		Fx.text(main.fx_layer, main.player.body_center() - Vector2(0, 22), "잿불 +2", SPECIAL[3], 9)


func on_skill_used(slot: int, sk: Skill) -> void:
	if has("echo") and slot < SkillSet.ULT and randf() < 0.3:
		sk.cd = 0.0
		Fx.text(main.fx_layer, main.player.body_center() - Vector2(0, 24), "메아리!", Color("8fe3ff"), 10)


func on_hurt() -> void:
	if not has("thorns"):
		return
	var c := main.player.body_center()
	for e in main.enemies.in_radius(c, 40.0):
		RunStats.src = "ring"
		e.take_damage(25.0 * main.stats.damage_mult, e.body_center() - c, 120.0)
	Fx.ring(main.fx_layer, c, 40.0, Color(1.2, 2.0, 0.8), 0.25)


func on_parried(attacker: Node) -> void:
	if not has("time"):
		return
	main.skills.add_rage(10.0)
	main.time_fx.slowmo(main.config.parry_slowmo + 0.3, main.config.parry_slowmo_scale)
	if attacker is Enemy:
		(attacker as Enemy).stun((attacker as Enemy).stun_t + 0.5)


func ember_mult() -> float:
	return 1.25 if has("greed") else 1.0


func _physics_process(delta: float) -> void:
	if main == null or not has("storm") or main.player.dead:
		return
	_storm_t -= delta
	if _storm_t > 0.0:
		return
	_storm_t = 5.0
	var near := main.enemies.in_radius(main.player.body_center(), 160.0)
	near.shuffle()
	for e in near.slice(0, 3):
		Fx.bolt(main.fx_layer, e.body_center() - Vector2(0, 60), e.body_center(), Color(1.4, 1.7, 2.4))
		RunStats.src = "ring"
		e.take_damage(22.0 * main.stats.damage_mult, Vector2.ZERO, 0.0)
	if not near.is_empty():
		Sfx.play("thunder")
