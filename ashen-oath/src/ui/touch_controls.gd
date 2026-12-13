class_name TouchControls
extends CanvasLayer
## 모바일 터치 조작: 화면 왼쪽 = 떠다니는 조이스틱(이동), 오른쪽 아래 = 회피·패링·Q·E·R 버튼, 위 = 일시정지.
## 입력 액션(move_*, dodge, parry, skill_*, ultimate, pause)을 그대로 눌러 주므로 게임 코드는 키보드와 똑같이 동작한다.
## 여러 손가락 동시 입력 지원 (손가락 번호별로 조이스틱/버튼을 기억).

const STICK_RADIUS := 26.0
const DEADZONE := 0.18
## [액션, 글자, 반지름, 오른쪽 아래 모서리 기준 중심 위치]
const BUTTONS := [
	["dodge", "회피", 21.0, Vector2(-30, -32)],
	["parry", "패링", 21.0, Vector2(-80, -24)],
	["skill_1", "Q", 15.0, Vector2(-26, -84)],
	["skill_2", "E", 15.0, Vector2(-64, -70)],
	["ultimate", "R", 15.0, Vector2(-104, -60)],
	["interact", "F", 15.0, Vector2(-30, -124)],
]

var player: Player
var skills: SkillSet
var interactions: Interactions
var buttons: Array[TouchButton] = []
var pause_button: TouchButton
## 소리 켜기·끄기 (일시정지 버튼 왼쪽)
var sound_button: TouchButton
## 조이스틱을 잡은 손가락 번호 (-1이면 없음)
var stick_index := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
## 손가락 번호 → 누르고 있는 버튼
var _held := {}
var _view: StickView


func setup(p: Player, sk: SkillSet, inter: Interactions = null) -> void:
	player = p
	skills = sk
	interactions = inter


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = StickView.new()
	_view.owner_controls = self
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for spec: Array in BUTTONS:
		var b := TouchButton.new(spec[0], spec[1], spec[2])
		var r: float = spec[2]
		add_child(b)
		UiKit.place(b, Vector2(1, 1), (spec[3] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0)
		buttons.append(b)
	pause_button = TouchButton.new("pause", "II", 10.0)
	add_child(pause_button)
	UiKit.place(pause_button, Vector2(0.5, 0), Vector2(-88, 2), Vector2(20, 20))  # 층 표시 왼쪽 (시계 오른쪽은 보스 타이머 자리)
	buttons.append(pause_button)
	sound_button = TouchButton.new("mute", "♪", 10.0)
	add_child(sound_button)
	UiKit.place(sound_button, Vector2(0.5, 0), Vector2(-112, 2), Vector2(20, 20))
	buttons.append(sound_button)


## 손가락 하나가 닿음/뗌 (pos = 게임 화면 좌표 480x270 기준)
func touch(index: int, pos: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		var b := _button_at(pos)
		if b != null:
			_held[index] = b
			b.pressed = true
			Input.action_press(b.action)
		elif stick_index == -1 and pos.x < _view.size.x * 0.5:
			stick_index = index
			stick_origin = pos
			stick_pos = pos
			_apply_stick()
	else:
		if _held.has(index):
			var b: TouchButton = _held[index]
			b.pressed = false
			Input.action_release(b.action)
			_held.erase(index)
		if index == stick_index:
			stick_index = -1
			stick_pos = stick_origin
			_apply_stick()


func drag(index: int, pos: Vector2) -> void:
	if index != stick_index:
		return
	stick_pos = pos
	# 손가락이 멀리 가면 조이스틱 중심이 따라온다
	var d := stick_pos - stick_origin
	if d.length() > STICK_RADIUS:
		stick_origin = stick_pos - d.normalized() * STICK_RADIUS
	_apply_stick()


func stick_vector() -> Vector2:
	if stick_index == -1:
		return Vector2.ZERO
	var v := (stick_pos - stick_origin) / STICK_RADIUS
	return v if v.length() >= DEADZONE else Vector2.ZERO


func release_all() -> void:
	for index in _held.keys():
		touch(index, Vector2.ZERO, false)
	if stick_index != -1:
		touch(stick_index, Vector2.ZERO, false)


func _apply_stick() -> void:
	var v := stick_vector().limit_length(1.0)
	_set_axis("move_right", v.x)
	_set_axis("move_left", -v.x)
	_set_axis("move_down", v.y)
	_set_axis("move_up", -v.y)


static func _set_axis(action: String, amount: float) -> void:
	if amount > 0.0:
		Input.action_press(action, amount)
	else:
		Input.action_release(action)


func _button_at(pos: Vector2) -> TouchButton:
	var best: TouchButton = null
	var best_d := INF
	for b in buttons:
		if not b.visible:
			continue
		var d := b.center().distance_to(pos)
		# 손가락은 굵으니 그림보다 넉넉하게
		if d <= b.radius + 8.0 and d < best_d:
			best = b
			best_d = d
	return best


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		touch(t.index, t.position, t.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var dr := event as InputEventScreenDrag
		drag(dr.index, dr.position)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var paused := get_tree().paused
	if paused and (not _held.is_empty() or stick_index != -1):
		release_all()  # 레벨업·일시정지 화면이 뜨면 손을 뗀 것으로
	visible = not paused and player != null and (not player.dead or Spectate.active)  # 관전 중엔 막대로 화면을 움직이고 회피로 동료 바꾸기
	if not visible or skills == null:
		return
	for b in buttons:
		match b.action:
			"dodge":
				b.ratio = 1.0 - player.roll_ready_ratio()
				b.active = player.is_rolling()
			"parry":
				b.active = player.parry_window > 0.0 or player.blocking
			"skill_1":
				b.ratio = skills.skills[0].cd_ratio()
				b.active = skills.skills[0].is_active()
			"skill_2":
				b.ratio = skills.skills[1].cd_ratio()
				b.active = skills.skills[1].is_active()
				if skills.skills[1].has_method("current_name"):
					b.set_text("E " + skills.skills[1].current_name())
			"interact":
				# 가까이에 쓸 수 있는 물건이 있을 때만 보인다
				# (0.19: 아이템이 있으면 늘 보임 — 짧게 누르면 사용, 길게 누르면 칸 바꾸기)
				var near := interactions != null and interactions.nearest != null
				var bag: ItemBag = interactions.main.items if interactions != null and interactions.main != null else null
				b.visible = near or (bag != null and not bag.is_empty())
				b.glow = near
			"ultimate":
				var ult := skills.skills[SkillSet.ULT]
				b.ratio = 0.0 if skills.rage_full() or ult.is_active() else 1.0 - skills.rage / skills.config.rage_max
				b.active = ult.is_active()
				b.glow = skills.rage_full()
	_view.queue_redraw()


## 조이스틱 그림 (누르고 있을 때만)
class StickView extends Control:
	var owner_controls: TouchControls

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tc := owner_controls
		if tc == null or tc.stick_index == -1:
			# 안내: 왼쪽 아래에 희미한 원
			draw_arc(Vector2(48, size.y - 52), STICK_RADIUS, 0, TAU, 24, Color(1, 1, 1, 0.12), 1.0)
			return
		draw_circle(tc.stick_origin, STICK_RADIUS, Color(0, 0, 0, 0.3))
		draw_arc(tc.stick_origin, STICK_RADIUS, 0, TAU, 28, Color(1, 1, 1, 0.35), 1.5)
		var knob := tc.stick_origin + (tc.stick_pos - tc.stick_origin).limit_length(STICK_RADIUS)
		draw_circle(knob, 10.0, Color(1, 1, 1, 0.45))
