class_name Boss
extends Enemy
## 층 보스 공통: EnemyManager는 보스의 이동·공격을 직접 하지 않고 think()를 부른다.
## 체력 절반에서 2위상. 무기·스킬 피해·원소 효과는 일반 적과 같다.

signal phase_changed(phase: int)
## 화면 흔들림 요청 (착지·내리찍기)
signal shake_requested(amount: float)
## 화면 가운데 큰 글자 요청 (잿빛 해일 등 꼭 봐야 하는 패턴)
signal cutin_requested(text: String, color: Color)

var boss_name := ""
## 층 중간 미니보스 (죽어도 층이 끝나지 않고 반지를 떨군다)
var is_mini := false
## 2위상 진입 컷인 글자
var phase2_text := "분노했다!"
var _armor_note_t := 0.0
var phase := 1
var player: Player
## 투사체·예고 표시를 붙일 곳 (Main.fx_layer), 바닥 흔적 (Main.floor_layer)
var world: Node2D
var floor_layer: Node2D
var dungeon: DungeonFloor
var max_hp_value := 1.0
## 0.23 최소 싸움 시간 (PowerScale.min_boss_time): 등장 시각과 그 시간
var _fight_start_ms := 0
var _min_time := 0.0


func setup_boss(m: EnemyManager, p: Player, w: Node2D, fl: Node2D, d: DungeonFloor) -> void:
	manager = m
	player = p
	world = w
	floor_layer = fl
	dungeon = d
	max_hp_value = hp
	_fight_start_ms = Time.get_ticks_msec()
	_min_time = PowerScale.min_boss_time() * (0.5 if is_mini else 1.0) if PowerScale.active else 0.0


func hp_ratio() -> float:
	return clampf(hp / maxf(max_hp_value, 1.0), 0.0, 1.0)


## 받는 피해 배율 (석상의 단단한 몸, 리치의 성물함 무적). 0이면 무적
func damage_scale() -> float:
	return 1.0


## 0.23 너무 빨리 깎이면 (최소 싸움 시간보다 앞서면) 넘친 피해를 줄인다 — 만렙 보스가 순식간에 녹지 않게.
## 지금까지 깎일 수 있는 몫(처음 12% + 지난 시간 ÷ 최소 시간)을 넘는 부분은 5%만 들어간다. 반환 = 이번 피해에 곱할 배율
func pace_scale(amount: float = 0.0) -> float:
	if _min_time <= 0.0 or dead or amount <= 0.0:
		return 1.0
	var t := (Time.get_ticks_msec() - _fight_start_ms) / 1000.0
	var allowed := clampf(0.12 + t / _min_time, 0.0, 1.0) * max_hp_value
	var room := maxf(allowed - (max_hp_value - hp), 0.0)
	if amount <= room:
		return 1.0
	return (room + (amount - room) * 0.05) / amount


## 피해가 줄었을 때 머리 위에 띄울 안내 (예: "룬을 노려라!")
func armor_hint() -> String:
	return ""


func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_force: float = 0.0, crit: bool = false, proc: bool = true) -> void:
	var k := damage_scale()
	k *= pace_scale(amount * maxf(k, 0.0))
	if k < 1.0 and not dead:
		var now := Time.get_ticks_msec() / 1000.0
		var hint := armor_hint() if damage_scale() < 1.0 else "버틴다! (아직 쓰러지지 않는다)"
		if now - _armor_note_t > 2.5 and hint != "":
			_armor_note_t = now
			Fx.text(get_parent(), body_center() - Vector2(0, radius + 12), hint, Color("bfb8d0"), 10)
		if k <= 0.0:
			_flash = 0.05
			return
		amount *= k
		proc = proc and damage_scale() >= 1.0  # 막히는 동안엔 원소 효과·치명타도 없다 (최소 싸움 시간으로 줄 때는 그대로)
	super.take_damage(amount, knock_dir, knock_force, crit, proc)
	if not dead and phase == 1 and hp_ratio() <= 0.5:
		phase = 2
		_on_phase2()
		phase_changed.emit(phase)


## 매 물리 프레임 (EnemyManager가 부름)
func think(_delta: float) -> void:
	pass


## 0.23 특수기 묶음 (BossSpecials): {"kinds": [...], "flavor": "잿불", "color": Color, "summon": EnemyDef}. 비면 특수기 없음
func special_kit() -> Dictionary:
	return {}


var _special_t := 8.0
var _special_last := ""


## 매 물리 프레임 (EnemyManager가 think 뒤에 부름): 주기마다 특수기 하나 (1위상 13초 · 2위상 9초, 만렙일수록 최대 35% 짧게)
func special_tick(delta: float) -> void:
	if dead or player == null or player.dead or stun_t > 0.0:
		return
	var kit := special_kit()
	var kinds: Array = kit.get("kinds", [])
	if kinds.is_empty():
		return
	_special_t -= delta
	if _special_t > 0.0:
		return
	var base := (13.0 if phase == 1 else 9.0) * (1.6 if is_mini else 1.0)
	_special_t = base * (1.0 - 0.35 * PowerScale.blend())
	var pick: String = kinds.pick_random()
	if kinds.size() > 1:
		while pick == _special_last:
			pick = kinds.pick_random()
	_special_last = pick
	BossSpecials.run(self, pick, kit.get("flavor", boss_name), kit.get("color", Color(2.0, 0.35, 0.3)), kit.get("summon", null))


func _on_phase2() -> void:
	pass


## 순간 공격이 맞을 수 있는 사람들 (협동이면 둘 다 — 손님 대역은 손님에게 넘긴다)
func targets() -> Array:
	if manager != null and manager.targets.size() > 1:
		return manager.targets.filter(func(t): return is_instance_valid(t) and not t.dead)
	return [player] if player != null and not player.dead else []


## 남는 장판(거미줄·독·충격파 등)이 판정할 사람: 이 화면의 내 캐릭터만 (손님은 자기 화면 복사본이 판정)
func local_player() -> Player:
	return manager.player if manager != null else player


## center에서 min_r~max_r 떨어진, 막히지 않은 바닥 점 (새 보스들이 쓴다)
func free_spot(center: Vector2, min_r: float, max_r: float, clearance: float = 10.0) -> Vector2:
	var r := dungeon.floor_rect().grow(-20.0)
	for i in 30:
		var p := center + Vector2.from_angle(randf() * TAU) * randf_range(min_r, max_r)
		p.x = clampf(p.x, r.position.x, r.end.x)
		p.y = clampf(p.y, r.position.y, r.end.y)
		if not dungeon.is_blocked(p, clearance):
			return p
	return Vector2(clampf(center.x, r.position.x, r.end.x), clampf(center.y, r.position.y, r.end.y))


## 투사체 하나 쏘기 (공통)
func shoot(dir: Vector2, speed: float, dmg: float, kind: String = "", life: float = 3.0) -> EnemyProjectile:
	var b := EnemyProjectile.new()
	b.position = body_center()
	b.velocity = dir.normalized() * speed
	b.damage = dmg
	b.kind = kind
	b.lifetime = life
	b.source = self
	b.player = player
	b.enemies = manager
	b.dungeon = dungeon
	b.floor_layer = floor_layer
	world.add_child(b)
	return b
