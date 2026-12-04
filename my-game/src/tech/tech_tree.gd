class_name TechTree
extends RefCounted
## Pure tech-tree state and rules for one run: tech points, node levels, what can
## be bought. No nodes, no randomness; Main owns one (the restart's scene reload
## makes a new one) and RunStats.rebuild() reads it.
## Rules (design/combat-v2.md §4): core nodes level up to max_level; an element
## branch's tier 1 needs no other branch chosen and buying it locks the other
## three; tier 2 needs that tier 1 and its A/B sibling not owned; tier 3 needs a
## tier 2 of the branch. Every level costs node.cost TP.
## Endless ranks (design/combat-v3.md §1): a node at max_level keeps taking ranks
## at cost min(base + floor(rank / step), max) TP; ranks live in this object, so
## they reset with each run.
## Implements: story-012-cannon-tech-tree, story-018-endless-tech.

## How a node looks to the player right now (TP not considered; see can_buy).
enum State {
	LOCKED, ## Its prerequisite (lower tier) is not owned yet.
	AVAILABLE, ## Can be bought (if the TP suffice).
	OWNED, ## Has levels and can take more.
	MAXED, ## At max_level.
	BRANCH_LOCKED, ## Excluded for this run (other element branch or the other tier-2 option).
}

## Unspent tech points (carry over between waves).
var points: int = 0

var _nodes: Array[TechNodeData] = []
var _levels: Dictionary[StringName, int] = {}
var _ranks: Dictionary[StringName, int] = {}
var _rank_cost_base: int = 1
var _rank_cost_step: int = 3
var _rank_cost_max: int = 5


## Tree made of [param nodes] (GameConfig.tech_nodes), all at level 0, 0 TP.
## [param config] supplies the endless rank costs (null: built-in 1 / 3 / 5).
func _init(nodes: Array[TechNodeData], config: GameConfig = null) -> void:
	for node: TechNodeData in nodes:
		if node != null:
			_nodes.append(node)
	if config != null:
		_rank_cost_base = config.tech_endless_cost_base
		_rank_cost_step = maxi(config.tech_endless_cost_step, 1)
		_rank_cost_max = config.tech_endless_cost_max


## TP awarded for clearing a wave: tech_points_per_boss_wave on a boss wave,
## tech_points_per_wave otherwise.
static func wave_award(is_boss_wave: bool, config: GameConfig) -> int:
	return config.tech_points_per_boss_wave if is_boss_wave else config.tech_points_per_wave


## Every node of the tree.
func get_nodes() -> Array[TechNodeData]:
	return _nodes


## Node with [param id], or null.
func find(id: StringName) -> TechNodeData:
	for node: TechNodeData in _nodes:
		if node.id == id:
			return node
	return null


## Current level of [param node] (0 = not owned).
func level_of(node: TechNodeData) -> int:
	return _levels.get(node.id, 0)


## Endless ranks bought for [param node] this run (0 until it is maxed and ranked).
func rank_of(node: TechNodeData) -> int:
	return _ranks.get(node.id, 0)


## TP the next purchase of [param node] costs: node.cost while it levels, the
## endless rank cost min(base + floor(rank / step), max) once it is maxed.
func cost_of(node: TechNodeData) -> int:
	if level_of(node) < node.max_level:
		return node.cost
	return mini(_rank_cost_base + floori(float(rank_of(node)) / _rank_cost_step), _rank_cost_max)


## Nodes with at least one level.
func owned() -> Array[TechNodeData]:
	var result: Array[TechNodeData] = []
	for node: TechNodeData in _nodes:
		if level_of(node) > 0:
			result.append(node)
	return result


## Adds [param amount] TP (negative amounts are ignored).
func add_points(amount: int) -> void:
	points += maxi(amount, 0)


## Element branch chosen this run (the one whose tier 1 is owned); CORE when none yet.
func chosen_branch() -> TechNodeData.Branch:
	for node: TechNodeData in _nodes:
		if node.branch != TechNodeData.Branch.CORE and node.tier == 1 and level_of(node) > 0:
			return node.branch
	return TechNodeData.Branch.CORE


## Player-facing state of [param node] (see State).
func state(node: TechNodeData) -> State:
	var level: int = level_of(node)
	if level >= node.max_level:
		return State.MAXED
	if node.branch == TechNodeData.Branch.CORE:
		return State.OWNED if level > 0 else State.AVAILABLE
	var chosen: TechNodeData.Branch = chosen_branch()
	if chosen != TechNodeData.Branch.CORE and chosen != node.branch:
		return State.BRANCH_LOCKED
	if node.tier >= 2 and _sibling_owned(node):
		return State.BRANCH_LOCKED
	if node.tier >= 2 and not _tier_owned(node.branch, node.tier - 1):
		return State.LOCKED
	return State.OWNED if level > 0 else State.AVAILABLE


## True when [param node] can take another level (or, maxed, another endless
## rank) now (rules and TP).
func can_buy(node: TechNodeData) -> bool:
	var current: State = state(node)
	var open: bool = current == State.AVAILABLE or current == State.OWNED or current == State.MAXED
	return open and points >= cost_of(node)


## Buys one level of [param node] (an endless rank when it is maxed) when
## can_buy allows it; returns whether it did.
func buy(node: TechNodeData) -> bool:
	if not can_buy(node):
		return false
	points -= cost_of(node)
	if level_of(node) >= node.max_level:
		_ranks[node.id] = rank_of(node) + 1
	else:
		_levels[node.id] = level_of(node) + 1
	return true


## Spends [param amount] TP (no more than owned) and returns how many were spent
## (the TP → gold exchange; Main turns them into gold).
func spend_points(amount: int) -> int:
	var spent: int = clampi(amount, 0, points)
	points -= spent
	return spent


## True when the other tier-2 option of [param node]'s branch is owned.
func _sibling_owned(node: TechNodeData) -> bool:
	for other: TechNodeData in _nodes:
		if other != node and other.branch == node.branch and other.tier == node.tier \
				and other.slot != node.slot and level_of(other) > 0:
			return true
	return false


## True when some node of [param branch] at [param tier] is owned.
func _tier_owned(branch: TechNodeData.Branch, tier: int) -> bool:
	for other: TechNodeData in _nodes:
		if other.branch == branch and other.tier == tier and level_of(other) > 0:
			return true
	return false
