class_name RunStats
extends RefCounted
## The single place holding the cannon's values for one run: base config × the
## upgrade cards taken × the owned tech nodes. Owned by Main and injected into
## the cannon, cannonballs and wall, which read these instead of GameConfig.
## Cards add to private bonuses (apply); tech is folded in by rebuild(), which
## Main calls after every TECH purchase. The restart (scene reload) starts a
## fresh RunStats from the config.
## Implements: story-005-upgrade-cards (stacking effects, reset on restart),
## story-008-elements-and-hp (ball element, POWER as +% of base damage),
## story-012-cannon-tech-tree (stats derived from tech levels; design/combat-v2.md §4),
## story-014-passives (owned passive levels and their values; §5),
## story-016-gold-armory (armory start wall HP and base power; §7).

## Emitted when a passive is taken or levels up: the owned passives in pick order
## and their levels (same order). The HUD's passive row listens.
signal passives_changed(passives: Array[PassiveData], levels: Array[int])

## Cannonball collision/draw radius (px).
var ball_radius: float = 0.0
## The ball disappears when it would bounce more than this many times.
var max_bounces: int = 0
## Seconds between shots.
var shot_cooldown: float = 0.0
## Balls fired per shot.
var balls_per_shot: int = 0
## Base damage of each ball against an enemy it hits (before matchups).
var ball_damage: float = 0.0
## Element of the cannon's balls.
var ball_element: Element.Type = Element.Type.PHYSICAL
## Wall maximum HP.
var wall_max_health: int = 0

## Searing: hits burn for burn_potency FIRE damage per tick, burn_duration s (0 s = none).
var burn_potency: float = 0.0
## Searing: burn seconds per hit.
var burn_duration: float = 0.0
## Blast: hits splash FIRE onto enemies within this many px of the target (0 = none).
var splash_radius: float = 0.0
## Blast: splash damage as a fraction of the ball's damage.
var splash_ratio: float = 0.0
## Inferno: seconds a kill's fire patch lasts (0 = no patches).
var fire_patch_duration: float = 0.0
## Inferno: fire patch radius (px).
var fire_patch_radius: float = 0.0
## Inferno: burn damage per tick given to monsters inside a patch.
var fire_patch_burn: float = 0.0
## Frostbite: fraction of speed removed by a hit (0 = none).
var slow_potency: float = 0.0
## Frostbite: slow seconds per hit.
var slow_duration: float = 0.0
## Freeze: probability per hit to freeze (stop) the target.
var freeze_chance: float = 0.0
## Freeze: seconds frozen.
var freeze_duration: float = 0.0
## Shatter: damage multiplier against slowed or frozen targets (1 = none).
var shatter_multiplier: float = 1.0
## Chain/Storm: enemies each hit arcs to (0 = none).
var chain_count: int = 0
## Chain/Storm: arc range (px) from the struck enemy (and from a bounce).
var chain_reach: float = 0.0
## Chain/Storm: arc damage as a fraction of the ball's damage (SHOCK).
var chain_ratio: float = 0.0
## Storm: every bounce arcs to the nearest enemy within chain_reach.
var bounce_arc: bool = false
## Overcharge: probability per hit to stun (stop) the target.
var stun_chance: float = 0.0
## Overcharge: seconds stunned.
var stun_duration: float = 0.0
## Breaker: PHYSICAL hits ignore PHYSICAL resistance.
var ignore_physical_resist: bool = false
## Impact: px a hit pushes the target back along its path (0 = none).
var knockback: float = 0.0
## Siege: fraction of max HP above which the bonus applies.
var siege_threshold: float = 0.0
## Siege: damage multiplier against targets above siege_threshold (1 = none).
var siege_multiplier: float = 1.0

## WALL_REGEN: HP the wall heals per regen tick (0 = none).
var wall_regen_amount: int = 0
## WALL_REGEN: seconds between regen ticks (0 = none).
var wall_regen_interval: float = 0.0
## CRITICAL: chance per cannon / sub-weapon hit to deal GameConfig.crit_multiplier damage.
var crit_chance: float = 0.0
## EXPLOIT: added to GameConfig.weak_multiplier on weakness hits.
var weak_bonus: float = 0.0
## EXECUTE: non-boss monsters left under this fraction of max HP by a hit die (0 = none).
var execute_threshold: float = 0.0
## COOLDOWN: multiplier on active skill cooldowns (1 = none; actives arrive in story 015).
var active_cooldown_scale: float = 1.0
## MIDAS: multiplier on gold earned (1 = none; gold arrives in story 016).
var gold_multiplier: float = 1.0

var _config: GameConfig
## Card bonuses, kept apart so rebuild() can re-derive everything.
var _card_radius: float = 0.0
var _card_bounces: int = 0
var _card_cooldown_scale: float = 1.0
var _card_balls: int = 0
var _card_damage_fraction: float = 0.0
var _card_wall_max: int = 0
## Permanent armory bonuses (set once at the run start by Main).
var _armory_wall_max: int = 0
var _armory_damage_fraction: float = 0.0
## Tech folded in by the last rebuild() (null = none yet).
var _tree: TechTree
## Owned passives -> level, in pick order.
var _passive_levels: Dictionary[PassiveData, int] = {}


## Starts from the base values in [param config].
func _init(config: GameConfig) -> void:
	_config = config
	_recompute()


## Applies the stat part of [param upgrade] on top of the current values (effects
## stack). Healing the wall (WALL_REPAIR, the heal of WALL_MAX) is done by the Wall.
func apply(upgrade: UpgradeData) -> void:
	var steps: int = roundi(upgrade.amount)
	match upgrade.effect:
		UpgradeData.Effect.BALL_RADIUS:
			_card_radius += upgrade.amount
		UpgradeData.Effect.BOUNCES:
			_card_bounces += steps
		UpgradeData.Effect.COOLDOWN_SCALE:
			_card_cooldown_scale *= upgrade.amount
		UpgradeData.Effect.BALLS_PER_SHOT:
			_card_balls += steps
		UpgradeData.Effect.BALL_DAMAGE:
			_card_damage_fraction += upgrade.amount
		UpgradeData.Effect.WALL_MAX:
			_card_wall_max += steps
		UpgradeData.Effect.WALL_REPAIR:
			pass
	_recompute()


## Sets the armory's permanent bonuses: [param wall_hp] extra wall max HP and
## [param damage_fraction] added to the base damage (like POWER), then re-derives.
func set_armory_bonuses(wall_hp: int, damage_fraction: float) -> void:
	_armory_wall_max = maxi(wall_hp, 0)
	_armory_damage_fraction = maxf(damage_fraction, 0.0)
	_recompute()


## Level of [param passive] (0 = not owned).
func passive_level(passive: PassiveData) -> int:
	return _passive_levels.get(passive, 0)


## Owned passives in the order they were taken.
func owned_passives() -> Array[PassiveData]:
	var owned: Array[PassiveData] = []
	owned.assign(_passive_levels.keys())
	return owned


## Takes [param passive] at Lv 1 or raises it one level (up to its max), re-derives
## the passive values and emits passives_changed. The owned-count cap is the card
## draw's rule (CardContext), not checked here.
func level_up_passive(passive: PassiveData) -> void:
	if passive == null:
		return
	_passive_levels[passive] = mini(passive_level(passive) + 1, passive.max_level())
	_recompute()
	var levels: Array[int] = []
	for owned: PassiveData in _passive_levels:
		levels.append(_passive_levels[owned])
	passives_changed.emit(owned_passives(), levels)


## Re-derives every value from the config, the cards and the nodes owned in [param tree].
func rebuild(tree: TechTree) -> void:
	_tree = tree
	_recompute()


func _recompute() -> void:
	_reset_riders()
	var radius: float = _config.ball_radius + _card_radius
	var damage_fraction: float = _card_damage_fraction + _armory_damage_fraction
	var cooldown_cut: float = 0.0
	# Endless FIRE_RATE ranks: applied after the cooldown floor so ranks keep counting.
	var endless_fire_rate: float = 0.0
	max_bounces = _config.max_bounces + _card_bounces
	balls_per_shot = _config.balls_per_shot + _card_balls
	ball_element = _config.ball_element
	wall_max_health = _config.wall_max_health + _card_wall_max + _armory_wall_max
	var nodes: Array[TechNodeData] = []
	if _tree != null:
		nodes = _tree.owned()
	for node: TechNodeData in nodes:
		var level: int = _tree.level_of(node)
		var ranks: int = _tree.rank_of(node)
		if node.endless_stat == TechNodeData.EndlessStat.FIRE_RATE:
			endless_fire_rate += ranks * _config.tech_endless_rank_bonus
		else:
			damage_fraction += ranks * _config.tech_endless_rank_bonus
		match node.effect:
			TechNodeData.Effect.POWER:
				damage_fraction += node.amount * level
			TechNodeData.Effect.RELOAD:
				cooldown_cut += node.amount * level
			TechNodeData.Effect.CALIBER:
				radius += node.amount * level
			TechNodeData.Effect.RICOCHET:
				max_bounces += node.count * level
			TechNodeData.Effect.MULTISHOT:
				balls_per_shot += node.count * level
			TechNodeData.Effect.ELEMENT:
				ball_element = node.element
				damage_fraction += node.amount
				radius += node.reach
			TechNodeData.Effect.BURN:
				burn_potency = node.amount
				burn_duration = node.duration
			TechNodeData.Effect.SPLASH:
				splash_radius = node.reach
				splash_ratio = node.amount
			TechNodeData.Effect.FIRE_PATCH:
				fire_patch_duration = node.duration
				fire_patch_radius = node.reach
				fire_patch_burn = node.amount
			TechNodeData.Effect.SLOW:
				slow_potency = node.amount
				slow_duration = node.duration
			TechNodeData.Effect.FREEZE:
				freeze_chance = node.chance
				freeze_duration = node.duration
			TechNodeData.Effect.SHATTER:
				shatter_multiplier = node.amount
			TechNodeData.Effect.CHAIN:
				chain_count = maxi(chain_count, node.count)
				chain_reach = node.reach
				chain_ratio = node.amount
			TechNodeData.Effect.STUN:
				stun_chance = node.chance
				stun_duration = node.duration
			TechNodeData.Effect.STORM:
				bounce_arc = true
			TechNodeData.Effect.BREAKER:
				ignore_physical_resist = true
			TechNodeData.Effect.IMPACT:
				knockback = node.reach
			TechNodeData.Effect.SIEGE:
				siege_threshold = node.threshold
				siege_multiplier = node.amount
	# Storm after the loop: it raises the chain count and supplies the reach and
	# ratio when Chain (its tier-2 sibling) was not the one bought.
	for node: TechNodeData in nodes:
		if node.effect == TechNodeData.Effect.STORM:
			chain_count = maxi(chain_count, node.count)
			if chain_reach <= 0.0:
				chain_reach = node.reach
				chain_ratio = node.amount
	ball_radius = minf(radius, _config.ball_radius_max)
	ball_damage = _config.ball_damage * (1.0 + damage_fraction)
	shot_cooldown = maxf(_config.shot_cooldown * _card_cooldown_scale * maxf(1.0 - cooldown_cut, 0.0),
		_config.shot_cooldown_min) / (1.0 + endless_fire_rate)
	_apply_passives()


## Sets the passive values from the owned passive levels (none owned = no effect).
func _apply_passives() -> void:
	wall_regen_amount = 0
	wall_regen_interval = 0.0
	crit_chance = 0.0
	weak_bonus = 0.0
	execute_threshold = 0.0
	active_cooldown_scale = 1.0
	gold_multiplier = 1.0
	for passive: PassiveData in _passive_levels:
		var level: int = _passive_levels[passive]
		var value: float = passive.value_at(level)
		match passive.kind:
			PassiveData.Kind.WALL_REGEN:
				wall_regen_amount = roundi(value)
				wall_regen_interval = passive.interval_at(level)
			PassiveData.Kind.CRITICAL:
				crit_chance = value
			PassiveData.Kind.EXPLOIT:
				weak_bonus = value
			PassiveData.Kind.EXECUTE:
				execute_threshold = value
			PassiveData.Kind.COOLDOWN:
				active_cooldown_scale = maxf(1.0 - value, 0.0)
			PassiveData.Kind.MIDAS:
				gold_multiplier = 1.0 + value


## Clears every tech rider back to "not owned".
func _reset_riders() -> void:
	burn_potency = 0.0
	burn_duration = 0.0
	splash_radius = 0.0
	splash_ratio = 0.0
	fire_patch_duration = 0.0
	fire_patch_radius = 0.0
	fire_patch_burn = 0.0
	slow_potency = 0.0
	slow_duration = 0.0
	freeze_chance = 0.0
	freeze_duration = 0.0
	shatter_multiplier = 1.0
	chain_count = 0
	chain_reach = 0.0
	chain_ratio = 0.0
	bounce_arc = false
	stun_chance = 0.0
	stun_duration = 0.0
	ignore_physical_resist = false
	knockback = 0.0
	siege_threshold = 0.0
	siege_multiplier = 1.0
