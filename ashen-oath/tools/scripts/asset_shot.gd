extends SceneTree
## 0.19.10 화면 확인 (창 모드): 샘물 둘·상자·미믹·새 적 4종, 여성 기사 모습 + 타이틀 카드
## godot --path . --resolution 960x540 -s res://tools/scripts/asset_shot.gd


func _initialize() -> void:
	GameState.records_path = "user://shot_records.cfg"
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _grab(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	print("ok: " + path)


func _run() -> void:
	Meta.add_embers(5000)
	for id in ["ranger", "alchemist"]:
		Meta.unlock_hero(id)
	GameState.set_alt_skin("knight", true)
	GameState.set_alt_skin("alchemist", true)
	Difficulty.open_up_to(Difficulty.ABYSS)
	Difficulty.select(Difficulty.NIGHTMARE)
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(5)
	await _grab("res://production/qa/evidence/skins_title_01910.png")
	title.queue_free()
	await _frames(2)
	GameState.hero_id = "knight"
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	var p := main.player
	p._iframes = 9999.0
	var c := p.global_position
	for it in main.interactions.items:
		if is_instance_valid(it):
			it.queue_free()
	main.interactions.items.clear()
	var f1 := Fountain.new()
	main.interactions._add(f1, c + Vector2(-60, -30))
	var f2 := Fountain.new()
	f2.red = true
	main.interactions._add(f2, c + Vector2(-30, -30))
	main.interactions._add(Chest.new(), c + Vector2(30, -30))
	var ids := ["mud_blob", "swamp_slime", "giant_slug", "frost_wight", "mimic", "blood_skeleton", "chort", "spore_shroom", "ogre", "red_fiend", "orc_brute", "fallen_angel", "gold_golem", "twin_blade"]
	for i in ids.size():
		var e := main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % ids[i]), c + Vector2(-105 + 30 * (i % 8), 40 + 40 * (i / 8)))
		e.hp = 1e5
		e.set_physics_process(false)
	await _frames(30)
	await _grab("res://production/qa/evidence/assets_01910.png")
	GameState.set_alt_skin("knight", false)
	GameState.set_alt_skin("alchemist", false)
	Difficulty.select(Difficulty.OATH)
	quit()
