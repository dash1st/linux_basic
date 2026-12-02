class_name SubWeaponData
extends Resource
## One sub-weapon type (a turret on a wall slot): its card text, element, attack
## kind, per-level numbers and sprites. One .tres per type lives in
## assets/data/sub_weapons/; the card that equips/levels it is an UpgradeData with
## category SUB_WEAPON pointing here.
## Per-level arrays hold one entry per level (index 0 = Lv 1); a level past the
## end of an array uses its last entry. An empty rider array means "no rider".
## Implements: design/combat-v2.md §5 (sub-weapons), story-013-sub-weapons-cards.

## How the turret attacks; Main resolves each kind.
enum Attack {
	CONE, ## Hits every monster in a cone of cone_degrees within range (flamethrower).
	BOLT, ## Fires a bolt that stops at the first monster it hits (frost crossbow).
	ARC, ## Instant arc to the target, then chains (tesla coil).
	PIERCE, ## Fires a bolt that passes through up to pierce monsters (ballista).
}

@export_group("Card")
## Short name used in logs and debug output.
@export var id: StringName = &""
## Name on the card (short English).
@export var display_name: String = ""
## One-line effect shown on the EQUIP card.
@export var description: String = ""
## Short note appended to the level-up card's damage line (e.g. "longer burn").
@export var level_up_note: String = ""

@export_group("Attack")
## Element of every hit (matchups and stage modifiers apply through Damage.compute).
@export var element: Element.Type = Element.Type.PHYSICAL
## How it attacks.
@export var attack: Attack = Attack.BOLT
## Highest level a card can raise it to.
@export var max_level: int = 5
## Damage per hit (per tick for CONE), per level.
@export var damage: Array[float] = []
## Seconds between attacks (the tick rate for CONE), per level.
@export var fire_interval: Array[float] = []
## Targeting range (px from the turret to the monster's edge), per level. Bolts fly this far.
@export var attack_range: Array[float] = []
## CONE: full opening angle of the cone (degrees).
@export var cone_degrees: float = 0.0
## BOLT/PIERCE: bolt speed (px/s).
@export var bolt_speed: float = 0.0
## Px from the turret centre to the muzzle (where bolts, arcs and flames start).
@export var muzzle_offset: float = 0.0

@export_group("Rider")
## Status applied by each hit when status_potency is not empty.
@export var status_kind: StatusEffects.Kind = StatusEffects.Kind.BURN
## Status potency per level (BURN: FIRE damage per tick; SLOW: fraction of speed removed).
@export var status_potency: Array[float] = []
## Seconds the status lasts.
@export var status_duration: float = 0.0
## ARC: extra monsters the arc chains to, per level.
@export var chain_count: Array[int] = []
## ARC: chain range (px) from the struck monster.
@export var chain_reach: float = 0.0
## ARC: chain damage as a fraction of the hit's damage.
@export var chain_ratio: float = 0.0
## PIERCE: monsters one bolt can hit, per level (BOLT always stops at the first).
@export var pierce: Array[int] = []

@export_group("Look")
## Turret sprite, pointing up (rotated toward the target).
@export var turret_texture: Texture2D
## Turret sprite shown for GameConfig.sub_weapon_fire_pose_time after an attack (null = none).
@export var fire_texture: Texture2D
## Bolt sprite, pointing up (BOLT/PIERCE).
@export var bolt_texture: Texture2D


## Damage per hit at [param level].
func damage_at(level: int) -> float:
	return _at(damage, level, 0.0)


## Seconds between attacks at [param level].
func interval_at(level: int) -> float:
	return _at(fire_interval, level, 1.0)


## Targeting range (px) at [param level].
func range_at(level: int) -> float:
	return _at(attack_range, level, 0.0)


## Status potency at [param level] (0 = no status).
func status_at(level: int) -> float:
	return _at(status_potency, level, 0.0)


## Chain count at [param level] (0 = no chain).
func chains_at(level: int) -> int:
	return _at(chain_count, level, 0)


## Monsters one bolt hits at [param level] (always 1 unless PIERCE).
func pierce_at(level: int) -> int:
	if attack != Attack.PIERCE:
		return 1
	var count: int = _at(pierce, level, 1)
	return maxi(count, 1)


## Entry of [param values] for [param level] (clamped to the array), [param fallback] when empty.
static func _at(values: Array, level: int, fallback: Variant) -> Variant:
	if values.is_empty():
		return fallback
	return values[clampi(level - 1, 0, values.size() - 1)]
