class_name TechTree
extends RefCounted
## Pure tech-tree state and rules for one run: tech points, node levels, what can
## be bought. No nodes, no randomness; Main owns one (the restart's scene reload
## makes a new one) and RunStats.rebuild() reads it.
## Rules (design/combat-v2.md §4): core nodes level up to max_level; an element
## branch's tier 1 needs no other branch chosen and buying it locks the other
## three; tier 2 needs that tier 1 and its A/B sibling not owned; tier 3 needs a
## tier 2 of the branch. Every level costs node.cost TP.
## Implements: story-012-cannon-tech-tree.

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


## Tree made of [param nodes] (GameConfig.tech_nodes), all at level 0, 0 TP.
func _init(nodes: Array[TechNodeData]) -> void:
	for node: TechNodeData in nodes:
		if node != null:
			_nodes.append(node)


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


## True when [param node] can take another level now (rules and TP).
func can_buy(node: TechNodeData) -> bool:
	var current: State = state(node)
	return (current == State.AVAILABLE or current == State.OWNED) and points >= node.cost


## Buys one level of [param node] when can_buy allows it; returns whether it did.
func buy(node: TechNodeData) -> bool:
	if not can_buy(node):
		return false
	points -= node.cost
	_levels[node.id] = level_of(node) + 1
	return true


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
