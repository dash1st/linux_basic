extends Node
## 입력 액션을 코드로 등록한다 (project.godot을 손으로 편집하지 않기 위해).
## 키 배치는 design/actions.md §1을 따른다. 이미 있는 액션은 건드리지 않는다.

const KEYS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"dodge": [KEY_SPACE],
	"parry": [KEY_SHIFT],
	"skill_1": [KEY_Q],
	"skill_2": [KEY_E],
	"ultimate": [KEY_R],
	"interact": [KEY_F],
	"ping_1": [KEY_1],  # 협동 퀵 핑: 위험! / 여기로! / 궁극기 준비! (예전 item_1~3 자리 — 쓰는 곳이 없었다)
	"ping_2": [KEY_2],
	"ping_3": [KEY_3],
	"item_4": [KEY_4],
	"pause": [KEY_ESCAPE],
	"mute": [KEY_N],
}

const PAD_BUTTONS := {
	"dodge": JOY_BUTTON_A,
	"interact": JOY_BUTTON_B,
	"skill_1": JOY_BUTTON_X,
	"skill_2": JOY_BUTTON_Y,
	"parry": JOY_BUTTON_RIGHT_SHOULDER,
	"pause": JOY_BUTTON_START,
}

## [액션, 축, 방향]
const PAD_AXES := [
	["move_left", JOY_AXIS_LEFT_X, -1.0],
	["move_right", JOY_AXIS_LEFT_X, 1.0],
	["move_up", JOY_AXIS_LEFT_Y, -1.0],
	["move_down", JOY_AXIS_LEFT_Y, 1.0],
]


func _enter_tree() -> void:
	register()


static func register() -> void:
	var created := {}
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		created[action] = true
		InputMap.add_action(action, 0.2)
		for keycode: int in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
		if PAD_BUTTONS.has(action):
			var jb := InputEventJoypadButton.new()
			jb.button_index = PAD_BUTTONS[action]
			InputMap.action_add_event(action, jb)
	for entry: Array in PAD_AXES:
		if not created.has(entry[0]):
			continue
		var jm := InputEventJoypadMotion.new()
		jm.axis = entry[1]
		jm.axis_value = entry[2]
		InputMap.action_add_event(entry[0], jm)
