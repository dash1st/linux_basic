class_name Enemy
extends CharacterBody2D
## 적 한 마리. 이동 결정은 EnemyManager가 한꺼번에 하고, 여기서는 상태·그림·피격만 다룬다.
## 원점 = 발 위치. 충돌 레이어 3(적), 마스크 1(벽·장애물)만 → 플레이어·다른 적은 통과.
## 공격: 가까이 붙으면 windup초 동안 붉게 빛나며 멈춘 뒤 친다 (패링·구르기 타이밍).

signal died(enemy: Enemy)

const LAYER_ENEMY := 1 << 2
const BURN_COLOR := Color(1.8, 0.9, 0.5)
const SLOW_COLOR := Color(0.7, 1.1, 1.8)

## 플레이어 공격 공통 효과 (Main·스킬이 설정): 치명타 확률, 원소("" / fire / ice / lightning)
## 난이도 적 이동 속도 배율 (Difficulty.begin_run)
static var diff_speed := 1.0
## 난이도 경험치 배율 (적이 많이 나오는 난이도에서 레벨이 너무 빨리 오르지 않게)
static var diff_xp := 1.0
static var crit_chance := 0.0
static var element := ""
## 상성: 이 화면의 내 직업, 협동 동료(방장 화면에서 손님) 직업 — Affinity.mult로 피해 배율
static var local_hero := ""
static var remote_hero := ""
## 번개 연쇄용
static var manager: EnemyManager
const WINDUP_COLOR := Color(2.2, 0.7, 0.55)
const STUN_COLOR := Color(0.65, 0.7, 1.3)
const FREEZE_COLOR := Color(0.75, 1.5, 2.4)

var def: EnemyDef
var hp: float
var knock := Vector2.ZERO
## 이웃에게서 밀려나는 힘 (EnemyManager가 두 프레임마다 갱신)
var sep_push := Vector2.ZERO
var dead := false
var sprite: AnimatedSprite2D

## 기절 남은 시간 (움직이지도 공격하지도 못함)
var stun_t := 0.0
## 0.20.10 겁먹음 (전투 함성): 남은 동안 fear_from에서 멀어지는 쪽으로 도망, 공격 안 함
var fear_t := 0.0
var fear_from := Vector2.ZERO
## 0.20.11 블리자드로 얼어 있는 남은 시간 (모습만 — 멈춤은 stun_t)
var freeze_t := 0.0
## 공격 예고 남은 시간 (>0이면 예고 중)
var windup_t := 0.0
## 다음 공격까지
var attack_cd := 0.0
## 벽에 부딪히면 받을 추가 피해 (돌진에 밀려날 때 설정)
var slam_damage := 0.0
## 이 개체의 반경·피해·경험치 배율 (엘리트는 크다)
var radius := 5.0
var damage_mult := 1.0
var xp_mult := 1.0
var elite := false
## 생길 때 체력 (층 배율·엘리트 포함) — 처형 판정용
var spawn_hp := 1.0
## 이프리트(불꽃 정령) 분노: 체력이 절반 밑이면 분노 그림 + 25% 빠르게 (협동 손님 화면은 체력 동기화로 같이 바뀜)
var raged := false
## true면 무기·스킬 검색에 안 잡힌다 (보스가 천장에 매달린 동안)
var untargetable := false
## 협동: 방장이 붙인 번호, 손님 화면의 보여주기용 적(puppet)인지, 손님 화면에서 따라갈 위치
var net_id := 0
var puppet := false
var net_target := Vector2.ZERO
## 0.20.6 손님 화면 예측: 어림한 빠르기, 마지막으로 받은 시각(ms), 받은 뒤 지난 초
var net_vel := Vector2.ZERO
var net_at := 0
var net_age := 0.0
## 협동(방장): 지난 상태 전송 뒤 방장 쪽 공격으로 받은 피해 (손님 화면에 숫자로 보여 준다), 치명타 있었나
var net_dealt := 0.0
## 약점 노출(망치 파쇄·표창 표식 등): 남은 시간 동안 받는 피해 x1.25
var vuln_t := 0.0
var net_dealt_crit := false
var _remote_hit := false
## 협동 방장 화면: 마지막으로 때린 손님 번호 (경험치를 그 사람에게)
var _remote_peer := 0
## 손님 화면: 방장 쪽 보스·미니보스의 꼭두각시 (꼭두각시는 Boss 클래스가 아니라서 따로 표시)
var boss_puppet := false
var _remote_elem := ""
## 협동 콤보 표식: 표식 → 끝나는 시각(ms), 다음 콤보 가능 시각 (CoopCombo)
var marks := {}
var combo_ready := 0
## 생긴 뒤 지난 시간 (알 부화용)
var life_t := 0.0
var _base_scale := 1.0
var _shadow: EnemyShadows.Info  ## 0.20.7: 그림은 EnemyShadows가 모아 그린다
var _col: CollisionShape2D

## 상태 이상: 화상(초당 피해), 둔화
var burn_t := 0.0
var burn_dps := 0.0
var slow_t := 0.0
## 돌격 나팔 강화 남은 시간 (이동 x1.4, 피해 x1.3)
var buff_t := 0.0
## 0.23 특수기 (EnemySpecials): 다음 특수기까지 (<0 = 아직 안 정함), 방패 남은 시간
var special_t := -1.0
var shield_t := 0.0
var _burn_tick := 0.0
var _flash := 0.0
var _sprite_y := 0.0
## 그림 자체 배율 (BossArt 큰 그림은 보스 크기 배율을 되돌려 원래 픽셀 크기로)
var art_scale := 1.0
## 떠다니는 큰 그림 보스 (BossArt "lift"): 자세마다 정한 높이로 천천히 오르내리고 위아래로 흔들림
var _lift := {}
var _float_h := 0.0


func setup(d: EnemyDef) -> void:
	def = d
	hp = d.max_hp
	radius = d.radius
	attack_cd = randf_range(0.0, 0.3)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = LAYER_ENEMY
	collision_mask = 1

	var shape := CircleShape2D.new()
	shape.radius = d.radius
	_col = CollisionShape2D.new()
	_col.shape = shape
	_col.position = Vector2(0, -d.radius)
	add_child(_col)

	_shadow = EnemyShadows.Info.new()
	_shadow.scale = Vector2.ONE * (d.radius / 5.0)
	_shadow.visible = not Fx.low  # 저사양 모드: 그림자 끔

	sprite = AnimatedSprite2D.new()
	if ProcArt.has(d.sprite):
		sprite.sprite_frames = ProcArt.frames(d.sprite)
	elif BossArt.has(d.sprite):
		sprite.sprite_frames = BossArt.frames(d.sprite)
		art_scale = BossArt.art_scale(d.sprite)
		_lift = BossArt.lift(d.sprite)
	else:
		# 달리기 그림이 없는 것(강령술사)은 하나뿐인 애니메이션을 쓴다
		var anim := d.sprite + "_run_anim" if SpriteAtlas.has(d.sprite + "_run_anim_f0") else d.sprite + "_anim"
		sprite.sprite_frames = SpriteAtlas.sprite_frames("enemy_" + d.sprite, {"run": anim}, 9.0)
	var h := sprite.sprite_frames.get_frame_texture("run", 0).get_height()
	_sprite_y = (-h / 2.0 + 1) * art_scale
	sprite.position = Vector2(0, _sprite_y)
	sprite.play("run")
	sprite.frame = randi() % 4
	add_child(sprite)
	if d.carry == "sack":
		add_child(TreasureGoblin.SackFx.new())


## 엘리트로 만든다: 크고 단단하고 아프며, 죽으면 경험치를 많이 준다
func make_elite(hp_mult: float, dmg_mult: float, size_mult: float) -> void:
	elite = true
	hp *= hp_mult  # 층 배율이 이미 들어 있다
	spawn_hp = hp
	damage_mult *= dmg_mult
	xp_mult = 12.0 * diff_xp
	resize(size_mult)
	var ring := EliteRing.new()
	ring.radius = radius + 3.0
	add_child(ring)
	move_child(ring, 0)


## 크기 배율 (엘리트·미니보스): 그림·충돌·그림자
func resize(size_mult: float) -> void:
	radius = def.radius * size_mult
	_base_scale = size_mult
	(_col.shape as CircleShape2D).radius = radius
	_col.position = Vector2(0, -radius)
	_shadow.scale = Vector2.ONE * (radius / 5.0)
	sprite.position = Vector2(0, _sprite_y * size_mult)


## 고블린 족장의 돌격 나팔: seconds 동안 빠르고 아프게
func buff(seconds: float) -> void:
	buff_t = maxf(buff_t, seconds)


func speed_mult() -> float:
	var m := (0.55 if slow_t > 0.0 else 1.0) * diff_speed
	return m * (1.4 if buff_t > 0.0 else 1.0) * (1.25 if raged else 1.0)


## 몸통 가운데 (피격·투사체 판정용)
func body_center() -> Vector2:
	return global_position - Vector2(0, radius + 2)


## proc = 원소 효과·치명타 판정을 할지 (화상 피해·연쇄 번개 자체는 false)
func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_force: float = 0.0, crit: bool = false, proc: bool = true) -> void:
	if puppet and def != null and def.id == "arbiter" and Affinity.type_of(local_hero) == Arbiter.guest_immune:
		_flash = 0.04  # 손님: 심판자의 지금 모습엔 내 힘이 안 통한다 (방장에게 보내지도 않음)
		return
	if dead:
		return
	if def.special == "immortal":
		_flash = 0.03  # 0.23 불멸의 망령: 무기가 안 통한다
		return
	# 0.20.18 지형지물(통·기둥)은 효과 범위에 진짜 적이 있을 때만 맞는다 (헛되이 터지지 않게). 연쇄 폭발·기둥에 깔림(9000+)은 그대로
	if def.prop != "" and amount < 9000.0 and not Terrain.armed(self):
		_flash = 0.03
		return
	if proc and not crit and crit_chance > 0.0 and randf() < crit_chance:
		crit = true
		amount *= 2.0
	# 0.22 깊은 테크 트리: 때린 무기(RunStats.src)의 2차 갈래·진화 perk와 직업 공명
	var wsrc := RunStats.src
	if not _remote_hit and DeepPerks.active:  # 출처가 내 무기일 때만 (독 연기처럼 proc 없는 무기 피해도)
		var pr := DeepPerks.pre_hit(self, wsrc, amount, crit)
		amount = pr[0]
		crit = pr[1]
	# 상성 (원본 공격에만 — 화상·연쇄는 이미 배율이 들어간 피해에서 나온다. 손님 피해는 손님 쪽에서 곱해 옴)
	var aff := 1.0
	if proc and not _remote_hit:
		aff = Affinity.mult_race(local_hero, race())
		amount *= aff
	if shield_t > 0.0:
		amount *= EnemySpecials.SHIELD_CUT  # 0.23 방패 특수기
	if vuln_t > 0.0 and not puppet:  # 0.20.19 동료(손님)가 넣은 피해에도 (그물·표식 연계)
		amount *= 1.25
	var src := remote_hero if _remote_hit else local_hero
	amount *= src_mult(src)
	var col := Color("ffd34d") if crit else Color("fff3c4")
	if aff > 1.01:
		col = Color("ff9a3d")
	elif aff < 0.99:
		col = Color("8c8c96")
	if puppet:
		# 손님 화면: 맞은 모습만 보여 주고 실제 피해는 방장에게 보낸다 (내 원소 효과·치명타·상성 포함)
		_flash = 0.08
		Fx.damage_number(get_parent(), body_center(), amount, col, crit or aff > 1.01)
		Sfx.play("hit_heavy" if crit else "hit")
		Net.inst.send_hit(net_id, amount, knock_dir, knock_force, crit, element if proc else "")
		if DeepPerks.active:
			DeepPerks.post_hit(self, wsrc, amount, hp - amount <= 0.0)
		if def.prop == "":
			RunStats.dealt(minf(amount, maxf(hp, 0.0)), false)  # 손님: 처치는 방장이 정하므로 피해만
		else:
			RunStats.src = ""
		return
	if proc and element != "":
		_apply_element(amount)
	if not _remote_hit and def.prop == "":
		RunStats.dealt(minf(amount, maxf(hp, 0.0)), hp - amount <= 0.0)
	elif def.prop != "":
		RunStats.src = ""
	hp -= amount
	if def.prop == "" and not (self is Boss):
		PowerScale.on_hit(amount)  # 0.23 전투력 연동 (넘친 피해 포함, 동료 피해도)
	if not _remote_hit:
		net_dealt += amount
		net_dealt_crit = net_dealt_crit or crit
	_flash = 0.08
	if knock_force > 0.0:
		knock += knock_dir.normalized() * knock_force / (def.mass * (4.0 if elite else 1.0))
	if _remote_hit:  # 방장 화면: 동료(손님)가 넣은 피해는 하늘색
		Fx.damage_number(get_parent(), body_center(), amount, CoopSync.PARTNER_CRIT if crit else CoopSync.PARTNER_NUM, crit)
	else:
		Fx.damage_number(get_parent(), body_center(), amount, col, crit or aff > 1.01)
		Sfx.play("hit_heavy" if crit else "hit")
	if hp <= 0.0:
		dead = true
		died.emit(self)
	if not _remote_hit and DeepPerks.active:
		DeepPerks.post_hit(self, wsrc, amount, dead)
	# 협동 콤보: 피해를 다 넣은 뒤에 (콤보 폭발이 이 적을 다시 때려도 두 번 죽지 않게)
	if CoopCombo.main != null and (proc or _remote_hit):
		CoopCombo.on_hit(self, src, _remote_elem if _remote_hit else element)


## 상성 종족 (Affinity.RACE, 모습을 바꾸는 보스는 덮어씀)
func race() -> String:
	return Affinity.race_of(def.id)


## 때린 사람 직업에 따른 추가 배율 (보스가 덮어씀 — 균형의 심판자 봉인)
func src_mult(_hero_id: String) -> float:
	return 1.0


## 방장 화면: 손님이 보낸 피해 (치명타·원소는 손님 쪽 것)
func remote_hit(amount: float, knock_dir: Vector2, knock_force: float, crit: bool, elem: String, peer: int = 0) -> void:
	if dead:
		return
	_remote_peer = peer
	if elem != "":
		_apply_element(amount, elem)
	_remote_hit = true
	_remote_elem = elem
	take_damage(amount, knock_dir, knock_force, crit, false)
	_remote_hit = false
	_remote_elem = ""


func _apply_element(amount: float, elem: String = "") -> void:
	if elem == "":
		elem = element
	match elem:
		"fire":
			burn_t = 2.0
			burn_dps = maxf(burn_dps, amount * 0.25)
		"ice":
			slow_t = 1.5
		"lightning":
			if manager != null and randf() < 0.35:
				var best: Enemy = null
				var best_d := 60.0 * 60.0
				for o in manager.in_radius(body_center(), 60.0):
					var d := o.body_center().distance_squared_to(body_center())
					if o != self and not o.dead and d < best_d:
						best = o
						best_d = d
				if best != null:
					Fx.bolt(get_parent(), body_center(), best.body_center())
					best.take_damage(amount * 0.6, Vector2.ZERO, 0.0, false, false)


## 약점 노출: seconds 동안 받는 피해 x1.25 (손님 화면이면 방장에게 알림 — 판정은 방장 쪽)
func expose(seconds: float) -> void:
	if puppet:
		Net.inst.send(Net.inst.host_id, "vuln", [net_id, seconds])
		vuln_t = maxf(vuln_t, seconds)  # 손님 화면: 표시·조준 우선순위용 (피해 배율은 방장이 정한다)
		return
	vuln_t = maxf(vuln_t, seconds)


## 보스·미니보스인가 (손님 화면 꼭두각시 포함) — 자동 무기 기절 제외 등
func is_boss_unit() -> bool:
	return self is Boss or boss_puppet


## 기절: 예고 중이던 공격도 취소된다
func stun(seconds: float) -> void:
	if puppet:
		Net.inst.send_stun(net_id, seconds)
		stun_t = maxf(stun_t, seconds)
		windup_t = 0.0
		return
	stun_t = maxf(stun_t, seconds)
	windup_t = 0.0


## 0.20.10 무조건 밀쳐 내고 겁먹게 (질량·정예 무시). 손님 화면이면 방장에게 보낸다
func shove(vel: Vector2, fear_secs: float, from: Vector2) -> void:
	if dead:
		return
	if puppet:
		Net.inst.send(Net.inst.host_id, "shove", [net_id, vel, fear_secs, from])
		return
	knock = vel
	windup_t = 0.0
	if fear_secs > 0.0 and not is_boss_unit():
		fear_t = maxf(fear_t, fear_secs)
		fear_from = from


func is_winding_up() -> bool:
	return windup_t > 0.0


## EnemyManager가 매 물리 프레임 부른다.
func step(delta: float, desired: Vector2) -> void:
	velocity = desired + knock
	var fast := knock.length() > 60.0
	var pushed := knock.length_squared() > 4.0
	var before := global_position
	knock = knock.move_toward(Vector2.ZERO, 600.0 * delta)
	move_and_slide()
	# 0.20.13 (사용자 제보): 돌진·밀치기에 낀 적이 벽을 뚫고 맵 밖으로 나가 죽으면 상자가 벽 밖에 생겼다 → 밀려서 벽 안에 들어가면 제자리
	if pushed and manager != null and manager.dungeon != null and manager.dungeon.is_wall(global_position) \
			and not manager.dungeon.is_wall(before):
		global_position = before
		knock = Vector2.ZERO
	# 돌진에 밀려 벽·기둥에 부딪힘
	if slam_damage > 0.0:
		if fast and get_slide_collision_count() > 0:
			var dmg := slam_damage
			slam_damage = 0.0
			knock = Vector2.ZERO
			Fx.ring(get_parent(), body_center(), 14.0, Color(1.6, 1.3, 0.8))
			take_damage(dmg, Vector2.ZERO, 0.0, true)
		elif not fast:
			slam_damage = 0.0
	# 0.20.9: 거의 위아래로 갈 때는 그대로 (좌우로 떨며 뒷걸음처럼 보이지 않게)
	if absf(desired.x) > maxf(1.0, desired.length() * 0.3):
		sprite.flip_h = desired.x < 0
	if stun_t > 0.0:
		stun_t -= delta
	if fear_t > 0.0:
		fear_t -= delta
	if slow_t > 0.0:
		slow_t -= delta
	if buff_t > 0.0:
		buff_t -= delta
	if vuln_t > 0.0:
		vuln_t -= delta
	if burn_t > 0.0:
		burn_t -= delta
		_burn_tick += delta
		if _burn_tick >= 0.5:
			_burn_tick = 0.0
			take_damage(burn_dps * 0.5, Vector2.ZERO, 0.0, false, false)
		if burn_t <= 0.0:
			burn_dps = 0.0
	_update_visual(delta)


func _update_visual(delta: float) -> void:
	if def.sprite == "ifrit" and not raged and not dead and hp < spawn_hp * 0.5:
		_enrage()
	var c := Color.WHITE
	var squash := Vector2.ONE
	sprite.speed_scale = 1.0
	if freeze_t > 0.0:
		freeze_t -= delta
		c = FREEZE_COLOR
		sprite.speed_scale = 0.0
	elif stun_t > 0.0:
		c = STUN_COLOR
		sprite.speed_scale = 0.0
	elif windup_t > 0.0:
		# 예고: 붉게 깜빡이며 웅크린다
		var k := 1.0 - windup_t / maxf(def.windup, 0.01)
		c = Color.WHITE.lerp(WINDUP_COLOR, 0.5 + 0.5 * k)
		squash = Vector2(1.0 + 0.15 * k, 1.0 - 0.12 * k)
		sprite.speed_scale = 0.0
	elif burn_t > 0.0:
		c = BURN_COLOR
	elif slow_t > 0.0:
		c = SLOW_COLOR
	elif shield_t > 0.0:
		c = Color(0.7, 1.1, 2.0)  # 0.23 방패 특수기
	elif buff_t > 0.0:
		c = Color(1.7, 0.75, 0.6)
	elif raged and def.special == "enrage":
		c = Color(1.9, 0.6, 0.55)
	elif elite:
		c = Color(1.35, 1.15, 0.75)
	if c == Color.WHITE:
		c = def.tint
	if def.hatch_time > 0.0:
		# 알: 부화가 가까울수록 빠르게 꿈틀
		var k := clampf(life_t / def.hatch_time, 0.0, 1.0)
		var w := sin(life_t * (4.0 + 22.0 * k)) * (0.04 + 0.12 * k)
		squash = Vector2(1.0 + w, 1.0 - w)
		if k > 0.7:
			c = c.lerp(Color(1.6, 0.8, 0.8), (k - 0.7) / 0.3 * (0.5 + 0.5 * sin(life_t * 20.0)))
	if _flash > 0.0:
		_flash -= delta
		c = Color(4, 4, 4)
	sprite.modulate = c
	sprite.scale = squash * _base_scale * art_scale
	if not _lift.is_empty():
		_hover_visual(delta)


func _hover_visual(delta: float) -> void:
	var target: float = _lift.get(sprite.animation, 0.0)
	# 올라갈 땐 빨리, 내려앉을 땐 조금 더 빨리 (공격 자세로 바로 내려와 보이게)
	_float_h = move_toward(_float_h, target, delta * (40.0 if target > _float_h else 60.0))
	var bob := sin(Time.get_ticks_msec() * 0.0036) * 2.0 * clampf(_float_h / 7.0, 0.0, 1.0)
	sprite.position = Vector2(0, _sprite_y * _base_scale - _float_h - bob)
	var k := clampf(1.0 - (_float_h + bob) / 40.0, 0.55, 1.0)
	_shadow.scale = Vector2.ONE * (radius / 5.0) * k
	_shadow.modulate.a = 0.45 * k


func _enrage() -> void:
	raged = true
	var f := sprite.frame
	sprite.sprite_frames = ProcArt.frames("ifrit_rage")
	_sprite_y = -sprite.sprite_frames.get_frame_texture("run", 0).get_height() / 2.0 + 1
	sprite.position = Vector2(0, _sprite_y * _base_scale)
	sprite.play("run")
	sprite.frame = f
	if is_inside_tree():
		Fx.ring(get_parent(), body_center(), 14.0 * _base_scale, Color(2.4, 1.1, 0.3), 0.3)


## 엘리트 발밑의 금빛 고리
class EliteRing extends Node2D:
	var radius := 8.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var a := 0.6 + 0.3 * sin(_t * 5.0)
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 24, Color(2.0, 1.6, 0.6, a), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
