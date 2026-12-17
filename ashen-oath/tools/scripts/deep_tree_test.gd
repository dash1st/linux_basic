extends SceneTree
## 0.22 깊은 테크 트리: Lv5 2차 갈래(DeepTree)·갈래마다 다른 진화·직업 공명(Resonance)·효과 처리(DeepPerks)
## 실행: godot --headless --path . -s res://tools/scripts/deep_tree_test.gd

const PERKS := ["execute", "crit", "boss", "first", "cc_bonus", "bleed", "chill", "stun", "expose", "chain",
	"splash", "burst", "heal_kill", "haste_kill", "spread", "lifesteal"]
const RES_FX := ["cc30", "rage", "ignite_boom", "ice_shatter", "finisher", "toxic_crit", "judge", "overflow",
	"far", "hunt", "chain_react", "catalyst"]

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


func _ring(n: int, r: float, hp := 1e6) -> Array:
	var out := []
	for i in n:
		var e := main.enemies.spawn(dummy, main.player.global_position + Vector2.from_angle(TAU * i / n) * r)
		e.hp = hp
		e.spawn_hp = hp
		e.stun(999.0)
		out.append(e)
	return out


func _clear() -> void:
	for e in main.enemies.get_children():
		if e is Enemy:
			e.queue_free()


func _run() -> void:
	dummy = load("res://assets/data/enemies/goblin.tres")
	_data()
	await _flow()
	await _sources()
	await _effects()
	await _resonance()
	await _panel()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


## 데이터: 직업 무기 24개 모두 2×2 세부 갈래, 갈래마다 진화, 공명 조건이 진짜 무기·갈래를 가리킨다
func _data() -> void:
	var bad := []
	var names := {}
	for h: String in WeaponTree.HERO_WEAPONS:
		for id: String in WeaponTree.HERO_WEAPONS[h]:
			if not DeepTree.LIST.has(id) or not DeepTree.EVO.has(id):
				bad.append(id)
				continue
			for bi in 2:
				var opts := DeepTree.options(id, bi)
				if opts.size() != 2:
					bad.append("%s/%d" % [id, bi])
				for d: Array in opts:
					if d.size() != 7 or not (d[6] in PERKS):
						bad.append("%s/%s" % [id, d[0]])
					names["%s:%s" % [id, d[0]]] = true
				var v := DeepTree.evo_variant(id, bi)
				if v.size() != 3 or not (v[2] in PERKS):
					bad.append("evo %s/%d" % [id, bi])
		var rs := Resonance.for_hero(h)
		_check(rs.size() == 2, "%s 공명 2개" % h)
		for r: Dictionary in rs:
			_check(r.effect in RES_FX, "%s 공명 %s 효과 있음" % [h, r.name])
			var ok: bool = r.need.size() >= 2
			for id: String in r.need:
				ok = ok and id in WeaponTree.HERO_WEAPONS[h]
				for b in r.need[id]:
					ok = ok and (b == 0 or b == 1)
			_check(ok, "%s 공명 %s: 조건이 내 직업 무기 (%s)" % [h, r.name, Resonance.need_text(r)])
	_check(bad.is_empty(), "직업 무기 24개 모두 2차 갈래 2×2 + 갈래 진화 (문제: %s)" % [bad])
	_check(names.size() == 96, "2차 갈래 이름 96개 모두 다름 (%d)" % names.size())


## 흐름: Lv4 카드에 "2차 갈림길" 안내 → Lv5에 1차 갈래에 맞는 두 카드 → 고르면 perk → 진화 이름이 갈래에 따라 다름
func _flow() -> void:
	await _start("knight")
	var w: Weapon = main.loadout.weapons["shield_bash"]
	main.loadout.apply({kind = "weapon_up", id = "shield_bash"})
	main.loadout.apply({kind = "weapon_branch", id = "shield_bash", branch = 1})
	_check(w.level == 3 and w.branch == 1, "Lv3 1차 갈래 = 성벽 방패")
	var hint := false
	for i in 40:
		for c in main.loadout.roll_choices(3):
			if c.kind == "weapon_up" and c.id == "shield_bash" and c.desc.contains("2차 갈림길"):
				hint = true
	_check(hint, "Lv4 카드에 '다음 레벨 2차 갈림길' 안내")
	main.loadout.apply({kind = "weapon_up", id = "shield_bash"})
	var pair := []
	for i in 60:
		var cs := main.loadout.roll_choices(3).filter(func(c): return c.kind == "weapon_branch" and int(c.get("tier", 1)) == 2)
		if cs.size() == 2:
			pair = cs
			break
	_check(pair.size() == 2, "Lv5에 2차 갈래 두 장이 함께 나옴")
	if pair.size() == 2:
		_check(pair[0].title.contains("철옹성") and pair[1].title.contains("방패 돌진"), "성벽 방패 → 철옹성 / 방패 돌진 (%s, %s)" % [pair[0].title, pair[1].title])
		main.loadout.apply(pair[1])
	_check(w.level == 5 and w.deep == 1 and w.deep_perk == "stun", "2차 갈래 고르면 perk = stun")
	_check(w.display_name() == "%s·방패 돌진" % w.def.display_name, "이름에 2차 갈래 (%s)" % w.display_name())
	_check(main.loadout.picks.back().tier == 2, "고른 기록에 tier 2 (이어하기)")
	_check(DeepPerks.perks.get("shield_bash", []) == ["stun"], "DeepPerks에 등록")
	main.loadout.apply({kind = "passive", id = "armor"})
	var evos := Evolutions.available(main.loadout)
	_check(not evos.is_empty() and evos[0].title == "철옹 성채", "갈래 B 진화 이름 = 철옹 성채 (%s)" % (evos[0].title if not evos.is_empty() else "-"))
	main.loadout.apply(evos[0])
	_check(w.evolved and w.evo_perk == "heal_kill" and DeepPerks.perks["shield_bash"] == ["stun", "heal_kill"], "진화 perk 더해짐")
	# 이어하기: 고른 기록을 새 판에 다시 적용하면 같은 상태
	var picks: Array = main.loadout.picks.duplicate(true)
	await _start("knight")
	for c: Dictionary in picks:
		main.loadout.apply(c)
	var w2: Weapon = main.loadout.weapons["shield_bash"]
	_check(w2.branch == 1 and w2.deep == 1 and w2.evolved and w2.evo_name == "철옹 성채", "고른 기록 다시 적용 = 같은 갈래·2차·진화")


## 24개 무기 모두: 맞힐 때 RunStats.src가 그 무기로 잡혀 perk가 돈다
func _sources() -> void:
	for h: String in WeaponTree.HERO_WEAPONS:
		await _start(h)
		var hp := main.player.hp
		for id: String in WeaponTree.HERO_WEAPONS[h]:
			var w: Weapon = main.loadout.weapons[id] if main.loadout.weapons.has(id) else main.loadout.add_weapon(id)
			w.set_physics_process(true)
			w.deep_perk = "boss"  # 피해만 바꾸는 perk (보통 적엔 효과 없음)
		DeepPerks.refresh(main.loadout)
		DeepPerks.seen = {}
		var es := _ring(10, 30.0)
		es.append_array(_ring(8, 90.0))
		await _frames(300)
		var miss := []
		for id: String in WeaponTree.HERO_WEAPONS[h]:
			if not DeepPerks.seen.has(id):
				miss.append(id)
		_check(miss.is_empty(), "%s: 무기 4개 모두 맞힌 무기로 잡힘 (못 잡음: %s)" % [h, miss])
		main.player.hp = hp


func _effects() -> void:
	await _start("shadow")
	var w: Weapon = main.loadout.weapons["dagger"]
	var es := _ring(6, 60.0, 100.0)
	var e: Enemy = es[0]
	# 처형: 15% 밑이 되는 공격은 바로 처치, 보스·정예는 아님
	w.deep_perk = "execute"
	DeepPerks.refresh(main.loadout)
	e.hp = 20.0
	RunStats.src = "dagger"
	e.take_damage(6.0)
	_check(e.dead, "처형: 체력 20 → 6 맞으면 (15 밑) 바로 처치")
	var el: Enemy = es[1]
	el.elite = true
	el.hp = 20.0
	RunStats.src = "dagger"
	el.take_damage(6.0)
	_check(not el.dead and absf(el.hp - 14.0) < 0.01, "처형은 정예엔 안 됨")
	# 출혈
	w.deep_perk = "bleed"
	DeepPerks.refresh(main.loadout)
	var b: Enemy = es[2]
	RunStats.src = "dagger"
	b.take_damage(10.0)
	_check(b.burn_t > 1.5 and b.burn_dps >= 3.0, "출혈: 2초 계속 피해 (%.1f/초)" % b.burn_dps)
	# 다른 출처(아이템 등)엔 perk가 돌지 않는다
	var c: Enemy = es[3]
	RunStats.src = "item"
	c.take_damage(10.0)
	_check(c.burn_t <= 0.0, "내 무기가 아닌 피해엔 perk 없음")
	# 터짐: 쓰러진 적 둘레 피해
	_clear()
	await _frames(2)
	w.deep_perk = "burst"
	DeepPerks.refresh(main.loadout)
	var cl := _ring(1, 60.0, 5.0)
	var near := main.enemies.spawn(dummy, cl[0].global_position + Vector2(14, 0))
	near.hp = 100.0
	near.spawn_hp = 100.0
	RunStats.src = "dagger"
	cl[0].take_damage(50.0)
	_check(cl[0].dead and near.hp < 100.0, "터짐: 쓰러진 적 둘레가 다침 (%.0f)" % near.hp)
	# 처치 회복 (초당 한도 안에서)
	w.deep_perk = "heal_kill"
	DeepPerks.refresh(main.loadout)
	main.player.hp = 10.0
	DeepPerks._heal_sec = -1
	for k in 8:
		var v := main.enemies.spawn(dummy, main.player.global_position + Vector2(80, k * 4))
		v.hp = 1.0
		RunStats.src = "dagger"
		v.take_damage(5.0)
	_check(main.player.hp > 10.0 and main.player.hp <= 10.0 + DeepPerks.HEAL_CAP + 0.01, "처치 회복은 초당 %d까지 (%.1f)" % [int(DeepPerks.HEAL_CAP), main.player.hp])
	# 치명타 25% 근처
	w.deep_perk = "crit"
	DeepPerks.refresh(main.loadout)
	var crits := 0
	for k in 400:
		var r := DeepPerks.pre_hit(near, "dagger", 10.0, false)
		if r[1]:
			crits += 1
	_check(crits > 60 and crits < 140, "치명타 약 25%% (%d/400)" % crits)
	# 효과가 효과를 부르지 않는다 (연쇄 터짐이 끝없이 돌지 않음)
	_clear()
	await _frames(2)
	w.deep_perk = "burst"
	w.evo_perk = "splash"
	DeepPerks.refresh(main.loadout)
	var pack := []
	for k in 30:
		var p := main.enemies.spawn(dummy, main.player.global_position + Vector2(60 + (k % 6) * 8, (k / 6) * 8))
		p.hp = 1.0
		p.spawn_hp = 1.0
		pack.append(p)
	RunStats.src = "dagger"
	pack[0].take_damage(5.0)
	var died := pack.filter(func(p): return p.dead).size()
	_check(died >= 2 and died < 30, "터짐은 한 번만 (연쇄로 다 죽지 않음: %d/30)" % died)
	_check(not DeepPerks._busy, "효과 처리 끝나면 _busy 풀림")
	w.evo_perk = ""


func _resonance() -> void:
	await _start("knight")
	var l := main.loadout
	_check(DeepPerks.res.is_empty(), "처음엔 공명 없음")
	l.apply({kind = "weapon_new", id = "war_hammer"})
	l.weapons["shield_bash"].choose_branch(0, WeaponTree.LIST["shield_bash"][0])
	DeepPerks.refresh(l)
	_check(DeepPerks.res.is_empty(), "조건 1개만 맞으면 공명 없음")
	l.weapons["war_hammer"].choose_branch(0, WeaponTree.LIST["war_hammer"][0])
	l.apply({kind = "passive", id = "armor"})  # apply가 refresh를 부른다
	_check(DeepPerks.res == ["cc30"] and DeepPerks.res_names == ["철벽의 맹세"], "가시 방패 + 지진 = 철벽의 맹세 (%s)" % [DeepPerks.res_names])
	var es := _ring(2, 60.0, 1000.0)
	var a: Enemy = es[0]
	var r := DeepPerks.pre_hit(a, "shield_bash", 10.0, false)
	_check(absf(r[0] - 13.0) < 0.01, "기절한 적에게 +30%% (%.1f)" % r[0])
	a.stun_t = 0.0
	a.slow_t = 0.0
	a.freeze_t = 0.0
	r = DeepPerks.pre_hit(a, "shield_bash", 10.0, false)
	_check(absf(r[0] - 10.0) < 0.01, "기절 안 한 적엔 그대로")
	# 직업마다 공명 두 개 모두 켜 볼 수 있다 (조건 맞춰 주기)
	for h: String in Resonance.LIST:
		await _start(h)
		for ri in 2:
			var rr: Dictionary = Resonance.LIST[h][ri]
			for id: String in rr.need:
				var ww: Weapon = main.loadout.weapons[id] if main.loadout.weapons.has(id) else main.loadout.add_weapon(id)
				ww.choose_branch(rr.need[id][0], WeaponTree.LIST[id][rr.need[id][0]])
			DeepPerks.refresh(main.loadout)
			_check(rr.effect in DeepPerks.res, "%s 공명 '%s' 켜짐" % [h, rr.name])
			# 실제로 때려 보며 오류가 없는지
			var ts := _ring(6, 50.0, 30.0)
			for t: Enemy in ts:
				t.burn_t = 1.0
				t.vuln_t = 1.0
			for k in 6:
				RunStats.src = rr.need.keys()[0]
				ts[k].take_damage(40.0)
			_check(not DeepPerks._busy, "%s 공명 '%s' 처치 효과 뒤 _busy 풀림" % [h, rr.name])
			_clear()
			await _frames(2)


## 일시정지 → 무기 트리 창: 고른 길·공명이 글로 보이고, Esc로 창만 닫힌다
func _panel() -> void:
	await _start("knight")
	var l := main.loadout
	l.apply({kind = "weapon_up", id = "shield_bash"})
	l.apply({kind = "weapon_branch", id = "shield_bash", branch = 0})
	l.apply({kind = "weapon_up", id = "shield_bash"})
	l.apply({kind = "weapon_branch", tier = 2, id = "shield_bash", branch = 1})
	l.apply({kind = "weapon_new", id = "war_hammer"})
	var t := TreePanel.describe(l)
	_check(t.contains("▶ 가시 방패") and t.contains("▶ 충격파"), "트리 글: 고른 1차·2차 갈래 표시")
	_check(t.contains("가시 성채") and t.contains("철벽의 맹세") and t.contains("1/2"), "트리 글: 진화 이름·공명 진행 1/2")
	main.pause_menu.open()
	await process_frame
	var btn: Button = null
	for c in main.pause_menu._root.get_children():
		if c is Button and c.text == "무기 트리":
			btn = c
	_check(btn != null, "일시정지 메뉴에 「무기 트리」")
	var last: Button = null
	for c in main.pause_menu._root.get_children():
		if c is Button:
			last = c
	_check(last != null and last.position.y + last.size.y <= 270.0, "메뉴 9칸이 화면 안 (%.0f)" % (last.position.y + last.size.y if last else -1.0))
	btn.pressed.emit()
	await process_frame
	_check(main.pause_menu.tree_panel != null and main.pause_menu.tree_panel.text.text == t, "누르면 트리 창이 열림")
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	main.pause_menu.tree_panel._unhandled_input(ev)
	await process_frame
	_check(main.pause_menu.tree_panel == null and main.pause_menu.is_open(), "Esc로 트리 창만 닫히고 메뉴는 남음")
	main.pause_menu.close()
	paused = false
