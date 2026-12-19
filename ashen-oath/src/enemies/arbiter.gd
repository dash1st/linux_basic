class_name Arbiter
extends Boss
## 협동 전용 7층 최종 보스 "균형의 심판자". **서로 다른 직업이 함께해야만 이긴다.**
## - 모습 4가지(야수·갑옷·언데드·악마)를 ASPECT_TIME마다 바꾼다. 모습마다 그 종족에 약한 직업의 힘은 아예 안 통하고(무적),
##   강한 직업은 x1.5. (Affinity.TYPES — 예: 갑옷 모습엔 방패기사가 못 때림, 원소술사가 x1.5)
## - 모습마다 봉인(최대 체력 SEAL_FRAC)이 있다. 시간 안에 봉인을 깨면 3초 기절 + 받는 피해 x1.5.
##   못 깨면 2초 예고 뒤 **심판** — 화면 전체, 막기·구르기·방패 모두 소용없이 모두 쓰러진다.
##   → 같은 직업 둘이면 그 직업이 안 통하는 모습에서 반드시 심판을 받는다.
## - 공격: 균형의 칼날(십자 띠 4줄, 2위상 8줄) / 속성 탄막(사방 12발, 2위상 18발)

const ASPECTS := ["beast", "armored", "undead", "demon"]
const ASPECT_TIME := 15.0
const SEAL_FRAC := 0.035
const JUDGE_WARN := 2.0
const BLADE_WINDUP := 1.0
const BLADE_LEN := 220.0
const BLADE_WIDTH := 12.0
## 협동 손님 화면: 지금 안 통하는 계열 (방장이 "aspect"로 알려 줌)
static var guest_immune := ""
## 0.21.1 혼자 맹세의 시련(OathTrial): 안 통하는 모습에도 여섯 맹세의 메아리가 대신 쳐서 OathTrial.ECHO배
static var echo := false

var aspect := 0
var aspect_t := ASPECT_TIME
var seal := 0.0
var seal_max := 1.0
## 봉인을 깬 뒤 남은 약점 시간
var broken_t := 0.0
## 심판 예고 남은 시간 (>0이면 곧 심판)
var judge_t := 0.0
var _attack_t := 3.0
var _blades: Array[Telegraph] = []
var _blade_t := 0.0
var _note_t := 0.0
var _seal_bar: SealBar


func _init() -> void:
	boss_name = "균형의 심판자"
	phase2_text = "심판자가 저울을 기울인다!"


func setup_boss(m: EnemyManager, p: Player, w: Node2D, fl: Node2D, d: DungeonFloor) -> void:
	super.setup_boss(m, p, w, fl, d)
	seal_max = max_hp_value * SEAL_FRAC
	_seal_bar = SealBar.new()
	_seal_bar.arb = self
	_seal_bar.position = Vector2(0, -radius * 2.0 - 22.0)
	add_child(_seal_bar)
	_enter_aspect(0)


func race() -> String:
	return ""


func aspect_race() -> String:
	return ASPECTS[aspect]


## 이 모습에 안 통하는 계열 (그 종족에 약한 계열)
func immune_type() -> String:
	return immune_for(aspect_race())


static func immune_for(race: String) -> String:
	for ty in Affinity.TYPES:
		if Affinity.TYPES[ty][1] == race:
			return ty
	return ""


## 화면 표시·협동 전송용: [모습 번호, 봉인 비율, 모습 남은 비율, 심판 예고 남은 초]
func info() -> Array:
	return [aspect, clampf(seal / maxf(seal_max, 1.0), 0.0, 1.0), clampf(aspect_t / ASPECT_TIME, 0.0, 1.0), maxf(judge_t, 0.0)]


func strong_type() -> String:
	for ty in Affinity.TYPES:
		if Affinity.TYPES[ty][0] == aspect_race():
			return ty
	return ""


func src_mult(hero_id: String) -> float:
	var ty := Affinity.type_of(hero_id)
	var m := 1.5 if ty == strong_type() else 1.0
	if broken_t > 0.0:
		m *= 1.5
	return m


func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_force: float = 0.0, crit: bool = false, proc: bool = true) -> void:
	if dead:
		return
	var src := remote_hero if _remote_hit else local_hero
	if Affinity.type_of(src) == immune_type() and echo:
		amount *= OathTrial.ECHO
		var now0 := Time.get_ticks_msec() / 1000.0
		if now0 - _note_t > 3.0:
			_note_t = now0
			Fx.text(get_parent(), body_center() - Vector2(0, radius + 14), "맹세의 메아리가 대신 친다", Color("ffe98a"), 10)
	elif Affinity.type_of(src) == immune_type():
		_flash = 0.04
		var now := Time.get_ticks_msec() / 1000.0
		if now - _note_t > 2.0:
			_note_t = now
			Fx.text(get_parent(), body_center() - Vector2(0, radius + 14),
				"%s의 힘이 통하지 않는다" % Affinity.TYPE_NAMES[immune_type()], Color("bfb8d0"), 10)
		return
	var before := hp
	super.take_damage(amount, Vector2.ZERO, 0.0, crit, proc)  # 밀리지 않는다
	if seal > 0.0:
		seal -= before - hp
		if seal <= 0.0:
			_break_seal()


func _enter_aspect(i: int) -> void:
	aspect = i % ASPECTS.size()
	aspect_t = ASPECT_TIME
	seal = seal_max
	judge_t = 0.0
	var r := aspect_race()
	sprite.modulate = Affinity.RACE_COLORS[r].lightened(0.2)
	var txt := "%s의 모습 — %s %s" % [Affinity.RACE_NAMES[r], Affinity.TYPE_NAMES[immune_type()], "약해짐" if echo else "안 통함"]
	Net.inst.send(0, "aspect", [immune_type(), r])
	cutin_requested.emit(txt, Affinity.RACE_COLORS[r])
	Net.inst.send(0, "cutin", [txt, Affinity.RACE_COLORS[r]])


func _break_seal() -> void:
	seal = 0.0
	judge_t = 0.0
	broken_t = 3.0
	stun(3.0)
	cutin_requested.emit("봉인 파괴!", Color("ffe98a"))
	Net.inst.send(0, "cutin", ["봉인 파괴!", Color("ffe98a")])
	Fx.ring(world, body_center(), 60.0, Color(2.2, 2.0, 1.2), 0.5)
	shake_requested.emit(4.0)


func think(delta: float) -> void:
	broken_t = maxf(0.0, broken_t - delta)
	# 모습 바꾸기 / 심판
	if judge_t > 0.0:
		judge_t -= delta
		if judge_t <= 0.0:
			_judge()
			_enter_aspect(aspect + 1)
		step(delta, Vector2.ZERO)
		return
	aspect_t -= delta
	if aspect_t <= 0.0:
		if seal > 0.0:
			judge_t = JUDGE_WARN
			Telegraph.circle(floor_layer, global_position, 900.0, JUDGE_WARN, Color(2.2, 2.0, 1.0))
			cutin_requested.emit("심판이 내린다! 봉인을 깨라!", Color("ffe98a"))
			Net.inst.send(0, "cutin", ["심판이 내린다! 봉인을 깨라!", Color("ffe98a")])
			step(delta, Vector2.ZERO)
			return
		_enter_aspect(aspect + 1)
	if stun_t > 0.0:
		step(delta, Vector2.ZERO)
		return
	_blade_tick(delta)
	# 느리게 다가간다
	var desired := Vector2.ZERO
	var tg := _nearest_target()
	if tg != null:
		var to := tg.global_position - global_position
		if to.length() > 50.0:
			desired = to.normalized() * def.speed * speed_mult()
	_attack_t -= delta
	if _attack_t <= 0.0 and _blades.is_empty():
		_attack_t = 3.2 if phase == 1 else 2.4
		if randf() < 0.5:
			_start_blades()
		else:
			_volley()
	step(delta, desired)


func _nearest_target() -> Node2D:
	var best: Node2D = null
	var bd := INF
	for t in targets():
		var d: float = t.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = t
	return best


func _start_blades() -> void:
	var n := 4 if phase == 1 else 8
	var off := randf() * TAU
	for i in n:
		var d := Vector2.from_angle(off + TAU * i / n)
		var t := Telegraph.line(floor_layer, global_position, d, BLADE_LEN, BLADE_WINDUP, Color(2.2, 1.9, 1.0))
		t.width = BLADE_WIDTH
		_blades.append(t)
	_blade_t = BLADE_WINDUP


func _blade_tick(delta: float) -> void:
	if _blades.is_empty():
		return
	_blade_t -= delta
	if _blade_t > 0.0:
		return
	for t in targets():
		for b in _blades:
			if not is_instance_valid(b):
				continue
			var rel: Vector2 = t.global_position - b.global_position
			var along := rel.dot(b.dir)
			if along >= 0.0 and along <= b.length and absf(rel.cross(b.dir)) <= b.width:
				t.hurt(def.damage * damage_mult * 1.3, global_position, null)
				break
	_blades.clear()
	shake_requested.emit(3.0)


func _volley() -> void:
	var n := 12 if phase == 1 else 18
	var off := randf() * TAU
	for i in n:
		shoot(Vector2.from_angle(off + TAU * i / n), def.projectile_speed, def.damage * damage_mult * 0.7, "", 4.0)


## 심판: 막기·구르기·방패 모두 소용없이 모두 쓰러진다
func _judge() -> void:
	cutin_requested.emit("심판", Color("fff3c4"))
	Net.inst.send(0, "cutin", ["심판", Color("fff3c4")])
	shake_requested.emit(8.0)
	for t in targets():
		if t is ProxyPlayer:
			Net.inst.send((t as ProxyPlayer).peer_id, "judged", [])
			(t as ProxyPlayer).dead = true
		elif t is Player:
			(t as Player).judge()


## 머리 위 봉인 막대 + 모습 남은 시간. 방장은 arb에서, 손님(꼭두각시 위)은 data(Arbiter.info() 모양)에서 읽는다
class SealBar extends Node2D:
	var arb: Arbiter
	var data: Array = []

	func _ready() -> void:
		z_index = 40

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var d: Array = data
		if arb != null:
			if arb.dead:
				return
			d = arb.info()
		if d.size() < 4:
			return
		var w := 40.0
		var col: Color = Affinity.RACE_COLORS[Arbiter.ASPECTS[int(d[0])]]
		draw_rect(Rect2(-w / 2 - 1, -1, w + 2, 5), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(-w / 2, 0, w * float(d[1]), 3), Color("ffe98a") if float(d[3]) <= 0.0 else Color("ff5a5a"))
		# 남은 시간 (아래 가는 줄)
		draw_rect(Rect2(-w / 2, 4, w * float(d[2]), 1), col)


## 0.23 특수기 (BossSpecials) — 원래 패턴 위에 겹쳐 쓴다
func special_kit() -> Dictionary:
	return {"kinds": ["nova", "spiral", "lanes"], "flavor": "심판", "color": Color(1.8, 1.8, 1.0), "summon": null}
