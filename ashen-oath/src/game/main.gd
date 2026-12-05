class_name Main
extends Node2D
## 한 층 플레이 씬: 던전 + (y 정렬) 플레이어·소품 + 조명 + 카메라 + HUD를 조립한다.

const CONFIG_PATH := "res://assets/data/game_config.tres"

@export var config: GameConfig

var dungeon: DungeonFloor
## 발 위치 기준으로 앞뒤가 정렬되는 층 (플레이어·기둥·상자·나중에 적)
var actors: Node2D
var player: Player
var camera: FollowCamera
var hud: Hud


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

	actors = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	add_child(actors)

	dungeon.setup(config, actors)

	player = Player.new()
	player.name = "Player"
	actors.add_child(player)
	player.setup(config)
	player.global_position = dungeon.center()

	camera = FollowCamera.new()
	camera.name = "Camera"
	add_child(camera)
	camera.setup(config, player, dungeon.floor_rect())

	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.setup(player)
