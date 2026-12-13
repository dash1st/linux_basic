extends SceneTree
## 0.19 Phase 4 화면 확인 (창 모드): 타이틀 카드 6장, 레인저·연금술사 무기와 궁극기
## godot --path . --resolution 960x540 -s res://tools/scripts/class_shot.gd


func _initialize() -> void:
	GameState.records_path = "user://shot_records.cfg"
	_run.call_deferred()


func _grab(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _hero(id: String, weps: Array, ult_wait: int, shot: String, shot2: String) -> void:
	GameState.hero_id = id
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	main.player._iframes = 9999.0
	for w in weps:
		main.loadout.add_weapon(w)
	var gob := load("res://assets/data/enemies/goblin.tres")
	for k in 14:
		var e := main.enemies.spawn(gob, main.player.global_position + Vector2.from_angle(TAU * k / 14.0) * randf_range(50.0, 110.0))
		e.hp = 1e5
	await _frames(100)
	await _grab(shot)
	main.skills.add_rage(9999.0)
	main.skills.try_use(2)
	await _frames(ult_wait)
	await _grab(shot2)
	main.queue_free()
	await _frames(2)


func _run() -> void:
	Meta.add_embers(2000)
	Meta.unlock_hero("ranger")
	Meta.unlock_hero("alchemist")
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(5)
	title._select(4)
	await _frames(5)
	await _grab("res://production/qa/evidence/title_019.png")
	title.queue_free()
	await _frames(2)
	await _hero("ranger", ["snare", "volley"], 60, "res://production/qa/evidence/ranger_019.png", "res://production/qa/evidence/ranger_ult_019.png")
	await _hero("alchemist", ["acid_flask", "elixir"], 12, "res://production/qa/evidence/alchemist_019.png", "res://production/qa/evidence/alchemist_ult_019.png")
	print("saved")
	quit()
