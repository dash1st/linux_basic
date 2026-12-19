class_name Main
extends Node2D
## 플레이 씬: 조립 + 판 진행(시간·처치·경험치·레벨업·사망) + 층 진행.
## 층: floor_time 버티면 보스 → 보스 처치 → 계단(F) → 다음 층 (적이 더 세고 웨이브가 앞당겨짐).
## final_floor 보스를 잡으면 승리.

const CONFIG_PATH := "res://assets/data/game_config.tres"
## 층별 보스 [데이터, 스크립트, 크기 배율] (마지막 층 다음은 처음부터 다시)
var BOSSES := [
	[preload("res://assets/data/enemies/spider_queen.tres"), SpiderQueen, 1.0],
	[preload("res://assets/data/enemies/stone_golem.tres"), StoneGolem, 1.0],
	[preload("res://assets/data/enemies/lich.tres"), Lich, 1.0],
	[preload("res://assets/data/enemies/fallen_knight.tres"), FallenKnight, 1.7],
	[preload("res://assets/data/enemies/plague_giant.tres"), PlagueGiant, 1.5],
	[preload("res://assets/data/enemies/ashen_lord.tres"), AshenLord, 1.8],
]
## 협동 전용 7층 최종 보스 (서로 다른 직업이어야 이긴다)
var COOP_FINAL := [preload("res://assets/data/enemies/arbiter.tres"), Arbiter, 2.0]

enum Phase { WAVES, BOSS, CLEARED }

@export var config: GameConfig
## 판마다 지도 시드를 새로 뽑나 (테스트는 끄고 고정 시드)
static var random_maps := true

var dungeon: DungeonFloor
## 발 위치 기준으로 앞뒤가 정렬되는 층 (플레이어·적·기둥·상자)
var actors: Node2D
## 투사체·연출 층 (actors 위)
var fx_layer: Node2D
var gems: GemField
var player: Player
var stats: PlayerStats
var enemies: EnemyManager
var spawner: WaveSpawner
var loadout: Loadout
var camera: FollowCamera
var hud: Hud
var level_up: LevelUpScreen
var game_over: GameOverScreen
var stage_stats: StageStatsScreen
var terrain: Terrain  ## 지형지물·지형 사냥·길 찾기
var boss_room: BossRoom  ## 보스방 문·따로 된 보스방 (0.20.1)
var fairy: FairyVisitor  ## 숲의 요정 (0.20.2)
var story: StoryDirector  ## 층 이야기·보스 한 마디·엔딩 (0.21)
var cellar: Cellar  ## 발판을 풀면 열리는 숨은 지하실 (0.20.3)
var harvest: Harvest  ## 수확제: 호박 머리 떼 (0.20.3)
var perf: Perf  ## 저사양 모드·적 상한 (0.20.4)
var items: ItemBag  ## 아이템 칸·떠돌이 상인
var skills: SkillSet
var time_fx: TimeFx
var screen_fx: ScreenFx
var sfx: Sfx
var ambience: Ambience
var interactions: Interactions
## 바닥에 깔리는 것 (함정 가시) — actors 아래
var floor_layer: Node2D
var pause_menu: PauseMenu
## 터치 기기에서만 생긴다
var touch: TouchControls

var elapsed := 0.0
var kills := 0
var level := 1
var xp := 0.0
var _pending_levels := 0
var _bonus_cards := 0
## 구르기로 적을 통과한 횟수 (roll_stack_needed마다 자동 무기 재발동)
var roll_stack := 0
var parries := 0
var elite_kills := 0
## 층 진행
var floor_num := 1
var floor_t := 0.0
var phase := Phase.WAVES
var boss: Boss
var boss_kills := 0
var won := false
## 정복 뒤 계속 내려가는 중 (무한 모드)
var endless := false
## 0.21.1 혼자 맹세의 시련: 여섯 맹세를 모아 7층(균형의 심판자)으로 내려감 (OathTrial)
var trial := false
## 메타 강화: 남은 카드 다시 뽑기·부활 횟수, 이번 판에 얻은 잿불
var rerolls := 0
var revives := 0
var embers_gained := 0
## 협동 콤보 "일식"으로 얻은 잿불 (판 끝에 더함)
var combo_embers := 0
## 0.18 잿빛 서약 (src/world/oath_event.gd)
var oath: OathEvent
## 협동: 퀵 핑, 심판자 정보 칸 (혼자면 null)
var ping: Ping
var arbiter_hud: ArbiterHud
var _bonus_title := "보물 상자!"
## 반지 (미니보스 → 반지 상자 → 3개 중 하나)
var rings: Rings
var miniboss: Boss
var _mini_spawned := false
var _ring_pending := 0
var tutorial: Tutorial
## 2인 협동 (Net.inst.active): 다른 사람 캐릭터(방장 쪽은 ProxyPlayer, 손님 쪽은 RemotePlayer), 상태 보내기 타이머
var remotes := {}
var coop: CoopSync
## 협동: 쓰러짐(부활 대기)·상대 쓰러짐·부활 진행
var downed := false
## 협동 동료 여럿 (쓰러짐·일으키기·성직자·카드 고르기·관전)
var party: CoopParty
## 잿불로 부활했다 (다시 끝나도 판 수를 또 세지 않게, PaidRevive)
var revived_paid := false
var _send_t := 0.0
## 도감에 더할 것 (판 끝·층 이동 때 저장)
var codex_pending := {}
## 미니맵 (혼자 할 때도), 협동: 동료 상태 칸·함께 효과 빛줄기
var minimap: Minimap
var partner_panel: PartnerPanel
var bond: BondLink
var _ambient: CanvasModulate


func _ready() -> void:
	if config == null:
		config = load(CONFIG_PATH) as GameConfig
	config = config.duplicate()  # 판마다 바꾸는 값(시드·휴대폰 적 수)은 복사본에 (원본 데이터는 그대로)
	if UiKit.is_touch() and config.max_enemies > config.max_enemies_touch:
		config.max_enemies = config.max_enemies_touch
	# 0.19.5: 판마다 다른 지도 (예전엔 시드가 늘 7이라 매번 같은 지도). 협동은 중계 서버가 정한 같은 시드
	if Net.inst != null and Net.inst.active:
		config.arena_seed = Net.inst.seed_value % 1000000
	elif random_maps and DisplayServer.get_name() != "headless":  # 화면 없는 테스트는 고정 시드
		config.arena_seed = randi() % 1000000
	Difficulty.begin_run(config, Difficulty.from_net(str(Net.inst.players.get(Net.inst.host_id, {}).get("hero", ""))) if Net.inst != null and Net.inst.active else Difficulty.selected())
	RenderingServer.set_default_clear_color(Color("0d0b10"))

	var ambient := CanvasModulate.new()
	ambient.name = "Ambient"
	ambient.color = config.ambient_color
	add_child(ambient)
	_ambient = ambient

	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)
	ambience = Ambience.new()
	add_child(ambience)
	time_fx = TimeFx.new()
	time_fx.name = "TimeFx"
	add_child(time_fx)

	dungeon = DungeonFloor.new()
	dungeon.name = "Dungeon"
	add_child(dungeon)

	floor_layer = Node2D.new()
	floor_layer.name = "FloorLayer"
	add_child(floor_layer)

	gems = GemField.new()
	gems.name = "Gems"
	add_child(gems)

	actors = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	add_child(actors)

	fx_layer = Node2D.new()
	fx_layer.name = "Fx"
	add_child(fx_layer)

	dungeon.setup(config, actors)

	stats = PlayerStats.new()
	Meta.apply_to(stats)
	rerolls = Meta.level("reroll")
	revives = Meta.level("undying")
	player = Player.new()
	player.name = "Player"
	actors.add_child(player)
	player.setup(config, stats, GameState.hero())
	player.global_position = dungeon.center()
	gems.setup(config, player, stats)

	enemies = EnemyManager.new()
	enemies.name = "Enemies"
	add_child(enemies)
	enemies.setup(config, player, actors)
	enemies.world = fx_layer
	enemies.floor_layer = floor_layer
	enemies.dungeon = dungeon

	spawner = WaveSpawner.new()
	spawner.name = "Spawner"
	add_child(spawner)
	spawner.setup(config, enemies, dungeon, player)
	spawner.elite_spawned.connect(func(_e): screen_fx.cutin("엘리트 등장", Color("ff7a5a"), 0.6))

	loadout = Loadout.new()
	loadout.name = "Loadout"
	add_child(loadout)
	loadout.setup(config, player, enemies, stats, fx_layer)

	camera = FollowCamera.new()
	camera.name = "Camera"
	add_child(camera)
	camera.setup(config, player, dungeon.floor_rect())

	screen_fx = ScreenFx.new()
	screen_fx.name = "ScreenFx"
	add_child(screen_fx)

	skills = SkillSet.new()
	skills.name = "Skills"
	add_child(skills)
	skills.dungeon = dungeon
	skills.setup(config, player, enemies, stats, fx_layer, camera, time_fx, screen_fx)
	skills.used.connect(_on_skill_used)

	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.setup(player, skills)
	hud.markers.source = _marker_targets
	skills.main = self
	Weapon.main_ref = self

	level_up = LevelUpScreen.new()
	level_up.name = "LevelUp"
	add_child(level_up)
	interactions = Interactions.new()
	interactions.name = "Interactions"
	add_child(interactions)
	interactions.setup(self)
	terrain = Terrain.attach(self)
	boss_room = BossRoom.attach(self)
	fairy = FairyVisitor.attach(self)
	story = StoryDirector.attach(self)
	cellar = Cellar.attach(self)
	harvest = Harvest.attach(self)
	perf = Perf.attach(self)
	items = ItemBag.attach(self)

	rings = Rings.new()
	rings.name = "Rings"
	rings.main = self
	add_child(rings)
	rings.changed.connect(func(): hud.set_rings(rings))

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	if UiKit.is_touch():
		touch = TouchControls.new()
		touch.name = "TouchControls"
		add_child(touch)
		touch.setup(player, skills, interactions)
		hud.set_touch_mode(true)

	tutorial = Tutorial.new()
	tutorial.name = "Tutorial"
	tutorial.main = self
	add_child(tutorial)

	game_over = GameOverScreen.new()
	game_over.name = "GameOver"
	add_child(game_over)
	stage_stats = StageStatsScreen.new()
	stage_stats.name = "StageStats"
	stage_stats.main = self
	add_child(stage_stats)
	game_over.stats_requested.connect(func(): stage_stats.open_run(StageStatsScreen.summary(self, false)))

	enemies.enemy_killed.connect(_on_enemy_killed)
	gems.collected.connect(func(x: float): add_xp(x * stats.xp_mult))
	player.hurt_taken.connect(_on_player_hurt)
	skills.used.connect(func(slot: int, sk: Skill): rings.on_skill_used(slot, sk))
	skills.used.connect(func(_s: int, _k: Skill): loadout.on_trigger("skill"))  # 0.18 갈래 특수
	oath = OathEvent.new(self)
	player.parried.connect(_on_parried)
	player.dodged.connect(_on_dodged)
	player.roll_ended.connect(_on_roll_ended)
	player.died.connect(_on_player_died)
	loadout.changed.connect(func(): hud.set_loadout(loadout))
	loadout.evolved.connect(_on_evolved)
	loadout.weapon_added.connect(func(w: Weapon): _codex("weapon_" + w.def.id))
	rings.changed.connect(func():
		for id in rings.owned:
			if not codex_pending.has("ring_" + id):
				_codex("ring_" + id))
	level_up.chosen.connect(_on_choice)
	level_up.reroll_requested.connect(_on_reroll)
	game_over.restart_requested.connect(_restart)
	game_over.continue_requested.connect(continue_endless)
	game_over.revive_requested.connect(func(): PaidRevive.request(self))

	Enemy.local_hero = player.hero.id
	Enemy.remote_hero = ""
	Arbiter.guest_immune = ""
	Arbiter.echo = false
	Spectate.active = false
	RunStats.reset()
	PowerScale.reset(not is_coop_guest())
	CoopCombo.main = null
	enemies.hp_mult = config.enemy_hp_base
	enemies.dmg_mult = config.enemy_dmg_base
	if player.hero.start_weapon != "":
		loadout.add_weapon(player.hero.start_weapon)
	Calamity.attach(self)  # 0.23 만렙 뒤 재앙 (망령·사슬 망자·운석 비) + 사슬 화살표 퍼즐
	minimap = Minimap.new()
	minimap.name = "Minimap"
	hud.add_child(minimap)
	minimap.setup(self)
	UiKit.place(minimap, Vector2(1, 0), Vector2(-70, 20), Minimap.SIZE)
	if Net.inst.active:
		_setup_coop()
	RunSave.attach(self)
	TreasureGoblin.attach(self)
	SmokeLeap.attach(self)  # 0.20.14 연금술사 회피
	if not RunSave.pending.is_empty() and coop == null:  # 0.20.13 판 이어하기 (선물 카드는 이미 받은 판)
		RunSave.restore.call_deferred(self, RunSave.pending)
		RunSave.pending = {}
	else:
		RunSave.pending = {}
		for i in Meta.level("gift"):
			_bonus_title = "맹세의 선물"
			grant_bonus_card.call_deferred()
	hud.set_xp(xp, config.xp_to_next(level), level)
	hud.set_floor(floor_num)
	if config.floor_ambient.size() > 0:
		_ambient.color = Perf.ambient(config.floor_ambient[0])
	ambience.player = player
	ambience.set_floor(1)


## 휴대폰에서 앱을 내리거나 창이 포커스를 잃으면 자동 일시정지
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if pause_menu != null and player != null and not player.dead and UiKit.is_touch():
			pause_menu.open()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("mute"):
		Settings.toggle("sound")
		Fx.text(fx_layer, player.body_center() - Vector2(0, 26), "소리 켬" if Settings.sound else "소리 끔", UiKit.DIM, 10)
	if touch != null and touch.sound_button != null:
		touch.sound_button.set_text("♪" if Settings.sound else "×")


func _physics_process(delta: float) -> void:
	if Net.inst.active:
		_send_t -= delta
		if _send_t <= 0.0:
			_send_t = 1.0 / 20.0  # 초당 20번
			Net.inst.send_state({"p": player.global_position, "f": player.facing, "m": player.velocity.length() > 5.0,
				"r": player.is_rolling(), "st": player.stealth, "hp": player.hp, "mhp": player.max_hp(),
				"lv": level, "rg": skills.rage / maxf(config.rage_max, 1.0)})
	if Net.inst.active:
		party.tick(delta)
		if bond != null:
			bond.update(stats, player.dead or downed, delta)
	Enemy.crit_chance = stats.crit_chance + stats.bond_crit
	if won:
		return
	if player.dead and not (Net.inst.active and Net.inst.is_host()):
		return
	if is_coop_guest():
		elapsed += delta  # 손님: 층 진행·보스는 방장이 정하고 받은 상태로 보여 준다
		hud.set_time(elapsed)
		return
	elapsed += delta
	PowerScale.tick(delta, level)
	if cellar == null or not cellar.inside:
		floor_t += delta  # 지하실에 있는 동안은 층 시간이 멈춘다 (보스·미니보스가 그 사이에 나오지 않게)
	spawner.elapsed = floor_t + (floor_num - 1) * config.floor_wave_head_start
	hud.set_time(elapsed)
	if phase == Phase.WAVES:
		if boss_room.door == null:
			hud.set_boss_timer(config.floor_time - floor_t)
		if not _mini_spawned and floor_t >= config.miniboss_time and floor_t < config.floor_time:
			spawn_miniboss()
		if floor_t >= config.floor_time:
			if BossRoom.enabled:
				boss_room.open_door()  # 보스방 문 → 들어가면 따로 된 방에서 보스
			else:
				start_boss()
	hud.set_enemy_count(enemies.count())
	# 구르는 동안 몸을 통과한 적 기록
	if player.is_rolling():
		for e in enemies.in_radius(player.body_center(), 6.0):
			player.roll_passed[e.get_instance_id()] = true


## 협동: 내 스킬 사용을 상대 화면에 보여 주게 알린다
func _on_skill_used(slot: int, sk: Skill) -> void:
	if Net.inst.active:
		Net.inst.send(0, "skill", [sk.def.id, sk.net_title(), sk.area(), player.facing, sk.def.duration, slot])


func is_coop_guest() -> bool:
	return Net.inst.active and not Net.inst.is_host()


## 2인 협동 시작. 방장: 판을 계산(손님 대역 ProxyPlayer를 적이 노림), 손님: 받은 적·투사체를 보여 주고 내 공격·피격만 처리
func _setup_coop() -> void:
	var host := Net.inst.is_host()
	coop = CoopSync.new()
	coop.name = "CoopSync"
	add_child(coop)
	coop.setup(self)
	party = CoopParty.new()
	add_child(party)
	party.setup(self)
	player.global_position = dungeon.center() + CoopParty.slot(Net.inst.my_id())
	enemies.targets = [player]
	for id in Net.inst.others():
		coop.add_partner(id)
	if host:
		spawner.party_mult = CoopParty.spawn_scale_for(Net.inst.players.size())
		spawner.party_hp = CoopParty.scale_for(Net.inst.players.size())
		spawner.rate_mult = spawner.party_mult * spawner.layout_mult
		enemies.hp_mult *= spawner.party_hp
	else:
		spawner.enabled = false
		enemies.puppet = true
		pass
	party.rebuild_ui()
	Net.inst.state_received.connect(_on_remote_state)
	Net.inst.peer_left.connect(_on_peer_left)
	Net.inst.peer_joined.connect(coop.on_rejoin)
	Net.inst.host_left.connect(_on_host_left)
	Net.inst.status_changed.connect(_on_net_status)
	screen_fx.cutin("함께하기", Color("8fe3ff"), 0.6)
	perf.on_coop_ready()
	CoopCombo.main = self
	CoopCombo.count = 0
	ping = Ping.attach(self)
	arbiter_hud = ArbiterHud.attach(self)


func _on_remote_state(id: int, data: Dictionary) -> void:
	if remotes.has(id) and is_instance_valid(remotes[id]):
		remotes[id].apply(data)


func _on_peer_left(id: int) -> void:
	if remotes.has(id):
		if remotes[id] is Player:
			enemies.targets.erase(remotes[id])
		remotes[id].queue_free()
		remotes.erase(id)
		if party != null:
			party.on_left(id)
			coop_update_hold()
		Fx.text(fx_layer, player.body_center() - Vector2(0, 24), "친구가 나갔다", Color("ffb36b"))
	if party != null:
		party.rescale()


## 손님: 방장이 나가면 판이 멈추므로 알리고 타이틀로
func _on_host_left() -> void:
	if coop != null and coop.host:
		return
	if _host_gone:
		return
	_host_gone = true
	screen_fx.cutin("방장이 나갔다", Color("ffb36b"), 1.2)
	Net.inst.leave()
	await get_tree().create_timer(2.0, true, false, true).timeout
	if is_inside_tree():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://src/game/title.tscn")


var _host_gone := false


func _on_net_status(s: String) -> void:
	if (s == "closed" or s == "failed") and party != null:
		party.on_disconnected()


## 화면 밖 화살표로 가리킬 것: 보스, 리치 성물함, 계단
func _marker_targets() -> Array:
	var out := []
	for rp in remotes.values():
		if is_instance_valid(rp):
			out.append([rp.global_position - Vector2(0, 8), rp.hero.color])
	if ping != null:
		out.append_array(ping.marker_items())
	if interactions != null and is_instance_valid(interactions.merchant) and interactions.merchant.waiting():
		out.append([interactions.merchant.global_position - Vector2(0, 10), Color("7dffa0")])
	if is_instance_valid(boss) and not boss.dead and not boss.untargetable:
		out.append([boss.body_center(), Color("e05aff")])
		if boss is Lich:
			for ph in (boss as Lich).alive_phylacteries():
				out.append([ph.body_center(), Color("b28cff")])
	for e in enemies.enemies:
		if e is Boss and (e as Boss).is_mini and not e.dead and not e.untargetable:
			out.append([e.body_center(), Color("ff9a5a")])
		elif e.def.carry == "sack" and not e.dead:
			out.append([e.body_center(), TreasureGoblin.GOLD])
	if phase == Phase.CLEARED:
		for it in interactions.items:
			if is_instance_valid(it) and it is Stairs:  # 지워진 상자에 is를 먼저 쓰면 오류
				out.append([it.global_position, Color("8fe3ff")])
	return out


## 미니보스: 층 중간에 한 마리. 잡으면 반지 상자
func spawn_miniboss() -> Boss:
	_mini_spawned = true
	var made := MiniBosses.make(floor_num)
	var mb: Boss = made[1]
	var pos := spawner.find_spawn_point()
	if pos == Vector2.INF:
		pos = dungeon.center()
	pos = player.global_position + (pos - player.global_position).limit_length(150.0)
	enemies.spawn(made[0], pos, mb)
	mb.setup_boss(enemies, player, fx_layer, floor_layer, dungeon)
	mb.resize(made[2])
	miniboss = mb
	if phase == Phase.WAVES:
		hud.show_boss(mb)
	screen_fx.cutin(mb.boss_name, Color("ff9a5a"), 0.7)
	Net.inst.send(0, "cutin", [mb.boss_name, Color("ff9a5a")])
	Sfx.play("shout")
	return mb


## 미니보스가 죽은 뒤 (불꽃 정령은 갈라짐) — 남은 미니보스가 없으면 반지 상자
func _after_mini_death(mb: Boss, pos: Vector2) -> void:
	if mb is MiniBosses.FlameSpirit:
		var kids := (mb as MiniBosses.FlameSpirit).split()
		if not kids.is_empty():
			if hud._boss == mb or hud._boss == null:
				hud.show_boss(kids[0])
			return
	for e in enemies.enemies:
		if e is Boss and (e as Boss).is_mini and not e.dead:
			if hud._boss == null or not is_instance_valid(hud._boss):
				hud.show_boss(e)
			return
	if phase == Phase.WAVES:
		hud.show_boss(null)
	var spot := pos if not dungeon.is_blocked(pos, 10.0) else player.global_position
	interactions.spawn_ring_chest(spot)
	Fx.text(fx_layer, spot - Vector2(0, 26), "반지 상자!", Color("d9b4ff"))


## 반지 고르기 (반지 상자)
func grant_ring_choice() -> void:
	if rings.full():
		var got := items.grant_random()
		if got == "":
			player.heal(30.0)
		Fx.text(fx_layer, player.body_center() - Vector2(0, 22), ("반지가 가득 — %s 획득" % ItemDefs.title(got)) if got != "" else "반지가 가득 — 체력 회복", Color("d9b4ff"))
		return
	_ring_pending += 1
	if not level_up.visible:
		_open_level_up()


## 보스 등장: 일반 적 생성 줄이고 엘리트 멈춤
func start_boss(at: Vector2 = Vector2.INF) -> Boss:
	if phase != Phase.WAVES:
		return boss
	phase = Phase.BOSS
	floor_t = maxf(floor_t, config.floor_time)
	spawner.rate_mult = config.boss_spawn_mult
	spawner.elites = false
	var pos := at
	if pos == Vector2.INF:
		pos = spawner.find_spawn_point()
		if pos == Vector2.INF:
			pos = dungeon.center()
		# 플레이어 쪽으로 당기되, 당긴 자리가 벽·기둥이면 플레이어 쪽으로 더 (예전엔 벽 안에 생겨 못 움직이는 보스가 있었다)
		var far := player.global_position + (pos - player.global_position).limit_length(170.0)
		pos = far
		for k in 12:
			if not dungeon.is_blocked(pos, 18.0):
				break
			pos = far.lerp(player.global_position, (k + 1) / 12.0)
		if dungeon.is_blocked(pos, 18.0):  # 그래도 막혔으면 플레이어 둘레에서 트인 자리
			for k in 64:
				var q := player.global_position + Vector2.from_angle(k * 0.7) * (40.0 + k * 3.0)
				if not dungeon.is_blocked(q, 18.0):
					pos = q
					break
	var entry: Array = boss_entry(floor_num)
	var q: Boss = (entry[1] as GDScript).new()
	enemies.spawn(entry[0], pos, q)
	q.setup_boss(enemies, player, fx_layer, floor_layer, dungeon)
	if entry[2] != 1.0:
		q.resize(entry[2])
	q.shake_requested.connect(func(a: float): camera.shake(a))
	q.cutin_requested.connect(func(text: String, col: Color): screen_fx.cutin(text, col, 0.8))
	q.phase_changed.connect(func(_ph):
		screen_fx.cutin(q.phase2_text, Color("ff6b6b"), 0.6)
		Net.inst.send(0, "cutin", [q.phase2_text, Color("ff6b6b")])
		camera.shake(4.0))
	boss = q
	hud.show_boss(q)
	hud.set_boss_timer(-1.0)
	screen_fx.cutin(q.boss_name, Color("e05aff"), 0.9)
	Net.inst.send(0, "cutin", [q.boss_name, Color("e05aff")])
	var hints := {"SpiderQueen": "", "StoneGolem": "기절시키면 룬이 드러난다", "Lich": "성물함부터 부숴라",
		"FallenKnight": "연속 베기를 모두 패링하면 무너진다", "PlagueGiant": "충격파는 구르기로 넘어라",
		"AshenLord": "잿빛 해일이 오면 기둥 뒤로", "Arbiter": "모습마다 봉인을 깨라 — 안 통하는 직업은 동료가 맡는다"}
	var hint: String = hints.get((q.get_script() as Script).get_global_name(), "")
	if hint != "":
		Fx.text(fx_layer, player.body_center() - Vector2(0, 30), hint, Color("e9b6ff"))
	screen_fx.vignette(Color(0.6, 0.1, 0.8, 0.4), 0.6, 0.6)
	camera.shake(4.0)
	Sfx.play("boss")
	return q


## 층 n의 보스. 협동이면 7층은 균형의 심판자, 그 뒤(무한)는 처음 보스부터
func boss_entry(n: int) -> Array:
	if coop != null and n == config.final_floor + 1:
		return COOP_FINAL
	if trial and n == config.final_floor + 1:
		return OathTrial.FINAL
	return BOSSES[(n - 1) % BOSSES.size()]


## 정복 층: 혼자 6층, 협동 7층 (균형의 심판자)
func final_floor() -> int:
	return config.final_floor + (1 if coop != null or trial else 0)


func _on_boss_killed(b: Boss) -> void:
	boss_kills += 1
	phase = Phase.CLEARED
	spawner.enabled = false
	hud.show_boss(null)
	time_fx.hitstop_then_slowmo(0.12, 1.2, 0.25)
	screen_fx.flash(Color(1, 1, 1, 0.7), 0.4)
	screen_fx.cutin("%s 처치!" % b.boss_name, UiKit.GOLD, 1.2)
	Net.inst.send(0, "cutin", ["%s 처치!" % b.boss_name, UiKit.GOLD])
	camera.shake(6.0)
	Fx.ring(fx_layer, b.body_center(), 50.0, Color(2.0, 1.6, 0.6), 0.6)
	# 남은 적은 모두 쓰러진다 (경험치는 준다)
	for e in enemies.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			e.take_damage(999999.0, Vector2.ZERO, 0.0, false, false)
	gems.magnet_all()
	if floor_num >= final_floor() and not endless:
		if OathTrial.offer(self, b.global_position):
			return
		await get_tree().create_timer(2.5, true, false, true).timeout
		_win()
		return
	var spot := b.global_position
	if dungeon.is_blocked(spot, 12.0):
		spot = dungeon.center()
	interactions.spawn_stairs.call_deferred(spot)
	interactions.spawn_chest.call_deferred(spot + Vector2(30, 0))
	Fx.text(fx_layer, spot - Vector2(0, 30), "계단이 열렸다", Color("9fd8ff"))


## 계단: 화면을 어둡게 했다가 새 층으로
func next_floor() -> void:
	if phase != Phase.CLEARED or (player.dead and coop == null):
		return
	if coop != null:
		Net.inst.send(0, "floor", [floor_num + 1])
	player.input_enabled = false
	var done := StageStatsScreen.summary(self, true)
	await screen_fx.fade_out(0.4)
	_build_floor(floor_num + 1)
	Meta.settle(self)
	await screen_fx.fade_in(0.4)
	await _floor_stats(done)
	player.input_enabled = true
	screen_fx.cutin("%d층 · %s" % [floor_num, FloorLayout.NAMES[dungeon.layout]], UiKit.GOLD, 0.8)
	interactions.announce_merchant()
	oath.offer(floor_num)


## 끝낸 층 결과 (협동이면 모두에게 내 몫을 나눠 주고, 화면이 있으면 보여 줌)
func _floor_stats(done: Dictionary, show: bool = true) -> void:
	if party != null:
		party.share_stats(floor_num - 1, done)
	if show and StageStatsScreen.enabled():  # 판 도중 들어와 아직 한 게 없으면 건너뜀
		stage_stats.open_floor(floor_num - 1, done)
		await stage_stats.closed


func _build_floor(n: int) -> void:
	Codex.flush(codex_pending)
	if oath != null:
		oath.clear(n > floor_num)
	floor_num = n
	floor_t = 0.0
	_mini_spawned = false
	miniboss = null
	boss_room.reset()
	cellar.reset()
	phase = Phase.WAVES
	boss = null
	enemies.clear()
	enemies.hp_mult = config.enemy_hp_base * (1.0 + config.floor_hp_scale * (n - 1))
	enemies.dmg_mult = config.enemy_dmg_base * (1.0 + config.floor_dmg_scale * (n - 1))
	gems.clear()
	for c in fx_layer.get_children():
		if c is EnemyProjectile:
			c.queue_free()
	for c in floor_layer.get_children():
		if c != bond:  # 함께 효과 빛줄기는 층이 바뀌어도 남긴다 (지우면 2층부터 효과가 꺼졌다)
			c.queue_free()
	var seed_value := config.arena_seed + n * 1000
	dungeon.rebuild(seed_value, FloorLayout.kind_for(n, seed_value))
	spawner.layout_mult = FloorLayout.SPAWN.get(dungeon.layout, 1.0)
	interactions.reset(seed_value)
	terrain.populate(seed_value)
	camera.setup(config, player, dungeon.floor_rect())
	player.global_position = dungeon.center()
	if coop != null:
		player.global_position += CoopParty.slot(Net.inst.my_id())
		if not is_coop_guest():
			enemies.hp_mult *= spawner.party_hp  # 예전엔 rate_mult(보스전 뒤라 줄어 있음)를 곱해 2층부터 적이 약했음
	player.velocity = Vector2.ZERO
	player.heal(player.max_hp() * config.floor_heal)
	spawner.reset((n - 1) * config.floor_wave_head_start)
	if is_coop_guest():
		spawner.enabled = false
	spawner.floor_num = n
	RunStats.begin_floor(parries, kills)
	if not config.floor_ambient.is_empty():
		_ambient.color = Perf.ambient(config.floor_ambient[mini(n - 1, config.floor_ambient.size() - 1)])
	ambience.set_floor(n)
	hud.set_floor(n)


func _win() -> void:
	if player.dead and coop == null:
		return
	if coop != null and not is_coop_guest():
		Net.inst.send(0, "win", [])
	won = true
	spawner.enabled = false
	get_tree().paused = true
	var r := _finish(true)
	await story.ending()
	game_over.open(r)


## 판 끝: 기록 저장 후 결과 화면용 사전 (new_record 포함)
func _finish(victory: bool) -> Dictionary:
	# 무한 모드에서 쓰러지면 이미 정복한 판이므로 정복으로 기록 (판 수는 한 번만)
	Codex.flush(codex_pending)
	var r := _result(victory or endless)
	r["endless"] = endless
	r["new_record"] = GameState.submit(player.hero.id, r, not endless and not revived_paid, 0 if endless else 1)
	r["diff_opened"] = Difficulty.record(player.hero.id, r) and not endless
	# 잿불: 이 판 전체 보상에서 이미 받은 만큼 뺀다 (정복 때 한 번 받음)
	var total := int(Meta.reward(r) * rings.ember_mult() * Difficulty.info()["ember"]) + combo_embers + oath.embers
	var now := maxi(0, total - embers_gained)
	embers_gained = total
	Meta.add_embers(now)
	r["embers"] = now
	r["embers_total"] = Meta.embers()
	if party != null:
		party.share_stats(0, StageStatsScreen.summary(self, false))
	return r


## 정복 화면에서 "계속 내려가기": 무한 모드로 다음 층
func continue_endless() -> void:
	if not won or is_coop_guest():
		return
	if coop != null:
		Net.inst.send(0, "continue", [])
	won = false
	endless = true
	game_over.close()
	get_tree().paused = false
	phase = Phase.CLEARED
	next_floor()


## 결과 화면에 넘길 기록
func _result(victory: bool) -> Dictionary:
	return {
		"victory": victory, "hero": player.hero.display_name, "hero_color": player.hero.color,
		"floor": floor_num, "time": elapsed, "kills": kills, "level": level,
		"parries": parries, "elites": elite_kills, "bosses": boss_kills, "coop": coop != null,
	}


func _codex(key: String, n: int = 1) -> void:
	codex_pending[key] = int(codex_pending.get(key, 0)) + n


func _exit_tree() -> void:
	Codex.flush(codex_pending)  # 일시정지 → 처음으로 등 판 도중 나가도 저장


func _on_enemy_killed(e: Enemy) -> void:
	if e.def.prop != "": return  # 지형지물은 Terrain이
	_codex("enemy_" + e.def.id)
	if e is Boss and (e as Boss).is_mini:
		_after_mini_death.call_deferred(e, e.global_position)
	elif e is Boss:
		_on_boss_killed(e as Boss)
	if Net.inst.active and Net.inst.is_host():  # 협동: 경험치는 모두에게 같은 양 (보석 없이 바로), 처치 보상은 잡은 사람
		party.share_kill(e.def.xp * e.xp_mult, e._remote_peer if e._remote_hit else Net.inst.my_id())
	elif Net.inst.active:
		pass  # 손님 화면 꼭두각시 죽음: 경험치는 방장이 보내는 "xp"로만
	else:
		kills += 1
		rings.on_kill()
		hud.set_kills(kills)
		skills.add_rage(config.rage_per_kill)
		gems.drop(e.global_position - Vector2(0, 4), e.def.xp * e.xp_mult)
	if e.elite:
		elite_kills += 1
		interactions.spawn_chest.call_deferred(e.global_position)
		player.heal(config.elite_heal)
		Fx.text(fx_layer, e.body_center() - Vector2(0, 12), "엘리트 처치!", UiKit.GOLD)
		Fx.ring(fx_layer, e.body_center(), 30.0, Color(2.0, 1.6, 0.6), 0.4)
		camera.shake(3.0)


func _on_evolved(w: Weapon) -> void:
	_codex("evo_" + w.def.id)
	screen_fx.cutin("진화 — %s" % w.display_name(), Color("ff9a4d"), 0.8)
	screen_fx.flash(Color(1.0, 0.7, 0.3, 0.5), 0.3)
	Fx.ring(fx_layer, player.body_center(), 40.0, Color(2.2, 1.4, 0.5), 0.4)
	Sfx.play("evolve")


func _on_player_hurt(amount: float) -> void:
	rings.on_hurt()
	camera.shake(config.hurt_shake)
	screen_fx.vignette(Color(1, 0.1, 0.1, 0.35), 0.05, 0.3)
	skills.add_rage(amount * config.rage_per_damage)


## 패링 성공: 공격자 기절, 화면 정지 → 슬로우, 번쩍임, 분노, 연계 창
func _on_parried(attacker: Node) -> void:
	parries += 1
	if attacker is Enemy:
		var e := attacker as Enemy
		e.stun(config.parry_stun)
		e.knock += (e.global_position - player.global_position).normalized() * 120.0 / e.def.mass
	elif attacker is CoopSync.ProjRef:
		# 협동 손님: 방장 화면의 투사체를 패링 → 가장 가까운 적 쪽으로 되돌려 달라고
		var tgt := enemies.nearest(player.body_center(), 260.0)
		var rdir := (tgt.body_center() - player.body_center()) if tgt != null else -player.facing
		Net.inst.send(Net.inst.host_id, "reflect", [(attacker as CoopSync.ProjRef).id, rdir])
	elif attacker is EnemyProjectile:
		# 투사체 반사: 가장 가까운 적에게 (없으면 온 방향으로)
		var b := attacker as EnemyProjectile
		var target := enemies.nearest(b.global_position, 260.0)
		if b.kind == "rock" and is_instance_valid(b.source) and not b.source.dead:
			target = b.source  # 바위는 던진 석상에게 되돌아간다
		var dir := (target.body_center() - b.global_position) if target != null else -b.velocity
		b.reflect(dir, b.damage * config.reflect_damage_mult * stats.damage_mult)
	ParryFeedback.play(self, attacker)
	skills.on_parried()
	rings.on_parried(attacker)


func _on_dodged() -> void:
	Fx.text(fx_layer, player.body_center() - Vector2(0, 18), "회피!", Color("9fd8ff"))


func _on_roll_ended(passed: int) -> void:
	if passed <= 0:
		return
	roll_stack += 1
	if roll_stack >= config.roll_stack_needed:
		roll_stack = 0
		var ws := loadout.weapons.values()
		if not ws.is_empty():
			var w: Weapon = ws.pick_random()
			w._timer = 0.0
			Fx.text(fx_layer, player.body_center() - Vector2(0, 18), "재발동!", UiKit.GOLD)
	hud.set_roll_stack(roll_stack, config.roll_stack_needed)


func add_xp(amount: float) -> void:
	if LevelCap.reached(level):
		LevelCap.overflow_xp(self, amount)
		return
	xp += amount
	while xp >= config.xp_to_next(level) and not LevelCap.reached(level):
		xp -= config.xp_to_next(level)
		level += 1
		_pending_levels += 1
		if LevelCap.reached(level):
			xp = 0.0
			LevelCap.filling = loadout.has_weapon_upgrade()
			LevelCap.announce(self)
	hud.set_xp(xp, config.xp_to_next(level), level)
	if _pending_levels > 0 and not level_up.visible:
		_open_level_up()


func _open_level_up() -> void:
	Sfx.play("levelup")
	get_tree().paused = true
	if coop != null:
		Net.inst.send(0, "choosing", [true])
		coop.show_hold(false)
	level_up.rerolls = rerolls
	if _ring_pending > 0:
		level_up.rerolls = 0
		level_up.open(rings.roll_choices(3), level, "반지 선택")
	elif _pending_levels > 0:
		level_up.open(_roll_cards(), level - _pending_levels + 1)
	else:
		level_up.open(_roll_cards(), level, _bonus_title)


## 카드 세 장 (만렙 뒤 카드는 무기만 — 다시 뽑기도 같은 규칙)
func _roll_cards() -> Array[Dictionary]:
	return loadout.roll_choices(3, LevelCap.reached(level) and _pending_levels == 0)


func _on_reroll() -> void:
	if rerolls <= 0:
		return
	rerolls -= 1
	level_up.rerolls = rerolls
	level_up.reopen(_roll_cards())


## 레벨과 상관없이 카드 한 장 (보물 상자)
func grant_bonus_card(title_text: String = "") -> void:
	if LevelCap.reached(level):
		if not loadout.has_weapon_upgrade():
			LevelCap.chest_reward(self)
			return
		title_text = LevelCap.WEAPON_TITLE
	if title_text != "":
		_bonus_title = title_text
	_bonus_cards += 1
	if not level_up.visible:
		_open_level_up()


func _on_choice(choice: Dictionary) -> void:
	if choice.kind == "oath":
		oath.apply(choice.id)
	if choice.kind == "oath" and _pending_levels + _bonus_cards + _ring_pending == 0:
		_resume_after_cards()
		return
	if choice.kind == "oath":
		_open_level_up.call_deferred()
		return
	if choice.kind == "ring":
		rings.add(choice.id)
		_ring_pending = maxi(0, _ring_pending - 1)
		if _ring_pending > 0 or _pending_levels > 0 or _bonus_cards > 0:
			_open_level_up.call_deferred()
		else:
			_resume_after_cards()
		return
	loadout.apply(choice)
	if _pending_levels > 0:
		_pending_levels -= 1
	else:
		_bonus_cards = maxi(0, _bonus_cards - 1)
		if _bonus_cards == 0:
			_bonus_title = "보물 상자!"
	# 카드를 고르는 동안 반지 상자를 열었으면 그 반지 고르기도 이어서 (전엔 빠뜨리고 재개했다)
	if _pending_levels > 0 or _bonus_cards > 0 or _ring_pending > 0:
		_open_level_up.call_deferred()
	else:
		_resume_after_cards()


func _on_player_died() -> void:
	if revives > 0:
		revives -= 1
		_revive.call_deferred()
		return
	if coop != null:
		# 협동: 바로 끝나지 않고 쓰러져 동료를 기다린다 (둘 다 쓰러지면 끝)
		downed = true
		Net.inst.send(0, "downed", [])
		screen_fx.cutin("쓰러졌다 — 동료가 일으켜 줄 때까지", Color("ff6b6b"), 1.0)
		party.start_spectate()
		party.check_all_down()
		return
	PaidRevive.spawn_was = spawner.enabled
	spawner.enabled = false
	await get_tree().create_timer(0.8).timeout
	get_tree().paused = true
	game_over.open(_finish(false))


## 불굴: 쓰러진 자리에서 체력 절반으로 일어나 주변 적을 밀쳐내고 기절시킨다
func _revive() -> void:
	time_fx.hitstop_then_slowmo(0.2, 1.0, 0.3)
	await get_tree().create_timer(0.6, true, false, true).timeout
	player.revive(0.5)
	for e in enemies.in_radius(player.body_center(), 80.0):
		if e is Boss:
			continue
		e.stun(2.0)
		e.knock += (e.global_position - player.global_position).normalized() * 200.0 / e.def.mass
	for c in fx_layer.get_children():
		if c is EnemyProjectile and not c.friendly:
			c.queue_free()
	screen_fx.flash(Color(1, 0.85, 0.5, 0.7), 0.4)
	screen_fx.cutin("맹세는 꺾이지 않는다", UiKit.GOLD, 0.9)
	Fx.ring(fx_layer, player.body_center(), 80.0, Color(2.0, 1.6, 0.6), 0.5)
	camera.shake(4.0)
	Sfx.play("wall")


## 성직자 기술이 부름 (동료 여럿 → CoopParty)
func heal_partner(amount: float, radius: float = -1.0, quiet: bool = false) -> bool:
	return party != null and party.heal(amount, radius, quiet)


func shield_partner(seconds: float, mult: float, radius: float) -> void:
	if party != null:
		party.shield(seconds, mult, radius)


func miracle_partner(frac: float) -> void:
	if party != null:
		party.miracle(frac)


func coop_revived(frac: float = 0.4) -> void:
	if not downed:
		return
	downed = false
	player.revive(frac)
	party.stop_spectate()
	Net.inst.send(0, "revived", [])
	screen_fx.cutin("다시 일어났다!", Color("8fe3ff"), 0.7)
	Sfx.play("levelup")


func coop_game_over() -> void:
	if game_over.visible:
		return
	spawner.enabled = false
	await get_tree().create_timer(0.8, true, false, true).timeout
	get_tree().paused = true
	game_over.open(_finish(false))


## 손님: 방장이 층을 옮겼다
func coop_goto_floor(n: int) -> void:
	player.input_enabled = false
	var done := StageStatsScreen.summary(self, true)
	# 판 도중 들어와 층을 건너뛰면 층 결과 없이 (기다리는 동안 따라잡기로 레벨이 올라도 결과 화면이 떠 모두를 멈추지 않게 미리 정함)
	var jumped := n > floor_num + 1
	var show: bool = not jumped and n > 1 and (not done["src"].is_empty() or int(done["kills"]) > 0 or level > 1)
	await screen_fx.fade_out(0.4)
	_build_floor(n)
	Meta.settle(self, not jumped)
	await screen_fx.fade_in(0.4)
	await _floor_stats(done, show)
	player.input_enabled = true
	screen_fx.cutin("%d층 · %s" % [floor_num, FloorLayout.NAMES[dungeon.layout]], UiKit.GOLD, 0.8)
	interactions.announce_merchant()
	if not jumped:  # 다시 들어온 사람에게 서약 카드를 띄우면 고를 때까지 모두 멈춰 있었음
		oath.offer(floor_num)


## 손님: 방장이 정복 뒤 "더 깊이"를 눌렀다
func coop_continue() -> void:
	won = false
	endless = true
	game_over.close()
	get_tree().paused = false


## 협동: 내가 잡은 처치 하나 (경험치·처치 수·분노·흡혈 반지) — 동료 처치는 동료 몫
func coop_xp(amount: float) -> void:
	kills += 1
	hud.set_kills(kills)
	skills.add_rage(config.rage_per_kill)
	rings.on_kill()
	add_xp(amount * stats.xp_mult)


## 카드 고르기 멈춤: 나든 상대든 고르는 중이면 멈춘다
func coop_update_hold() -> void:
	if coop == null:
		return
	var mine := level_up.visible or stage_stats.visible or items.busy()
	party._was_choosing = party.any_choosing()
	get_tree().paused = mine or party._was_choosing
	coop.show_hold(party.any_choosing() and not mine)


## 카드를 다 골랐을 때 (혼자면 바로 재개, 협동이면 상대도 끝났을 때)
func _resume_after_cards() -> void:
	if coop != null:
		Net.inst.send(0, "choosing", [false])
		coop_update_hold()
	else:
		get_tree().paused = false


func _restart() -> void:
	if Net.inst.active:  # 협동 판은 다시 하려면 대기실부터
		Net.inst.leave()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://src/game/title.tscn")
		return
	get_tree().paused = false
	get_tree().reload_current_scene()
