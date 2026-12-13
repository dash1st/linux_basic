extends SceneTree
## 0.20 난이도 5단계 테스트: 열림(정복하면 다음 단계)·고르기, 판 배율(체력·공격·생성·속도·회복), 난이도 전용 적(위 단계일수록 더),
## 협동 글자("@단계"), HUD·잿불 배율, 타이틀 고르기

var _fails := 0
const NEW := ["blood_skeleton", "chort", "spore_shroom", "ogre", "red_fiend", "orc_brute", "fallen_angel", "gold_golem", "twin_blade"]


func _initialize() -> void:
	GameState.records_path = "user://test_records_diff.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _main() -> Main:
	var m: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _frames(3)
	m.spawner.enabled = false
	return m


## 웨이브가 뽑을 수 있는 적 id (6층, 오래 버틴 시각)
func _pool(m: Main) -> Dictionary:
	m.spawner.floor_num = 6
	m.spawner.elapsed = 2000.0
	var seen := {}
	for i in 3000:
		seen[m.spawner.pick_def().id] = true
	return seen


func _run() -> void:
	# 열림·고르기
	_check(Difficulty.count() == 5, "난이도 5단계")
	_check(Difficulty.selected() == Difficulty.OATH and Difficulty.opened() == Difficulty.OATH, "처음엔 맹세, 맹세까지 열림")
	_check(Difficulty.select(Difficulty.NOVICE) and Difficulty.selected() == Difficulty.NOVICE, "견습 고를 수 있음")
	_check(not Difficulty.select(Difficulty.NIGHTMARE), "악몽은 잠김")
	Difficulty.active = Difficulty.OATH
	_check(Difficulty.record("knight", {"victory": true}) and Difficulty.opened() == Difficulty.NIGHTMARE, "맹세 정복 → 악몽 열림")
	_check(Difficulty.best("knight") == Difficulty.OATH and Difficulty.best("cleric") == -1, "직업별 정복한 가장 높은 난이도")
	Difficulty.active = Difficulty.NIGHTMARE
	_check(not Difficulty.record("knight", {"victory": false}) and Difficulty.opened() == Difficulty.NIGHTMARE, "못 깨면 안 열림")
	Difficulty.open_up_to(Difficulty.ABYSS)

	# 맹세 판
	Difficulty.select(Difficulty.OATH)
	var m := await _main()
	var base_hp := m.config.enemy_hp_base
	var base_heal := m.config.floor_heal
	var oath_pool := _pool(m)
	_check(NEW.all(func(id): return not oath_pool.has(id)), "맹세엔 난이도 전용 적 없음 (%d종)" % oath_pool.size())
	_check(m.hud.floor_label.text == "1층", "맹세는 HUD에 난이도 안 씀")
	m.queue_free()
	await _frames(2)

	# 악몽 판
	Difficulty.select(Difficulty.NIGHTMARE)
	m = await _main()
	_check(Difficulty.active == Difficulty.NIGHTMARE and is_equal_approx(m.config.enemy_hp_base, base_hp * 2.2), "악몽: 적 체력 ×2.2")
	_check(m.config.floor_heal < base_heal * 0.5 and Enemy.diff_speed > 1.0, "악몽: 층 회복 줄고 적이 빠름")
	_check(m.hud.floor_label.text.contains("악몽"), "HUD에 난이도 (%s)" % m.hud.floor_label.text)
	var nm_pool := _pool(m)
	_check(nm_pool.has("blood_skeleton") and nm_pool.has("chort") and nm_pool.has("spore_shroom"), "악몽의 무리 등장")
	_check(not nm_pool.has("ogre") and not nm_pool.has("fallen_angel"), "지옥·심연 적은 아직")
	var g := m.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), m.player.global_position + Vector2(80, 0))
	_check(g.speed_mult() > 1.1, "악몽 적 속도 %.2f" % g.speed_mult())
	_check(g.xp_mult < 0.8, "악몽: 적 경험치 줄어듦 (많이 나와서 레벨이 너무 빨리 오르지 않게)")
	m.queue_free()
	await _frames(2)

	# 심연 판
	Difficulty.select(Difficulty.ABYSS)
	m = await _main()
	var ab_pool := _pool(m)
	_check(NEW.all(func(id): return ab_pool.has(id)), "심연: 악몽·지옥·심연 적 모두")
	_check(m.config.floor_heal == 0.0 and m.config.elite_interval < 30.0, "심연: 층 회복 없음, 엘리트 자주 (%.0f초)" % m.config.elite_interval)
	for id in NEW:
		var d: EnemyDef = load("res://assets/data/enemies/%s.tres" % id)
		var e := m.enemies.spawn(d, m.player.global_position + Vector2(90, 0))
		_check(e.sprite.sprite_frames.get_frame_count("run") >= 4 and Codex.ENEMIES.any(func(c): return c[0] == id) and CoopSync.DEF_IDS.has(id) and Affinity.RACE.has(id),
			"%s (난이도 %s): 그림·도감·협동·종족" % [d.display_name, Difficulty.label(d.min_difficulty)])
	m.queue_free()
	await _frames(2)

	# 잿불 배율은 위로 갈수록
	var ok := true
	for i in range(1, Difficulty.count()):
		ok = ok and Difficulty.info(i)["ember"] > Difficulty.info(i - 1)["ember"] and Difficulty.info(i)["dmg"] > Difficulty.info(i - 1)["dmg"]
	_check(ok, "위 단계일수록 공격·잿불 배율이 큼")

	# 협동 글자
	Difficulty.select(Difficulty.HELL)
	GameState.hero_id = "knight"
	_check(GameState.net_hero().ends_with("@3") and Difficulty.from_net(GameState.net_hero()) == Difficulty.HELL, "협동에 난이도 붙여 보냄 (%s)" % GameState.net_hero())
	_check(GameState.hero_from_net("knight/alt@4").sprite == "knight_f" and GameState.hero_from_net("cleric@2").id == "cleric" and Difficulty.from_net("knight") == Difficulty.OATH, "예전 글자·모습과 같이 읽힘")

	# 타이틀 고르기
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(3)
	title.picker.step(1)
	_check(Difficulty.selected() == Difficulty.ABYSS and title._desc.text.begins_with("심연"), "타이틀 ↑: 지옥 → 심연, 설명 표시")
	title.picker.step(1)
	_check(Difficulty.selected() == Difficulty.NOVICE, "끝에서 다시 견습")
	title.queue_free()
	Difficulty.select(Difficulty.OATH)
	Difficulty.active = Difficulty.OATH
	Enemy.diff_speed = 1.0
	Enemy.diff_xp = 1.0

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
