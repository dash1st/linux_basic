class_name UpgradePool
extends RefCounted
## Pure card-draw logic: (pool, count, seeded RNG, run state) -> distinct valid offers.
## No nodes and no global randomness, so the same seed and state always offer the same cards.
## Implements: story-005-upgrade-cards (different cards, seed-reproducible),
## story-013-sub-weapons-cards (maxed and inapplicable cards leave the pool).


## Draws up to [param count] different cards from [param pool] that [param context]
## allows now (fewer when fewer are valid), each with its levels. The pool is not modified.
static func draw(pool: Array[UpgradeData], count: int, rng: RandomNumberGenerator,
		context: CardContext) -> Array[CardOffer]:
	var remaining: Array[UpgradeData] = []
	for card: UpgradeData in pool:
		if card != null and not remaining.has(card) and context.is_offerable(card):
			remaining.append(card)
	var picks: Array[CardOffer] = []
	while picks.size() < count and not remaining.is_empty():
		var choice: UpgradeData = remaining.pop_at(rng.randi_range(0, remaining.size() - 1))
		picks.append(context.offer_for(choice))
	return picks
