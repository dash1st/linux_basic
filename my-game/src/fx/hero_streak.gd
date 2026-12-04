class_name HeroStreak
extends Node2D
## The ranger's arrow: a short pixel streak from the hero to its target that fades out
## over GameConfig.hero_streak_time, then frees itself.
## Implements: design/combat-v3.md §7 (hero attack visuals), story-024-heroes.

## Palette light wood and outline (tools/sprites/make_sprites.py).
const SHAFT_COLOR := Color8(246, 234, 210)
const OUTLINE_COLOR := Color8(26, 28, 44)

var _config: GameConfig
var _to: Vector2 = Vector2.ZERO
var _age: float = 0.0


## Streak from this node's position to [param target] (global, same canvas).
## Call before adding to the tree, with position set.
func setup(config: GameConfig, target: Vector2) -> void:
	_config = config
	_to = target


func _process(delta: float) -> void:
	_age += delta
	if _config == null or _age >= _config.hero_streak_time:
		queue_free()
		return
	modulate.a = 1.0 - _age / _config.hero_streak_time
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	var pixel: float = _config.pixel_scale
	var end: Vector2 = _to - position
	draw_line(Vector2.ZERO, end, OUTLINE_COLOR, pixel * 2.0)
	draw_line(Vector2.ZERO, end, SHAFT_COLOR, pixel)
