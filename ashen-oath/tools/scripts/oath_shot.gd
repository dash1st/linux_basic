extends SceneTree
## 0.18 화면 확인 (창 모드): 잿빛 서약 카드 / 원거리 적 5종 탄막.
## godot --path . -s res://tools/scripts/oath_shot.gd -- <서약 png> <원거리 png>


func _initialize() -> void:
	_run.call_deferred()


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	print("saved ", path)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.hero_id = "cleric"
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	var p := main.player
	p._iframes = 9999.0
	# 원거리 적
	var ids := ["skeleton_archer", "goblin_bomber", "dark_mage", "hex_priest", "lizard_hunter"]
	for i in ids.size():
		var e := main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % ids[i]), p.global_position + Vector2.from_angle(TAU * i / 5.0 + 0.3) * 120.0)
		e.hp = 1e5
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	for i in 200:
		await physics_frame
	await _save(a[1] if a.size() > 1 else "res://production/qa/evidence/ranged_018.png")
	main.oath.offer(2)
	await process_frame
	await process_frame
	await _save(a[0] if a.size() > 0 else "res://production/qa/evidence/oath_018.png")
	quit()
