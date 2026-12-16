class_name FairyVisitor
extends Node2D
## 숲의 요정 (0.20.2, Superdark 마법 숲 그림). 층마다 CHANCE 확률로 웨이브 중 한 번, 플레이어 가까이 나타나
## 이리저리 날며 도망간다. LIFETIME초 안에 붙잡으면 체력 HEAL_PCT 회복 + 잠깐 무적. 못 잡으면 날아가 버린다.
## 각자 화면에서만 (협동이면 사람마다 자기 요정, 보답도 자기만)
## 0.20.20 성직자의 요정 (사용자 요청): 성직자에겐 층마다 반드시, 두 번까지 (금빛). 붙잡으면 체력 CLERIC_HEAL 회복 +
##   **광폭** FRENZY초 — 화면이 금빛으로 물들고, 빛의 사슬·빛의 창이 피해 xFRENZY_DMG·개수 +FRENZY_PLUS·재사용 xFRENZY_CD
##   (빛의 창은 사방으로). Weapon.frenzied()가 읽는다

const CHANCE := 0.45
const LIFETIME := 14.0
const HEAL_PCT := 0.35
const SPEED := 52.0
const CATCH := 13.0

const CLERIC_HEAL := 0.5
const CLERIC_VISITS := 2
const FRENZY := 8.0
const FRENZY_DMG := 3.0
const FRENZY_CD := 0.3
const FRENZY_PLUS := 6
const FRENZY_WEAPONS := ["holy_chain", "holy_lance"]
const FRENZY_GOLD := Color(1.0, 0.82, 0.3, 0.5)

## 테스트용: 다음 층부터 반드시 / 절대
static var force := -1
## 0.20.20 광폭 남은 시간 (이 화면의 내 캐릭터만)
static var frenzy := 0.0

var main: Main
var _floor := -1
var _when := -1.0
var _fairy: AnimatedSprite2D
var _life := 0.0
var _vel := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _visits := 0
var _pulse := 0.0


static func attach(m: Main) -> FairyVisitor:
	var f := FairyVisitor.new()
	f.name = "Fairy"
	f.main = m
	frenzy = 0.0
	m.fx_layer.add_child(f)
	return f


func _physics_process(delta: float) -> void:
	if main == null or main.player == null:
		return
	if frenzy > 0.0:
		_frenzy_tick(delta)
	if main.floor_num != _floor:
		_new_floor()
	if _fairy == null:
		if _when >= 0.0 and main.phase == Main.Phase.WAVES and main.floor_t >= _when and main.boss_room.door == null:
			_when = -1.0
			appear()
		return
	_fly(delta)


## 성직자인가 (요정이 금빛·반드시·광폭)
func cleric() -> bool:
	return main.player != null and main.player.hero != null and main.player.hero.id == "cleric"


func _new_floor() -> void:
	_floor = main.floor_num
	_visits = 0
	_rng.randomize()
	var roll := (_rng.randf() < CHANCE or cleric()) if force < 0 else force == 1
	_when = _rng.randf_range(40.0, main.config.floor_time - 30.0) if roll else -1.0
	if _fairy != null:
		_fairy.queue_free()
		_fairy = null


## 플레이어 둘레 100~140px의 트인 자리에 나타난다
func appear() -> void:
	var pp := main.player.global_position
	var at := pp + Vector2(120, 0)
	for i in 24:
		var q := pp + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(100.0, 140.0)
		if not main.dungeon.is_blocked(q, 8.0):
			at = q
			break
	_fairy = AnimatedSprite2D.new()
	_fairy.sprite_frames = SpriteAtlas.sprite_frames("forest_fairy", {"fly": "forest_fairy_run_anim"}, 10.0)
	_fairy.play("fly")
	_fairy.global_position = at
	_fairy.z_index = 40
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(1.0, 0.85, 0.45) if cleric() else Color(0.7, 1.0, 0.75)
	if cleric():
		_fairy.modulate = Color(1.5, 1.3, 0.8)
	light.energy = 1.0
	light.texture_scale = 0.3
	_fairy.add_child(light)
	add_child(_fairy)
	_life = LIFETIME
	_visits += 1
	var msg := "빛의 요정이다! 붙잡으면 광폭" if cleric() else "요정이다! 붙잡아라"
	Fx.text(main.fx_layer, at - Vector2(0, 18), msg, Color("ffe08a") if cleric() else Color("b8ffcc"), 9)
	Sfx.play("ping")


func _fly(delta: float) -> void:
	_life -= delta
	var to_player := main.player.global_position - _fairy.global_position
	var d := to_player.length()
	if not main.player.dead and d <= CATCH:
		_caught()
		return
	if _life <= 0.0:
		# 날아가 버림
		var tw := create_tween()
		var f := _fairy
		_fairy = null
		tw.tween_property(f, "global_position", f.global_position + Vector2(0, -80), 0.8)
		tw.parallel().tween_property(f, "modulate:a", 0.0, 0.8)
		tw.tween_callback(f.queue_free)
		_again()
		return
	# 가까우면 달아나고, 멀면 머뭇거린다 (가끔 방향을 휙 바꿈)
	var want := -to_player.normalized() * (SPEED if d < 90.0 else SPEED * 0.3)
	if _rng.randf() < delta * 1.6:
		want = want.rotated(_rng.randf_range(-1.6, 1.6))
	_vel = _vel.lerp(want, clampf(delta * 3.0, 0.0, 1.0))
	var next := _fairy.global_position + _vel * delta
	if main.dungeon.is_blocked(next, 6.0):
		_vel = _vel.rotated(PI * 0.6)  # 벽에선 꺾어서 (구석에 몰면 잡힌다)
	else:
		_fairy.global_position = next
	_fairy.flip_h = _vel.x < 0.0
	_fairy.position.y += sin(Time.get_ticks_msec() * 0.008) * 0.25
	_fairy.modulate.a = 1.0 if _life > 3.0 else (0.5 + 0.5 * sin(_life * 18.0))


func _caught() -> void:
	var p := main.player
	var is_cleric := cleric()
	p.heal(p.max_hp() * (CLERIC_HEAL if is_cleric else HEAL_PCT))
	p._iframes = maxf(p._iframes, 2.0)
	Fx.ring(main.fx_layer, _fairy.global_position, 26.0, Color(1.2, 2.0, 1.3), 0.4)
	if is_cleric:
		start_frenzy()
	else:
		Fx.text(main.fx_layer, p.body_center() - Vector2(0, 24), "요정의 축복 — 체력 회복", Color("b8ffcc"))
		Sfx.play("levelup")
	_fairy.queue_free()
	_fairy = null
	_again()


## 성직자: 이 층에 한 번 더 (CLERIC_VISITS번까지)
func _again() -> void:
	if cleric() and _visits < CLERIC_VISITS and force != 0:
		_when = main.floor_t + _rng.randf_range(45.0, 75.0)


## 광폭 시작: 금빛 화면 + 사슬·창 엄청 세짐
func start_frenzy() -> void:
	var p := main.player
	frenzy = FRENZY
	_pulse = 0.0
	if main.screen_fx != null:
		main.screen_fx.flash(Color(1.0, 0.9, 0.5, 0.6), 0.3)
		main.screen_fx.cutin("요정의 축복 — 광폭!", Color("ffd34d"), 0.8)
		main.screen_fx.vignette(FRENZY_GOLD, FRENZY - 0.6, 0.6)
	if main.camera != null:
		main.camera.shake(4.0)
	Fx.text(main.fx_layer, p.body_center() - Vector2(0, 26), "광폭! 사슬·창이 쏟아진다", Color("ffd34d"), 11)
	Sfx.play("evolve")
	# 바로 쏟아지게
	if main.loadout != null:
		for w in main.loadout.weapons.values():
			if is_instance_valid(w) and FRENZY_WEAPONS.has((w as Weapon).def.id):
				(w as Weapon)._timer = 0.0


func _frenzy_tick(delta: float) -> void:
	frenzy -= delta
	_pulse -= delta
	var p := main.player
	if _pulse <= 0.0 and p != null:
		_pulse = 0.3
		Fx.ring(main.fx_layer, p.body_center(), 14.0, Color(2.4, 2.0, 0.9), 0.25)
	if frenzy <= 0.0:
		frenzy = 0.0
		if p != null:
			Fx.text(main.fx_layer, p.body_center() - Vector2(0, 24), "광폭이 걷혔다", Color("c9b98a"), 9)
