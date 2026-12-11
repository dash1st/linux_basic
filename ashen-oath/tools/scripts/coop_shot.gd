extends SceneTree
## 협동 화면 모습 확인용 스크린샷 (창 모드, 네트워크 없이 동료를 흉내): 동료 상태 칸, 미니맵, 함께 효과 빛줄기,
## 동료 머리 위 체력, 동료 화염구·스킬 이름, 신성한 방패.
## 실행: godot --path . -s res://tools/scripts/coop_shot.gd -- res://production/qa/evidence/coop_hud.png


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "res://production/qa/evidence/coop_hud.png"
	GameState.hero_id = "knight"
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.spawner.enabled = false
	var rp := RemotePlayer.new()
	rp.setup(2, Registry.hero("cleric"), "P2")
	rp.position = main.player.global_position + Vector2(40, 10)
	main.actors.add_child(rp)
	rp.apply({"p": rp.position, "f": Vector2.LEFT, "hp": 54.0, "mhp": 90.0, "lv": 4, "rg": 0.6})
	main.remotes[2] = rp
	main.partner_panel = PartnerPanel.new()
	main.hud.add_child(main.partner_panel)
	main.partner_panel.setup(main, rp, "P2")
	UiKit.place(main.partner_panel, Vector2(0, 0), Vector2(6, 44), Vector2(110, 40))
	main.bond = BondLink.new()
	main.bond.me = main.player
	main.bond.partners = [rp]
	main.floor_layer.add_child(main.bond)
	var gob := load("res://assets/data/enemies/goblin.tres")
	for i in 8:
		main.enemies.spawn(gob, main.player.global_position + Vector2.from_angle(i * 0.8) * randf_range(60, 120))
	for i in 20:
		await physics_frame
		main.bond.update(main.stats, false, 1.0 / 60.0)
	main.player.give_shield(4.0, 0.5)
	PartnerFx.weapon(main.fx_layer, main.enemies, rp, ["fireball", Vector2(1, -0.3).normalized(), 18.0, 2, [], 1.0, 3])
	PartnerFx.skill(main.fx_layer, rp, rp.hero.color, ["heal_light", "치유의 빛", 90.0, Vector2.LEFT, 0.2, 0])
	PartnerFx.weapon(main.fx_layer, main.enemies, rp, ["holy_aura", Vector2.ZERO, 34.0, 1, [], 1.2, 2])
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var ok := img.save_png(ProjectSettings.globalize_path(out)) == OK
	print(("ok: " if ok else "FAIL: ") + "스크린샷 " + out)
	quit(0 if ok else 1)
