class_name Interactable
extends Node2D
## 상호작용 물건 공통 (F / 터치 F 버튼). 원점 = 발 위치, actors(y 정렬) 아래에 둔다.
## Interactions가 가장 가까운 것을 골라 안내 글자를 띄우고 interact()를 부른다.

const USE_RANGE := 20.0

## 안내 글자 ("상자 열기")
var prompt := ""
var main: Main


func setup(m: Main) -> void:
	main = m


## 지금 쓸 수 있나 (다 썼거나 재사용 대기면 false)
func can_use() -> bool:
	return true


func interact() -> void:
	pass
