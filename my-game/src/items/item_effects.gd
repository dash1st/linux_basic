class_name ItemEffects
extends Node2D
## Runs the shop items used in battle: instant effects (nuke, blizzard, repair) and the
## timed ones (fire line, lightning storm, time slow, mines, barrage), and draws the fire
## line and the mines. Damage goes straight to the monsters; Main's status-death pass
## removes the ones that die. Main adds this node to the field-freeze list so overlays
## and pause stop it. All numbers come from ItemData.
## Implements: design/combat-v4.md §3 (Shop items), story-029-shop-items.

## Fire band colours (flickers between them).
const FIRE_COLORS: Array[Color] = [Color8(240, 124, 44, 200), Color8(255, 214, 110, 200), Color8(200, 60, 70, 200)]
## Seconds per fire flicker step.
const FIRE_FLICKER_TIME := 0.08
## Screen pixels per icon pixel for placed mines.
const MINE_ART_SCALE := 3.0
## Canvas layer of the use flash (over the field, under the pause menu).
const FLASH_LAYER := 6

var _config: GameConfig
var _run_stats: RunStats
var _enemies: Node
var _shots: Node
var _wall: Wall
var _cannon: Cannon
var _effects: Node2D
var _shake: ScreenShake
var _sfx: Sfx
var _rng := RandomNumberGenerator.new()
var _age: float = 0.0
var _slow: ItemData
var _slow_left: float = 0.0
var _barrage: ItemData
var _barrage_left: float = 0.0
var _firewall: ItemData
var _firewall_left: float = 0.0
var _storm: ItemData
var _storm_strikes_left: int = 0
var _storm_next: float = 0.0
var _mines: Array[Vector2] = []
var _mine_items: Array[ItemData] = []
var _flash := ColorRect.new()


## Injects the config and the battle nodes the items act on.
func setup(config: GameConfig, run_stats: RunStats, enemies: Node, shots: Node, wall: Wall,
		cannon: Cannon, effects: Node2D, shake: ScreenShake, sfx: Sfx) -> void:
	_config = config
	_run_stats = run_stats
	_enemies = enemies
	_shots = shots
	_wall = wall
	_cannon = cannon
	_effects = effects
	_shake = shake
	_sfx = sfx
	_rng.randomize()


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = FLASH_LAYER
	add_child(layer)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.size = _config.field_size if _config != null else Vector2.ZERO
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	layer.add_child(_flash)


## Uses one [param item] now (the caller already took it from the stock).
func use(item: ItemData) -> void:
	if item == null or _config == null:
		return
	_play_flash(item)
	match item.effect:
		ItemData.Effect.NUKE:
			for enemy: Enemy in _living():
				enemy.lose_health(enemy.max_health * _share(item, enemy), item.element)
			_play_vfx(item, _field_center())
			_shake.add_shake(_config.shake_explosion_strength * 2.0, _config.shake_explosion_duration * 2.0)
			_sfx.play(Sfx.EXPLOSION)
		ItemData.Effect.BLIZZARD:
			for enemy: Enemy in _living():
				enemy.apply_status(StatusEffects.Kind.FREEZE, 0.0, item.duration)
				enemy.mark_frozen_vulnerable(item.multiplier, item.duration)
			_play_vfx(item, _field_center())
			_sfx.play(Sfx.ICE)
		ItemData.Effect.FIREWALL:
			_firewall = item
			_firewall_left = item.duration
			_sfx.play(Sfx.FIRE)
		ItemData.Effect.STORM:
			_storm = item
			_storm_strikes_left = maxi(item.count, 0)
			_storm_next = 0.0
			_sfx.play(Sfx.LIGHTNING)
		ItemData.Effect.TIME_SLOW:
			_slow = item
			_slow_left = item.duration
			_sfx.play(Sfx.POWERUP)
		ItemData.Effect.REPAIR:
			_wall.heal(roundi(_run_stats.wall_max_health * item.hp_share))
			_sfx.play(Sfx.HEAL)
		ItemData.Effect.MINES:
			var x_min: float = _config.side_wall_width + item.trigger_radius
			var x_max: float = _config.field_size.x - _config.side_wall_width - item.trigger_radius
			var y_min: float = _config.wall_line_y * item.field_y_share
			var y_max: float = _config.wall_line_y - item.trigger_radius * 2.0
			for i: int in item.count:
				_mines.append(Vector2(_rng.randf_range(x_min, x_max), _rng.randf_range(y_min, y_max)))
				_mine_items.append(item)
		ItemData.Effect.BARRAGE:
			_barrage = item
			_barrage_left = item.duration
			_cannon.cooldown_scale = item.multiplier
			_sfx.play(Sfx.POWERUP)
	queue_redraw()


## True while a BARRAGE runs (balls pierce shields).
func is_barrage_active() -> bool:
	return _barrage_left > 0.0


func _process(delta: float) -> void:
	if _config == null:
		return
	_age += delta
	_tick_time_slow(delta)
	if _barrage_left > 0.0:
		_barrage_left -= delta
		if _barrage_left <= 0.0:
			_cannon.cooldown_scale = 1.0
	if _firewall_left > 0.0:
		_firewall_left -= delta
		var line_y: float = _config.wall_line_y * _firewall.field_y_share
		for enemy: Enemy in _living():
			if absf(enemy.position.y - line_y) <= _firewall.radius + enemy.radius:
				enemy.lose_health(enemy.max_health * _share(_firewall, enemy) * delta, _firewall.element)
	if _storm_strikes_left > 0:
		_storm_next -= delta
		while _storm_strikes_left > 0 and _storm_next <= 0.0:
			_storm_strikes_left -= 1
			_storm_next += _storm.duration / maxf(_storm.count, 1)
			_strike(_storm)
	_tick_mines()
	if _firewall_left > 0.0 or not _mines.is_empty():
		queue_redraw()
	elif _firewall != null:
		_firewall = null
		queue_redraw()


func _tick_time_slow(delta: float) -> void:
	var speed: float = 1.0
	if _slow_left > 0.0:
		_slow_left -= delta
		speed = _slow.multiplier if _slow_left > 0.0 else 1.0
	for enemy_node: Node in _enemies.get_children():
		(enemy_node as Enemy).time_scale = speed
	for shot_node: Node in _shots.get_children():
		var shot: EnemyShot = shot_node as EnemyShot
		if shot != null:
			shot.time_scale = speed


func _strike(item: ItemData) -> void:
	var targets: Array[Enemy] = []
	for enemy: Enemy in _living():
		if not enemy.is_phased():
			targets.append(enemy)
	if targets.is_empty():
		return
	var target: Enemy = targets[_rng.randi_range(0, targets.size() - 1)]
	target.apply_damage(target.max_health * _share(item, target), item.element, false)
	_play_vfx(item, target.position)
	_shake.add_shake(_config.shake_hit_strength, _config.shake_hit_duration)
	_sfx.play(Sfx.HIT)


func _tick_mines() -> void:
	var i: int = 0
	while i < _mines.size():
		var at: Vector2 = _mines[i]
		var item: ItemData = _mine_items[i]
		var touched: bool = false
		for enemy: Enemy in _living():
			if enemy.position.distance_to(at) <= item.trigger_radius + enemy.radius:
				touched = true
				break
		if not touched:
			i += 1
			continue
		_mines.remove_at(i)
		_mine_items.remove_at(i)
		for enemy: Enemy in _living():
			if enemy.position.distance_to(at) <= item.radius + enemy.radius:
				enemy.lose_health(enemy.max_health * _share(item, enemy), item.element)
		_play_vfx(item, at)
		_shake.add_shake(_config.shake_explosion_strength, _config.shake_explosion_duration)
		_sfx.play(Sfx.EXPLOSION_SMALL)
		queue_redraw()


func _draw() -> void:
	if _firewall_left > 0.0 and _firewall != null:
		var line_y: float = _config.wall_line_y * _firewall.field_y_share
		var step: int = int(_age / FIRE_FLICKER_TIME)
		var left: float = _config.side_wall_width
		var width: float = _config.field_size.x - left * 2.0
		draw_rect(Rect2(left, line_y - _firewall.radius, width, _firewall.radius * 2.0),
			FIRE_COLORS[step % FIRE_COLORS.size()])
		draw_rect(Rect2(left, line_y - _firewall.radius * 0.4, width, _firewall.radius * 0.8),
			FIRE_COLORS[(step + 1) % FIRE_COLORS.size()])
	for i: int in _mines.size():
		var icon: Texture2D = _mine_items[i].icon
		if icon != null:
			var size: Vector2 = icon.get_size() * MINE_ART_SCALE
			draw_texture_rect(icon, Rect2((_mines[i] - size * 0.5).floor(), size), false)


## Living monsters (not yet removed).
func _living() -> Array[Enemy]:
	var living: Array[Enemy] = []
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if not enemy.is_queued_for_deletion() and not enemy.is_dead():
			living.append(enemy)
	return living


func _share(item: ItemData, enemy: Enemy) -> float:
	return item.boss_hp_share if _config.boss_types.has(enemy.data) else item.hp_share


func _field_center() -> Vector2:
	return Vector2(_config.field_size.x * 0.5, _config.wall_line_y * 0.5)


func _play_flash(item: ItemData) -> void:
	if item.flash_color.a <= 0.0 or item.flash_time <= 0.0:
		return
	_flash.size = _config.field_size
	_flash.color = item.flash_color
	var tween: Tween = create_tween()
	tween.tween_property(_flash, "color:a", 0.0, item.flash_time)


func _play_vfx(item: ItemData, at: Vector2) -> void:
	if item.vfx == null:
		return
	var effect := PixelfxEffect.new()
	effect.position = at + item.vfx_offset
	_effects.add_child(effect)
	effect.setup(item.vfx, item.vfx_scale)
	effect.frame = mini(item.vfx_start_frame, item.vfx.get_frame_count(&"default") - 1)
