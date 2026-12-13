class_name HeroStreak
extends Node2D
## A ranged hero's shot: a bolt (the given colour and size) flies from the hero to its
## target over GameConfig.hero_streak_time, leaving a fading line, then frees itself.
## The ranger's arrow is a thin light bolt; the mage's fireball a big red one.
## Implements: design/combat-v3.md §7 (hero attack visuals), story-024-heroes.

## Palette light wood and outline (tools/sprites/make_sprites.py).
const SHAFT_COLOR := Color8(246, 234, 210)
const OUTLINE_COLOR := Color8(26, 28, 44)

var _config: GameConfig
var _to: Vector2 = Vector2.ZERO
var _age: float = 0.0
var _color: Color = SHAFT_COLOR
var _head: float = 0.0


## Bolt from this node's position to [param target] (global, same canvas) in
## [param color]; [param head_pixels] is the bolt head's size in art pixels (0 = a line
## only). Call before adding to the tree, with position set.
func setup(config: GameConfig, target: Vector2, color: Color = SHAFT_COLOR, head_pixels: float = 0.0) -> void:
	_config = config
	_to = target
	_color = color
	_head = head_pixels


func _process(delta: float) -> void:
	_age += delta
	if _config == null or _age >= _config.hero_streak_time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	var pixel: float = _config.pixel_scale
	var end: Vector2 = _to - position
	var share: float = clampf(_age / _config.hero_streak_time, 0.0, 1.0)
	var tip: Vector2 = end * minf(share * 2.0, 1.0)
	var fade := Color(1.0, 1.0, 1.0, 1.0 - share)
	draw_line(Vector2.ZERO, tip, OUTLINE_COLOR * fade, pixel * 2.0)
	draw_line(Vector2.ZERO, tip, _color * fade, pixel)
	if _head > 0.0 and share < 0.5:
		draw_circle(tip, _head * pixel, OUTLINE_COLOR)
		draw_circle(tip, (_head - 1.0) * pixel, _color)
