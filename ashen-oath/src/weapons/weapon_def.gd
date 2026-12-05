class_name WeaponDef
extends Resource
## 자동 무기 데이터. assets/data/weapons/*.tres
## 레벨 L의 능력치 = 기본값 + level_stats[0..L-2]의 합.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## 카드 아이콘 (0x72 이름)
@export var icon: String = "weapon_regular_sword"
@export var max_level: int = 5

@export_group("Base")
@export var damage: float = 10.0
## 발동 간격 (초)
@export var cooldown: float = 1.0
## 범위·폭발 반경 (px)
@export var area: float = 20.0
## 투사체 속도 (px/s)
@export var speed: float = 0.0
## 한 번에 나가는 개수
@export var amount: int = 1
@export var knockback: float = 0.0

@export_group("Levels")
## 레벨업마다 더해지는 값: [{"damage": 4}, {"amount": 1}, ...] — 2레벨부터
@export var level_stats: Array = []
## 레벨업 카드 설명 (level_stats와 같은 순서)
@export var level_text: PackedStringArray = []


func stat(key: String, level: int) -> float:
	var v: float = get(key)
	for i in mini(level - 1, level_stats.size()):
		v += float(level_stats[i].get(key, 0.0))
	return v


func level_desc(next_level: int) -> String:
	var i := next_level - 2
	return level_text[i] if i >= 0 and i < level_text.size() else description
