class_name FirePatch
extends Node2D
## A timed patch of fire on the ground (FIRE tech Inferno): lasts duration s, is
## drawn as flickering art-pixel flames inside its radius, and frees itself when
## it runs out. Main burns every monster standing in it (burn_potency per tick)
## each frame; the patch itself only keeps time and draws.
## Implements: story-012-cannon-tech-tree (Inferno; design/combat-v2.md §4).

## Seconds between flame flickers.
const FLICKER_SECONDS := 0.12
## Opacity of the flames while the patch is fresh.
const FLAME_ALPHA := 0.55
## Flame colours (from the sprite palette): red, lava glow, yellow.
const FLAME_COLORS: Array[Color] = [Color8(200, 60, 70), Color8(240, 124, 44), Color8(255, 214, 110)]

## Patch radius (px) to a monster's edge.
var radius: float = 0.0
## Burn damage per tick given to monsters inside.
var burn_potency: float = 0.0

var _config: GameConfig
var _duration: float = 0.0
var _time_left: float = 0.0
var _flicker_left: float = 0.0
var _phase: int = 0


## Injects the config and the patch's [param patch_radius] (px), [param duration]
## (s) and [param burn] per tick. Call before adding to the tree.
func setup(config: GameConfig, patch_radius: float, duration: float, burn: float) -> void:
	_config = config
	radius = patch_radius
	burn_potency = burn
	_duration = duration
	_time_left = duration


## True when [param point] with [param margin] (a monster radius) touches the patch.
func covers(point: Vector2, margin: float) -> bool:
	return point.distance_to(position) <= radius + margin


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		_flicker_left += FLICKER_SECONDS
		_phase += 1
		queue_redraw()


func _draw() -> void:
	var pixel: float = _config.pixel_scale
	var cells: int = ceili(radius / pixel)
	var alpha: float = FLAME_ALPHA * clampf(_time_left / _duration, 0.0, 1.0) if _duration > 0.0 else 0.0
	for y: int in range(-cells, cells + 1):
		for x: int in range(-cells, cells + 1):
			if Vector2(x, y).length() * pixel > radius:
				continue
			# A checker of flame cells that shifts every flicker.
			var pick: int = absi(x * 3 + y * 5 + _phase) % (FLAME_COLORS.size() + 1)
			if pick >= FLAME_COLORS.size():
				continue
			draw_rect(Rect2(Vector2(x, y) * pixel, Vector2(pixel, pixel)), Color(FLAME_COLORS[pick], alpha))
