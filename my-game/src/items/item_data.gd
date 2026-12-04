class_name ItemData
extends Resource
## One shop item: bought with gold in the armory shop (up to GameConfig.item_max_stack
## of each, kept in the save) and used once from the battle HUD's item bar.
## Every price and effect number lives here (one .tres per item in assets/data/items/);
## ItemEffects resolves the effect. "Share" values are fractions of a monster's (or the
## wall's) max HP; boss_hp_share replaces hp_share for boss types (GameConfig.boss_types).
## Implements: design/combat-v4.md §3 (Shop items), story-029-shop-items.

## What the item does when used.
enum Effect {
	NUKE, ## Every monster loses hp_share of max HP (1.0 = dies), bosses boss_hp_share; flash + shake.
	BLIZZARD, ## Every monster is frozen for duration s and takes +multiplier damage while frozen.
	FIREWALL, ## A fire line at field_y_share of the field (top 0 .. wall 1) for duration s; monsters touching it (radius px band) lose hp_share (boss boss_hp_share) of max HP per s.
	STORM, ## count strikes over duration s on random monsters, each hp_share (boss boss_hp_share) of max HP of element.
	TIME_SLOW, ## Monsters and their shots run at multiplier speed for duration s.
	REPAIR, ## The wall regains hp_share of its max HP.
	MINES, ## count mines between field_y_share of the field and the wall; a monster within trigger_radius sets one off: radius px blast, hp_share (boss boss_hp_share) of max HP.
	BARRAGE, ## For duration s the cannon cooldown is x multiplier and balls pierce shields.
}

## Save key and debug name.
@export var id: StringName = &""
## Korean name shown in the shop.
@export var display_name: String = ""
## Short Korean effect line shown in the shop.
@export var description: String = ""
## Small pixel icon (shop row, HUD item bar, placed mines).
@export var icon: Texture2D
## Gold price of one.
@export var price: int = 0
## What it does.
@export var effect: Effect = Effect.NUKE
## Seconds the effect lasts (BLIZZARD, FIREWALL, STORM spread, TIME_SLOW, BARRAGE).
@export var duration: float = 0.0
## Fraction of max HP taken (per s for FIREWALL); REPAIR: fraction of the wall's max HP healed.
@export var hp_share: float = 0.0
## hp_share used instead on boss types.
@export var boss_hp_share: float = 0.0
## Strikes (STORM) or mines (MINES).
@export var count: int = 0
## Blast radius px (MINES) or half height of the fire band px (FIREWALL).
@export var radius: float = 0.0
## Contact distance px that sets a mine off (a monster's own radius is added).
@export var trigger_radius: float = 0.0
## Spot in the field from the top (0) to the wall line (1): FIREWALL line, MINES upper bound.
@export var field_y_share: float = 0.0
## TIME_SLOW speed factor, BARRAGE cooldown factor, BLIZZARD extra damage while frozen.
@export var multiplier: float = 1.0
## Damage element (STORM, FIREWALL, MINES; also picks the kill effect).
@export var element: Element.Type = Element.Type.PHYSICAL
## pixelfx effect played on use (STORM: on each strike, MINES: on each blast); null = none.
@export var vfx: SpriteFrames
## Screen pixels per effect pixel.
@export var vfx_scale: float = 1.0
## First frame played (skips a slow wind-up).
@export var vfx_start_frame: int = 0
## Offset (px) from the effect's spot to its pivot.
@export var vfx_offset: Vector2 = Vector2.ZERO
## Full-screen flash on use (alpha = start strength; 0 = none).
@export var flash_color: Color = Color(1.0, 1.0, 1.0, 0.0)
## Seconds the flash fades out.
@export var flash_time: float = 0.0
