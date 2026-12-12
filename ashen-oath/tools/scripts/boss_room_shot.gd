extends SceneTree
## 0.20.1 화면 확인 (창 모드): 보스방 문, 보스방 안 (6층 잿빛 군주)
## godot --path . --resolution 960x540 -s res://tools/scripts/boss_room_shot.gd


func _initialize() -> void:
	GameState.records_path = "user://shot_records.cfg"
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _grab(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	print("ok: " + path)


func _run() -> void:
	BossRoom.auto_wait = 999.0
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	main.player._iframes = 9999.0
	main._build_floor(6)
	await _frames(3)
	main.floor_t = main.config.floor_time
	await _frames(60)
	await _grab("res://production/qa/evidence/boss_door_0201.png")
	main.boss_room.door.interact()
	for i in 200:
		if main.level_up.visible:
			main.level_up._pick(0)
		await process_frame
	main.player.global_position = main.boss.global_position + Vector2(0, 90)
	await _frames(40)
	await _grab("res://production/qa/evidence/boss_room_0201.png")
	quit()
