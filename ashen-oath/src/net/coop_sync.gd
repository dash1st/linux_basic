class_name CoopSync
extends Node
## 협동(2~4명) 판 맞추기 (Main의 자식). 방장 = 판을 실제로 계산하는 쪽, 손님 = 받아서 보여 주는 쪽.
##
## 방장 → 손님
##   snap(초당 15번, 순서만 지키고 빠져도 됨): 적 [번호, 종류, x, y, 상태, 체력 비율, 크기]×n, 적 투사체 [번호, x, y, vx, vy, 종류, 아군]×m,
##        보스 [번호, 이름, 체력 비율, 위상], 층 시간, 층, 진행 단계
##   hurt [피해, 어디서, 때린 적 번호, 투사체 번호]  — 손님 쪽 Player.hurt로 회피·패링·막기 판정
##   heal [양], xp [경험치], xpall [경험치, 잡은 사람], cutin [글자, 색]
## 손님 → 방장
##   hit [적 번호, 피해, 방향, 넉백, 치명타, 원소], stun [적 번호, 초], reflect [투사체 번호, 방향]
## 둘 다: choosing [카드 고르는 중?] — 누구든 고르는 동안 둘 다 멈춘다
## 3단계: use [물건 번호](손님→방장), it_used [물건 번호, 쓴 사람], it_add [종류, 자리, 번호], floor [층],
##        downed / revive / revived, gameover, win, continue

const DEF_IDS := ["goblin", "skeleton", "orc_warrior", "orc_shaman", "imp", "big_zombie", "spiderling", "spider_egg",
	"phylactery", "rot_zombie", "goblin_chief", "shadow_assassin", "flame_spirit", "spider_queen", "stone_golem", "lich",
	"fallen_knight", "plague_giant", "ashen_lord", "arbiter",
	"skeleton_archer", "goblin_bomber", "dark_mage", "hex_priest", "lizard_hunter", "barrel", "cracked_pillar",
	"wolf", "ghost", "gnoll", "werewolf", "cave_bear",
	"mud_blob", "swamp_slime", "giant_slug", "frost_wight", "mimic",
	"blood_skeleton", "chort", "spore_shroom", "ogre", "red_fiend", "orc_brute", "fallen_angel", "gold_golem", "twin_blade",
	"shroom_small", "shroom_normal", "shroom_large", "tiny_slug", "gnoll_brute", "gnoll_scout", "gnoll_shaman", "gnoll_overseer", "forest_ent", "forest_centaur", "dark_cleric", "pumpkin_dude", "treasure_goblin"]  # 새 적은 꼭 여기에 (없으면 손님 화면에 안 보임)
const GRAVITY := preload("res://src/skills/gravity_well_skill.gd")
const KINDS := ["", "web", "rock", "fire", "slash", "arrow", "bomb", "hex", "homing"]
const SNAP_HZ := 15.0
## 4명 12번, 5~6명 10번: 손님이 많으면 중계 서버로 나가는 양이 사람 수만큼 늘어 줄인다 (사이는 손님 화면이 예측)
const SNAP_HZ_4 := 12.0
const SNAP_HZ_BIG := 10.0
## 0.20.6: 적 하나 14바이트 (예전 실수 8개 = 32바이트), 투사체 하나 14바이트 (예전 28)
const E_BYTES := 14
const P_BYTES := 14
## 누구의 화면에도 안 보일 먼 적은 보내지 않는다 (화면 반 대각선 약 275 + 원거리 무기 여유). 보스는 늘
const CULL := 420.0
## 동료가 넣은 피해 숫자 색 (내 숫자는 노란색)
const PARTNER_NUM := Color("a8e6ff")
const PARTNER_CRIT := Color("6fd0ff")

static var _proj_next := 1

## 손님: 방장이 보낸 균형의 심판자 정보 (Arbiter.info() 모양, 없으면 빈 배열)
var arb_info: Array = []
var main: Main
var host := false
var _t := 0.0
var _defs := {}
var _projs := {}
var _hold: Label
## 방장: 지난 snap 뒤에 죽은 적 번호 (손님 화면은 이 번호만 죽는 연기, 나머지 사라진 것은 멀어져 빠진 것)
var _dead := PackedInt32Array()


## 투사체 번호 (처음 물을 때 붙인다)
static func proj_net_id(b: EnemyProjectile) -> int:
	if b.net_id == 0:
		b.net_id = _proj_next
		_proj_next += 1
	return b.net_id


func setup(m: Main) -> void:
	main = m
	host = Net.inst.is_host()
	if host:
		# 바닥 예고·장판이 생기면 손님 화면에도 만들게 알린다
		main.floor_layer.child_entered_tree.connect(func(n): _send_fx.call_deferred(n))
		Telegraph.on_lock = func(id, pos, secs): Net.inst.send(0, "fx_lock", [id, pos, secs])
		main.enemies.enemy_killed.connect(func(e: Enemy): _dead.append(e.net_id))
	process_mode = Node.PROCESS_MODE_ALWAYS
	Net.inst.event.connect(_on_event)
	if not host:
		Net.inst.send(Net.inst.host_id, "hello")  # 판 도중 다시 들어왔으면 방장이 지금 층을 알려 줌
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_hold = UiKit.label("", 12, Color("8fe3ff"))
	_hold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hold.visible = false
	layer.add_child(_hold)
	UiKit.wide(_hold, 120.0, 16.0)


## 동료 하나 만들기 (방장: 적이 노리는 대역 ProxyPlayer, 손님: 받은 대로 움직이는 RemotePlayer)
func add_partner(id: int) -> Node2D:
	var ids: Array = Net.inst.order()
	var info: Dictionary = Net.inst.players.get(id, {})
	var hero := GameState.hero_from_net(str(info.get("hero", "knight")))
	var label := "P%d" % (ids.find(id) + 1)
	var start := main.player.global_position + Vector2(32 if ids.find(id) > 0 else -32, 0)
	var node: Node2D
	if host:
		var pp := ProxyPlayer.new()
		pp.name = "Proxy%d" % id
		pp.position = start
		main.actors.add_child(pp)
		pp.setup_proxy(main.config, hero, id, label)
		main.enemies.targets.append(pp)
		node = pp
	else:
		var rp := RemotePlayer.new()
		rp.name = "Remote%d" % id
		rp.setup(id, hero, label)
		rp.position = start
		main.actors.add_child(rp)
		node = rp
	main.remotes[id] = node
	return node


## 판 중에 동료가 다시 들어옴 (중계 서버가 알려 줌): 새 캐릭터로 합류. 방장은 지금 층을 알려 준다
func on_rejoin(id: int) -> void:
	if main.remotes.has(id):
		return
	add_partner(id)
	main.party.downed.erase(id)
	main.party.rebuild_ui()
	# 들어온 사람은 누가 고르는 중인지 모른다 → 내가 고르는 중이면 알려 줌
	if main.level_up.visible or main.stage_stats.visible or main.items.busy():
		Net.inst.send(id, "choosing", [true])

	Fx.text(main.fx_layer, main.player.body_center() - Vector2(0, 24), "친구가 다시 들어왔다", Color("8fe3ff"))
	main.party.rescale()
	# 층은 손님 화면이 다 만들어진 뒤 손님이 "hello"로 물어보면 알려 준다


func _physics_process(delta: float) -> void:
	if not host or get_tree().paused:
		return
	_t -= delta
	if _t <= 0.0:
		var n := Net.inst.players.size()
		_t = 1.0 / (SNAP_HZ if n <= 3 else (SNAP_HZ_4 if n == 4 else SNAP_HZ_BIG))
		_send_snap()


# ─── 방장: 상태 보내기 ───

func _send_snap() -> void:
	# 누군가의 화면 가까이 있는 적만 (멀리 있는 적까지 모두 보내면 6명·적 150마리에 한 번 5KB)
	var eyes: Array[Vector2] = [main.player.global_position]
	for rp in main.remotes.values():
		if is_instance_valid(rp):
			eyes.append(rp.global_position)
	var cull2 := CULL * CULL
	var e := PackedByteArray()
	e.resize(main.enemies.enemies.size() * E_BYTES)
	var o := 0
	for en in main.enemies.enemies:
		if not is_instance_valid(en) or en.dead:
			continue
		var idx := DEF_IDS.find(en.def.id)
		if idx < 0:
			continue
		var gp := en.global_position
		if not en.is_boss_unit():
			var near := false
			for p in eyes:
				if p.distance_squared_to(gp) < cull2:
					near = true
					break
			if not near:
				continue
		var flags := 0
		if en.windup_t > 0.0: flags |= 1
		if en.stun_t > 0.0: flags |= 2
		if en.elite: flags |= 4
		if en.burn_t > 0.0: flags |= 8
		if en.slow_t > 0.0: flags |= 16
		if en.untargetable or not en.sprite.visible: flags |= 32
		if en.buff_t > 0.0: flags |= 64
		var maxhp := (en as Boss).max_hp_value if en is Boss else en.spawn_hp
		if en.net_dealt_crit: flags |= 128
		e.encode_u32(o, en.net_id)
		e.encode_u8(o + 4, idx)
		e.encode_s16(o + 5, clampi(roundi(gp.x), -32768, 32767))
		e.encode_s16(o + 7, clampi(roundi(gp.y), -32768, 32767))
		e.encode_u8(o + 9, flags)
		e.encode_u8(o + 10, clampi(roundi(en.hp / maxf(maxhp, 1.0) * 255.0), 0, 255))
		e.encode_u8(o + 11, clampi(roundi(en._base_scale * 50.0), 1, 255))
		e.encode_u16(o + 12, clampi(roundi(en.net_dealt), 0, 65535))
		o += E_BYTES
		en.net_dealt = 0.0
		en.net_dealt_crit = false
	e.resize(o)
	var pr := PackedByteArray()
	for c in main.fx_layer.get_children():
		if c is EnemyProjectile and not c.is_queued_for_deletion():
			var b := c as EnemyProjectile
			var q := pr.size()
			pr.resize(q + P_BYTES)
			pr.encode_u32(q, proj_net_id(b))
			pr.encode_s16(q + 4, clampi(roundi(b.global_position.x), -32768, 32767))
			pr.encode_s16(q + 6, clampi(roundi(b.global_position.y), -32768, 32767))
			pr.encode_s16(q + 8, clampi(roundi(b.velocity.x), -32768, 32767))
			pr.encode_s16(q + 10, clampi(roundi(b.velocity.y), -32768, 32767))
			pr.encode_u8(q + 12, maxi(0, KINDS.find(b.kind)))
			pr.encode_u8(q + 13, 1 if b.friendly else 0)
	var boss := []
	var bb: Boss = main.boss if is_instance_valid(main.boss) and not main.boss.dead else (main.miniboss if is_instance_valid(main.miniboss) and not main.miniboss.dead else null)
	if bb != null:
		boss = [bb.net_id, bb.boss_name, bb.hp_ratio(), bb.phase]
		if bb is Arbiter:
			boss.append_array((bb as Arbiter).info())
	Net.inst.send(0, "snap", [e, pr, boss, main.floor_t, main.floor_num, int(main.phase), _dead], false)
	Net.inst.snap_bytes += e.size() + pr.size() + _dead.size() * 4
	_dead = PackedInt32Array()


var _fx_next := 1
var _fx := {}


## 방장: 바닥 예고·장판 하나를 손님에게 (손님 화면에선 손님 캐릭터만 판정)
func _send_fx(n: Node) -> void:
	if not is_instance_valid(n):
		return
	var d := {}
	if n is Telegraph:
		var t := n as Telegraph
		t.net_id = _fx_next
		_fx_next += 1
		var fp := 0
		if t.tracking and is_instance_valid(t.follow):
			fp = (t.follow as ProxyPlayer).peer_id if t.follow is ProxyPlayer else Net.inst.my_id()
		d = {"t": "tg", "id": t.net_id, "p": t.global_position, "r": t.radius, "dur": t.duration, "c": t.color,
			"dir": t.dir, "len": t.length, "w": t.width, "fp": fp}
	elif n is WebPatch:
		d = {"t": "web", "p": (n as Node2D).global_position}
	elif n is PlagueGiant.PoisonPool:
		d = {"t": "pool", "p": n.global_position, "dps": n.dps}
	elif n is PlagueGiant.ShockRing:
		d = {"t": "ring", "p": n.global_position, "max": n.max_radius, "time": n.time, "dmg": n.damage}
	elif n is DeathZone:
		d = {"t": "dz", "p": n.global_position, "safe": n.safe, "dmg": n.damage}
	elif n is AshenLord.TideZone:
		d = {"t": "tide", "p": n.boss.global_position if is_instance_valid(n.boss) else n.src_pos, "dur": n.duration}
	elif n is AshenLord.ConeMark:
		d = {"t": "cone", "p": n.global_position, "dir": n.dir, "len": n.length, "half": n.half, "dur": n.duration}
	if not d.is_empty():
		Net.inst.send(0, "fx", [d])


## 손님: 방장이 보낸 바닥 예고·장판 만들기
func _build_fx(d: Dictionary) -> void:
	var fl := main.floor_layer
	var me := main.player
	match d["t"]:
		"tg":
			var t := Telegraph.new()
			t.position = d["p"]
			t.radius = d["r"]
			t.duration = d["dur"]
			t.color = d["c"]
			t.dir = d["dir"]
			t.length = d["len"]
			t.width = d["w"]
			if int(d["fp"]) != 0:
				t.tracking = true
				t.follow = me if int(d["fp"]) == Net.inst.my_id() else main.remotes.get(int(d["fp"]))
			fl.add_child(t)
			_fx[int(d["id"])] = t
		"web":
			var w := WebPatch.new()
			w.position = d["p"]
			w.player = me
			fl.add_child(w)
		"pool":
			var pool := PlagueGiant.PoisonPool.new()
			pool.position = d["p"]
			pool.player = me
			pool.dps = d["dps"]
			fl.add_child(pool)
		"ring":
			var r := PlagueGiant.ShockRing.new()
			r.position = d["p"]
			r.player = me
			r.max_radius = d["max"]
			r.time = d["time"]
			r.damage = d["dmg"]
			fl.add_child(r)
		"dz":
			var z := DeathZone.new()
			z.position = d["p"]
			z.player = me
			z.damage = d["dmg"]
			for s in d["safe"]:
				z.safe.append(s)
			fl.add_child(z)
		"tide":
			var td := AshenLord.TideZone.new()
			td.src_pos = d["p"]
			td.duration = d["dur"]
			td.obstacles = main.dungeon.obstacles
			td.local_player = me
			fl.add_child(td)
			main.screen_fx.cutin("기둥 뒤에 숨어라!", Color("ffb36b"), 0.8)
		"cone":
			var cm := AshenLord.ConeMark.new()
			cm.position = d["p"]
			cm.dir = d["dir"]
			cm.length = d["len"]
			cm.half = d["half"]
			cm.duration = d["dur"]
			fl.add_child(cm)


# ─── 손님: 받은 상태 그리기 ───

func _def(idx: int) -> EnemyDef:
	if not _defs.has(idx):
		_defs[idx] = load("res://assets/data/enemies/%s.tres" % DEF_IDS[idx])
	return _defs[idx]


func _apply_snap(args: Array) -> void:
	var e: PackedByteArray = args[0]
	var dead: PackedInt32Array = args[6] if args.size() > 6 else PackedInt32Array()
	var now := Time.get_ticks_msec()
	var seen := {}
	var i := 0
	while i + E_BYTES <= e.size():
		var id := e.decode_u32(i)
		var idx := e.decode_u8(i + 4)
		var pos := Vector2(e.decode_s16(i + 5), e.decode_s16(i + 7))
		var flags := e.decode_u8(i + 9)
		var hpr := e.decode_u8(i + 10) / 255.0
		var sc := e.decode_u8(i + 11) / 50.0
		var dealt := float(e.decode_u16(i + 12))
		i += E_BYTES
		seen[id] = true
		var en: Enemy = main.enemies.by_id.get(id)
		if en == null or not is_instance_valid(en):
			en = Enemy.new()
			en.net_id = id
			en.puppet = true
			main.enemies.spawn(_def(idx), pos, en)
			en.net_target = pos
			en.net_vel = Vector2.ZERO
			en.net_at = now
			if absf(sc - 1.0) > 0.03:
				en.resize(sc)
		else:
			# 0.20.6: 두 번 받은 자리로 빠르기를 어림해, 다음 것이 올 때까지 앞으로 밀어 그린다 (멈췄다 순간이동 대신)
			var dt := (now - en.net_at) / 1000.0
			if dt > 0.02 and dt < 0.5:
				en.net_vel = ((pos - en.net_target) / dt).limit_length(260.0)
			else:
				en.net_vel = Vector2.ZERO
			en.net_at = now
		en.net_target = pos
		en.net_age = 0.0
		en.elite = flags & 4 != 0
		en.windup_t = en.def.windup * 0.5 if flags & 1 else 0.0
		en.stun_t = 0.5 if flags & 2 else 0.0
		if flags & 2:
			en.net_vel = Vector2.ZERO
		en.burn_t = 0.3 if flags & 8 else 0.0
		en.slow_t = 0.3 if flags & 16 else 0.0
		en.buff_t = 0.3 if flags & 64 else 0.0
		var hidden := flags & 32 != 0
		en.untargetable = hidden
		en.sprite.visible = not hidden
		en._shadow.visible = not hidden and not Fx.low
		en.hp = hpr * en.spawn_hp
		if dealt >= 0.5:
			# 동료(방장)가 때린 피해: 깜빡임 + 동료 색 숫자
			en._flash = 0.08
			Fx.damage_number(main.actors, en.body_center(), dealt, PARTNER_CRIT if flags & 128 else PARTNER_NUM, flags & 128 != 0)
	var dead_set := {}
	for d in dead:
		dead_set[d] = true
	for id in main.enemies.by_id.keys():
		if not seen.has(id):
			var gone: Enemy = main.enemies.by_id[id]
			# 죽은 것만 연기 (멀어져 빠진 것은 조용히)
			if is_instance_valid(gone) and dead_set.has(id):
				Fx.death_puff(main.actors, gone.body_center())
			main.enemies.remove(gone)
	# 투사체
	var pr: PackedByteArray = args[1]
	var pseen := {}
	i = 0
	while i + P_BYTES <= pr.size():
		var pid := pr.decode_u32(i)
		pseen[pid] = true
		var got: Variant = _projs.get(pid)  # 층 이동 등으로 이미 지워졌을 수 있다 (타입 변수에 넣으면 오류)
		var b: EnemyProjectile = got if got != null and is_instance_valid(got) else null
		if b == null:
			b = EnemyProjectile.new()
			b.puppet = true
			b.net_id = pid
			b.kind = KINDS[pr.decode_u8(i + 12)]
			main.fx_layer.add_child(b)
			_projs[pid] = b
		b.global_position = Vector2(pr.decode_s16(i + 4), pr.decode_s16(i + 6))
		b.velocity = Vector2(pr.decode_s16(i + 8), pr.decode_s16(i + 10))
		b.friendly = pr.decode_u8(i + 13) == 1
		i += P_BYTES
	for pid in _projs.keys():
		if not pseen.has(pid):
			if is_instance_valid(_projs[pid]):
				_projs[pid].queue_free()
			_projs.erase(pid)
	# 보스 막대·층 시간
	var boss: Array = args[2]
	# 균형의 심판자: 모습·봉인·남은 시간·심판 예고 (손님 HUD와 머리 위 막대)
	if not boss.is_empty():
		var bp: Enemy = main.enemies.by_id.get(int(boss[0]))
		if bp != null and is_instance_valid(bp):
			bp.boss_puppet = true
	arb_info = boss.slice(4) if boss.size() >= 8 else []
	if not arb_info.is_empty():
		var pup: Enemy = main.enemies.by_id.get(int(boss[0]))
		if pup != null and is_instance_valid(pup):
			var bar := pup.get_node_or_null("SealBar") as Arbiter.SealBar
			if bar == null:
				bar = Arbiter.SealBar.new()
				bar.name = "SealBar"
				bar.position = Vector2(0, -pup.radius * 2.0 - 22.0)
				pup.add_child(bar)
			bar.data = arb_info
	if boss.is_empty():
		main.hud.show_boss_remote("", -1.0, 1)
	else:
		main.hud.show_boss_remote(boss[1], boss[2], boss[3])
	main.floor_t = args[3]
	main.phase = args[5]
	if main.phase == Main.Phase.WAVES:
		main.hud.set_boss_timer(main.config.floor_time - main.floor_t)
	else:
		main.hud.set_boss_timer(-1.0)


## 손님: 방장 화면에서 맞은 공격을 내 캐릭터로 판정
func _apply_hurt(args: Array) -> void:
	var attacker: Node = null
	var ref: ProjRef = null
	if int(args[2]) != 0:
		attacker = main.enemies.by_id.get(int(args[2]))
	elif int(args[3]) != 0:
		ref = ProjRef.new()
		ref.id = int(args[3])
		attacker = ref
	main.player.hurt(args[0], args[1], attacker)
	if ref != null:
		ref.free()


func _on_event(from_id: int, kind: String, args: Array) -> void:
	match kind:
		"snap":
			if not host:
				_apply_snap(args)
		"hurt":
			_apply_hurt(args)
		"act":
			PartnerFx.weapon(main.fx_layer, main.enemies, main.remotes.get(from_id), args)
		"skill":
			var who: Node2D = main.remotes.get(from_id)
			if who != null and is_instance_valid(who):
				PartnerFx.skill(main.fx_layer, who, who.hero.color, args)
		"heal":
			if not main.player.dead:
				main.player.heal(args[0])
				if args.size() < 2 or not args[1]:
					Fx.text(main.fx_layer, main.player.global_position - Vector2(0, 34), "+%d" % roundi(args[0]), Color("7dffa0"), 10)
		"aspect":
			Arbiter.guest_immune = args[0]
			for en in main.enemies.enemies:
				if en.def.id == "arbiter":
					en.sprite.modulate = Affinity.RACE_COLORS[args[1]].lightened(0.2)
		"judged":
			main.player.judge()
		"buff":
			if args[0] == "shield" and not main.player.dead:
				main.player.give_shield(args[1], args[2])
		"xp":
			main.coop_xp(args[0])
		"xpall":
			main.party.gain(args[0], args[1])
		"cutin":
			main.screen_fx.cutin(args[0], args[1], 0.7)
		"fx":
			if not host:
				_build_fx(args[0])
		"fx_lock":
			var tgv: Variant = _fx.get(int(args[0]))
			if tgv != null and is_instance_valid(tgv):
				var tg: Telegraph = tgv
				tg.global_position = args[1]
				tg.lock(args[2])
		"hit":
			var en: Enemy = main.enemies.by_id.get(int(args[0]))
			if en != null and is_instance_valid(en):
				var who: Node2D = main.remotes.get(from_id)
				Enemy.remote_hero = who.hero.id if who != null and is_instance_valid(who) else ""  # 때린 사람 직업 (상성·심판자·콤보)
				en.remote_hit(args[1], args[2], args[3], args[4], args[5], from_id)
		"vuln":
			var ev: Enemy = main.enemies.by_id.get(int(args[0]))
			if ev != null and is_instance_valid(ev):
				ev.expose(args[1])
		"ping":
			if main.ping != null:
				main.ping.receive(args[0], args[1])
		"combo":
			CoopCombo.show(args[0], args[1], args[2])
			if args[0] == 2:  # 일식: 손님도 잿불
				main.combo_embers += int(args[2])
		"shock":
			# 손님이 패링: 방장 적에 충격파
			ParryFeedback.shockwave(main, args[0], args[1])
		"shove":  # 0.20.10 손님의 전투 함성: 밀쳐 내고 겁먹게
			var en3: Enemy = main.enemies.by_id.get(int(args[0]))
			if en3 != null and is_instance_valid(en3):
				en3.shove(args[1], args[2], args[3])
		"stun":
			var en2: Enemy = main.enemies.by_id.get(int(args[0]))
			if en2 != null and is_instance_valid(en2):
				en2.stun(args[1])
		"reflect":
			for c in main.fx_layer.get_children():
				if c is EnemyProjectile and (c as EnemyProjectile).net_id == int(args[0]) and not c.friendly:
					var b := c as EnemyProjectile
					b.reflect(args[1], b.damage * main.config.reflect_damage_mult)
					break
		"bigcut":  # 동료가 주문서를 씀: 같은 컷인 (멈춤은 "choosing"으로)
			main.items.show_cutin(args[0], args[1])
		"item_fx":
			ItemEffects.play_remote(main, args[0], args[1], args[2], main.remotes.get(from_id))
		"timestop":
			ItemEffects.time_stop(main, args[0])
		"gift":
			ShopScreen.receive_gift(main, from_id, int(args[0]))
		"shop_done":
			if host:
				main.items.shop.mark_done(from_id)
		"shop_close":
			if not host:
				main.items.shop.close()
		"terrain_fx":
			if not host:
				main.terrain.play_fx(args[0], args[1], args[2])
		"stats":
			main.party.on_stats(from_id, int(args[0]), args[1])
		"choosing":
			main.party.set_choosing(from_id, args[0])
			main.coop_update_hold()
		"use":
			if host:
				_apply_use(int(args[0]), from_id)
		"it_used":
			if not host:
				var it := main.interactions.find_id(int(args[0]))
				if it != null:
					it.interact_by(int(args[1]) == Net.inst.my_id())
		"it_add":
			if not host:
				main.interactions.spawn_kind(args[0], args[1], int(args[2]))
		"hello":
			if host and main.floor_num > 1:
				Net.inst.send(from_id, "floor", [main.floor_num])
			if host and main.boss_room.inside:
				Net.inst.send(from_id, "boss_room", [])  # 보스방 안에서 들어온 사람도 보스방으로
			# 방장: 늦게 들어온 사람은 모두의 평균 레벨까지 따라잡게 (화면이 다 만들어진 뒤라 여기서)
			if host:
				var lv := main.party.catchup_level(from_id)
				if lv > 1:
					Net.inst.send(from_id, "catchup", [lv])
			# 0.20.13 들어온 사람 화면의 상자·물건을 방장 것과 맞춘다 (보스방·지하실 안이면 그쪽이 알아서 비운다)
			if host and not main.boss_room.inside and not main.cellar.inside:
				Net.inst.send(from_id, "it_sync", [main.floor_num, main.interactions.sync_rows()])
		"alch":  # 0.20.14 동료 연금술사: 중력 붕괴 코어 / 연막 (방장 화면이면 적에게도 걸림)
			match String(args[0]):
				"well":
					GRAVITY.remote(main.fx_layer, main.enemies, args[1], args[2], args[3], host)
				"smoke":
					SmokeLeap.spawn(main.fx_layer, main.enemies, args[1], host)
		"cleric":  # 0.20.19 동료 성직자: 빛의 감옥 / 성역 (방장 화면이면 적에게도 걸림)
			LightCageSkill.remote(main.fx_layer, main.enemies, String(args[0]), args[1], args[2], args[3], host)
		"tgob":  # 0.20.13 보물 고블린 소식 (방장 → 손님)
			if not host:
				TreasureGoblin.on_net(main, args)
		"gamble":  # 0.20.13 동료가 피의 도박 주사위를 굴림 (글자만)
			var g := main.interactions.find_id(int(args[0]))
			if g is Gambler:
				(g as Gambler).show_remote(CoopParty.tag(from_id), int(args[1]), int(args[2]))
		"it_sync":
			if not host:
				main.interactions.apply_sync(int(args[0]), args[1])
		"floor":
			if not host:
				main.coop_goto_floor(int(args[0]))
		"boss_room":
			if not host:
				main.boss_room.enter()
		"lowspec":  # 손님 → 방장: 저사양 모드 켬/끔 (방장이 적 상한을 낮춘다)
			if host and main.perf != null:
				main.perf.set_party_low(from_id, bool(args[0]))
		"plate":  # 손님 → 방장: 밟음 / 방장 → 손님: 눌림 그림
			var pl := main.interactions.find_id(int(args[0]))
			if pl is PressurePlate:
				if host:
					(pl as PressurePlate).press()
				else:
					(pl as PressurePlate).show_down()
		"cellar":
			if not host:
				main.cellar.enter()
		"cellar_up":
			if not host:
				main.cellar.leave()
		"catchup":
			LateJoin.catch_up(main, int(args[0]))
		"downed":
			main.party.on_downed(from_id)
		"revive":
			main.coop_revived(args[0] if args.size() > 0 else 0.4)
		"revived":
			main.party.on_revived(from_id)
		"gameover":
			main.coop_game_over()
		"rez_floor":
			if not host:
				PaidRevive.restart_floor(main, int(args[0]))
		"win":
			if not host:
				main._win()
		"continue":
			if not host:
				main.coop_continue()


## 상호작용(F): 방장은 바로 처리하고 알림, 손님은 방장에게 부탁
func request_use(it: Interactable) -> void:
	if host:
		_apply_use(it.net_id, Net.inst.my_id())
	else:
		Net.inst.send(Net.inst.host_id, "use", [it.net_id])


func _apply_use(id: int, by: int) -> void:
	var it := main.interactions.find_id(id)
	if it == null:
		return
	if Interactions.is_spent(it):
		return  # 이미 쓴 것 (다시 들어온 사람 화면에 남아 있던 것 등)
	Net.inst.send(0, "it_used", [id, by])
	it.interact_by(by == Net.inst.my_id())


func show_hold(on: bool) -> void:
	_hold.visible = on and not ScrollCutin.active  # 동료 주문서 컷인 중엔 컷인만
	# 누가 고르는지 실제 번호로 (예전엔 방장 화면은 늘 P2, 손님 화면은 늘 P1이라고 나왔음)
	var names := []
	for id in main.party.choosing_ids():
		names.append(CoopParty.tag(id))
	_hold.text = "%s 고르는 중..." % (", ".join(names) if not names.is_empty() else "동료")


## 손님 쪽에서 투사체를 패링할 때 Player.hurt에 넘기는 표시 (어떤 투사체였는지)
class ProjRef extends Node:
	var id := 0
