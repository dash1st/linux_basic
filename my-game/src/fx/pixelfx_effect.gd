class_name PixelfxEffect
extends AnimatedSprite2D
## Plays one pixelfx effect imported by addons/pixelfx_importer (a SpriteFrames with pixelfx metadata).
## The node's position is the effect's pivot (e.g. the feet of a ground effect). One-shot effects free
## themselves when the animation ends; looping ones run until freed.
## Implements: design/game-brief.md (Look and references), pixelfx pipeline (tools/pixelfx-export.sh).


## Starts the effect. `art_scale` is screen pixels per effect pixel (keep it a whole number).
func setup(effect_frames: SpriteFrames, art_scale: float) -> void:
	sprite_frames = effect_frames
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	scale = Vector2(art_scale, art_scale)
	var pivot: Vector2 = effect_frames.get_meta(&"pixelfx_pivot", Vector2.ZERO)
	offset = -pivot
	if not effect_frames.get_animation_loop(&"default"):
		animation_finished.connect(queue_free)
	play(&"default")
