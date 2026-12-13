class_name Constellation
extends RefCounted
## The skill-tree rules for one run (design/combat-v6-skill-trees.md §2; the class keeps
## its v5 name): only the picked main's tree, the TP pool and each node's rank.
## A node can be bought (one rank at a time) when its tier is open (TP spent in the tree
## reach tier_points[tier]), the node it requires is owned, no other node of its group
## is owned, it is below max_rank and the TP cover its cost. The tree's start node is
## owned free. reset() refunds every spent TP (the service-screen reset, §3).
## Also encodes and decodes the build code: one main digit, then 3 bits of rank per node
## in Crockford base32, grouped by 5.

## Build-code alphabet (Crockford base32: no I, L, O, U).
const CODE_ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
## Bits of rank per node in the build code (ranks up to 7).
const RANK_BITS := 3

## Unspent tech points.
var points: int = 0
## TP to spend in the tree before each tier opens (Main sets GameConfig.tree_tier_points).
var tier_points: Array[int] = [0, 4, 9, 15, 22]

var _nodes: Array[ConstellationNodeData] = []
var _by_id: Dictionary[StringName, ConstellationNodeData] = {}
var _ranks: Dictionary[StringName, int] = {}
## Node ids in the order they were first bought (the start first).
var _order: Array[StringName] = []


## Builds the rules over the tree of [param main_id] in [param data]; its start node is owned.
func _init(data: ConstellationData, main_id: StringName = &"") -> void:
	_nodes = Constellation.tree_nodes(data, main_id)
	for node: ConstellationNodeData in _nodes:
		_by_id[node.id] = node
	var start: ConstellationNodeData = start_node()
	if start != null:
		_set_rank(start, 1)


## The nodes of [param main_id]'s tree in data order (all nodes when none names a tree).
static func tree_nodes(data: ConstellationData, main_id: StringName) -> Array[ConstellationNodeData]:
	var list: Array[ConstellationNodeData] = []
	if data == null:
		return list
	for node: ConstellationNodeData in data.nodes:
		if node != null and node.tree_main == main_id:
			list.append(node)
	if list.is_empty():
		for node: ConstellationNodeData in data.nodes:
			if node != null:
				list.append(node)
	return list


## TP for clearing a wave (more for a boss wave).
static func wave_award(is_boss_wave: bool, config: GameConfig) -> int:
	return config.tech_points_per_boss_wave if is_boss_wave else config.tech_points_per_wave


## Every node of this tree in data order.
func get_nodes() -> Array[ConstellationNodeData]:
	return _nodes


## The node with [param id], or null.
func find(id: StringName) -> ConstellationNodeData:
	return _by_id.get(id)


## The tree's start node (owned free), or null.
func start_node() -> ConstellationNodeData:
	for node: ConstellationNodeData in _nodes:
		if node.kind == ConstellationNodeData.Kind.START:
			return node
	return null


func rank_of(node: ConstellationNodeData) -> int:
	return _ranks.get(node.id, 0) if node != null else 0


func is_owned(node: ConstellationNodeData) -> bool:
	return rank_of(node) > 0


## Rank per owned node id (a copy, for the map).
func ranks() -> Dictionary[StringName, int]:
	return _ranks.duplicate()


## Owned nodes, each listed once per rank, in first-buy order (the start first):
## RunStats adds a node's effect once per entry.
func owned() -> Array[ConstellationNodeData]:
	var list: Array[ConstellationNodeData] = []
	for id: StringName in _order:
		var node: ConstellationNodeData = _by_id[id]
		for i: int in _ranks.get(id, 0):
			list.append(node)
	return list


## True when the TP spent in the tree open [param tier].
func is_tier_open(tier: int) -> bool:
	return spent() >= points_for_tier(tier)


## TP that must be spent before [param tier] opens.
func points_for_tier(tier: int) -> int:
	return tier_points[tier] if tier >= 0 and tier < tier_points.size() else 0


## Why [param node] cannot take a rank now (empty when it can).
func lock_reason(node: ConstellationNodeData) -> String:
	if node == null or node.kind == ConstellationNodeData.Kind.START:
		return "시작 스킬"
	if rank_of(node) >= node.max_rank:
		return "최대 랭크"
	if not is_tier_open(node.tier):
		return "트리에 %d포인트 더 찍으면 열림" % (points_for_tier(node.tier) - spent())
	if node.requires != &"" and not is_owned(find(node.requires)):
		var needed: ConstellationNodeData = find(node.requires)
		return "먼저 '%s' 필요" % (needed.display_name if needed != null else String(node.requires))
	var rival: ConstellationNodeData = _group_rival(node)
	if rival != null:
		return "'%s'를 골라서 잠김" % rival.display_name
	if points < node.cost:
		return "TP 부족"
	return ""


## True when [param node] can take one more rank now.
func can_buy(node: ConstellationNodeData) -> bool:
	return lock_reason(node) == ""


## Buys one rank of [param node] when can_buy allows; returns whether it did.
func buy(node: ConstellationNodeData) -> bool:
	if not can_buy(node):
		return false
	points -= node.cost
	_set_rank(node, rank_of(node) + 1)
	return true


## Refunds every spent TP and clears every rank but the start's; returns the TP refunded.
func reset() -> int:
	var refunded: int = spent()
	points += refunded
	var start: ConstellationNodeData = start_node()
	_ranks.clear()
	_order.clear()
	if start != null:
		_set_rank(start, 1)
	return refunded


func add_points(amount: int) -> void:
	points += maxi(amount, 0)


## Spends up to [param amount] TP (sub-weapons, heroes, the gold exchange); returns
## how many were spent.
func spend_points(amount: int) -> int:
	var spent_now: int = clampi(amount, 0, points)
	points -= spent_now
	return spent_now


## TP spent in the tree (the start is free).
func spent() -> int:
	var total: int = 0
	for id: StringName in _ranks:
		var node: ConstellationNodeData = _by_id[id]
		if node.kind != ConstellationNodeData.Kind.START:
			total += node.cost * _ranks[id]
	return total


## Owned ultimates and keystones in buy order.
func keystones() -> Array[ConstellationNodeData]:
	var list: Array[ConstellationNodeData] = []
	for id: StringName in _order:
		if _by_id[id].kind == ConstellationNodeData.Kind.KEYSTONE:
			list.append(_by_id[id])
	return list


## Build code of this tree with [param main_index] (GameConfig.main_weapons index).
func build_code(main_index: int) -> String:
	return Constellation.encode(_nodes, _ranks, main_index)


## Code text for [param node_ranks] over [param nodes]: the main digit, then RANK_BITS
## per node (data order) packed 5 bits per character, grouped by 5 with dashes.
static func encode(nodes: Array[ConstellationNodeData], node_ranks: Dictionary, main_index: int) -> String:
	var chars: String = CODE_ALPHABET[clampi(main_index, 0, CODE_ALPHABET.length() - 1)]
	var value: int = 0
	var bits: int = 0
	for node: ConstellationNodeData in nodes:
		var rank: int = clampi(int(node_ranks.get(node.id, 0)), 0, (1 << RANK_BITS) - 1)
		for b: int in range(RANK_BITS - 1, -1, -1):
			value = (value << 1) | ((rank >> b) & 1)
			bits += 1
			if bits == 5:
				chars += CODE_ALPHABET[value]
				value = 0
				bits = 0
	if bits > 0:
		chars += CODE_ALPHABET[value << (5 - bits)]
	var grouped: String = ""
	for i: int in chars.length():
		if i > 0 and i % 5 == 0:
			grouped += "-"
		grouped += chars[i]
	return grouped


## Main index of [param code] (−1 when it does not start with a code character).
static func decode_main(code: String) -> int:
	var clean: String = Constellation._clean(code)
	return CODE_ALPHABET.find(clean[0]) if not clean.is_empty() else -1


## Decodes [param code] over [param nodes] (the tree of its main):
## {"main": index, "ranks": Dictionary[StringName, int]}, or {} when it does not fit.
static func decode(nodes: Array[ConstellationNodeData], code: String) -> Dictionary:
	var clean: String = Constellation._clean(code)
	var needed: int = 1 + ceili(nodes.size() * RANK_BITS / 5.0)
	if clean.length() != needed:
		return {}
	var values: Array[int] = []
	for i: int in clean.length():
		var index: int = CODE_ALPHABET.find(clean[i])
		if index < 0:
			return {}
		values.append(index)
	var node_ranks: Dictionary[StringName, int] = {}
	for i: int in nodes.size():
		var rank: int = 0
		for b: int in RANK_BITS:
			var bit: int = i * RANK_BITS + b
			rank = (rank << 1) | ((values[1 + bit / 5] >> (4 - bit % 5)) & 1)
		if rank > 0:
			node_ranks[nodes[i].id] = rank
	return {"main": values[0], "ranks": node_ranks}


static func _clean(code: String) -> String:
	var clean: String = code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	return clean.replace("O", "0").replace("I", "1").replace("L", "1")


func _group_rival(node: ConstellationNodeData) -> ConstellationNodeData:
	if node.group == &"":
		return null
	for id: StringName in _ranks:
		var other: ConstellationNodeData = _by_id[id]
		if other != node and other.group == node.group:
			return other
	return null


func _set_rank(node: ConstellationNodeData, rank: int) -> void:
	if not _ranks.has(node.id):
		_order.append(node.id)
	_ranks[node.id] = rank
