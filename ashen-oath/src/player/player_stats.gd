class_name PlayerStats
extends RefCounted
## 패시브로 쌓이는 판 안 능력치. 무기·플레이어가 읽는다.

var damage_mult := 1.0
var cooldown_mult := 1.0
var area_mult := 1.0
var move_mult := 1.0
var pickup_mult := 1.0
var max_hp_bonus := 0.0
var amount_bonus := 0
## 받는 피해 감소 (0.06 = 6%)
var armor := 0.0
## 분노 충전 배율
var rage_mult := 1.0
## 초당 체력 회복
## 받는 회복량 배율 (자동 재생은 없앰: 회복은 성직자·반지·물약 몫)
var heal_mult := 1.0
## 받는 피해 배율 (잿빛 서약)
var taken_mult := 1.0
## 패링 판정 추가 시간 (초)
var parry_bonus := 0.0
## 무기 치명타 확률 (0~1)
var crit_chance := 0.0
## 경험치 배율
var xp_mult := 1.0
## 협동 "함께 효과": 동료가 가까이 있으면 Main이 매 프레임 정한다 (동료 직업에 따라)
var bond_guard := 1.0
var bond_cooldown := 1.0
var bond_crit := 0.0
var bond_heal := 0.0


## PassiveDef.stat 이름으로 한 단계 올린다.
func apply(stat: String, amount: float) -> void:
	match stat:
		"damage": damage_mult += amount
		"cooldown": cooldown_mult = maxf(0.3, cooldown_mult - amount)
		"area": area_mult += amount
		"move": move_mult += amount
		"pickup": pickup_mult += amount
		"max_hp": max_hp_bonus += amount
		"amount": amount_bonus += int(amount)
		"armor": armor = minf(0.6, armor + amount)
		"rage": rage_mult += amount
		"heal": heal_mult += amount
		"parry": parry_bonus += amount
		"crit": crit_chance = minf(0.75, crit_chance + amount)
		"xp": xp_mult += amount
		_: push_warning("PlayerStats: 모르는 능력치 " + stat)
