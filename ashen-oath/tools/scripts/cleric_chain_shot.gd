extends SceneTree
## 0.20.20 화면 확인: 성직자 빛의 사슬, 빛의 요정, 요정의 광폭(사슬·창이 쏟아짐)

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_chain_shot.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _foe(off: Vector2, elite := false) -> Enemy:
	var e := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), main.player.global_position + off)
	e.hp = 9999.0
	e.spawn_hp = 9999.0
	if elite:
		e.make_elite(2.0, 1.0, 1.3)
	return e


func _clear() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	for sk in main.skills.skills:
		sk.cd = 0.0
	await create_timer(0.3).timeout


func _start(hero: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	GameState.hero_id = hero
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	var p := main.player
	p.input_enabled = false
	p._iframes = 9999.0
	p.facing = Vector2.RIGHT
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	Interactions.gambler_chance = 0.0
	Enemy.diff_speed = 0.0
	FairyVisitor.force = 0
	await _start("cleric")
	var chain: Weapon = main.loadout.weapons["holy_chain"]
	var lance: Weapon = main.loadout.add_weapon("holy_lance")
	lance.set_physics_process(false)
	# 평소 사슬
	for k in 5:
		_foe(Vector2.from_angle(TAU * k / 5.0 + 0.3) * randf_range(60, 120))
	await create_timer(0.2).timeout
	chain.fire()
	await create_timer(0.1).timeout
	await _shot("cl_chain")
	# 요정
	await _clear()
	main.fairy.appear()
	main.fairy._fairy.global_position = main.player.global_position + Vector2(50, -20)
	await create_timer(0.2).timeout
	await _shot("cl_fairy")
	# 광폭
	for k in 14:
		_foe(Vector2.from_angle(TAU * k / 14.0) * randf_range(55, 150))
	main.player.global_position = main.fairy._fairy.global_position
	await create_timer(0.5).timeout
	chain.fire()
	lance.fire()
	await create_timer(0.08).timeout
	await _shot("cl_frenzy")
	await create_timer(0.9).timeout
	chain.fire()
	lance.fire()
	await create_timer(0.05).timeout
	await _shot("cl_frenzy2")
	quit()
