class_name Weapon
extends Node2D
## 자동 무기 공통: 쿨타임마다 fire(). 하위 클래스가 fire()를 구현한다.
## 무기 노드는 월드(actors 형제)에 있고 플레이어를 따라다닌다.

var def: WeaponDef
var level := 1
var player: Player
var enemies: EnemyManager
var stats: PlayerStats
## 투사체·연출을 붙일 곳
var world: Node2D

var _timer := 0.3
## 진화했으면 배율: [피해, 재사용, 범위, 개수 +] (Evolutions)
var evolved := false
var evo := [1.0, 1.0, 1.0, 0]
var evo_name := ""


func setup(d: WeaponDef, p: Player, e: EnemyManager, s: PlayerStats, w: Node2D) -> void:
	def = d
	player = p
	enemies = e
	stats = s
	world = w


func damage() -> float:
	return def.stat("damage", level) * stats.damage_mult * evo[0]


func cooldown() -> float:
	return def.stat("cooldown", level) * stats.cooldown_mult * evo[1]


func area() -> float:
	return def.stat("area", level) * stats.area_mult * evo[2]


func amount() -> int:
	return int(def.stat("amount", level)) + stats.amount_bonus + int(evo[3])


func display_name() -> String:
	return evo_name if evolved else def.display_name


## 진화 (Evolutions.LIST 한 줄)
func evolve(e: Array) -> void:
	evolved = true
	evo_name = e[1]
	evo = [e[3], e[4], e[5], e[6]]
	_timer = 0.0


func knockback() -> float:
	return def.stat("knockback", level)


func is_max() -> bool:
	return level >= def.max_level


func _physics_process(delta: float) -> void:
	if player == null or player.dead:
		return
	global_position = player.global_position
	_timer -= delta
	if _timer <= 0.0:
		if fire():
			_timer = cooldown()
		else:
			_timer = 0.1  # 쏠 대상이 없으면 잠깐 뒤 다시


## 발동했으면 true
func fire() -> bool:
	return false
