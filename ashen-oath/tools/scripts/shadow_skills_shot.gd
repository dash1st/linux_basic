extends SceneTree
## 0.20.12 화면 확인: 집중난사(무기 3개), 투명 + 폭탄 설치, 폭발, 처형

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_shadowshot.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _clear() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "shadow"
	Interactions.gambler_chance = 0.0
	LevelUpScreen.auto_secs = 0.05
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	main.gems.process_mode = Node.PROCESS_MODE_DISABLED
	var p := main.player
	p.input_enabled = false
	p._iframes = 99999.0
	main.loadout.add_weapon("shuriken")
	main.loadout.add_weapon("throwing_axe")
	var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")
	var gob: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	var sk := main.skills.skills
	# 집중난사: 오른쪽 큰 적 하나
	var big := main.enemies.spawn(orc, p.global_position + Vector2(110, -4))
	big.hp = 99999.0
	big.elite = true
	p.facing = Vector2.RIGHT
	sk[0].use(false)
	await create_timer(0.6).timeout
	await _shot("sh_focusfire")
	await create_timer(1.2).timeout
	_clear()
	# 투명 + 폭탄
	for i in 10:
		main.enemies.spawn(gob, p.global_position + Vector2(randf_range(-160, 160), randf_range(-90, 90))).hp = 9999.0
	var boss := main.enemies.spawn(orc, p.global_position + Vector2(60, 10))
	boss.hp = 99999.0
	boss.elite = true
	sk[1].use(false)
	var start := p.global_position
	for i in 10:
		p.global_position = start + Vector2(60, 12) + Vector2.from_angle(i * 0.63) * 10.0
		main.skills.try_use(1)
		for f in 4:
			await physics_frame
	await create_timer(0.3).timeout
	await _shot("sh_stealth_bombs")
	main.skills.try_use(1)
	await create_timer(0.3).timeout
	await _shot("sh_bombs_boom")
	await create_timer(1.0).timeout
	_clear()
	p.global_position = start
	# 처형
	for i in 18:
		var e := main.enemies.spawn(gob, p.global_position + Vector2(randf_range(-200, 200), randf_range(-110, 110)))
		e.hp = 9999.0
	main.skills.add_rage(1000.0)
	main.skills.try_use(2)
	await create_timer(0.7).timeout
	await _shot("sh_execution")
	quit()
