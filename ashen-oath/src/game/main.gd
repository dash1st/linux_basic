class_name Main
extends Node2D
## 한 층 플레이 씬: 조립 + 판 진행(시간·처치·경험치·레벨업·사망).

const CONFIG_PATH := "res://assets/data/game_config.tres"

@export var config: GameConfig

var dungeon: DungeonFloor
## 발 위치 기준으로 앞뒤가 정렬되는 층 (플레이어·적·기둥·상자)
var actors: Node2D
## 투사체·연출 층 (actors 위)
var fx_layer: Node2D
var gems: GemField
var player: Player
var stats: PlayerStats
var enemies: EnemyManager
var spawner: WaveSpawner
var loadout: Loadout
var camera: FollowCamera
var hud: Hud
var level_up: LevelUpScreen
var game_over: GameOverScreen

var elapsed := 0.0
var kills := 0
var level := 1
var xp := 0.0
var _pending_levels := 0


func _ready() -> void:
	if config == null:
		config = load(CONFIG_PATH) as GameConfig
	RenderingServer.set_default_clear_color(Color("0d0b10"))

	var ambient := CanvasModulate.new()
	ambient.name = "Ambient"
	ambient.color = config.ambient_color
	add_child(ambient)

	dungeon = DungeonFloor.new()
	dungeon.name = "Dungeon"
	add_child(dungeon)

	gems = GemField.new()
	gems.name = "Gems"
	add_child(gems)

	actors = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	add_child(actors)

	fx_layer = Node2D.new()
	fx_layer.name = "Fx"
	add_child(fx_layer)

	dungeon.setup(config, actors)

	stats = PlayerStats.new()
	player = Player.new()
	player.name = "Player"
	actors.add_child(player)
	player.setup(config, stats)
	player.global_position = dungeon.center()
	gems.setup(config, player, stats)

	enemies = EnemyManager.new()
	enemies.name = "Enemies"
	add_child(enemies)
	enemies.setup(config, player, actors)

	spawner = WaveSpawner.new()
	spawner.name = "Spawner"
	add_child(spawner)
	spawner.setup(config, enemies, dungeon, player)

	loadout = Loadout.new()
	loadout.name = "Loadout"
	add_child(loadout)
	loadout.setup(config, player, enemies, stats, fx_layer)

	camera = FollowCamera.new()
	camera.name = "Camera"
	add_child(camera)
	camera.setup(config, player, dungeon.floor_rect())

	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.setup(player)

	level_up = LevelUpScreen.new()
	level_up.name = "LevelUp"
	add_child(level_up)
	game_over = GameOverScreen.new()
	game_over.name = "GameOver"
	add_child(game_over)

	enemies.enemy_killed.connect(_on_enemy_killed)
	gems.collected.connect(add_xp)
	player.hurt_taken.connect(func(_a): camera.shake(config.hurt_shake))
	player.died.connect(_on_player_died)
	loadout.changed.connect(func(): hud.set_loadout(loadout))
	level_up.chosen.connect(_on_choice)
	game_over.restart_requested.connect(_restart)

	if config.start_weapon != "":
		loadout.add_weapon(config.start_weapon)
	hud.set_xp(xp, config.xp_to_next(level), level)


func _physics_process(delta: float) -> void:
	if player.dead:
		return
	elapsed += delta
	spawner.elapsed = elapsed
	hud.set_time(elapsed)
	hud.set_enemy_count(enemies.count())


func _on_enemy_killed(e: Enemy) -> void:
	kills += 1
	hud.set_kills(kills)
	gems.drop(e.global_position - Vector2(0, 4), e.def.xp)


func add_xp(amount: float) -> void:
	xp += amount
	while xp >= config.xp_to_next(level):
		xp -= config.xp_to_next(level)
		level += 1
		_pending_levels += 1
	hud.set_xp(xp, config.xp_to_next(level), level)
	if _pending_levels > 0 and not level_up.visible:
		_open_level_up()


func _open_level_up() -> void:
	get_tree().paused = true
	level_up.open(loadout.roll_choices(3), level - _pending_levels + 1)


func _on_choice(choice: Dictionary) -> void:
	loadout.apply(choice)
	_pending_levels -= 1
	if _pending_levels > 0:
		_open_level_up.call_deferred()
	else:
		get_tree().paused = false


func _on_player_died() -> void:
	spawner.enabled = false
	await get_tree().create_timer(0.8).timeout
	get_tree().paused = true
	game_over.open(elapsed, kills, level)


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
