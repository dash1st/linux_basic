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

## 협동 기능(동료 회복 등)을 부를 Main (Main이 넣어 둠)
static var main_ref: Node

var _timer := 0.3
## 진화했으면 배율: [피해, 재사용, 범위, 개수 +] (Evolutions)
var evolved := false
var evo := [1.0, 1.0, 1.0, 0]
var evo_name := ""
## 테크 트리 갈래 (3레벨에서 고름, -1 = 아직): 배율 [피해, 재사용, 범위, 개수 +], 특수 효과 이름
var branch := -1
var br := [1.0, 1.0, 1.0, 0]
var special := ""
var branch_name := ""
## 0.22 2차 갈래 (Lv5에서 고름, DeepTree): 배율 + perk (DeepPerks가 처리). 진화 perk도 같은 곳에서
var deep := -1
var br2 := [1.0, 1.0, 1.0, 0]
var deep_name := ""
var deep_perk := ""
var evo_perk := ""
## 협동: 이번 발사의 겨냥 방향·맞힌 자리 (상대 화면에 같은 연출을 그리게 보낸다)
var aim := Vector2.ZERO
var act_pts: Array = []


func setup(d: WeaponDef, p: Player, e: EnemyManager, s: PlayerStats, w: Node2D) -> void:
	def = d
	player = p
	enemies = e
	stats = s
	world = w


func damage() -> float:
	return def.stat("damage", level) * stats.damage_mult * evo[0] * br[0] * br2[0] * (FairyVisitor.FRENZY_DMG if frenzied() else 1.0)


func cooldown() -> float:
	return def.stat("cooldown", level) * stats.cooldown_mult * evo[1] * br[1] * br2[1] * stats.bond_cooldown * (FairyVisitor.FRENZY_CD if frenzied() else 1.0)


func area() -> float:
	return def.stat("area", level) * stats.area_mult * evo[2] * br[2] * br2[2]


func amount() -> int:
	return int(def.stat("amount", level)) + stats.amount_bonus + int(evo[3]) + int(br[3]) + int(br2[3]) + (FairyVisitor.FRENZY_PLUS if frenzied() else 0)


## 0.20.20 요정의 광폭 중인가 (성직자가 요정을 붙잡으면 빛의 사슬·빛의 창이 엄청 세짐)
func frenzied() -> bool:
	return FairyVisitor.frenzy > 0.0 and FairyVisitor.FRENZY_WEAPONS.has(def.id)


func display_name() -> String:
	if evolved:
		return evo_name
	var bn := deep_name if deep_name != "" else branch_name
	return def.display_name if bn == "" else "%s·%s" % [def.display_name, bn]


## 테크 트리 갈래 고르기 (WeaponTree.LIST 한 줄)
func choose_branch(i: int, b: Array) -> void:
	branch = i
	branch_name = b[0]
	br = [b[2], b[3], b[4], b[5]]
	special = b[6]


## 0.22 2차 갈래 고르기 (DeepTree.LIST 한 줄)
func choose_deep(i: int, d: Array) -> void:
	deep = i
	deep_name = d[0]
	br2 = [d[2], d[3], d[4], d[5]]
	deep_perk = d[6]


func has(sp: String) -> bool:
	return special == sp


## 진화 (Evolutions.LIST 한 줄)
func evolve(e: Array) -> void:
	evolved = true
	evo_name = e[1]
	evo = [e[3], e[4], e[5], e[6]]
	evo_perk = e[7] if e.size() > 7 else ""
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
			if Net.inst != null and Net.inst.active:
				Net.inst.send(0, "act", [def.id, aim, area(), amount(), act_pts, cooldown(), level, special], false)
				act_pts = []
		else:
			_timer = 0.1  # 쏠 대상이 없으면 잠깐 뒤 다시


## 0.18 갈래 특수: 패링 성공(parry_fire)·스킬 사용(skill_fire) 때 바로 한 번 더 발동
func on_trigger(kind: String) -> void:
	if not has(kind + "_fire") or player == null or player.dead:
		return
	trigger_fire()


func trigger_fire() -> void:
	if fire() and Net.inst != null and Net.inst.active:
		Net.inst.send(0, "act", [def.id, aim, area(), amount(), act_pts, cooldown(), level, special], false)
		act_pts = []


## 발동했으면 true
func fire() -> bool:
	return false
