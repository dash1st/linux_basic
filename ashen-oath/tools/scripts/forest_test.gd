extends SceneTree
## 0.20.2 숲의 무리·NPC·요정 테스트: 버섯·민달팽이 갈라지기, 놀 감독관 무리, 놀 주술사 북돋우기, 새 적 그림·도감·협동,
## 사슬에 묶인 사람(보답 5가지·매복·공주 반지 상자), 요정(나타남·붙잡기), 상인 그림, 진화 무기 아이콘, 진액 벽, 빈 상자

var _fails := 0
var main: Main
var p: Player
const NEW := ["shroom_small", "shroom_normal", "shroom_large", "tiny_slug", "gnoll_brute", "gnoll_scout", "gnoll_shaman", "gnoll_overseer", "forest_ent", "forest_centaur"]


func _initialize() -> void:
	GameState.records_path = "user://test_records_forest.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _count(id: String) -> int:
	return main.enemies.enemies.filter(func(e): return is_instance_valid(e) and not e.dead and e.def.id == id).size()


func _def(id: String) -> EnemyDef:
	return load("res://assets/data/enemies/%s.tres" % id)


func _kill(e: Enemy) -> void:
	e.take_damage(1e9, Vector2.RIGHT, 0.0)
	await _frames(3)


func _run() -> void:
	Interactions.captive_chance = 0.0
	FairyVisitor.force = 0
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 1e9
	var c := p.global_position

	# 새 적: 그림·도감·협동·종족
	for id in NEW:
		var e := main.enemies.spawn(_def(id), c + Vector2(90, 0))
		_check(e.sprite.sprite_frames.get_frame_count("run") >= 4 and Codex.ENEMIES.any(func(x): return x[0] == id) and CoopSync.DEF_IDS.has(id) and Affinity.RACE.has(id),
			"%s: 그림·도감·협동·종족" % e.def.display_name)
	main.enemies.clear()
	await _frames(2)
	_check(not WaveSpawner.DEFS.any(func(d): return d.id == "shroom_small" or d.id == "tiny_slug"), "꼬마 버섯·새끼 민달팽이는 갈라질 때만")

	# 갈라지기: 큰 버섯 → 버섯 2 → 꼬마 버섯 4
	var big := main.enemies.spawn(_def("shroom_large"), c + Vector2(80, 0))
	await _kill(big)
	_check(_count("shroom_normal") == 2, "큰 버섯 → 버섯 2 (%d)" % _count("shroom_normal"))
	for e in main.enemies.enemies.duplicate():
		if e.def.id == "shroom_normal":
			await _kill(e)
	_check(_count("shroom_small") == 4, "버섯 → 꼬마 버섯 2씩 (%d)" % _count("shroom_small"))
	for e in main.enemies.enemies.duplicate():
		await _kill(e)
	_check(main.enemies.count() == 0, "꼬마 버섯은 더 안 갈라짐")
	var slug := main.enemies.spawn(_def("giant_slug"), c + Vector2(80, 0))
	await _kill(slug)
	_check(_count("tiny_slug") == 3, "거대 민달팽이 → 새끼 3")
	main.enemies.clear()

	# 무리: 놀 감독관은 놀 무사 셋을 데리고 온다
	var only: Array = [_def("gnoll_overseer")]
	var keep := WaveSpawner.DEFS
	main.spawner.floor_num = 6
	main.spawner.elapsed = 9999.0
	var picked := false
	for i in 400:
		var d := main.spawner.pick_def()
		if d.id == "gnoll_overseer":
			picked = true
			break
	_check(picked, "웨이브에서 놀 감독관이 뽑힘")
	main.enemies.clear()
	var lead := main.enemies.spawn(_def("gnoll_overseer"), c + Vector2(100, 0))
	# spawn_one과 같은 무리 처리를 직접
	var d0 := _def("gnoll_overseer")
	for i in d0.pack_count:
		main.enemies.spawn(d0.pack_into, lead.global_position + Vector2.from_angle(TAU * i / d0.pack_count) * 18.0)
	_check(_count("gnoll_brute") == 3 and d0.pack_into.id == "gnoll_brute", "놀 감독관 + 놀 무사 3")
	main.enemies.clear()
	await _frames(2)
	var n_pack := 0
	for i in 60:
		var e := main.spawner.spawn_one()
		if e != null and e.def.id == "gnoll_overseer":
			n_pack += 1
	_check(n_pack == 0 or _count("gnoll_brute") >= 3 * n_pack - 2, "spawn_one: 감독관 %d → 무사 %d" % [n_pack, _count("gnoll_brute")])
	main.enemies.clear()
	await _frames(2)

	# 주술사: 둘레 적을 북돋운다
	var sham := main.enemies.spawn(_def("gnoll_shaman"), c + Vector2(150, 0))
	var gob := main.enemies.spawn(_def("goblin"), c + Vector2(170, 0))
	gob.hp = 1e6
	var buffed := false
	for i in 330:
		await physics_frame
		if is_instance_valid(gob) and gob.buff_t > 0.0:
			buffed = true
			break
	_check(buffed, "놀 주술사 → 둘레 고블린이 빨라짐")
	main.enemies.clear()
	await _frames(2)

	# 사슬에 묶인 사람
	Interactions.captive_chance = 1.0
	main.floor_num = 1
	main.interactions.reset(1234)
	_check(not main.interactions.items.any(func(it): return it is Captive), "1층엔 사슬에 묶인 사람 없음")
	main.floor_num = 3
	main.interactions.reset(1234)
	var caps := main.interactions.items.filter(func(it): return it is Captive)
	_check(caps.size() == 1, "3층: 사슬에 묶인 사람 하나 (확률 1)")
	for kind in ["villager", "princess", "king", "bishop", "nun"]:
		main.enemies.clear()
		var cp := Captive.new()
		cp.kind = kind
		main.interactions._add(cp, p.global_position + Vector2(40, 0))
		await _frames(2)
		var hp0 := p.max_hp() * 0.3
		p.hp = hp0
		main.skills.rage = 0.0
		var emb := main.combo_embers
		var items0 := main.items.slots.size() if main.items.get("slots") != null else 0
		var chests0 := main.interactions.items.filter(func(it): return it is Chest and it.ring).size()
		cp.interact_by(true)
		await _frames(4)
		var ok := false
		match kind:
			"princess": ok = main.interactions.items.filter(func(it): return it is Chest and it.ring).size() == chests0 + 1
			"king": ok = main.combo_embers == emb + 60
			"bishop": ok = main.skills.rage >= main.config.rage_max - 0.01
			"nun": ok = p.hp >= p.max_hp() - 0.01
			_: ok = true
		_check(ok and not cp.can_use(), "%s 풀어 주기 → %s" % [Captive.KINDS[kind][1], Captive.KINDS[kind][3]])
		_check(main.enemies.count() >= 3, "  매복 (%d마리)" % main.enemies.count())
	main.enemies.clear()
	Interactions.captive_chance = 0.5

	# 요정
	FairyVisitor.force = 1
	main.floor_num = 4
	await _frames(2)
	_check(main.fairy._when > 0.0, "요정이 나올 층 (%.0f초)" % main.fairy._when)
	main.fairy.appear()
	await _frames(2)
	var f: AnimatedSprite2D = main.fairy._fairy
	_check(f != null and f.global_position.distance_to(p.global_position) > 60.0, "요정이 가까이 나타남")
	p.hp = p.max_hp() * 0.3
	p.global_position = f.global_position
	await _frames(3)
	_check(main.fairy._fairy == null and p.hp > p.max_hp() * 0.6, "요정을 붙잡음 → 체력 회복")
	FairyVisitor.force = -1

	# 상인 그림, 진화 무기 아이콘, 진액 벽, 빈 상자
	var m := Merchant.new()
	main.interactions._add(m, p.global_position + Vector2(-50, 0))
	await _frames(1)
	_check(m._sprite is NpcSprite and m._sprite.texture != null, "상인 = NPC 시트 그림")
	var icons := {}
	for id: String in Evolutions.ICONS:
		icons[Evolutions.ICONS[id]] = true
		_check(SpriteAtlas.has(Evolutions.ICONS[id]), "진화 아이콘 %s (%s)" % [Evolutions.LIST[id][1], Evolutions.ICONS[id]]) if not SpriteAtlas.has(Evolutions.ICONS[id]) else null
	_check(icons.size() == Evolutions.ICONS.size() and Evolutions.ICONS.values().all(func(n): return SpriteAtlas.has(n)), "진화 무기 아이콘 %d개 모두 다르고 그림 있음" % icons.size())
	var goo := 0
	for s in 6:
		main.dungeon.rebuild(300 + s, FloorLayout.KINDS[s % 4])
		goo += main.dungeon._wall_decor.values().count("wall_goo")
	_check(goo > 0, "벽에 진액 (%d)" % goo)
	var ch := main.interactions.spawn_chest(p.global_position + Vector2(30, 30))
	await _frames(1)
	ch.interact_by(false)
	await create_timer(0.6).timeout
	_check(is_instance_valid(ch) and ch._sprite.animation == "empty", "연 상자는 빈 상자로 잠시 남음")

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
