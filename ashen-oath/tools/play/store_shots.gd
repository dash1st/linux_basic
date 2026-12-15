extends SceneTree
## 구글 플레이 스토어 스크린샷 (1920x1080, 게임 화면 480x270을 4배로 또렷하게 키움) → production/store/screens/
## godot --path . --resolution 1920x1080 -s res://tools/play/store_shots.gd -- --touch   (휴대폰 터치 화면으로)

const OUT := "res://production/store/screens/"
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://store_shots_records.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	var cfg := ConfigFile.new()  # 처음 하는 사람 안내는 이미 본 것으로
	for id in Tutorial.HINTS:
		cfg.set_value("tutorial", id, true)
	cfg.save(GameState.records_path)
	RunSave.path = "user://store_shots_run.cfg"
	_run.call_deferred()


func _shot(name: String) -> void:
	if main != null and is_instance_valid(main):
		main.player._iframes = 0.0  # 무적 깜빡임으로 주인공이 안 보이지 않게
		main.player.sprite.visible = true
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png(OUT + name + ".png")
	print("saved ", name)
	if main != null and is_instance_valid(main):
		main.player._iframes = 99999.0


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _game(hero: String, fl: int = 1) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	GameState.hero_id = hero
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	if fl > 1:
		main._build_floor(fl)
		for i in 3:
			await physics_frame
	main.player._iframes = 99999.0
	main.player.input_enabled = false
	main.gems.process_mode = Node.PROCESS_MODE_DISABLED  # 레벨업 창이 끼어들지 않게


func _horde(ids: Array, n: int, r0: float, r1: float, center := Vector2.INF) -> void:
	var c := main.player.global_position if center == Vector2.INF else center
	for i in n:
		var d: EnemyDef = load("res://assets/data/enemies/%s.tres" % ids[i % ids.size()])
		var at := c + Vector2.from_angle(randf() * TAU) * randf_range(r0, r1)
		if main.dungeon.is_blocked(at, 6.0):
			continue
		var e := main.enemies.spawn(d, at)
		e.hp = 600.0
		e.spawn_hp = 600.0


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	seed(7)
	Interactions.gambler_chance = 0.0
	TreasureGoblin.chance = 0.0
	LevelUpScreen.auto_secs = 10.0
	BossRoom.auto_wait = 999.0

	# 1. 타이틀
	var title := (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _wait(1.2)
	await _shot("01_title")
	title.queue_free()
	await process_frame

	# 2. 방패기사 — 무리 한가운데, 무기 여럿
	await _game("knight")
	for w in ["throwing_axe", "war_hammer"]:
		main.loadout.add_weapon(w)
	_horde(["goblin", "skeleton", "orc_warrior", "imp", "big_zombie"], 45, 50, 200)
	await _wait(2.2)
	main.skills.try_use(1)
	await _wait(0.25)
	await _shot("02_knight_horde")

	# 3. 연금술사 — 화염방사기로 몰아가기
	await _game("alchemist", 3)
	_horde(["gnoll", "gnoll_scout", "shroom_small", "wolf"], 34, 30, 170)
	main.player.facing = Vector2.RIGHT
	await _wait(1.0)
	main.skills.try_use(0)
	await _wait(0.8)
	await _shot("03_alchemist_flame")
	await _wait(2.0)
	# 중력 붕괴
	_horde(["gnoll", "gnoll_brute", "shroom_normal"], 26, 60, 200)
	await _wait(0.3)
	main.skills.try_use(1)
	await _wait(1.25)
	await _shot("04_alchemist_gravity")

	# 5. 원소술사 — 유성우
	await _game("elementalist", 4)
	for w in ["lightning", "frost_orbit"]:
		main.loadout.add_weapon(w)
	_horde(["skeleton", "rot_zombie", "ghost", "skeleton_archer"], 40, 40, 210)
	await _wait(1.5)
	main.skills.add_rage(9999.0)
	main.skills.try_use(2)
	await _wait(0.7)
	await _shot("05_elementalist_meteor")

	# 6. 보스방
	await _game("shadow", 6)
	main.floor_t = main.config.floor_time
	for i in 60:
		await physics_frame
	main.boss_room.door.interact()
	for i in 200:
		if main.level_up.visible:
			main.level_up._pick(0)
		await process_frame
	main.player.global_position = main.boss.global_position + Vector2(0, 80)
	await _wait(1.6)
	await _shot("06_boss")

	# 7. 레벨업 카드
	await _game("cleric", 2)
	_horde(["goblin", "skeleton"], 20, 60, 180)
	await _wait(0.8)
	main.add_xp(main.config.xp_to_next(main.level) + 1.0)
	await _wait(0.6)
	await _shot("07_levelup")
	quit(0)
