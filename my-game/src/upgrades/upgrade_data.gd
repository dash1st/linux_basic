class_name UpgradeData
extends Resource
## One upgrade card: what the card shows (name, description, icon) and what it
## does (effect kind + amount). One .tres per upgrade lives in assets/data/upgrades/;
## the pool offered between waves is GameConfig.upgrades.
## Implements: design/game-brief.md (Core loop, Challenge), story-005-upgrade-cards,
## story-008-elements-and-hp (POWER is a percentage of the base damage),
## story-013-sub-weapons-cards (card categories, max levels; design/combat-v2.md §5),
## story-014-passives (PASSIVE cards).

## What kind of card it is; CardContext decides levels and availability per category.
enum Category {
	STAT, ## Applies effect/amount (RunStats, wall heal); level = times picked.
	SUB_WEAPON, ## Equips sub_weapon into a free slot, or levels it up once owned.
	PASSIVE, ## Takes passive (while fewer than GameConfig.max_passives are owned) or levels it up.
}

## What an upgrade changes. RunStats applies the stat effects; Main heals the wall.
enum Effect {
	BALL_RADIUS, ## Cannonball radius += amount (px), capped at GameConfig.ball_radius_max.
	BOUNCES, ## Wall bounces before a ball disappears += amount.
	COOLDOWN_SCALE, ## Shot cooldown *= amount, floored at GameConfig.shot_cooldown_min.
	BALLS_PER_SHOT, ## Balls fired per shot += amount (spread by GameConfig.multishot_spread_degrees).
	BALL_DAMAGE, ## Ball damage += amount × GameConfig.ball_damage (0.25 = +25 % of base).
	WALL_REPAIR, ## Wall heals amount HP, up to its current maximum.
	WALL_MAX, ## Wall maximum HP += amount, and the wall heals the same amount.
}

@export_group("Card")
## Short name used in logs and debug output.
@export var id: StringName = &""
## Card title (English: the web build has no Korean font).
@export var display_name: String = ""
## One-line card description (English).
@export var description: String = ""
## 16x16 pixel icon shown on the card.
@export var icon: Texture2D

@export_group("Effect")
## What kind of card it is.
@export var category: Category = Category.STAT
## STAT: times it can be picked per run (it leaves the pool after that).
## SUB_WEAPON / PASSIVE use the weapon's or passive's own max level instead.
@export var max_level: int = 1
## SUB_WEAPON: the weapon it equips or levels up.
@export var sub_weapon: SubWeaponData
## PASSIVE: the passive it takes or levels up (name, icon and text come from it).
@export var passive: PassiveData
## What the upgrade changes.
@export var effect: Effect = Effect.BALL_RADIUS
## Size of the change; whole-number effects round it.
@export var amount: float = 1.0
