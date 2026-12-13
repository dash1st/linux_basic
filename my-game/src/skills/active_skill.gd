class_name ActiveSkill
extends RefCounted
## One skill bar slot during a run: its ActiveSkillData and its cooldown. Pure logic
## (no nodes); ActiveSkills ticks it while the field runs, Main triggers it, the
## SkillBar reads it to draw the cooldown sweep.
## Implements: design/combat-v2.md §6 (Active skills), story-015-active-skills.

## The skill in this slot.
var data: ActiveSkillData
## Length (s) of the cooldown in progress (0 before the first cast).
var cooldown_total: float = 0.0
## Seconds left before it can be cast again (0 = ready).
var cooldown_left: float = 0.0


func _init(skill_data: ActiveSkillData) -> void:
	data = skill_data


## True when it can be cast.
func is_ready() -> bool:
	return cooldown_left <= 0.0


## Starts the cooldown: data.cooldown x [param cooldown_scale] (RunStats.active_cooldown_scale).
func trigger(cooldown_scale: float) -> void:
	cooldown_total = data.cooldown * maxf(cooldown_scale, 0.0)
	cooldown_left = cooldown_total


## Counts the cooldown down by [param delta] s.
func tick(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)


## Fraction of the cooldown still to run (1 just after the cast, 0 when ready).
func cooldown_fraction() -> float:
	if cooldown_total <= 0.0:
		return 0.0
	return clampf(cooldown_left / cooldown_total, 0.0, 1.0)


## The [param count] enemies of [param candidates] with the most current HP, highest
## first (THUNDER's targets).
static func strongest(candidates: Array[Enemy], count: int) -> Array[Enemy]:
	var sorted: Array[Enemy] = candidates.duplicate()
	sorted.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.health > b.health)
	return sorted.slice(0, maxi(count, 0))
