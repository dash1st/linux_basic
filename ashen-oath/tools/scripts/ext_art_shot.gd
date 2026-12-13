extends SceneTree
## 0x72 확장 그림 확인 (창 모드): 석상 골렘·역병 거인·심판자·그림자 암살자 + 잿빛 군주 자세 5가지
## godot --path . --resolution 960x540 -s res://tools/scripts/ext_art_shot.gd


func _initialize() -> void:
	GameState.records_path = "user://shot_records.cfg"
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	var p := main.player
	p._iframes = 9999.0
	p.visible = false
	var c := p.global_position
	var row := [["stone_golem", 1.0], ["plague_giant", 1.5], ["arbiter", 2.0], ["shadow_assassin", 1.4]]
	for i in row.size():
		var e := main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % row[i][0]), c + Vector2(-105 + 70 * i, -60))
		e.make_elite(1.0, 1.0, row[i][1])
		e.hp = 1e5
		e.set_physics_process(false)
	var row2 := ["hex_priest", "dark_mage", "skeleton_archer", "fallen_knight", "wolf", "ghost", "gnoll", "werewolf", "cave_bear",
		"skeleton", "goblin", "orc_warrior"]
	for i in row2.size():
		var e := main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % row2[i]), c + Vector2(-198 + 36 * i, 10))
		e.hp = 1e5
		e.set_physics_process(false)
	var poses := ["run", "ready", "strike", "roar", "cast", "smash"]
	for i in poses.size():
		var l := main.enemies.spawn(load("res://assets/data/enemies/ashen_lord.tres"), c + Vector2(-125 + 50 * i, 85))
		l.make_elite(1.0, 1.0, 1.8)
		l.hp = 1e5
		l.set_physics_process(false)
		l.sprite.sprite_frames = AshenLord.pose_frames()
		l.sprite.play(poses[i])
	await _frames(40)
	await RenderingServer.frame_post_draw
	var path := "res://production/qa/evidence/ext_art_0198.png"
	var shot := root.get_viewport().get_texture().get_image()
	var ok := shot.save_png(ProjectSettings.globalize_path(path)) == OK
	# 가운데 줄(작은 적들)을 4배로
	var vs := shot.get_size()
	var crop := shot.get_region(Rect2i(vs.x / 2 - 210 * vs.x / 480, vs.y / 2 - 22 * vs.y / 270, 420 * vs.x / 480, 40 * vs.y / 270))
	crop.resize(crop.get_width() * 4 * 480 / vs.x, crop.get_height() * 4 * 480 / vs.x, Image.INTERPOLATE_NEAREST)
	crop.save_png(ProjectSettings.globalize_path(path.replace(".png", "_row.png")))
	print(("ok: " if ok else "FAIL: ") + path)
	quit()
