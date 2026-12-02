class_name Arrow
extends Node2D
## Arrow shot by a skeleton archer: flies straight down at its speed and, when it
## reaches the wall line, emits arrived (Main damages the wall) and frees itself.
## Drawn from assets/sprites/arrow.png at GameConfig.pixel_scale.
## Implements: design/combat-v2.md §2 (skeleton archer), story-009-new-monsters-bosses.

## Emitted once when the arrow reaches the wall line, just before it frees itself.
signal arrived(arrow: Arrow)

const TEXTURE: Texture2D = preload("res://assets/sprites/arrow.png")

## Wall HP this arrow removes on arrival.
var damage: int = 0

var _config: GameConfig
var _speed: float = 0.0
var _has_arrived: bool = false


## Injects the config, the wall damage and the flight speed (px/s). Call before
## adding to the tree, with position set.
func setup(config: GameConfig, arrow_damage: int, speed: float) -> void:
	_config = config
	damage = arrow_damage
	_speed = speed


func _process(delta: float) -> void:
	if _config == null or _has_arrived:
		return
	position.y += _speed * delta
	if position.y >= _config.wall_line_y:
		_has_arrived = true
		arrived.emit(self)
		queue_free()


func _draw() -> void:
	if _config == null:
		return
	var pixel: float = _config.pixel_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel, pixel))
	draw_texture(TEXTURE, -(TEXTURE.get_size() * 0.5).floor())
