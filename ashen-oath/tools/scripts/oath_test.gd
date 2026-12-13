extends SceneTree
## 0.18 Phase 3 테스트: 잿빛 서약 (1층 없음, 2층 진입 시 화면·멈춤, 고르면 적용·재개, 다음 층에 풀림 + 잿불, 거절,
## 7종 모두 적용 → 해제하면 능력치 원래대로), 갈래 특수 (패링·스킬 때 즉시 발동), 상성 완충 (패링 뒤 3초 불리 무시)

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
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
		await process_frame
	return cond.call()


func _snap() -> Array:
	var s := main.stats
	return [s.damage_mult, s.taken_mult, s.max_hp_bonus, s.cooldown_mult, s.xp_mult, s.heal_mult, s.crit_chance, s.move_mult, s.area_mult, s.rage_mult, s.amount_bonus]


func _same(a: Array, b: Array) -> bool:
	for i in a.size():
		if absf(float(a[i]) - float(b[i])) > 0.0001:
			return false
	return true


func _go_next() -> void:
	main.phase = Main.Phase.CLEARED
	main.next_floor()
	await _until(func(): return main.level_up.visible, 200)


func _pick_id(id: String) -> void:
	for i in main.level_up._choices.size():
		if main.level_up._choices[i].id == id:
			main.level_up._pick(i)
			return
	main.level_up._pick(0)


func _run() -> void:
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	_check(not main.level_up.visible and main.oath.active == "", "1층: 서약 없음")

	# 2층: 서약 화면
	await _go_next()
	var ch: Array = main.level_up._choices
	_check(main.floor_num == 2 and main.level_up.visible and paused, "2층 들어서면 서약 화면 + 멈춤")
	_check(ch.size() == 3 and ch[0].kind == "oath" and ch[2].id == "", "서약 2개 + 거절 (%s / %s)" % [ch[0].title, ch[1].title])
	# 피의 서약을 강제로 넣어 고르기
	main.level_up._choices[0] = {kind = "oath", id = "blood", title = "피의 서약", desc = "", icon = "skull"}
	var base := _snap()
	_pick_id("blood")
	await _frames(2)
	_check(not paused and main.oath.active == "blood", "고르면 재개 + 서약 적용")
	_check(is_equal_approx(main.stats.damage_mult, base[0] + 0.3) and is_equal_approx(main.stats.taken_mult, 1.3), "피의 서약: 주는 피해 +30%, 받는 피해 +30%")
	p._iframes = 0.0
	p.hp = p.max_hp()
	p.hurt(10.0)
	_check(is_equal_approx(p.max_hp() - p.hp, 13.0 * p.hero.damage_taken), "받는 피해 10 → %.1f" % (p.max_hp() - p.hp))
	_check(main.oath._label.visible, "HUD에 서약 표시")

	# 3층: 풀리고 잿불, 거절
	await _go_next()
	_check(_same(_snap(), base) and main.oath.kept == 1 and main.oath.embers == OathEvent.EMBERS, "다음 층: 서약 풀림 + 지킨 잿불 +%d" % main.oath.embers)
	_pick_id("")
	await _frames(2)
	_check(main.oath.active == "" and not paused and not main.oath._label.visible, "거절하면 아무 일 없음")

	# 7종 모두: 적용 → 해제하면 원래대로
	var all_ok := true
	for id in OathEvent.LIST:
		var b0 := _snap()
		main.oath.apply(id)
		var changed := not _same(_snap(), b0)
		main.oath.clear(false)
		if not changed or not _same(_snap(), b0):
			all_ok = false
			print("  문제: ", id)
	_check(all_ok, "서약 %d종: 효과가 붙고, 풀면 원래대로" % OathEvent.LIST.size())
	main.oath.apply("glass")
	_check(p.hp <= p.max_hp() and is_equal_approx(p.max_hp(), p.hero.max_hp * 0.75), "유리 심장: 최대 체력 -25%")
	main.oath.clear(false)

	# 레벨업이 밀려 있으면 서약 뒤에 이어서
	main.add_xp(main.config.xp_to_next(main.level) * 0.0)
	main._pending_levels = 1
	main.oath.offer(4)
	_pick_id("")
	await _until(func(): return main.level_up.visible and main.level_up._choices[0].kind != "oath", 60)
	_check(main.level_up.visible and main.level_up._choices[0].kind != "oath", "서약 뒤 밀린 레벨업 카드")
	main.level_up._pick(0)
	await _frames(2)

	# 갈래 특수: 대도끼 (패링 때 즉시), 연발 (스킬 때 즉시)
	for e in main.enemies.enemies.duplicate():
		main.enemies.remove(e)
	for i in 4:
		var d := main.enemies.spawn(load("res://assets/data/enemies/orc_warrior.tres"), p.global_position + Vector2(60 + i * 10, 0))
		d.hp = 1e6
		d.stun(99.0)
	main.loadout.add_weapon("throwing_axe")
	var axe: Weapon = main.loadout.weapons["throwing_axe"]
	axe.choose_branch(1, WeaponTree.LIST["throwing_axe"][1])
	axe._timer = 99.0
	var n0 := axe.world.get_child_count()
	ParryFeedback.play(main, null)
	await _frames(1)
	_check(axe.world.get_child_count() > n0, "대도끼: 패링 성공 → 즉시 투척")
	main.loadout.add_weapon("fireball")
	var fb: Weapon = main.loadout.weapons["fireball"]
	fb.choose_branch(1, WeaponTree.LIST["fireball"][1])
	fb._timer = 99.0
	await _frames(1)
	var n1 := fb.world.get_child_count()
	main.skills.skills[1].cd = 0.0
	_check(main.skills.try_use(1), "스킬 사용")
	await _frames(1)
	_check(fb.world.get_child_count() > n1, "연발: 스킬 쓰면 즉시 화염구")
	var plain := 0
	for wid in WeaponTree.LIST:
		for b: Array in WeaponTree.LIST[wid]:
			if b[6] == "":
				plain += 1
	_check(plain == 0, "모든 갈래에 특수 효과 (숫자만 있는 갈래 %d개)" % plain)

	# 상성 완충: 방패기사(물리)는 갑옷에 약함 → 패링 뒤 3초 x1.0
	Affinity.break_until = 0
	_check(is_equal_approx(Affinity.mult_race("knight", "armored"), Affinity.WEAK), "평소 갑옷에 불리 x%.1f" % Affinity.WEAK)
	ParryFeedback.play(main, null)
	_check(Affinity.mult_race("knight", "armored") == 1.0 and Affinity.mult_race("knight", "beast") == Affinity.STRONG, "패링 뒤 불리 무시 (유리는 그대로)")
	Affinity.break_until = Time.get_ticks_msec() + 100
	await create_timer(0.2, true, false, true).timeout
	_check(is_equal_approx(Affinity.mult_race("knight", "armored"), Affinity.WEAK), "시간이 지나면 다시 불리")

	Engine.time_scale = 1.0
	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
