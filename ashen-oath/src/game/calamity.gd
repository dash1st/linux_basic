class_name Calamity
extends Node
## 0.23 만렙 뒤 재앙 (사용자 요청 "만렙 찍고 나면 가만히 있어도 몬스터가 죽어서 조작감이 없고 잠이 온다 —
## 계속 쫄깃한 맛을 살릴 방법": 공격이 안 통하는 몹, 닿으면 묶이는 몹, 랜덤 패턴 퍼즐).
## 만렙(LevelCap)이 되면 켜지고, INTERVAL마다 재앙 하나가 온다 (보스전 중엔 쉼). 오래 버틸수록 간격이 짧아지고 많아진다.
##  wraiths — 불멸의 망령: 무기가 안 통하고 자동 조준에도 안 잡힌다. 쫓아와 닿으면 아프다 → 계속 피해 다녀야 한다 (LIFE초 뒤 사라짐)
##  ghouls  — 사슬 망자: 맞으면 제자리에 묶이고 화살표 퍼즐(BindQTE)을 풀어야 풀린다
##  meteors — 운석 비: 플레이어 둘레에 원 예고가 세 차례 → 폭발 (계속 움직여야 한다)
## 재앙을 버틸 때마다 잿불 (판 끝에 더해짐). 협동: 방장만 정한다 (망령·망자는 보통 적처럼 손님에게 보인다).

const WRAITH := preload("res://assets/data/enemies/wraith.tres")
const GHOUL := preload("res://assets/data/enemies/chain_ghoul.tres")
const KINDS := ["wraiths", "ghouls", "meteors"]
const TITLES := {"wraiths": "재앙 — 불멸의 망령 (무기가 안 통한다! 피해라)", "ghouls": "재앙 — 사슬 망자 (붙잡히면 화살표를 풀어라)",
	"meteors": "재앙 — 운석 비 (멈추지 마라)"}
## 망령이 머무는 시간 (초)
const WRAITH_LIFE := 14.0

## 만렙에 머문 시간 (초) — 퍼즐 길이도 이걸 본다
static var cap_t := 0.0

var main: Main
var qte: BindQTE
var _next := 20.0
var _announced := false
var _last := ""


static func attach(m: Main) -> Calamity:
	cap_t = 0.0
	var c := Calamity.new()
	c.name = "Calamity"
	c.main = m
	m.add_child(c)
	c.qte = BindQTE.attach(m)
	return c


static func cap_minutes() -> float:
	return cap_t / 60.0


## 다음 재앙까지 (초): 32초 → 만렙 6분 뒤 14초
func interval() -> float:
	return clampf(32.0 - cap_t / 20.0, 14.0, 32.0)


## 한 번에 몇 배 (1 → 만렙 1분마다 +1, 최대 5)
func strength() -> int:
	return mini(1 + int(cap_t / 60.0), 5)


func _physics_process(delta: float) -> void:
	if main == null or main.won or main.player.dead or main.is_coop_guest():
		return
	if not LevelCap.reached(main.level):
		return
	if not _announced:
		_announced = true
		main.screen_fx.cutin("재앙이 깨어난다 — 이제부터 버티는 싸움", Color("c79bff"), 1.0)
	cap_t += delta
	if main.boss != null and not main.boss.dead:
		return  # 보스전은 보스에 집중
	_next -= delta
	if _next > 0.0:
		return
	_next = interval()
	var kind: String = KINDS.pick_random()
	while kind == _last:
		kind = KINDS.pick_random()
	trigger(kind)


## 재앙 하나 (테스트에서 바로 부를 수 있게 public)
func trigger(kind: String) -> void:
	_last = kind
	var n := strength()
	main.screen_fx.cutin(TITLES[kind], Color("c79bff"), 0.9)
	Net.inst.send(0, "cutin", [TITLES[kind], Color("c79bff")])
	match kind:
		"wraiths":
			for i in 1 + n:
				_spawn(WRAITH)
		"ghouls":
			for i in 2 + n:
				_spawn(GHOUL)
		"meteors":
			_meteors(3 + n)
	main.combo_embers += 10 + 5 * n
	Fx.text(main.fx_layer, main.player.body_center() - Vector2(0, 30), "재앙 보상 잿불 +%d" % (10 + 5 * n), UiKit.GOLD, 8)


func _spawn(def: EnemyDef) -> Enemy:
	var pos := main.spawner.find_spawn_point()
	if pos == Vector2.INF:
		pos = main.player.global_position + Vector2.from_angle(randf() * TAU) * 200.0
	# 너무 멀면 당겨 온다 (망령은 금방 와야 긴장된다)
	pos = main.player.global_position + (pos - main.player.global_position).limit_length(220.0)
	return main.enemies.spawn(def, pos)


func _meteors(per_wave: int) -> void:
	for wave in 3:
		var people: Array = main.enemies.targets if main.enemies.targets.size() > 1 else [main.player]
		var spots: Array[Vector2] = []
		for t in people:
			if not is_instance_valid(t) or t.dead:
				continue
			spots.append(t.global_position)  # 한 발은 꼭 발밑
			for i in per_wave - 1:
				spots.append(t.global_position + Vector2.from_angle(randf() * TAU) * randf_range(24.0, 80.0))
		var marks := []
		for p in spots:
			marks.append(Telegraph.circle(main.floor_layer, p, 18.0, 0.9, Color(2.0, 0.7, 1.6)))
		await get_tree().create_timer(0.9, false).timeout
		if not is_instance_valid(main) or main.won:
			return
		var dmg := 12.0 * main.enemies.dmg_mult * PowerScale.dmg_mult()
		for i in spots.size():
			if is_instance_valid(marks[i]):
				marks[i].queue_free()
			Fx.ring(main.fx_layer, spots[i], 18.0, Color(2.0, 0.7, 1.6), 0.3)
			for t in people:
				if is_instance_valid(t) and not t.dead:
					var rel: Vector2 = t.global_position - spots[i]
					if Vector2(rel.x, rel.y / 0.62).length() <= 18.0:
						t.hurt(dmg, spots[i])
		Sfx.play("explode")
		await get_tree().create_timer(0.5, false).timeout
		if not is_instance_valid(main):
			return
