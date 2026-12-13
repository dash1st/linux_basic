extends SceneTree
## 0.20.5 화면 확인: 새 아이콘 모음, 층 결과(패시브 수치), 같은 와이파이 화면
## godot --path . --resolution 960x540 -s res://tools/scripts/feedback_0205_shot.gd


func _initialize() -> void:
	_run.call_deferred()


func _shot(out: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
	print("saved ", out)


func _run() -> void:
	# 1) 아이콘 모음 (이름과 함께)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color("1a1620")
	bg.size = Vector2(480, 270)
	layer.add_child(bg)
	var rows := []
	for id in Registry.PASSIVES:
		rows.append([Registry.PASSIVES[id].icon, Registry.PASSIVES[id].display_name])
	for id in Registry.WEAPONS:
		rows.append([Registry.WEAPONS[id].icon, Registry.WEAPONS[id].display_name])
		if Evolutions.LIST.has(id):
			rows.append([Evolutions.icon_for(id, Registry.WEAPONS[id].icon), Evolutions.LIST[id][1]])
	for page in 2:
		for c in layer.get_children():
			if c != bg:
				c.queue_free()
		for j in 24:
			var i := page * 24 + j
			if i >= rows.size():
				break
			var x := 4 + (j % 4) * 120
			var y := 4 + (j / 4) * 44
			var t := TextureRect.new()
			t.texture = SpriteAtlas.texture(rows[i][0])
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.size = Vector2(40, 40)
			t.position = Vector2(x, y)
			layer.add_child(t)
			var l := UiKit.label(rows[i][1], 8, Color.WHITE)
			l.position = Vector2(x + 42, y + 14)
			layer.add_child(l)
		await _shot("res://production/qa/evidence/icons_0205_%d.png" % (page + 1))
	layer.queue_free()

	# 2) 층 결과 (패시브 여러 개)
	Terrain.props_enabled = false
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	for id in ["might", "might", "might", "focus", "focus", "vigor", "swift", "whetstone", "reach", "armor", "regen", "twin_ring"]:
		main.loadout.apply({kind = "passive", id = id})
	StageStatsScreen.force = true
	main.stage_stats.open_floor(1, StageStatsScreen.summary(main, true))
	await _shot("res://production/qa/evidence/stage_stats_0205.png")
	main.stage_stats.close()
	main.queue_free()
	await process_frame

	# 3) 같은 와이파이 화면
	var title: Node = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	title.selected = 0
	title.open_lobby()
	await _shot("res://production/qa/evidence/lan_lobby_0205.png")
	title._lobby._open_lan()
	title._lobby._lan_panel.set_code("279")
	await _shot("res://production/qa/evidence/lan_panel_0205.png")
	title._lobby._close_lan()
	title._lobby.host_lan()
	await _shot("res://production/qa/evidence/lan_host_0205.png")
	Net.inst.leave()
	quit()
