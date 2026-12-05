class_name Boss
extends Enemy
## 층 보스 공통: EnemyManager는 보스의 이동·공격을 직접 하지 않고 think()를 부른다.
## 체력 절반에서 2위상. 무기·스킬 피해·원소 효과는 일반 적과 같다.

signal phase_changed(phase: int)

var boss_name := ""
var phase := 1
var player: Player
## 투사체·예고 표시를 붙일 곳 (Main.fx_layer), 바닥 흔적 (Main.floor_layer)
var world: Node2D
var floor_layer: Node2D
var dungeon: DungeonFloor
var max_hp_value := 1.0


func setup_boss(m: EnemyManager, p: Player, w: Node2D, fl: Node2D, d: DungeonFloor) -> void:
	manager = m
	player = p
	world = w
	floor_layer = fl
	dungeon = d
	max_hp_value = hp


func hp_ratio() -> float:
	return clampf(hp / maxf(max_hp_value, 1.0), 0.0, 1.0)


func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_force: float = 0.0, crit: bool = false, proc: bool = true) -> void:
	super.take_damage(amount, knock_dir, knock_force, crit, proc)
	if not dead and phase == 1 and hp_ratio() <= 0.5:
		phase = 2
		_on_phase2()
		phase_changed.emit(phase)


## 매 물리 프레임 (EnemyManager가 부름)
func think(_delta: float) -> void:
	pass


func _on_phase2() -> void:
	pass
