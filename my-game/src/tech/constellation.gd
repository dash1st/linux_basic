class_name Constellation
extends RefCounted
## The constellation rules for one run (design/combat-v5-constellation.md §2): the TP
## pool, the owned stars in buy order, and what can be bought. A star can be bought
## when it touches an owned star and the TP cover its cost. The picked main's start
## star is owned free. Resets every run (a new Constellation per run).
## Also encodes and decodes the build code (§4): one main digit and the owned bits in
## Crockford base32, grouped by 5.

## Build-code alphabet (Crockford base32: no I, L, O, U).
const CODE_ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

## Unspent tech points.
var points: int = 0

var _data: ConstellationData
var _by_id: Dictionary[StringName, ConstellationNodeData] = {}
var _owned: Array[ConstellationNodeData] = []
var _owned_ids: Dictionary[StringName, bool] = {}


## Builds the rules over [param data]; with [param main_id] its start star is owned.
func _init(data: ConstellationData, main_id: StringName = &"") -> void:
	_data = data
	if data != null:
		for node: ConstellationNodeData in data.nodes:
			if node != null:
				_by_id[node.id] = node
	var start: ConstellationNodeData = start_of(main_id)
	if start != null:
		_own(start)


## TP for clearing a wave (more for a boss wave).
static func wave_award(is_boss_wave: bool, config: GameConfig) -> int:
	return config.tech_points_per_boss_wave if is_boss_wave else config.tech_points_per_wave


## Every star in map order.
func get_nodes() -> Array[ConstellationNodeData]:
	return _data.nodes if _data != null else ([] as Array[ConstellationNodeData])


## The star with [param id], or null.
func find(id: StringName) -> ConstellationNodeData:
	return _by_id.get(id)


## Start star of the main with [param main_id] (null = none).
func start_of(main_id: StringName) -> ConstellationNodeData:
	if main_id == &"":
		return null
	for node: ConstellationNodeData in get_nodes():
		if node.kind == ConstellationNodeData.Kind.START and node.start_main == main_id:
			return node
	return null


func is_owned(node: ConstellationNodeData) -> bool:
	return node != null and _owned_ids.has(node.id)


## Owned stars in the order they were bought (the start first).
func owned() -> Array[ConstellationNodeData]:
	return _owned


## True when [param node] touches an owned star (start stars never: they are not bought).
func is_reachable(node: ConstellationNodeData) -> bool:
	if node == null or node.kind == ConstellationNodeData.Kind.START:
		return false
	for link: StringName in node.links:
		if _owned_ids.has(link):
			return true
	return false


## True when [param node] can be bought now (not owned, reachable, enough TP).
func can_buy(node: ConstellationNodeData) -> bool:
	return not is_owned(node) and is_reachable(node) and points >= node.cost


## Buys [param node] when can_buy allows; returns whether it did.
func buy(node: ConstellationNodeData) -> bool:
	if not can_buy(node):
		return false
	points -= node.cost
	_own(node)
	return true


func add_points(amount: int) -> void:
	points += maxi(amount, 0)


## Spends up to [param amount] TP (sub-weapons, heroes, the gold exchange); returns
## how many were spent.
func spend_points(amount: int) -> int:
	var spent: int = clampi(amount, 0, points)
	points -= spent
	return spent


## TP spent on owned stars (the start is free).
func spent() -> int:
	var total: int = 0
	for node: ConstellationNodeData in _owned:
		if node.kind != ConstellationNodeData.Kind.START:
			total += node.cost
	return total


## Owned keystones in buy order.
func keystones() -> Array[ConstellationNodeData]:
	var list: Array[ConstellationNodeData] = []
	for node: ConstellationNodeData in _owned:
		if node.kind == ConstellationNodeData.Kind.KEYSTONE:
			list.append(node)
	return list


## Build code of this tree with [param main_index] (GameConfig.main_weapons index).
func build_code(main_index: int) -> String:
	return Constellation.encode(get_nodes(), _owned_ids, main_index)


## Code text for [param owned_ids] over [param nodes]: the main digit, then the
## owned bits (map order) packed 5 per character, grouped by 5 with dashes.
static func encode(nodes: Array[ConstellationNodeData], owned_ids: Dictionary, main_index: int) -> String:
	var chars: String = CODE_ALPHABET[clampi(main_index, 0, CODE_ALPHABET.length() - 1)]
	var value: int = 0
	var bits: int = 0
	for node: ConstellationNodeData in nodes:
		value = (value << 1) | (1 if owned_ids.has(node.id) else 0)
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


## Decodes [param code] over [param nodes]: {"main": index, "owned": Array[StringName]},
## or an empty Dictionary when the text is not a code for this map.
static func decode(nodes: Array[ConstellationNodeData], code: String) -> Dictionary:
	var clean: String = code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	clean = clean.replace("O", "0").replace("I", "1").replace("L", "1")
	var needed: int = 1 + ceili(nodes.size() / 5.0)
	if clean.length() != needed:
		return {}
	var values: Array[int] = []
	for i: int in clean.length():
		var index: int = CODE_ALPHABET.find(clean[i])
		if index < 0:
			return {}
		values.append(index)
	var owned: Array[StringName] = []
	for i: int in nodes.size():
		var value: int = values[1 + i / 5]
		if (value >> (4 - i % 5)) & 1 == 1:
			owned.append(nodes[i].id)
	return {"main": values[0], "owned": owned}


func _own(node: ConstellationNodeData) -> void:
	_owned.append(node)
	_owned_ids[node.id] = true
