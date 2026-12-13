class_name ScreenShake
extends Camera2D
## Field camera that shakes by moving its offset. The view is the plain field
## (top-left anchored at the origin); HUD and overlays sit on their own
## CanvasLayers and never shake. Shakes stack: a new one adds to what is left of
## the current one, capped at GameConfig.shake_max_strength, and fades linearly.
## Uses its own RNG so shaking never changes the seeded wave/field RNG.
## Implements: design/game-brief.md (Hooks), story-007-juice (screen shake).

var _config: GameConfig
var _rng := RandomNumberGenerator.new()
## Amplitude (px) at the start of the current shake.
var _peak: float = 0.0
var _duration: float = 0.0
var _time_left: float = 0.0


func _ready() -> void:
	anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	position = Vector2.ZERO
	_rng.randomize()


## Injects the config (for the strength cap).
func setup(config: GameConfig) -> void:
	_config = config


## Starts or strengthens a shake: amplitude [param strength] px on top of the
## current one (capped), lasting at least [param duration] seconds from now.
func add_shake(strength: float, duration: float) -> void:
	if _config == null or strength <= 0.0 or duration <= 0.0:
		return
	_peak = minf(current_strength() + strength, _config.shake_max_strength)
	_time_left = maxf(_time_left, duration)
	_duration = _time_left


## Amplitude (px) of the shake right now (0 when still).
func current_strength() -> float:
	if _time_left <= 0.0 or _duration <= 0.0:
		return 0.0
	return _peak * _time_left / _duration


func _process(delta: float) -> void:
	if _time_left <= 0.0:
		if offset != Vector2.ZERO:
			offset = Vector2.ZERO
		return
	_time_left = maxf(_time_left - delta, 0.0)
	var amplitude: float = current_strength()
	offset = Vector2(_rng.randf_range(-amplitude, amplitude),
		_rng.randf_range(-amplitude, amplitude)).round()
