extends SceneTree
## 0.21.1 점검 16번 측정 (스위트 밖, 수치 바꿀 때 돌려 보기): godot --headless --fixed-fps 60 --path . -s res://tools/scripts/frenzy_sim.gd
## 성직자 사슬·창(만렙)이 보스 하나에 8초 동안 주는 피해 — 평소 vs 요정 광폭
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_frenzy.cfg"
	_run.call_deferred()


func _measure(frenzy: bool) -> float:
	GameState.hero_id = "cleric"
	if main != null:
		main.queue_free()
		await process_frame
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	main.player._iframes = 1e9
	main.player.input_enabled = false
	for id in ["holy_chain", "holy_lance"]:
		var w: Weapon = main.loadout.weapons[id] if main.loadout.weapons.has(id) else main.loadout.add_weapon(id)
		w.level = w.def.max_level
	main._build_floor(6)
	for i in 2:
		await physics_frame
	var b := main.start_boss(main.player.global_position + Vector2(80, 0))
	print("보스 체력 ", b.hp, " ", b.boss_name)
	b.set_physics_process(false)
	b.hp = 1e9
	b.max_hp_value = 1e9
	var start := b.hp
	if frenzy:
		main.fairy.start_frenzy()
	for i in 480:
		b.global_position = main.player.global_position + Vector2(80, 0)
		if frenzy:
			FairyVisitor.frenzy = maxf(FairyVisitor.frenzy, 1.0)
		await physics_frame
	return start - b.hp


func _run() -> void:
	var normal := await _measure(false)
	var fr := await _measure(true)
	print("보스 8초 피해: 평소 %.0f / 광폭 %.0f (x%.1f)" % [normal, fr, fr / maxf(normal, 1.0)])
	quit()
