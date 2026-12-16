extends SceneTree
## 화면 확인: 직업마다 4번째 무기가 터지는 순간 (build/shots/w4_<무기>.png)
const NEW := {"knight": ["whirl_blade", 4], "elementalist": ["wind_blade", 10], "shadow": ["poison_cloud", 40],
	"cleric": ["holy_bell", 6], "ranger": ["hawk", 14], "alchemist": ["tesla_coil", 30]}

func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"
	StoryDirector.force = 0
	_run.call_deferred()

func _run() -> void:
	var dummy: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	for hid: String in NEW:
		GameState.hero_id = hid
		var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
		root.add_child(main)
		for i in 3:
			await physics_frame
		main.spawner.enabled = false
		main.player._iframes = 1e9
		main.player.input_enabled = false
		for w in main.loadout.weapons.values():
			(w as Weapon).set_physics_process(false)
		for i in 8:
			var e := main.enemies.spawn(dummy, main.player.global_position + Vector2.from_angle(TAU * i / 8.0) * (30.0 + 25.0 * (i % 2)))
			e.hp = 1e6
			e.stun(999.0)
		var w := main.loadout.add_weapon(NEW[hid][0])
		w.level = 3
		w._timer = 0.05
		for i in NEW[hid][1]:
			await physics_frame
		main.player._iframes = 0.0  # 무적(1e9) 깜빡임이 꺼진 쪽에 멈춰 있으면 영웅이 안 보였다
		main.player.sprite.visible = true
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("res://build/shots/w4_%s.png" % NEW[hid][0])
		main.queue_free()
		await process_frame
	quit()
