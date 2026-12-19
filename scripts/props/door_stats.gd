class_name DoorStats
extends Resource
## 물리 문(Door)의 능력치. 문 종류마다 .tres 파일 하나 (data/props/).

## 오브젝트 ID (DR 문, 예: DR0001). 콘솔에서 클릭하면 보인다.
@export var code: String = ""
## 문짝 무게(kg)와 두께(m).
@export var mass: float = 25.0
@export var thickness: float = 0.04
## 닫힌 자리(0도)에서 한쪽으로만 이만큼(도) 열린다. 보통 경첩 문은 문짝이 붙은 벽에 거의 닿을 때까지(170°), 도어클로저 팔이 있으면 120° 안팎.
@export var open_angle_degrees: float = 170.0
## 경첩 마찰: 문짝 회전 감속(1/초). 한번 밀면 서서히 멈춘다.
@export var hinge_damp: float = 0.5
@export var bounce: float = 0.05
@export var friction: float = 0.6
## 문짝과 문틀 색 (나무, 철 등).
@export var color: Color = Color(0.42, 0.3, 0.2)
@export var metallic: float = 0.0
## 레버 손잡이 색 (양쪽 면, 겉모습만, 충돌 없음).
@export var handle_color: Color = Color(0.25, 0.25, 0.27)
@export_group("Toggle")
## F를 짧게 누르면 경첩 모터(HingeJoint3D 기본)로 toggle_open_degrees까지 열거나 닫는다. 모터 빠르기(rad/s)와 힘 한계.
@export var toggle_open_degrees: float = 110.0
@export var motor_speed: float = 4.0
@export var motor_max_impulse: float = 80.0
## 목표 각도 이만큼(도) 앞부터 soft_speed(rad/s)까지 느려진다 (닫을 때 쾅 소리 없이 걸쇠가 걸리고, 열 때 끝에서 튕기지 않게).
@export var soft_degrees: float = 15.0
@export var soft_speed: float = 0.7
## F로 여닫을 때 한 번 내는 소음(m). 모터로 움직이는 동안은 빠르기에 따른 소음(creak, slam)을 내지 않는다.
@export var toggle_noise_radius: float = 3.0
## 모터로 움직이는데 회전이 목표 빠르기의 block_speed_ratio보다 느린 상태가 block_time초 이어지면 막힌 것으로 보고 모터를 끈다 (그 자리에서 물리 문).
@export var block_speed_ratio: float = 0.2
@export var block_time: float = 0.15
## 모터로 움직이다 이 무게(kg) 이상인 물건이나 캐릭터(사람, NPC)에 닿으면 그 자리에서 멈춘다 (가벼운 깡통 등은 밀어낸다).
@export var block_mass: float = 2.0
## 모터로 움직일 때 이만큼(초) 앞의 자리를 미리 살펴, 무거운 것이 있으면 닿기 전에 멈춘다 (부딪혀 밀어내지 않게).
@export var block_lookahead_time: float = 0.04
## 도어클로저(철문): 열려 있는 동안 늘 닫히는 쪽으로 당긴다. 당기는 힘(N·m) = closer_preload + closer_spring x 열린 각도(rad).
## 유압처럼 닫히는 빠르기가 closer_max_speed(rad/s)에 가까울수록 힘이 줄고, 넘으면 거꾸로 붙잡는다 (쾅 없이 닫힘). closer_preload가 0이면 클로저 없음.
@export var closer_preload: float = 0.0
@export var closer_spring: float = 0.0
@export var closer_max_speed: float = 0.8
@export_group("Frame")
## 문틀 기둥과 가로대 두께(m), 문짝과 문틀 사이 틈(m), 닫힌 문이 기대는 턱(멈춤대)의 크기(m).
@export var frame_thickness: float = 0.05
@export var frame_gap: float = 0.01
@export var stop_size: float = 0.02
@export_group("Latch")
## 이 각도(도) 안으로 닫히면 걸쇠가 걸려 고정된다 (밀어도 안 열림). F로 열면 풀린다.
## 걸쇠를 푼 뒤 relatch_delay초 동안은 다시 걸리지 않는다.
@export var latch_angle_degrees: float = 1.5
@export var relatch_delay: float = 0.5
@export_group("Noise")
## 움직이는 소리: 회전이 creak_min_speed(rad/s)보다 빠르면 creak_interval초마다 소음.
## 반경 = creak_max_radius x (회전 속도 / creak_full_speed), 최대 creak_max_radius.
@export var creak_max_radius: float = 8.0
@export var creak_full_speed: float = 3.0
@export var creak_min_speed: float = 0.6
@export var creak_interval: float = 0.25
## 쾅 닫는 소리: 닫히는 쪽으로 slam_min_speed(rad/s) 넘게 돌다 닫힌 자리(slam_angle_degrees 안)에 닿으면 한 번.
## 반경 = slam_max_radius x (회전 속도 / slam_full_speed), 최대 slam_max_radius.
@export var slam_max_radius: float = 15.0
@export var slam_full_speed: float = 4.0
@export var slam_min_speed: float = 1.0
@export var slam_angle_degrees: float = 5.0
## 닫히는 빠르기(rad/s)가 이 이상일 때만 slam_angle 안에서 바로 걸쇠를 건다 (쾅 닫혀 튕기지 않게). 느리면 latch_angle까지 실제로 다가가서 건다.
@export var slam_latch_speed: float = 2.0
