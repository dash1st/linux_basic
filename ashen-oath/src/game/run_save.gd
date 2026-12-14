class_name RunSave
extends Node
## 판 이어하기 (0.20.13, 사용자 제보 "혼자 하다 전화를 받고 돌아오니 끊겨 있었다"):
## 휴대폰 브라우저는 뒤로 간 탭을 지우고 다시 불러오곤 해서 하던 판이 사라졌다.
## 혼자 하기에서 EVERY초마다·층을 넘길 때·앱이 뒤로 갈 때 판을 user://에 적어 두고,
## 타이틀에 "이어하기" 단추를 띄운다. 이어하면 그 층을 처음부터, 레벨·고른 카드·반지·아이템·체력은 그대로.
## (서약·요정·대장장이 같은 그 층 안의 축복은 빠진다.) 쓰러지거나 정복하면 지운다.

const EVERY := 15.0
static var path := "user://run_save.cfg"
## 화면 없이 도는 테스트는 끈다 (진짜 저장을 건드리지 않게, 테스트는 켜고 path를 바꾼다)
static var enabled := DisplayServer.get_name() != "headless"
## 타이틀에서 "이어하기"를 누르면 여기에 담아 Main이 시작할 때 적용
static var pending: Dictionary = {}

var main: Main
var _t := 0.0
var _cleared := false


static func attach(m: Main) -> RunSave:
	var s := RunSave.new()
	s.name = "RunSave"
	s.main = m
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(s)
	return s


static func has_save() -> bool:
	return not load_data().is_empty()


static func load_data() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {}
	var d: Variant = cfg.get_value("run", "data", {})
	if not (d is Dictionary) or not Registry.HEROES.has(str(d.get("hero", ""))):
		return {}
	return d


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path) if path.begins_with("user://") else path)


## 타이틀 단추 글자 ("" = 저장 없음)
static func label() -> String:
	var d := load_data()
	if d.is_empty():
		return ""
	return "이어하기 %s %d층 Lv%d" % [Registry.hero(str(d["hero"])).display_name, int(d["floor"]), int(d["level"])]


## 지금 판을 적어 둘 수 있나 (혼자, 살아 있고, 끝나지 않음)
static func can_save(m: Main) -> bool:
	return enabled and m.coop == null and not Net.inst.active and m.player != null and not m.player.dead and not m.won


static func save(m: Main) -> bool:
	if not can_save(m):
		return false
	var slots := []
	for s: Dictionary in m.items.slots:
		slots.append(s.duplicate())
	var d := {
		"v": 1,
		"hero": m.player.hero.id,
		"difficulty": Difficulty.active,
		"floor": m.floor_num,
		"level": m.level,
		"xp": m.xp,
		"kills": m.kills,
		"elapsed": m.elapsed,
		"elite_kills": m.elite_kills,
		"boss_kills": m.boss_kills,
		"parries": m.parries,
		"endless": m.endless,
		"embers_gained": m.embers_gained,
		"picks": m.loadout.picks.duplicate(true),
		"rings": Array(m.rings.owned),
		"items": slots,
		"hp": m.player.hp / maxf(m.player.max_hp(), 1.0),
		"time": Time.get_unix_time_from_system(),
	}
	var cfg := ConfigFile.new()
	cfg.set_value("run", "data", d)
	return cfg.save(path) == OK


## Main이 다 만들어진 뒤 (call_deferred): 저장해 둔 판으로 되돌린다
static func restore(m: Main, d: Dictionary) -> void:
	var fl := int(d.get("floor", 1))
	if fl > 1:
		m._build_floor(fl)
	for c: Dictionary in d.get("picks", []):
		if c.kind == "weapon_new" and m.loadout.weapons.has(c.id):
			continue
		if c.kind in ["weapon_up", "weapon_branch", "evolve"] and not m.loadout.weapons.has(c.id):
			continue
		m.loadout.apply(c)
	for id in d.get("rings", []):
		m.rings.add(str(id))
	for s: Dictionary in d.get("items", []):
		for i in int(s.get("n", 0)):
			m.items.add(str(s.get("id", "")))
	m.level = int(d.get("level", 1))
	m.xp = float(d.get("xp", 0.0))
	m.kills = int(d.get("kills", 0))
	m.elapsed = float(d.get("elapsed", 0.0))
	m.elite_kills = int(d.get("elite_kills", 0))
	m.boss_kills = int(d.get("boss_kills", 0))
	m.parries = int(d.get("parries", 0))
	m.endless = bool(d.get("endless", false))
	m.embers_gained = int(d.get("embers_gained", 0))
	m.hud.set_xp(m.xp, m.config.xp_to_next(m.level), m.level)
	m.hud.set_kills(m.kills)
	m.player.hp = clampf(float(d.get("hp", 1.0)), 0.3, 1.0) * m.player.max_hp()
	m.player.hp_changed.emit(m.player.hp, m.player.max_hp())
	m.screen_fx.cutin("이어하기 — %d층 처음부터" % m.floor_num, UiKit.GOLD, 1.2)


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	if main.player.dead or main.won:
		if not _cleared and main.coop == null and enabled:
			_cleared = true
			RunSave.clear()
		return
	_cleared = false
	if get_tree().paused:
		return
	_t += delta
	if _t >= EVERY:
		_t = 0.0
		save(main)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if main != null and main.player != null:
			save(main)
