class_name NoiseEvent
extends RefCounted
## 모든 소리의 공통 형식: 위치 + 반경. 총소리, 발소리, 착지음이 모두 이 형식을 쓴다.

var position: Vector3
var radius: float
var source: Node
## 소리를 일으킨 쪽 (예: 캔을 친 적). 없으면 null. 듣는 쪽은 자기가 일으킨 소리를 무시할 수 있다.
var instigator: Node
## 소리가 난 곳의 맞은 물체 (예: 탄이 맞은 적 몸이나 그 부위 판정). 없으면 null. 맞은 적은 자기 몸에서 난 소리를 무시한다.
var struck: Node


func _init(p_position: Vector3, p_radius: float, p_source: Node = null, p_instigator: Node = null, p_struck: Node = null) -> void:
	position = p_position
	radius = p_radius
	source = p_source
	instigator = p_instigator
	struck = p_struck
