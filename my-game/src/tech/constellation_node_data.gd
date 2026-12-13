class_name ConstellationNodeData
extends Resource
## One star of the constellation tree (design/combat-v5-constellation.md §2): where it
## sits on the round map, which stars it touches, what it costs and what it does.
## All nodes live in one ConstellationData (assets/data/constellation.tres), written by
## tools/data/make_constellation.py. Constellation holds the buy rules; RunStats turns
## the owned nodes into stats; Main reads the link and keystone flags from RunStats.

## Size and role on the map.
enum Kind {
	START, ## A main weapon's start star (owned free when that main is picked).
	SMALL, ## One small stat.
	NOTABLE, ## A named effect (bigger star).
	KEYSTONE, ## Changes a rule with a real cost (outer rim, cost 2).
}

## What owning the node does. Parameters per kind are noted; stat kinds add up.
enum Effect {
	NONE, ## Start stars.
	DAMAGE, ## Main damage += amount (fraction of base).
	RELOAD, ## Main cooldown −= amount (fraction, floored at shot_cooldown_min).
	CALIBER, ## Shot radius += amount px.
	BOUNCE, ## Wall bounces += count (cannon).
	MULTISHOT, ## Shots per volley += count.
	SUB_DAMAGE, ## Sub-weapon damage += amount (fraction).
	SUB_RATE, ## Sub-weapon attack speed += amount (fraction).
	WALL_HP, ## Wall max HP += count.
	WALL_REGEN, ## Wall heals amount × max HP per second.
	HERO_DAMAGE, ## Hero damage += amount (fraction).
	HERO_HP, ## Hero toughness += amount (fraction; damage taken is divided by it).
	CRIT, ## Critical chance += chance.
	GOLD, ## Kill gold += amount (fraction).
	CHARGE, ## Charge time −= amount (fraction).
	CHARGE_POWER, ## Charged shot damage += amount (fraction of its multiplier).
	STATUS_POWER, ## Burn, slow, splash and arc strength += amount (fraction).
	WEAK_BONUS, ## Weakness multiplier += amount.
	## Main element = element (first one bought wins) plus its rider: FIRE burns (threshold per
	## tick, duration s), FROST slows (threshold, duration s), SHOCK chains (count, threshold
	## ratio, reach px), PHYSICAL adds amount damage and reach px of radius.
	ELEMENT,
	BURN, ## Hits burn: amount FIRE per tick for duration s.
	SPLASH, ## Hits splash amount × damage as FIRE within reach px.
	FIRE_PATCH, ## Kills leave a fire patch of reach px for duration s (amount per tick).
	SLOW, ## Hits slow by amount for duration s.
	FREEZE, ## Hits freeze with probability chance for duration s.
	SHATTER, ## Slowed or frozen targets take amount × damage.
	CHAIN, ## Hits arc to count enemies within reach px for amount × damage (SHOCK).
	STUN, ## Hits stun with probability chance for duration s.
	STORM, ## Chain count raised to count; every bounce arcs to the nearest enemy.
	BREAKER, ## PHYSICAL hits ignore PHYSICAL resistance.
	IMPACT, ## Hits push the target back reach px.
	SIEGE, ## Targets above threshold of max HP take amount × damage.
	SUB_SLOW, ## Sub-weapon hits slow by amount for duration s.
	SUB_PIERCE, ## Sub-weapon bolts pierce count more enemies.
	EMBER, ## Burning enemies take amount more main damage.
	PERMAFROST, ## Killing a slowed or frozen enemy bursts amount × its max HP as FROST within reach px.
	FLAME_PASS, ## Link: a shot inside a flamethrower's flames becomes a FIRE shot that burns.
	LIGHTNING_ROD, ## Link: charged-shot hits draw a tesla arc every second for duration s.
	MARK, ## Link: ballista hits mark for duration s; main hits on a marked target × amount.
	FROST_BARRAGE, ## Link: mortar blasts slow (amount, duration s); frost crossbow hits on slowed × 1.5.
	FOCUS_LENS, ## Link: with a ballista owned, beam ticks split to count more enemies within reach px.
	COMMAND, ## Link: heroes attack the enemy your last shot hit and deal amount more damage to it.
	GLASS, ## Keystone: main damage += amount; wall max HP × (1 − threshold).
	ONE_SHOT, ## Keystone: main damage × amount; only one of your volleys on the field.
	ECHO, ## Keystone: unlimited bounces and pierce; damage × (1 − amount) per bounce or pierce.
	COMMANDER, ## Keystone: sub attack speed += amount, +1 sub slot; main damage −= threshold.
	ARTISAN, ## Keystone: charge time × (1 − threshold), charged damage × amount; no auto-fire.
	FUSION, ## Keystone: shots use the owned element the target is weakest to; weakness bonus −= amount.
	BANNER, ## Keystone: hero damage and toughness += amount; main cooldown × (1 + threshold).
	BULWARK, ## Keystone: wall heals amount × max HP per s; wall hits strike back; kill gold × (1 − threshold).
	HERO_REGEN, ## Heroes heal amount × max HP per second (design/combat-v6-skill-trees.md §2).
	HELD_BONUS, ## Main hits on an enemy a hero holds deal amount more damage.
	HERO_SKILL_CDR, ## Hero skill cooldown −= amount (fraction, floored at 30 %).
	HERO_BLOCK, ## Melee heroes hold count more enemies.
	HERO_MARK, ## Hero hits mark for duration s; main hits on a marked target × amount.
	BLAST_HEAL, ## Main blasts heal heroes within the blast by amount × their max HP.
	RESONANCE, ## A hero skill cast cools the crystal fully and its next amount s of beam deal × 1.5.
}

## Region (map sector) a node belongs to, for colours and the result map.
enum Region {
	CENTER, FROST, FROST_CROSSBOW, BALLISTA, PHYSICAL, HEROES, WALL, SHOCK, TESLA, FIRE, FLAMETHROWER,
}

## Skill-tree tier of a node (design/combat-v6-skill-trees.md §2).
enum Tier { BASIC, CORE, HEROES, MASTERY, ULTIMATE }

## Save and build-code id.
@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export var kind: Kind = Kind.SMALL
@export var region: Region = Region.CENTER
## Position on the map (map units, centre at 0,0, rim about 800).
@export var position: Vector2 = Vector2.ZERO
## Ids of the stars this one touches (both ways).
@export var links: Array[StringName] = []
## START: id of the main weapon that starts here.
@export var start_main: StringName = &""
## TP to buy it (per rank).
@export var cost: int = 1
## Main weapon whose skill tree holds this node (v6; empty = the old constellation).
@export var tree_main: StringName = &""
## Tier: open once the TP spent in the tree reach GameConfig.tree_tier_points[tier].
@export var tier: Tier = Tier.BASIC
## Ranks it can take; every rank adds its effect again.
@export var max_rank: int = 1
## Id of the node that must be owned first (empty = none, only the tier gate).
@export var requires: StringName = &""
## Only one node of the same non-empty group can be owned (variants, ultimates).
@export var group: StringName = &""

@export_group("Effect")
@export var effect: Effect = Effect.NONE
@export var element: Element.Type = Element.Type.PHYSICAL
@export var amount: float = 0.0
@export var count: int = 0
@export var chance: float = 0.0
@export var duration: float = 0.0
@export var reach: float = 0.0
@export var threshold: float = 0.0
