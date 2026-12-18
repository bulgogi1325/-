class_name CameraShake
extends Node3D
## 화면 흔들림을 레이어 3개로 나눠 더한 뒤, 이 노드(Head와 Camera3D 사이)에만 적용한다.
## 조준 기준은 부모(Head)다. 총알, 던지기, 줍기는 aim_transform()으로 방향을 정하므로 흔들림이 조준을 망가뜨리지 않는다.
## - 이동 레이어: 걸을 때 흔들림. 플레이어가 매 프레임 set_movement()로 넘긴다.
## - 반동 레이어: 무기 반동 회전(set_recoil)과 사격 쿵 + 잔떨림(add_fire_shake). 무기가 넘긴다.
## - 충격 레이어: 착지, 피격처럼 한 번 일어나는 일. 착지는 무릎 굽혔다 일어서기(play_land_dip),
##   피격은 스프링으로 밀렸다가 진정하고(add_impact_kick),
##   무작위 떨림은 지수 감쇠로 잦아든다(add_impact_shake). 폭발도 나중에 여기를 쓴다.
## - 트라우마 레이어: 충격이 쌓이는 값(0 ~ 1, add_trauma). 시간에 따라 줄고, 흔들림 세기는 트라우마의 제곱이라
##   충격이 겹칠수록 급격히 커진다. 노이즈로 부드럽게 출렁인다 (사격, 피격이 쌓음).

## 착지 후 일어서는 시간 중 끝부분에서 완충(감속)하는 비율. 그 앞은 일정한 속도로 올라온다.
const UP_BUFFER_RATIO: float = 0.4

@export_group("Impact")
## 충격 스프링이 원래 자리로 당기는 빠르기(1/초). 임계 감쇠라 넘치지 않고, 1/이 값 초에 가장 크게 밀린다.
## 15면 약 0.07초에 가장 크게 밀리고 약 0.3초에 거의 진정한다.
@export var impact_spring_speed: float = 15.0
## 충격 무작위 떨림이 잦아드는 빠르기(1/초). 15면 0.2초 뒤 약 5%.
@export var impact_shake_decay: float = 15.0

@export_group("Trauma")
## 트라우마가 초당 줄어드는 양.
@export var trauma_decay: float = 1.0
## 트라우마가 1일 때 위아래, 좌우, 기울기 최대 각도(도).
@export var trauma_max_pitch_degrees: float = 3.0
@export var trauma_max_yaw_degrees: float = 3.0
@export var trauma_max_roll_degrees: float = 2.0
## 노이즈가 흐르는 빠르기. 노이즈 주파수 TRAUMA_NOISE_FREQUENCY와 곱해 50이면 초당 약 5번 출렁인다.
@export var trauma_noise_speed: float = 50.0

## 트라우마 노이즈 주파수.
const TRAUMA_NOISE_FREQUENCY: float = 0.1
## 축마다 다른 노이즈를 쓰려고 노이즈 공간에서 띄우는 거리.
const TRAUMA_AXIS_OFFSET: float = 1000.0

# 이동 레이어
var _movement_position: Vector3 = Vector3.ZERO
var _movement_roll: float = 0.0
var _movement_pitch: float = 0.0
var _movement_yaw: float = 0.0
# 반동 레이어
var _recoil_rotation: Vector3 = Vector3.ZERO
var _fire_roll_kick: float = 0.0
var _fire_roll_frequency: float = 0.0
var _fire_roll_time: float = 0.0
var _fire_roll_timer: float = 0.0
# 충격 레이어 (스프링 위치와 속도, 무작위 떨림 세기)
var _impact_position: Vector3 = Vector3.ZERO
var _impact_position_velocity: Vector3 = Vector3.ZERO
var _impact_rotation: Vector3 = Vector3.ZERO
var _impact_rotation_velocity: Vector3 = Vector3.ZERO
var _impact_shake_strength: float = 0.0
# 충격 레이어: 착지 주저앉았다 일어서기 (깊이 m, 내려앉음/버팀/일어섬 시간 초, 지난 시간. 지난 시간이 음수면 쉬는 중)
var _dip_depth: float = 0.0
## 굽힐 때 함께 숙이는 각도(라디안, 양수면 아래로).
var _dip_pitch: float = 0.0
var _dip_down_time: float = 0.0
var _dip_hold_time: float = 0.0
var _dip_up_time: float = 0.0
var _dip_elapsed: float = -1.0
# 트라우마 레이어
var _trauma: float = 0.0
var _trauma_time: float = 0.0
var _trauma_noise := FastNoiseLite.new()


func _ready() -> void:
	# 플레이어와 무기가 이번 프레임 값을 넘긴 뒤에 적용한다.
	process_priority = 10
	_trauma_noise.frequency = TRAUMA_NOISE_FREQUENCY


## 카메라의 부모가 CameraShake면 흔들리기 전 조준 기준(Head)을, 아니면 카메라 자체를 돌려준다.
static func aim_transform(camera: Camera3D) -> Transform3D:
	var shake: CameraShake = camera.get_parent() as CameraShake
	if shake:
		return (shake.get_parent() as Node3D).global_transform
	return camera.global_transform


## 이동 레이어: 위치 흔들림(m), 롤(라디안), 위아래 숙임(라디안, 음수 아래), 좌우(라디안, 양수 왼쪽).
func set_movement(offset: Vector3, roll: float, pitch: float = 0.0, yaw: float = 0.0) -> void:
	_movement_position = offset
	_movement_roll = roll
	_movement_pitch = pitch
	_movement_yaw = yaw


## 반동 레이어: 무기 반동 회전(라디안, x 위로 튐, y 좌우, z 기울어짐). 무기가 매 프레임 넘긴다.
func set_recoil(rotation_offset: Vector3) -> void:
	_recoil_rotation = rotation_offset


## 반동 레이어: 쏠 때 한쪽으로 툭 기울고(roll_degrees), 좌우로 빠르게 떨리며(frequency, 초당 횟수) time초에 잦아든다.
## 방향은 무작위. 남아 있던 떨림은 새 떨림으로 바뀐다 (겹쳐서 커지지 않음).
func add_fire_shake(roll_degrees: float, frequency: float, time: float) -> void:
	if time <= 0.0:
		return
	_fire_roll_kick = deg_to_rad(roll_degrees) * (1.0 if randf() < 0.5 else -1.0)
	_fire_roll_frequency = frequency
	_fire_roll_time = time
	_fire_roll_timer = time


## 충격 레이어: 스프링을 밀어서, 약 1/impact_spring_speed 초 뒤 위치(m)와 회전(라디안)이 이만큼 밀렸다가 돌아오게 한다.
func add_impact_kick(position_peak: Vector3, rotation_peak: Vector3) -> void:
	# 임계 감쇠 스프링에 속도 v를 주면 가장 크게 밀리는 양은 v / (속도 * e).
	var k: float = impact_spring_speed * exp(1.0)
	_impact_position_velocity += position_peak * k
	_impact_rotation_velocity += rotation_peak * k


## 충격 레이어: 착지 무릎 굽힘 (탱크 주퇴복좌기처럼).
## down_time초 만에 depth(m)까지 쾅 내려앉고(처음이 가장 빠르고 바닥에서 딱 멈춤), hold_time초 버틴 뒤,
## up_time초 동안 일정한 속도로 힘 있게 올라오다 끝부분(UP_BUFFER_RATIO)에서만 완충하며 멈춘다. 진행 중이면 새 착지로 바뀐다.
## 같은 박자로 화면을 pitch_degrees만큼 아래로 숙인다 (바닥을 짚는 느낌).
func play_land_dip(depth: float, pitch_degrees: float, down_time: float, hold_time: float, up_time: float) -> void:
	if depth <= 0.0 and pitch_degrees <= 0.0:
		return
	_dip_depth = depth
	_dip_pitch = deg_to_rad(pitch_degrees)
	_dip_down_time = maxf(down_time, 0.0)
	_dip_hold_time = maxf(hold_time, 0.0)
	_dip_up_time = maxf(up_time, 0.001)
	_dip_elapsed = 0.0


## 트라우마 레이어: 트라우마를 amount만큼 쌓되 max_trauma(최대 1)를 넘기지 않는다.
## 이미 max_trauma보다 크면(더 큰 충격으로 쌓인 경우) 줄이지 않고 그대로 둔다.
func add_trauma(amount: float, max_trauma: float = 1.0) -> void:
	var cap: float = clampf(max_trauma, 0.0, 1.0)
	_trauma = maxf(_trauma, minf(_trauma + amount, cap))


## 충격 레이어: 무작위 떨림(m). 지금 떨림보다 크면 그 세기로 바뀐다.
func add_impact_shake(strength: float) -> void:
	_impact_shake_strength = maxf(_impact_shake_strength, strength)


func _process(delta: float) -> void:
	_update_impact(delta)
	var shake := Vector3.ZERO
	if _impact_shake_strength > 0.0001:
		shake = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _impact_shake_strength
	_impact_shake_strength *= exp(-impact_shake_decay * delta)
	var dip: float = _land_dip(delta)
	position = _movement_position + _impact_position + shake + Vector3(0.0, -_dip_depth * dip, 0.0)
	rotation = _recoil_rotation + _impact_rotation + Vector3(_movement_pitch - _dip_pitch * dip, _movement_yaw, _movement_roll + _fire_roll(delta)) + _trauma_rotation(delta)


## 트라우마 흔들림 회전(라디안). 세기는 트라우마의 제곱, 모양은 축마다 다른 노이즈. 값을 구한 뒤 트라우마를 줄인다.
func _trauma_rotation(delta: float) -> Vector3:
	if _trauma <= 0.0:
		return Vector3.ZERO
	_trauma_time += delta
	var intensity: float = _trauma * _trauma
	var t: float = _trauma_time * trauma_noise_speed
	var shake := Vector3(
		deg_to_rad(trauma_max_pitch_degrees) * _trauma_noise.get_noise_2d(t, 0.0),
		deg_to_rad(trauma_max_yaw_degrees) * _trauma_noise.get_noise_2d(t, TRAUMA_AXIS_OFFSET),
		deg_to_rad(trauma_max_roll_degrees) * _trauma_noise.get_noise_2d(t, TRAUMA_AXIS_OFFSET * 2.0)) * intensity
	_trauma = maxf(_trauma - trauma_decay * delta, 0.0)
	return shake


## 임계 감쇠 스프링을 정확한 식으로 delta만큼 진행한다 (프레임 길이와 관계없이 같은 모양, 튀지 않음).
## x(t) = (x0 + (v0 + w x0) t) e^(-wt),  v(t) = (v0 - w (v0 + w x0) t) e^(-wt)
func _update_impact(delta: float) -> void:
	var w: float = impact_spring_speed
	var decay: float = exp(-w * delta)
	var c: Vector3 = _impact_position_velocity + _impact_position * w
	_impact_position = (_impact_position + c * delta) * decay
	_impact_position_velocity = (_impact_position_velocity - c * (w * delta)) * decay
	c = _impact_rotation_velocity + _impact_rotation * w
	_impact_rotation = (_impact_rotation + c * delta) * decay
	_impact_rotation_velocity = (_impact_rotation_velocity - c * (w * delta)) * decay


## 지금 굽힌 정도(0 ~ 1). 깊이와 숙이는 각도에 곱한다. 착지 직후 첫 프레임부터 내려가 보이도록 시간을 먼저 진행한다.
func _land_dip(delta: float) -> float:
	if _dip_elapsed < 0.0:
		return 0.0
	_dip_elapsed += delta
	var t: float = _dip_elapsed
	# 쾅: 처음이 가장 빠르고 바닥에서 멈춤 (2제곱 감속)
	if t < _dip_down_time:
		var u: float = 1.0 - t / _dip_down_time
		return 1.0 - u * u
	t -= _dip_down_time
	# 버팀
	if t < _dip_hold_time:
		return 1.0
	t -= _dip_hold_time
	if t >= _dip_up_time:
		_dip_elapsed = -1.0
		return 0.0
	# 복좌: 일정한 속도로 올라오다 끝부분에서만 2제곱 감속 (두 구간의 속도가 이어지게 맞춤)
	var s: float = t / _dip_up_time
	var a: float = 1.0 - UP_BUFFER_RATIO
	var k: float = 2.0 / (1.0 + a)
	var risen: float
	if s < a:
		risen = k * s
	else:
		var r: float = 1.0 - s
		risen = 1.0 - k / (2.0 * UP_BUFFER_RATIO) * r * r
	return 1.0 - risen


func _fire_roll(delta: float) -> float:
	if _fire_roll_timer <= 0.0:
		return 0.0
	# 쏜 뒤 처음 그려지는 프레임에 가장 크게 기운 모습이 보이도록, 값을 먼저 구하고 시간을 줄인다.
	var elapsed: float = _fire_roll_time - _fire_roll_timer
	var roll: float = _fire_roll_kick * (_fire_roll_timer / _fire_roll_time) * cos(TAU * _fire_roll_frequency * elapsed)
	_fire_roll_timer = maxf(_fire_roll_timer - delta, 0.0)
	return roll
