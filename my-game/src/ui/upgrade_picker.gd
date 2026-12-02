class_name UpgradePicker
extends CanvasLayer
## Between-wave card picker: dims the frozen field, shows "WAVE n CLEAR" and one
## large card per offered upgrade. Cards ignore taps for a short delay after they
## appear (so the release that cleared the wave cannot pick one), then the first
## tapped card is reported through upgrade_chosen. Main applies it.
## Implements: story-005-upgrade-cards (card picker), story-013-sub-weapons-cards (offers with levels).

## Emitted once per picker, when the player taps a card.
signal upgrade_chosen(offer: CardOffer)

const CARD_SCENE: PackedScene = preload("res://src/ui/upgrade_card.tscn")
## Card tint while they still ignore taps.
const LOCKED_MODULATE := Color(0.55, 0.55, 0.55, 1.0)

var _lock_left: float = 0.0

@onready var _title_label: Label = $TitleLabel
@onready var _cards: VBoxContainer = $Cards


func _ready() -> void:
	visible = false
	set_process(false)


## Shows the picker for the cleared [param wave_number] with one card per entry of
## [param offers]; the cards accept taps after [param input_delay] seconds.
func show_choices(wave_number: int, offers: Array[CardOffer], input_delay: float) -> void:
	for old_card: Node in _cards.get_children():
		_cards.remove_child(old_card)
		old_card.queue_free()
	_title_label.text = "%s %d %s" % [tr("웨이브"), wave_number, tr("클리어")]
	for offer: CardOffer in offers:
		var card: UpgradeCard = CARD_SCENE.instantiate()
		_cards.add_child(card)
		card.show_offer(offer)
		card.pressed.connect(_on_card_pressed.bind(offer))
	_lock_left = input_delay
	_set_locked(true)
	set_process(true)
	visible = true


func _process(delta: float) -> void:
	_lock_left -= delta
	if _lock_left <= 0.0:
		_set_locked(false)
		set_process(false)


func _set_locked(locked: bool) -> void:
	for card_node: Node in _cards.get_children():
		var card: UpgradeCard = card_node
		card.disabled = locked
	_cards.modulate = LOCKED_MODULATE if locked else Color.WHITE


func _on_card_pressed(offer: CardOffer) -> void:
	# Lock first so a second tap in the same frame cannot pick another card.
	_set_locked(true)
	set_process(false)
	visible = false
	upgrade_chosen.emit(offer)
