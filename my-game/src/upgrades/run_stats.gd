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

## Constellation (design/combat-v5-constellation.md): sub-weapon damage and attack-speed factors.
var sub_damage_scale: float = 1.0
var sub_rate_scale: float = 1.0
## Sub-weapon hits slow by this fraction for sub_slow_duration s (0 = none).
var sub_slow_potency: float = 0.0
var sub_slow_duration: float = 0.0
## Extra enemies a sub-weapon bolt pierces.
var sub_pierce_bonus: int = 0
## Hero damage factor and toughness (damage taken is divided by it).
var hero_damage_scale: float = 1.0
var hero_toughness: float = 1.0
## Factor on GameConfig.charge_time and on the main's charged damage.
var charge_time_scale: float = 1.0
var charge_damage_factor: float = 1.0
## Artisan: holding never auto-fires.
var no_auto_fire: bool = false
## Wall heals this fraction of its max HP per second (constellation; 0 = none).
var wall_regen_fraction: float = 0.0
## Bulwark: a wall hit strikes back at nearby enemies.
var thorns: bool = false
## Constellation factor on kill gold (folded into gold_multiplier).
var tree_gold_scale: float = 1.0
## Ember: burning enemies take this much more main damage.
var ember_bonus: float = 0.0
## Permafrost: killing a slowed/frozen enemy bursts this × its max HP as FROST within permafrost_reach px.
var permafrost_ratio: float = 0.0
var permafrost_reach: float = 0.0
## Flame pass: shots in flamethrower flames turn FIRE and burn (potency, seconds).
var flame_pass: bool = false
var flame_pass_burn: float = 0.0
var flame_pass_duration: float = 0.0
## Lightning rod: seconds a charged-shot target draws tesla arcs (0 = none).
var lightning_rod_duration: float = 0.0
## Mark: main-hit multiplier on ballista-marked targets (1 = none) and mark seconds.
var mark_multiplier: float = 1.0
var mark_duration: float = 0.0
## Frost barrage: mortar blasts slow by this fraction for frost_barrage_duration s.
var frost_barrage_slow: float = 0.0
var frost_barrage_duration: float = 0.0
## Focus lens: beam ticks split to focus_count enemies within focus_reach px at focus_ratio.
var focus_count: int = 0
var focus_ratio: float = 0.0
var focus_reach: float = 0.0
## Command: heroes attack your last target and deal this much more damage to it.
var command_bonus: float = 0.0
## Hero synergy skills (design/combat-v6-skill-trees.md §2): hero regen (max HP share per s),
## main damage bonus on held enemies, hero skill cooldown cut, extra held enemies,
## hero marks (main × hero_mark_multiplier for hero_mark_duration s), blast heal share
## and crystal resonance seconds.
var hero_regen: float = 0.0
var held_bonus: float = 0.0
var hero_skill_cdr: float = 0.0
var hero_block_bonus: int = 0
var hero_mark_multiplier: float = 1.0
var hero_mark_duration: float = 0.0
var blast_heal: float = 0.0
var resonance_time: float = 0.0
## One shot: only one of your volleys may be on the field.
var one_shot: bool = false
## Echo: unlimited bounces and pierce; damage × (1 − echo_decay) each time (0 = off).
var echo_decay: float = 0.0
## Commander: extra sub-weapon slots.
var extra_sub_slots: int = 0
## Fusion: every hit uses the owned element the target is weakest to.
var fusion: bool = false
## Elements of the owned ELEMENT stars, in buy order.
var owned_elements: Array[Element.Type] = []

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
## Constellation folded in by the last rebuild() (null = none yet).
var _tree: Constellation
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


## Re-derives every value from the config, the cards and the stars owned in [param tree].
func rebuild(tree: Constellation) -> void:
	_tree = tree
	_recompute()


func _recompute() -> void:
	_reset_riders()
	var radius: float = _config.ball_radius + _card_radius
	var damage_fraction: float = _card_damage_fraction + _armory_damage_fraction
	var damage_factor: float = 1.0
	var cooldown_cut: float = 0.0
	var cooldown_factor: float = 1.0
	var status_power: float = 0.0
	var wall_bonus: int = 0
	var wall_factor: float = 1.0
	max_bounces = _config.max_bounces + _card_bounces
	balls_per_shot = _config.balls_per_shot + _card_balls
	ball_element = _config.ball_element
	var element_set: bool = false
	var nodes: Array[ConstellationNodeData] = []
	if _tree != null:
		nodes = _tree.owned()
	var tree_crit: float = 0.0
	var tree_weak: float = 0.0
	for node: ConstellationNodeData in nodes:
		match node.effect:
			ConstellationNodeData.Effect.DAMAGE:
				damage_fraction += node.amount
			ConstellationNodeData.Effect.RELOAD:
				cooldown_cut += node.amount
			ConstellationNodeData.Effect.CALIBER:
				radius += node.amount
			ConstellationNodeData.Effect.BOUNCE:
				max_bounces += node.count
			ConstellationNodeData.Effect.MULTISHOT:
				balls_per_shot += node.count
			ConstellationNodeData.Effect.SUB_DAMAGE:
				sub_damage_scale += node.amount
			ConstellationNodeData.Effect.SUB_RATE:
				sub_rate_scale += node.amount
			ConstellationNodeData.Effect.WALL_HP:
				wall_bonus += node.count
			ConstellationNodeData.Effect.WALL_REGEN:
				wall_regen_fraction += node.amount
			ConstellationNodeData.Effect.HERO_DAMAGE:
				hero_damage_scale += node.amount
			ConstellationNodeData.Effect.HERO_HP:
				hero_toughness += node.amount
			ConstellationNodeData.Effect.CRIT:
				tree_crit += node.chance
			ConstellationNodeData.Effect.GOLD:
				tree_gold_scale += node.amount
			ConstellationNodeData.Effect.CHARGE:
				charge_time_scale *= maxf(1.0 - node.amount, 0.2)
			ConstellationNodeData.Effect.CHARGE_POWER:
				charge_damage_factor += node.amount
			ConstellationNodeData.Effect.STATUS_POWER:
				status_power += node.amount
			ConstellationNodeData.Effect.WEAK_BONUS:
				tree_weak += node.amount
			ConstellationNodeData.Effect.ELEMENT:
				if not element_set:
					ball_element = node.element
					element_set = true
				if not owned_elements.has(node.element):
					owned_elements.append(node.element)
				_apply_element_rider(node)
				if node.element == Element.Type.PHYSICAL:
					damage_fraction += node.amount
					radius += node.reach
			ConstellationNodeData.Effect.BURN:
				burn_potency = maxf(burn_potency, node.amount)
				burn_duration = maxf(burn_duration, node.duration)
			ConstellationNodeData.Effect.SPLASH:
				splash_radius = maxf(splash_radius, node.reach)
				splash_ratio = maxf(splash_ratio, node.amount)
			ConstellationNodeData.Effect.FIRE_PATCH:
				fire_patch_duration = node.duration
				fire_patch_radius = node.reach
				fire_patch_burn = node.amount
			ConstellationNodeData.Effect.SLOW:
				slow_potency = maxf(slow_potency, node.amount)
				slow_duration = maxf(slow_duration, node.duration)
			ConstellationNodeData.Effect.FREEZE:
				freeze_chance += node.chance
				freeze_duration = maxf(freeze_duration, node.duration)
			ConstellationNodeData.Effect.SHATTER:
				shatter_multiplier = maxf(shatter_multiplier, node.amount)
			ConstellationNodeData.Effect.CHAIN:
				chain_count = maxi(chain_count, node.count)
				chain_reach = maxf(chain_reach, node.reach)
				chain_ratio = maxf(chain_ratio, node.amount)
			ConstellationNodeData.Effect.STUN:
				stun_chance += node.chance
				stun_duration = maxf(stun_duration, node.duration)
			ConstellationNodeData.Effect.STORM:
				bounce_arc = true
				chain_count = maxi(chain_count, node.count)
				chain_reach = maxf(chain_reach, node.reach)
				chain_ratio = maxf(chain_ratio, node.amount)
			ConstellationNodeData.Effect.BREAKER:
				ignore_physical_resist = true
			ConstellationNodeData.Effect.IMPACT:
				knockback += node.reach
			ConstellationNodeData.Effect.SIEGE:
				siege_threshold = node.threshold
				siege_multiplier = maxf(siege_multiplier, node.amount)
			ConstellationNodeData.Effect.SUB_SLOW:
				sub_slow_potency = maxf(sub_slow_potency, node.amount)
				sub_slow_duration = maxf(sub_slow_duration, node.duration)
			ConstellationNodeData.Effect.SUB_PIERCE:
				sub_pierce_bonus += node.count
			ConstellationNodeData.Effect.EMBER:
				ember_bonus += node.amount
			ConstellationNodeData.Effect.PERMAFROST:
				permafrost_ratio = node.amount
				permafrost_reach = node.reach
			ConstellationNodeData.Effect.FLAME_PASS:
				flame_pass = true
				flame_pass_burn = node.amount
				flame_pass_duration = node.duration
			ConstellationNodeData.Effect.LIGHTNING_ROD:
				lightning_rod_duration = node.duration
			ConstellationNodeData.Effect.MARK:
				mark_multiplier = node.amount
				mark_duration = node.duration
			ConstellationNodeData.Effect.FROST_BARRAGE:
				frost_barrage_slow = node.amount
				frost_barrage_duration = node.duration
			ConstellationNodeData.Effect.FOCUS_LENS:
				focus_count = node.count
				focus_ratio = node.amount
				focus_reach = node.reach
			ConstellationNodeData.Effect.COMMAND:
				command_bonus = node.amount
			ConstellationNodeData.Effect.GLASS:
				damage_fraction += node.amount
				wall_factor *= 1.0 - node.threshold
			ConstellationNodeData.Effect.ONE_SHOT:
				damage_factor *= node.amount
				one_shot = true
			ConstellationNodeData.Effect.ECHO:
				echo_decay = node.amount
			ConstellationNodeData.Effect.COMMANDER:
				sub_rate_scale += node.amount
				extra_sub_slots += 1
				damage_factor *= 1.0 - node.threshold
			ConstellationNodeData.Effect.ARTISAN:
				charge_time_scale *= node.threshold
				charge_damage_factor *= node.amount / 3.0
				no_auto_fire = true
			ConstellationNodeData.Effect.FUSION:
				fusion = true
				tree_weak -= node.amount
			ConstellationNodeData.Effect.BANNER:
				hero_damage_scale += node.amount
				hero_toughness += node.amount
				cooldown_factor *= 1.0 + node.threshold
			ConstellationNodeData.Effect.BULWARK:
				wall_regen_fraction += node.amount
				thorns = true
				tree_gold_scale -= node.threshold
			ConstellationNodeData.Effect.HERO_REGEN:
				hero_regen += node.amount
			ConstellationNodeData.Effect.HELD_BONUS:
				held_bonus += node.amount
			ConstellationNodeData.Effect.HERO_SKILL_CDR:
				hero_skill_cdr = minf(hero_skill_cdr + node.amount, 0.7)
			ConstellationNodeData.Effect.HERO_BLOCK:
				hero_block_bonus += node.count
			ConstellationNodeData.Effect.HERO_MARK:
				hero_mark_multiplier = maxf(hero_mark_multiplier, node.amount)
				hero_mark_duration = maxf(hero_mark_duration, node.duration)
			ConstellationNodeData.Effect.BLAST_HEAL:
				blast_heal += node.amount
			ConstellationNodeData.Effect.RESONANCE:
				resonance_time = maxf(resonance_time, node.amount)
	var potency: float = 1.0 + status_power
	burn_potency *= potency
	fire_patch_burn *= potency
	splash_ratio *= potency
	chain_ratio *= potency
	slow_potency = minf(slow_potency * potency, 0.85)
	ball_radius = minf(radius, _config.ball_radius_max)
	ball_damage = _config.ball_damage * (1.0 + damage_fraction) * damage_factor
	shot_cooldown = maxf(_config.shot_cooldown * _card_cooldown_scale * maxf(1.0 - cooldown_cut, 0.0),
		_config.shot_cooldown_min) * cooldown_factor
	wall_max_health = maxi(roundi((_config.wall_max_health + _card_wall_max + _armory_wall_max + wall_bonus)
		* wall_factor), 1)
	_apply_passives()
	crit_chance += tree_crit
	weak_bonus += tree_weak
	gold_multiplier *= maxf(tree_gold_scale, 0.0)


## The rider an ELEMENT star brings with its element (fire burn, frost slow, shock chain).
func _apply_element_rider(node: ConstellationNodeData) -> void:
	match node.element:
		Element.Type.FIRE:
			burn_potency = maxf(burn_potency, node.threshold)
			burn_duration = maxf(burn_duration, node.duration)
		Element.Type.FROST:
			slow_potency = maxf(slow_potency, node.threshold)
			slow_duration = maxf(slow_duration, node.duration)
		Element.Type.SHOCK:
			chain_count = maxi(chain_count, node.count)
			chain_reach = maxf(chain_reach, node.reach)
			chain_ratio = maxf(chain_ratio, node.threshold)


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
	sub_damage_scale = 1.0
	sub_rate_scale = 1.0
	sub_slow_potency = 0.0
	sub_slow_duration = 0.0
	sub_pierce_bonus = 0
	hero_damage_scale = 1.0
	hero_toughness = 1.0
	charge_time_scale = 1.0
	charge_damage_factor = 1.0
	no_auto_fire = false
	wall_regen_fraction = 0.0
	thorns = false
	tree_gold_scale = 1.0
	ember_bonus = 0.0
	permafrost_ratio = 0.0
	permafrost_reach = 0.0
	flame_pass = false
	flame_pass_burn = 0.0
	flame_pass_duration = 0.0
	lightning_rod_duration = 0.0
	mark_multiplier = 1.0
	mark_duration = 0.0
	frost_barrage_slow = 0.0
	frost_barrage_duration = 0.0
	focus_count = 0
	focus_ratio = 0.0
	focus_reach = 0.0
	command_bonus = 0.0
	hero_regen = 0.0
	held_bonus = 0.0
	hero_skill_cdr = 0.0
	hero_block_bonus = 0
	hero_mark_multiplier = 1.0
	hero_mark_duration = 0.0
	blast_heal = 0.0
	resonance_time = 0.0
	one_shot = false
	echo_decay = 0.0
	extra_sub_slots = 0
	fusion = false
	owned_elements.clear()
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
