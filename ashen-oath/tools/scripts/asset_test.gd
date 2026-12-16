extends SceneTree
## 0.19.10 안 쓰던 그림 넣기 테스트: 미믹 상자(2층부터·시드·열면 적·잡으면 진짜 상자), 샘물(푸른 = 회복, 붉은 = 분노, 한 번만),
## 새 적 그림(0x72에 있던 진흙·늪 슬라임·민달팽이·서리 망자·미믹), 확장 묶음 한 장에 사제 영웅 그림

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
	GameState.records_path = "user://test_records_asset.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _secs(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _of(cls: Variant) -> Array:
	return main.interactions.items.filter(func(it): return is_instance_valid(it) and is_instance_of(it, cls))


func _run() -> void:
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 9999.0

	# 그림: 확장 묶음 한 장
	_check(SpriteAtlas.has("priest_idle_anim_f0") and SpriteAtlas.texture("priest_idle_anim_f0").atlas.resource_path == ExtAtlasData.SHEET, "사제 영웅 그림도 확장 묶음 한 장에")
	_check(not ResourceLoader.exists("res://assets/sprites/bosses/ashen_lord.png") and not BossArt.has("ashen_lord"), "안 쓰는 제미나이 그림은 게임 파일에서 빠짐")
	for id in ["mud_blob", "swamp_slime", "giant_slug", "frost_wight", "mimic"]:
		var d: EnemyDef = load("res://assets/data/enemies/%s.tres" % id)
		var e := main.enemies.spawn(d, p.global_position + Vector2(60, 0))
		_check(e.sprite.sprite_frames.get_frame_count("run") >= 4 and Codex.ENEMIES.any(func(c): return c[0] == id) and CoopSync.DEF_IDS.has(id), "새 적 %s: 그림 4칸 이상, 도감·협동 목록" % d.display_name)
	main.enemies.clear()
	_check(WaveSpawner.DEFS.any(func(d): return d.id == "frost_wight") and not WaveSpawner.DEFS.any(func(d): return d.id == "mimic"), "웨이브에 새 적, 미믹은 상자에서만")

	# 미믹: 1층엔 없음
	Interactions.mimic_chance = 1.0
	Interactions.fountain_chance = 0.0
	main.floor_num = 1
	main.interactions.reset(4242)
	_check(not _of(Chest).any(func(c): return c.mimic), "1층엔 미믹 없음")
	main.floor_num = 2
	main.interactions.reset(4242)
	var chests := _of(Chest)
	_check(chests.size() >= 4 and chests.all(func(c): return c.mimic), "2층부터 미믹 (확률 1이면 처음 상자 모두)")
	# 시드가 같으면 같은 상자가 미믹 (협동 양쪽 화면이 같게)
	Interactions.mimic_chance = 0.5
	main.interactions.reset(5151)
	var a: Array = _of(Chest).map(func(c): return c.mimic)
	main.interactions.reset(5151)
	var b: Array = _of(Chest).map(func(c): return c.mimic)
	_check(a == b, "같은 시드 → 같은 상자가 미믹 %s" % [a])
	Interactions.mimic_chance = 1.0
	main.interactions.reset(4242)
	var mc: Chest = _of(Chest)[0]
	p.global_position = mc.global_position + Vector2(-40, 0)
	await _frames(2)
	mc.interact_by(true)
	for k in 240:
		if not is_instance_valid(mc):
			break
		await _frames(1)
	var mims := main.enemies.enemies.filter(func(e): return e.def.id == "mimic")
	_check(mims.size() == 1 and not is_instance_valid(mc), "미믹 상자를 열면 상자 대신 미믹이 나옴")
	_check(mims.size() == 1 and mims[0].hp > 70.0, "미믹은 층이 깊을수록 단단함 (%.0f)" % (mims[0].hp if mims.size() > 0 else 0.0))
	var before := _of(Chest).size()
	if mims.size() == 1:
		var at: Vector2 = mims[0].global_position
		mims[0].take_damage(99999.0, Vector2.RIGHT, 0.0)
		await _frames(4)
		var drops := _of(Chest).filter(func(c): return not c.mimic and c.global_position.distance_to(at) < 4.0)
		_check(drops.size() == 1 and _of(Chest).size() == before + 1, "미믹을 잡으면 그 자리에 진짜 상자")
	Interactions.mimic_chance = 0.15

	# 샘물
	Interactions.fountain_chance = 1.0
	main.interactions.reset(4242)
	var fs := _of(Fountain)
	_check(fs.size() == 1, "샘물 하나 (확률 1)")
	if fs.size() == 1:
		var f: Fountain = fs[0]
		f.red = false
		p.hp = p.max_hp() * 0.4
		f.interact_by(true)
		_check(p.hp > p.max_hp() * 0.7 and not f.can_use(), "푸른 샘: 체력 35%% 회복, 한 번만 (%.0f / %.0f)" % [p.hp, p.max_hp()])
	var red := Fountain.new()
	red.red = true
	main.interactions._add(red, p.global_position + Vector2(30, 0))
	await _frames(2)
	main.skills.rage = 0.0
	red.interact_by(true)
	_check(main.skills.rage >= main.config.rage_max * 0.49, "붉은 샘: 분노 50%% (%.0f)" % main.skills.rage)
	Interactions.fountain_chance = 0.6

	# 직업 모습 (0x72 여성·다른 종족 그림)
	GameState.hero_id = "knight"
	GameState.set_alt_skin("knight", true)
	_check(GameState.hero().sprite == "knight_f" and GameState.hero().id == "knight", "기사 다른 모습 = knight_f (직업은 그대로)")
	_check(GameState.net_hero() == "knight/alt@1" and GameState.hero_from_net("knight/alt").sprite == "knight_f" and GameState.hero_from_net("knight").sprite == "knight_m", "협동에 모습 같이 보냄")
	GameState.set_alt_skin("cleric", true)
	GameState.hero_id = "cleric"
	_check(GameState.net_hero() == "cleric/alt@1" and GameState.hero().sprite == "priest_f", "0.21.1 성직자 다른 모습 = priest_f")
	GameState.set_alt_skin("cleric", false)
	for id in ["knight", "alchemist", "elementalist", "ranger", "cleric", "shadow"]:
		var alt := Registry.hero(id).alt_sprite
		_check(alt != "" and SpriteAtlas.has(alt + "_idle_anim_f0") and SpriteAtlas.has(alt + "_run_anim_f0"), "%s 다른 모습 그림 있음 (%s)" % [id, alt])
	# 0.21.1 영웅 화풍 맞추기 (성직자만 키 크고 선이 얇았다): 그림 높이 16~22줄, 둘레가 0x72 외곽선 색(#222222)
	for id in TitleScreen.HERO_ORDER:
		var hd: HeroDef = Registry.hero(id)
		for spr in [hd.sprite, hd.alt_sprite]:
			var img := SpriteAtlas.texture(spr + "_idle_anim_f0").get_image()
			img.convert(Image.FORMAT_RGBA8)
			var top := -1
			var bottom := -1
			var edge := 0
			var dark := 0
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y).a < 0.5:
						continue
					if top < 0:
						top = y
					bottom = y
					var outer := x == 0 or y == 0 or x == img.get_width() - 1 or y == img.get_height() - 1 \
						or img.get_pixel(x - 1, y).a < 0.5 or img.get_pixel(x + 1, y).a < 0.5 or img.get_pixel(x, y - 1).a < 0.5
					if outer:
						edge += 1
						var c := img.get_pixel(x, y)
						if c.r < 0.2 and c.g < 0.2 and c.b < 0.2:
							dark += 1
			var h := bottom - top + 1
			_check(h >= 16 and h <= 23 and float(dark) / edge > 0.6, "%s 화풍: 높이 %d줄, 둘레 외곽선 %d%%" % [spr, h, int(100.0 * dark / edge)])
	main.queue_free()
	await _frames(2)
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(3)
	var kpic := title._cards[TitleScreen.HERO_ORDER.find("knight")].find_child("Pic", true, false) as TextureRect
	var before_tex := kpic.texture
	title.toggle_skin("knight")
	_check(not GameState.alt_skin("knight") and kpic.texture != before_tex, "타이틀에서 모습 바꾸면 초상화도 바뀜")
	title.queue_free()
	GameState.set_alt_skin("knight", false)
	GameState.set_alt_skin("cleric", false)
	GameState.hero_id = "knight"

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
