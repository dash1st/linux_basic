class_name ActiveSkillData
extends Resource
## One active skill: what it shows (name, icon), what it does (effect, element,
## power and its area/duration/target numbers), its cooldown and its pixelfx effect.
## One .tres per skill lives in assets/data/actives/; GameConfig.active_loadout puts
## two of them on the skill bar. Main resolves the effect; ActiveSkill holds the cooldown.
## Implements: design/combat-v2.md §6 (Active skills), story-015-active-skills.

## What the skill does when cast.
enum Effect {
	METEOR, ## Targeted: fall_delay s after the field tap, every monster within radius px takes power x cannon damage of element.
	BULWARK, ## The wall takes no damage for duration s.
	BLIZZARD, ## Every monster takes power x cannon damage of element and a SLOW of potency for duration s.
	THUNDER, ## The target_count monsters with the most HP each take power x cannon damage of element.
}

## Short name used in logs and debug output.
@export var id: StringName = &""
## Short English name (hint text, debug).
@export var display_name: String = ""
## 16x16 pixel icon drawn on the skill bar button.
@export var icon: Texture2D
## What the skill does.
@export var effect: Effect = Effect.METEOR
## Damage element (unused by BULWARK).
@export var element: Element.Type = Element.Type.PHYSICAL
## True when the button opens a targeting mode and the next field tap casts it.
@export var targeted: bool = false
## Seconds before it can be cast again (times RunStats.active_cooldown_scale).
@export var cooldown: float = 30.0
## Damage as a multiple of the current cannonball damage (RunStats.ball_damage); 0 = no damage.
@export var power: float = 0.0
## Blast radius in px (METEOR; a monster's own radius is added).
@export var radius: float = 0.0
## Seconds the effect lasts (BULWARK shield, BLIZZARD slow).
@export var duration: float = 0.0
## Status potency (BLIZZARD: fraction of speed removed, capped by GameConfig.slow_max).
@export var potency: float = 0.0
## Monsters struck (THUNDER).
@export var target_count: int = 0
## Seconds between the cast and the damage (METEOR's fall, matched to the effect's impact).
@export var fall_delay: float = 0.0
## pixelfx effect played on cast (null = none): METEOR at the tapped point, THUNDER on
## each target, BLIZZARD at the field's centre above the wall; each plus vfx_offset.
@export var vfx: SpriteFrames
## Screen pixels per effect pixel (keep it a whole number).
@export var vfx_scale: float = 1.0
## First frame played (skips a slow wind-up so the visual lines up with the damage).
@export var vfx_start_frame: int = 0
## Offset (px) from the effect's spot to its pivot.
@export var vfx_offset: Vector2 = Vector2.ZERO
