extends SceneTree
## 성능 점검: 적 max_enemies마리 + 무기 여러 개 + 보스 상황에서 물리·처리 시간(ms)을 잰다.
## 실행: godot --headless --fixed-fps 60 --path . -s res://tools/scripts/perf_test.gd
## 프레임 시간은 이 PC 상태에 따라 ±5ms 흔들려 참고용. 안정적인 기준은 polish_test의 "적 처리 시간"(< 10ms).

var main: Main
## 적이 죽지 않게 (적 수를 고정해 비교)
var immortal := false
var no_weapons := false
var _prof := [0, 0, 0, 0]


func _initialize() -> void:
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _measure(label: String, frames: int) -> float:
	var total := 0.0
	var worst := 0.0
	for i in frames:
		if main.level_up.visible:
			main.level_up._pick(randi() % 3)
		main.player.hp = main.player.max_hp()
		if immortal:
			for e in main.enemies.enemies:
				e.hp = 1e9
		var t0 := Time.get_ticks_usec()
		await physics_frame
		# 벽시계로 한 프레임 (--fixed-fps라 쉬지 않고 돈다)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		total += ms
		worst = maxf(worst, ms)
		for k in 4:
			_prof[k] += main.enemies.prof[k]
	var avg := total / frames
	print("  적 처리 평균(ms): 격자 %.2f, 밀어내기 %.2f, 이동 %.2f, 공격 %.2f" % [_prof[0] / 1000.0 / frames, _prof[1] / 1000.0 / frames, _prof[2] / 1000.0 / frames, _prof[3] / 1000.0 / frames])
	_prof = [0, 0, 0, 0]
	print("%s: 프레임 평균 %.2f ms, 최악 %.2f ms, 적 %d, 노드 %d" % [label, avg, worst, main.enemies.count(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	return avg


func _run() -> void:
	seed(3)
	var args := OS.get_cmdline_user_args()
	if args.has("--no-fx"):
		Fx.enabled = false
	if args.has("--no-sfx"):
		Sfx.muted = true
	no_weapons = args.has("--no-weapons")
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await physics_frame
	main.enemies.profiling = true
	for id in ([] if no_weapons else ["fireball", "holy_aura", "lightning", "frost_orbit", "throwing_axe", "dagger"]):
		var w := main.loadout.add_weapon(id)
		for k in 4:
			main.loadout.apply({"kind": "weapon_up", "id": id})
	if no_weapons:
		for w in main.loadout.weapons.values():
			w.set_physics_process(false)
	main.spawner.elapsed = 360.0
	main.spawner.enabled = false
	await _measure("시작 (적 거의 없음)", 60)
	immortal = true
	for i in main.config.max_enemies:
		main.spawner.spawn_one()
	var a := await _measure("적 %d마리(안 죽음) + 무기 6개" % main.config.max_enemies, 300)
	immortal = false
	main.floor_t = main.config.floor_time - 0.01
	await physics_frame
	var b := await _measure("+ 보스전", 300)
	print("RESULT: %s (최대 평균 %.2f ms)" % ["PASS" if maxf(a, b) < 8.0 else "SLOW", maxf(a, b)])
	quit()
