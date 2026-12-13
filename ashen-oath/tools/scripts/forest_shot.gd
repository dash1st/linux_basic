extends SceneTree
## 0.20.2 화면 확인 (창 모드): 숲의 무리·사슬에 묶인 사람·요정·상인, 도감 그림 칸
## godot --path . --resolution 960x540 -s res://tools/scripts/forest_shot.gd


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
	Interactions.captive_chance = 0.0
	FairyVisitor.force = 0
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
	var cp := Captive.new()
	cp.kind = "princess"
	main.interactions._add(cp, c + Vector2(-70, -40))
	main.interactions._add(Merchant.new(), c + Vector2(70, -40))
	var ids := ["gnoll_brute", "gnoll_scout", "gnoll_shaman", "gnoll_overseer", "shroom_large", "shroom_normal", "shroom_small", "forest_ent", "forest_centaur", "tiny_slug"]
	for i in ids.size():
		var e := main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % ids[i]), c + Vector2(-110 + 25 * (i % 10), 40))
		e.hp = 1e5
		e.set_physics_process(false)
	main.fairy.appear()
	main.fairy._fairy.global_position = c + Vector2(0, -50)
	main.fairy.set_physics_process(false)
	await _frames(40)
	await _grab("res://production/qa/evidence/forest_0202.png")
	main.queue_free()
	await _frames(2)
	# 도감: 몇 가지 본 것으로
	var cf := ConfigFile.new()
	cf.load(GameState.records_path)
	for id in ["goblin", "skeleton", "orc_warrior", "imp", "wolf", "gnoll_brute", "shroom_large", "spider_queen", "lich", "ashen_lord"]:
		cf.set_value("codex", "enemy_" + id, 7)
	for id in ["shield_bash", "fireball", "dagger", "longbow"]:
		cf.set_value("codex", "weapon_" + id, 1)
	cf.set_value("codex", "evo_dagger", 1)
	cf.set_value("codex", "ring_vampire", 1)
	cf.save(GameState.records_path)
	var cs := CodexScreen.new()
	root.add_child(cs)
	await _frames(5)
	cs._show("놀 무사  7 · 야수", Color("c8a060"))
	await _frames(2)
	await _grab("res://production/qa/evidence/codex_0202.png")
	quit()
