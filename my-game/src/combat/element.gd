class_name Element
extends RefCounted
## The four damage elements. Every damage source (cannon, sub-weapon, skill,
## terrain) carries one; monsters list the ones they are weak to or resist
## (EnemyData.weaknesses / resistances). Only constants live here.
## Implements: design/combat-v2.md §1 (Elements and matchups), story-008-elements-and-hp.

## A damage element. Stored as an int in .tres files (FIRE = 0 ... PHYSICAL = 3).
enum Type {
	FIRE, ## Rider: burn (damage over time).
	FROST, ## Rider: slow.
	SHOCK, ## Rider: chains to nearby enemies (later story).
	PHYSICAL, ## Rider: pierce (the cannon's behaviour).
}

## Display colour per element, from the sprite palette (tools/sprites/make_sprites.py).
const COLORS: Dictionary[Type, Color] = {
	Type.FIRE: Color8(200, 60, 70),
	Type.FROST: Color8(160, 230, 255),
	Type.SHOCK: Color8(255, 214, 110),
	Type.PHYSICAL: Color8(160, 172, 190),
}
