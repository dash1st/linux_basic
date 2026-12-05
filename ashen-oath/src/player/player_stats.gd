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
		_: push_warning("PlayerStats: 모르는 능력치 " + stat)
