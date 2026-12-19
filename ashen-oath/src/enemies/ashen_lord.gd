class_name AshenLord
extends Boss
## 6층 최종 보스 잿빛 군주.
## - 할퀴기 (가까우면): 0.65초 예고, 패링 가능
## - 화염 숨결: 0.9초 동안 부채꼴 예고 → 부채꼴 안이면 큰 피해 (옆으로 빠지기)
## - 잿불 비: 플레이어 둘레 붉은 원 6개(2위상 9개) 1초 → 폭발
## - **잿빛 해일 (대표 패턴, 14초마다)**: 군주가 날아올라 맵 전체를 붉게 물들인다.
##   3초 안에 기둥·상자 뒤 **그림자(파랗게 보이는 곳)**에 숨어야 산다. 숨결이 군주에서 플레이어까지 장애물에 막히면 무사
## 2위상(50%): 빨라지고 해일 간격 10초, 숨결 두 번 연속.

enum S { CHASE, CLAW, CONE, RAIN, TIDE }

const CONE_LEN := 150.0
const CONE_HALF := deg_to_rad(28.0)
## 기둥을 찾아 숨을 시간 (기둥 사이가 넓어 2.2초는 빠듯했다)
const TIDE_TIME := 3.0

var state := S.CHASE
var _state_t := 0.0
var _next := 2.0
var _claw_cd := 0.0
var _tide_t := 6.0
var _cones_left := 0
var _cone_dir := Vector2.RIGHT
var _cone_mark: ConeMark
var _tide: TideZone
var _forced := ""
var _last := ""


func _init() -> void:
	boss_name = "잿빛 군주"
	phase2_text = "잿빛 군주가 깨어났다!"


## 자세 그림: 0x72 큰 악마 걷기 + gelezo43의 "red demon attack" 확장(50x36 칸 9개)
##   ready = 웅크림(할퀴기 예고), strike = 할퀴기, roar = 입 벌려 포효(화염 숨결), cast = 펄쩍(잿불 비), smash = 포효+할퀴기(잿빛 해일)
const POSES := {"ready": [[7, 3], 6.0, true], "strike": [[6, 8], 10.0, false], "roar": [[1, 5], 6.0, false],
	"cast": [[2, 4], 5.0, true], "smash": [[5, 6], 5.0, true]}
static var _pose_frames: SpriteFrames


static func pose_frames() -> SpriteFrames:
	if _pose_frames == null:
		var sf := SpriteFrames.new()
		sf.remove_animation("default")
		sf.add_animation("run")
		sf.set_animation_speed("run", 9.0)
		for n in SpriteAtlas.frame_names("big_demon_run_anim"):
			sf.add_frame("run", SpriteAtlas.texture(n))
		for pose: String in POSES:
			sf.add_animation(pose)
			sf.set_animation_speed(pose, POSES[pose][1])
			sf.set_animation_loop(pose, POSES[pose][2])
			for i: int in POSES[pose][0]:
				sf.add_frame(pose, SpriteAtlas.texture("big_demon_attack_f%d" % i))
		_pose_frames = sf
	return _pose_frames


func setup_boss(m: EnemyManager, p: Player, w: Node2D, fl: Node2D, d: DungeonFloor) -> void:
	super(m, p, w, fl, d)
	sprite.sprite_frames = pose_frames()
	sprite.play("run")


func claw_range() -> float:
	return radius + 5.0 + 16.0


func force(pattern: String) -> void:
	_forced = pattern
	_next = 0.0
	_claw_cd = 0.0


func think(delta: float) -> void:
	if dead or player == null:
		return
	var to := player.global_position - global_position
	var dist := to.length()
	if state == S.TIDE:
		stun_t = 0.0
	elif stun_t > 0.0:
		if state != S.CHASE:
			_to_chase(0.6)
		step(delta, Vector2.ZERO)
		return
	_state_t -= delta
	_tide_t -= delta
	var desired := Vector2.ZERO
	match state:
		S.CHASE:
			if sprite.animation == "strike" and not sprite.is_playing():
				_pose("run")
			_next -= delta
			_claw_cd -= delta
			if dist > radius + 12.0:
				desired = to.normalized() * def.speed * speed_mult() * (1.3 if phase >= 2 else 1.0)
			if _forced != "" and _next <= 0.0:
				_start(_forced)
				_forced = ""
			elif _tide_t <= 0.0 and not player.dead:
				_start("tide")
			elif dist <= claw_range() and _claw_cd <= 0.0:
				_start("claw")
			elif _next <= 0.0 and not player.dead:
				_start("cone" if _last != "cone" and randf() < 0.55 else "rain")
		S.CLAW:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				knock += to.normalized() * 100.0
				if dist <= claw_range() + 8.0 and not player.dead:
					player.hurt(def.damage * damage_mult, global_position, self)
				Sfx.play("swing")
				_claw_cd = 1.5
				_to_chase(0.6)
				_pose("strike")
		S.CONE:
			windup_t = maxf(_state_t * def.windup / 0.9, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				_breathe()
				_cones_left -= 1
				if _cones_left > 0:
					_aim_cone()
				else:
					_to_chase()
		S.RAIN:
			if _state_t <= 0.0:
				_to_chase()
		S.TIDE:
			if _state_t <= 0.0:
				_tide_hit()
	if state == S.TIDE:
		if not _lift.is_empty():
			_hover_visual(delta)  # 해일 중엔 step을 안 불러 높이만 따로 (날아오르는 모습)
		return
	step(delta, desired)


## 자세 그림 (BossArt): 상태마다 다른 그림, 없으면 그대로
func _pose(name: String) -> void:
	if sprite.sprite_frames.has_animation(name) and sprite.animation != name:
		sprite.play(name)


func _start(pattern: String) -> void:
	_last = pattern
	match pattern:
		"claw":
			_pose("ready")
			state = S.CLAW
			_state_t = 0.65
		"cone":
			_cones_left = 1 if phase == 1 else 2
			_aim_cone()
		"rain":
			state = S.RAIN
			_pose("cast")
			_state_t = 1.2
			var n := 6 if phase == 1 else 9
			for i in n:
				# 첫 발은 지금 플레이어 자리 (가만히 있으면 맞는다)
				var p := player.global_position if i == 0 else free_spot(player.global_position, 25.0, 90.0, 4.0)
				var m := Telegraph.circle(floor_layer, p, 14.0, 1.0, Color(2.2, 0.8, 0.3))
				_drop_meteor.call_deferred(m, p)
		"tide":
			_rise()
		_:
			_to_chase()


func _aim_cone() -> void:
	state = S.CONE
	_pose("roar")
	_state_t = 0.9 if _cones_left > 1 or phase == 1 else 0.7
	_cone_dir = (player.global_position - global_position).normalized()
	_cone_mark = ConeMark.new()
	_cone_mark.position = global_position
	_cone_mark.dir = _cone_dir
	_cone_mark.length = CONE_LEN
	_cone_mark.half = CONE_HALF
	_cone_mark.duration = _state_t
	floor_layer.add_child(_cone_mark)


## 부채꼴 안인가 (발 기준)
func in_cone(p: Vector2) -> bool:
	var rel := p - global_position
	return rel.length() <= CONE_LEN and absf(_cone_dir.angle_to(rel)) <= CONE_HALF


func _breathe() -> void:
	if is_instance_valid(_cone_mark):
		_cone_mark.fire()
	for t in targets():
		if in_cone(t.global_position):
			t.hurt(def.damage * 1.4 * damage_mult, global_position)
	for i in 5:
		Fx.ring(world, global_position + _cone_dir * (25.0 + i * 28.0), 10.0 + i * 3.0, Color(2.2, 0.9, 0.3), 0.3)
	Sfx.play("explode")


func _drop_meteor(mark: Telegraph, p: Vector2) -> void:
	await get_tree().create_timer(1.0, false).timeout
	if dead or not is_instance_valid(self):
		return
	if is_instance_valid(mark):
		mark.queue_free()
	Fx.ring(world, p, 16.0, Color(2.2, 0.9, 0.3), 0.3)
	for t in targets():
		var rel: Vector2 = t.global_position - p
		if Vector2(rel.x, rel.y / 0.62).length() <= 16.0:
			t.hurt(def.damage * 0.9 * damage_mult, p)
	Sfx.play("explode")


## 잿빛 해일 시작: 날아올라 맵 전체 예고 (그림자 = 안전)
func _rise() -> void:
	state = S.TIDE
	_pose("smash")
	_state_t = TIDE_TIME
	untargetable = true
	sprite.modulate = Color(2.0, 1.2, 0.8)
	_tide = TideZone.new()
	_tide.boss = self
	_tide.obstacles = dungeon.obstacles
	_tide.duration = TIDE_TIME
	floor_layer.add_child(_tide)
	cutin_requested.emit("기둥 뒤에 숨어라!", Color("ffb36b"))
	Sfx.play("boss")
	shake_requested.emit(3.0)


## 장애물(기둥·상자)이 군주와 p 사이를 막고 있나
func covered(p: Vector2) -> bool:
	var from := global_position - Vector2(0, 4)
	for r: Rect2 in dungeon.obstacles:
		var c := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(from, p, c[i], c[(i + 1) % 4]) != null:
				return true
	return false


func _tide_hit() -> void:
	if is_instance_valid(_tide):
		_tide.fire()
	var lp := local_player()  # 해일은 남는 장판처럼 각자 화면에서 판정 (손님은 TideZone 복사본)
	if lp != null and not lp.dead and not covered(lp.global_position):
		lp.hurt(lp.max_hp() * 0.45, global_position)
	untargetable = false
	shake_requested.emit(6.0)
	Sfx.play("wall")
	_tide_t = 14.0 if phase == 1 else 10.0
	_to_chase(1.0)


func _to_chase(delay: float = -1.0) -> void:
	state = S.CHASE
	_pose("run")
	windup_t = 0.0
	_next = delay if delay >= 0.0 else (1.5 if phase == 1 else 1.0)


func _on_phase2() -> void:
	_tide_t = minf(_tide_t, 3.0)


## 화염 숨결 부채꼴 예고 (안쪽이 차오름) → fire()로 번쩍
class ConeMark extends Node2D:
	var dir := Vector2.RIGHT
	var length := 150.0
	var half := 0.5
	var duration := 0.9
	var _t := 0.0
	var _fired := -1.0

	func fire() -> void:
		_fired = 0.25

	func _physics_process(delta: float) -> void:
		_t += delta
		if _fired >= 0.0:
			_fired -= delta
			if _fired < 0.0:
				queue_free()
		elif _t > duration + 0.5:
			queue_free()
		queue_redraw()

	func _fan(r: float) -> PackedVector2Array:
		var pts := PackedVector2Array([Vector2.ZERO])
		for i in 13:
			pts.append(dir.rotated(-half + 2.0 * half * i / 12.0) * r)
		return pts

	func _draw() -> void:
		if _fired >= 0.0:
			draw_colored_polygon(_fan(length), Color(2.4, 1.0, 0.3, 0.6 * _fired / 0.25 + 0.1))
			return
		var k := clampf(_t / duration, 0.0, 1.0)
		draw_colored_polygon(_fan(length), Color(2.0, 0.6, 0.2, 0.12))
		draw_colored_polygon(_fan(length * k), Color(2.0, 0.6, 0.2, 0.28))
		var edge := _fan(length)
		edge.append(Vector2.ZERO)
		draw_polyline(edge, Color(2.2, 0.8, 0.3, 0.8), 1.0)


## 잿빛 해일: 맵 전체가 붉게, 장애물 뒤 그림자(군주 반대쪽)만 파랗게 — 그림자가 안전지대
## 꼭 봐야 하는 패턴이라 캐릭터 위에 그린다 (붉은 층 조명에서도 보이게 진하게)
class TideZone extends Node2D:
	var boss: AshenLord
	## 협동 손님 화면의 복사본: 군주 자리, 시간이 되면 스스로 터지며 내 캐릭터를 판정
	var src_pos := Vector2.ZERO
	var obstacle_list: Array = []
	var local_player: Player
	var damage_frac := 0.45

	func _ready() -> void:
		z_index = 30

	var obstacles: Array[Rect2] = []
	var duration := 2.2
	var _t := 0.0
	var _fired := -1.0

	func fire() -> void:
		_fired = 0.35

	func _physics_process(delta: float) -> void:
		_t += delta
		if local_player != null and _fired < 0.0 and _t >= duration:
			fire()
			if not local_player.dead and not _covered(local_player.global_position):
				local_player.hurt(local_player.max_hp() * damage_frac, src_pos)
		if _fired >= 0.0:
			_fired -= delta
			if _fired < 0.0:
				queue_free()
		queue_redraw()

	func _covered(p: Vector2) -> bool:
		var from := src_pos - Vector2(0, 4)
		for r: Rect2 in obstacles:
			var c := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
			for i in 4:
				if Geometry2D.segment_intersects_segment(from, p, c[i], c[(i + 1) % 4]) != null:
					return true
		return false

	func _draw() -> void:
		if boss != null and is_instance_valid(boss):
			src_pos = boss.global_position
		elif local_player == null:
			return
		var k := clampf(_t / duration, 0.0, 1.0)
		var blink := 0.75 + 0.25 * sin(_t * 14.0)
		var src := src_pos - Vector2(0, 4)
		var red := Color(1.0, 0.15, 0.05, (0.22 + 0.25 * k) * blink)
		if _fired >= 0.0:
			red = Color(2.4, 0.9, 0.3, 0.55 * _fired / 0.35)
		draw_rect(Rect2(src - Vector2(900, 900), Vector2(1800, 1800)), red)
		if _fired >= 0.0:
			return
		# 장애물 뒤 그림자: 네 모서리를 군주 반대쪽으로 길게 밀어 만든 다각형들
		for r: Rect2 in obstacles:
			if r.get_center().distance_to(src) > 420.0:
				continue
			var cs := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
			for i in 4:
				var a: Vector2 = cs[i]
				var b: Vector2 = cs[(i + 1) % 4]
				var fa := a + (a - src).normalized() * 500.0
				var fb := b + (b - src).normalized() * 500.0
				draw_colored_polygon(PackedVector2Array([a, b, fb, fa]), Color(0.35, 0.75, 1.6, 0.4))


## 0.23 특수기 (BossSpecials) — 원래 패턴 위에 겹쳐 쓴다
func special_kit() -> Dictionary:
	return {"kinds": ["cross", "orbs", "spiral", "nova"], "flavor": "잿불", "color": Color(2.2, 0.9, 0.3), "summon": null}
