class_name Player
extends CharacterBody3D
## 1인칭 플레이어 이동: 걷기, 달리기, 웅크리기, 점프, 무릎 높이 턱 오르기, 가파른 비탈 미끄러짐, 마우스 시점,
## 걸음 흔들림, 옆걸음 기울기, 착지 무릎 굽힘. (옛 프로젝트 player.gd에서 이동 부분만 가져옴)
## 걸음과 착지마다 NoiseBus로 소음을 보낸다. 콘솔(DevConsole)의 noclip, player_speed를 받는다.
## 발소리, 스테미나, 체력, 무기는 진행표 다음 단계에서 붙인다.

@export_group("Speed")
@export var walk_speed: float = 3.0
@export var sprint_speed: float = 5.5
@export var crouch_speed: float = 1.5
@export var acceleration: float = 30.0

@export_group("Noclip")
## 노클립(콘솔 noclip) 날기 속도(m/s, 걷기 속도를 바꾸면 같은 비율로 바뀜)와 달리기 키를 누를 때 배율.
@export var noclip_speed: float = 10.0
@export var noclip_sprint_multiplier: float = 3.0

@export_group("Noise")
## 한 걸음마다 내는 소음 반경(m).
@export var crouch_noise_radius: float = 3.0
@export var walk_noise_radius: float = 8.0
@export var sprint_noise_radius: float = 20.0
## 착지 소음 반경 = land_noise_radius x √(높이 / land_noise_full_height), land_noise_min_radius ~ land_noise_radius 사이.
@export var land_noise_radius: float = 30.0
@export var land_noise_full_height: float = 3.0
@export var land_noise_min_radius: float = 8.0

@export_group("Jump")
@export var jump_velocity: float = 4.5

@export_group("Step")
## 걸어서 자동으로 올라서는 턱 높이(m). 무릎 높이.
@export var max_step_height: float = 0.5
## 턱에 올라선 뒤 stair_slow_time초 동안 속도에 곱하는 값 (계단을 오르면 느려짐).
@export var stair_speed_factor: float = 0.7
@export var stair_slow_time: float = 0.25

@export_group("Slide")
## 이보다 가파른 면(도) 위에 서면 비탈 아래로 미끄러진다. 최대 미끄러짐 속도(m/s).
@export var slide_min_angle_degrees: float = 55.0
@export var slide_max_speed: float = 4.0

@export_group("Crouch")
@export var stand_height: float = 1.8
@export var crouch_height: float = 1.0
@export var stand_eye_height: float = 1.6
@export var crouch_eye_height: float = 0.85
@export var crouch_transition_speed: float = 8.0

@export_group("Look")
## 기본 감도 (옵션창 마우스 감도 배율을 곱함).
@export var mouse_sensitivity: float = 0.0025
@export var max_pitch_degrees: float = 89.0

@export_group("Head Bob")
## 한 걸음 시간(초). 걸음 흔들림의 박자 (나중에 발소리와 소음도 이 박자를 쓴다).
@export var crouch_step_interval: float = 0.7
@export var walk_step_interval: float = 0.5
@export var sprint_step_interval: float = 0.33
## 위아래 흔들림(m), 옆 흔들림(m), 기울기(도).
@export var crouch_bob_vertical: float = 0.008
@export var walk_bob_vertical: float = 0.015
@export var sprint_bob_vertical: float = 0.03
@export var crouch_bob_side: float = 0.001
@export var walk_bob_side: float = 0.002
@export var sprint_bob_side: float = 0.004
@export var crouch_bob_roll_degrees: float = 0.05
@export var walk_bob_roll_degrees: float = 0.1
@export var sprint_bob_roll_degrees: float = 0.15
@export var bob_smooth_speed: float = 15.0
## 옆으로 걸을 때 화면이 기우는 각도(도)와 따라가는 빠르기.
@export var strafe_roll_degrees: float = 1.5
@export var strafe_tilt_speed: float = 10.0

@export_group("Land Dip")
## 착지 무릎 굽힘: land_dip_full_height(m) 이상 떨어지면 가장 깊게(land_dip_max m) 굽힌다.
@export var min_land_fall_speed: float = 2.0
@export var land_dip_max: float = 0.25
@export var land_dip_full_height: float = 3.0
@export var land_dip_down_time: float = 0.04
@export var land_dip_hold_min_time: float = 0.03
@export var land_dip_hold_max_time: float = 0.15
@export var land_dip_up_min_time: float = 0.2
@export var land_dip_up_max_time: float = 0.4
@export var land_pitch_max_degrees: float = 6.0
@export var land_shake_max: float = 0.02

const GROUP: StringName = &"player"
## 턱을 오르내려 몸 높이가 이보다 크게 바뀌면 카메라를 천천히 따라가게 한다 (m).
const STEP_SMOOTH_MIN: float = 0.05
const STRAFE_TILT_MAX: float = 1.5
## 몸 한가운데 아래 면을 찾는 광선 길이(m, 발바닥 위 0.1m에서 시작).
const SLIDE_PROBE_DEPTH: float = 0.6

var is_crouching: bool = false
var is_sprinting: bool = false
var strafe_tilt: float = 0.0
## 콘솔 noclip: 충돌과 중력 없이 날기.
var noclip: bool = false
## 디버그 정보에 보이는 마지막 소음 반경(m).
var last_noise_radius: float = 0.0

var _was_on_floor: bool = true
var _stair_timer: float = 0.0
var _slide_velocity: Vector3 = Vector3.ZERO
var _bob_phase: float = 0.0
var _bob_amplitude: Vector3 = Vector3.ZERO
var _was_bobbing: bool = false
var _step_timer: float = 0.0
var _base_walk_speed: float = 0.0
var _base_sprint_speed: float = 0.0
var _base_crouch_speed: float = 0.0

@onready var _head: Node3D = $Head
@onready var _camera_shake: CameraShake = $Head/CameraShake
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _body_shape: CylinderShape3D = _collision.shape as CylinderShape3D
@onready var _camera: Camera3D = $Head/CameraShake/Camera3D


func _ready() -> void:
	add_to_group(GROUP)
	_base_walk_speed = walk_speed
	_base_sprint_speed = sprint_speed
	_base_crouch_speed = crouch_speed
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_apply_body_height(stand_height)
	_head.position.y = stand_eye_height
	floor_snap_length = max_step_height
	_camera.fov = Settings.fov
	Settings.changed.connect(_on_settings_changed)


func _on_settings_changed(key: StringName) -> void:
	if key == &"fov":
		_camera.fov = Settings.fov


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _input_blocked():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		var sensitivity: float = mouse_sensitivity * Settings.mouse_sensitivity
		add_look_rotation(-motion.relative.y * sensitivity, -motion.relative.x * sensitivity)


## 시점을 돌린다 (라디안). pitch 양수는 위, yaw 양수는 왼쪽.
## 몸이 좌우로 돌고 Head가 위아래로 돌며, 위아래는 max_pitch_degrees까지만.
func add_look_rotation(pitch: float, yaw: float) -> void:
	rotate_y(yaw)
	_head.rotate_x(pitch)
	var max_pitch: float = deg_to_rad(max_pitch_degrees)
	_head.rotation.x = clampf(_head.rotation.x, -max_pitch, max_pitch)


## 콘솔이 열려 있으면 이동, 점프, 웅크리기 입력을 받지 않는다.
func _input_blocked() -> bool:
	return DevConsole.is_open


func _physics_process(delta: float) -> void:
	if noclip:
		_noclip_move(delta)
		return
	_update_crouch(delta)

	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching and not _input_blocked():
		velocity.y = jump_velocity

	var input_dir: Vector2 = Vector2.ZERO if _input_blocked() \
			else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	# 앞으로 갈 때만 달린다.
	is_sprinting = Input.is_action_pressed("sprint") and not _input_blocked() and not is_crouching and input_dir.y < 0.0
	var target_speed: float = walk_speed
	if is_crouching:
		target_speed = crouch_speed
	elif is_sprinting:
		target_speed = sprint_speed
	# 계단(턱)을 오르는 중이면 느려진다.
	if _stair_timer > 0.0:
		_stair_timer -= delta
		target_speed *= stair_speed_factor
	var target_velocity: Vector3 = direction * target_speed
	# 지난 프레임에 더한 미끄러짐은 빼고 걷기 속도를 맞춘 뒤 다시 더한다 (걷기 가속에 지워지지 않게).
	velocity -= _slide_velocity
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
	_update_slide(delta)
	velocity += _slide_velocity

	var fall_speed: float = -velocity.y
	var was_on_floor: bool = is_on_floor()
	var y_before: float = global_position.y
	if StepClimber.try_step_up(self, delta, max_step_height) > 0.0:
		_stair_timer = stair_slow_time
	move_and_slide()
	_smooth_step(was_on_floor, y_before)
	_update_landing(fall_speed)
	_update_step_noise(delta)
	_update_head_bob(delta)


## 바닥에 서 있는데 몸 한가운데 아래 면이 slide_min_angle_degrees보다 가파르면 비탈 아래쪽으로 미끄러짐 속도를 붙인다.
## 아니면 미끄러짐을 바로 멈춘다 (공중이면 그대로 둠).
func _update_slide(delta: float) -> void:
	if not is_on_floor():
		return
	var from: Vector3 = global_position + Vector3.UP * 0.1
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (SLIDE_PROBE_DEPTH + 0.1), collision_mask, [get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var angle: float = normal.angle_to(Vector3.UP)
	if hit.is_empty() or angle <= deg_to_rad(slide_min_angle_degrees):
		_slide_velocity = Vector3.ZERO
		return
	var downhill := Vector3(normal.x, 0.0, normal.z).normalized()
	_slide_velocity += downhill * get_gravity().length() * sin(angle) * delta
	_slide_velocity = _slide_velocity.limit_length(slide_max_speed)


## 턱을 오르내려 몸 높이가 갑자기 바뀌면, 카메라(Head)는 원래 높이에 남겨 두고 웅크리기 보간으로 천천히 따라가게 한다.
func _smooth_step(was_on_floor: bool, y_before: float) -> void:
	if not (was_on_floor and is_on_floor()):
		return
	var dy: float = global_position.y - y_before
	if absf(dy) > STEP_SMOOTH_MIN:
		_head.position.y -= dy


## 막 착지했으면 떨어진 높이만큼 소음을 내고 무릎을 굽힌다.
func _update_landing(fall_speed: float) -> void:
	var on_floor: bool = is_on_floor()
	if on_floor and not _was_on_floor and fall_speed >= min_land_fall_speed:
		_emit_noise(_land_noise_radius(fall_speed))
		_start_land_dip(fall_speed)
		_step_timer = walk_step_interval
	_was_on_floor = on_floor


## 바닥에서 움직이는 동안 한 걸음 간격마다 상태(웅크리기, 걷기, 달리기)에 맞는 소음을 낸다. 적은 이 소음에만 반응한다.
func _update_step_noise(delta: float) -> void:
	if not is_on_floor() or Vector2(velocity.x, velocity.z).length() < 0.5:
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer > 0.0:
		return
	var radius: float = walk_noise_radius
	_step_timer = walk_step_interval
	if is_crouching:
		radius = crouch_noise_radius
		_step_timer = crouch_step_interval
	elif is_sprinting:
		radius = sprint_noise_radius
		_step_timer = sprint_step_interval
	_emit_noise(radius)


func _emit_noise(radius: float) -> void:
	last_noise_radius = radius
	NoiseBus.emit_noise(global_position, radius, self)


## 착지 속도로 떨어진 높이(v² / 2g)를 구해 착지 소음 반경을 정한다 (land_noise_ 값).
func _land_noise_radius(fall_speed: float) -> float:
	var gravity: float = get_gravity().length()
	if gravity <= 0.0 or land_noise_full_height <= 0.0:
		return land_noise_radius
	var fall_height: float = fall_speed * fall_speed / (2.0 * gravity)
	return clampf(land_noise_radius * sqrt(fall_height / land_noise_full_height), land_noise_min_radius, land_noise_radius)


## 착지 속도로 떨어진 높이(v² / 2g)를 구해, 높이에 비례하는 깊이와 시간으로 무릎을 굽힌다.
func _start_land_dip(fall_speed: float) -> void:
	var gravity: float = get_gravity().length()
	if gravity <= 0.0 or land_dip_full_height <= 0.0:
		return
	var fall_height: float = fall_speed * fall_speed / (2.0 * gravity)
	var ratio: float = clampf(fall_height / land_dip_full_height, 0.0, 1.0)
	var up_time: float = lerpf(land_dip_up_min_time, land_dip_up_max_time, ratio)
	var hold_time: float = lerpf(land_dip_hold_min_time, land_dip_hold_max_time, ratio)
	_camera_shake.play_land_dip(land_dip_max * ratio, land_pitch_max_degrees * ratio, land_dip_down_time, hold_time, up_time)
	_camera_shake.add_impact_shake(land_shake_max * ratio)


## 바닥에서 움직이는 동안 걸음 진행도에 맞춰 화면을 흔든다.
## 출렁임은 바로 적용하고(부드럽게 하면 빠른 출렁임이 깎인다), 크기만 상태와 속도에 맞게 부드럽게 바뀐다.
func _update_head_bob(delta: float) -> void:
	var target_amplitude := Vector3.ZERO
	var interval: float = walk_step_interval
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var moving: bool = is_on_floor() and speed >= 0.5
	if moving:
		var state_speed: float = walk_speed
		target_amplitude = Vector3(walk_bob_side, walk_bob_vertical, deg_to_rad(walk_bob_roll_degrees))
		if is_crouching:
			interval = crouch_step_interval
			state_speed = crouch_speed
			target_amplitude = Vector3(crouch_bob_side, crouch_bob_vertical, deg_to_rad(crouch_bob_roll_degrees))
		elif is_sprinting:
			interval = sprint_step_interval
			state_speed = sprint_speed
			target_amplitude = Vector3(sprint_bob_side, sprint_bob_vertical, deg_to_rad(sprint_bob_roll_degrees))
		target_amplitude *= clampf(speed / state_speed, 0.0, 1.0) if state_speed > 0.0 else 1.0
		if not _was_bobbing:
			_bob_phase = 0.0
	_was_bobbing = moving
	_bob_amplitude = _bob_amplitude.lerp(target_amplitude, clampf(bob_smooth_speed * delta, 0.0, 1.0))
	# 진행도가 정수일 때(한 걸음 순간) 가장 낮다. 옆과 롤은 두 걸음에 한 번 오가고, 옆으로 쏠리는 쪽으로 기운다.
	var side: float = sin(PI * _bob_phase)
	var offset := Vector3(_bob_amplitude.x * side, -_bob_amplitude.y * cos(TAU * _bob_phase), 0.0)
	# 옆걸음 기울기: 실제로 옆으로 움직이는 속도를 따라가서, 벽에 막혀 못 움직이면 기울지 않는다.
	var sideways: float = global_basis.x.dot(velocity) / walk_speed if walk_speed > 0.0 else 0.0
	sideways = clampf(sideways, -STRAFE_TILT_MAX, STRAFE_TILT_MAX)
	strafe_tilt = lerpf(strafe_tilt, sideways, 1.0 - exp(-strafe_tilt_speed * delta))
	_camera_shake.set_movement(offset, -_bob_amplitude.z * side - deg_to_rad(strafe_roll_degrees) * strafe_tilt)
	if moving:
		_bob_phase += delta / interval


func _update_crouch(delta: float) -> void:
	var wants_crouch: bool = Input.is_action_pressed("crouch") and not _input_blocked()
	if wants_crouch and not is_crouching:
		is_crouching = true
		_apply_body_height(crouch_height)
	elif not wants_crouch and is_crouching and _can_stand():
		is_crouching = false
		_apply_body_height(stand_height)
	var target_eye: float = crouch_eye_height if is_crouching else stand_eye_height
	_head.position.y = lerpf(_head.position.y, target_eye, clampf(crouch_transition_speed * delta, 0.0, 1.0))


func _apply_body_height(height: float) -> void:
	_body_shape.height = height
	_collision.position.y = height * 0.5


## 서 있는 높이의 원기둥을 놓아보고, 머리 위에 막힌 곳이 없을 때만 true.
func _can_stand() -> bool:
	var test_shape := CylinderShape3D.new()
	test_shape.radius = _body_shape.radius * 0.9
	test_shape.height = stand_height
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = test_shape
	params.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (stand_height * 0.5 + 0.05))
	params.exclude = [get_rid()]
	params.collision_mask = collision_mask
	return get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


## 걷기 속도(m/s)를 바꾼다 (콘솔 player_speed). 달리기, 웅크려 걷기는 처음 비율대로 함께 바뀐다. 노클립 속도도 같은 비율.
func set_walk_speed(speed: float) -> void:
	var ratio: float = speed / maxf(_base_walk_speed, 0.001)
	walk_speed = speed
	sprint_speed = _base_sprint_speed * ratio
	crouch_speed = _base_crouch_speed * ratio


## 처음 걷기 속도 (콘솔 player_speed reset).
func base_walk_speed() -> float:
	return _base_walk_speed


## 노클립 켜고 끄기. 켜면 웅크리기를 풀고(서 있는 몸), 끌 때 속도를 0으로.
func set_noclip(value: bool) -> void:
	noclip = value
	velocity = Vector3.ZERO
	_slide_velocity = Vector3.ZERO
	_collision.disabled = value
	if value and is_crouching:
		is_crouching = false
		_apply_body_height(stand_height)


## 노클립: 충돌과 중력 없이 보는 방향으로 난다. 앞뒤 좌우는 이동 키(카메라 방향 기준), 위는 점프, 아래는 웅크리기, 달리기 키는 noclip_sprint_multiplier배.
## 속도는 noclip_speed x (걷기 속도 / 처음 걷기 속도). 소음과 화면 흔들림은 없다.
func _noclip_move(delta: float) -> void:
	var direction := Vector3.ZERO
	if not _input_blocked():
		var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		direction = _head.global_basis * Vector3(input_dir.x, 0.0, input_dir.y)
		if Input.is_action_pressed("jump"):
			direction += Vector3.UP
		if Input.is_action_pressed("crouch"):
			direction += Vector3.DOWN
	var speed: float = noclip_speed * walk_speed / maxf(_base_walk_speed, 0.001)
	if not _input_blocked() and Input.is_action_pressed("sprint"):
		speed *= noclip_sprint_multiplier
	velocity = direction.normalized() * speed if direction.length_squared() > 0.0001 else Vector3.ZERO
	global_position += velocity * delta
	_head.position.y = lerpf(_head.position.y, stand_eye_height, clampf(crouch_transition_speed * delta, 0.0, 1.0))
	_was_on_floor = false
	_camera_shake.set_movement(Vector3.ZERO, 0.0)
