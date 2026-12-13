extends SceneTree
## 수치 점검용 시뮬레이션: 무적 플레이어가 카드를 무작위로 고르며 floor_time을 버틴 뒤, 보스를 잡는 데 걸리는 시간을 잰다.
## 플레이어는 천천히 원을 그리며 돌고(보석은 2초마다 모두 흡수 = 낙관적), 스킬은 쓰지 않는다 → 실제보다 조금 느린 쪽.
## 실행: godot --headless --fixed-fps 60 --path . -s res://tools/scripts/balance_sim.gd -- [knight|elementalist] [seed] [층 수]
## 다섯 번째 값 = 난이도 (0 견습 ~ 4 심연, 기본 1 맹세). 받은 피해를 "체력 몇 통"으로 센다 (무적이라 죽지는 않음)
## 층 수 > 1이면 보스를 잡은 뒤 다음 층으로 이어 가고, 공격 예고가 끝나기 직전에 자동으로 패링한다 (숙련자 흉내).

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records.cfg"  # 실제 기록을 건드리지 않게
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.hero_id = args[0] if args.size() > 0 else "knight"
	seed(int(args[1]) if args.size() > 1 else 1)
	GameState.records_path = "user://test_records_sim_%s.cfg" % "_".join(args)  # 여러 개를 동시에 돌려도 난이도가 섞이지 않게
	BossRoom.enabled = false  # 보스방으로 옮기면 도는 자리(c)가 어긋나서, 시뮬레이터는 그 자리에서 보스
	Difficulty.open_up_to(Difficulty.ABYSS)
	Difficulty.select(int(args[3]) if args.size() > 3 else Difficulty.OATH)
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await physics_frame
	var p := main.player
	var c := main.dungeon.center()
	var floors := int(args[2]) if args.size() > 2 else 1
	var auto_parry := floors > 1
	for f in range(1, floors + 1):
		if f > 1:
			main._build_floor(f)
			c = main.dungeon.center()
		var t := 0.0
		var max_alive := 0
		var boss_t := -1.0
		var lv_at_boss := 0
		var lost := 0.0
		# 게임 시간 기준 (패링 슬로우모션 중엔 게임 시간이 느리게 간다)
		while main.floor_t < main.config.floor_time + 300.0 and t < 3000.0:
			if main.level_up.visible:
				main.level_up._pick(randi() % 3)
			lost += p.max_hp() - p.hp
			p.hp = p.max_hp()
			var center := c
			if is_instance_valid(main.boss) and not main.boss.dead:
				center = main.boss.global_position  # 보스 둘레를 돈다
				if main.boss is Lich and (main.boss as Lich).shielded():
					center = (main.boss as Lich).alive_phylacteries()[0].global_position  # 성물함부터
			c = c.lerp(center, 0.02)
			p.global_position = c + Vector2.from_angle(t * 0.25) * 60.0
			if int(t * 60.0) % 120 == 0:
				main.gems.magnet_all()
			if auto_parry:
				_auto_parry(p)
			max_alive = maxi(max_alive, main.enemies.count())
			if main.boss != null and boss_t < 0.0:
				boss_t = main.floor_t
				lv_at_boss = main.level
			if main.phase == Main.Phase.CLEARED:
				break
			await physics_frame
			t += 1.0 / 60.0
		var w := PackedStringArray()
		for id in main.loadout.weapons:
			w.append("%s%d" % [id, main.loadout.weapons[id].level])
		print("[%d층] hero=%s  보스 등장 레벨=%d  처치=%d  최대 동시=%d  패링=%d" % [f, GameState.hero_id, lv_at_boss, main.kills, max_alive, main.parries])
		print("  무기: %s" % ", ".join(w))
		print("  난이도 %s: 받은 피해 %.0f = 체력 %.1f통 (최대 체력 %.0f)" % [Difficulty.label(), lost, lost / p.max_hp(), p.max_hp()])
		if main.phase == Main.Phase.CLEARED:
			print("  보스 처치 시간: %.1f초 (게임 시간)" % (main.floor_t - boss_t))
		else:
			print("  보스 못 잡음 (남은 체력 %.0f%%)" % (main.boss.hp_ratio() * 100.0 if is_instance_valid(main.boss) else -1.0))
			break
		Engine.time_scale = 1.0
	quit()


## 근접 공격 예고가 끝나기 직전, 또는 투사체가 몸에 닿기 직전에 패링
func _auto_parry(p: Player) -> void:
	if p.parry_window > 0.0 or p.parry_lock > 0.0:
		return
	for e in main.enemies.in_radius(p.body_center(), 40.0):
		if e.windup_t > 0.0 and e.windup_t < 0.08 and not e.def.ranged:
			p.try_parry()
			return
	for b in main.fx_layer.get_children():
		if b is EnemyProjectile and not b.friendly and b.global_position.distance_to(p.body_center()) < 10.0:
			p.try_parry()
			return
