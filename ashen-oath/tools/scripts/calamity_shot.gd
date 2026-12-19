extends SceneTree
## 0.23 화면 확인 (창 모드): 사슬 화살표 퍼즐 + 불멸의 망령 + 보스 특수기 예고
## godot --path . --resolution 960x540 -s res://tools/scripts/calamity_shot.gd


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
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	main.player._iframes = 9999.0
	main.level = LevelCap.MAX
	var cal: Calamity = main.get_node("Calamity")
	cal._next = 999.0
	cal.trigger("wraiths")
	cal.trigger("ghouls")
	await _frames(50)
	cal.qte.start()
	cal.qte.done = 2
	await _frames(20)
	await _grab("res://production/qa/evidence/bind_qte_0230.png")
	var b: Boss = main.start_boss(main.player.global_position + Vector2(100, 0))
	BossSpecials.run(b, "cross", "검기", Color(2.0, 0.4, 0.4))
	BossSpecials.run(b, "rain", "낙석", Color(1.7, 1.3, 0.8))
	await _frames(30)
	await _grab("res://production/qa/evidence/boss_special_0230.png")
	quit()
