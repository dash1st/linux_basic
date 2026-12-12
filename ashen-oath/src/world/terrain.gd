class_name Terrain
extends Node
## 지형지물·지형 사냥 (0.19 Phase 2). 판을 계산하는 쪽(혼자 / 협동 방장)만 처리하고, 손님에겐 연출만 보낸다.
## - 폭발 통: 범위 공격에 맞으면 터져 둘레 적에게 큰 피해·화상·밀침 (옆 통도 연쇄 폭발)
## - 금 간 기둥: 몇 대 맞으면 때린 사람 반대쪽으로 쓰러져 그 줄의 적을 깔아뭉갬 (큰 피해 + 기절)
## - 용암: 위에 선 적은 0.5초마다 큰 피해 + 화상 (플레이어는 괜찮다 — 적을 끌고 지나가라)
## - 낭떠러지: 밀려서 떨어진 적은 바로 죽는다 (보스·떠다니는 적 제외)
## - 벽이 많은 층은 FlowField로 적이 길을 찾는다
## 지형으로 넣은 피해는 통계에 "지형"으로 잡힌다.

const BARREL_R := 58.0
const BARREL_DMG := 55.0
const PILLAR_LEN := 100.0
const PILLAR_W := 24.0
const PILLAR_DMG := 110.0
const LAVA_TICK := 0.5
const FLOW_EVERY := 0.3
const SCAN := 0.1

const BARREL := preload("res://assets/data/enemies/barrel.tres")
const PILLAR := preload("res://assets/data/enemies/cracked_pillar.tres")

## 테스트용: 통·기둥을 놓지 않음 (적 목록을 직접 세는 테스트)
static var props_enabled := true

var main: Main
var flow: FlowField
var _flow_t := 0.0
var _lava := {}
var _scan_t := 0.0


static func attach(m: Main) -> Terrain:
	var t := Terrain.new()
	m.add_child(t)
	t.setup(m)
	t.populate(m.config.arena_seed)
	return t


func setup(m: Main) -> void:
	main = m
	name = "Terrain"
	main.enemies.enemy_killed.connect(_on_killed)


## 층이 새로 만들어진 뒤 (방장·혼자만): 통·기둥 놓기, 길 찾기 준비
func populate(seed_value: int) -> void:
	_lava.clear()
	flow = null
	main.enemies.flow = null
	if main.is_coop_guest():
		return
	var d := main.dungeon
	if d.layout != "hall" and d.layout != "arena":
		flow = FlowField.new()
		flow.setup(d)
		main.enemies.flow = flow
		_flow_t = 0.0
	if not props_enabled or d.layout == "arena":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 13 + 5
	var t := float(main.config.tile_size)
	var c := d.center()
	var placed := 0
	var tries := 0
	while placed < 7 and tries < 400:  # 통 무리 (1~3개)
		tries += 1
		var p := Vector2(rng.randf_range(t * 3, d.floor_rect().size.x - t * 3), rng.randf_range(t * 3, d.floor_rect().size.y - t * 3))
		if p.distance_to(c) < t * 9 or d.is_blocked(p, 10.0) or d.cell_at(p) != FloorLayout.FLOOR:
			continue
		for k in rng.randi_range(1, 3):
			var q := p + Vector2(k * 13.0, (k % 2) * 9.0)
			if not d.is_blocked(q, 8.0) and d.cell_at(q) == FloorLayout.FLOOR:
				main.enemies.spawn(BARREL, q)
		placed += 1
	placed = 0
	tries = 0
	while placed < 5 and tries < 400:
		tries += 1
		var p := Vector2(rng.randf_range(t * 4, d.floor_rect().size.x - t * 4), rng.randf_range(t * 4, d.floor_rect().size.y - t * 4))
		if p.distance_to(c) < t * 10 or d.is_blocked(p, 20.0):
			continue
		main.enemies.spawn(PILLAR, p)
		placed += 1


func _physics_process(delta: float) -> void:
	if main == null or main.is_coop_guest() or get_tree().paused:
		return
	if flow != null:
		_flow_t -= delta
		if _flow_t <= 0.0:
			_flow_t = FLOW_EVERY
			var pts := []
			for tg in main.enemies.targets:
				if is_instance_valid(tg) and not tg.dead:
					pts.append(tg.global_position)
			if pts.is_empty():
				pts.append(main.player.global_position)
			flow.update(pts)
	var d := main.dungeon
	if d.lava_cells.is_empty() and d.layout != "islands":
		return
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	delta = SCAN - _scan_t  # 지난 검사 뒤 흐른 시간
	_scan_t = SCAN  # 적이 많으니 0.1초마다 한 번만 훑는다
	for e: Enemy in main.enemies.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.def.prop != "":
			continue
		var c := d.cell_at(e.global_position)
		if c == FloorLayout.LAVA:
			var k := e.get_instance_id()
			_lava[k] = float(_lava.get(k, 0.0)) - delta
			if _lava[k] <= 0.0:
				_lava[k] = LAVA_TICK
				var dmg := maxf(6.0, e.spawn_hp * 0.12) * (0.3 if e is Boss else 1.0)
				e.burn_t = maxf(e.burn_t, 2.0)
				RunStats.src = "terrain"
				e.take_damage(dmg, Vector2.ZERO, 0.0, false, false)
		elif c == FloorLayout.PIT and not e.def.hover and not (e is Boss):
			_drop(e)


## 낭떠러지에 떨어짐
func _drop(e: Enemy) -> void:
	var p := e.global_position
	Fx.ring(main.fx_layer, p, 10.0, Color(0.2, 0.15, 0.3, 0.9), 0.35)
	Fx.text(main.fx_layer, p - Vector2(0, 18), "추락!", Color("c9a8ff"), 8)
	_send_fx("drop", p, Vector2.ZERO)
	RunStats.src = "terrain"
	e.take_damage(e.hp + 1.0, Vector2.ZERO, 0.0, false, false)


func _on_killed(e: Enemy) -> void:
	if e.def.prop == "" or main.is_coop_guest():
		return
	if e.def.prop == "barrel":
		explode(e.global_position)
	elif e.def.prop == "pillar":
		var near := main.enemies.target_for(e.global_position)
		var dir := (e.global_position - near.global_position).normalized() if near != null else Vector2.RIGHT
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		topple(e.global_position, dir)


func explode(pos: Vector2) -> void:
	play_fx("boom", pos, Vector2.ZERO)
	_send_fx("boom", pos, Vector2.ZERO)
	var dmg := BARREL_DMG * main.enemies.hp_mult
	var at := pos - Vector2(0, 4)
	for o: Enemy in main.enemies.enemies.duplicate():  # 격자는 프레임마다 다시 만들어 방금 생긴 적이 빠질 수 있다 → 직접 훑음 (폭발은 드묾)
		if not is_instance_valid(o) or o.dead or o.untargetable:
			continue
		if o.body_center().distance_to(at) > BARREL_R + o.radius:
			continue
		if o.def.prop == "barrel":
			o.take_damage.call_deferred(9999.0, Vector2.ZERO, 0.0, false, false)  # 옆 통은 한 박자 뒤 연쇄
			continue
		o.burn_t = maxf(o.burn_t, 2.5)
		RunStats.src = "terrain"
		o.take_damage(dmg, o.global_position - pos, 200.0, false, false)


func topple(base: Vector2, dir: Vector2) -> void:
	play_fx("pillar", base, dir)
	_send_fx("pillar", base, dir)
	var dmg := PILLAR_DMG * main.enemies.hp_mult
	for o: Enemy in main.enemies.enemies.duplicate():
		if not is_instance_valid(o) or o.dead or o.def.prop == "pillar":
			continue
		var rel := o.global_position - base
		var along := rel.dot(dir)
		if along < 0.0 or along > PILLAR_LEN or absf(rel.cross(dir)) > PILLAR_W * 0.5 + o.radius:
			continue
		if o.def.prop == "barrel":
			o.take_damage(9999.0, Vector2.ZERO, 0.0, false, false)
			continue
		if not (o is Boss):
			o.stun(1.5)
		RunStats.src = "terrain"
		o.take_damage(dmg, dir, 120.0, false, false)


## 연출 (방장·손님 모두)
func play_fx(kind: String, pos: Vector2, dir: Vector2) -> void:
	match kind:
		"boom":
			Fx.ring(main.fx_layer, pos - Vector2(0, 4), BARREL_R, Color(2.4, 1.2, 0.4), 0.35)
			Fx.ring(main.fx_layer, pos - Vector2(0, 4), BARREL_R * 0.5, Color(2.6, 2.0, 0.8), 0.25)
			Fx.death_puff(main.fx_layer, pos)
			main.camera.shake(4.0)
			Sfx.play("explode")
		"pillar":
			var f := PillarFall.new()
			f.position = pos
			f.dir = dir
			main.floor_layer.add_child(f)
			main.camera.shake(5.0)
			Sfx.play("wall")
		"drop":
			if not main.is_coop_guest():
				return
			Fx.ring(main.fx_layer, pos, 10.0, Color(0.2, 0.15, 0.3, 0.9), 0.35)


func _send_fx(kind: String, pos: Vector2, dir: Vector2) -> void:
	if Net.inst.active:
		Net.inst.send(0, "terrain_fx", [kind, pos, dir])


## 쓰러지는 기둥: 바닥에 길게 눕는 돌기둥 → 먼지 → 사라짐
class PillarFall extends Node2D:
	var dir := Vector2.RIGHT
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > 1.6:
			queue_free()

	func _draw() -> void:
		var grow := clampf(_t / 0.22, 0.0, 1.0)
		var a := 1.0 if _t < 1.1 else clampf(1.0 - (_t - 1.1) / 0.5, 0.0, 1.0)
		var len := PILLAR_LEN * grow * grow
		var n := dir.orthogonal() * PILLAR_W * 0.32
		var tip := dir * len
		draw_colored_polygon(PackedVector2Array([n, tip + n, tip - n, -n]), Color(0.42, 0.41, 0.48, a))
		draw_line(n, tip + n, Color(0.6, 0.58, 0.66, a), 1.0)
		draw_line(-n, tip - n, Color(0.25, 0.23, 0.3, a), 1.0)
		var k := 14.0
		while k < len:
			draw_line(dir * k + n, dir * k - n, Color(0.18, 0.16, 0.22, a), 1.0)
			k += 18.0
		if grow >= 1.0 and _t < 0.7:
			var r := (_t - 0.22) * 60.0
			draw_arc(tip, r, 0, TAU, 20, Color(0.75, 0.7, 0.65, 0.5 * (1.0 - _t / 0.7)), 2.0)
