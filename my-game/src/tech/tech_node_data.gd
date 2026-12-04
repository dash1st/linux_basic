class_name TechNodeData
extends Resource
## One node of the in-run cannon tech tree: what the TECH screen shows (name,
## description, icon), where it sits (branch, tier, A/B slot, core row), what it
## costs and what it does (effect kind + parameters). One .tres per node lives in
## assets/data/tech/; the tree is GameConfig.tech_nodes. TechTree holds the rules,
## RunStats turns owned nodes into cannon stats.
## Implements: design/combat-v2.md §4 (Cannon tech tree), story-012-cannon-tech-tree.

## Column of the tree. CORE is always open; the four element branches are
## exclusive per run (buying a tier 1 locks the other three).
enum Branch {
	CORE, ## Capped stat upgrades, always available.
	FIRE, ## FIRE shells.
	FROST, ## FROST shells.
	SHOCK, ## SHOCK shells.
	HEAVY, ## Heavy (PHYSICAL) shells.
}

## Side of a tier-2 choice. Tier 2 has one A and one B node per branch and only
## one of them can be bought; every other node uses MAIN.
enum Slot {
	MAIN, ## Not part of an A/B choice.
	A, ## Tier-2 option A.
	B, ## Tier-2 option B.
}

## What owning the node does. Parameters used per kind are listed; per-level
## kinds (core) multiply them by the node level.
enum Effect {
	POWER, ## Ball damage += amount × base damage per level.
	RELOAD, ## Shot cooldown −= amount × base cooldown per level (floored at shot_cooldown_min).
	CALIBER, ## Ball radius += amount px per level (capped at ball_radius_max).
	RICOCHET, ## Wall bounces += count per level.
	MULTISHOT, ## Balls per shot += count per level.
	ELEMENT, ## Cannon element = element; ball damage += amount × base; ball radius += reach px.
	BURN, ## Hits burn: amount FIRE damage per tick for duration s.
	SPLASH, ## Hits splash amount × ball damage as FIRE onto enemies within reach px of the target.
	FIRE_PATCH, ## Kills leave a fire patch of reach px for duration s that burns monsters inside (amount per tick).
	SLOW, ## Hits slow by amount (fraction of speed) for duration s.
	FREEZE, ## Hits freeze (stop) with probability chance for duration s.
	SHATTER, ## Slowed or frozen targets take amount × damage.
	CHAIN, ## Hits arc to count nearest enemies within reach px for amount × ball damage SHOCK.
	STUN, ## Hits stun (stop) with probability chance for duration s.
	STORM, ## Chain count raised to count (reach/amount used when CHAIN is not owned); every bounce arcs to the nearest enemy within the chain reach.
	BREAKER, ## PHYSICAL hits ignore the target's PHYSICAL resistance.
	IMPACT, ## Hits push the target back reach px along its path.
	SIEGE, ## Targets above threshold of their max HP take amount × damage.
}

## Stat an endless rank raises once the node is at max_level (design/combat-v3.md §1).
enum EndlessStat {
	DAMAGE, ## Each rank: ball damage += GameConfig.tech_endless_rank_bonus × base damage.
	FIRE_RATE, ## Each rank: fire rate += GameConfig.tech_endless_rank_bonus (shot cooldown divided).
}

@export_group("Display")
## Id used by TechTree, logs and the capture checks.
@export var id: StringName = &""
## Short node title (English; story 017 switches to Korean).
@export var display_name: String = ""
## One-line description shown when the node is selected.
@export var description: String = ""
## Pixel icon (12x12 or 16x16) shown on the node.
@export var icon: Texture2D

@export_group("Place")
## Column of the tree.
@export var branch: Branch = Branch.CORE
## Element branches: 1, 2 or 3. Core nodes: 0.
@export var tier: int = 0
## Tier-2 side (A or B); MAIN otherwise.
@export var slot: Slot = Slot.MAIN
## Core nodes: row in the core column, from the top.
@export var order: int = 0

@export_group("Cost")
## Highest level the node can reach (element nodes: 1).
@export var max_level: int = 1
## Tech points per level.
@export var cost: int = 1
## Stat each endless rank (bought after max_level) raises.
@export var endless_stat: EndlessStat = EndlessStat.DAMAGE

@export_group("Effect")
## What the node does (see Effect for the parameters each kind reads).
@export var effect: Effect = Effect.POWER
## ELEMENT: the cannon's new element.
@export var element: Element.Type = Element.Type.PHYSICAL
## Main strength: fraction, multiplier, px or damage depending on the effect.
@export var amount: float = 0.0
## Seconds an applied status (or a patch) lasts.
@export var duration: float = 0.0
## Probability per hit (0..1).
@export var chance: float = 0.0
## Distance in px (splash, chain, knockback, patch radius, extra ball radius).
@export var reach: float = 0.0
## Whole-number amount (bounces, balls, chain targets).
@export var count: int = 0
## Fraction of max HP (SIEGE).
@export var threshold: float = 0.0
