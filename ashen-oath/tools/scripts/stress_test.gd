extends SceneTree
## 멈춤 찾기: 자동으로 오래 플레이하며 카드(실제 고르기 경로)·상자·반지·진화를 계속 겪고,
## "일시정지인데 아무 화면도 안 떠 있음" / "시간 배율이 오래 0에 가까움" 같은 멈춤 상태를 잡는다.
## 실행: godot --headless --fixed-fps 60 --path . -s res://tools/scripts/stress_test.gd -- [직업] [게임 초] [시드]

var main: Main
var _fails := 0


func _initialize() -> void:
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


## 화면에 뭔가 떠서 멈춘 게 정상인 상태인가
func _paused_ok() -> bool:
	return main.level_up.visible or main.game_over.visible or main.pause_menu.visible


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.hero_id = args[0] if args.size() > 0 else "knight"
	var seconds := float(args[1]) if args.size() > 1 else 400.0
	seed(int(args[2]) if args.size() > 2 else 1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	Meta.add_embers(5000)
	for u: Array in Meta.UPGRADES:
		while Meta.buy(u[0]):
			pass
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var p := main.player
	var frames := 0
	var stuck := 0
	var worst_stuck := 0
	var slow := 0
	var picks := 0
	var chests := 0
	var t0 := Time.get_ticks_msec()
	while main.elapsed < seconds and frames < int(seconds * 60 * 4):
		frames += 1
		p.hp = maxf(p.hp, p.max_hp() * 0.5)
		# 카드 화면: 사람처럼 잠깐 보다가 고른다 (가끔 다시 뽑기)
		if main.level_up.visible:
			if frames % 7 == 0:
				if main.level_up.rerolls > 0 and randf() < 0.3:
					main.level_up.reroll_requested.emit()
				else:
					var n: int = main.level_up._choices.size()
					main.level_up._pick(randi() % n)
					picks += 1
		elif paused and not _paused_ok():
			stuck += 1
			worst_stuck = maxi(worst_stuck, stuck)
			if stuck == 120:
				print("  !! 멈춤: paused=true 인데 화면 없음 (pending=%d bonus=%d ring=%d, %.0f초)" % [main._pending_levels, main._bonus_cards, main._ring_pending, main.elapsed])
		else:
			stuck = 0
		if Engine.time_scale < 0.2 and not paused:
			slow += 1
		# 가까운 상자는 열러 간다
		if not paused and frames % 30 == 0:
			for it in main.interactions.items:
				if is_instance_valid(it) and it is Chest and it.can_use():
					p.global_position = it.global_position + Vector2(6, 0)
					break
		if not paused and is_instance_valid(main.interactions.nearest) and main.interactions.nearest is Chest:
			if main.interactions.use_nearest():
				chests += 1
		# 보스·미니보스는 빨리 넘긴다 (멈춤 찾기가 목적)
		if is_instance_valid(main.boss) and not main.boss.dead and main.floor_t > main.config.floor_time + 20.0:
			if main.boss is Lich:
				for ph in (main.boss as Lich).alive_phylacteries():
					ph.take_damage(1e9)
			main.boss.take_damage(1e9)
		if main.phase == Main.Phase.CLEARED and not paused and main.floor_num < main.config.final_floor:
			for it in main.interactions.items:
				if is_instance_valid(it) and it is Stairs:
					p.global_position = it.global_position + Vector2(4, 0)
					main.interactions.use_nearest()
		if main.game_over.visible:
			break
		await physics_frame
	var real := (Time.get_ticks_msec() - t0) / 1000.0
	print("직업 %s: 게임 %.0f초, 층 %d, 레벨 %d, 카드 %d장, 상자 %d, 반지 %s, 진화 %s, 실제 %.0f초" % [
		GameState.hero_id, main.elapsed, main.floor_num, main.level, picks, chests, main.rings.owned,
		main.loadout.weapons.values().filter(func(w): return w.evolved).map(func(w): return w.def.id), real])
	_check(worst_stuck < 120, "화면 없이 멈춘 상태 없음 (최장 %d프레임)" % worst_stuck)
	_check(slow < 600, "시간이 오래 거의 멈추지 않음 (%d프레임)" % slow)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
