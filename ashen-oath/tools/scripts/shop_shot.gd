extends SceneTree
## 0.19 화면 확인 (창 모드): 상점 화면, 주문서 컷인, 상인·아이템 칸
## godot --path . --resolution 960x540 -s res://tools/scripts/shop_shot.gd


func _initialize() -> void:
	GameState.records_path = "user://shot_records.cfg"
	_run.call_deferred()


func _grab(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))


func _run() -> void:
	GameState.hero_id = "knight"
	Meta.add_embers(240 - Meta.embers())
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	Interactions.merchant_chance = 1.0
	main.floor_num = 2
	main.interactions.reset(4242)
	var mer := main.interactions.merchant
	main.player.global_position = mer.global_position + Vector2(-24, 6)
	main.items.add("potion")
	main.items.add("potion")
	main.items.add("bomb")
	main.items.add("s_time")
	for i in 30:
		await process_frame
	await _grab("res://production/qa/evidence/merchant_019.png")
	main.items.open_shop()
	main.items.shop.buy("s_water")
	for i in 10:
		await process_frame
	await _grab("res://production/qa/evidence/shop_019.png")
	main.items.shop.close()
	main.items.slots = [{id = "s_time", n = 1}, {}, {}]
	main.items.cur = 0
	main.items.use_current()
	for i in 20:
		await process_frame
	await _grab("res://production/qa/evidence/scroll_019.png")
	print("saved")
	quit()
