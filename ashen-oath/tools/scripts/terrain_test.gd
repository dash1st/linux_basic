extends SceneTree
## 0.19 Phase 2 테스트: 층 모양 4가지(이어짐·가운데 비움·같은 시드 같은 모양·층마다 다름), 길 찾기(회랑 구석의 적이 찾아옴),
## 폭발 통(연쇄·지형 피해·자동 조준 제외·처치로 안 셈), 금 간 기둥(쓰러져 줄의 적 기절), 용암, 낭떠러지(떨어짐·떠다니는 적은 안 떨어짐)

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


func _connected(g: PackedByteArray, w: int, h: int) -> bool:
	var total := 0
	for c in g:
		if c == FloorLayout.FLOOR or c == FloorLayout.LAVA:
			total += 1
	var seen := {}
	var st := [Vector2i(w / 2, h / 2)]
	seen[st[0]] = true
	while not st.is_empty():
		var c: Vector2i = st.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen.has(n):
				continue
			var v := g[n.y * w + n.x]
			if v == FloorLayout.FLOOR or v == FloorLayout.LAVA:
				seen[n] = true
				st.append(n)
	return seen.size() == total


func _layout(kind: String, seed_value: int) -> void:
	main.enemies.clear()
	main.dungeon.rebuild(seed_value, kind)
	main.terrain.populate(seed_value)
	p.global_position = main.dungeon.center()
	await _frames(2)


func _foe(id: String, pos: Vector2) -> Enemy:
	return main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % id), pos)


func _run() -> void:
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	p = main.player
	p._iframes = 9999.0
	var W := main.dungeon.tiles.x
	var H := main.dungeon.tiles.y
	_check(W * H >= 80 * 60 * 1.5, "맵이 넓어짐 (%dx%d)" % [W, H])

	# 모양 4가지 (0.19.5: 크기가 모양마다 다름, 동굴이 가장 넓음)
	var base_t := main.config.arena_tiles
	_check(FloorLayout.size_for("cave", base_t).x * FloorLayout.size_for("cave", base_t).y > base_t.x * base_t.y * 2.5, "동굴은 훨씬 넓음 (%s)" % FloorLayout.size_for("cave", base_t))
	for kind in FloorLayout.KINDS:
		W = FloorLayout.size_for(kind, base_t).x
		H = FloorLayout.size_for(kind, base_t).y
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		var g := FloorLayout.generate(kind, W, H, rng)
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 4242
		var floor_n := 0
		var counts := [0, 0, 0, 0]
		for c in g:
			counts[c] += 1
		_check(_connected(g, W, H), "%s: 모든 바닥이 이어짐" % kind)
		_check(g[(H / 2) * W + W / 2] == FloorLayout.FLOOR and g[(H / 2) * W + W / 2 + 5] == FloorLayout.FLOOR, "%s: 가운데 비움" % kind)
		_check(g == FloorLayout.generate(kind, W, H, rng2), "%s: 같은 시드 같은 모양 (협동)" % kind)
		# 랜덤: 시드가 다르면 모양이 다르고, 그래도 늘 다 이어짐
		var all_linked := true
		var distinct := {}
		for sd in [11, 222, 3333, 44444, 555555]:
			var r3 := RandomNumberGenerator.new()
			r3.seed = sd
			var g3 := FloorLayout.generate(kind, W, H, r3)
			distinct[g3.hex_encode().md5_text()] = true
			all_linked = all_linked and _connected(g3, W, H)
		_check(all_linked and distinct.size() == 5, "%s: 시드 5개 모두 다른 모양, 모두 이어짐" % kind)
		_check(counts[0] + counts[3] > W * H * (0.25 if kind == "islands" else 0.3), "%s: 바닥 %d%%, 벽 %d%%, 낭떠러지 %d%%, 용암 %d칸" % [kind, counts[0] * 100 / (W * H), counts[1] * 100 / (W * H), counts[2] * 100 / (W * H), counts[3]])
		if kind == "islands":
			_check(counts[2] > W * H * 0.3, "섬: 낭떠러지가 많음")
		elif kind != "hall":
			_check(counts[1] > W * H * 0.1, "%s: 벽이 있음" % kind)
	var seen := {}
	var prev := ""
	var differ := true
	for n in range(1, 14):
		var k := FloorLayout.kind_for(n, main.config.arena_seed + n * 1000)
		seen[k] = true
		if n == 1:
			_check(k == "hall", "1층은 넓은 홀")
		elif k == prev:
			differ = false
		prev = k
	_check(seen.size() == 4 and differ, "층마다 모양이 바뀜 (%d가지, 연속 같은 모양 없음)" % seen.size())

	# 길 찾기: 미궁 방에서 벽 너머 먼 방의 적이 찾아옴
	await _layout("rooms", 9001)
	_check(main.enemies.flow != null, "미궁 방: 길 찾기 켜짐")
	var start := Vector2.INF
	var cc := main.dungeon.center()
	await _frames(25)  # 길 지도가 한 번 만들어지게
	var fl := main.enemies.flow
	for y in main.dungeon.tiles.y:
		for x in main.dungeon.tiles.x:
			var q := (Vector2(x, y) + Vector2(0.5, 0.5)) * 16.0
			var dd := q.distance_to(cc)
			var steps := fl.dist[y * fl.w + x]
			if dd > 200.0 and steps > 25 and steps < 70 and not main.dungeon.is_blocked(q, 6.0) and main.dungeon.is_wall(cc.lerp(q, 0.5)):
				start = q
				break
		if start != Vector2.INF:
			break
	_check(start != Vector2.INF, "벽 너머 먼 방 자리 있음")
	var g1 := _foe("goblin", start)
	g1.hp = 1e6
	g1.def = g1.def.duplicate()
	g1.def.speed = 140.0  # 빨리 (길만 확인)
	var d0 := g1.global_position.distance_to(p.global_position)
	for i in 60 * 14:
		await physics_frame
		if g1.global_position.distance_to(p.global_position) < 40.0:
			break
	_check(g1.global_position.distance_to(p.global_position) < 60.0, "구석에서 벽을 돌아 찾아옴 (%.0f → %.0f)" % [d0, g1.global_position.distance_to(p.global_position)])

	# 폭발 통
	await _layout("hall", 7)
	main.enemies.clear()
	var c := main.dungeon.center() + Vector2(0, 80)
	var b1 := main.enemies.spawn(Terrain.BARREL, c)
	var b2 := main.enemies.spawn(Terrain.BARREL, c + Vector2(40, 0))
	var foes := []
	for i in 4:
		foes.append(_foe("goblin", c + Vector2(-30 + i * 20, 20)))
	_check(main.enemies.nearest(c, 999.0) not in [b1, b2], "자동 조준은 통을 고르지 않음")
	var kills0 := main.kills
	var t0 := float(RunStats.dmg.get("terrain", 0.0))
	b1.take_damage(5.0)
	await _frames(3)
	_check(not is_instance_valid(b2) or b2.dead, "옆 통도 연쇄 폭발")
	var dead := foes.filter(func(f): return not is_instance_valid(f) or f.dead).size()
	_check(dead >= 3, "폭발로 고블린 %d/4 처치" % dead)
	_check(float(RunStats.dmg.get("terrain", 0.0)) > t0, "통계에 지형 피해")
	_check(main.kills - kills0 == dead, "통은 처치로 안 셈 (처치 %d)" % (main.kills - kills0))

	# 0.20.18 근처에 적이 없으면 맞아도 안 터짐 (자동 공격이 헛되이 터뜨리던 것)
	main.enemies.clear()
	var lone := main.enemies.spawn(Terrain.BARREL, c)
	lone.take_damage(50.0)
	await _frames(2)
	_check(is_instance_valid(lone) and not lone.dead, "근처에 적이 없으면 통이 안 터짐")
	var far_pil := main.enemies.spawn(Terrain.PILLAR, c + Vector2(-60, 0))
	far_pil.take_damage(50.0)
	_check(far_pil.hp >= far_pil.spawn_hp, "근처에 적이 없으면 기둥도 안 맞음")
	# 적이 오면 터지고, 단단한 적에게도 처음 체력의 절반 넘게
	var tank := _foe("orc_warrior", c + Vector2(30, 0))
	tank.hp = tank.spawn_hp
	var tank_hp0 := tank.spawn_hp
	tank.set_physics_process(false)
	lone.take_damage(5.0)
	await _frames(2)
	_check(not is_instance_valid(lone) or lone.dead, "적이 범위에 오면 터짐")
	_check(not is_instance_valid(tank) or tank.dead or tank.hp <= tank_hp0 * (1.0 - Terrain.BARREL_PCT) + 1.0,
		"강한 폭발: 처음 체력의 %d%% 이상" % int(Terrain.BARREL_PCT * 100))

	# 0.20.18 부서진 지형지물은 다시 생김 (처음 수까지)
	main.enemies.clear()
	main.terrain.max_barrels = 2
	main.terrain.max_pillars = 1
	var got := 0
	for k in 6:
		main.terrain._respawn_t = 0.0
		await physics_frame
		await physics_frame
	for e in main.enemies.enemies:
		if is_instance_valid(e) and e.def.prop != "":
			got += 1
	_check(got == 3, "통 2·기둥 1이 다시 생김 (%d)" % got)
	var near_p := false
	for e in main.enemies.enemies:
		if is_instance_valid(e) and e.def.prop != "" and e.global_position.distance_to(p.global_position) < Terrain.RESPAWN_AWAY - 20.0:
			near_p = true
	_check(not near_p, "플레이어 바로 옆엔 안 생김")

	# 금 간 기둥: 플레이어 반대쪽으로 쓰러짐
	main.enemies.clear()
	var base := p.global_position + Vector2(40, 0)
	var pil := main.enemies.spawn(Terrain.PILLAR, base)
	var behind := _foe("orc_warrior", base + Vector2(50, 0))
	behind.hp = 1e5
	var side := _foe("orc_warrior", base + Vector2(0, 60))
	side.hp = 1e5
	pil.take_damage(9999.0)
	await _frames(2)
	_check(behind.stun_t > 0.0 and behind.hp < 1e5, "기둥이 쓰러진 줄의 적: 피해 + 기절")
	_check(side.hp >= 1e5, "옆으로 비켜 선 적은 무사")

	# 용암
	main.enemies.clear()
	if main.dungeon.lava_cells.is_empty():
		_check(false, "홀에 용암 웅덩이가 있음")
	else:
		var lc: Vector2i = main.dungeon.lava_cells[0]
		var lf := _foe("skeleton", (Vector2(lc) + Vector2(0.5, 0.5)) * 16.0)
		lf.def = lf.def.duplicate()
		lf.def.speed = 0.0
		var h0 := lf.hp
		for i in 70:
			await physics_frame
		_check(not is_instance_valid(lf) or lf.hp < h0, "용암 위의 적은 피해")

	# 낭떠러지
	await _layout("islands", 31337)
	main.enemies.clear()
	var pit := Vector2.ZERO
	for y in H:
		for x in W:
			if main.dungeon.cell(Vector2i(x, y)) == FloorLayout.PIT and Vector2(x, y).distance_to(Vector2(W / 2, H / 2)) > 20:
				pit = (Vector2(x, y) + Vector2(0.5, 0.5)) * 16.0
				break
		if pit != Vector2.ZERO:
			break
	var faller := _foe("orc_warrior", pit)
	var flyer := _foe("imp", pit + Vector2(0, 2))
	flyer.hp = 1e5
	await _frames(12)  # 지형 검사는 0.1초마다 (3프레임이면 검사 시점에 따라 놓침)
	_check(not is_instance_valid(faller) or faller.dead, "밀려 떨어진 적은 죽음")
	_check(is_instance_valid(flyer) and not flyer.dead, "떠다니는 임프는 안 떨어짐")
	# 플레이어는 낭떠러지에 못 들어감
	var edge := main.dungeon.center()
	var dirv := Vector2.RIGHT
	while main.dungeon.cell_at(edge) != FloorLayout.PIT and edge.x < W * 16:
		edge += dirv * 4.0
	p.global_position = edge - dirv * 20.0
	p._iframes = 9999.0
	for i in 60:
		p.velocity = dirv * 120.0
		p.move_and_slide()
	_check(main.dungeon.cell_at(p.global_position) != FloorLayout.PIT, "플레이어는 낭떠러지에서 멈춤")

	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
