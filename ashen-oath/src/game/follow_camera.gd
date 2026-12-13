class_name FollowCamera
extends Camera2D
## 대상을 부드럽게 따라가고, 이동 방향으로 살짝 앞을 보여준다. 맵 밖은 보이지 않게 제한.

var target: Node2D
var config: GameConfig
var _lookahead := Vector2.ZERO


func setup(cfg: GameConfig, follow: Node2D, bounds: Rect2) -> void:
	config = cfg
	target = follow
	var pad := float(cfg.tile_size)  # 외벽 한 칸까지는 보여줌
	limit_left = int(bounds.position.x - pad)
	limit_top = int(bounds.position.y - pad * 2.0)  # 윗벽은 두 칸 높이
	limit_right = int(bounds.end.x + pad)
	limit_bottom = int(bounds.end.y + pad)
	global_position = follow.global_position
	make_current()


func _process(delta: float) -> void:
	if target == null:
		return
	var vel := Vector2.ZERO
	if target is CharacterBody2D:
		vel = (target as CharacterBody2D).velocity
	var want := vel.normalized() * config.camera_lookahead if vel.length() > 5.0 else Vector2.ZERO
	_lookahead = _lookahead.lerp(want, 1.0 - exp(-3.0 * delta))
	var goal := target.global_position + _lookahead
	global_position = global_position.lerp(goal, 1.0 - exp(-config.camera_smoothing * delta))
	if _shake > 0.0:
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = move_toward(_shake, 0.0, 20.0 * delta)
	else:
		offset = Vector2.ZERO


var _shake := 0.0


## 순간 확대했다가 돌아오기 (패링 등)
## amount까지 커졌다가(time의 35%) 돌아온다(65%). 실제 시간 기준이라 히트스톱·슬로우 중에도 같은 속도
func punch(amount: float = 1.06, time: float = 0.25) -> void:
	if _punch_tw != null and _punch_tw.is_valid():
		_punch_tw.kill()
	zoom = Vector2.ONE
	_punch_tw = create_tween().set_ignore_time_scale()
	_punch_tw.tween_property(self, "zoom", Vector2.ONE * amount, time * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_punch_tw.tween_property(self, "zoom", Vector2.ONE, time * 0.65).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)


var _punch_tw: Tween


## 화면 흔들기 (px)
func shake(amount: float) -> void:
	if not Settings.shake:
		return
	_shake = maxf(_shake, amount)
