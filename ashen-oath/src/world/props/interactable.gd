class_name Interactable
extends Node2D
## 상호작용 물건 공통 (F / 터치 F 버튼). 원점 = 발 위치, actors(y 정렬) 아래에 둔다.
## Interactions가 가장 가까운 것을 골라 안내 글자를 띄우고 interact()를 부른다.

const USE_RANGE := 20.0

## 안내 글자 ("상자 열기")
var prompt := ""
var main: Main
## 협동: 방장·손님이 같은 번호를 붙인다 (시드가 같아 처음 배치 순서가 같고, 나중 것은 방장이 번호를 알려 줌)
var net_id := 0
## 0.20.13 협동 다시 들어온 사람: 방장 화면에서 이미 쓴 것 (안내 글자·F를 막는다)
var spent := false


func setup(m: Main) -> void:
	main = m


## 지금 쓸 수 있나 (다 썼거나 재사용 대기면 false)
func can_use() -> bool:
	return true


func interact() -> void:
	interact_by(true)


## 쓴다. me = 이 화면의 내가 썼나 (협동이면 상대가 쓴 것도 화면에 보여 주되 보상은 쓴 사람만)
func interact_by(_me: bool) -> void:
	pass


## 0.20.13 방장이 "이미 썼다"고 알려 옴 (다시 들어온 손님 화면). 상자처럼 사라질 것은 덮어써서 지운다
func mark_spent() -> void:
	spent = true
