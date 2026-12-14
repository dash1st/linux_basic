class_name SkillSet
extends Node
## 직업 스킬 묶음: Q·E 스킬 + R 궁극기 (player.hero에서 읽음), 분노 게이지, 패링 연계(확정 치명타).
## 키 입력을 읽어 발동하고, 매 물리 프레임 각 스킬의 tick()을 부른다.

signal used(slot: int, skill: Skill)
signal rage_changed(rage: float, max_rage: float)

## 슬롯: 0 = Q, 1 = E, 2 = R(궁극기)
const SLOT_ACTIONS := ["skill_1", "skill_2", "ultimate"]
const ULT := 2
## 0.20.11 hold_switch 스킬: 이만큼 누르고 있으면 바꾸기, 계속 누르면 SWITCH_REPEAT마다 또
const HOLD_SWITCH := 0.35
const SWITCH_REPEAT := 0.5


var config: GameConfig
var player: Player
var enemies: EnemyManager
var stats: PlayerStats
var world: Node2D
var camera: FollowCamera
var time_fx: TimeFx
var screen_fx: ScreenFx
## 벽 판정 (순간이동 등, Main이 넣어줌)
var dungeon: DungeonFloor
## 협동 기능(동료 회복 등)을 부를 Main (Main이 넣어줌, 테스트에선 없을 수 있음)
var main: Node

var skills: Array[Skill] = []
var rage := 0.0
## 패링 연계 치명타가 유효한 시각 (Time.get_ticks_msec 기준)
var _combo_until := 0
## 슬롯마다 누르고 있는 시간 (-1 = 안 누름), 이번 누름에 바꿨는지
var _held := [-1.0, -1.0, -1.0]
var _switched := [false, false, false]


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
	var hero := p.hero
	for i in hero.skill_defs.size():
		var sk: Skill = (hero.skill_scripts[i] as GDScript).new()
		sk.setup(hero.skill_defs[i] as SkillDef, self)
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
		for i in mini(SLOT_ACTIONS.size(), skills.size()):
			if skills[i].hold_switch:
				_hold_input(i, delta)
			elif Input.is_action_just_pressed(SLOT_ACTIONS[i]):
				try_use(i)
	for sk in skills:
		sk.tick(delta)


## 길게 누르면 바꾸기 / 짧게 떼면 발동
func _hold_input(i: int, delta: float) -> void:
	var act: String = SLOT_ACTIONS[i]
	if Input.is_action_just_pressed(act):
		_held[i] = 0.0
		_switched[i] = false
	elif _held[i] >= 0.0 and Input.is_action_pressed(act):
		_held[i] += delta
		if _held[i] >= HOLD_SWITCH:
			skills[i].switch_next()
			_switched[i] = true
			_held[i] = HOLD_SWITCH - SWITCH_REPEAT
	elif _held[i] >= 0.0:
		if not _switched[i]:
			try_use(i)
		_held[i] = -1.0
