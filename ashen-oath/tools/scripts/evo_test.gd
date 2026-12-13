extends SceneTree
## M10 테스트: 무기 진화 7종 — 조건(최대 레벨 + 짝 패시브), 카드 맨 앞, 배율 적용, 이름, 다시 안 나옴, 진화 뒤에도 적을 맞힘.
## 실행: godot --headless --path . -s res://tools/scripts/evo_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m10-evo.png  (창 모드)

var _fails := 0
var main: Main
var p: Player
var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		if main.level_up.visible:
			main.level_up._pick(0)
		await physics_frame
	return cond.call()


func _until_real(cond: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		if main.level_up.visible:
			main.level_up._pick(0)
		await create_timer(0.02, true, false, true).timeout
		t += 0.02
	return cond.call()


func _start() -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player


func _max(id: String) -> Weapon:
	var w: Weapon = main.loadout.weapons[id] if main.loadout.weapons.has(id) else main.loadout.add_weapon(id)
	w.level = w.def.max_level
	return w


func _run() -> void:
	await _start()
	# 1) 조건
	var bash := _max("shield_bash")
	_check(Evolutions.available(main.loadout).is_empty(), "패시브 없으면 진화 없음")
	main.loadout.apply({"kind": "passive", "id": "armor"})
	var evos := Evolutions.available(main.loadout)
	_check(evos.size() == 1 and evos[0].title == "성채 방패", "최대 레벨 + 철갑 → 성채 방패")
	bash.level = bash.def.max_level - 1
	_check(Evolutions.available(main.loadout).is_empty(), "최대 레벨 아니면 진화 없음")
	bash.level = bash.def.max_level
	var choices := main.loadout.roll_choices(3)
	_check(choices.size() == 3 and choices[0].kind == "evolve", "레벨업 카드 맨 앞에 진화")

	# 진화 짝 안내: 최대 레벨이 되는 카드 설명
	await _start()
	var ax := main.loadout.add_weapon("throwing_axe")
	ax.level = ax.def.max_level - 1
	var hint := false
	for i in 40:
		for c in main.loadout.roll_choices(3):
			if c.kind == "weapon_up" and c.id == "throwing_axe" and c.desc.contains("있으면 진화"):
				hint = true
	_check(hint, "최대 레벨 카드에 진화 짝 안내")
	await _start()
	bash = _max("shield_bash")
	main.loadout.apply({"kind": "passive", "id": "armor"})
	choices = main.loadout.roll_choices(3)

	# 2) 적용
	var d0 := bash.damage()
	var a0 := bash.area()
	var c0 := bash.cooldown()
	main.loadout.apply(choices[0])
	_check(bash.evolved and bash.display_name() == "성채 방패", "진화: 이름 " + bash.display_name())
	_check(is_equal_approx(bash.damage(), d0 * 2.0) and is_equal_approx(bash.area(), a0 * 1.4) and is_equal_approx(bash.cooldown(), c0 * 0.7), "배율: 피해 x2, 범위 x1.4, 재사용 x0.7")
	_check(Evolutions.available(main.loadout).is_empty() and not main.loadout.roll_choices(3).any(func(c): return c.kind == "evolve"), "진화는 한 번만")
	await process_frame
	var star := main.hud._slots.find_children("*", "Label", true, false).any(func(l): return l.text == "★")
	_check(star, "HUD 무기 칸에 ★")

	# 3) 7종 모두 진화 + 진화 뒤에도 공격
	var names := []
	for id: String in Evolutions.LIST:
		await _start()
		for w in main.loadout.weapons.values():
			(w as Weapon).set_physics_process(false)
		var w := _max(id)
		main.loadout.apply({"kind": "passive", "id": Evolutions.passive_for(id)})
		var ev := Evolutions.available(main.loadout)
		if ev.is_empty():
			_check(false, "%s 진화 카드 없음" % id)
			continue
		main.loadout.apply(ev[0])
		names.append(w.display_name())
		w.set_physics_process(true)
		# 서리 고리는 고리 반경(진화하면 넓어짐) 위에 둔다
		var t := main.enemies.spawn(orc, p.global_position + (Vector2(30, -2) if id != "frost_orbit" else Vector2(w.area(), 6)))
		t.stun(30.0)
		t.hp = 1e6
		var hit := await _until(func(): return t.hp < 1e6, 240)
		_check(w.evolved and hit, "%s → %s: 적에게 피해" % [w.def.display_name, w.display_name()])
	_check(names.size() == Evolutions.LIST.size(), "진화 %d종" % names.size() + ": %s" % ", ".join(names))

	# 4) 무한 모드: 마지막 층(6층) 정복 → 더 깊이 → 7층 → 쓰러짐
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	await _start()
	var last := main.config.final_floor
	main._build_floor(last)
	main.spawner.enabled = false
	main.start_boss().take_damage(1e9)
	var won := await _until_real(func(): return main.game_over.visible, 6.0)
	var em_win := Meta.embers()
	var cont_btn := main.game_over.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("더 깊이"))
	_check(won and main.game_over.victory and cont_btn, "정복 화면에 '더 깊이' 버튼")
	_check(GameState.record("knight")["runs"] == 1 and GameState.record("knight")["wins"] == 1, "정복 기록 1회")
	main.game_over.continue_requested.emit()
	var down := await _until_real(func(): return main.floor_num == last + 1 and main.player.input_enabled, 4.0)
	_check(main.level_up.visible and main.level_up._choices[0].kind == "oath", "%d층도 잿빛 서약" % (last + 1))
	main.level_up._pick(2)  # 거절
	_check(down and main.endless and not paused and not main.game_over.visible, "%d층으로 (무한 모드)" % (last + 1))
	_check(is_equal_approx(main.enemies.hp_mult, 1.0 + main.config.floor_hp_scale * last), "%d층 적 체력 x%.1f" % [last + 1, main.enemies.hp_mult])
	main.player.hurt(1e9)
	var over := await _until_real(func(): return main.game_over.visible, 4.0)
	var heads := main.game_over.find_children("*", "Label", true, false).map(func(l): return l.text)
	_check(over and heads.has("더 깊은 곳에서 쓰러졌다"), "무한 모드에서 쓰러짐 화면")
	var rec := GameState.record("knight")
	_check(rec["runs"] == 1 and rec["best_floor"] == last + 1 and rec["cleared"], "판 수는 그대로, 최고 %d층·정복 유지" % (last + 1))
	_check(GameState.record_text("knight") == "정복 1회 · 최고 %d층" % (last + 1), "기록 글자: " + GameState.record_text("knight"))
	_check(Meta.embers() >= em_win and main.embers_gained == Meta.embers(), "잿불은 정복 때 받은 만큼 빼고 추가 (총 %d)" % Meta.embers())
	paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))

	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await _screenshot(args[si + 1])

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)


func _screenshot(path: String) -> void:
	await _start()
	_max("shield_bash")
	_max("holy_aura")
	_max("lightning")
	main.loadout.apply({"kind": "passive", "id": "regen"})
	main.loadout.apply({"kind": "passive", "id": "fury"})
	main.loadout.apply(Evolutions.available(main.loadout)[0])  # 성역 또는 천둥 심판
	main.loadout.apply({"kind": "passive", "id": "armor"})
	main.spawner.enabled = true
	main.spawner.elapsed = 200.0
	for i in 60:
		main.spawner.spawn_one()
	for i in 90:
		if main.level_up.visible:
			main.level_up._pick(1)
		p.hp = p.max_hp()
		await physics_frame
	await _save(path.replace("evo", "evo-battle"))
	main.add_xp(main.config.xp_to_next(main.level))
	for i in 3:
		await process_frame
	await _save(path)
	paused = false
