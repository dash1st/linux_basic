class_name GuardZone
extends RefCounted
## 0.20.10 성벽 보호 구역 (방패기사 궁극기). 내 성벽·동료의 성벽 모두 각자 화면에 올려 둔다 (동료 것은 PartnerFx가).
##  - 적 투사체는 구역 안으로 못 들어온다 (닿으면 부서짐)
##  - 구역 안에 선 사람(나·동료)은 받는 피해 × INSIDE_MULT (거의 무적)
##  - 구역 안의 적은 바깥으로 밀려난다 (방장·혼자 화면의 EnemyManager가 매 프레임)

const INSIDE_MULT := 0.1

## [기준 노드(성벽을 친 사람), 반지름, 끝나는 시각(msec)]
static var zones: Array = []


static func add(owner: Node2D, radius: float, seconds: float) -> void:
	remove(owner)
	zones.append([owner, radius, Time.get_ticks_msec() + int(seconds * 1000.0)])


static func remove(owner: Node2D) -> void:
	zones = zones.filter(func(z): return z[0] != owner)


static func clear() -> void:
	zones.clear()


## 지금 살아 있는 구역들 (끝났거나 주인이 사라진 것은 정리)
static func live() -> Array:
	if zones.is_empty():
		return zones
	var now := Time.get_ticks_msec()
	zones = zones.filter(func(z): return is_instance_valid(z[0]) and z[2] > now)
	return zones


## p가 어느 성벽 안인가 (margin만큼 넓게)
static func covers(p: Vector2, margin: float = 0.0) -> bool:
	for z in live():
		if (z[0] as Node2D).global_position.distance_to(p) <= z[1] + margin:
			return true
	return false


## p를 품은 구역의 [중심, 반지름] (없으면 [])
static func zone_at(p: Vector2) -> Array:
	for z in live():
		var c: Vector2 = (z[0] as Node2D).global_position
		if c.distance_to(p) <= z[1]:
			return [c, z[1]]
	return []
