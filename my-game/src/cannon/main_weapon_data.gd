class_name MainWeaponData
extends Resource
## One main weapon the player picks at run start (design/combat-v5-constellation.md §1):
## how it looks on the wall, how its shots fly and what its charged shot does.
## One .tres per weapon in assets/data/mains/; the list is GameConfig.main_weapons.
## Damage, cooldown, radius and speed scale the RunStats values (which cards and the
## tree raise), so every weapon grows from the same upgrades.
## Unlocked through an ArmoryItemData UNLOCK whose unlock_id is this id (none = free).

## How shots behave.
enum Kind {
	CANNON, ## Balls that bounce off the side walls and pierce every enemy.
	CROSSBOW, ## Fast bolts that pierce [member pierce] enemies and stop at a wall.
	MORTAR, ## Shells that fly over everything to the aim point and explode there.
	CRYSTAL, ## A beam while held (first enemy in line, every beam_tick s) with heat.
}

## Save and code id.
@export var id: StringName = &""
## Name on the pick card.
@export var display_name: String = ""
## One-line play style on the pick card.
@export var description: String = ""
## Strong and weak points on the pick card.
@export var traits: String = ""
@export var kind: Kind = Kind.CANNON
## Barrel sprite (8x22, pivot (4, 18) like the cannon's), also the pick-card icon.
@export var barrel: Texture2D
## Projectile sprite (empty: the cannonball).
@export var projectile: Texture2D

@export_group("Shot")
## Factors on RunStats ball damage, shot cooldown and ball radius.
@export var damage_scale: float = 1.0
@export var cooldown_scale: float = 1.0
@export var radius_scale: float = 1.0
## Factor on the pull-to-speed range (GameConfig min/max_shot_speed).
@export var speed_scale: float = 1.0
## Side-wall bounces; -1 keeps RunStats.max_bounces (cannon). 0 = gone at the first wall.
@export var bounces: int = -1
## Enemies a shot damages before it is spent; -1 = all it passes.
@export var pierce: int = -1

@export_group("Charged shot")
## Shots in the charged volley, spread charge_spread_degrees apart (mortar: around the target).
@export var charge_count: int = 1
@export var charge_spread_degrees: float = 0.0
@export var charge_damage_scale: float = 3.0
@export var charge_radius_scale: float = 1.6

@export_group("Mortar")
## Landing distance from the muzzle (px) at the minimum and full pull.
@export var range_min: float = 220.0
@export var range_max: float = 900.0
## Blast radius (px) and flight time (s).
@export var blast_radius: float = 70.0
@export var flight_time: float = 0.55

@export_group("Crystal")
## Seconds between beam hits and the damage factor of one hit (on RunStats ball damage).
@export var beam_tick: float = 0.12
@export var beam_damage_scale: float = 0.22
## Beam width (px) and length (px).
@export var beam_width: float = 18.0
@export var beam_length: float = 1300.0
## Seconds of beam before it overheats, seconds locked when it does, seconds to cool fully.
@export var overheat_time: float = 3.0
@export var overheat_lock: float = 2.0
@export var cool_time: float = 1.5
## Charged shot: width (px) of the lance that hits everything in line once.
@export var lance_width: float = 70.0


## True when this weapon's shots never touch enemies in flight (mortar).
func is_lobbed() -> bool:
	return kind == Kind.MORTAR


## True for the held beam (no balls).
func is_beam() -> bool:
	return kind == Kind.CRYSTAL
