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


func setup(cfg: GameConfig, p: Player, e: EnemyManager, s: PlayerStats, fx: Node2D) -> void:
	config = cfg
	player = p
	enemies = e
	stats = s
	fx_layer = fx
	_rng.randomize()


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
func roll_choices(n: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for id: String in Registry.WEAPONS:
		var def: WeaponDef = Registry.WEAPONS[id]
		if weapons.has(id):
			var w: Weapon = weapons[id]
			if not w.is_max():
				var desc := def.level_desc(w.level + 1)
				# 최대 레벨이 되는 카드엔 진화 짝 패시브를 알려준다
				if w.level + 1 >= def.max_level and Evolutions.LIST.has(id):
					var pd: PassiveDef = Registry.PASSIVES[Evolutions.passive_for(id)]
					desc += " · 최대! %s 있으면 진화" % pd.display_name
				pool.append({kind = "weapon_up", id = id, title = def.display_name,
					desc = desc, icon = def.icon, level = w.level + 1})
		elif weapons.size() < config.weapon_slots:
			pool.append({kind = "weapon_new", id = id, title = def.display_name,
				desc = def.description, icon = def.icon, level = 1})
	for id: String in Registry.PASSIVES:
		var pd: PassiveDef = Registry.PASSIVES[id]
		var lv: int = passives.get(id, 0)
		if lv < pd.max_level:
			pool.append({kind = "passive", id = id, title = pd.display_name,
				desc = pd.desc(), icon = pd.icon, level = lv + 1})
	# 섞어서 n개
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array[Dictionary] = pool.slice(0, n)
	# 진화할 수 있으면 맨 앞에 꼭 넣는다
	var evos := Evolutions.available(self)
	if not evos.is_empty():
		out.insert(0, evos[0])
		out.resize(mini(out.size(), n))
	if out.is_empty():
		out.append({kind = "heal", id = "heal", title = "회복", desc = "체력 30 회복", icon = "flask_big_red", level = 0})
	return out


func apply(choice: Dictionary) -> void:
	match choice.kind:
		"weapon_new":
			add_weapon(choice.id)
		"weapon_up":
			(weapons[choice.id] as Weapon).level += 1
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
			w.evolve(Evolutions.LIST[choice.id])
			evolved.emit(w)
	changed.emit()
