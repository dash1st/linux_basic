extends SceneTree
## 0.20.3 테스트: 용병 야영지·동료 4종, 대장장이, 발판 → 사다리 → 숨은 지하실 (보관·되돌림·층 시간 멈춤),
## 타락한 사제(되살리기), 수확제(호박 머리 떼), 새 적 도감·협동

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
	GameState.records_path = "user://test_records_camp.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _def(id: String) -> EnemyDef:
	return load("res://assets/data/enemies/%s.tres" % id)


func _until(cond: Callable, limit: int) -> bool:
	for i in limit:
		if cond.call():
			return true
		if main.level_up.visible:
			main.level_up._pick(0)
		await physics_frame
	return cond.call()


func _companions() -> Array:
	return main.actors.get_children().filter(func(x): return x is Companion and not x.is_queued_for_deletion())


func _run() -> void:
	Interactions.captive_chance = 0.0
	Interactions.merc_chance = 0.0
	Interactions.smith_chance = 0.0
	Interactions.plate_chance = 0.0
	Interactions.merchant_chance = 0.0
	FairyVisitor.force = 0
	Harvest.force = 0
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 1e9
	var c := p.global_position

	# 새 적
	for id in ["dark_cleric", "pumpkin_dude"]:
		var e := main.enemies.spawn(_def(id), c + Vector2(90, 0))
		_check(e.sprite.sprite_frames.get_frame_count("run") >= 4 and Codex.ENEMIES.any(func(x): return x[0] == id) and CoopSync.DEF_IDS.has(id) and Affinity.RACE.has(id),
			"%s: 그림·도감·협동·종족" % e.def.display_name)
	_check(WaveSpawner.DEFS.any(func(d): return d.id == "dark_cleric") and not WaveSpawner.DEFS.any(func(d): return d.id == "pumpkin_dude"), "타락한 사제는 웨이브, 호박 머리는 수확제에만")
	main.enemies.clear()
	await _frames(2)

	# 용병 야영지
	Meta.add_embers(500)
	var camp := MercCamp.new()
	camp.kind = "ranger"
	main.interactions._add(camp, c + Vector2(40, 0))
	await _frames(1)
	var e0 := Meta.embers()
	camp.interact()
	await _frames(2)
	_check(Meta.embers() == e0 - 30 and _companions().size() == 1 and not camp.can_use(), "레인저 고용: 잿불 -30, 동료 1")
	var tgt := main.enemies.spawn(_def("goblin"), c + Vector2(120, 0))
	tgt.set_physics_process(false)
	_check(await _until(func(): return not is_instance_valid(tgt) or tgt.dead, 400), "레인저가 고블린을 쓰러뜨림")
	for k in ["knight", "wizard"]:
		Companion.hire(main, k)
		var t2 := main.enemies.spawn(_def("goblin"), c + Vector2(-100, 30))
		_check(await _until(func(): return not is_instance_valid(t2) or t2.dead, 500), "%s가 적을 쓰러뜨림" % Companion.KINDS[k][1])
	Companion.hire(main, "cleric")
	p.hp = p.max_hp() * 0.4
	var hp0 := p.hp
	await create_timer(3.4).timeout
	_check(p.hp > hp0, "성직자가 체력을 돌봄 (%.0f → %.0f)" % [hp0, p.hp])
	_check(_companions().size() == 4, "동료 4명")
	# 잿불 모자람
	var camp2 := MercCamp.new()
	camp2.kind = "wizard"
	main.interactions._add(camp2, c + Vector2(-40, 0))
	await _frames(1)
	Meta.add_embers(-Meta.embers())
	camp2.interact()
	await _frames(1)
	_check(camp2.can_use() and _companions().size() == 4, "잿불이 모자라면 고용 안 됨")

	# 대장장이
	Meta.add_embers(200)
	var smith := Blacksmith.new()
	main.interactions._add(smith, c + Vector2(0, 40))
	await _frames(1)
	var dmg0 := main.loadout.stats.damage_mult
	var em := Meta.embers()
	for i in 4:
		smith.interact()
	_check(is_equal_approx(main.loadout.stats.damage_mult, dmg0 + 0.3) and Meta.embers() == em - 140 and not smith.can_use(), "대장장이 3번: 피해 +30%%, 잿불 -140 (%.2f → %.2f)" % [dmg0, main.loadout.stats.damage_mult])

	# 층이 바뀌면 동료는 떠난다
	main._build_floor(2)
	await _frames(3)
	_check(_companions().is_empty(), "다음 층: 동료가 떠남")
	main.spawner.enabled = false

	# 배치 확률
	Interactions.merc_chance = 1.0
	Interactions.smith_chance = 1.0
	Interactions.plate_chance = 1.0
	main.floor_num = 3
	main.interactions.reset(4321)
	var its := main.interactions.items
	_check(its.any(func(x): return x is MercCamp) and its.any(func(x): return x is Blacksmith) and its.filter(func(x): return x is PressurePlate).size() == 2,
		"3층: 야영지·대장장이·발판 한 쌍 놓임")
	main.floor_num = 1
	main.interactions.reset(4321)
	_check(not main.interactions.items.any(func(x): return x is MercCamp or x is Blacksmith), "1층엔 야영지·대장장이 없음")
	main.floor_num = 2
	main.interactions.reset(4321)

	# 발판 → 사다리
	var plates: Array = main.interactions.items.filter(func(x): return x is PressurePlate)
	var a: PressurePlate = plates[0]
	var b: PressurePlate = plates[1]
	_check(a.other == b and a.global_position.distance_to(b.global_position) > 100.0, "발판 둘이 떨어져 있음 (%.0f)" % a.global_position.distance_to(b.global_position))
	p.global_position = a.global_position
	await _frames(3)
	_check(a.down_t > 0.0 and not main.interactions.items.any(func(x): return x is Hatch), "하나만 밟음 → 사다리 없음")
	a.down_t = 0.05
	await _frames(10)
	_check(a.down_t <= 0.0, "시간이 지나면 다시 올라옴")
	p.global_position = a.global_position + Vector2(30, 0)
	await _frames(2)
	p.global_position = a.global_position
	await _frames(2)
	p.global_position = b.global_position
	await _frames(3)
	var hatch: Hatch = null
	for it in main.interactions.items:
		if it is Hatch:
			hatch = it
	_check(hatch != null and a.solved and b.solved, "둘 다 눌림 → 사다리가 열림")

	# 지하실
	var before: Array = main.interactions.items.filter(func(x): return not x is Hatch and not x is PressurePlate)
	var layout0 := main.dungeon.layout
	main.floor_t = 30.0
	p.global_position = hatch.global_position
	hatch.interact()
	_check(await _until(func(): return main.cellar.inside and not main.cellar._moving, 120), "사다리 → 지하실")
	var ft := main.floor_t
	var chests: Array = main.interactions.items.filter(func(x): return x is Chest)
	_check(chests.size() == Cellar.CHESTS and main.interactions.items.any(func(x): return x is Hatch and x.up), "지하실: 상자 %d개 + 올라가는 사다리" % chests.size())
	_check(main.gems.gems.size() > 10 and main.enemies.count() == 0 and main.dungeon.layout == "arena", "보석이 가득, 적 없음")
	await create_timer(1.0).timeout
	_check(is_equal_approx(main.floor_t, ft), "지하실에선 층 시간이 멈춤")
	main.cellar._left = 0.05
	_check(await _until(func(): return not main.cellar.inside and not main.cellar._moving, 200), "시간이 다 되면 올라옴")
	_check(main.dungeon.layout == layout0 and before.all(func(x): return is_instance_valid(x) and main.interactions.items.has(x) and x.is_inside_tree()), "원래 층·물건 그대로 (%d개)" % before.size())
	# 0.20.18 다 쓴 사다리·풀린 발판은 사라짐 (올라온 뒤·도중에 들어온 사람이 헷갈리지 않게)
	_check(not main.interactions.items.any(func(x): return is_instance_valid(x) and (x is Hatch or x is PressurePlate)) \
		and not is_instance_valid(a) and not is_instance_valid(b), "다 쓴 지하실 입구·발판은 없어짐")

	# 타락한 사제: 죽은 적을 일으킨다
	main.enemies.clear()
	await _frames(2)
	var pr := main.enemies.spawn(_def("dark_cleric"), c + Vector2(160, 0))
	pr.set_physics_process(false)
	for i in 3:
		var g := main.enemies.spawn(_def("goblin"), c + Vector2(140, -20 + 20 * i))
		g.take_damage(1e9, Vector2.RIGHT, 0.0)
	await _frames(3)
	_check(await _until(func(): return main.enemies.enemies.filter(func(x): return x.def.id == "goblin").size() >= 2, 330), "타락한 사제가 고블린 둘을 일으킴")
	var rv: Array = main.enemies.enemies.filter(func(x): return is_instance_valid(x) and not x.dead and x.def.id == "goblin")
	_check(rv.size() >= 2 and rv.all(func(x): return x.has_meta("revived")), "되살아난 적 표시 (다시는 안 살아남) %d/%d" % [rv.filter(func(x): return x.has_meta("revived")).size(), rv.size()])
	main.enemies.clear()
	await _frames(2)

	# 수확제
	main.harvest.start()
	await _frames(2)
	var pk := main.enemies.enemies.filter(func(x): return x.def.id == "pumpkin_dude").size()
	_check(pk >= 8, "수확제: 호박 머리 %d마리" % pk)
	_check(Harvest.chance() > 0.0, "수확제 확률 %.2f" % Harvest.chance())

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
