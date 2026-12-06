class_name UpgradeCard
extends Button
## One tappable upgrade card: wooden pixel panel, icon, name, level line ("Lv a -> b"
## or NEW) and one-line effect, all read from a CardOffer. Display only;
## UpgradePicker listens to the Button's pressed signal.
## Implements: story-005-upgrade-cards (card UI, text and icon from data),
## story-013-sub-weapons-cards (EQUIP / +1 sub-weapon cards, current and next level),
## story-014-passives (passive cards: name, icon and next-level text from PassiveData).

@onready var _icon: TextureRect = $Icon
@onready var _name_label: Label = $NameLabel
@onready var _level_label: Label = $LevelLabel
@onready var _description_label: Label = $DescriptionLabel


func _ready() -> void:
	UiKit.densify_tree(self)


## Fills the card from [param offer]. Call after the card is in the tree.
func show_offer(offer: CardOffer) -> void:
	var upgrade: UpgradeData = offer.upgrade
	_icon.texture = upgrade.icon
	_name_label.text = upgrade.display_name
	_description_label.text = upgrade.description
	_level_label.text = "%s %d → %d" % [tr("Lv"), offer.from_level, offer.to_level]
	var passive: PassiveData = upgrade.passive
	if upgrade.category == UpgradeData.Category.PASSIVE and passive != null:
		_icon.texture = passive.icon
		_name_label.text = passive.display_name
		_description_label.text = passive.describe(offer.to_level)
		if offer.from_level == 0:
			_level_label.text = tr("새 패시브")
		return
	var weapon: SubWeaponData = upgrade.sub_weapon
	if upgrade.category != UpgradeData.Category.SUB_WEAPON or weapon == null:
		return
	if offer.is_new_weapon():
		_name_label.text = "%s %s" % [weapon.display_name, tr("장착")]
		_level_label.text = tr("신규")
		_description_label.text = weapon.description
	else:
		_name_label.text = "%s +1" % weapon.display_name
		_description_label.text = "%s %s → %s %s" % [tr("피해"),
			String.num(weapon.damage_at(offer.from_level), 1).trim_suffix(".0"),
			String.num(weapon.damage_at(offer.to_level), 1).trim_suffix(".0"), weapon.level_up_note]
