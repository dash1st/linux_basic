class_name DamageNumber
extends Node2D
## Floating damage number in the 3x5 pixel font of ComboLabel. Weakness hits are
## bigger, yellow and end in "!"; resisted hits small and grey; neutral hits white
## (sizes and colours in GameConfig). Critical hits (CRITICAL passive) are the biggest,
## orange, with a small "CRIT" tag above. It rises, fades out and frees itself.
## Implements: design/combat-v2.md §1 (Feedback), story-008-elements-and-hp, story-014-passives.

var _config: GameConfig
var _text: String = ""
var _cell: float = 0.0
var _color := Color.WHITE
var _age: float = 0.0
var _critical: bool = false


## Shows [param result]'s amount (rounded, at least 1) styled by its kind.
## Call before adding to the tree, with position set.
func setup(config: GameConfig, result: Damage.Result) -> void:
	_config = config
	_text = str(maxi(roundi(result.amount), 1))
	match result.kind:
		Damage.Kind.WEAK:
			_text += "!"
			_cell = config.damage_number_weak_pixel_size
			_color = config.damage_number_weak_color
		Damage.Kind.RESIST:
			_cell = config.damage_number_resist_pixel_size
			_color = config.damage_number_resist_color
		_:
			_cell = config.damage_number_pixel_size
			_color = config.damage_number_color
	_critical = result.critical
	if _critical:
		_cell = config.damage_number_crit_pixel_size
		_color = config.damage_number_crit_color


func _process(delta: float) -> void:
	_age += delta
	if _config == null or _age >= _config.damage_number_lifetime:
		queue_free()
		return
	position.y -= _config.damage_number_rise_speed * delta
	modulate.a = clampf(1.0 - _age / _config.damage_number_lifetime, 0.0, 1.0)


func _draw() -> void:
	if _config == null:
		return
	var shadow: float = maxf(floorf(_cell * 0.5), 1.0)
	ComboLabel.draw_pixel_text(self, _text, _cell, _color, Vector2(shadow, shadow))
	if not _critical:
		return
	# The tag sits one tag-glyph height above the number's top edge.
	var tag_cell: float = _config.damage_number_crit_label_pixel_size
	var tag_y: float = -(ComboLabel.GLYPH_HEIGHT * (_cell + tag_cell) * 0.5 + tag_cell)
	draw_set_transform(Vector2(0.0, roundf(tag_y)))
	ComboLabel.draw_pixel_text(self, "CRIT", tag_cell, _color, Vector2(tag_cell, tag_cell) * 0.5)
	draw_set_transform(Vector2.ZERO)
