class_name PropStats
extends Resource
## 밀고 넘어뜨리고 들 수 있는 물리 물건의 능력치. 물건마다 .tres 파일 하나로 만든다 (data/props/).

## 이름의 번역 키 (data/translations/text.csv).
## 오브젝트 ID (PR 물건, 예: PR0001). 콘솔에서 클릭하면 보인다.
@export var code: String = ""
@export var display_name: String = ""
## 무게(kg). 씬의 RigidBody3D.mass에 넣는다.
@export var mass: float = 1.0
## 부딪힐 때 소음: min_impact_speed(m/s) 이상으로 부딪히면 반경 = impact_noise_max_radius x (속도 / impact_full_speed), 최대 impact_noise_max_radius.
@export var impact_noise_max_radius: float = 6.0
@export var impact_full_speed: float = 5.0
@export var min_impact_speed: float = 1.0
## 한 번 소음을 낸 뒤 다음 소음까지 최소 간격(초). 튕길 때 소음이 겹치지 않게 한다.
@export var noise_cooldown: float = 0.25
## 탄성(0 튀지 않음 ~ 1 같은 세기로 튐)과 마찰(0~1). 시작할 때 PhysicsMaterial로 만들어 넣는다.
@export var bounce: float = 0.3
@export var friction: float = 0.5
## 바닥이나 벽에 닿아 있는 동안만 주는 감속(이동, 회전, 1/초). 날아가는 동안은 감속하지 않는다. 구르다 자연스럽게 멈추게 한다.
@export var contact_linear_damp: float = 1.2
@export var contact_angular_damp: float = 1.2
## 닿은 채 이 속도(m/s)보다 느려지면 settle_damp(1/초)로 세게 감속해서, 아주 느리게 끝없이 구르지 않고 멈춰 잠들게 한다.
@export var settle_speed: float = 0.15
@export var settle_damp: float = 6.0
## 닿은 채 이동이 settle_speed, 회전이 settle_angular_speed(rad/s)보다 느린 상태가 settle_time초 이어지면 바로 잠재운다 (아주 느린 미끄러짐 방지).
@export var settle_angular_speed: float = 0.5
@export var settle_time: float = 0.3
## false면 가벼운 물건 충돌 층(LIGHT_PROPS_LAYER)에 둔다: 물건은 캐릭터에 부딪혀 밀려나지만, 캐릭터는 이 물건을 못 느껴 걸음이 막히지 않는다 (깡통 등).
@export var blocks_characters: bool = true
## 들었을 때 물건 중심이 카메라 정면에서 떨어진 거리(m).
@export var hold_distance: float = 1.0
