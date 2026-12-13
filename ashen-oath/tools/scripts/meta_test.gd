extends SceneTree
## M6 테스트: 잿불·맹세의 화로(구매·가격·최대 단계), 강화 적용(체력·피해·이동), 맹세의 선물, 다시 뽑기, 불굴(부활), 판 보상.
## 실행: godot --headless --path . -s res://tools/scripts/meta_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m6-forge.png  (창 모드)

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"  # 실제 기록을 건드리지 않게
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until_proc(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _wipe() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))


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


## 화면의 글자 (Label + Button)
func _labels(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for c in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	for c in n.find_children("*", "Button", true, false):
		out.append((c as Button).text)
	return out


func _run() -> void:
	_wipe()
	# 1) 화로: 잿불 없으면 못 삼
	_check(Meta.embers() == 0 and not Meta.buy("vigor"), "잿불 0 → 구매 불가")
	Meta.add_embers(1000)
	_check(Meta.cost("vigor") == 40 and Meta.buy("vigor") and Meta.level("vigor") == 1 and Meta.embers() == 960, "단련된 몸 1단계 (40)")
	_check(Meta.cost("vigor") == 80, "다음 단계 가격 80")
	_check(Meta.buy("gift") and not Meta.buy("gift") and Meta.cost("gift") == -1, "맹세의 선물은 1단계가 끝")
	_check(Meta.describe("might") == "피해 +6%" and Meta.describe("undying").contains("50%"), "설명: %s / %s" % [Meta.describe("might"), Meta.describe("undying")])
	Meta.buy("might")
	Meta.buy("swift")
	Meta.buy("reroll")
	Meta.buy("undying")

	# 2) 강화 적용 + 맹세의 선물
	await _start()
	var hp_base := p.hero.max_hp
	_check(is_equal_approx(p.max_hp(), hp_base + 8.0) and is_equal_approx(p.hp, hp_base + 8.0), "최대 체력 %d (%d + 8)" % [hp_base + 8.0, hp_base])
	_check(is_equal_approx(main.stats.damage_mult, 1.06) and is_equal_approx(main.stats.move_mult, 1.04), "피해 x1.06, 이동 x1.04")
	var gift := await _until_proc(func(): return main.level_up.visible, 10)
	_check(gift and paused and _labels(main.level_up).has("맹세의 선물"), "시작하자마자 '맹세의 선물' 카드")

	# 3) 다시 뽑기
	_check(main.rerolls == 1 and _labels(main.level_up).has("다시 뽑기 R (1)"), "다시 뽑기 버튼 (1회)")
	main.level_up.reroll_requested.emit()
	await process_frame
	_check(main.rerolls == 0 and main.level_up.visible and not _labels(main.level_up).has("다시 뽑기 R (1)"), "다시 뽑기 → 새 카드, 횟수 소진")
	_check(_labels(main.level_up).has("맹세의 선물"), "다시 뽑아도 제목 유지")
	main.level_up._pick(0)
	await process_frame
	_check(not paused, "카드 고르면 재개")

	# 4) 불굴: 한 번 일어남
	var em0 := Meta.embers()
	p.hurt(99999.0)
	var up := await _until_proc(func(): return not p.dead, 200)
	_check(up and p.hp >= p.max_hp() * 0.5 - 0.01 and p.hp < p.max_hp() * 0.55 and main.revives == 0, "불굴: 체력 50%%로 부활 (%.2f, up=%s, revives=%d)" % [p.hp, up, main.revives])
	_check(not main.game_over.visible, "결과 화면 안 뜸")
	await _until_proc(func(): return p._iframes <= 0.0, 600)  # 부활 무적 2초 (슬로우 중엔 더 걸림)
	p.hurt(99999.0)
	var over := await _until_proc(func(): return main.game_over.visible, 200)
	_check(over, "두 번째는 쓰러짐")

	# 5) 판 보상
	_check(main.embers_gained > 0 and Meta.embers() == em0 + main.embers_gained, "잿불 +%d" % main.embers_gained)
	_check(Array(_labels(main.game_over)).any(func(t): return t.begins_with("잿불 +")), "결과 화면에 잿불 표시")
	_check(Meta.reward({"floor": 3, "kills": 1000, "elites": 4, "bosses": 3, "parries": 50, "victory": true}) == 45 + 40 + 20 + 90 + 10 + 60, "보상 공식 (정복 판 265)")
	paused = false

	# 6) 화로 화면
	main.queue_free()
	await process_frame
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	_check(title._forge_btn.text.contains("잿불 %d" % Meta.embers()), "타이틀 화로 버튼: " + title._forge_btn.text)
	title.open_forge()
	await process_frame
	var forge := title._forge
	_check(forge != null and forge._rows.size() == Meta.UPGRADES.size(), "화로 강화 %d종" % Meta.UPGRADES.size())
	forge._select(4)  # 옛 지혜
	var lv := Meta.level("wisdom")
	_check(forge.buy_selected() and Meta.level("wisdom") == lv + 1 and forge._rows[4].text.contains("■"), "화로에서 구매 → 단계 표시")
	forge.close()
	await process_frame
	_check(title._forge == null and title._forge_btn.text.contains("잿불 %d" % Meta.embers()), "닫으면 잿불 갱신")
	title.queue_free()

	# 7) 도감
	_wipe()
	_check(Codex.progress().x == 0, "도감 처음엔 0 (%d개 중)" % Codex.progress().y)
	await _start()
	var gob: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	for i in 3:
		main.enemies.spawn(gob, p.global_position + Vector2(80, 0)).take_damage(9999.0)
	main.rings.add("vampire")
	var w := main.loadout.weapons["shield_bash"] as Weapon
	w.level = w.def.max_level
	main.loadout.apply({"kind": "passive", "id": "armor"})
	main.loadout.apply(Evolutions.available(main.loadout)[0])
	_check(Codex.count("enemy_goblin") == 0, "판 중에는 아직 저장 안 함 (모아 둠)")
	p.hurt(1e9)
	await _until_proc(func(): return main.game_over.visible, 300)
	_check(Codex.count("enemy_goblin") == 3 and Codex.count("weapon_shield_bash") >= 1 and Codex.count("evo_shield_bash") == 1 and Codex.count("ring_vampire") == 1,
		"판 끝 → 도감 저장 (고블린 %d)" % Codex.count("enemy_goblin"))
	paused = false
	main.queue_free()
	main = null
	await process_frame
	var t2: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(t2)
	await process_frame
	_check(t2._codex_btn.text.contains("%d/" % Codex.progress().x), "타이틀 도감 버튼: " + t2._codex_btn.text)
	t2.open_codex()
	await process_frame
	var cl: Array = t2._codex.cells.map(func(c): return c.tooltip_text)
	_check(cl.any(func(t): return t.begins_with("고블린  3")) and cl.has("★성채 방패") and cl.has("흡혈의 반지") and cl.has("???"), "도감 화면 칸: 고블린 3, 성채 방패, 흡혈의 반지, 모르는 건 ???")
	_check(t2._codex.cells.all(func(c): return c.get_child(0).texture != null), "도감 칸마다 그림 (적 %d칸)" % Codex.ENEMIES.size())
	if OS.get_cmdline_user_args().has("--shot"):
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.save_png(ProjectSettings.globalize_path("res://production/qa/evidence/m12-codex.png"))
	t2._codex.close()
	await process_frame
	_check(t2._codex == null, "도감 닫기")
	t2.queue_free()

	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await _screenshot(args[si + 1])

	_wipe()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)


func _screenshot(path: String) -> void:
	_wipe()
	Meta.add_embers(500)
	Meta.buy("vigor")
	Meta.buy("vigor")
	Meta.buy("might")
	Meta.buy("reroll")
	Meta.buy("undying")
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	title.open_forge()
	title._forge._select(2)
	for i in 4:
		await process_frame
	await _save(path)
	title.queue_free()
	await _start()
	main.add_xp(10.0)
	for i in 4:
		await process_frame
	await _save(path.replace("forge", "reroll"))
	paused = false
