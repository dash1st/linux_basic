extends SceneTree
## 0.17 스크린샷 (창 모드): 직업 hero의 무기 전부 + 적 무리, 그리고 균형의 심판자.
## godot --path . -s res://tools/scripts/tree_shot.gd -- <hero> <out.png> [arbiter]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var hero: String = a[0] if a.size() > 0 else "cleric"
	var out: String = a[1] if a.size() > 1 else "res://production/qa/evidence/tree.png"
	GameState.hero_id = hero
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	var p := main.player
	p._iframes = 999.0
	for id in WeaponTree.HERO_WEAPONS[hero]:
		var w: Weapon = main.loadout.weapons[id] if main.loadout.weapons.has(id) else main.loadout.add_weapon(id)
		w.level = 3
		w.choose_branch(0, WeaponTree.LIST[id][0])
	var defs := ["skeleton", "goblin", "orc_warrior", "imp"]
	for i in 30:
		var d: EnemyDef = load("res://assets/data/enemies/%s.tres" % defs[i % 4])
		var e := main.enemies.spawn(d, p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(40, 110))
		e.hp = 1e5
	if a.size() > 2:
		var arb := Arbiter.new()
		main.enemies.spawn(main.COOP_FINAL[0], p.global_position + Vector2(70, -20), arb)
		arb.setup_boss(main.enemies, p, main.fx_layer, main.floor_layer, main.dungeon)
		arb.resize(2.0)
		main.hud.show_boss(arb)
	for i in 100:
		if main.level_up.visible:
			main.level_up._pick(0)
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
	print("saved ", out)
	quit()
