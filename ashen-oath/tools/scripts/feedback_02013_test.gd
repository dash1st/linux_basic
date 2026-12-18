extends SceneTree
## 0.20.13 피드백 테스트:
## 1) 협동 다시 들어온 사람: 방장 물건 목록으로 맞춤 (연 상자 지움·엘리트 상자 만듦·층 만들기 전이면 기다렸다가)
## 2) 밀려도 벽 안으로 안 들어감, 벽 안에서 생길 상자는 트인 바닥으로
## 3) 피의 도박: 동료가 연 판에 끼기(굴리기)·나가기, 동료 결과 글자
## 4) 방패 밀치기: 뒤에서 쫓아오는 적도 친다
## 5) 판 이어하기: 저장 → 새 판에 되돌림 (층·레벨·카드·반지·아이템)
## 6) 보물 고블린: 도망·잡으면 보물·도둑의 반지(4번째 칸)·시간 지나면 도망

var _fails := 0
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_fb02013.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	RunSave.path = "user://test_run_save_02013.cfg"
	RunSave.clear()
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _new_main() -> void:
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	LevelUpScreen.auto_secs = 0.05


func _run() -> void:
	Terrain.props_enabled = false
	Interactions.gambler_chance = 0.0
	Interactions.mimic_chance = 0.0
	TreasureGoblin.chance = 0.0
	GameState.hero_id = "knight"
	await _new_main()
	var p := main.player
	var ints := main.interactions

	# ─ 1) 다시 들어온 사람 화면 맞추기 ─
	var chests: Array = ints.items.filter(func(it): return it is Chest)
	_check(chests.size() >= 2, "처음 상자 %d개" % chests.size())
	var opened: Chest = chests[0]
	opened.opened = true  # 방장 화면에서 이미 연 상자
	var elite := ints.spawn_chest(main.dungeon.center() + Vector2(40, 0))  # 판 중에 생긴 상자
	var rows := ints.sync_rows()
	var opened_id := opened.net_id
	var elite_id := elite.net_id
	ints.reset(main.config.arena_seed)  # 다시 들어온 화면: 시드로 새로 만듦
	_check(ints.find_id(elite_id) == null and ints.find_id(opened_id) != null and ints.find_id(opened_id).can_use(),
		"맞추기 전: 연 상자가 열 수 있게 남고, 엘리트 상자는 없음 (제보한 그 상태)")
	ints.apply_sync(main.floor_num, rows)
	await _frames(1)
	var o2 := ints.find_id(opened_id)
	_check(o2 == null or Interactions.is_spent(o2), "맞춘 뒤: 방장이 연 상자는 사라짐")
	_check(ints.find_id(elite_id) is Chest, "맞춘 뒤: 엘리트 상자가 같은 번호로 생김")
	# 층을 만들기 전에 받은 목록은 기다렸다가
	var rows2 := ints.sync_rows()
	ints.apply_sync(main.floor_num + 1, rows2)
	_check(ints._pending_sync.size() == 2, "다른 층 목록은 기다림")
	main.floor_num += 1
	ints.reset(main.config.arena_seed + 9)
	_check(ints._pending_sync.is_empty(), "층을 만든 뒤 바로 맞춤")
	main.floor_num -= 1
	ints.reset(main.config.arena_seed)

	# ─ 2) 벽 뚫기·벽 밖 상자 ─
	var d := main.dungeon
	var cy := d.center().y
	var free_x := -1.0
	for x in range(4, 400, 2):
		if not d.is_blocked(Vector2(x, cy), 8.0):
			free_x = x
			break
	_check(free_x > 0.0, "왼쪽 벽 옆 바닥 찾음 (x=%.0f)" % free_x)
	var gob: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	var e := main.enemies.spawn(gob, Vector2(free_x + 2.0, cy))
	e.stun(5.0)
	for i in 30:
		e.knock = Vector2(-3000, 0)
		await _frames(1)
	_check(is_instance_valid(e) and not d.is_wall(e.global_position), "세게 밀어도 벽 안으로 안 들어감 (%.0f, %.0f)" % [e.global_position.x, e.global_position.y])
	main.enemies.remove(e)
	var c := ints.spawn_chest(Vector2(-40, -40))
	_check(not d.is_blocked(c.position, 8.0), "맵 밖에서 생길 상자는 트인 바닥으로 (%.0f, %.0f)" % [c.position.x, c.position.y])

	# ─ 3) 운명의 주사위 (예전 피의 도박): 동료가 연 판 ─
	Interactions.gambler_chance = 1.0
	ints.reset(5151)
	Interactions.gambler_chance = 0.0
	var g: Gambler = null
	for it in ints.items:
		if it is Gambler:
			g = it
	_check(g != null, "도박사 있음")
	if g != null:
		g.interact_by(false)  # 혼자 판이라 창은 안 뜸 → 직접 띄워 본다
		_check(not g._join.visible, "혼자 판: 남이 연 창 없음")
		g._show_join(true)
		_check(g._join.visible and Gambler.panel_open, "동료가 열면 굴리기·나가기 창")
		var em0 := Meta.embers()
		Gambler.forced_dice = [6, 6]
		g.join()
		_check(not g._join.visible and not Gambler.panel_open, "굴리기 누르면 창 닫힘")
		await _wait(Gambler.ROLL_TIME + 0.2)
		_check(Meta.embers() == em0 + 500, "끼어서 굴린 내 몫 (잿불 +500)")
		g.join()
		_check(Meta.embers() == em0 + 500, "한 사람은 한 번만")
		g.show_remote("P2", 3, 4)
		_check(true, "동료 결과 글자 (오류 없음)")
		Gambler.forced_dice = []
	Interactions.gambler_chance = 1.0
	ints.reset(5252)
	Interactions.gambler_chance = 0.0
	for it in ints.items:
		if it is Gambler:
			g = it
	g.interact_by(false)
	g._show_join(true)
	var em1 := Meta.embers()
	g.leave()
	_check(not g._join.visible and not Gambler.panel_open, "나가기: 창 닫힘")
	if is_instance_valid(g):
		g.join()
	await _wait(Gambler.ROLL_TIME + 0.2)
	_check(Meta.embers() == em1 and (not is_instance_valid(g) or g._roll_t < 0.0), "나간 사람은 안 굴림")
	ints.reset(main.config.arena_seed)

	# ─ 4) 방패 밀치기 뒤쪽 ─
	var w: Weapon = main.loadout.weapons["shield_bash"]
	w.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var behind := main.enemies.spawn(gob, p.global_position + Vector2(-14, 0))
	behind.hp = 999.0
	behind.stun(3.0)
	await _frames(2)
	var hp0 := behind.hp
	w.fire()
	_check(behind.hp < hp0, "오른쪽을 보고 있어도 뒤(왼쪽)에서 쫓아온 적을 침 (%.0f → %.0f)" % [hp0, behind.hp])
	main.enemies.remove(behind)

	# ─ 6) 보물 고블린 (판 이어하기 전에 반지·아이템이 생기게) ─
	var tg: TreasureGoblin = main.get_node("TreasureGoblin")
	var g0 := tg.spawn(p.global_position + Vector2(60, 0))
	_check(g0 != null and g0.def.id == "treasure_goblin", "보물 고블린 생김")
	_check(g0.get_children().any(func(n): return n is TreasureGoblin.SackFx), "보물 자루 그림")
	var d0 := g0.global_position.distance_to(p.global_position)
	await _wait(1.0)
	var d1 := g0.global_position.distance_to(p.global_position)
	_check(d1 > d0 + 15.0, "사람에게서 도망 (%.0f → %.0f)" % [d0, d1])
	_check(main._marker_targets().any(func(m): return m[1] == TreasureGoblin.GOLD), "화면 가장자리 금빛 표시")
	for id in ["vampire", "echo", "thorns"]:
		main.rings.add(id)
	_check(main.rings.full(), "반지 3칸 가득")
	var em2 := Meta.embers()
	var items0 := 0
	for s in main.items.slots:
		items0 += int(s.get("n", 0))
	TreasureGoblin.forced_ring = 1.0
	g0.take_damage(99999.0)
	await _frames(3)
	TreasureGoblin.forced_ring = -1.0
	_check(main.rings.has("thief") and main.rings.owned.size() == 4, "도둑의 반지: 3칸이 차도 4번째로 (%s)" % str(main.rings.owned))
	_check(Meta.embers() > em2, "잿불 (%d → %d)" % [em2, Meta.embers()])
	var items1 := 0
	for s in main.items.slots:
		items1 += int(s.get("n", 0))
	_check(items1 > items0, "상점 아이템 (%d → %d)" % [items0, items1])
	main.rings.add("storm")
	_check(not main.rings.has("storm"), "일반 반지는 여전히 3개까지")
	var g1 := tg.spawn(p.global_position + Vector2(80, 0))
	g1.life_t = TreasureGoblin.LIFE + 1.0
	await _frames(3)
	_check(not is_instance_valid(g1) or g1.is_queued_for_deletion(), "시간이 지나면 도망쳐 사라짐")
	_check(main.enemies.enemies.filter(func(x): return is_instance_valid(x) and x.def.id == "treasure_goblin").is_empty(), "적 목록에서도 빠짐")
	TreasureGoblin.chance = 1.0
	tg._new_floor()
	_check(tg._at >= TreasureGoblin.APPEAR.x and tg._at <= TreasureGoblin.APPEAR.y, "확률 1이면 층 시간 %.0f초에 나옴" % tg._at)
	TreasureGoblin.chance = 0.0

	# ─ 5) 판 이어하기 ─
	RunSave.enabled = true
	main.loadout.apply({kind = "weapon_up", id = "shield_bash"})
	main.loadout.apply({kind = "passive", id = main.loadout.roll_choices(20).filter(func(x): return x.kind == "passive")[0].id})
	main.floor_num = 3
	main.level = 9
	main.kills = 77
	var weapons_lv: int = (main.loadout.weapons["shield_bash"] as Weapon).level
	var picks_n := main.loadout.picks.size()
	_check(RunSave.save(main), "저장")
	_check(RunSave.label().contains("3층") and RunSave.label().contains("Lv9"), "타이틀 단추 글자: " + RunSave.label())
	var data := RunSave.load_data()
	main.queue_free()
	await _frames(2)
	RunSave.pending = data
	await _new_main()
	await _frames(2)
	_check(main.floor_num == 3 and main.level == 9 and main.kills == 77, "층 3·Lv 9·처치 77 (%d·%d·%d)" % [main.floor_num, main.level, main.kills])
	_check(main.loadout.weapons.has("shield_bash") and (main.loadout.weapons["shield_bash"] as Weapon).level == weapons_lv, "무기 레벨 그대로 (%d)" % weapons_lv)
	_check(main.loadout.picks.size() == picks_n, "고른 카드 그대로 (%d)" % picks_n)
	_check(main.rings.has("thief") and main.rings.owned.size() == 4, "반지 그대로 %s" % str(main.rings.owned))
	var items2 := 0
	for s in main.items.slots:
		items2 += int(s.get("n", 0))
	_check(items2 == items1, "아이템 그대로 (%d)" % items2)
	_check(RunSave.pending.is_empty(), "한 번만 적용")
	main.won = true  # 쓰러짐과 같은 길 (불굴 부활이 끼어들지 않게 정복으로)
	for i in 4:
		await process_frame  # RunSave는 화면 프레임(_process)마다 본다
	_check(not RunSave.has_save(), "판이 끝나면(쓰러짐·정복) 저장 지움")
	RunSave.enabled = false

	RunSave.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
