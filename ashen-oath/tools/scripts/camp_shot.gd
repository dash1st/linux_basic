extends SceneTree
## 0.20.3 화면 확인: 용병 야영지·대장장이·발판·동료·타락한 사제·호박 머리 / 숨은 지하실
## godot --path . --resolution 960x540 -s res://tools/scripts/camp_shot.gd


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
	Interactions.merc_chance = 0.0
	Interactions.smith_chance = 0.0
	Interactions.plate_chance = 0.0
	FairyVisitor.force = 0
	Harvest.force = 0
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	var p := main.player
	p._iframes = 9999.0
	var c := p.global_position
	for it in main.interactions.items:
		it.queue_free()
	main.interactions.items.clear()
	var camp := MercCamp.new()
	camp.kind = "knight"
	main.interactions._add(camp, c + Vector2(-90, -45))
	main.interactions._add(Blacksmith.new(), c + Vector2(80, -45))
	var a := PressurePlate.new()
	var b := PressurePlate.new()
	b.color = "blue"
	a.other = b
	b.other = a
	main.interactions._add(a, c + Vector2(-40, 50))
	main.interactions._add(b, c + Vector2(40, 50))
	await _frames(2)
	a.press()
	for k in ["ranger", "wizard", "cleric"]:
		Companion.hire(main, k)
	for i in 3:
		var e := main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % ["dark_cleric", "pumpkin_dude", "pumpkin_dude"][i]), c + Vector2(130, 10 + 20 * i))
		e.hp = 1e5
		e.set_physics_process(false)
	await _frames(30)
	await _grab("res://production/qa/evidence/camp_0203.png")
	var h := Hatch.new()
	main.interactions._add(h, c + Vector2(0, 20))
	await _frames(2)
	main.cellar.enter()
	await create_timer(1.2).timeout
	for i in 120:
		if main.level_up.visible:
			main.level_up._pick(0)
		await _frames(1)
	await create_timer(0.6).timeout
	await _grab("res://production/qa/evidence/cellar_0203.png")
	quit()
