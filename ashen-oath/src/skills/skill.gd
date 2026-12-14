class_name Skill
extends Node2D
## 액티브 스킬 공통: 재사용 대기, 치명타(패링 연계) 처리, 지속 시간.
## SkillSet이 매 물리 프레임 tick()을 부른다. 하위 클래스는 _activate()/_tick()/_finish()를 구현.

var def: SkillDef
var kit: SkillSet
var cd := 0.0
## 지속 남은 시간 (>0이면 발동 중)
var active_t := 0.0
## 이번 발동이 패링 연계 치명타인지
var crit := false
## 0.20.11 길게 누르면 switch_next() (짧게 떼면 발동) — 원소술사 원소 마법
var hold_switch := false


func setup(d: SkillDef, k: SkillSet) -> void:
	def = d
	kit = k
	_on_setup()


## 처음 한 번 (하위 클래스용)
func _on_setup() -> void:
	pass


func cooldown() -> float:
	return def.cooldown * kit.stats.cooldown_mult * kit.stats.bond_cooldown


## 남은 대기 비율 (1 = 방금 씀, 0 = 사용 가능)
func cd_ratio() -> float:
	var c := cooldown()
	return clampf(cd / c, 0.0, 1.0) if c > 0.0 else 0.0


func is_active() -> bool:
	return active_t > 0.0


func ready_to_use() -> bool:
	return cd <= 0.0 and not is_active() and not kit.player.dead


func use(is_crit: bool) -> bool:
	if not ready_to_use():
		return false
	crit = is_crit
	cd = cooldown()
	active_t = def.duration
	_activate()
	return true


func tick(delta: float) -> void:
	cd = maxf(0.0, cd - delta)
	if active_t > 0.0:
		_tick(delta)
		active_t -= delta
		if active_t <= 0.0:
			active_t = 0.0
			_finish()


## 피해: 기본 × 무기 피해 배율 × (치명타면 배율)
func dmg() -> float:
	return def.damage * kit.stats.damage_mult * (kit.config.crit_mult if crit else 1.0)


## 범위: 기본 × 범위 배율 × (치명타면 +30%)
func area() -> float:
	return def.radius * kit.stats.area_mult * (1.0 + kit.config.parry_combo_area if crit else 1.0)


## 협동: 동료 화면에 보낼 이름 (원소 마법은 지금 마법 이름)
func net_title() -> String:
	return def.display_name


## hold_switch 스킬이 길게 눌렸을 때
func switch_next() -> void:
	pass


func _activate() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _finish() -> void:
	pass
