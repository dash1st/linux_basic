class_name StatusEffects
extends RefCounted
## Timed status effects on one enemy, owned and ticked by Enemy. Each kind has
## one entry with a potency and the seconds left. Stacking rule (same for every
## kind): re-applying keeps the stronger potency and refreshes the duration to
## the longer of what is left and the new duration. Burn ticks keep their own
## rhythm across refreshes, so re-applying never delays the next tick.
## Implements: design/combat-v2.md §1 (element riders), story-008-elements-and-hp,
## story-012-cannon-tech-tree (FREEZE and STUN from tech nodes).

## Status kinds. CHAIN (SHOCK) and PIERCE (PHYSICAL) are reserved for later
## stories: they can be applied and expire, but nothing reads them yet.
enum Kind {
	BURN, ## Potency = base FIRE damage per tick (respects the target's matchups).
	SLOW, ## Potency = fraction of speed removed (0.4 = 40 % slower), capped by GameConfig.slow_max.
	CHAIN, ## Reserved (SHOCK rider).
	PIERCE, ## Reserved (PHYSICAL rider).
	FREEZE, ## Stops movement while active (FROST tech Freeze); potency unused.
	STUN, ## Stops movement while active (SHOCK tech Overcharge); potency unused.
}

## Element of burn tick damage.
const BURN_ELEMENT := Element.Type.FIRE


## One active effect.
class Entry:
	extends RefCounted
	## Strength; meaning depends on the kind (see Kind).
	var potency: float = 0.0
	## Seconds until the effect ends.
	var time_left: float = 0.0
	## Seconds until the next periodic tick (BURN only).
	var tick_left: float = 0.0


var _config: GameConfig
var _entries: Dictionary[Kind, Entry] = {}


## [param config] supplies tick interval and caps.
func _init(config: GameConfig) -> void:
	_config = config


## Applies [param kind] with [param potency] for [param duration] seconds,
## following the stacking rule in the class description.
func apply(kind: Kind, potency: float, duration: float) -> void:
	if duration <= 0.0:
		return
	var entry: Entry = _entries.get(kind)
	if entry == null:
		entry = Entry.new()
		entry.tick_left = _config.burn_tick_interval
		_entries[kind] = entry
	entry.potency = maxf(entry.potency, potency)
	entry.time_left = maxf(entry.time_left, duration)


## True while [param kind] is active.
func has(kind: Kind) -> bool:
	return _entries.has(kind)


## Potency of [param kind], 0 when it is not active.
func potency(kind: Kind) -> float:
	var entry: Entry = _entries.get(kind)
	return entry.potency if entry != null else 0.0


## Seconds left on [param kind], 0 when it is not active.
func time_left(kind: Kind) -> float:
	var entry: Entry = _entries.get(kind)
	return entry.time_left if entry != null else 0.0


## True while any effect is active.
func is_any_active() -> bool:
	return not _entries.is_empty()


## True while FREEZE or STUN holds the owner in place.
func is_held() -> bool:
	return has(Kind.FREEZE) or has(Kind.STUN)


## Multiplier for the owner's movement speed: 0 while frozen or stunned,
## otherwise 1 minus the (capped) slow.
func speed_multiplier() -> float:
	if is_held():
		return 0.0
	return 1.0 - clampf(potency(Kind.SLOW), 0.0, _config.slow_max)


## Advances every effect by [param delta] seconds and removes expired ones.
## Returns the base burn damage due this frame (sum of the ticks that fell in it);
## the owner applies it as BURN_ELEMENT damage. A tick due exactly at expiry counts.
func tick(delta: float) -> float:
	var burn_damage: float = 0.0
	var burn: Entry = _entries.get(Kind.BURN)
	if burn != null and _config.burn_tick_interval > 0.0:
		var elapsed: float = minf(delta, burn.time_left)
		burn.tick_left -= elapsed
		while burn.tick_left <= 0.0:
			burn_damage += burn.potency
			burn.tick_left += _config.burn_tick_interval
	for kind: Kind in _entries.keys():
		_entries[kind].time_left -= delta
		if _entries[kind].time_left <= 0.0:
			_entries.erase(kind)
	return burn_damage
