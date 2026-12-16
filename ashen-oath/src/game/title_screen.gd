class_name TitleScreen
extends Control
## 타이틀: 게임 이름 + 직업 선택 + 조작법.
## 키보드: ←/→(A/D, 1/2)로 직업 고르고 Space/Enter로 시작. 마우스·터치: 직업 카드를 누르면 바로 시작.

const MAIN_SCENE := "res://src/game/main.tscn"
const HERO_ORDER := ["knight", "elementalist", "shadow", "cleric", "ranger", "alchemist"]
## 0.19: 직업 6개가 한 줄에 들어가게 좁게 (설명은 카드 아래에 고른 직업 것만)
const CARD_SIZE := Vector2(76, 122)
const CARD_GAP := 2.0

## [키, 설명]
const CONTROLS := [
	["WASD", "이동 (무기는 자동 공격)"],
	["Space", "회피 (잠깐 무적)"],
	["Shift", "공격 직전에 누르면 패링 / 누르고 있으면 막기"],
	["Q E R", "직업 스킬 / 궁극기 (분노 게이지)"],
	["F", "상자·상인·제단 / 아이템 사용 (길게: 바꾸기)"],
]
const TOUCH_CONTROLS := [
	["왼쪽", "화면 왼쪽을 끌어 이동 (무기는 자동 공격)"],
	["회피", "잠깐 무적"],
	["패링", "공격 직전에 누르기 / 누르고 있으면 막기"],
	["Q E R", "직업 스킬 / 궁극기 (분노 게이지)"],
	["F", "상자·상인 / 아이템 사용 (길게: 바꾸기)"],
]

var selected := 0
var _cards: Array[Button] = []
var _t := 0.0
var _hint: Label
var _desc: Label
var _started := false
var _axis_latched := false
var _forge: ForgeScreen
var _forge_btn: Button
var _codex: CodexScreen
var _codex_btn: Button
var _lobby: LobbyScreen
var _credits: CreditsScreen
## 0.21 이야기 (인트로) 화면
var _story: StoryScreen
var _coop_btn: Button
var picker: DifficultyPicker
## 0.20.13 판 이어하기 단추 (저장이 없으면 null)
var resume_btn: Button


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("0d0b10"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var touch := UiKit.is_touch()
	selected = maxi(0, HERO_ORDER.find(GameState.hero_id))
	# 0.21 배경: 잿불이 새는 던전 문과 내리는 재 (글이 잘 보이게 어둡게)
	var bg := StoryArt.new()
	bg.name = "TitleArt"
	bg.scene = "title"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.5, 0.48, 0.52)
	add_child(bg)

	var title := UiKit.label("잿빛 던전의 맹세", 24, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	UiKit.wide(title, 10.0, 30.0)

	# 난이도 (왼쪽 위, ↑↓)
	picker = DifficultyPicker.new()
	add_child(picker)
	UiKit.place(picker, Vector2.ZERO, Vector2(6, 6), Vector2(150, 30))
	picker.changed.connect(func(lv: int):
		var d := Difficulty.info(lv)
		_desc.text = "%s — %s" % [d["name"], d["desc"]]
		if lv == Difficulty.opened() and lv < Difficulty.count() - 1:
			_desc.text += " · 정복하면 %s" % Difficulty.label(lv + 1)
		_desc.add_theme_color_override("font_color", d["color"]))

	for i in HERO_ORDER.size():
		var card := _make_card(Registry.hero(HERO_ORDER[i]))
		add_child(card)
		var total := HERO_ORDER.size() * CARD_SIZE.x + (HERO_ORDER.size() - 1) * CARD_GAP
		var x := -total / 2.0 + i * (CARD_SIZE.x + CARD_GAP)
		UiKit.place(card, Vector2(0.5, 0), Vector2(x, 40), CARD_SIZE)
		card.pressed.connect(_start.bind(i))
		card.mouse_entered.connect(_select.bind(i))
		_cards.append(card)

	_desc = UiKit.label("", 10, UiKit.TEXT)
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_desc)
	UiKit.wide(_desc, 165.0, 12.0)
	var skin_hint := UiKit.label(("얼굴을 누르면" if UiKit.is_touch() else "T 또는 얼굴을 누르면") + " 모습이 바뀐다 (기사·원소술사·레인저·연금술사)", 8, UiKit.DIM)
	skin_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(skin_hint)
	UiKit.wide(skin_hint, 154.0, 9.0)

	var rows: Array = TOUCH_CONTROLS if touch else CONTROLS
	for i in rows.size():
		var row: Array = rows[i]
		var k := UiKit.label(row[0], 10, UiKit.GOLD)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(k)
		UiKit.place(k, Vector2(0.5, 0), Vector2(-150, 181 + i * 12), Vector2(50, 12))
		var d := UiKit.label(row[1], 10)
		add_child(d)
		UiKit.place(d, Vector2(0.5, 0), Vector2(-92, 181 + i * 12))

	_hint = UiKit.label("직업 카드를 눌러 시작" if touch else "← → 직업 선택 · Space 시작", 12, UiKit.TEXT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	UiKit.wide(_hint, 250.0, 14.0)
	_forge_btn = Button.new()
	_forge_btn.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(_forge_btn, 10)
	_forge_btn.add_theme_stylebox_override("normal", UiKit.panel_style(Color("ff9a4d")))
	_forge_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	_forge_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	_forge_btn.add_theme_color_override("font_color", Color("ffb36b"))
	_forge_btn.pressed.connect(open_forge)
	add_child(_forge_btn)
	UiKit.place(_forge_btn, Vector2(1, 1), Vector2(-122, -26), Vector2(116, 20))
	_forge_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # 잿불 자릿수가 늘면 왼쪽으로 늘어남
	_update_forge_btn()

	# 소리·크레딧: 글자 대신 작은 아이콘 (0.20.16)
	var snd := UiIcons.icon_button(UiIcons.SOUND_ON, "")
	snd.name = "SoundButton"
	var upd := func():
		snd.icon = UiIcons.texture(UiIcons.SOUND_ON) if Settings.sound else UiIcons.texture(UiIcons.SOUND_OFF, UiKit.DIM)
		snd.tooltip_text = "소리 켬" if Settings.sound else "소리 끔"
	upd.call()
	snd.pressed.connect(func():
		Settings.toggle("sound")
		upd.call())
	add_child(snd)
	UiKit.place(snd, Vector2(1, 0), Vector2(-22, 6), Vector2(16, 16))
	var cr := UiIcons.icon_button(UiIcons.INFO, "Credits & licenses" + ("" if UiKit.is_touch() else " (I)"))
	cr.name = "CreditsButton"
	cr.pressed.connect(open_credits)
	add_child(cr)
	UiKit.place(cr, Vector2(1, 0), Vector2(-42, 6), Vector2(16, 16))
	var story_btn := Button.new()
	story_btn.name = "StoryButton"
	story_btn.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(story_btn, 8)
	story_btn.add_theme_stylebox_override("normal", UiKit.panel_style(Color("ff9a4d")))
	story_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	story_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	story_btn.add_theme_color_override("font_color", Color("ffb36b"))
	story_btn.text = "이야기" if UiKit.is_touch() else "이야기 (Y)"
	story_btn.pressed.connect(open_story)
	add_child(story_btn)
	UiKit.place(story_btn, Vector2(1, 0), Vector2(-104, 6), Vector2(58, 16))
	var low := Perf.toggle_button()
	low.name = "LowSpecButton"
	add_child(low)
	UiKit.place(low, Vector2(1, 1), Vector2(-122, -50), Vector2(116, 20))

	_codex_btn = Button.new()
	_codex_btn.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(_codex_btn, 10)
	_codex_btn.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.GOLD))
	_codex_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	_codex_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	var pr := Codex.progress()
	_codex_btn.text = ("도감 %d/%d" if UiKit.is_touch() else "도감 (B) %d/%d") % [pr.x, pr.y]
	_codex_btn.pressed.connect(open_codex)
	add_child(_codex_btn)
	UiKit.place(_codex_btn, Vector2(0, 1), Vector2(6, -26), Vector2(84, 20))

	_coop_btn = Button.new()
	_coop_btn.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(_coop_btn, 10)
	_coop_btn.add_theme_stylebox_override("normal", UiKit.panel_style(Color("8fe3ff")))
	_coop_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	_coop_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	_coop_btn.add_theme_color_override("font_color", Color("8fe3ff"))
	_coop_btn.text = "함께하기" if UiKit.is_touch() else "함께하기 (M)"
	_coop_btn.pressed.connect(open_lobby)
	add_child(_coop_btn)
	UiKit.place(_coop_btn, Vector2(0, 1), Vector2(96, -26), Vector2(70, 20))
	var rl := RunSave.label()
	if rl != "":
		resume_btn = Button.new()
		resume_btn.name = "ResumeButton"
		resume_btn.focus_mode = Control.FOCUS_NONE
		UiKit.apply_font(resume_btn, 10)
		resume_btn.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.GOLD))
		resume_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
		resume_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
		resume_btn.add_theme_color_override("font_color", UiKit.GOLD)
		resume_btn.text = rl + ("" if UiKit.is_touch() else " (C)")
		resume_btn.pressed.connect(resume)
		add_child(resume_btn)
		UiKit.place(resume_btn, Vector2(0.5, 1), Vector2(-64, -26), Vector2(150, 20))
	_select(selected)
	# 처음 실행하면 인트로부터 (화면 없는 테스트에선 안 띄움)
	if not Story.seen("intro") and StoryDirector.cinematic():
		open_story.call_deferred()


## 0.21 인트로 (처음 한 번 저절로, 그 뒤엔 "이야기" 단추)
func open_story() -> void:
	if _story != null or _lobby != null or _codex != null or _forge != null or _credits != null or _started:
		return
	_story = StoryScreen.play(self, Story.INTRO)
	Story.mark("intro")
	_story.finished.connect(func(): _story = null)


func _update_forge_btn() -> void:
	var key := "" if UiKit.is_touch() else " (U)"
	_forge_btn.text = "맹세의 화로%s · 잿불 %d" % [key, Meta.embers()]


## 함께하기: 고른 직업으로 대기실 (잠긴 직업이면 열 수 없음)
func open_lobby() -> void:
	if _lobby != null or _codex != null or _forge != null or _started:
		return
	var id: String = HERO_ORDER[selected]
	if not Meta.hero_unlocked(id):
		_hint.text = "잠긴 직업으로는 함께할 수 없다"
		return
	GameState.hero_id = id
	_lobby = LobbyScreen.new()
	add_child(_lobby)
	_lobby.closed.connect(func(): _lobby = null)


func open_credits() -> void:
	if _credits != null or _lobby != null or _codex != null or _forge != null or _started:
		return
	_credits = CreditsScreen.new()
	add_child(_credits)
	_credits.closed.connect(func(): _credits = null)


func open_codex() -> void:
	if _codex != null or _forge != null or _started:
		return
	_codex = CodexScreen.new()
	add_child(_codex)
	_codex.closed.connect(func(): _codex = null)


func open_forge() -> void:
	if _forge != null or _codex != null or _started:
		return
	_forge = ForgeScreen.new()
	add_child(_forge)
	_forge.closed.connect(func():
		_forge = null
		_update_forge_btn())


func _make_card(h: HeroDef) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 5
	v.offset_right = -5
	v.offset_top = 3

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	var pic := TextureRect.new()
	pic.name = "Pic"
	pic.texture = SpriteAtlas.texture(h.skinned(GameState.alt_skin(h.id)).sprite + "_idle_anim_f0")
	pic.custom_minimum_size = Vector2(18, 28)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if h.alt_sprite != "":
		# 다른 모습이 있으면 초상화를 눌러 바꾼다 (카드의 나머지를 누르면 시작)
		pic.mouse_filter = Control.MOUSE_FILTER_STOP
		pic.tooltip_text = "눌러서 모습 바꾸기"
		pic.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				toggle_skin(h.id)
				pic.accept_event())
	top.add_child(pic)
	var st := UiKit.label("체력 %d\n패링 %.2f" % [h.max_hp, h.parry_window], 8, UiKit.DIM)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(st)
	var nm := UiKit.label(h.display_name, 9, h.color)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(CARD_SIZE.x - 12, 0)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nm)
	var names: PackedStringArray = []
	var keys := ["Q", "E", "R"]
	for i in h.skill_defs.size():
		names.append("%s%s" % [keys[i], (h.skill_defs[i] as SkillDef).short_name])
	var sk := UiKit.label(" ".join(names), 8, UiKit.GOLD)
	sk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sk.custom_minimum_size = Vector2(CARD_SIZE.x - 12, 0)
	sk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sk)
	# 상성: 계열 · 강한 종족↑ 약한 종족↓
	var af := UiKit.label(Affinity.hero_line(h.id), 8, Color("ffb27a"))
	af.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	af.custom_minimum_size = Vector2(CARD_SIZE.x - 12, 0)
	af.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(af)
	var rec := UiKit.label(_record_line(h.id), 8, Color("8fe3ff"))
	rec.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rec.custom_minimum_size = Vector2(CARD_SIZE.x - 12, 0)
	rec.name = "Record"
	rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(rec)
	return b


func _record_line(id: String) -> String:
	if not Meta.hero_unlocked(id):
		return "잠김 · 잿불 %d" % Meta.HERO_UNLOCKS[id]
	return GameState.record_text(id)


func _select(i: int) -> void:
	selected = clampi(i, 0, HERO_ORDER.size() - 1)
	if _desc != null:
		var hd := Registry.hero(HERO_ORDER[selected])
		_desc.text = hd.display_name + " — " + hd.description
		_desc.add_theme_color_override("font_color", hd.color)
	for k in _cards.size():
		var h := Registry.hero(HERO_ORDER[k])
		var on := k == selected
		var style := UiKit.panel_style(h.color if on else UiKit.BORDER)
		if on:
			style.bg_color = Color(0.16, 0.13, 0.2, 0.95)
		for s in ["normal", "hover", "pressed", "focus"]:
			_cards[k].add_theme_stylebox_override(s, style)
		var locked := not Meta.hero_unlocked(HERO_ORDER[k])
		_cards[k].modulate = (Color.WHITE if on else Color(0.7, 0.7, 0.75)) * (Color(0.6, 0.6, 0.65) if locked else Color.WHITE)
		var rec := _cards[k].find_child("Record", true, false) as Label
		if rec != null:
			rec.text = _record_line(HERO_ORDER[k])


## 직업 모습 바꾸기 (0x72 여성·다른 종족 그림). 기록 파일에 남아 다음에도 그 모습
func toggle_skin(id: String) -> void:
	var h := Registry.hero(id)
	if h.alt_sprite == "":
		return
	GameState.set_alt_skin(id, not GameState.alt_skin(id))
	var i := HERO_ORDER.find(id)
	if i >= 0 and i < _cards.size():
		var pic := _cards[i].find_child("Pic", true, false) as TextureRect
		if pic != null:
			pic.texture = SpriteAtlas.texture(h.skinned(GameState.alt_skin(id)).sprite + "_idle_anim_f0")
	Sfx.play("ping")


## 0.20.13 저장해 둔 판 이어하기
func resume() -> void:
	if _started:
		return
	var d := RunSave.load_data()
	if d.is_empty():
		return
	_started = true
	GameState.hero_id = str(d["hero"])
	Difficulty.select(int(d.get("difficulty", Difficulty.selected())))
	RunSave.pending = d
	get_tree().change_scene_to_file(MAIN_SCENE)


func _start(i: int) -> void:
	if _started:
		return
	var id: String = HERO_ORDER[clampi(i, 0, HERO_ORDER.size() - 1)]
	if not Meta.hero_unlocked(id):
		_select(i)
		if Meta.unlock_hero(id):
			Sfx.play("levelup")
			_hint.text = "%s 해금!" % Registry.hero(id).display_name
			_update_forge_btn()
			_select(i)
		else:
			_hint.text = "잿불이 모자라다 (%d / %d)" % [Meta.embers(), Meta.HERO_UNLOCKS[id]]
		return
	_started = true
	_select(i)
	GameState.hero_id = HERO_ORDER[selected]
	get_tree().change_scene_to_file(MAIN_SCENE)


func _process(delta: float) -> void:
	_t += delta
	_hint.modulate.a = 0.55 + 0.45 * sin(_t * 4.0)


func _input(event: InputEvent) -> void:
	if _started or _forge != null or _codex != null or _lobby != null or _credits != null or _story != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		match k:
			KEY_LEFT, KEY_A:
				_select(selected - 1)
			KEY_RIGHT, KEY_D:
				_select(selected + 1)
			KEY_1, KEY_2, KEY_3:
				_select(k - KEY_1)
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				_start(selected)
			KEY_UP, KEY_W:
				picker.step(1)
			KEY_DOWN, KEY_S:
				picker.step(-1)
			KEY_T:
				toggle_skin(HERO_ORDER[selected])
			KEY_U:
				open_forge()
			KEY_B:
				open_codex()
			KEY_M:
				open_lobby()
			KEY_I:
				open_credits()
			KEY_Y:
				open_story()
			KEY_C:
				if resume_btn != null:
					resume()
	elif event is InputEventJoypadButton and event.pressed:
		_start(selected)
	elif event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis == JOY_AXIS_LEFT_X:
		var v := (event as InputEventJoypadMotion).axis_value
		if absf(v) > 0.6 and not _axis_latched:
			_axis_latched = true  # 한 번 기울일 때 한 칸만
			_select(selected + (-1 if v < 0 else 1))
		elif absf(v) < 0.3:
			_axis_latched = false
