extends SceneTree
## 0.21 이야기 테스트:
##  - 글 데이터: 인트로 4장, 층 1~7 [봉인·글·한 마디], 직업마다 엔딩 한 줄, 층 번호 → 이야기 번호(협동 7층·무한)
##  - 그림: 모든 장면이 오류 없이 그려지고, 층 보스 그림이 모두 있음
##  - 이야기 화면: 글이 한 글자씩 → 누르면 다 보이고 → 다음 장 → 끝나면 finished, Esc 건너뛰기
##  - 타이틀: 배경 그림·"이야기" 단추, 이야기 보는 동안 Space가 판을 시작하지 않음, 처음 실행하면 인트로 저절로
##  - 판: 층 이야기 카드(처음 길게·다시 짧게), 층이 바뀌면 새 카드, 보스 한 마디, 정복하면 엔딩 → 결과 화면
##  - 쓰러지면 결과 화면에 맹세 한 줄

var _fails := 0
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_story.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _secs(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	root.push_input(e)
	await process_frame
	var u := e.duplicate()
	u.pressed = false
	root.push_input(u)
	await process_frame


func _run() -> void:
	# ─── 글 데이터 ───
	_check(Story.INTRO.size() == 4, "인트로 4장")
	var floors_ok := true
	for k in range(1, 8):
		var f: Array = Story.floor_info(k)
		floors_ok = floors_ok and f.size() == 3 and String(f[0]) != "" and String(f[1]) != ""
	_check(floors_ok, "층 1~7 이야기 (봉인 이름·글·보스 한 마디)")
	var epi_ok := true
	for id in TitleScreen.HERO_ORDER:
		epi_ok = epi_ok and Story.EPILOGUE.has(id)
	_check(epi_ok, "직업마다 엔딩 한 줄 (%d)" % Story.EPILOGUE.size())
	_check(Story.floor_key(3, false) == 3 and Story.floor_key(7, true) == 7 and Story.floor_key(7, false) == 0 and Story.floor_key(9, true) == 0, "층 → 이야기 번호 (협동 7층 심판자, 무한은 깊은 아래)")
	_check(Story.boss_sprite(7, false) == Story.BOSS_SPRITES[1] and Story.boss_sprite(8, true) == Story.BOSS_SPRITES[1], "무한 층 카드 보스는 처음 보스부터 다시")
	var tex_ok := true
	for k in Story.BOSS_SPRITES:
		tex_ok = tex_ok and StoryArt._tex(Story.BOSS_SPRITES[k], 0) != null
	for h in StoryArt.HERO_SPRITES:
		tex_ok = tex_ok and StoryArt._tex(h, 0) != null
	_check(tex_ok, "보스·영웅 그림이 모두 있음")
	_check(StoryArt._solid(StoryArt._tex("knight_m", 0)) != null, "실루엣 그림 만들기")

	# ─── 그림 장면 ───
	var art := StoryArt.new()
	art.size = Vector2(480, 270)
	root.add_child(art)
	for sc in ["fall", "seal", "rise", "gate", "title", "floor", "end_ember", "end_dawn", "end_heroes", "없는장면"]:
		art.set_scene(sc)
		await _frames(3)
	art.floor_key = 0
	art.set_scene("floor")
	await _frames(2)
	_check(art.scene == "floor", "모든 장면 그리기 (오류 없음)")
	art.queue_free()

	# ─── 이야기 화면 ───
	Story.no_save = true
	var done := [false]
	var s := StoryScreen.play(root, [["fall", "첫 장 글이다. 이 글은 한 글자씩 천천히 나와야 하므로 충분히 길게 쓴다."], ["seal", "둘째 장"]])
	s.finished.connect(func(): done[0] = true)
	await _secs(0.5)
	_check(s.page() == 0 and s._text.visible_characters >= 1 and s._text.visible_characters < 30, "글이 한 글자씩 (%d)" % s._text.visible_characters)
	s.advance()
	_check(s._text.visible_characters == -1, "누르면 글을 다 보임")
	s.advance()
	await _secs(0.9)
	_check(s.page() == 1, "다음 장")
	s.advance()
	s.advance()
	await _secs(0.9)
	_check(done[0], "마지막 장 뒤 finished")
	await _secs(0.4)
	_check(not is_instance_valid(s), "끝나면 사라짐")
	done[0] = false
	s = StoryScreen.play(root, Story.INTRO)
	s.finished.connect(func(): done[0] = true)
	await _secs(0.5)
	await _key(KEY_ESCAPE)
	_check(done[0], "Esc로 건너뛰기")
	await _secs(0.4)
	# 점검 1·2번: 게임패드로 넘기기·건너뛰기, 화면에 건너뛰기 단추 (휴대폰)
	done[0] = false
	s = StoryScreen.play(root, Story.INTRO)
	s.finished.connect(func(): done[0] = true)
	await _secs(0.6)
	_check(s.find_child("SkipButton", true, false) is Button, "건너뛰기 단추")
	await _pad(JOY_BUTTON_A)
	_check(s._text.visible_characters == -1, "패드 Ⓐ: 글 다 보이기")
	await _pad(JOY_BUTTON_A)
	await _secs(0.9)
	_check(s.page() == 1, "패드 Ⓐ: 다음 장")
	await _pad(JOY_BUTTON_B)
	_check(done[0], "패드 Ⓑ: 건너뛰기")
	await _secs(0.4)
	done[0] = false
	s = StoryScreen.play(root, Story.INTRO)
	s.finished.connect(func(): done[0] = true)
	await _secs(0.5)
	(s.find_child("SkipButton", true, false) as Button).pressed.emit()
	_check(done[0], "건너뛰기 단추로 끝")
	await _secs(0.4)
	# 점검 14·15번: 영웅 사연·보스 이야기가 도감에
	_check(TitleScreen.HERO_ORDER.all(func(id): return Story.BACKSTORY.get(id, "").length() > 20), "여섯 영웅 사연")
	_check(Codex.BOSSES.all(func(e): return Story.BOSS_FLOOR.has(e[0])), "도감 보스 모두 봉인 이야기")
	var cs := CodexScreen.new()
	root.add_child(cs)
	await _secs(0.1)
	var tips := cs.cells.map(func(c): return (c as Control).tooltip_text)
	_check(tips.any(func(t): return String(t).contains(Story.BACKSTORY["cleric"])), "도감에 영웅 사연 칸")
	cs.queue_free()
	# 점검 3번: 도감은 얻을 수 있는 무기만 센다
	_check(not Codex.weapon_ids().has("holy_aura") and Codex.weapon_ids().has("holy_chain") and Codex.weapon_ids().size() == 24, "도감 무기 = 직업 무기 24개 (얻을 수 없는 오라 빠짐)")

	# ─── 타이틀 ───
	Story.no_save = false
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(3)
	_check(title.get_node_or_null("TitleArt") is StoryArt and title.get_node_or_null("StoryButton") != null, "타이틀 배경 그림·이야기 단추")
	_check(title._story == null, "화면 없는 테스트에선 인트로가 저절로 안 뜸")
	title.open_story()
	await _frames(2)
	_check(title._story != null and Story.seen("intro"), "이야기 단추 → 인트로 (본 것으로 기록)")
	await _key(KEY_SPACE)
	_check(not title._started, "인트로 보는 동안 Space가 판을 시작하지 않음")
	_check(not root.get_node("PlatformSetup").back_quits(title), "인트로 보는 동안 안드로이드 뒤로 가기가 앱을 끄지 않음")
	title._story.skip()
	await _secs(0.4)
	_check(title._story == null, "인트로 끝나면 타이틀로")
	title.queue_free()
	await _frames(2)
	# 처음 실행 (기록 없음 + 화면 있음) → 저절로
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	StoryDirector.force = 1
	title = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(3)
	_check(title._story != null, "처음 실행하면 인트로가 저절로")
	title._story.skip()
	await _secs(0.4)
	title.queue_free()
	await _frames(2)
	title = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(3)
	_check(title._story == null, "두 번째부터는 안 뜸")
	title.queue_free()
	StoryDirector.force = -1
	await _frames(2)

	# ─── 판 안 ───
	Enemy.diff_speed = 0.0
	GameState.hero_id = "cleric"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	main.player._iframes = 9999.0
	_check(main.story is StoryDirector, "이야기 연출 붙음")
	await _secs(StoryDirector.DELAY + 0.3)
	var b := main.story.banner
	_check(is_instance_valid(b) and b.key == 1 and is_equal_approx(b.hold, StoryBanner.LONG), "1층 이야기 카드 (처음이라 길게)")
	_check(Story.seen("floor_1"), "1층 이야기 본 것으로")
	main.floor_num = 2
	await _secs(StoryDirector.DELAY + 0.3)
	_check(is_instance_valid(main.story.banner) and main.story.banner.key == 2, "층이 바뀌면 새 카드 (2층)")
	main.floor_num = 1
	await _secs(StoryDirector.DELAY + 0.3)
	_check(is_instance_valid(main.story.banner) and is_equal_approx(main.story.banner.hold, StoryBanner.SHORT), "본 층은 짧게")
	# 보스 한 마디
	var before := _texts()
	var boss := main.start_boss()
	await _frames(3)
	var quote: String = Story.floor_info(1)[2]
	_check(_texts().any(func(t): return t.contains(quote)) and not before.any(func(t): return t.contains(quote)), "보스 한 마디: " + quote)
	await _secs(1.2)
	_check(_texts().any(func(t): return t.contains(quote)), "보스 한 마디가 1.2초 뒤에도 남아 있음 (2초 표시)")
	await _secs(1.3)
	_check(not _texts().any(func(t): return t.contains(quote)), "보스 한 마디는 2초 뒤 사라짐 (0.21.3)")
	boss.take_damage(1e9)
	await _secs(0.3)
	# 정복 엔딩 → 결과 화면
	StoryDirector.force = 1
	main._win()
	await _frames(3)
	var screen: StoryScreen = null
	for c in main.get_children():
		if c is StoryScreen:
			screen = c
	_check(screen != null and not main.game_over.visible, "정복하면 엔딩 먼저 (결과 화면은 뒤에)")
	if screen != null:
		var last: Array = screen.pages[screen.pages.size() - 1]
		_check(last[1] == Story.EPILOGUE["cleric"], "엔딩 마지막 장은 성직자 한 줄")
		_check(screen.heroes == [main.player.hero.sprite], "엔딩에 내 영웅")
		screen.skip()
	await _secs(0.5)
	_check(main.game_over.visible, "엔딩 뒤 결과 화면")
	StoryDirector.force = -1
	_check(Story.seen("ending_solo"), "혼자 엔딩 본 것으로")
	# 쓰러짐 줄
	main.game_over.open({"victory": false, "hero": "성직자", "floor": 2})
	var lore_ok := false
	for c in main.game_over._root.get_children():
		if c is Label and (c as Label).text == Story.DEFEAT_LINE:
			lore_ok = true
	_check(lore_ok, "쓰러지면 맹세 한 줄")

	Enemy.diff_speed = 1.0
	get_root().get_tree().paused = false
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _pad(b: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	root.push_input(e)
	await process_frame
	var u := InputEventJoypadButton.new()
	u.button_index = b
	u.pressed = false
	root.push_input(u)
	await process_frame


func _texts() -> Array:
	var out := []
	for c in main.fx_layer.get_children():
		_collect(c, out)
	return out


func _collect(n: Node, out: Array) -> void:
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children():
		_collect(c, out)
