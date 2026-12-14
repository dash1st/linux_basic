extends Skill
## 0.20.11 원소술사 E — 원소 마법 (옛 원소 전환을 바꿈). 짧게 누르면 지금 마법, 길게 누르면 다음 마법으로 바꾼다
## (SkillSet이 hold_switch를 보고 처리, 누르고 있으면 0.5초마다 계속 바뀜. 재사용 대기 중에도 바꿀 수 있다).
##   화염 장판 — 쓴 자리(화면 가운데)에 화면을 거의 채우는 불바다. 점점 작아지다 꺼짐. 몬스터 레벨마다 더 아프게
##   블리자드 — 화면의 모든 적을 얼려 멈춘다 (보스는 짧게). 피해는 약함
##   골렘 소환 — 느리지만 단단한 골렘. 적의 어그로를 모두 가져가고, 곁에 있으면 술사 대신 맞는다. 내려치기가 세다
## 재사용 대기는 마법마다 다르다 (COOLDOWNS × 대기 배율). def.damage = 기본 피해

const SPELLS := ["fire", "ice", "earth"]
const NAMES := {"fire": "화염 장판", "ice": "블리자드", "earth": "골렘 소환"}
const SHORT := {"fire": "화염", "ice": "얼음", "earth": "대지"}
const COLORS := {"fire": Color(2.0, 0.8, 0.3), "ice": Color(0.8, 1.4, 2.2), "earth": Color(1.3, 1.2, 0.6)}
const COOLDOWNS := {"fire": 14.0, "ice": 16.0, "earth": 22.0}
## 화염 장판: 화면 거의 꽉 (반 폭 240·반 높이 135의 ~85%)
const FIRE_RX := 205.0
const FIRE_RY := 118.0
const FIRE_LIFE := 9.0
## 블리자드: 얼리는 시간 (보스는 짧게), 피해 = 기본 × ICE_DMG
const FREEZE := 4.0
const FREEZE_BOSS := 1.2
const ICE_DMG := 0.75
## 골렘: 체력 = GOLEM_HP × (1 + 0.35 × (층-1)) × 난이도 적 공격 배율, 내려치기 = 기본 × GOLEM_DMG × 층 배율
const GOLEM_HP := 380.0
const GOLEM_DMG := 5.0
const GOLEM_LIFE := 18.0

var spell := "fire"


func _on_setup() -> void:
	hold_switch = true
	Enemy.element = "fire"  # 원소술사의 공격은 늘 불 (화상)


func cooldown() -> float:
	return COOLDOWNS[spell] * kit.stats.cooldown_mult * kit.stats.bond_cooldown


## HUD 칸 이름 (2글자)
func current_name() -> String:
	return SHORT[spell]


## 동료 화면에 보낼 이름 (PartnerFx가 이걸로 어떤 마법인지 안다)
func net_title() -> String:
	return NAMES[spell]


func switch_next() -> void:
	spell = SPELLS[(SPELLS.find(spell) + 1) % SPELLS.size()]
	var p := kit.player
	var col: Color = COLORS[spell]
	Fx.text(kit.world, p.body_center() - Vector2(0, 22), NAMES[spell], Color(col.r * 0.55, col.g * 0.55, col.b * 0.55), 10)
	Fx.ring(kit.world, p.body_center(), 14.0, col, 0.2)
	Sfx.play("ping")


func floor_num() -> int:
	if kit.main != null and "floor_num" in kit.main:
		return int(kit.main.floor_num)
	return 1


func _activate() -> void:
	match spell:
		"fire":
			_fire()
		"ice":
			_ice()
		"earth":
			_earth()


func _fire() -> void:
	var p := kit.player
	var f := FireField.new()
	f.rx = FIRE_RX * kit.stats.area_mult
	f.ry = FIRE_RY * kit.stats.area_mult
	f.life = FIRE_LIFE
	f.damage = dmg()
	f.crit = crit
	f.floor_num = floor_num()
	f.enemies = kit.enemies
	var parent: Node = kit.enemies.floor_layer if kit.enemies.floor_layer != null and is_instance_valid(kit.enemies.floor_layer) else kit.world
	parent.add_child(f)
	f.global_position = p.global_position
	kit.screen_fx.flash(Color(2.0, 0.8, 0.3, 0.35), 0.2)
	kit.screen_fx.cutin("화염 장판", Color(1.0, 0.45, 0.15))
	kit.camera.shake(5.0)
	kit.time_fx.hitstop(0.05)
	Sfx.play("explode")


func _ice() -> void:
	var c := kit.camera.get_screen_center_position() if kit.camera != null else kit.player.global_position
	var n := Blizzard.cast(kit.enemies, c, FREEZE, FREEZE_BOSS, dmg() * ICE_DMG, crit, floor_num())
	var fx := Blizzard.new()
	kit.world.add_child(fx)
	fx.global_position = c
	kit.screen_fx.flash(Color(0.8, 1.2, 2.0, 0.45), 0.25)
	kit.screen_fx.cutin("블리자드", Color(0.45, 0.7, 1.0))
	kit.camera.shake(3.0)
	Fx.text(kit.world, kit.player.body_center() - Vector2(0, 30), "%d 얼림" % n if n > 0 else "블리자드!", Color(0.5, 0.75, 1.0), 9)
	Sfx.play("wall")


func _earth() -> void:
	var fl := floor_num()
	var power := 1.0 + 0.35 * (fl - 1)
	var hp := GOLEM_HP * power * float(Difficulty.info()["dmg"])
	var g := GuardianGolem.summon(kit.player, kit.enemies, hp, dmg() * GOLEM_DMG * power, GOLEM_LIFE, false)
	g.crit = crit
	kit.camera.shake(4.0)
	kit.screen_fx.cutin("골렘 소환", Color(0.65, 0.6, 0.3))
	Sfx.play("wall")
