extends SceneTree
## 0.18 Phase 2 화면 확인 (창 모드, 연결 없이): 심판자 칸·핑 마커·콤보 연출을 한 화면에.
## godot --path . -s res://tools/scripts/coop_ui_shot.gd -- res://production/qa/evidence/coop_ui.png


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "res://production/qa/evidence/coop_ui.png"
	GameState.hero_id = "elementalist"
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	var p := main.player
	p._iframes = 999.0
	var arb := Arbiter.new()
	main.enemies.spawn(main.COOP_FINAL[0], p.global_position + Vector2(90, -30), arb)
	arb.setup_boss(main.enemies, p, main.fx_layer, main.floor_layer, main.dungeon)
	arb.resize(2.0)
	main.boss = arb
	main.hud.show_boss(arb)
	arb._enter_aspect(3)
	arb.seal = arb.seal_max * 0.6
	main.arbiter_hud = ArbiterHud.attach(main)
	main.ping = Ping.attach(main)
	main.ping.receive(0, p.global_position + Vector2(-70, 20))
	main.ping.send(2)
	CoopCombo.main = main
	for i in 40:
		await physics_frame
	CoopCombo.show(0, p.global_position + Vector2(40, 30), 3)
	for i in 8:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
	print("saved ", out)
	CoopCombo.main = null
	quit()
