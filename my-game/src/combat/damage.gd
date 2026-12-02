class_name Damage
extends RefCounted
## Pure damage math: element matchups and the wave HP curve. Static functions
## only; every number comes from GameConfig or EnemyData.
## Implements: design/combat-v2.md §1 (matchups), §2 (hp formula), §3 (stage element
## modifiers), story-008-elements-and-hp, story-010-random-map-themes,
## story-014-passives (EXPLOIT weakness bonus, critical and executed hits; §5).

## How a hit landed against the target's matchups (drives the damage number's look).
enum Kind {
	WEAK, ## The element is the target's weakness (multiplier above 1).
	NEUTRAL, ## No matchup applies.
	RESIST, ## The target resists the element (multiplier below 1).
}


## Outcome of one damage calculation.
class Result:
	extends RefCounted
	## HP to remove (base × matchup multiplier).
	var amount: float = 0.0
	## Whether the hit was a weakness, neutral or resisted hit.
	var kind: Kind = Kind.NEUTRAL
	## A CRITICAL passive hit (the amount already includes GameConfig.crit_multiplier).
	var critical: bool = false
	## The hit finished the target through the EXECUTE passive.
	var executed: bool = false

	func _init(hit_amount: float, hit_kind: Kind) -> void:
		amount = hit_amount
		kind = hit_kind


## Matchup multiplier of [param element] against [param data]: weak_multiplier
## when it is a weakness, resist_multiplier when resisted, 1 otherwise. A type
## listing the element under both gets the product of the two. With
## [param ignore_resistance] (Breaker) the resistance is skipped. [param weak_bonus]
## (EXPLOIT passive) is added to weak_multiplier.
static func multiplier(element: Element.Type, data: EnemyData, config: GameConfig,
		ignore_resistance: bool = false, weak_bonus: float = 0.0) -> float:
	var result: float = 1.0
	if data.weaknesses.has(element):
		result *= config.weak_multiplier + weak_bonus
	if data.resistances.has(element) and not ignore_resistance:
		result *= config.resist_multiplier
	return result


## Damage of a [param base] hit of [param element] against [param data], with its kind.
## [param environment] is the stage's multiplier for the element (StageTheme.damage_multiplier);
## it scales the amount but not the kind (the kind reflects the matchup only).
## [param ignore_resistance] skips the target's resistance and [param weak_bonus]
## raises the weakness multiplier (see multiplier).
static func compute(base: float, element: Element.Type, data: EnemyData, config: GameConfig,
		environment: float = 1.0, ignore_resistance: bool = false, weak_bonus: float = 0.0) -> Result:
	var factor: float = multiplier(element, data, config, ignore_resistance, weak_bonus)
	var kind: Kind = Kind.NEUTRAL
	if factor > 1.0:
		kind = Kind.WEAK
	elif factor < 1.0:
		kind = Kind.RESIST
	return Result.new(base * factor * environment, kind)


## Max HP of a monster with [param base_hp] in [param wave]:
## base_hp × hp_growth^(wave − 1). With [param boss] the curve is boss_hp_growth
## instead (when above 0; design/combat-v2.md §9). Waves below 1 count as wave 1.
static func wave_hp(base_hp: float, wave: int, config: GameConfig, boss: bool = false) -> float:
	var growth: float = config.boss_hp_growth if boss and config.boss_hp_growth > 0.0 \
		else config.hp_growth
	return base_hp * pow(growth, maxi(wave, 1) - 1)
