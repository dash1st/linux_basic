extends Skill
## 방패기사 E — 전투 함성 (0.20.10, 사용자 요청으로 "도발 함성"에서 바꿈):
##  - 반경(radius, 기본 100) 안의 모든 적에게 피해. 몬스터 레벨이 높을수록 더 아프다 (레벨당 LEVEL_BONUS)
##    몬스터 레벨 = 층 + 정예 2 + 보스 3
##  - 반경 안의 적은 질량과 상관없이 반경 밖까지 밀려나고, stun초 동안 겁먹어 도망친다 (보스는 피해만)
##  - duration초(10) 동안 나는 받는 피해 × (1 - value) (-50%), 반경 안의 동료는 ALLY_MULT (-25%)

const LEVEL_BONUS := 0.35
const ALLY_MULT := 0.75

var _aura: Node2D


## 이 적의 몬스터 레벨
func monster_level(e: Enemy) -> int:
	var lv := 1
	if kit.main != null and "floor_num" in kit.main:
		lv = int(kit.main.floor_num)
	if e.elite:
		lv += 2
	if e.is_boss_unit():
		lv += 3
	return maxi(lv, 1)


## 반경 밖까지 가려면 필요한 밀치기 빠르기 (밀치기는 초당 600씩 줄어든다 → v² = 2·600·거리)
static func push_speed(dist_from_center: float, radius: float) -> float:
	var need := maxf(radius + 14.0 - dist_from_center, 10.0)
	return sqrt(2.0 * 600.0 * need)


func _activate() -> void:
	var p := kit.player
	var c := p.body_center()
	var r := area()
	for e in kit.enemies.in_radius(c, r):
		var lv := monster_level(e)
		var out := e.global_position - p.global_position
		var d := out.length()
		out = out / d if d > 0.5 else Vector2.RIGHT.rotated(randf() * TAU)
		RunStats.src = "skill"
		e.take_damage(dmg() * (1.0 + LEVEL_BONUS * (lv - 1)), Vector2.ZERO, 0.0, crit)
		if e.dead:
			continue
		e.shove(out * push_speed(d, r), def.stun, p.global_position)
	p.damage_taken_mult = 1.0 - def.value
	if kit.main != null and kit.main.has_method("shield_partner"):
		kit.main.shield_partner(def.duration, ALLY_MULT, r)
	# 연출: 크게 퍼지는 두 겹 고리, 화면 흔들림, 글자
	Fx.ring(kit.world, c, r, Color(2.2, 1.0, 0.45), 0.45)
	Fx.ring(kit.world, c, r * 0.55, Color(2.4, 1.5, 0.7), 0.3)
	Fx.text(kit.world, c - Vector2(0, 20), "전투 함성!", Color("ffb067"), 12)
	kit.camera.shake(4.0)
	if kit.time_fx != null:
		kit.time_fx.hitstop(0.05)
	Sfx.play("shout")
	if is_instance_valid(_aura):
		_aura.queue_free()
	_aura = GuardAura.new()
	p.add_child(_aura)


func _finish() -> void:
	kit.player.damage_taken_mult = 1.0
	if is_instance_valid(_aura):
		_aura.queue_free()


## 함성 지속 중 플레이어 주위의 붉은 기운
class GuardAura extends Node2D:
	var _t := 0.0

	func _ready() -> void:
		show_behind_parent = true  # 플레이어 그림 뒤 (z_index -1이면 바닥 아래로 숨어 안 보였음)
		position = Vector2(0, -2)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var a := 0.35 + 0.15 * sin(_t * 8.0)
		draw_arc(Vector2.ZERO, 11.0, 0, TAU, 20, Color(2.0, 0.8, 0.4, a), 1.5)
		draw_circle(Vector2.ZERO, 10.0, Color(1.5, 0.5, 0.3, a * 0.25))
