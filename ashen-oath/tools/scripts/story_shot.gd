extends SceneTree
## 0.21 화면 확인: 이야기 그림 장면들, 인트로 화면, 타이틀 배경, 층 이야기 카드, 엔딩

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_story_shot.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _secs(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	Story.no_save = true
	# 1) 그림 장면 하나씩 (잠깐 움직인 뒤)
	var art := StoryArt.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.heroes = ["knight_m", "priest"]
	root.add_child(art)
	for sc in [["fall", 2.6], ["seal", 1.5], ["rise", 2.5], ["gate", 1.0], ["end_ember", 1.5], ["end_dawn", 2.0], ["end_heroes", 1.0]]:
		art.set_scene(sc[0])
		await _secs(sc[1])
		await _shot("st_" + sc[0])
	art.queue_free()
	# 2) 인트로 화면 (글 상자)
	var s := StoryScreen.play(root, Story.INTRO)
	await _secs(2.5)
	await _shot("st_intro_page")
	s.skip()
	await _secs(0.5)
	# 3) 타이틀 (인트로는 본 것으로)
	Story.no_save = false
	Story.mark("intro")
	Story.no_save = true
	var title: Node = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _secs(1.0)
	await _shot("st_title")
	title.queue_free()
	await process_frame
	# 4) 판 안: 층 이야기 카드
	Enemy.diff_speed = 0.0
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _secs(0.2)
	main.spawner.enabled = false
	main.player._iframes = 9999.0
	main.player.input_enabled = false
	await _secs(StoryDirector.DELAY + 0.9)
	await _shot("st_banner1")
	for k in [3, 6]:
		main.story.banner.queue_free() if is_instance_valid(main.story.banner) else null
		main.floor_num = k
		await _secs(StoryDirector.DELAY + 0.5)
		await _shot("st_banner%d" % k)
	quit()
