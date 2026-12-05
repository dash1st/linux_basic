extends SceneTree
## 수치 점검용 시뮬레이션: 무적 플레이어가 카드를 무작위로 고르며 floor_time을 버틴 뒤, 보스를 잡는 데 걸리는 시간을 잰다.
## 플레이어는 천천히 원을 그리며 돌고(보석은 2초마다 모두 흡수 = 낙관적), 스킬은 쓰지 않는다 → 실제보다 조금 느린 쪽.
## 실행: godot --headless --fixed-fps 60 --path . -s res://tools/scripts/balance_sim.gd -- [knight|elementalist] [seed]

var main: Main


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.hero_id = args[0] if args.size() > 0 else "knight"
	seed(int(args[1]) if args.size() > 1 else 1)
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await physics_frame
	var p := main.player
	var c := main.dungeon.center()
	var t := 0.0
	var max_alive := 0
	var boss_t := -1.0
	var lv_at_boss := 0
	while t < main.config.floor_time + 240.0:
		if main.level_up.visible:
			main.level_up._pick(randi() % 3)
		p.hp = p.max_hp()
		p.global_position = c + Vector2.from_angle(t * 0.25) * 70.0
		if int(t * 60.0) % 120 == 0:
			main.gems.magnet_all()
		max_alive = maxi(max_alive, main.enemies.count())
		if main.boss != null and boss_t < 0.0:
			boss_t = t
			lv_at_boss = main.level
		if main.phase == Main.Phase.CLEARED:
			break
		await physics_frame
		t += 1.0 / 60.0
	var w := PackedStringArray()
	for id in main.loadout.weapons:
		w.append("%s%d" % [id, main.loadout.weapons[id].level])
	print("hero=%s  5분 레벨=%d  처치=%d  최대 동시=%d" % [GameState.hero_id, lv_at_boss, main.kills, max_alive])
	print("무기: %s" % ", ".join(w))
	if main.phase == Main.Phase.CLEARED:
		print("보스 처치 시간: %.1f초" % (t - boss_t))
	else:
		print("보스 못 잡음 (남은 체력 %.0f%%)" % (main.boss.hp_ratio() * 100.0 if is_instance_valid(main.boss) else -1.0))
	quit()
