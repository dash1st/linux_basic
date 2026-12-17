class_name Loadout
extends Node
## 이번 판의 무기·패시브 보유 상태와 레벨업 선택지.
## 선택지 형식: {kind: "weapon_new"|"weapon_up"|"passive"|"heal", id, title, desc, icon, level}

signal changed
signal evolved(weapon: Weapon)
signal weapon_added(weapon: Weapon)

var config: GameConfig
var player: Player
var enemies: EnemyManager
var stats: PlayerStats
var fx_layer: Node2D

## id -> Weapon
var weapons := {}
## id -> 레벨
var passives := {}

var _rng := RandomNumberGenerator.new()
## 0.20.13 고른 카드 기록 [{kind, id, branch}] — 판 이어하기(RunSave)가 저장했다 다시 적용한다
var picks: Array = []


func setup(cfg: GameConfig, p: Player, e: EnemyManager, s: PlayerStats, fx: Node2D) -> void:
	config = cfg
	player = p
	enemies = e
	stats = s
	fx_layer = fx
	_rng.randomize()
	DeepPerks.refresh(self)


func add_weapon(id: String) -> Weapon:
	var def: WeaponDef = Registry.WEAPONS[id]
	var w: Weapon = Registry.WEAPON_SCRIPTS[id].new()
	w.name = id
	w.setup(def, player, enemies, stats, fx_layer)
	add_child(w)
	weapons[id] = w
	weapon_added.emit(w)
	changed.emit()
	return w


## 가능한 선택지 중 무작위 n개 (겹치지 않게)
## 0.18: 패링·스킬 때 갈래 특수 ("parry" / "skill")
func on_trigger(kind: String) -> void:
	for w: Weapon in weapons.values():
		w.on_trigger(kind)


## weapons_only (0.20.8 만렙): 무기 강화·갈래·진화·빈 칸 새 무기만 (패시브·회복 없음)
func roll_choices(n: int = 3, weapons_only: bool = false) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	# 내 직업 무기만 (직업마다 무기가 다르다)
	for id: String in WeaponTree.pool(player.hero.id if player != null and player.hero != null else ""):
		var def: WeaponDef = Registry.WEAPONS[id]
		if weapons.has(id):
			var w: Weapon = weapons[id]
			if w.level + 1 == WeaponTree.BRANCH_LEVEL and w.branch < 0 and WeaponTree.LIST.has(id):
				# 테크 트리 갈림길: 두 갈래 카드를 함께 보여 준다
				var pair: Array[Dictionary] = []
				for bi in 2:
					var b: Array = WeaponTree.LIST[id][bi]
					pair.append({kind = "weapon_branch", id = id, branch = bi, title = "%s: %s" % [def.display_name, b[0]],
						desc = "갈래 %s — %s" % ["AB"[bi], b[1]], icon = def.icon, level = w.level + 1})
				pool.append({kind = "pair", cards = pair})
			elif w.level + 1 == DeepTree.LEVEL and w.deep < 0 and DeepTree.options(id, w.branch).size() == 2:
				# 0.22 2차 갈림길: 1차 갈래에 따라 다른 두 카드
				var pair2: Array[Dictionary] = []
				for di in 2:
					var d: Array = DeepTree.options(id, w.branch)[di]
					pair2.append({kind = "weapon_branch", tier = 2, id = id, branch = di, title = "%s: %s" % [def.display_name, d[0]],
						desc = "2차 갈래 — %s" % d[1], icon = def.icon, level = w.level + 1})
				pool.append({kind = "pair", cards = pair2})
			elif not w.is_max():
				var desc := def.level_desc(w.level + 1)
				# 다음이 갈림길이면 알려 준다 (0.22: 2차 갈림길 카드엔 진화 짝 패시브도)
				if w.level + 2 == WeaponTree.BRANCH_LEVEL and w.branch < 0:
					desc += " · 다음 레벨 갈림길"
				elif w.level + 2 == DeepTree.LEVEL and w.deep < 0 and DeepTree.LIST.has(id):
					desc += " · 다음 레벨 2차 갈림길"
					if Evolutions.LIST.has(id):
						desc += " (진화: %s)" % (Registry.PASSIVES[Evolutions.passive_for(id)] as PassiveDef).display_name
				# 최대 레벨이 되는 카드엔 진화 짝 패시브를 알려준다
				if w.level + 1 >= def.max_level and Evolutions.LIST.has(id):
					var pd: PassiveDef = Registry.PASSIVES[Evolutions.passive_for(id)]
					desc += " · 최대! %s 있으면 진화" % pd.display_name
				pool.append({kind = "weapon_up", id = id, title = def.display_name,
					desc = desc, icon = def.icon, level = w.level + 1})
		elif weapons.size() < config.weapon_slots:
			pool.append({kind = "weapon_new", id = id, title = def.display_name,
				desc = def.description, icon = def.icon, level = 1})
	for id: String in ([] if weapons_only else Registry.PASSIVES.keys()):
		var pd: PassiveDef = Registry.PASSIVES[id]
		var lv: int = passives.get(id, 0)
		if pd.stat == "pickup" and Net.inst.active:
			continue  # 협동은 경험치가 바로 들어와 자석이 쓸모없음
		if lv < pd.max_level:
			pool.append({kind = "passive", id = id, title = pd.display_name,
				desc = pd.desc(), icon = pd.icon, level = lv + 1})
	# 섞어서 n개
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array[Dictionary] = []
	for c in pool:
		if out.size() >= n:
			break
		if c.kind == "pair":
			if out.size() <= n - 2:
				out.append_array(c.cards)
		else:
			out.append(c)
	# 진화할 수 있으면 맨 앞에 꼭 넣는다
	var evos := Evolutions.available(self)
	if not evos.is_empty():
		out.insert(0, evos[0])
		out.resize(mini(out.size(), n))
	if out.is_empty() and not weapons_only:
		out.append({kind = "heal", id = "heal", title = "회복", desc = "체력 30 회복", icon = "flask_big_red", level = 0})
	return out


## 무기 쪽으로 더 고를 것이 있나 (만렙 무기 카드)
func has_weapon_upgrade() -> bool:
	return not roll_choices(3, true).is_empty()  # 3장: 갈래 카드는 두 장 한 쌍이라 1장으로는 못 뽑는다


func apply(choice: Dictionary) -> void:
	if choice.kind != "heal":
		picks.append({kind = choice.kind, id = choice.id, branch = int(choice.get("branch", 0)), tier = int(choice.get("tier", 1))})
	match choice.kind:
		"weapon_new":
			add_weapon(choice.id)
		"weapon_up":
			(weapons[choice.id] as Weapon).level += 1
		"weapon_branch":
			var wb: Weapon = weapons[choice.id]
			wb.level += 1
			if int(choice.get("tier", 1)) == 2:
				wb.choose_deep(choice.branch, DeepTree.options(choice.id, wb.branch)[choice.branch])
			else:
				wb.choose_branch(choice.branch, WeaponTree.LIST[choice.id][choice.branch])
		"passive":
			var pd: PassiveDef = Registry.PASSIVES[choice.id]
			passives[choice.id] = passives.get(choice.id, 0) + 1
			stats.apply(pd.stat, pd.per_level)
			if pd.stat == "max_hp":
				player.heal(pd.per_level)
		"heal":
			player.heal(30.0)
		"evolve":
			var w: Weapon = weapons[choice.id]
			w.evolve(Evolutions.entry_for(w))
			evolved.emit(w)
	DeepPerks.refresh(self)
	changed.emit()
