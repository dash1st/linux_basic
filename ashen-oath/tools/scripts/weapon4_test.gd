extends SceneTree
## 0.21.2 직업마다 4번째 무기 (점검 17번): 회전 베기·바람 칼날·독 연기·빛의 종·사냥매·번개 코일
## 실제 판을 띄워 무기를 주고 적 곁에서 피해가 들어가는지, 갈래 특수가 도는지, 협동 연출이 오류 없이 그려지는지.
## 실행: godot --headless --path . -s res://tools/scripts/weapon4_test.gd

const NEW := {"knight": "whirl_blade", "elementalist": "wind_blade", "shadow": "poison_cloud",
	"cleric": "holy_bell", "ranger": "hawk", "alchemist": "tesla_coil"}

var _fails := 0
var main: Main
var dummy: EnemyDef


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


func _start(hero_id: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	GameState.hero_id = hero_id
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	main.player._iframes = 1e9
	main.player.input_enabled = false
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)


## 플레이어 둘레에 단단한 적 n마리
func _ring(n: int, r: float) -> Array:
	var out := []
	for i in n:
		var e := main.enemies.spawn(dummy, main.player.global_position + Vector2.from_angle(TAU * i / n) * r)
		e.hp = 1e6
		e.stun(999.0)  # 제자리에 묶어 둔다
		out.append(e)
	return out


func _hurt(es: Array) -> int:
	return es.filter(func(e): return is_instance_valid(e) and e.hp < 1e6).size()


func _run() -> void:
	dummy = load("res://assets/data/enemies/goblin.tres")
	for hid: String in NEW:
		var wid: String = NEW[hid]
		_check(WeaponTree.HERO_WEAPONS[hid].size() == 4 and WeaponTree.HERO_WEAPONS[hid][3] == wid, "%s 4번째 무기 = %s" % [hid, wid])
		_check(SpriteAtlas.texture(Registry.WEAPONS[wid].icon) != null, "%s 아이콘" % wid)
		await _start(hid)
		var w := main.loadout.add_weapon(wid)
		var es := _ring(6, 26.0)
		await _frames(150)
		_check(_hurt(es) >= 1, "%s: 적에게 피해 (%d/6)" % [Registry.WEAPONS[wid].display_name, _hurt(es)])
		# 갈래 둘 다 골라 돌려 본다
		for bi in 2:
			var w2: Weapon = main.loadout.weapons[wid]
			w2.choose_branch(bi, WeaponTree.LIST[wid][bi])
			w2.level = w2.def.max_level
			for e in es:
				if is_instance_valid(e):
					e.hp = 1e6
			if w2.special.ends_with("_fire"):
				w2.trigger_fire()
			await _frames(150)
			_check(_hurt(es) >= 1, "%s 갈래 「%s」 피해" % [wid, WeaponTree.LIST[wid][bi][0]])
		# 진화
		var evo: Array = Evolutions.LIST[wid]
		w.evolve(evo)
		_check(w.evolved and w.display_name() == evo[1], "%s 진화 → %s" % [wid, evo[1]])
		# 협동 상대 화면 연출 (그림만, 오류 없이)
		PartnerFx.weapon(main.fx_layer, main.enemies, main.player, [wid, Vector2.RIGHT, w.area(), 2, [main.player.global_position + Vector2(30, 0)], 1.0, 3, w.special])
		await _frames(30)

	# 빛의 종: 맞힌 만큼 회복
	await _start("cleric")
	var bell := main.loadout.add_weapon("holy_bell") as HolyBell
	main.player.hp = 40.0
	var before := main.player.hp
	_ring(5, 30.0)
	await _frames(60)
	_check(main.player.hp > before, "빛의 종: 맞은 적 수만큼 회복 (%.0f → %.0f)" % [before, main.player.hp])
	# 독 연기: 계속 피해
	await _start("shadow")
	main.loadout.add_weapon("poison_cloud")
	var g := _ring(1, 40.0)
	await _frames(60)
	var hp1: float = g[0].hp
	await _frames(90)
	_check(g[0].hp < hp1, "독 연기: 안에 있으면 계속 피해")
	main.queue_free()
	await process_frame
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
