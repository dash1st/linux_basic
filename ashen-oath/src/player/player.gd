class_name Player
extends CharacterBody2D
## 플레이어: 8방향 이동(가속/감속), 구르기, 패링·막기, 체력·피격·무적·사망. 원점 = 발 위치 (y 정렬 기준).
## 그림: 0x72 영웅 스프라이트 (대기/달리기), 바라보는 방향으로 좌우 반전.
##
## 패링 키(Shift): 누른 순간부터 parry_window 동안 맞으면 패링. 계속 누르고 있으면 막기
## (정면 피해 감소 + 이동 느려짐, 바라보는 방향 고정). 패링 헛손질 뒤 잠깐 다시 못 누른다.

signal moved(velocity: Vector2)
signal hp_changed(hp: float, max_hp: float)
signal hurt_taken(amount: float)
signal died
signal parried(attacker: Node)
signal dodged
signal rolled
## 구르기가 끝남. passed = 구르는 동안 몸을 통과한 적 수
signal roll_ended(passed: int)
## 0.23 사슬 망자에게 맞음 → BindQTE가 묶고 화살표 퍼즐을 연다
signal bind_requested(by: Node)

enum Hit { NONE, TAKEN, BLOCKED, PARRIED, DODGED }

const LAYER_PLAYER := 1 << 1

var config: GameConfig
var stats: PlayerStats
## 직업 (체력·속도·그림·회피·패링 판정)
var hero: HeroDef
## 마지막으로 바라본 방향 (무기·스킬 조준 기본값)
var facing: Vector2 = Vector2.RIGHT
var hp := 100.0
var dead := false
## false면 키 입력을 읽지 않는다 (테스트·연출용)
var input_enabled := true

# --- 액션 상태 ---
## 구르기 남은 시간
var rolling := 0.0
var roll_charges := 1
## 패링 판정 남은 시간
var parry_window := 0.0
## 선입력 남은 시간 (못 쓰는 순간 누른 구르기·패링을 기억)
var buf_roll := 0.0
var buf_parry := 0.0
## 패링을 다시 누를 수 있을 때까지
var parry_lock := 0.0
var blocking := false
## 받는 피해 배율 (도발 함성 등 스킬이 설정)
var damage_taken_mult := 1.0
## 신성한 방패 (성직자 E): 남은 시간·받는 피해 배율
var shield_t := 0.0
var shield_mult := 1.0
var _shield_fx: Node2D
## 성벽(궁극기) 중이면 적 공격이 닿지 않는다
var walled := false
## 거미줄 둔화 남은 시간
var slow_t := 0.0
## 0.23 사슬에 묶인 남은 시간 (>0이면 움직이지도 구르지도 못한다 — BindQTE가 정함)
var bound_t := 0.0
## 그림자 걸음: 은신 중이면 일반 적이 공격을 시작하지 않는다. 이동 속도 배율
var stealth := false
var speed_bonus := 1.0
## 0.20.19 레인저 조준 기술로 활을 당기는 동안 이동 속도 배율 (AimedSkill이 정함)
var aim_move := 1.0
## 구르는 동안 통과한 적 (Main이 채운다)
var roll_passed := {}

var sprite: AnimatedSprite2D
var lantern: PointLight2D
var _iframes := 0.0
var _dodge_iframes := 0.0
var _dodged_this_roll := false
var _roll_dir := Vector2.RIGHT
var _roll_recharge := 0.0
var _dash_t := 0.0
var _dash_vel := Vector2.ZERO
var _ghost_t := 0.0
var _knock := Vector2.ZERO


func setup(cfg: GameConfig, s: PlayerStats = null, hero_def: HeroDef = null) -> void:
	config = cfg
	stats = s if s != null else PlayerStats.new()
	hero = hero_def if hero_def != null else GameState.hero()
	hp = max_hp()
	roll_charges = hero.roll_charges
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = LAYER_PLAYER
	collision_mask = 1 | DungeonFloor.LAYER_PIT  # 낭떠러지는 플레이어만 막는다

	var shape := CircleShape2D.new()
	shape.radius = cfg.player_radius
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -cfg.player_radius)
	add_child(col)

	var shadow := Sprite2D.new()
	shadow.texture = DungeonFloor._shadow_texture()
	shadow.modulate = Color(0, 0, 0, 0.5)
	shadow.position = Vector2(0, -1)
	add_child(shadow)

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteAtlas.sprite_frames(hero.sprite, {
		"idle": hero.sprite + "_idle_anim",
		"run": hero.sprite + "_run_anim",
	}, 10.0)
	var h := sprite.sprite_frames.get_frame_texture("idle", 0).get_height()
	# 그림 가운데를 기준점으로 (구르기 회전용)
	sprite.position = Vector2(0, -h / 2.0 + 1)
	sprite.play("idle")
	add_child(sprite)

	lantern = PointLight2D.new()
	lantern.texture = LightTex.radial()
	lantern.color = cfg.player_light_color
	lantern.energy = cfg.player_light_energy
	lantern.texture_scale = cfg.player_light_scale
	lantern.position = Vector2(0, -10)
	add_child(lantern)


func max_hp() -> float:
	return hero.max_hp + stats.max_hp_bonus


func body_center() -> Vector2:
	return global_position - Vector2(0, 7)


func read_input() -> Vector2:
	if not input_enabled:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func is_rolling() -> bool:
	return rolling > 0.0


func is_dashing() -> bool:
	return _dash_t > 0.0


## 구르기 재충전 진행도 (0~1, 1이면 가득)
func roll_ready_ratio() -> float:
	if roll_charges >= hero.roll_charges:
		return 1.0
	return 1.0 - _roll_recharge / maxf(hero.roll_cooldown, 0.01)


## 구르기: 입력 방향(없으면 바라보는 방향)으로 짧게 굴러 무적
func try_roll() -> bool:
	if dead or rolling > 0.0 or _dash_t > 0.0 or roll_charges <= 0 or bound_t > 0.0:
		return false
	roll_charges -= 1
	if _roll_recharge <= 0.0:
		_roll_recharge = hero.roll_cooldown
	var dir := read_input()
	_roll_dir = (dir if dir != Vector2.ZERO else facing).normalized()
	facing = _roll_dir
	rolling = hero.roll_time
	_dodge_iframes = hero.roll_iframes
	_dodged_this_roll = false
	roll_passed.clear()
	blocking = false
	parry_window = 0.0
	rolled.emit()
	Sfx.play("roll")
	return true


## 키를 누름: 지금 못 구르면 선입력으로 기억
func press_roll() -> void:
	buf_parry = 0.0
	buf_roll = 0.0 if try_roll() else config.input_buffer


func press_parry() -> void:
	buf_roll = 0.0
	buf_parry = 0.0 if try_parry() else config.input_buffer


func _tick_buffer(delta: float) -> void:
	if buf_roll > 0.0:
		buf_roll = 0.0 if try_roll() else maxf(0.0, buf_roll - delta)
	if buf_parry > 0.0:
		buf_parry = 0.0 if try_parry() else maxf(0.0, buf_parry - delta)


## 패링: 이 순간부터 parry_window 안에 맞으면 패링
func try_parry() -> bool:
	if dead or rolling > 0.0 or _dash_t > 0.0 or parry_lock > 0.0:
		return false
	parry_window = hero.parry_window + stats.parry_bonus + (config.touch_parry_bonus if UiKit.is_touch() else 0.0)
	parry_lock = parry_window + config.parry_whiff_lock
	return true


## 잠깐 무적 (순간이동 등)
func grant_iframes(seconds: float) -> void:
	_dodge_iframes = maxf(_dodge_iframes, seconds)
	_dodged_this_roll = true


## 스킬용 돌진: 정해진 속도로 time초 동안 밀고 나간다 (그동안 무적)
func start_dash(dir: Vector2, speed: float, time: float) -> void:
	_dash_vel = dir.normalized() * speed
	_dash_t = time
	_dodge_iframes = maxf(_dodge_iframes, time)
	_dodged_this_roll = true  # 돌진 중 회피는 "회피!" 표시 안 함
	facing = dir.normalized()
	blocking = false


## 적 공격·접촉 피해. 결과(Hit)를 돌려준다.
## attacker가 있으면(근접 공격) 패링할 수 있다.
func hurt(amount: float, from: Vector2 = Vector2.INF, attacker: Node = null) -> int:
	if dead:
		return Hit.NONE
	if walled and attacker != null:
		return Hit.BLOCKED
	if stealth:
		return Hit.NONE  # 0.20.12 그림자 걸음: 보이지 않는 사람은 맞지 않는다 (보스 공격·투사체 포함)
	# 0.20.11 내 수호 골렘이 곁에 있으면 골렘이 대신 맞는다 (술사는 직접 공격을 당하지 않음)
	if not GuardianGolem.all.is_empty():
		var g := GuardianGolem.guard_for(self)
		if g != null:
			g.hurt(amount)
			return Hit.NONE
	if _dodge_iframes > 0.0:
		if not _dodged_this_roll:
			_dodged_this_roll = true
			dodged.emit()
		return Hit.DODGED
	if parry_window > 0.0 and attacker != null:
		parry_window = 0.0
		parry_lock = 0.0  # 성공하면 바로 다시 패링 가능 (연속 패링)
		parried.emit(attacker)
		return Hit.PARRIED
	if _iframes > 0.0:
		return Hit.NONE
	var result := Hit.TAKEN
	var amt := amount * (GuardZone.INSIDE_MULT if GuardZone.covers(global_position) else 1.0) * hero.damage_taken * damage_taken_mult * stats.taken_mult * (1.0 - stats.armor) * stats.bond_guard * (shield_mult if shield_t > 0.0 else 1.0)
	var knock_force := 120.0
	if blocking and from != Vector2.INF:
		var to_from := (from - global_position).normalized()
		if facing.dot(to_from) >= 0.0:
			amt *= 1.0 - config.block_reduction
			knock_force = 50.0
			result = Hit.BLOCKED
	RunStats.taken += minf(amt, hp)
	hp = maxf(0.0, hp - amt)
	_iframes = config.player_iframes
	if from != Vector2.INF:
		_knock = (global_position - from).normalized() * knock_force
	hurt_taken.emit(amt)
	Sfx.play("hurt")
	hp_changed.emit(hp, max_hp())
	if result == Hit.TAKEN and attacker is Enemy and (attacker as Enemy).def.special == "bind":
		bind_requested.emit(attacker)  # 막으면(BLOCKED) 안 묶인다
	var col := Color("a8c8ff") if result == Hit.BLOCKED else Color("ff5a5a")
	Fx.damage_number(get_parent(), global_position - Vector2(0, 20), amt, col)
	if hp <= 0.0:
		dead = true
		rolling = 0.0
		_dash_t = 0.0
		sprite.rotation = 0.0
		sprite.play("idle")
		sprite.modulate = Color(0.6, 0.3, 0.3)
		died.emit()
	return result


## 피할 수 없는 체력 깎기 (0.20.5 미믹: 연 사람 최대 체력의 frac). 방어·막기·무적과 상관없이, 쓰러뜨리지는 않음 (1은 남김)
func lose_hp_pct(frac: float) -> float:
	if dead:
		return 0.0
	var amt := minf(max_hp() * frac, maxf(0.0, hp - 1.0))
	if amt <= 0.0:
		return 0.0
	RunStats.taken += amt
	hp -= amt
	hurt_taken.emit(amt)
	Sfx.play("hurt")
	hp_changed.emit(hp, max_hp())
	Fx.damage_number(get_parent(), global_position - Vector2(0, 20), amt, Color("ff5a5a"))
	return amt


## 균형의 심판자의 심판: 막기·구르기·방패·무적 시간과 상관없이 쓰러진다
func judge() -> void:
	if dead:
		return
	hp = 0.0
	dead = true
	rolling = 0.0
	_dash_t = 0.0
	sprite.rotation = 0.0
	sprite.play("idle")
	sprite.modulate = Color(0.6, 0.3, 0.3)
	hp_changed.emit(hp, max_hp())
	Fx.text(get_parent(), global_position - Vector2(0, 30), "심판", Color("fff3c4"), 12)
	died.emit()


## 거미줄: seconds 동안 이동 속도 절반 (구르기·점멸 속도는 그대로)
func slow(seconds: float) -> void:
	slow_t = maxf(slow_t, seconds)


## 불굴: 쓰러진 상태에서 최대 체력 frac만큼으로 일어난다 (2초 무적)
func revive(frac: float) -> void:
	if not dead:
		return
	dead = false
	hp = max_hp() * frac
	_iframes = 2.0
	sprite.modulate = Color.WHITE
	hp_changed.emit(hp, max_hp())


## 신성한 방패: seconds 동안 받는 피해 × mult (빛나는 방패 고리)
func give_shield(seconds: float, mult: float) -> void:
	shield_t = maxf(shield_t, seconds)
	shield_mult = mult
	if not is_instance_valid(_shield_fx):
		_shield_fx = ShieldFx.new()
		add_child(_shield_fx)


func heal(amount: float) -> void:
	if dead:
		return
	if stats != null:
		amount *= stats.heal_mult + stats.bond_heal
	RunStats.healed += maxf(0.0, minf(max_hp(), hp + amount) - hp)
	hp = minf(max_hp(), hp + amount)
	hp_changed.emit(hp, max_hp())


func _physics_process(delta: float) -> void:
	if config == null or dead:
		return
	if input_enabled:
		if Input.is_action_just_pressed("dodge"):
			press_roll()
		if Input.is_action_just_pressed("parry"):
			press_parry()
	_tick_buffer(delta)
	_tick_timers(delta)
	if shield_t > 0.0:
		shield_t -= delta
		if shield_t <= 0.0 and is_instance_valid(_shield_fx):
			_shield_fx.queue_free()

	var dir := read_input()
	if bound_t > 0.0:
		bound_t -= delta
		dir = Vector2.ZERO  # 묶인 동안 이동 입력은 화살표 퍼즐에 쓴다
		_knock = Vector2.ZERO  # 사슬에 묶여 밀려나지도 않는다
	blocking = input_enabled and Input.is_action_pressed("parry") and rolling <= 0.0 and _dash_t <= 0.0
	var top := hero.max_speed * stats.move_mult
	if blocking:
		top *= config.block_move_mult
	if slow_t > 0.0:
		top *= 0.5
	top *= speed_bonus
	top *= aim_move
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = _dash_vel
		if _dash_t <= 0.0:
			velocity = _dash_vel.normalized() * top
	elif rolling > 0.0:
		rolling -= delta
		velocity = _roll_dir * hero.roll_speed
		if rolling <= 0.0:
			velocity = _roll_dir * top
			sprite.rotation = 0.0
			roll_ended.emit(roll_passed.size())
	elif dir != Vector2.ZERO:
		if not blocking:
			facing = dir.normalized()
		velocity = velocity.move_toward(dir * top, config.player_accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, config.player_friction * delta)
	var base := velocity
	velocity += _knock
	move_and_slide()
	velocity = base
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	_update_sprite(dir, delta)
	moved.emit(velocity)


func _tick_timers(delta: float) -> void:
	parry_window = maxf(0.0, parry_window - delta)
	slow_t = maxf(0.0, slow_t - delta)
	parry_lock = maxf(0.0, parry_lock - delta)
	_dodge_iframes = maxf(0.0, _dodge_iframes - delta)
	if roll_charges < hero.roll_charges:
		_roll_recharge -= delta
		if _roll_recharge <= 0.0:
			roll_charges += 1
			_roll_recharge = hero.roll_cooldown if roll_charges < hero.roll_charges else 0.0
	if _iframes > 0.0:
		_iframes -= delta
		# 무적 중 깜빡임
		sprite.visible = _iframes <= 0.0 or int(_iframes * 20.0) % 2 == 0


func _update_sprite(dir: Vector2, delta: float) -> void:
	var moving := dir != Vector2.ZERO or rolling > 0.0 or _dash_t > 0.0
	var anim := "run" if moving else "idle"
	if sprite.animation != anim:
		sprite.play(anim)
	if absf(facing.x) > 0.1:
		sprite.flip_h = facing.x < 0
	if rolling > 0.0 and hero.roll_spin:
		# 한 바퀴 구르기
		var k := 1.0 - rolling / hero.roll_time
		sprite.rotation = TAU * k * (-1.0 if sprite.flip_h else 1.0)
	# 잔상
	if rolling > 0.0 or _dash_t > 0.0:
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.035
			var col := Color(1.6, 1.2, 0.6, 0.6) if _dash_t > 0.0 else Color(0.6, 0.85, 1.6, 0.55)
			Fx.afterimage(get_parent(), sprite, col)
	# 막기 중엔 푸르게, 패링 판정 중엔 하얗게
	if parry_window > 0.0:
		sprite.modulate = Color(2.2, 2.2, 2.4)
	elif blocking:
		sprite.modulate = Color(0.75, 0.85, 1.4)
	else:
		sprite.modulate = Color.WHITE
	if _iframes <= 0.0:
		sprite.visible = true
