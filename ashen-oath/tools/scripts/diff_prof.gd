extends SceneTree
## 난이도별 무게 재기 (0.20.7): 실제 판(생성기 켬, 무기 여러 개 강화)을 난이도마다 돌려
## 프레임 시간·적 처리 시간·노드 종류별 수를 비교한다. 악몽부터 무거워지는 이유 찾기.
## 실행: godot --headless --fixed-fps 60 --path . -s res://tools/scripts/diff_prof.gd -- [난이도 0~4] [초]

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://diff_prof_records.cfg"
	_run.call_deferred()


func _count_nodes(n: Node, out: Dictionary) -> void:
	var k: String = n.get_script().get_global_name() if n.get_script() != null and n.get_script().get_global_name() != "" else n.get_class()
	out[k] = int(out.get(k, 0)) + 1
	for c in n.get_children():
		_count_nodes(c, out)


func _run() -> void:
	seed(7)
	var args := OS.get_cmdline_user_args()
	var level := int(args[0]) if args.size() > 0 else 2
	var seconds := float(args[1]) if args.size() > 1 else 40.0
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "diff_open", 4)
	cfg.set_value("meta", "difficulty", level)
	cfg.save(GameState.records_path)
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await physics_frame
	main.enemies.profiling = true
	var n_weap := int(args[2]) if args.size() > 2 else 6  # 무기가 세면 적이 다 죽어 상한까지 안 찬다
	for id in ["fireball", "holy_aura", "lightning", "frost_orbit", "throwing_axe", "dagger"].slice(0, n_weap):
		main.loadout.add_weapon(id)
		for k in 2:
			main.loadout.apply({"kind": "weapon_up", "id": id})
	main.spawner.elapsed = 300.0
	if args.has("nofx"):
		Fx.enabled = false
	var fill := args.has("fill")  # 적을 상한까지 채우고 안 죽게 (협동 4~5명·악몽처럼 늘 꽉 찬 상황)
	var cap_arg := args.find("cap")
	if cap_arg >= 0:
		main.enemies.cap = int(args[cap_arg + 1])
	if args.has("low"):
		Settings.low = true
		main.perf.apply_all()
		main.enemies.cap = mini(main.enemies.cap, Perf.LOW_CAP)
	if fill:
		for i in main.enemies.cap:
			main.spawner.spawn_one()
	print("난이도 %s, 적 상한 %d" % [Difficulty.label(), main.enemies.cap])
	var frames := int(seconds * 60)
	var tot := 0.0
	var worst := 0.0
	var prof := [0, 0, 0, 0]
	var win := 0.0
	var win_n := 0
	for i in frames:
		if main.level_up.visible:
			main.level_up._pick(randi() % 3)
		main.player.hp = main.player.max_hp()
		main.player._iframes = 1e9
		if fill:
			for e in main.enemies.enemies:
				e.hp = maxf(e.hp, 1e6)
			while main.enemies.count() < main.enemies.cap:
				main.spawner.spawn_one()
		main.floor_t = minf(main.floor_t, main.config.floor_time - 5.0)  # 보스 없이 웨이브만
		var t0 := Time.get_ticks_usec()
		await physics_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		tot += ms
		win += ms
		win_n += 1
		worst = maxf(worst, ms)
		for k in 4:
			prof[k] += main.enemies.prof[k]
		if (i + 1) % 600 == 0:
			var nodes := {}
			_count_nodes(main, nodes)
			var top := nodes.keys()
			top.sort_custom(func(a, b): return nodes[a] > nodes[b])
			var s := ""
			for k in top.slice(0, 9):
				s += "%s %d, " % [k, nodes[k]]
			print("  %3ds: 프레임 %.2fms, 적 %d, 노드 %d, 그리기 호출 %d, 그린 것 %d, fps %d | %s" % [(i + 1) / 60, win / win_n, main.enemies.count(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Engine.get_frames_per_second(), s])
			win = 0.0
			win_n = 0
	print("RESULT %s: 프레임 평균 %.2fms 최악 %.2fms | 적 처리 격자 %.2f 밀기 %.2f 이동 %.2f 공격 %.2f ms" % [Difficulty.label(), tot / frames, worst,
		prof[0] / 1000.0 / frames, prof[1] / 1000.0 / frames, prof[2] / 1000.0 / frames, prof[3] / 1000.0 / frames])
	if args.has("probe"):
		await _probe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	quit()


func _dc() -> int:
	await process_frame
	await process_frame
	await process_frame
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


## 하나씩 숨겨 보며 그리기 호출이 어디서 나오는지
func _probe() -> void:
	paused = true
	var base := await _dc()
	print("  [그리기 호출] 지금 %d" % base)
	var groups := {
		"적": func(n): return n is Enemy,
		"적 그림자만": func(n): return n is Sprite2D and n.get_parent() is Enemy and n != n.get_parent().sprite,
		"빛": func(n): return n is PointLight2D,
		"글자(Label)": func(n): return n is Label and not _in_ui(n),
		"적 투사체": func(n): return n is EnemyProjectile,
		"입자": func(n): return n is CPUParticles2D or n is GPUParticles2D,
		"UI(CanvasLayer)": func(n): return n is CanvasLayer,
		"바닥": func(n): return n is DungeonFloor,
	}
	for label in groups:
		var hidden := []
		_collect(main, groups[label], hidden)
		for n in hidden:
			if n is PointLight2D or n is CanvasLayer:
				n.visible = false
			else:
				n.visible = false
		var now := await _dc()
		print("  [그리기 호출] %s %d개 숨김 → %d (%+d)" % [label, hidden.size(), now, now - base])
		for n in hidden:
			n.visible = true
	paused = false


func _in_ui(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is CanvasLayer:
			return true
		p = p.get_parent()
	return false


func _collect(n: Node, f: Callable, out: Array) -> void:
	if f.call(n):
		out.append(n)
		return
	for c in n.get_children():
		_collect(c, f, out)
