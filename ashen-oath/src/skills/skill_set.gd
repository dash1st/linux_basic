class_name SkillSet
extends Node
## 직업 스킬 묶음: Q·E 스킬 + R 궁극기, 분노 게이지, 패링 연계(확정 치명타).
## 키 입력을 읽어 발동하고, 매 물리 프레임 각 스킬의 tick()을 부른다.

signal used(slot: int, skill: Skill)
signal rage_changed(rage: float, max_rage: float)

## 슬롯: 0 = Q, 1 = E, 2 = R(궁극기)
const SLOT_ACTIONS := ["skill_1", "skill_2", "ultimate"]
const ULT := 2

## 방패기사 기본 구성 (M3에서 직업 데이터로 옮긴다)
const KNIGHT := [
	["res://assets/data/skills/charge.tres", "res://src/skills/charge_skill.gd"],
	["res://assets/data/skills/war_cry.tres", "res://src/skills/war_cry_skill.gd"],
	["res://assets/data/skills/bulwark.tres", "res://src/skills/bulwark_skill.gd"],
]

var config: GameConfig
var player: Player
var enemies: EnemyManager
var stats: PlayerStats
var world: Node2D
var camera: FollowCamera
var time_fx: TimeFx
var screen_fx: ScreenFx

var skills: Array[Skill] = []
var rage := 0.0
## 패링 연계 치명타가 유효한 시각 (Time.get_ticks_msec 기준)
var _combo_until := 0


func setup(cfg: GameConfig, p: Player, e: EnemyManager, s: PlayerStats, w: Node2D,
		cam: FollowCamera, tfx: TimeFx, sfx: ScreenFx) -> void:
	config = cfg
	player = p
	enemies = e
	stats = s
	world = w
	camera = cam
	time_fx = tfx
	screen_fx = sfx
	for pair: Array in KNIGHT:
		var sk: Skill = (load(pair[1]) as GDScript).new()
		sk.setup(load(pair[0]) as SkillDef, self)
		sk.name = sk.def.id
		add_child(sk)
		skills.append(sk)


func rage_full() -> bool:
	return rage >= config.rage_max


func add_rage(amount: float) -> void:
	amount *= stats.rage_mult
	if player.hp <= player.max_hp() * config.rage_low_hp:
		amount *= config.rage_low_hp_mult
	var before := rage
	rage = clampf(rage + amount, 0.0, config.rage_max)
	if rage != before:
		rage_changed.emit(rage, config.rage_max)


## 패링 성공 → 연계 창 열기. 성벽 중이면 지속 +1초
func on_parried() -> void:
	_combo_until = Time.get_ticks_msec() + int(config.parry_combo_window * 1000.0)
	add_rage(config.rage_per_parry)
	var ult := skills[ULT]
	if ult.is_active():
		ult.active_t += 1.0


func combo_active() -> bool:
	return Time.get_ticks_msec() < _combo_until


func can_use(slot: int) -> bool:
	if slot < 0 or slot >= skills.size():
		return false
	if slot == ULT and not rage_full():
		return false
	return skills[slot].ready_to_use()


func try_use(slot: int) -> bool:
	if not can_use(slot):
		return false
	var crit := combo_active()
	var sk := skills[slot]
	if not sk.use(crit):
		return false
	if crit:
		_combo_until = 0
		Fx.text(world, player.body_center() - Vector2(0, 22), "치명타!", Color("ffd34d"))
	if slot == ULT:
		rage = 0.0
		rage_changed.emit(rage, config.rage_max)
	used.emit(slot, sk)
	return true


func _physics_process(delta: float) -> void:
	if player == null or player.dead:
		return
	if player.input_enabled:
		for i in SLOT_ACTIONS.size():
			if Input.is_action_just_pressed(SLOT_ACTIONS[i]):
				try_use(i)
	for sk in skills:
		sk.tick(delta)
