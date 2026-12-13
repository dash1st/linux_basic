class_name Score
extends RefCounted
## Run score: kill points per enemy type plus a multi-kill bonus when one
## cannonball kills several enemies, and the best score to compare against; and
## the run's gold (EnemyData.gold × the gold multipliers, banked at game over).
## Pure logic, no nodes: the HUD listens to score_changed, Main reads the result
## at game over and persists the best through SaveData.
## Implements: design/game-brief.md (Goal & fail state), story-006-score-high-score,
## story-016-gold-armory (run gold; design/combat-v2.md §7).

## Emitted whenever the score changes, with the new total.
signal score_changed(score: int)
## Emitted whenever the run's gold changes, with the new total.
signal gold_changed(gold: int)

## Points scored this run.
var score: int = 0
## Highest score of any finished run (including this one once finish_run() ran).
var best_score: int = 0
## Whole gold earned this run.
var gold: int = 0
## Monsters killed this run (result screen, story-025-flow-polish).
var kills: int = 0

var _config: GameConfig
## Gold earned including fractions, so a +10% bonus on 1-gold monsters still adds up.
var _gold_exact: float = 0.0


## [param saved_best] is the best score loaded from disk (0 when none).
func _init(config: GameConfig, saved_best: int) -> void:
	_config = config
	best_score = maxi(saved_best, 0)


## Points for a kill that was the [param kill_index]-th kill (1-based) of one
## cannonball: data.points, plus multi_kill_bonus * (kill_index - 1) from the
## second kill on.
func points_for_kill(data: EnemyData, kill_index: int) -> int:
	return maxi(data.points, 0) + maxi(_config.multi_kill_bonus, 0) * maxi(kill_index - 1, 0)


## Adds the points for a kill (see points_for_kill) and returns them.
func add_kill(data: EnemyData, kill_index: int) -> int:
	kills += 1
	var gained: int = points_for_kill(data, kill_index)
	if gained > 0:
		score += gained
		score_changed.emit(score)
	return gained


## Adds the gold for killing a [param data] monster: data.gold × GameConfig.kill_gold_scale
## × [param multiplier] (Midas passive × armory gold gain). Fractions carry over between kills; returns
## the whole gold added now.
func add_gold(data: EnemyData, multiplier: float) -> int:
	var earned: float = maxf(data.gold * _config.kill_gold_scale * multiplier, 0.0)
	if earned <= 0.0:
		return 0
	_gold_exact += earned
	# The epsilon keeps 0.1 + 0.2 + ... sums from losing a coin to float error.
	var whole: int = floori(_gold_exact + 0.0001)
	var gained: int = whole - gold
	if gained > 0:
		gold = whole
		gold_changed.emit(gold)
	return gained


## Adds [param amount] whole gold that did not come from a kill (the TP → gold
## exchange, story-018-endless-tech); it is banked with the rest at the end of the run.
func add_bonus_gold(amount: int) -> void:
	if amount <= 0:
		return
	_gold_exact += amount
	gold += amount
	gold_changed.emit(gold)


## Takes up to [param amount] of this run's gold (spent on the service screen before
## the banked gold; design/combat-v4.md §5). Returns the whole gold taken.
func spend_gold(amount: int) -> int:
	var taken: int = clampi(amount, 0, gold)
	if taken <= 0:
		return 0
	gold -= taken
	_gold_exact -= taken
	gold_changed.emit(gold)
	return taken


## Ends the run: when the score beats the best, it becomes the best. Returns
## true for a new best (a score of 0 never is one).
func finish_run() -> bool:
	if score > best_score:
		best_score = score
		return true
	return false
