extends SceneTree
## 0.20.10 화면 확인: 돌진(방패), 전투 함성, 성벽

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_knights.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _ring(n: int, r: float) -> void:
	var g: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	for i in n:
		var e := main.enemies.spawn(g, main.player.global_position + Vector2.from_angle(TAU * i / n) * r)
		e.hp = 9999.0


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "knight"
	Interactions.gambler_chance = 0.0
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	var p := main.player
	p.input_enabled = false
	var g: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	for i in 3:
		main.enemies.spawn(g, p.global_position + Vector2(40 + i * 14, -4 + i * 5)).hp = 9999.0
	main.skills.skills[0].hold_override = true
	main.skills.try_use(0)
	for i in 10:
		await physics_frame
	await _shot("kn_charge")
	main.skills.skills[0].hold_override = false
	await create_timer(1.5).timeout
	_ring(10, 45.0)
	await physics_frame
	main.skills.try_use(1)
	for i in 8:
		await physics_frame
	await _shot("kn_warcry")
	await create_timer(0.6).timeout
	await _shot("kn_warcry_flee")
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	await create_timer(0.5).timeout
	main.skills.add_rage(1000.0)
	main.skills.try_use(2)
	_ring(8, 90.0)
	var sh: EnemyDef = load("res://assets/data/enemies/orc_shaman.tres")
	for i in 3:
		var s := main.enemies.spawn(sh, p.global_position + Vector2.from_angle(i * 2.1) * 130.0)
		s.attack_cd = 0.0
	await create_timer(1.55).timeout
	await _shot("kn_bulwark")
	quit()
