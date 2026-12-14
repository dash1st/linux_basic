extends SceneTree
## 0.20.11 화면 확인: 파이어월, 화염 장판, 블리자드, 골렘 소환, 유성우

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_elems.cfg"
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


func _scatter(def_path: String, n: int, half: Vector2) -> void:
	var d: EnemyDef = load(def_path)
	for i in n:
		var e := main.enemies.spawn(d, main.player.global_position + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y)))
		e.hp = 9999.0


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "elementalist"
	Interactions.gambler_chance = 0.0
	LevelUpScreen.auto_secs = 0.05
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	var p := main.player
	p.input_enabled = false
	p._iframes = 99999.0  # 화면 찍는 동안 안 죽게
	var sk := main.skills.skills
	# 파이어월: 오른쪽 위로 걸어가며
	_scatter("res://assets/data/enemies/goblin.tres", 6, Vector2(120, 60))
	var start := p.global_position
	p.global_position = start + Vector2(-90, 30)
	sk[0].use(false)
	for i in 70:
		p.global_position += Vector2(2.4, -0.9)
		await physics_frame
	await _shot("el_firewall")
	_clear()
	p.global_position = start
	await create_timer(0.5).timeout
	# 화염 장판
	_scatter("res://assets/data/enemies/orc_warrior.tres", 14, Vector2(220, 120))
	sk[1].spell = "fire"
	sk[1].cd = 0.0
	sk[1].use(false)
	await create_timer(0.7).timeout
	await _shot("el_firefield")
	await create_timer(4.0).timeout
	await _shot("el_firefield_shrink")
	_clear()
	await create_timer(0.3).timeout
	# 블리자드
	_scatter("res://assets/data/enemies/goblin.tres", 16, Vector2(220, 120))
	await create_timer(0.3).timeout
	sk[1].spell = "ice"
	sk[1].cd = 0.0
	sk[1].use(false)
	await create_timer(0.35).timeout
	await _shot("el_blizzard")
	await create_timer(1.6).timeout
	await _shot("el_frozen")
	_clear()
	# 골렘 소환
	sk[1].spell = "earth"
	sk[1].cd = 0.0
	sk[1].use(false)
	_scatter("res://assets/data/enemies/goblin.tres", 8, Vector2(130, 80))
	await create_timer(2.5).timeout
	await _shot("el_golem")
	_clear()
	GuardianGolem.clear_all()
	await create_timer(0.3).timeout
	# 유성우
	_scatter("res://assets/data/enemies/goblin.tres", 18, Vector2(200, 110))
	main.skills.add_rage(1000.0)
	main.skills.try_use(2)
	await create_timer(0.75).timeout
	await _shot("el_meteor")
	quit()
