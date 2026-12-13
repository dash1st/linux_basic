class_name TimeFx
extends Node
## 시간 연출: 화면 정지(히트스톱)와 슬로우모션. Engine.time_scale을 실제 시간 기준으로 조절한다.
## 일시정지 중에도 돌아가야 끝나는 시점을 놓치지 않는다.

const HITSTOP_SCALE := 0.05

var _hitstop_until := 0
var _slow_until := 0
var _slow_scale := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## 아주 짧게 멈춘 듯 (초, 실제 시간)
func hitstop(seconds: float) -> void:
	_hitstop_until = maxi(_hitstop_until, Time.get_ticks_msec() + int(seconds * 1000.0))
	_apply()


## 느리게 (초, 실제 시간)
func slowmo(seconds: float, scale: float) -> void:
	_slow_until = maxi(_slow_until, Time.get_ticks_msec() + int(seconds * 1000.0))
	_slow_scale = scale
	_apply()


## hitstop 뒤에 slowmo가 이어지게
func hitstop_then_slowmo(stop: float, slow: float, scale: float) -> void:
	hitstop(stop)
	_slow_until = maxi(_slow_until, Time.get_ticks_msec() + int((stop + slow) * 1000.0))
	_slow_scale = scale
	_apply()


func is_slowmo() -> bool:
	return Time.get_ticks_msec() < _slow_until


func _process(_delta: float) -> void:
	_apply()


func _apply() -> void:
	if Net.inst != null and Net.inst.active:
		Engine.time_scale = 1.0  # 협동: 시간 연출을 끈다 (두 화면의 시간이 어긋나지 않게)
		return
	var now := Time.get_ticks_msec()
	var s := 1.0
	if now < _slow_until:
		s = _slow_scale
	if now < _hitstop_until:
		s = HITSTOP_SCALE
	Engine.time_scale = s


func _exit_tree() -> void:
	Engine.time_scale = 1.0
