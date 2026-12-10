class_name HeroData
extends Resource
## One hero type (knight, ranger, mage): look, combat numbers per level and its one
## skill. One .tres per hero in assets/data/heroes/, listed in GameConfig.heroes; hired
## forever through an armory UNLOCK item whose unlock_id is this id.
## Implements: design/combat-v3.md §7, story-024-heroes.

## How a basic attack lands.
enum AttackKind {
	MELEE, ## Hits its target when within attack_range of its edge.
	RANGED, ## Shoots its target from up to attack_range away (an arrow streak).
	AREA, ## Blasts every monster within area_radius of its target.
}

@export_group("Identity")
## Id (armory unlock_id, roster keys).
@export var id: StringName = &""
## Korean name on the service screen and the armory.
@export var display_name: String = ""

@export_group("Look")
## Walk frames (side view, facing right; one picture = no walk cycle), cycled while walking.
@export var frames: Array[Texture2D] = []
## Seconds per frame.
@export var frame_time: float = 0.3

@export_group("Combat")
## How its basic attack lands.
@export var attack: AttackKind = AttackKind.MELEE
## Element of its attacks (matchups apply).
@export var element: Element.Type = Element.Type.PHYSICAL
## Body radius (px): monster contact and drawing.
@export var radius: float = 28.0
## Walking speed (px/s).
@export var speed: float = 130.0
## HP at level 1.
@export var max_hp: float = 60.0
## HP added per level above 1.
@export var hp_per_level: float = 15.0
## Attack damage at level 1 (before matchups).
@export var damage: float = 10.0
## Damage added per level above 1.
@export var damage_per_level: float = 3.0
## Seconds between attacks.
@export var attack_interval: float = 0.8
## Reach (px) from its edge to the target's edge.
@export var attack_range: float = 12.0
## Monsters farther than this (px, centre to centre) are not noticed.
@export var sight_range: float = 500.0
## AREA: blast radius (px) around the target.
@export var area_radius: float = 0.0

## Effect played on a basic attack's target (null = none; RANGED also draws a streak).
@export var attack_vfx: SpriteFrames = null
## Screen pixels per effect pixel of attack_vfx.
@export var attack_vfx_scale: float = 2.0
## Offset (px) from the target's centre to attack_vfx's pivot.
@export var attack_vfx_offset: Vector2 = Vector2.ZERO

## Enemies a melee hero holds in place at once (0 = none; design/combat-v6-skill-trees.md §4).
@export var block_count: int = 0
## Enemy traits this hero deals GameConfig.hero_strong_factor / hero_weak_factor damage to.
@export var strong_vs: Array[EnemyData.Trait] = []
@export var weak_vs: Array[EnemyData.Trait] = []
## One line on the hero card (role in battle).
@export var role: String = ""

@export_group("Skill")
## Korean skill name.
@export var skill_name: String = ""
## One-line Korean description.
@export var skill_description: String = ""
## Seconds between casts (from skill level 1).
@export var skill_interval: float = 6.0
## Reach (px) of the skill around its centre.
@export var skill_radius: float = 120.0
## Damage at skill level 1 (before matchups).
@export var skill_damage: float = 20.0
## Damage added per skill level above 1.
@export var skill_damage_per_level: float = 10.0
## Most monsters hit (nearest first); 0 = every monster in reach.
@export var skill_targets: int = 0
## True: centred on its current target; false: on itself.
@export var skill_on_target: bool = false
## Element of the skill damage.
@export var skill_element: Element.Type = Element.Type.PHYSICAL
## Effect played at the skill's centre (null = none).
@export var skill_vfx: SpriteFrames = null
## Screen pixels per effect pixel of skill_vfx.
@export var skill_vfx_scale: float = 2.0
## Offset (px) from the skill's centre to skill_vfx's pivot.
@export var skill_vfx_offset: Vector2 = Vector2.ZERO
## Slow applied by the skill (fraction of speed removed; 0 = none).
@export var skill_slow: float = 0.0
## Seconds the skill's slow lasts.
@export var skill_slow_duration: float = 0.0
## Share of max HP the skill restores to each living hero within skill_radius (0 = none;
## the cleric, design/combat-v4.md §5).
@export var skill_heal: float = 0.0
## Share of the wall's max HP the skill restores (0 = none).
@export var skill_wall_heal: float = 0.0


## Max HP at [param level] (1-based).
func hp_at(level: int) -> float:
	return max_hp + hp_per_level * maxi(level - 1, 0)


## Attack damage at [param level] (1-based).
func damage_at(level: int) -> float:
	return damage + damage_per_level * maxi(level - 1, 0)


## Skill damage at [param skill_level] (0 = not learned: 0).
func skill_damage_at(skill_level: int) -> float:
	if skill_level <= 0:
		return 0.0
	return skill_damage + skill_damage_per_level * (skill_level - 1)


## "강 비행 · 약 갑옷": the traits it is strong and weak against (empty when none).
func matchup_text() -> String:
	var parts := PackedStringArray()
	if not strong_vs.is_empty():
		parts.append("강 " + "·".join(strong_vs.map(func(t: int) -> String: return EnemyData.TRAIT_NAMES[t])))
	if not weak_vs.is_empty():
		parts.append("약 " + "·".join(weak_vs.map(func(t: int) -> String: return EnemyData.TRAIT_NAMES[t])))
	return " / ".join(parts)
