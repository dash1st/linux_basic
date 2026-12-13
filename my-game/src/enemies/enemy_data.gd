class_name EnemyData
extends Resource
## One enemy type: look, wave introduction, stats and the small behaviour switches
## the shared Enemy script reads. One .tres per type lives in assets/data/enemies/.
## Implements: design/game-brief.md (Challenge, Look and references), story-004-enemy-types,
## story-006-score-high-score (points), story-007-juice (death puff colours),
## story-008-elements-and-hp (base HP, weaknesses, resistances; design/combat-v2.md §2),
## story-009-new-monsters-bosses (freeze, phase, heal, archer, summon, charge switches),
## story-030-siege-zombies (hero targeting, lobbed area shots, poison, piercing bolts,
## explosions, last-stretch charge, ally shield aura; design/combat-v4.md §4).

## Matchup traits (design/combat-v6-skill-trees.md §4): heroes are strong or weak against
## them, melee heroes cannot hit FLYING enemies, GIANT and FLYING enemies cannot be held.
enum Trait {
	ARMORED, ## 갑옷
	FLYING, ## 비행
	GIANT, ## 거대
	CASTER, ## 주술
}

## Korean names of the traits (cards and the bestiary).
const TRAIT_NAMES: Array[String] = ["갑옷", "비행", "거대", "주술"]

@export_group("Look")
## Short name used in logs and debug output.
@export var id: StringName = &""
## Walk frames (one picture = no walk cycle), cycled while the monster moves.
@export var frames: Array[Texture2D] = []
## Seconds of walking per frame.
@export var frame_time: float = 0.35
## Show the HP bar from spawn (bosses); otherwise it appears once damaged.
@export var hp_bar_always: bool = false
## Width of the HP bar in art pixels, outline included.
@export var hp_bar_width: float = 14.0
## Colours of the pixel squares in this type's death puff (picked at random per square).
@export var puff_colors: PackedColorArray = PackedColorArray([Color8(244, 244, 244), Color8(160, 172, 190)])

## Matchup traits of this type.
@export var traits: Array[Trait] = []

@export_group("Waves")
## First wave in which this type can appear in the random mix.
@export var first_wave: int = 1
## Relative chance of being picked among the types available in a wave.
@export var weight: float = 1.0

@export_group("Stats")
## Descent speed (px/s) at wave 1; multiplied by the wave speed scale.
@export var speed: float = 60.0
## HP at wave 1; the spawn HP is Damage.wave_hp(base_hp, wave) (GameConfig.hp_growth).
@export var base_hp: float = 10.0
## Wall HP removed when it reaches the castle wall.
@export var damage: int = 1
## Collision radius (px) for ball hits and the wall check.
@export var radius: float = 40.0
## Score for killing it (multi-kill bonus comes on top, see GameConfig.multi_kill_bonus).
@export var points: int = 10
## Gold for killing it, before RunStats.gold_multiplier (Midas) and the armory gold bonus
## (design/combat-v2.md §7: by monster type, bosses 50; story-016-gold-armory).
@export var gold: int = 1

@export_group("Elements")
## Elements that deal GameConfig.weak_multiplier damage to it.
@export var weaknesses: Array[Element.Type] = []
## Elements that deal GameConfig.resist_multiplier damage to it.
@export var resistances: Array[Element.Type] = []

@export_group("Shield")
## Blocks and deflects balls that come at its front (it faces its walking direction, down).
@export var shielded: bool = false
## A ball is blocked when the angle (degrees) between the ball's velocity and the
## enemy's facing is at least this. 180 = a ball flying straight up into the shield.
@export var shield_block_angle_degrees: float = 135.0

@export_group("Zigzag")
## Side-to-side sway (px) around its spawn x; 0 = walks straight.
@export var zigzag_amplitude: float = 0.0
## Sway cycles per second.
@export var zigzag_frequency: float = 0.0

@export_group("Split")
## Type spawned when this one dies; null = no split.
@export var split_into: EnemyData
## How many split_into enemies appear.
@export var split_count: int = 0
## Horizontal distance (px) between the split enemies.
@export var split_spacing: float = 0.0

@export_group("Freeze Cannon")
## Seconds the cannon is frozen (cannot fire) when this enemy reaches the wall; 0 = none.
@export var freeze_cannon_time: float = 0.0

@export_group("Phase")
## Length (s) of one phase cycle; 0 = never phases. Phased for the last phase_duration of each cycle.
@export var phase_period: float = 0.0
## Seconds per cycle spent phased out (balls pass through, no hit).
@export var phase_duration: float = 0.0
## Sprite opacity while phased out.
@export var phase_alpha: float = 0.35

@export_group("Heal")
## Seconds between heal pulses; 0 = never heals. The first pulse comes one interval after spawn.
@export var heal_interval: float = 0.0
## Radius (px) of the heal pulse around this enemy (itself included).
@export var heal_radius: float = 0.0
## Fraction of each healed enemy's max HP restored per pulse (0.15 = 15 %).
@export var heal_percent: float = 0.0

@export_group("Archer")
## Fraction (0..1) of the way from the top of the field to the wall line where it
## stops walking and starts shooting; 0 = never stops.
@export var stop_path_progress: float = 0.0
## Seconds between arrows once stopped (the first comes one interval after stopping).
@export var shot_interval: float = 0.0
## Wall HP removed by one arrow.
@export var arrow_damage: int = 0
## Shot flight speed (px/s) toward its target (a hero or the wall line below it).
@export var arrow_speed: float = 0.0
## Distance (px) within which it shoots the nearest hero (group "heroes") instead of the
## wall; 0 = always shoots the wall (story-030-siege-zombies).
@export var shot_range: float = 0.0
## Hero HP removed by one shot (before GameConfig.enemy_damage_multiplier).
@export var shot_hero_damage: float = 0.0
## Shot sprite, drawn pointing along its flight; null = the arrow sprite.
@export var shot_texture: Texture2D
## Radius (px) of the lobbed shot's impact: it flies in an arc to the point it was aimed at
## and hurts every hero within this radius on landing; 0 = a direct shot that hits its target.
@export var shot_area_radius: float = 0.0
## The shot flies on past its aim point to the wall line, hurting every hero on its line
## (siege ballista bolt). Off = it stops at its target.
@export var shot_pierce: bool = false
## Hero hit radius (px) of a piercing shot: heroes whose centre comes this close are hit.
@export var shot_pierce_width: float = 0.0
## Cannon reload time multiplier applied when one of its shots hits the wall (poison);
## 1 = no effect.
@export var poison_reload_multiplier: float = 1.0
## Seconds the poisoned reload lasts (a new hit restarts it).
@export var poison_reload_duration: float = 0.0

@export_group("Summon")
## Type summoned next to it; null = never summons.
@export var summon_type: EnemyData
## How many summon_type enemies appear per summon.
@export var summon_count: int = 0
## Seconds between summons (the first comes one interval after spawn).
@export var summon_interval: float = 0.0
## Horizontal distance (px) between the summoned enemies, centred on this one.
@export var summon_spacing: float = 0.0

@export_group("Charge")
## Length (s) of one charge cycle; 0 = never charges. Charges for the last charge_duration of each cycle.
@export var charge_interval: float = 0.0
## Seconds per cycle spent charging.
@export var charge_duration: float = 0.0
## Speed multiplier while charging.
@export var charge_speed_multiplier: float = 1.0
## Fraction (0..1) of the way from the top of the field to the wall line from which it
## charges non-stop (battering ram's last stretch); 0 = off. Uses charge_speed_multiplier.
@export var charge_after_progress: float = 0.0

@export_group("Explode")
## Radius (px) of the blast when it dies or reaches the wall: heroes inside take
## explode_hero_damage; 0 = never explodes. Its wall damage is the normal damage.
@export var explode_radius: float = 0.0
## Hero HP removed by the blast (before GameConfig.enemy_damage_multiplier).
@export var explode_hero_damage: float = 0.0

@export_group("Shield Aura")
## Seconds between shield pulses; 0 = never. The first pulse comes one interval after spawn.
@export var shield_aura_interval: float = 0.0
## Radius (px) of the pulse around this enemy (itself included).
@export var shield_aura_radius: float = 0.0
## Barrier given to each enemy in the pulse as a fraction of that enemy's max HP (0.3 = 30 %).
## A barrier absorbs damage before HP; a new pulse tops it up, it does not stack.
@export var shield_aura_percent: float = 0.0
