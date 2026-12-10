class_name Main
extends Node2D
## Composition root: loads the config, turns pointer input into cannon aim/release,
## spawns cannonballs, starts the wave spawner, resolves ball-vs-enemy hits (shield
## deflection, multi-HP, splitting) and enemy-vs-wall contact, runs game over and
## restart, shows the upgrade cards after each cleared wave (owning the run's
## RunStats and injecting it), keeps the score and best score (Score + SaveData),
## plays the juice (screen shake, death puffs, multi-kill labels, sound effects
## through the injected Sfx pool, mute toggle) and draws the pixel-art field.
## Mouse input arrives as touch events (project setting emulate_touch_from_mouse),
## so a single InputEventScreenTouch/ScreenDrag path handles both.
## Implements: design/game-brief.md (Controls, First minute, Look and references,
## Goal & fail state, Challenge), story-001-pull-and-shoot, story-002-wall-hp-game-over,
## story-003-lane-waves, story-004-enemy-types, story-005-upgrade-cards,
## story-006-score-high-score, story-007-juice, story-008-elements-and-hp (elemental
## damage, kills at HP 0 incl. burn kills, floating damage numbers), story-009-new-monsters-bosses
## (phased enemies ignore balls, ice wisps freeze the cannon, shaman heal pulses,
## archer arrows damage the wall, lich summons), story-010-random-map-themes (a run is
## a chain of stages: each boss wave, after its card pick, ends the stage and the next
## one gets a new themed map from StageSequence; design/combat-v2.md §3),
## story-011-terrain-features (balls vs boulders/trees/barrels/crystals, monsters vs
## water/ice/lava patches, SHOCK chains through water; drawn by a TerrainView),
## story-012-cannon-tech-tree (tech points per cleared wave, the TECH screen after
## the card pick, and the tech riders on ball hits: burn, splash, fire patches,
## slow, freeze, shatter, chain arcs, stun, storm bounce arcs, Breaker, knockback,
## Siege; design/combat-v2.md §4), story-013-sub-weapons-cards (capped cards drawn against a
## CardContext: EQUIP / level-up sub-weapon cards and REPAIR only when damaged; the
## sub-weapon turrets on the wall slots and their cone, bolt, arc and piercing attacks;
## design/combat-v2.md §5), story-014-passives (PASSIVE cards, critical rolls on cannon and
## sub-weapon hits, EXPLOIT/EXECUTE through Enemy.bind_passives, the wall regen freezing
## with the field, the HUD passive row), story-015-active-skills (the skill bar: Meteor
## targeting and blast, Bulwark wall shield, Blizzard slow, Thunder strikes on the
## highest-HP monsters; cooldowns pause with the field; design/combat-v2.md §6),
## story-016-gold-armory (gold per kill + coin, banking at game over, armory bonuses,
## unlock-filtered cards and the chosen loadout via setup(); RETRY / ARMORY),
## story-018-endless-tech (endless tech ranks, TP → gold), story-019-stages-service-screen
## (stage = boss_wave_interval waves; after the boss's card pick and TECH screen the
## service screen opens, then the next stage starts; kills feed the HUD wave progress;
## design/combat-v3.md §1-2), story-025-flow-polish (first-run guide, pause menu, result
## screen; §8), story-026-feel-fx-music (element hit/kill pixelfx with live caps, theme
## music through Music, mute covering both; §9).

## Emitted once when the wall falls, after the best score and the run's gold were banked and saved.
## The game-over screen subscribes to it.
signal game_ended(stage: int, waves_survived: int, kills: int, score: int, best_score: int, best_stage: int,
		is_new_best: bool, gold: int)
## The game-over RETRY button was tapped (the App starts a fresh run).
signal retry_requested
## The game-over ARMORY button was tapped (the App shows the armory).
signal armory_requested

const CONFIG: GameConfig = preload("res://assets/data/game_config.tres")
const CANNONBALL_SCENE: PackedScene = preload("res://src/projectile/cannonball.tscn")
const HIT_EFFECT_SCENE: PackedScene = preload("res://src/fx/hit_effect.tscn")
const COMBO_LABEL_SCENE: PackedScene = preload("res://src/fx/combo_label.tscn")
const WALL_LEFT_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/wall_side_left.svg")
const WALL_RIGHT_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/wall_side_right.svg")
## Entry scene, opened by ARMORY when Main runs on its own (no App listening).
const APP_SCENE_PATH := "res://src/game/app.tscn"

const NO_TOUCH := -1
const NO_SLOT := SkillBar.NO_SLOT

## Debug: wave the run starts at (1 for a normal run). Set before the node enters the tree.
@export var start_wave: int = 1
## Debug: run seed used instead of GameConfig.random_seed when non-zero.
@export var debug_seed: int = 0
## Debug: theme id (e.g. &"desert") used for every stage instead of the shuffled order.
@export var debug_theme: StringName = &""

## Waves cleared so far, shown on the game-over screen.
var waves_survived: int = 0

## Wave and card RNG, seeded with the run seed.
var _rng := RandomNumberGenerator.new()
## The run's stages: seed, shuffled themes, current theme and map.
var _stages: StageSequence
## True between a boss wave's clear and the start of the next stage.
var _stage_ending: bool = false
var _touch_index: int = NO_TOUCH
var _touch_start: Vector2 = Vector2.ZERO
var _is_game_over: bool = false
## True while the upgrade cards or the TECH screen are up (field frozen, cannon input ignored).
var _is_picking: bool = false
## Upgradable values for this run; recreated by the restart's scene reload.
var _run_stats: RunStats = RunStats.new(CONFIG)
## This run's tech tree (TP, levels); recreated by the restart's scene reload.
## This run's constellation tree (made in _ready once the main weapon is known).
var _tech_tree: Constellation
## Run clock (s) for mark expiry.
var _clock: float = 0.0
## Resonance: seconds the crystal beam still deals GameConfig.resonance_damage_factor damage.
var _resonance_left: float = 0.0
## Lightning Rod: enemy -> (seconds left, seconds to the next arc).
var _rods: Dictionary[Enemy, Vector2] = {}
## Command: the enemy the last main hit struck.
var _last_target: Enemy
## Commander: sub-weapon slots the constellation already added.
var _granted_slots: int = 0
## Freeze/stun chance rolls, seeded from the run seed apart from the wave/card RNG.
var _proc_rng := RandomNumberGenerator.new()
## Sub-weapon slots and levels for this run; recreated by the restart's scene reload.
var _loadout: SubWeaponLoadout = SubWeaponLoadout.new(CONFIG.sub_slots_start, CONFIG)
## Card levels and availability for the draw (reads _loadout).
var _card_context: CardContext = CardContext.new(_loadout, _run_stats, CONFIG.max_passives)
## Sub-weapon turrets on the wall slots (created in _ready, frozen with the field).
var _turrets := Node2D.new()
## Sub-weapon bolts in flight (created in _ready, frozen with the field).
var _sub_bolts := Node2D.new()
## Inferno fire patches on the ground (under monsters; created in _ready).
var _fire_patches := Node2D.new()
## The save (best score, mute, gold, armory): the App's, or loaded here when Main runs alone.
var _save_data: SaveData = SaveData.new(CONFIG.save_path)
## Armory progress: run bonuses, unlocks, loadout and the bank for this run's gold.
var _meta: MetaProgress
## The main weapon of this run (design/combat-v5-constellation.md §1).
var _main_weapon: MainWeaponData
## Crystal: seconds to the next beam hit.
var _beam_tick_left: float = 0.0
## This run's score; recreated by the restart's scene reload.
var _score: Score
## Randomness for purely visual effects, kept apart from the seeded field/wave RNG.
var _fx_rng := RandomNumberGenerator.new()
## Draws the current stage's terrain under the monsters (created in _ready).
var _terrain_view := TerrainView.new()
## Skill bar slots, cooldowns and falling strikes (created in _ready, frozen with the field).
var _skills := ActiveSkills.new()
## Slot of the targeted skill waiting for its field tap (NO_SLOT = none).
var _targeting_slot: int = NO_SLOT
## Hero whose skill is armed and waits for its field tap (null = none; story-028).
var _armed_hero: Hero
## The armed hero's next field tap casts its skill (false: it moves its post).
var _armed_skill: bool = false
## Between-stage service screen (created in _ready).
var _service_screen := ServiceScreen.new()
## Terrain that appears and expires during waves (story-022).
var _living_terrain := LivingTerrain.new()
## Cannonballs lodged in boulders (story-023): kept out of _projectiles so they never hit or block.
var _lodged_balls := Node2D.new()
## Glowing boulder under the current press (a tap on it releases its balls), or null.
var _tap_boulder: Terrain
## This run's heroes: hired ones, deployment, levels (story-024-heroes).
var _roster: HeroRoster
## Parent of the Hero nodes on the field.
var _heroes := Node2D.new()
## Pause overlay and first-run guide (story-025-flow-polish).
var _pause_menu := PauseMenu.new()
var _guide := GuideOverlay.new()
## Shop items used in this run (story-029-shop-items).
var _item_effects := ItemEffects.new()

@onready var _cannon: Cannon = $Cannon
@onready var _enemies: Node2D = $Enemies
@onready var _projectiles: Node2D = $Projectiles
@onready var _enemy_shots: Node2D = $EnemyShots
@onready var _wave_spawner: WaveSpawner = $WaveSpawner
@onready var _wall: Wall = $Wall
@onready var _hud: Hud = $Hud
@onready var _skill_bar: SkillBar = $SkillBar
@onready var _game_over_screen: GameOverScreen = $GameOver
@onready var _upgrade_picker: UpgradePicker = $UpgradePicker
var _tech_screen := ConstellationScreen.new()
## The tree screen is open over the service screen (closing it returns there).
var _tree_from_service: bool = false
@onready var _effects: Node2D = $Effects
@onready var _shake: ScreenShake = $ScreenShake
@onready var _sfx: Sfx = $Sfx
## Theme music (story-026-feel-fx-music).
var _music := Music.new()
## Element hit/kill effects alive now (capped by vfx_hit_max_live / vfx_kill_max_live).
var _live_vfx: int = 0


## Injects the armory progress and the save it is stored in. Call before Main
## enters the tree; without it (Main run on its own) _ready loads both from
## GameConfig.save_path.
func setup(meta: MetaProgress, save_data: SaveData) -> void:
	_meta = meta
	_save_data = save_data


func _ready() -> void:
	if _meta == null:
		_save_data.load_from_disk()
		_meta = MetaProgress.from_config(CONFIG)
		_meta.load_from(_save_data)
	# Armory bonuses: start wall HP and base power (RunStats), start TP, unlocks, loadout.
	_main_weapon = _meta.selected_main()
	if _main_weapon == null and not CONFIG.main_weapons.is_empty():
		_main_weapon = CONFIG.main_weapons[0]
	_tech_tree = Constellation.new(CONFIG.constellation, _main_weapon.id if _main_weapon != null else &"")
	_tech_tree.tier_points = CONFIG.tree_tier_points
	_run_stats.set_armory_bonuses(_meta.wall_hp_bonus(), _meta.damage_bonus())
	_tech_tree.add_points(_meta.start_tech_points())
	_card_context.locked_ids = _meta.locked_ids()
	var hired: Array[HeroData] = []
	for hero: HeroData in CONFIG.heroes:
		if hero != null and _meta.is_hired(hero.id):
			hired.append(hero)
	_roster = HeroRoster.new(CONFIG, hired)
	# The run seed is captured once; waves/cards use it directly, maps and the
	# theme order use derived sub-seeds (StageSequence).
	var run_seed: int = StageSequence.resolve_run_seed(
		debug_seed if debug_seed != 0 else CONFIG.random_seed)
	_rng.seed = run_seed
	_proc_rng.seed = hash(run_seed)
	var forced_theme: StageTheme = null
	for theme: StageTheme in CONFIG.stage_themes:
		if theme != null and theme.id == debug_theme:
			forced_theme = theme
	_stages = StageSequence.new(CONFIG, run_seed, forced_theme)
	_fx_rng.randomize()
	_terrain_view.name = &"TerrainView"
	_terrain_view.setup(CONFIG)
	add_child(_terrain_view)
	# First child: drawn after the map (Main's own _draw) and before monsters and balls.
	move_child(_terrain_view, 0)
	_fire_patches.name = &"FirePatches"
	add_child(_fire_patches)
	move_child(_fire_patches, 1)
	_lodged_balls.name = &"LodgedBalls"
	add_child(_lodged_balls)
	move_child(_lodged_balls, 2)
	# Heroes walk among the monsters, under the balls.
	_heroes.name = &"Heroes"
	add_child(_heroes)
	move_child(_heroes, _projectiles.get_index())
	# Turrets and their bolts: over the wall and monsters, under the effects.
	_turrets.name = &"Turrets"
	add_child(_turrets)
	move_child(_turrets, _effects.get_index())
	_sub_bolts.name = &"SubBolts"
	add_child(_sub_bolts)
	move_child(_sub_bolts, _effects.get_index())
	# Strike rings: under the effects so the blast covers them.
	_skills.name = &"ActiveSkills"
	_skills.setup(_meta.loadout())
	_skills.strike_landed.connect(_on_skill_strike_landed)
	add_child(_skills)
	move_child(_skills, _effects.get_index())
	_skill_bar.bind_skills(_skills.slots)
	_skill_bar.skill_pressed.connect(_on_skill_pressed)
	# Shop items (story-029): fire line and mines under the effects; the HUD item bar uses them.
	_item_effects.name = &"ItemEffects"
	_item_effects.setup(CONFIG, _run_stats, _enemies, _enemy_shots, _wall, _cannon, _effects, _shake, _sfx)
	add_child(_item_effects)
	move_child(_item_effects, _effects.get_index())
	_hud.set_items(CONFIG.shop_items, _meta.item_counts())
	_hud.item_pressed.connect(_on_item_pressed)
	_score = Score.new(CONFIG, _save_data.best_score)
	_hud.bind_score(_score)
	_hud.bind_gold(_score)
	_hud.set_muted(_save_data.muted)
	_hud.mute_toggled.connect(_on_mute_toggled)
	_hud.pause_requested.connect(_on_pause_requested)
	_pause_menu.name = &"PauseMenu"
	add_child(_pause_menu)
	_pause_menu.resume_requested.connect(_on_pause_resume)
	_pause_menu.quit_requested.connect(_on_pause_quit)
	_guide.name = &"Guide"
	add_child(_guide)
	_guide.finished.connect(_on_guide_finished)
	_sfx.setup(CONFIG, _save_data.muted)
	_music.name = &"Music"
	add_child(_music)
	_music.setup(CONFIG, _save_data.muted)
	_shake.setup(CONFIG)
	_hud.bind_wall(_wall)
	_hud.bind_passives(_run_stats)
	_hud.hero_pressed.connect(_on_hero_button_pressed)
	_wall.wall_destroyed.connect(_on_wall_destroyed)
	game_ended.connect(_game_over_screen.show_result)
	_game_over_screen.input_delay = CONFIG.game_over_restart_delay
	_game_over_screen.retry_pressed.connect(_on_retry_pressed)
	_game_over_screen.armory_pressed.connect(_on_armory_pressed)
	_upgrade_picker.upgrade_chosen.connect(_on_upgrade_chosen)
	_run_stats.rebuild(_tech_tree)
	_tech_screen.name = &"TechScreen"
	add_child(_tech_screen)
	_tech_screen.setup(CONFIG, _tech_tree)
	_tech_screen.buy_requested.connect(_on_tech_buy_requested)
	_tech_screen.closed.connect(_on_tech_closed)
	_tech_screen.exchange_requested.connect(_on_tp_exchange_requested)
	_wall.setup(CONFIG, _run_stats)
	_wall.struck.connect(_on_wall_struck)
	_cannon.setup(CONFIG, _run_stats, _main_weapon)
	_cannon.projectiles = _projectiles
	_card_context.main_weapon = _main_weapon
	_cannon.shot_fired.connect(_on_cannon_shot_fired)
	_cannon.shell_fired.connect(_on_cannon_shell_fired)
	_cannon.lance_fired.connect(_on_cannon_lance_fired)
	_cannon.overheated.connect(_sfx.play.bind(Sfx.OVERHEAT))
	_cannon.charge_full.connect(_sfx.play.bind(Sfx.CHARGE_FULL))
	_hud.bind_waves(_wave_spawner, CONFIG)
	_service_screen.name = &"ServiceScreen"
	add_child(_service_screen)
	_service_screen.setup(CONFIG, _tech_tree, _loadout, _available_sub_weapons())
	_service_screen.sub_weapon_requested.connect(_on_service_sub_weapon_requested)
	_wall.slot_positions = SubWeaponLoadout.slot_positions(_loadout.slots.size(), CONFIG)
	_service_screen.exchange_requested.connect(_on_tp_exchange_requested)
	_service_screen.continue_requested.connect(_on_service_closed)
	_service_screen.tree_requested.connect(_on_service_tree_requested)
	_service_screen.tree_reset_requested.connect(_on_service_tree_reset_requested)
	_service_screen.setup_heroes(_roster)
	_service_screen.hero_deploy_requested.connect(_on_service_hero_deploy_requested)
	_service_screen.hero_level_requested.connect(_on_service_hero_level_requested)
	_service_screen.hero_skill_requested.connect(_on_service_hero_skill_requested)
	_service_screen.setup_shop(_meta)
	_service_screen.hero_hire_requested.connect(_on_service_hero_hire_requested)
	_service_screen.item_buy_requested.connect(_on_service_item_buy_requested)
	_living_terrain.name = &"LivingTerrain"
	_living_terrain.setup(CONFIG, hash([run_seed, &"living_terrain"]), _enemies)
	_living_terrain.feature_expired.connect(_on_terrain_expired)
	add_child(_living_terrain)
	_wave_spawner.wave_started.connect(_on_wave_started)
	_wave_spawner.wave_cleared.connect(_on_wave_cleared)
	_wave_spawner.enemy_spawned.connect(_on_enemy_spawned)
	_wave_spawner.setup(CONFIG, _rng, _enemies)
	_begin_stage(StageSequence.stage_for_wave(start_wave, CONFIG))
	_wave_spawner.start(start_wave)
	if not _save_data.guide_seen:
		# First run: the guide holds the game until it is finished or skipped.
		_guide.open()
		get_tree().paused = true


func _exit_tree() -> void:
	# Leaving mid-pause (quit, retry) must never leave the next screen paused.
	get_tree().paused = false


## Run seed of this run (debug and capture output).
func get_run_seed() -> int:
	return _stages.run_seed


## This run's constellation tree (debug and capture output).
func get_tech_tree() -> Constellation:
	return _tech_tree


## This run's derived cannon stats (debug and capture output).
func get_run_stats() -> RunStats:
	return _run_stats


## Card state of this run: card levels and the sub-weapon loadout (read-only use).
func get_card_context() -> CardContext:
	return _card_context


## Stage sequence of this run: current stage number, theme and map (read-only use).
func get_stages() -> StageSequence:
	return _stages


## Makes [param stage] current: new themed map for the spawner and the field
## drawing, and the stage banner.
func _begin_stage(stage: int) -> void:
	_stages.begin_stage(stage)
	_wave_spawner.set_stage(_stages.layout, _stages.theme, _stages.terrain)
	_terrain_view.show_field(_stages.terrain, _stages.theme)
	_living_terrain.set_stage(_stages.terrain, _stages.theme)
	_music.play_theme(_stages.theme.id if _stages.theme != null else &"")
	for ball: Node in _lodged_balls.get_children():
		ball.queue_free()
	_roster.auto_deploy(stage)
	_sync_heroes(true)
	var theme_name: String = _stages.theme.display_name if _stages.theme != null else ""
	_hud.show_stage(stage, theme_name, CONFIG.stage_banner_time, CONFIG.stage_banner_fade_time)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _is_game_over:
		# Firing is ignored; the game-over RETRY / ARMORY buttons take the taps.
		return
	if _is_picking:
		# The cards are Buttons and take their own taps; the cannon ignores input.
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed \
			and _skill_bar.covers((event as InputEventScreenTouch).position):
		# A skill button tap (or its emulated twin): the SkillBar handles it, never an aim.
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed 			and _hud.covers_hero_buttons((event as InputEventScreenTouch).position):
		# A hero button tap (or its emulated twin): the HUD handles it, never an aim.
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed \
			and _hud.covers_item_buttons((event as InputEventScreenTouch).position):
		# An item button tap (or its emulated twin): the HUD handles it, never an aim.
		return
	if _armed_hero != null:
		# An armed hero skill waits for its tap; the cannon does not aim meanwhile.
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			_on_hero_target_tapped((event as InputEventScreenTouch).position)
		return
	if _targeting_slot != NO_SLOT:
		# A targeted skill waits for its tap: the tap casts it (or cancels it outside the field).
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			_on_target_tapped((event as InputEventScreenTouch).position)
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			# A fresh press is authoritative: a stale touch (lost release) is dropped.
			if _touch_index != NO_TOUCH:
				_cannon.cancel_aim()
			_touch_index = touch.index
			_touch_start = touch.position
			_tap_boulder = _glowing_boulder_at(touch.position)
		elif touch.index == _touch_index:
			_touch_index = NO_TOUCH
			var boulder: Terrain = _tap_boulder
			_tap_boulder = null
			if touch.canceled:
				_cannon.cancel_aim()
			elif boulder != null and not boulder.removed \
					and touch.position.distance_to(_touch_start) <= CONFIG.lodge_tap_max_drag:
				# A tap on a glowing boulder releases its balls; it never fires the cannon.
				_cannon.cancel_aim()
				_release_lodged(boulder)
			else:
				_cannon.release()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _touch_index:
			_cannon.aim(_touch_start - drag.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_touch_index = NO_TOUCH
		if _cannon != null:
			_cannon.cancel_aim()


func _process(delta: float) -> void:
	if _is_game_over:
		return
	_clock += delta
	_resonance_left = maxf(_resonance_left - delta, 0.0)
	_update_enemy_ground()
	_tick_rods(delta)
	_resolve_terrain_hits()
	_resolve_fire_patches()
	_update_beam(delta)
	_resolve_hits()
	_resolve_bolt_hits()
	_resolve_status_deaths()
	_resolve_wall_contacts()


## Swept ball-vs-enemy test. A ball damages each enemy at most once; a shield
## that faces the ball deflects it; a killed enemy may split into smaller ones.
func _resolve_hits() -> void:
	for ball_node: Node in _projectiles.get_children():
		var ball: Cannonball = ball_node
		if ball.is_queued_for_deletion() or ball.lobbed:
			continue
		for enemy_node: Node in _enemies.get_children():
			var enemy: Enemy = enemy_node
			if enemy.is_queued_for_deletion() or enemy.is_dead() or ball.has_hit(enemy) \
					or enemy.is_phased():
				continue
			# Swept test: closest point of the ball's last move segment to the enemy.
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
				enemy.position, ball.previous_position, ball.position)
			if closest.distance_to(enemy.position) > ball.radius + enemy.radius:
				continue
			ball.mark_hit(enemy)
			if enemy.blocks_ball(ball.get_velocity()) and not _item_effects.is_barrage_active():
				ball.deflect_from(enemy.position, ball.radius + enemy.radius)
				_sfx.play(Sfx.BOUNCE)
				continue
			_hit_enemy(ball, enemy)
			if not ball.spend_pierce():
				break


## One ball hit on [param enemy] (already marked hit, not shield-blocked): damage
## with the tech multipliers (Siege, Shatter) and Breaker, the SHOCK water chain,
## then the tech riders (statuses, knockback, splash, chain arcs) and the kill.
func _hit_enemy(ball: Cannonball, enemy: Enemy, quiet: bool = false) -> void:
	var stats: RunStats = ball.stats
	# Marked here too so arcs and splash never pick the struck enemy itself.
	ball.mark_hit(enemy)
	var amount: float = ball.damage
	var element: Element.Type = ball.element
	if stats.fusion and not ball.ignited:
		element = _fusion_element(stats, enemy, element)
	if enemy.health > enemy.max_health * stats.siege_threshold:
		amount *= stats.siege_multiplier
	if enemy.status.has(StatusEffects.Kind.SLOW) or enemy.status.has(StatusEffects.Kind.FREEZE):
		amount *= stats.shatter_multiplier
	if stats.ember_bonus > 0.0 and enemy.status.has(StatusEffects.Kind.BURN):
		amount *= 1.0 + stats.ember_bonus
	if stats.mark_multiplier > 1.0 and enemy.get_meta(&"mark_until", -1.0) > _clock:
		amount *= stats.mark_multiplier
	if stats.held_bonus > 0.0 and enemy.is_held():
		amount *= 1.0 + stats.held_bonus
	if stats.hero_mark_multiplier > 1.0 and enemy.get_meta(&"hero_mark_until", -1.0) > _clock:
		amount *= stats.hero_mark_multiplier
	if _resonance_left > 0.0 and _main_weapon != null and _main_weapon.is_beam():
		amount *= CONFIG.resonance_damage_factor
	var ignore_resist: bool = stats.ignore_physical_resist and element == Element.Type.PHYSICAL
	var critical: bool = _roll_critical()
	if critical:
		amount *= CONFIG.crit_multiplier
	enemy.apply_damage(amount, element, ignore_resist, critical)
	_note_main_target(enemy)
	if element == Element.Type.SHOCK:
		chain_shock(enemy, ball.damage, ball)
	if not enemy.is_dead():
		_apply_hit_statuses(stats, enemy)
		enemy.knock_back(stats.knockback)
		if ball.ignited:
			enemy.apply_status(StatusEffects.Kind.BURN, stats.flame_pass_burn, stats.flame_pass_duration)
		if ball.charged_shot and stats.lightning_rod_duration > 0.0:
			_rods[enemy] = Vector2(stats.lightning_rod_duration, 0.0)
	if stats.splash_radius > 0.0:
		_splash(enemy, ball, ball.damage * stats.splash_ratio, stats.splash_radius)
	if stats.chain_count > 0:
		arc_shock(enemy.position, stats.chain_count, stats.chain_reach,
			ball.damage * stats.chain_ratio, ball, true)
	if enemy.is_dead():
		_kill_enemy(enemy, ball)
	elif not quiet:
		_sfx.play(Sfx.HIT)
		_shake.add_shake(CONFIG.shake_hit_strength, CONFIG.shake_hit_duration)


## Tech statuses of one hit on [param enemy]: burn (Searing), slow (Frostbite),
## freeze (Freeze) and stun (Overcharge) chance rolls.
func _apply_hit_statuses(stats: RunStats, enemy: Enemy) -> void:
	if stats.burn_duration > 0.0:
		enemy.apply_status(StatusEffects.Kind.BURN, stats.burn_potency, stats.burn_duration)
	if stats.slow_duration > 0.0:
		enemy.apply_status(StatusEffects.Kind.SLOW, stats.slow_potency, stats.slow_duration)
	if stats.freeze_chance > 0.0 and _proc_rng.randf() < stats.freeze_chance:
		enemy.apply_status(StatusEffects.Kind.FREEZE, stats.freeze_chance, stats.freeze_duration)
	if stats.stun_chance > 0.0 and _proc_rng.randf() < stats.stun_chance:
		enemy.apply_status(StatusEffects.Kind.STUN, stats.stun_chance, stats.stun_duration)


## Blast: [param amount] FIRE damage (after matchups) to every other living,
## unphased enemy whose edge is within [param reach] px of [param target], with
## a small explosion. Kills count for [param ball]. Returns how many it hit.
func _splash(target: Enemy, ball: Cannonball, amount: float, reach: float) -> int:
	_spawn_explosion(target.position, CONFIG.tech_splash_vfx_scale)
	var hits: int = 0
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy == target or enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased() \
				or enemy.position.distance_to(target.position) > reach + enemy.radius:
			continue
		enemy.apply_damage(amount, Element.Type.FIRE)
		hits += 1
		if enemy.is_dead():
			_kill_enemy(enemy, ball)
	return hits


## SHOCK arcs from [param origin] to the [param count] nearest living, unphased
## enemies within [param reach] px of their edge (each takes [param amount] SHOCK
## damage after matchups, with a visible arc). [param source_ball] (may be null)
## gets the kills and its already-hit enemies are skipped; with [param mark_targets]
## the arced enemies count as hit by it. [param skip] (may be null) is never arced to.
## Used by Chain (from the struck enemy, which the ball already marked), Storm (from
## a bounce) and the tesla coil (from its target, skipped). Returns how many it reached.
func arc_shock(origin: Vector2, count: int, reach: float, amount: float,
		source_ball: Cannonball, mark_targets: bool, skip: Enemy = null) -> int:
	var candidates: Array[Enemy] = []
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy == skip or enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased() \
				or enemy.position.distance_to(origin) > reach + enemy.radius:
			continue
		if source_ball != null and source_ball.has_hit(enemy):
			continue
		candidates.append(enemy)
	candidates.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.position.distance_squared_to(origin) < b.position.distance_squared_to(origin))
	var reached: int = mini(count, candidates.size())
	for i: int in reached:
		var enemy: Enemy = candidates[i]
		if source_ball != null and mark_targets:
			source_ball.mark_hit(enemy)
		var arc := ArcEffect.new()
		arc.setup(CONFIG, origin, enemy.position, _fx_rng)
		_effects.add_child(arc)
		enemy.apply_damage(amount, Element.Type.SHOCK)
		if enemy.is_dead():
			_kill_enemy(enemy, source_ball)
	return reached


## Storm: a bounce of [param ball] arcs to the nearest enemy within the chain reach.
func _on_ball_bounced(ball: Cannonball) -> void:
	var stats: RunStats = ball.stats
	if stats.bounce_arc and not ball.is_queued_for_deletion():
		arc_shock(ball.position, 1, stats.chain_reach, ball.damage * stats.chain_ratio, ball, false)


## Inferno patches burn every monster touching them (the burn lingers
## fire_patch_burn_linger s after it leaves).
func _resolve_fire_patches() -> void:
	for patch_node: Node in _fire_patches.get_children():
		var patch: FirePatch = patch_node
		if patch.is_queued_for_deletion():
			continue
		for enemy_node: Node in _enemies.get_children():
			var enemy: Enemy = enemy_node
			if not enemy.is_queued_for_deletion() and patch.covers(enemy.position, enemy.radius):
				enemy.apply_status(StatusEffects.Kind.BURN, patch.burn_potency, CONFIG.fire_patch_burn_linger)


## Tells every enemy which terrain patch (water, ice, lava...) it stands in.
func _update_enemy_ground() -> void:
	var field: TerrainField = _stages.terrain
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		enemy.set_ground(field.area_at(enemy.position) if field != null else null)


## Swept ball-vs-terrain test for the solid features (patches never touch balls):
## boulders reflect the ball (a counted bounce); trees and cactuses take its base
## damage and stop it unless that hit breaks them; barrels explode and the ball
## flies on; crystals give it their element for the rest of its flight. Every
## feature but a boulder affects a ball once.
func _resolve_terrain_hits() -> void:
	var field: TerrainField = _stages.terrain
	if field == null:
		return
	for ball_node: Node in _projectiles.get_children():
		var ball: Cannonball = ball_node
		if ball.lobbed:
			continue
		for feature: Terrain in field.features.duplicate():
			if ball.is_queued_for_deletion():
				break
			if feature.removed or not feature.data.is_solid() \
					or (feature.data.kind != TerrainData.Kind.BOULDER and ball.has_hit(feature)):
				continue
			var reach: float = ball.radius + feature.data.radius
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
				feature.position, ball.previous_position, ball.position)
			if closest.distance_to(feature.position) > reach:
				continue
			match feature.data.kind:
				TerrainData.Kind.BOULDER:
					# Only inbound contacts count (a ball leaving the surface still touches it).
					if ball.get_velocity().dot(ball.previous_position - feature.position) >= 0.0:
						continue
					feature.flash_left = CONFIG.hit_flash_time
					if ball.note_boulder_contact(feature) \
							or (CONFIG.lodge_on_last_bounce and ball.is_last_bounce()):
						_lodge_ball(ball, feature)
						break
					ball.bounce_off(feature.position, reach)
				TerrainData.Kind.TREE:
					ball.mark_hit(feature)
					_damage_terrain(feature, ball.damage)
					if not feature.removed:
						_sfx.play(Sfx.BOUNCE)
						ball.queue_free()
				TerrainData.Kind.BARREL:
					ball.mark_hit(feature)
					_explode_barrel(feature, ball)
				TerrainData.Kind.CRYSTAL:
					ball.mark_hit(feature)
					ball.set_element(feature.data.element)


## Removes [param amount] health from a destructible [param feature] (flash and a
## damage number); at 0 it breaks into a pixel debris burst and leaves the map.
func _damage_terrain(feature: Terrain, amount: float) -> void:
	feature.flash_left = CONFIG.hit_flash_time
	if feature.data.max_health <= 0.0:
		return
	var number := DamageNumber.new()
	number.setup(CONFIG, Damage.Result.new(amount, Damage.Kind.NEUTRAL))
	number.position = feature.position - Vector2(0.0, feature.data.radius + CONFIG.damage_number_offset_y)
	_effects.add_child(number)
	if not feature.take_damage(amount):
		_shake.add_shake(CONFIG.shake_hit_strength, CONFIG.shake_hit_duration)
		return
	_stages.terrain.remove(feature)
	var debris: HitEffect = HIT_EFFECT_SCENE.instantiate()
	debris.setup(CONFIG, feature.data.debris_colors, _fx_rng)
	debris.position = feature.position
	_effects.add_child(debris)
	_sfx.play(Sfx.HIT)
	_shake.add_shake(CONFIG.shake_hit_strength, CONFIG.shake_hit_duration)


## Blows up [param barrel]: it leaves the map, plays the explosion effect and shake,
## deals its element damage (after matchups) to every enemy whose edge is within
## effect_radius, damages destructible features and sets off other barrels in reach.
## Kills count for [param killer] (the ball that hit the first barrel; may be null).
func _explode_barrel(barrel: Terrain, killer: Cannonball) -> void:
	var field: TerrainField = _stages.terrain
	field.remove(barrel)
	_spawn_explosion(barrel.position, CONFIG.explosion_vfx_scale)
	var reach: float = barrel.data.effect_radius
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion() or enemy.is_dead() \
				or enemy.position.distance_to(barrel.position) > reach + enemy.radius:
			continue
		enemy.apply_damage(barrel.data.damage, barrel.data.element)
		if enemy.is_dead():
			_kill_enemy(enemy, killer)
	for other: Terrain in field.features.duplicate():
		if other.removed or other.position.distance_to(barrel.position) > reach + other.data.radius:
			continue
		if other.data.kind == TerrainData.Kind.BARREL:
			_explode_barrel(other, killer)
		elif other.data.max_health > 0.0:
			_damage_terrain(other, barrel.data.damage)


## Plays the pixelfx explosion (scaled by [param vfx_scale]; the pivot offset
## scales with it) at [param at] with the explosion shake and sound (barrels and
## the Blast splash).
func _spawn_explosion(at: Vector2, vfx_scale: float) -> void:
	if CONFIG.explosion_vfx != null:
		var blast := PixelfxEffect.new()
		blast.position = at + CONFIG.explosion_vfx_offset * vfx_scale / CONFIG.explosion_vfx_scale
		_effects.add_child(blast)
		blast.setup(CONFIG.explosion_vfx, vfx_scale)
		blast.frame = mini(CONFIG.explosion_vfx_start_frame,
			CONFIG.explosion_vfx.get_frame_count(&"default") - 1)
	_spawn_shockwave(at, CONFIG.shockwave_explosion_radius * vfx_scale / maxf(CONFIG.explosion_vfx_scale, 0.01),
		Color8(255, 170, 70))
	_shake.add_shake(CONFIG.shake_explosion_strength, CONFIG.shake_explosion_duration)
	_sfx.play(Sfx.DEATH)


## SHOCK rider over water, called by every SHOCK damage source after it hit
## [param target] for [param base] damage: when the target stands in a shock-chain
## patch, every other living, unphased enemy in that patch (or within the patch's
## shock_chain_margin x the theme's shock_chain_range_multiplier of it) takes
## base x shock_chain_damage_ratio SHOCK damage. [param source_ball] (may be null)
## marks them hit, skips enemies it already hit and gets the kills. Returns how
## many enemies the chain reached.
func chain_shock(target: Enemy, base: float, source_ball: Cannonball) -> int:
	var water: Terrain = target.ground
	if water == null or not water.data.shock_chain:
		return 0
	var range_multiplier: float = _stages.theme.shock_chain_range_multiplier if _stages.theme != null else 1.0
	var reach: float = water.data.shock_chain_margin * range_multiplier
	var chained: int = 0
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy == target or enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased():
			continue
		if water.area_distance(enemy.position) > reach:
			continue
		if source_ball != null:
			if source_ball.has_hit(enemy):
				continue
			source_ball.mark_hit(enemy)
		enemy.apply_damage(base * water.data.shock_chain_damage_ratio, Element.Type.SHOCK)
		chained += 1
		if enemy.is_dead():
			_kill_enemy(enemy, source_ball)
	return chained


## Enemies killed by something other than a ball this frame (burn ticks) die here.
func _resolve_status_deaths() -> void:
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if not enemy.is_queued_for_deletion() and enemy.is_dead():
			_kill_enemy(enemy, null)


## Removes [param enemy]; if its type splits, spawns the pieces. The pieces count
## as already hit by [param killer] so the ball that split it cannot kill them too.
## Scores the kill (multi-kill bonus from the killer's kill count) and plays the
## puff, shake, sound and, from the second kill of one ball, the "xN" label.
## [param killer] is null for status kills (burn): a single kill, no ball to mark.
func _kill_enemy(enemy: Enemy, killer: Cannonball) -> void:
	var kills: int = 1
	_wave_spawner.count_kill()
	if killer != null:
		killer.kill_count += 1
		kills = killer.kill_count
	_score.add_kill(enemy.data, kills)
	_score.add_gold(enemy.data, _run_stats.gold_multiplier * _meta.gold_multiplier())
	if enemy.data.gold > 0:
		_hud.fly_coin(enemy.get_global_transform_with_canvas().origin, CONFIG.coin_fly_time)
	var puff: HitEffect = HIT_EFFECT_SCENE.instantiate()
	puff.setup(CONFIG, enemy.data.puff_colors, _fx_rng)
	puff.position = enemy.position
	_effects.add_child(puff)
	# Kill effect in the killing blow's element (plain poof when it has none); skipped
	# above vfx_kill_max_live so a crowded screen stays smooth (story-026-feel-fx-music).
	var kill_vfx: SpriteFrames = _element_vfx(CONFIG.element_kill_vfx, enemy.last_hit_element)
	if kill_vfx == null:
		kill_vfx = CONFIG.death_vfx
	if _live_vfx < CONFIG.vfx_kill_max_live:
		_play_counted_vfx(kill_vfx, CONFIG.death_vfx_scale, enemy.position + CONFIG.death_vfx_offset)
	_sfx.play(Sfx.DEATH)
	if _run_stats.fire_patch_duration > 0.0:
		var patch := FirePatch.new()
		patch.setup(CONFIG, _run_stats.fire_patch_radius, _run_stats.fire_patch_duration,
			_run_stats.fire_patch_burn)
		patch.position = enemy.position
		_fire_patches.add_child(patch)
	if kills >= 2:
		_shake.add_shake(CONFIG.shake_hit_strength + CONFIG.shake_multi_kill_strength * (kills - 1),
			CONFIG.shake_multi_kill_duration)
		var combo: ComboLabel = COMBO_LABEL_SCENE.instantiate()
		combo.setup(CONFIG, kills)
		combo.position = enemy.position
		_effects.add_child(combo)
	else:
		_shake.add_shake(CONFIG.shake_hit_strength, CONFIG.shake_hit_duration)
	var split: EnemyData = enemy.data.split_into
	if split != null:
		for i: int in enemy.data.split_count:
			# Pieces appear side by side around the parent and roam on from there.
			var offset: float = (i - (enemy.data.split_count - 1) * 0.5) * enemy.data.split_spacing
			var piece: Enemy = _wave_spawner.spawn_enemy(split, enemy.position + Vector2(offset, 0.0))
			if killer != null:
				killer.mark_hit(piece)
	_rods.erase(enemy)
	if _run_stats.permafrost_ratio > 0.0 and (enemy.status.has(StatusEffects.Kind.SLOW)
			or enemy.status.has(StatusEffects.Kind.FREEZE)):
		_permafrost_burst(enemy)
	enemy.queue_free()


## Enemies whose bottom reaches the wall line are removed and damage the wall.
## Stops as soon as the wall falls so later enemies in the same frame do nothing.
func _resolve_wall_contacts() -> void:
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion():
			continue
		if enemy.position.y + enemy.radius >= CONFIG.wall_line_y:
			enemy.queue_free()
			if enemy.data.freeze_cannon_time > 0.0:
				_cannon.freeze(enemy.data.freeze_cannon_time)
			_shake.add_shake(CONFIG.shake_wall_strength, CONFIG.shake_wall_duration)
			_wall.take_damage(enemy.damage)
			if _is_game_over:
				return
			_sfx.play(Sfx.BOUNCE if _wall.is_shielded() else Sfx.WALL_DAMAGED)


func _on_wall_destroyed() -> void:
	_end_run()


## Ends the run (wall fallen or 그만하기): freezes the field, banks the gold, best score
## and best stage in the save and shows the result screen.
func _end_run() -> void:
	if _is_game_over:
		return
	_is_game_over = true
	_set_field_frozen(true)
	_hud.set_pause_visible(false)
	var is_new_best: bool = _score.finish_run()
	_meta.add_gold(_score.gold)
	_store_hero_energy()
	_meta.store_to(_save_data)
	_save_data.best_score = _score.best_score
	_save_data.best_stage = maxi(_save_data.best_stage, _stages.stage)
	_save_data.save_to_disk()
	_music.stop()
	_sfx.play(Sfx.GAME_OVER)
	_show_build()
	game_ended.emit(_stages.stage, waves_survived, _score.kills, _score.score, _score.best_score,
		_save_data.best_stage, is_new_best, _score.gold)


## Hands this run's constellation and build code to the result screen.
func _show_build() -> void:
	var owned: Dictionary[StringName, int] = _tech_tree.ranks()
	var keystones := PackedStringArray()
	for node: ConstellationNodeData in _tech_tree.keystones():
		keystones.append(node.display_name)
	var main_name: String = _main_weapon.display_name if _main_weapon != null else ""
	_game_over_screen.show_build(_tech_tree.get_nodes(), owned, main_name, keystones,
		_tech_tree.build_code(maxi(CONFIG.main_weapons.find(_main_weapon), 0)))


## The HUD's pause button: pauses the whole tree and shows the pause menu (not
## during game over, the guide or a between-wave screen).
func _on_pause_requested() -> void:
	if _is_game_over or _is_picking or _guide.is_open() or _pause_menu.is_open():
		return
	_touch_index = NO_TOUCH
	_cannon.cancel_aim()
	_set_targeting(NO_SLOT)
	_arm_hero(null)
	get_tree().paused = true
	_pause_menu.open()


func _on_pause_resume() -> void:
	get_tree().paused = false


## 그만하기: ends the run and shows the result (gold is banked as on a game over).
func _on_pause_quit() -> void:
	get_tree().paused = false
	_end_run()


## The first-run guide was finished or skipped: remember it and start playing.
func _on_guide_finished() -> void:
	_save_data.guide_seen = true
	_save_data.save_to_disk()
	get_tree().paused = false


## RETRY: the App starts a fresh run; on its own, Main reloads its scene.
func _on_retry_pressed() -> void:
	if retry_requested.get_connections().is_empty():
		get_tree().reload_current_scene()
	else:
		retry_requested.emit()


## ARMORY: the App swaps to the armory; on its own, Main opens the entry scene.
func _on_armory_pressed() -> void:
	if armory_requested.get_connections().is_empty():
		get_tree().change_scene_to_file(APP_SCENE_PATH)
	else:
		armory_requested.emit()


## Freezes (or thaws) cannon, enemies, cannonballs, turrets, bolts and spawner in
## place for an overlay, dropping any aim in progress. Skill cooldowns and falling
## strikes pause with it; a skill waiting for its target tap is cancelled.
func _set_field_frozen(frozen: bool) -> void:
	_touch_index = NO_TOUCH
	_cannon.cancel_aim()
	_set_targeting(NO_SLOT)
	_arm_hero(null)
	_skill_bar.set_frozen(frozen)
	var mode: Node.ProcessMode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	for node: Node in [_cannon, _enemies, _projectiles, _enemy_shots, _wave_spawner, _fire_patches,
			_turrets, _sub_bolts, _wall, _skills, _living_terrain, _heroes, _item_effects]:
		node.process_mode = mode


## The skill bar's [param slot] button was tapped: a ready skill casts at once, or a
## targeted one waits for its field tap. Tapping the waiting skill's button again
## cancels it (no cooldown spent); tapping the other button cancels it first.
func _on_skill_pressed(slot: int) -> void:
	if _is_game_over or _is_picking or slot < 0 or slot >= _skills.slots.size():
		return
	_arm_hero(null)
	if _targeting_slot != NO_SLOT:
		var waiting: int = _targeting_slot
		_set_targeting(NO_SLOT)
		if waiting == slot:
			return
	var skill: ActiveSkill = _skills.slots[slot]
	if not skill.is_ready():
		return
	if skill.data.targeted:
		_touch_index = NO_TOUCH
		_cannon.cancel_aim()
		_set_targeting(slot)
		return
	_cast_skill(skill, Vector2.ZERO)


## The field tap of a waiting targeted skill: inside the field (above the wall, between
## the side walls) it casts there, anywhere else it cancels without a cooldown.
func _on_target_tapped(at: Vector2) -> void:
	var slot: int = _targeting_slot
	_set_targeting(NO_SLOT)
	var inside: bool = at.y < CONFIG.wall_line_y and at.x > CONFIG.side_wall_width \
			and at.x < CONFIG.field_size.x - CONFIG.side_wall_width
	if inside:
		_cast_skill(_skills.slots[slot], at)


func _set_targeting(slot: int) -> void:
	_targeting_slot = slot
	_skill_bar.set_targeting(slot)


## Casts [param skill] (at [param at] for a targeted one) and starts its cooldown,
## shortened by the COOLDOWN passive (RunStats.active_cooldown_scale).
func _cast_skill(skill: ActiveSkill, at: Vector2) -> void:
	var data: ActiveSkillData = skill.data
	skill.trigger(_run_stats.active_cooldown_scale)
	var amount: float = _run_stats.ball_damage * data.power
	match data.effect:
		ActiveSkillData.Effect.METEOR:
			_play_skill_vfx(data, at)
			_skills.queue_strike(data, at)
			_sfx.play(Sfx.FIRE)
		ActiveSkillData.Effect.BULWARK:
			_wall.shield(data.duration)
			_sfx.play(Sfx.SHIELD)
		ActiveSkillData.Effect.BLIZZARD:
			_play_skill_vfx(data, Vector2(CONFIG.field_size.x * 0.5, CONFIG.wall_line_y * 0.5))
			for enemy: Enemy in _skill_targets():
				if amount > 0.0:
					enemy.apply_damage(amount, data.element)
				enemy.apply_status(StatusEffects.Kind.SLOW, data.potency, data.duration)
				if enemy.is_dead():
					_kill_enemy(enemy, null)
			_sfx.play(Sfx.ICE)
		ActiveSkillData.Effect.THUNDER:
			for enemy: Enemy in ActiveSkill.strongest(_skill_targets(), data.target_count):
				if enemy.is_dead():
					continue
				_play_skill_vfx(data, enemy.position)
				enemy.apply_damage(amount, data.element)
				if data.element == Element.Type.SHOCK:
					chain_shock(enemy, amount, null)
				if enemy.is_dead():
					_kill_enemy(enemy, null)
			_shake.add_shake(CONFIG.shake_explosion_strength, CONFIG.shake_explosion_duration)
			_sfx.play(Sfx.LIGHTNING)


## The HUD item bar's [param item] was tapped: uses one at once (not while paused, on a
## between-wave screen or after the game ended), saves the lowered stock and redraws the bar.
func _on_item_pressed(item: ItemData) -> void:
	if _is_game_over or _is_picking or get_tree().paused or _pause_menu.is_open() or _guide.is_open():
		return
	if not _meta.use_item(item):
		return
	_meta.store_to(_save_data)
	_save_data.save_to_disk()
	_item_effects.use(item)
	_hud.set_items(CONFIG.shop_items, _meta.item_counts())


## Living, unphased monsters a skill can reach (phased ghosts dodge skills as they dodge balls).
func _skill_targets() -> Array[Enemy]:
	var targets: Array[Enemy] = []
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if not enemy.is_queued_for_deletion() and not enemy.is_dead() and not enemy.is_phased():
			targets.append(enemy)
	return targets


## A METEOR blast lands at [param at]: power x cannon damage of its element to every
## monster whose edge is within its radius, with the explosion shake and sound.
func _on_skill_strike_landed(data: ActiveSkillData, at: Vector2) -> void:
	var amount: float = _run_stats.ball_damage * data.power
	for enemy: Enemy in _skill_targets():
		if enemy.position.distance_to(at) > data.radius + enemy.radius:
			continue
		enemy.apply_damage(amount, data.element)
		if enemy.is_dead():
			_kill_enemy(enemy, null)
	_shake.add_shake(CONFIG.shake_explosion_strength, CONFIG.shake_explosion_duration)
	_sfx.play(Sfx.DEATH)


## Plays [param data]'s pixelfx effect with its pivot at [param at] + vfx_offset.
func _play_skill_vfx(data: ActiveSkillData, at: Vector2) -> void:
	if data.vfx == null:
		return
	var effect := PixelfxEffect.new()
	effect.position = at + data.vfx_offset
	_effects.add_child(effect)
	effect.setup(data.vfx, data.vfx_scale)
	effect.frame = mini(data.vfx_start_frame, data.vfx.get_frame_count(&"default") - 1)


func _on_wave_cleared(wave_number: int) -> void:
	_living_terrain.set_active(false)
	waves_survived += 1
	if _is_game_over:
		return
	_sfx.play(Sfx.WAVE_CLEAR)
	# The boss is dead (its wave is clear): the stage ends after the card pick.
	_stage_ending = WavePlan.is_boss_wave(wave_number, CONFIG)
	_tech_tree.add_points(Constellation.wave_award(_stage_ending, CONFIG))
	_card_context.wall_damaged = _wall.health < _run_stats.wall_max_health
	var choices: Array[CardOffer] = UpgradePool.draw(
		CONFIG.upgrades, CONFIG.upgrade_choice_count, _rng, _card_context)
	if choices.is_empty():
		if _tech_tree.points > 0:
			_is_picking = true
			_set_field_frozen(true)
			_tech_screen.open(CONFIG.tech_input_delay)
			return
		if _stage_ending:
			_is_picking = true
			_set_field_frozen(true)
			_open_service_screen()
			return
		# No cards configured: the spawner's normal rest between waves.
		return
	_is_picking = true
	_set_field_frozen(true)
	_upgrade_picker.show_choices(wave_number, choices, CONFIG.upgrade_pick_delay)


## A wave began: living terrain starts appearing (story-022).
func _on_wave_started(wave_number: int) -> void:
	_living_terrain.set_active(true)
	if WavePlan.is_boss_wave(wave_number, CONFIG):
		_sfx.play(Sfx.BOSS)


## A living feature expired: the balls lodged in it drop out of play.
func _on_terrain_expired(feature: Terrain) -> void:
	for node: Node in _lodged_balls.get_children():
		var ball: Cannonball = node
		if ball.lodged_on == feature:
			ball.queue_free()
	feature.lodged_count = 0


## Lodges [param ball] in [param boulder] where it touches it, sunk lodge_sink of its
## radius into the surface, and moves it out of play (story-023).
func _lodge_ball(ball: Cannonball, boulder: Terrain) -> void:
	var normal: Vector2 = ball.previous_position - boulder.position
	if normal.is_zero_approx():
		normal = -ball.get_velocity()
	var at: Vector2 = boulder.position + normal.normalized() \
		* (boulder.data.radius + ball.radius * (1.0 - CONFIG.lodge_sink))
	ball.lodge(boulder, at)
	ball.reparent(_lodged_balls)
	boulder.lodged_count += 1
	_sfx.play(Sfx.BOUNCE)


## Glowing boulder (lodge_release_min or more lodged balls) within lodge_tap_margin
## of [param at], or null.
func _glowing_boulder_at(at: Vector2) -> Terrain:
	var field: TerrainField = _stages.terrain if _stages != null else null
	if field == null:
		return null
	for feature: Terrain in field.features:
		if feature.lodged_count >= CONFIG.lodge_release_min \
				and at.distance_to(feature.position) <= feature.data.radius + CONFIG.lodge_tap_margin:
			return feature
	return null


## Fires every ball lodged in [param boulder] straight outward at max_shot_speed with
## its own element; they fly again as fresh balls.
func _release_lodged(boulder: Terrain) -> void:
	for node: Node in _lodged_balls.get_children():
		var ball: Cannonball = node
		if ball.lodged_on != boulder:
			continue
		var out: Vector2 = (ball.position - boulder.position).normalized()
		ball.reparent(_projectiles)
		ball.release_from_lodge(out * CONFIG.max_shot_speed)
	boulder.lodged_count = 0
	boulder.flash_left = CONFIG.hit_flash_time
	_shake.add_shake(CONFIG.shake_hit_strength, CONFIG.shake_hit_duration)
	_sfx.play(Sfx.SHOT)


## Applies the picked card on top of the earlier ones (a stat card, or equipping /
## levelling a sub-weapon, taking or levelling a passive), then opens the TECH screen when there are tech points
## to spend, else starts the next wave.
func _on_upgrade_chosen(offer: CardOffer) -> void:
	_sfx.play(Sfx.CARD_PICK)
	var upgrade: UpgradeData = offer.upgrade
	match upgrade.category:
		UpgradeData.Category.SUB_WEAPON:
			_apply_sub_weapon_card(upgrade.sub_weapon)
		UpgradeData.Category.PASSIVE:
			_run_stats.level_up_passive(upgrade.passive)
		_:
			_run_stats.apply(upgrade)
			if upgrade.effect == UpgradeData.Effect.WALL_REPAIR \
					or upgrade.effect == UpgradeData.Effect.WALL_MAX:
				_wall.heal(roundi(upgrade.amount))
	_card_context.record_pick(upgrade)
	if _tech_tree.points > 0:
		_tech_screen.open(CONFIG.tech_input_delay)
		return
	_end_break()


## Equips [param weapon] into the first free slot (a new turret on its pedestal)
## or, when owned, raises it one level.
func _apply_sub_weapon_card(weapon: SubWeaponData) -> void:
	if weapon == null:
		return
	if _loadout.level_of(weapon) > 0:
		var new_level: int = _loadout.level_up(weapon)
		for turret_node: Node in _turrets.get_children():
			var owned: SubWeapon = turret_node
			if owned.data == weapon:
				owned.set_level(new_level)
		return
	var slot: int = _loadout.equip(weapon)
	if slot < 0:
		return
	var turret := SubWeapon.new()
	turret.name = StringName("Turret%d" % slot)
	turret.position = SubWeaponLoadout.slot_positions(_loadout.slots.size(), CONFIG)[slot]
	turret.setup(CONFIG, weapon, _enemies, _loadout.level_of(weapon))
	turret.rate_scale = _run_stats.sub_rate_scale
	turret.attacked.connect(_on_sub_weapon_attacked)
	_turrets.add_child(turret)


## Sub-weapons the service screen offers: those of the SUB_WEAPON cards that are
## unlocked in the armory, in card order.
func _available_sub_weapons() -> Array[SubWeaponData]:
	var weapons: Array[SubWeaponData] = []
	for card: UpgradeData in CONFIG.upgrades:
		if card != null and card.category == UpgradeData.Category.SUB_WEAPON and card.sub_weapon != null 				and not _card_context.locked_ids.has(card.sub_weapon.id) and not weapons.has(card.sub_weapon):
			weapons.append(card.sub_weapon)
	return weapons


## Puts every turret and the wall pedestals on the current slot layout.
func _layout_turrets() -> void:
	var positions: Array[Vector2] = SubWeaponLoadout.slot_positions(_loadout.slots.size(), CONFIG)
	_wall.slot_positions = positions
	for turret_node: Node in _turrets.get_children():
		var turret: SubWeapon = turret_node
		var slot: int = _loadout.slot_of(turret.data)
		if slot >= 0:
			turret.position = positions[slot]


## The service screen asked to buy the next step of [param weapon] with TP: equip
## it on a free slot (a new turret), raise its level, or add an endless rank.
func _on_service_sub_weapon_requested(weapon: SubWeaponData) -> void:
	if not _loadout.can_buy(weapon, _tech_tree.points):
		return
	_tech_tree.spend_points(_loadout.next_cost(weapon))
	if _loadout.level_of(weapon) <= 0:
		_apply_sub_weapon_card(weapon)
	else:
		_loadout.buy(weapon)
		for turret_node: Node in _turrets.get_children():
			var turret: SubWeapon = turret_node
			if turret.data == weapon:
				turret.set_level(_loadout.level_of(weapon))
	_sfx.play(Sfx.LEVEL_UP)
	_service_screen.refresh()


## A turret attacks [param target] along [param direction]: CONE burns everything in
## its cone (with flame particles), BOLT/PIERCE launch a bolt, ARC strikes the target
## at once and chains on (reusing arc_shock and the water chain).
func _on_sub_weapon_attacked(weapon: SubWeapon, target: Enemy, direction: Vector2) -> void:
	var data: SubWeaponData = weapon.data
	var level: int = weapon.level
	match data.attack:
		SubWeaponData.Attack.CONE:
			var reach: float = data.range_at(level)
			var flame := FlameEffect.new()
			flame.position = weapon.muzzle_position()
			flame.setup(CONFIG, direction, reach - data.muzzle_offset, data.cone_degrees, _fx_rng)
			_effects.add_child(flame)
			var half_cone: float = deg_to_rad(data.cone_degrees) * 0.5
			for enemy_node: Node in _enemies.get_children():
				var enemy: Enemy = enemy_node
				if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased():
					continue
				var offset: Vector2 = enemy.position - weapon.position
				var outside: bool = offset.length() - enemy.radius > reach
				if outside or absf(angle_difference(direction.angle(), offset.angle())) > half_cone:
					continue
				_sub_weapon_hit(data, level, enemy)
			if _run_stats.flame_pass:
				_ignite_shots(weapon.position, direction, reach, half_cone)
		SubWeaponData.Attack.BOLT, SubWeaponData.Attack.PIERCE:
			var bolt := SubBolt.new()
			bolt.setup(CONFIG, data, level, weapon.muzzle_position(), direction)
			bolt.pierce_left += _run_stats.sub_pierce_bonus
			_sub_bolts.add_child(bolt)
		SubWeaponData.Attack.ARC:
			var arc := ArcEffect.new()
			arc.setup(CONFIG, weapon.muzzle_position(), target.position, _fx_rng)
			_effects.add_child(arc)
			var origin: Vector2 = target.position
			_sub_weapon_hit(data, level, target)
			var chains: int = data.chains_at(level)
			if chains > 0:
				arc_shock(origin, chains, data.chain_reach, data.damage_at(level) * data.chain_ratio,
					null, false, target)


## Swept bolt-vs-monster test: a bolt hits each monster at most once; a shield
## facing it stops it; it disappears once its pierce is used up.
func _resolve_bolt_hits() -> void:
	for bolt_node: Node in _sub_bolts.get_children():
		var bolt: SubBolt = bolt_node
		if bolt.is_queued_for_deletion():
			continue
		for enemy_node: Node in _enemies.get_children():
			var enemy: Enemy = enemy_node
			if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased() or bolt.has_hit(enemy):
				continue
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
				enemy.position, bolt.previous_position, bolt.position)
			if closest.distance_to(enemy.position) > CONFIG.sub_bolt_radius + enemy.radius:
				continue
			bolt.mark_hit(enemy)
			if enemy.blocks_ball(bolt.get_velocity()):
				_sfx.play(Sfx.BOUNCE)
				bolt.queue_free()
				break
			_sub_weapon_hit(bolt.weapon, bolt.level, enemy)
			bolt.pierce_left -= 1
			if bolt.pierce_left <= 0:
				bolt.queue_free()
				break


## One sub-weapon hit of [param data] at [param level] on [param enemy]: damage of
## its element (matchups and stage modifiers via Enemy.apply_damage), the SHOCK
## water chain, its status rider, and the kill (a single kill: no ball to count).
func _sub_weapon_hit(data: SubWeaponData, level: int, enemy: Enemy) -> void:
	var amount: float = data.damage_at(level) * _loadout.damage_scale(data) * _run_stats.sub_damage_scale
	if _run_stats.frost_barrage_slow > 0.0 and data.id == &"frost_crossbow" \
			and enemy.status.has(StatusEffects.Kind.SLOW):
		amount *= CONFIG.frost_barrage_shatter
	if _run_stats.mark_duration > 0.0 and data.id == &"ballista":
		enemy.set_meta(&"mark_until", _clock + _run_stats.mark_duration)
	var critical: bool = _roll_critical()
	enemy.apply_damage(amount * CONFIG.crit_multiplier if critical else amount, data.element, false, critical)
	if data.element == Element.Type.SHOCK:
		chain_shock(enemy, amount, null)
	var potency: float = data.status_at(level)
	if potency > 0.0 and not enemy.is_dead():
		enemy.apply_status(data.status_kind, potency, data.status_duration)
	if _run_stats.sub_slow_potency > 0.0 and not enemy.is_dead():
		enemy.apply_status(StatusEffects.Kind.SLOW, _run_stats.sub_slow_potency, _run_stats.sub_slow_duration)
	if enemy.is_dead():
		_kill_enemy(enemy, null)


## CRITICAL passive roll for one cannon or sub-weapon hit (no roll, and no RNG
## draw, while no crit chance is owned).
func _roll_critical() -> bool:
	return _run_stats.crit_chance > 0.0 and _proc_rng.randf() < _run_stats.crit_chance


## The TECH screen asked to buy [param node]: buy it if the rules allow,
## re-derive the cannon stats from the tree and redraw the screen.
func _on_tech_buy_requested(node: ConstellationNodeData) -> void:
	if _tech_tree.buy(node):
		_sfx.play(Sfx.POWERUP if node.kind == ConstellationNodeData.Kind.KEYSTONE else Sfx.LEVEL_UP)
		_run_stats.rebuild(_tech_tree)
		_apply_tree_stats()
	_tech_screen.refresh()


## Pushes the constellation values that live outside RunStats onto the field: turret
## attack speed, Commander's extra slot, hero toughness and the wall's (new) max HP.
func _apply_tree_stats() -> void:
	while _granted_slots < _run_stats.extra_sub_slots and _loadout.add_slot():
		_granted_slots += 1
		_layout_turrets()
	for turret_node: Node in _turrets.get_children():
		var turret: SubWeapon = turret_node
		turret.rate_scale = _run_stats.sub_rate_scale
	for hero_node: Node in _heroes.get_children():
		var hero: Hero = hero_node
		_apply_tree_to_hero(hero)
	_wall.heal(0)


## The tree's hero values on [param hero]: toughness, regen, extra holds, skill cooldown cut.
func _apply_tree_to_hero(hero: Hero) -> void:
	hero.toughness = _run_stats.hero_toughness
	hero.regen = _run_stats.hero_regen
	hero.block_bonus = _run_stats.hero_block_bonus
	hero.skill_cooldown_cut = _run_stats.hero_skill_cdr


## The TECH screen asked to turn one TP into GameConfig.tp_gold_rate gold (run
## gold, banked with the rest when the run ends; story-018-endless-tech).
func _on_tp_exchange_requested() -> void:
	if _tech_tree.spend_points(1) > 0:
		_score.add_bonus_gold(CONFIG.tp_gold_rate)
		_service_screen.gold = _spendable_gold()
		_sfx.play(Sfx.BUY)
	_tech_screen.refresh()
	_service_screen.refresh()


## The TECH screen was closed (DONE or SKIP; unspent TP stays in the tree). Opened
## from the service screen it only hands back to that screen.
func _on_tech_closed() -> void:
	if _tree_from_service:
		_tree_from_service = false
		_service_screen.refresh()
		return
	_end_break()


## Skills tab: open the skill tree over the service screen (design/combat-v6-skill-trees.md §3).
func _on_service_tree_requested() -> void:
	_tree_from_service = true
	_tech_screen.open(0.15, true)


## Skills tab: pay GameConfig.tree_reset_cost gold and refund every TP spent in the tree.
func _on_service_tree_reset_requested() -> void:
	if _tech_tree.spent() <= 0 or not _pay_gold(CONFIG.tree_reset_cost):
		return
	_tech_tree.reset()
	_run_stats.rebuild(_tech_tree)
	_apply_tree_stats()
	_save_shop()


## Ends the between-wave break: after a boss wave the service screen opens first
## (story-019); otherwise thaws the field and starts the next wave.
func _end_break() -> void:
	if _stage_ending:
		_open_service_screen()
		return
	_is_picking = false
	_set_field_frozen(false)
	_advance_stage_if_ending()
	_wave_spawner.begin_next_wave()


## Opens the service screen for the stage just cleared (field stays frozen); the
## cleared stage first adds a wall slot (up to max_sub_slots; story-020).
func _open_service_screen() -> void:
	_heal_heroes_on_clear()
	if _loadout.add_slot():
		_layout_turrets()
	_service_screen.gold = _spendable_gold()
	_service_screen.open(_stages.stage, CONFIG.tech_input_delay)


## NEXT STAGE on the service screen: thaw, start the next stage and its first wave.
func _on_service_closed() -> void:
	_is_picking = false
	_set_field_frozen(false)
	_advance_stage_if_ending()
	_wave_spawner.begin_next_wave()


## Starts the next stage when the wave just cleared was a boss wave.
func _advance_stage_if_ending() -> void:
	if _stage_ending:
		_stage_ending = false
		_begin_stage(_stages.stage + 1)


## A ball leaves the cannon; a [param charged] ball is bigger and hits harder
## (design/combat-v4.md §6).
func _on_cannon_shot_fired(origin: Vector2, velocity: Vector2, charged: bool) -> void:
	var ball: Cannonball = CANNONBALL_SCENE.instantiate()
	ball.setup(CONFIG, _run_stats, velocity)
	ball.apply_weapon(_main_weapon, charged)
	ball.position = origin
	ball.bounced.connect(_sfx.play.bind(Sfx.BOUNCE))
	ball.bounced.connect(_on_ball_bounced.bind(ball))
	_projectiles.add_child(ball)
	if charged:
		_shake.add_shake(CONFIG.shake_hit_strength, CONFIG.shake_hit_duration)
		_sfx.play(Sfx.CHARGED_SHOT)
	else:
		_sfx.play(Sfx.SHOT)


## Mortar: a shell leaves for [param target]; it explodes when it lands.
func _on_cannon_shell_fired(origin: Vector2, target: Vector2, charged: bool) -> void:
	var shell: Cannonball = CANNONBALL_SCENE.instantiate()
	shell.setup(CONFIG, _run_stats, Vector2.ZERO)
	shell.apply_weapon(_main_weapon, charged)
	shell.position = origin
	shell.lob_to(target, _main_weapon.flight_time)
	shell.landed.connect(_on_shell_landed.bind(shell))
	_projectiles.add_child(shell)
	_sfx.play(Sfx.CHARGED_SHOT if charged else Sfx.SHOT)


## A mortar shell landed: every enemy within the blast (it grows with the ball radius
## upgrades) takes a full hit with the tech riders; shields do not help from above.
func _on_shell_landed(shell: Cannonball) -> void:
	var base_radius: float = CONFIG.ball_radius * _main_weapon.radius_scale
	var reach: float = _main_weapon.blast_radius * shell.radius / maxf(base_radius, 1.0)
	_spawn_explosion(shell.position, CONFIG.tech_splash_vfx_scale * reach / _main_weapon.blast_radius)
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased() \
				or enemy.position.distance_to(shell.position) > reach + enemy.radius:
			continue
		_hit_enemy(shell, enemy, true)
		if _run_stats.frost_barrage_slow > 0.0 and not enemy.is_dead():
			enemy.apply_status(StatusEffects.Kind.SLOW, _run_stats.frost_barrage_slow,
				_run_stats.frost_barrage_duration)
	if _run_stats.blast_heal > 0.0:
		for hero_node: Node in _heroes.get_children():
			var hero: Hero = hero_node
			if not hero.is_dead() and hero.position.distance_to(shell.position) <= reach + hero.data.radius:
				hero.heal(_run_stats.blast_heal)
	shell.queue_free()


## Crystal: while the beam is on, it stops at the first enemy in line and hits it every
## MainWeaponData.beam_tick s (a shield facing the beam blocks it).
func _update_beam(delta: float) -> void:
	if _main_weapon == null or not _main_weapon.is_beam():
		return
	if not _cannon.is_beaming():
		_cannon.beam_reach = 0.0
		return
	var origin: Vector2 = _cannon.muzzle()
	var direction: Vector2 = _cannon.aim_direction()
	var reach: float = _main_weapon.beam_length
	var target: Enemy = null
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased():
			continue
		var along: float = (enemy.position - origin).dot(direction)
		if along < 0.0 or along > reach:
			continue
		var side: float = absf((enemy.position - origin).cross(direction))
		if side <= _main_weapon.beam_width * 0.5 + enemy.radius:
			reach = along
			target = enemy
	_cannon.beam_reach = reach
	_beam_tick_left -= delta
	if target == null or _beam_tick_left > 0.0:
		return
	_beam_tick_left = _main_weapon.beam_tick
	if target.blocks_ball(direction):
		return
	var probe: Cannonball = _beam_probe(_main_weapon.beam_damage_scale)
	probe.position = target.position
	var split_from: Vector2 = target.position
	_hit_enemy(probe, target, true)
	if _run_stats.focus_count > 0 and _owns_sub_weapon(&"ballista"):
		probe.damage *= _run_stats.focus_ratio
		_split_beam(probe, split_from)
	probe.queue_free()


## Crystal charged shot: a wide lance that hits every enemy in line once, shields or not.
func _on_cannon_lance_fired(origin: Vector2, direction: Vector2) -> void:
	var probe: Cannonball = _beam_probe(_main_weapon.charge_damage_scale * _run_stats.charge_damage_factor)
	probe.charged_shot = true
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased():
			continue
		var along: float = (enemy.position - origin).dot(direction)
		var side: float = absf((enemy.position - origin).cross(direction))
		if along >= 0.0 and along <= _main_weapon.beam_length \
				and side <= _main_weapon.lance_width * 0.5 + enemy.radius:
			probe.position = enemy.position
			_hit_enemy(probe, enemy, true)
	probe.queue_free()
	var flash := Line2D.new()
	flash.points = PackedVector2Array([origin, origin + direction * _main_weapon.beam_length])
	flash.width = _main_weapon.lance_width
	flash.default_color = Color(Element.COLORS[_run_stats.ball_element], 0.8).lightened(0.4)
	_effects.add_child(flash)
	var fade: Tween = flash.create_tween()
	fade.tween_property(flash, ^"modulate:a", 0.0, CONFIG.cannon_recoil_time * 3.0)
	fade.tween_callback(flash.queue_free)
	_shake.add_shake(CONFIG.shake_explosion_strength, CONFIG.shake_explosion_duration)
	_sfx.play(Sfx.CHARGED_SHOT)


## A ball that is never in the tree, carrying this run's stats, used as the hit source
## of beam hits (damage = ball damage x [param scale]).
func _beam_probe(scale: float) -> Cannonball:
	var probe: Cannonball = CANNONBALL_SCENE.instantiate()
	probe.setup(CONFIG, _run_stats, Vector2.ZERO)
	probe.damage *= scale
	return probe


## Fusion: the owned element [param enemy] is weakest to (the shot's own when none
## is better).
func _fusion_element(stats: RunStats, enemy: Enemy, fallback: Element.Type) -> Element.Type:
	var best: Element.Type = fallback
	var best_factor: float = Damage.multiplier(fallback, enemy.data, CONFIG)
	for element: Element.Type in stats.owned_elements:
		var factor: float = Damage.multiplier(element, enemy.data, CONFIG)
		if factor > best_factor:
			best = element
			best_factor = factor
	return best


## Command: remembers the last enemy a main shot hit and points the heroes at it.
func _note_main_target(enemy: Enemy) -> void:
	_last_target = enemy
	if _run_stats.command_bonus <= 0.0:
		return
	for hero_node: Node in _heroes.get_children():
		var hero: Hero = hero_node
		hero.focus = enemy


## Permafrost: [param dead] (slowed or frozen) bursts for permafrost_ratio × its max
## HP as FROST on every other enemy within permafrost_reach px.
func _permafrost_burst(dead: Enemy) -> void:
	var amount: float = dead.max_health * _run_stats.permafrost_ratio
	_play_counted_vfx(_element_vfx(CONFIG.element_kill_vfx, Element.Type.FROST), CONFIG.death_vfx_scale,
		dead.position)
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy == dead or enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased() \
				or enemy.position.distance_to(dead.position) > _run_stats.permafrost_reach + enemy.radius:
			continue
		enemy.apply_damage(amount, Element.Type.FROST)
		if enemy.is_dead():
			_kill_enemy(enemy, null)


## Flame Pass: every main shot inside the flamethrower cone from [param origin] along
## [param direction] ([param reach] px, ±[param half_cone] rad) becomes a burning FIRE shot.
func _ignite_shots(origin: Vector2, direction: Vector2, reach: float, half_cone: float) -> void:
	for ball_node: Node in _projectiles.get_children():
		var ball: Cannonball = ball_node
		if ball.lobbed or ball.ignited or ball.is_queued_for_deletion():
			continue
		var offset: Vector2 = ball.position - origin
		if offset.length() <= reach and absf(angle_difference(direction.angle(), offset.angle())) <= half_cone:
			ball.ignited = true
			ball.set_element(Element.Type.FIRE)


## Lightning Rod: each marked enemy draws an arc from a tesla coil every second.
func _tick_rods(delta: float) -> void:
	if _rods.is_empty():
		return
	var tesla: SubWeapon = null
	for turret_node: Node in _turrets.get_children():
		var turret: SubWeapon = turret_node
		if turret.data.attack == SubWeaponData.Attack.ARC:
			tesla = turret
			break
	for key: Variant in _rods.keys():
		# Enemies freed elsewhere (they reached the wall) drop out here.
		if not is_instance_valid(key):
			_rods.erase(key)
			continue
		var enemy: Enemy = key
		if enemy.is_queued_for_deletion() or enemy.is_dead():
			_rods.erase(enemy)
			continue
		var rod: Vector2 = _rods[enemy]
		rod.x -= delta
		rod.y -= delta
		if rod.y <= 0.0 and tesla != null:
			rod.y += CONFIG.lightning_rod_interval
			var arc := ArcEffect.new()
			arc.setup(CONFIG, tesla.muzzle_position(), enemy.position, _fx_rng)
			_effects.add_child(arc)
			_sub_weapon_hit(tesla.data, tesla.level, enemy)
		if rod.x <= 0.0 or not is_instance_valid(enemy) or enemy.is_dead():
			_rods.erase(enemy)
		else:
			_rods[enemy] = rod


## True when a sub-weapon with [param id] is equipped.
func _owns_sub_weapon(id: StringName) -> bool:
	for weapon: SubWeaponData in _loadout.slots:
		if weapon != null and weapon.id == id:
			return true
	return false


## Focus Lens: the beam hit at [param from] splits to the focus_count nearest other
## enemies within focus_reach px ([param probe] carries the split damage).
func _split_beam(probe: Cannonball, from: Vector2) -> void:
	var near: Array[Enemy] = []
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased() \
				or enemy.position.distance_to(from) > _run_stats.focus_reach + enemy.radius:
			continue
		if enemy.position.distance_to(from) < 1.0:
			continue
		near.append(enemy)
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.position.distance_squared_to(from) < b.position.distance_squared_to(from))
	for i: int in mini(_run_stats.focus_count, near.size()):
		var enemy: Enemy = near[i]
		var ray := ArcEffect.new()
		ray.setup(CONFIG, from, enemy.position, _fx_rng)
		_effects.add_child(ray)
		probe.position = enemy.position
		_hit_enemy(probe, enemy, true)


## Bulwark: a wall hit strikes back at every enemy within CONFIG.bulwark_reach px of the wall line.
func _on_wall_struck() -> void:
	if not _run_stats.thorns or _is_game_over:
		return
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased() \
				or CONFIG.wall_line_y - enemy.position.y > CONFIG.bulwark_reach:
			continue
		enemy.apply_damage(_run_stats.ball_damage * CONFIG.bulwark_damage_scale, Element.Type.PHYSICAL)
		if enemy.is_dead():
			_kill_enemy(enemy, null)


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.bind_passives(_run_stats, not CONFIG.boss_types.has(enemy.data))
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.heal_pulsed.connect(_on_enemy_heal_pulsed)
	enemy.arrow_shot.connect(_on_enemy_arrow_shot)
	enemy.summon_requested.connect(_on_enemy_summon_requested)


## Heals every living enemy within the healer's heal_radius (itself included) by
## heal_percent of its own max HP and plays the green pulse ring.
func _on_enemy_heal_pulsed(healer: Enemy) -> void:
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if not enemy.is_queued_for_deletion() \
				and enemy.position.distance_to(healer.position) <= healer.data.heal_radius:
			enemy.heal(enemy.max_health * healer.data.heal_percent)
	var pulse := HealPulse.new()
	pulse.setup(CONFIG, healer.data.heal_radius)
	pulse.position = healer.position
	_effects.add_child(pulse)


## Fires an arrow from [param archer] straight down at the wall.
func _on_enemy_arrow_shot(archer: Enemy) -> void:
	var arrow := Arrow.new()
	arrow.setup(CONFIG, archer.data.arrow_damage, archer.data.arrow_speed)
	arrow.position = archer.position
	arrow.arrived.connect(_on_arrow_arrived)
	_enemy_shots.add_child(arrow)


## An arrow reached the wall: same shake and sound as an enemy reaching it.
func _on_arrow_arrived(arrow: Arrow) -> void:
	if _is_game_over:
		return
	_shake.add_shake(CONFIG.shake_wall_strength, CONFIG.shake_wall_duration)
	_wall.take_damage(arrow.damage)
	if not _is_game_over:
		_sfx.play(Sfx.BOUNCE if _wall.is_shielded() else Sfx.WALL_DAMAGED)


## Spawns the summoner's summon_type enemies side by side around the summoner.
func _on_enemy_summon_requested(summoner: Enemy) -> void:
	var count: int = summoner.data.summon_count
	for i: int in count:
		var offset: float = (i - (count - 1) * 0.5) * summoner.data.summon_spacing
		_wave_spawner.spawn_enemy(summoner.data.summon_type, summoner.position + Vector2(offset, 0.0))


## Floats a damage number above [param enemy] styled by the hit's matchup.
func _on_enemy_damaged(enemy: Enemy, result: Damage.Result) -> void:
	var number := DamageNumber.new()
	number.setup(CONFIG, result)
	var spread: float = CONFIG.damage_number_spread
	number.position = enemy.position + Vector2(_fx_rng.randf_range(-spread, spread),
		-enemy.radius - CONFIG.damage_number_offset_y)
	_effects.add_child(number)
	_play_element_hit(enemy, result)


## Hit effect in the element of the damage [param enemy] just took. Skipped for a blow that
## did nothing or killed it (the kill effect plays instead), within vfx_hit_cooldown of the
## last one on it, and while vfx_hit_max_live effects are alive (story-026-feel-fx-music).
func _play_element_hit(enemy: Enemy, result: Damage.Result) -> void:
	if result.amount <= 0.0 or enemy.is_dead() or enemy.hit_vfx_cooldown_left > 0.0 			or _live_vfx >= CONFIG.vfx_hit_max_live:
		return
	var frames: SpriteFrames = _element_vfx(CONFIG.element_hit_vfx, enemy.last_hit_element)
	if frames == null:
		return
	enemy.hit_vfx_cooldown_left = CONFIG.vfx_hit_cooldown
	_play_counted_vfx(frames, CONFIG.element_hit_vfx_scale, enemy.position + CONFIG.element_hit_vfx_offset)


## The effect for [param element] in a per-element list (indexed by Element.Type); null if unset.
func _element_vfx(list: Array[SpriteFrames], element: Element.Type) -> SpriteFrames:
	return list[element] if element < list.size() else null


## Plays a pixelfx effect that counts toward the live-effect caps until it frees itself.
func _play_counted_vfx(frames: SpriteFrames, art_scale: float, at: Vector2) -> void:
	var effect: PixelfxEffect = _play_vfx(frames, art_scale, at)
	if effect == null:
		return
	_live_vfx += 1
	effect.tree_exited.connect(func() -> void: _live_vfx -= 1)


## Matches the Hero nodes to the roster's deployment: sends back the withdrawn ones,
## spawns the newly deployed ones and spreads the posts across the field. With
## [param reset] (a new stage) every hero returns to its post (energy kept). A withdrawn
## hero's energy goes back to MetaProgress before its node is freed; a new node starts
## at the saved energy (story-027-hero-energy). The HUD hero buttons follow.
func _sync_heroes(reset: bool) -> void:
	var present: Dictionary[StringName, Hero] = {}
	for node: Node in _heroes.get_children():
		var hero: Hero = node
		if _roster.is_deployed(hero.data) and not hero.is_dead():
			present[hero.data.id] = hero
		else:
			if hero == _armed_hero:
				_arm_hero(null)
			if not hero.is_dead():
				_meta.set_hero_energy(hero.data.id, hero.energy_share())
			_heroes.remove_child(hero)
			hero.queue_free()
	var count: int = _roster.deployed.size()
	for i: int in count:
		var data: HeroData = _roster.deployed[i]
		var post := Vector2(CONFIG.field_size.x * (i + 1) / (count + 1), CONFIG.hero_post_y)
		var hero: Hero = present.get(data.id)
		if hero == null:
			hero = Hero.new()
			hero.name = StringName("Hero_%s" % data.id)
			hero.setup(CONFIG, data, _roster.level_of(data), _roster.skill_level_of(data), _enemies,
				_stages.terrain, post, hash([_stages.run_seed, data.id]), _meta.hero_energy(data.id))
			_apply_tree_to_hero(hero)
			hero.attacked.connect(_on_hero_attacked)
			hero.skill_cast.connect(_on_hero_skill_cast)
			hero.died.connect(_on_hero_died)
			_heroes.add_child(hero)
		elif reset:
			hero.reset_at(post, _stages.terrain)
		else:
			hero.post = post
	var shown: Array[Hero] = []
	for data: HeroData in _roster.deployed:
		var node: Hero = _hero_node(data)
		if node != null:
			shown.append(node)
	# A hero that died this stage keeps its grey button until the next sync.
	for node: Node in _heroes.get_children():
		var fallen: Hero = node
		if fallen.is_dead() and not shown.has(fallen):
			shown.append(fallen)
	_hud.bind_heroes(shown)


## Writes every living hero's energy on the field into MetaProgress (not to disk).
func _store_hero_energy() -> void:
	for node: Node in _heroes.get_children():
		var hero: Hero = node
		if not hero.is_dead():
			_meta.set_hero_energy(hero.data.id, hero.energy_share())


## Stage cleared: deployed living heroes heal hero_stage_heal of their max energy, and
## the energy is saved (design/combat-v4.md §1).
func _heal_heroes_on_clear() -> void:
	for node: Node in _heroes.get_children():
		var hero: Hero = node
		hero.heal(CONFIG.hero_stage_heal)
	_save_hero_energy()


## Stores the heroes' energy in the save file right away (a death or heal survives a
## closed tab; gold of the run in progress is still only banked at the run's end).
func _save_hero_energy() -> void:
	_store_hero_energy()
	_meta.store_to(_save_data)
	_save_data.save_to_disk()


## A hero's energy reached 0: it is out for the rest of the run and its hire ends
## (the armory sells it again; story-027-hero-energy). Its node stays, hidden, so its
## HUD button shows grey until the next stage.
func _on_hero_died(hero: Hero) -> void:
	if hero == _armed_hero:
		_arm_hero(null)
	_roster.dismiss(hero.data)
	_meta.set_hero_energy(hero.data.id, 0.0)
	if not _is_game_over:
		_save_hero_energy()


## A HUD hero button was tapped (design/combat-v6-skill-trees.md §4): the first tap arms
## a move (the next field tap is its new post), a second tap switches to its ready skill,
## another tap disarms. Arming cancels a waiting active skill and any cannon aim.
func _on_hero_button_pressed(hero: Hero) -> void:
	if _is_game_over or _is_picking:
		return
	if not is_instance_valid(hero) or hero.is_dead():
		return
	if hero == _armed_hero:
		if not _armed_skill and hero.can_cast():
			_arm_hero(hero, true)
		else:
			_arm_hero(null)
		return
	_set_targeting(NO_SLOT)
	_touch_index = NO_TOUCH
	_cannon.cancel_aim()
	_arm_hero(hero)


## The field tap of an armed hero: inside the field (above the wall, between the side
## walls) the hero moves its post there, or dashes there and casts; anywhere else it disarms.
func _on_hero_target_tapped(at: Vector2) -> void:
	var hero: Hero = _armed_hero
	var skill: bool = _armed_skill
	_arm_hero(null)
	var inside: bool = at.y < CONFIG.wall_line_y and at.x > CONFIG.side_wall_width 			and at.x < CONFIG.field_size.x - CONFIG.side_wall_width
	if not inside or not is_instance_valid(hero):
		return
	if skill:
		hero.cast_at(at)
	else:
		hero.move_to(at)
		_sfx.play(Sfx.HIT)


## Arms [param hero] (null disarms) for a move, or its skill when [param skill]; the HUD
## tints the field and shows the hint.
func _arm_hero(hero: Hero, skill: bool = false) -> void:
	_armed_hero = hero
	_armed_skill = skill and hero != null
	_hud.set_hero_armed(hero, _armed_skill)


## The Hero node of [param data] on the field (null when not deployed).
func _hero_node(data: HeroData) -> Hero:
	for node: Node in _heroes.get_children():
		var hero: Hero = node
		if hero.data == data:
			return hero
	return null


## A hero's basic attack: MELEE / RANGED hit the target, AREA blasts around it.
func _on_hero_attacked(hero: Hero, target: Enemy) -> void:
	if _is_game_over or not is_instance_valid(target):
		return
	var data: HeroData = hero.data
	var at: Vector2 = target.position
	if data.attack != HeroData.AttackKind.MELEE:
		# Ranged: a thin bolt in the element's colour; area (the mage): a fireball-sized head.
		var streak := HeroStreak.new()
		streak.position = hero.position
		var head: float = 3.0 if data.attack == HeroData.AttackKind.AREA else 0.0
		var color: Color = HeroStreak.SHAFT_COLOR if data.element == Element.Type.PHYSICAL 			else Element.COLORS[data.element]
		streak.setup(CONFIG, at, color, head)
		_effects.add_child(streak)
	if data.attack == HeroData.AttackKind.AREA:
		_hero_blast(at, data.area_radius, hero.attack_damage(), data.element, 0, 0.0, 0.0, hero)
	else:
		_hero_damage(target, hero.attack_damage(), data.element, hero)
	_play_vfx(data.attack_vfx, data.attack_vfx_scale, at + data.attack_vfx_offset)
	_sfx.play(Sfx.HIT)


## A hero's skill goes off at [param center].
func _on_hero_skill_cast(hero: Hero, center: Vector2) -> void:
	if _is_game_over:
		return
	var data: HeroData = hero.data
	_hero_blast(center, data.skill_radius, hero.skill_damage(), data.skill_element, data.skill_targets,
		data.skill_slow, data.skill_slow_duration, hero)
	_shake.add_shake(CONFIG.shake_explosion_strength, CONFIG.shake_explosion_duration)
	if _run_stats.resonance_time > 0.0 and _main_weapon != null and _main_weapon.is_beam():
		_cannon.cool_down()
		_resonance_left = _run_stats.resonance_time
	if data.skill_heal > 0.0:
		for node: Node in _heroes.get_children():
			var ally: Hero = node
			if not ally.is_dead() and ally.position.distance_to(center) <= data.skill_radius + ally.data.radius:
				ally.heal(data.skill_heal)
	if data.skill_wall_heal > 0.0:
		_wall.heal(roundi(_run_stats.wall_max_health * data.skill_wall_heal))
	_spawn_shockwave(center, data.skill_radius, Element.COLORS[data.skill_element])
	_play_vfx(data.skill_vfx, data.skill_vfx_scale, center + data.skill_vfx_offset)
	_sfx.play(Sfx.HEAL if data.skill_heal > 0.0 or data.skill_wall_heal > 0.0 else Sfx.SPELL)


## Plays the cartoon impact ring (Shockwave) of [param radius] px in [param color] at [param at].
func _spawn_shockwave(at: Vector2, radius: float, color: Color) -> void:
	var wave := Shockwave.new()
	wave.position = at
	wave.setup(CONFIG, radius, color)
	_effects.add_child(wave)


## Damages the monsters within [param reach] of [param center] (nearest first, at most
## [param max_targets]; 0 = all) and applies the slow when [param slow] > 0.
func _hero_blast(center: Vector2, reach: float, amount: float, element: Element.Type, max_targets: int,
		slow: float, slow_duration: float, hero: Hero = null) -> void:
	var hits: Array[Enemy] = []
	for node: Node in _enemies.get_children():
		var enemy: Enemy = node
		if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased():
			continue
		if enemy.position.distance_to(center) <= reach + enemy.radius:
			hits.append(enemy)
	hits.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.position.distance_squared_to(center) < b.position.distance_squared_to(center))
	if max_targets > 0 and hits.size() > max_targets:
		hits.resize(max_targets)
	for enemy: Enemy in hits:
		if slow > 0.0:
			enemy.apply_status(StatusEffects.Kind.SLOW, slow, slow_duration)
		_hero_damage(enemy, amount, element, hero)


## One hero hit on [param enemy] by [param hero] (its trait matchup applies; null = none);
## a kill scores like any other (no ball). Hero Mark tags the enemy for the main weapon.
func _hero_damage(enemy: Enemy, amount: float, element: Element.Type, hero: Hero = null) -> void:
	if enemy.is_queued_for_deletion() or enemy.is_dead():
		return
	amount *= _run_stats.hero_damage_scale
	if hero != null:
		amount *= hero.matchup_factor(enemy)
	if _run_stats.hero_mark_duration > 0.0:
		enemy.set_meta(&"hero_mark_until", _clock + _run_stats.hero_mark_duration)
	if _run_stats.command_bonus > 0.0 and enemy == _last_target:
		amount *= 1.0 + _run_stats.command_bonus
	enemy.apply_damage(amount, element)
	if enemy.is_dead():
		_kill_enemy(enemy, null)


## Plays a one-shot pixelfx effect with its pivot at [param at] (nothing when null).
func _play_vfx(frames: SpriteFrames, art_scale: float, at: Vector2) -> PixelfxEffect:
	if frames == null:
		return null
	var effect := PixelfxEffect.new()
	effect.position = at
	_effects.add_child(effect)
	effect.setup(frames, art_scale)
	return effect


## Heroes tab: deploy a hired hero for the next stage, or send it back.
func _on_service_hero_deploy_requested(hero: HeroData) -> void:
	if _roster.toggle_deploy(hero, _stages.stage + 1):
		_sync_heroes(false)
		_sfx.play(Sfx.CARD_PICK)
	_service_screen.refresh()


## Heroes tab: hire [param hero] (dead or never hired) for gold, this run's gold first,
## then the banked gold; it joins at full energy and takes a free slot
## (design/combat-v4.md §5).
func _on_service_hero_hire_requested(hero: HeroData) -> void:
	var item: ArmoryItemData = _hire_item(hero)
	if item == null or _meta.is_hired(hero.id) or not _pay_gold(_meta.next_cost(item)):
		return
	_meta.buy(item)
	_roster.hire(hero, _stages.stage + 1)
	_sync_heroes(false)
	_save_shop()


## Shop tab: buy one [param item] for gold (this run's gold first, then the banked gold).
func _on_service_item_buy_requested(item: ItemData) -> void:
	if _meta.item_count(item) >= _meta.item_max_stack or not _pay_gold(item.price):
		return
	_meta.buy_item(item)
	_hud.set_items(CONFIG.shop_items, _meta.item_counts())
	_save_shop()


## The armory HIRE item of [param hero] (null when none).
func _hire_item(hero: HeroData) -> ArmoryItemData:
	for item: ArmoryItemData in _meta.get_items():
		if item.is_hire() and item.unlock_id == hero.id:
			return item
	return null


## Gold the service screen can spend: this run's gold plus the banked gold.
func _spendable_gold() -> int:
	return _score.gold + _meta.total_gold


## When [param price] is affordable, moves its run-gold share into the bank so the
## MetaProgress purchase that follows takes it there; returns false otherwise.
func _pay_gold(price: int) -> bool:
	if price <= 0 or _spendable_gold() < price:
		return false
	_meta.add_gold(_score.spend_gold(price))
	return true


## After a service-screen purchase: save the progress (hero energy included), play the
## buy sound and redraw the screen with the new gold.
func _save_shop() -> void:
	_save_hero_energy()
	_sfx.play(Sfx.BUY)
	_service_screen.gold = _spendable_gold()
	_service_screen.refresh()


## Heroes tab: buy [param hero]'s next level with TP.
func _on_service_hero_level_requested(hero: HeroData) -> void:
	if not _roster.can_level(hero, _tech_tree.points):
		return
	_tech_tree.spend_points(_roster.level_cost(hero))
	_roster.buy_level(hero)
	_refresh_hero_levels(hero)


## Heroes tab: buy [param hero]'s next skill level with TP.
func _on_service_hero_skill_requested(hero: HeroData) -> void:
	if not _roster.can_skill(hero, _tech_tree.points):
		return
	_tech_tree.spend_points(_roster.skill_cost(hero))
	_roster.buy_skill(hero)
	_refresh_hero_levels(hero)


func _refresh_hero_levels(hero: HeroData) -> void:
	var node: Hero = _hero_node(hero)
	if node != null:
		node.set_levels(_roster.level_of(hero), _roster.skill_level_of(hero))
	_sfx.play(Sfx.LEVEL_UP)
	_service_screen.refresh()


## Applies the HUD's mute toggle and remembers it for the next start.
func _on_mute_toggled(muted: bool) -> void:
	_sfx.set_muted(muted)
	_music.set_muted(muted)
	_save_data.muted = muted
	_save_data.save_to_disk()


func _draw() -> void:
	# Everything is drawn in art pixels: one texture pixel = pixel_scale screen pixels.
	var pixel: float = CONFIG.pixel_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel, pixel))
	var art_size: Vector2 = CONFIG.field_size / pixel
	var field_bottom: float = roundf(CONFIG.wall_line_y / pixel)
	var layout: MapLayout = _stages.layout if _stages != null else null
	var theme: StageTheme = _stages.theme if _stages != null else null
	if layout != null and theme != null:
		_draw_map(layout, theme, pixel)
	var wall_width: float = roundf(CONFIG.side_wall_width / pixel)
	Art.draw_tiled(self, WALL_LEFT_TEXTURE, Rect2(0.0, 0.0, wall_width, field_bottom))
	Art.draw_tiled(self, WALL_RIGHT_TEXTURE,
		Rect2(art_size.x - wall_width, 0.0, wall_width, field_bottom))


## Draws the stage map in art pixels: ground tiles, the trail tile chains of the
## paths, then the decorations (centred on their spots).
func _draw_map(layout: MapLayout, theme: StageTheme, pixel: float) -> void:
	if theme.background_texture != null:
		_draw_background(theme.background_texture, Rect2(Vector2.ZERO,
			Vector2(CONFIG.field_size.x / pixel, roundf(CONFIG.wall_line_y / pixel))))
	elif not theme.ground_textures.is_empty():
		var ground_step: float = layout.ground_cell_size / pixel
		for i: int in layout.ground_variants.size():
			var cell := Vector2(i % layout.ground_columns, floorf(float(i) / layout.ground_columns))
			Art.draw_at(self, theme.ground_textures[layout.ground_variants[i]], cell * ground_step)
	if CONFIG.map_draw_trails and not theme.path_textures.is_empty():
		var path_step: float = layout.path_cell_size / pixel
		for i: int in layout.path_cells.size():
			var value: int = layout.path_cells[i]
			if value == 0:
				continue
			var cell := Vector2(i % layout.path_columns, floorf(float(i) / layout.path_columns))
			Art.draw_at(self, theme.path_textures[(value - 1) % theme.path_textures.size()], cell * path_step)
	for i: int in layout.decoration_positions.size():
		var texture: Texture2D = theme.decoration_textures[layout.decoration_kinds[i]]
		Art.draw_centered(self, texture, (layout.decoration_positions[i] / pixel).floor())


## Draws [param texture] over [param rect], cropped (centred) to the rect's shape so it
## is never stretched.
func _draw_background(texture: Texture2D, rect: Rect2) -> void:
	var source: Vector2 = texture.get_size()
	var scale: float = maxf(rect.size.x / source.x, rect.size.y / source.y)
	var used: Vector2 = rect.size / scale
	draw_texture_rect_region(texture, rect, Rect2((source - used) * 0.5, used))
