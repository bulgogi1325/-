class_name Player
extends CharacterBody3D
## 1인칭 플레이어 이동: 걷기, 달리기, 웅크리기, 점프, 무릎 높이 턱 오르기, 마우스 시점,
## 걸음 흔들림, 옆걸음 기울기, Q/E 기울이기, 착지 무릎 굽힘. (옛 프로젝트 player.gd에서 이동 부분만 가져옴)
## 가파른 비탈(floor_max_angle 45도 넘음)은 Godot 기본 동작대로 벽으로 막고, 그 위에 서면 중력으로 미끄러져 내려온다.
## 걸음과 착지마다 NoiseBus로 소음을 보낸다. 콘솔(DevConsole)의 noclip, player_speed를 받는다.
## 발소리, 스테미나, 체력, 무기는 진행표 다음 단계에서 붙인다.

@export_group("Speed")
@export var walk_speed: float = 3.0
@export var sprint_speed: float = 5.5
@export var crouch_speed: float = 1.5
@export var acceleration: float = 30.0
## 이동 키를 모두 뗐을 때 줄어드는 비율(m/s²). 가속보다 낮아 멈출 때 살짝 밀린다 (달리기에서 약 0.76m).
@export var deceleration: float = 20.0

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
@export var max_step_height: float = 0.4
## 턱에 올라선 뒤 stair_slow_time초 동안 속도에 곱하는 값 (계단을 오르면 느려짐).
@export var stair_speed_factor: float = 0.7
@export var stair_slow_time: float = 0.25

@export_group("Crouch")
@export var stand_height: float = 1.75
@export var crouch_height: float = 0.9
@export var stand_eye_height: float = 1.6
@export var crouch_eye_height: float = 0.85
## 낮은 천장 아래에서 허리를 펼 때 머리와 천장 사이에 남기는 거리(m).
@export var headroom_margin: float = 0.05
@export var crouch_transition_speed: float = 8.0

@export_group("Look")
## 기본 감도 (옵션창 마우스 감도 배율을 곱함).
@export var mouse_sensitivity: float = 0.0025
@export var max_pitch_degrees: float = 89.0

@export_group("Lean")
## Q/E로 기울일 때 눈(Head)이 옆으로 옮겨가는 거리(m)와 화면이 기우는 각도(도).
@export var lean_offset: float = 0.35
@export var lean_roll_degrees: float = 12.0
## 기울이거나 돌아오는 데 걸리는 시간(초). 처음엔 빠르고 끝에서 부드럽게 멈춘다 (이 시간에 약 95%).
@export var lean_time: float = 0.35
## 기울이는 쪽에 벽이 있으면 눈이 벽에서 이 거리(m) 앞에서 멈춘다.
@export var lean_wall_margin: float = 0.2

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
## 급정거 쏠림: 땅에서 감속하는 동안 시선이 앞으로 숙여지고(감속 세기에 비례), 멈추면 스프링으로 살짝 넘어갔다 돌아온다.
## brake_pitch_max_degrees: deceleration만큼 감속할 때 숙이는 각도(도).
@export var brake_pitch_max_degrees: float = 1.25
## 스프링 빠르기(라디안/초). 높을수록 빨리 숙이고 빨리 돌아온다.
@export var brake_spring_speed: float = 12.0
## 스프링 감쇠(0~1). 낮을수록 멈춘 뒤 더 출렁인다 (0.45에서 약 20% 넘어감).
@export_range(0.0, 1.0) var brake_spring_damping: float = 0.45
@export var land_pitch_max_degrees: float = 6.0
@export var land_shake_max: float = 0.02

const GROUP: StringName = &"player"
## 턱을 오르내려 몸 높이가 이보다 크게 바뀌면 카메라를 천천히 따라가게 한다 (m).
const STEP_SMOOTH_MIN: float = 0.05
const STRAFE_TILT_MAX: float = 1.5
## 턱 높이가 딱 max_step_height일 때도 오르도록 더하는 여유(m). 충돌 여백 때문에 딱 맞는 높이는 조금 높게 잡힌다.
const STEP_TOLERANCE: float = 0.02

var is_crouching: bool = false
## 웅크린 동안의 몸 키(m). 낮은 천장 아래에서 Ctrl을 떼면 crouch_height와 stand_height 사이가 된다.
var crouch_body_height: float = 0.9
var is_sprinting: bool = false
var strafe_tilt: float = 0.0
## 콘솔 noclip: 충돌과 중력 없이 날기.
var noclip: bool = false
## 디버그 정보에 보이는 마지막 소음 반경(m).
var last_noise_radius: float = 0.0

var _was_on_floor: bool = true
## 급정거 쏠림 스프링의 지금 각도(라디안, 음수 아래)와 속도.
var _brake_pitch: float = 0.0
var _brake_pitch_velocity: float = 0.0
var _stair_timer: float = 0.0
## 공중에서 쓰는 목표 속도: 땅을 떠날 때의 목표 속도 (공중에서 웅크리거나 달리기 키를 떼도 줄지 않는다).
var _air_speed: float = 0.0
## 지금 기운 거리(m, 음수 왼쪽).
var _lean: float = 0.0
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
## 일어설 자리 확인 (ShapeCast3D, 평소 꺼 둠). 서 있는 키 원기둥을 그 자리에 놓고 막힌 곳이 있는지 본다.
@onready var _stand_check: ShapeCast3D = $StandCheck
## 기울일 자리 확인 (RayCast3D, 평소 꺼 둠). 눈높이에서 옆으로 쏴 벽까지 거리를 잰다.
@onready var _lean_ray: RayCast3D = $LeanRay
## 천장 높이 재기 (ShapeCast3D, 평소 꺼 둠). 웅크린 몸 꼭대기에서 위로 (서 있는 키 - 웅크린 키)만큼 민다.
@onready var _headroom_cast: ShapeCast3D = $HeadroomCast


func _ready() -> void:
	add_to_group(GROUP)
	_base_walk_speed = walk_speed
	_base_sprint_speed = sprint_speed
	_base_crouch_speed = crouch_speed
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_apply_body_height(stand_height)
	_head.position.y = stand_eye_height
	floor_snap_length = max_step_height
	(_stand_check.shape as CylinderShape3D).height = stand_height
	_stand_check.position.y = stand_height * 0.5 + 0.05
	_stand_check.collision_mask = collision_mask
	_headroom_cast.position.y = crouch_height - 0.05
	_headroom_cast.target_position = Vector3(0.0, stand_height - crouch_height, 0.0)
	_headroom_cast.collision_mask = collision_mask
	crouch_body_height = crouch_height
	_lean_ray.collision_mask = collision_mask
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
	elif Input.is_action_just_pressed("jump") and not _input_blocked():
		velocity.y = jump_velocity

	var input_dir: Vector2 = Vector2.ZERO if _input_blocked() \
			else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var lean_input: float = 0.0 if _input_blocked() \
			else Input.get_action_strength("lean_right") - Input.get_action_strength("lean_left")
	_update_lean(delta, lean_input)
	# 앞으로 갈 때만 달린다. 기울이는 동안은 달리지 않는다.
	is_sprinting = Input.is_action_pressed("sprint") and not _input_blocked() and not is_crouching \
			and is_zero_approx(lean_input) and input_dir.y < 0.0
	var target_speed: float = walk_speed
	if is_crouching:
		# 낮은 천장 아래에서 허리를 편 만큼 걷기 속도에 가까워진다.
		target_speed = lerpf(crouch_speed, walk_speed, crouch_stand_ratio())
	elif is_sprinting:
		target_speed = sprint_speed
	# 공중에서는 땅을 떠날 때의 속도를 쓴다 (방향은 바꿀 수 있음).
	if is_on_floor():
		_air_speed = target_speed
	else:
		target_speed = _air_speed
	# 계단(턱)을 오르는 중이면 느려진다.
	if _stair_timer > 0.0:
		_stair_timer -= delta
		target_speed *= stair_speed_factor
	var target_velocity: Vector3 = direction * target_speed
	var rate: float = deceleration if direction == Vector3.ZERO else acceleration
	var speed_before: float = Vector2(velocity.x, velocity.z).length()
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)
	_update_brake_pitch(delta, speed_before - Vector2(velocity.x, velocity.z).length())

	var fall_speed: float = -velocity.y
	var was_on_floor: bool = is_on_floor()
	var y_before: float = global_position.y
	if StepClimber.try_step_up(self, delta, max_step_height + STEP_TOLERANCE) > 0.0:
		_stair_timer = stair_slow_time
	move_and_slide()
	_smooth_step(was_on_floor, y_before)
	_update_landing(fall_speed)
	_update_step_noise(delta)
	_update_head_bob(delta)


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
	_camera_shake.set_movement(offset, -_bob_amplitude.z * side - deg_to_rad(strafe_roll_degrees) * strafe_tilt, _brake_pitch)
	if moving:
		_bob_phase += delta / interval


## 웅크리기. 바닥에서는 머리 쪽을 줄이고(눈높이가 천천히 내려감), 공중에서는 다리를 접어 발 쪽을 줄인다
## (몸을 줄어든 만큼 올리고 Head를 같은 만큼 내려 카메라가 점프 궤적 그대로 간다. 발이 높아져 더 높은 곳에 올라설 수 있다).
## 바닥에서 Ctrl을 뗐는데 다 일어설 수 없으면 천장 아래 headroom_margin까지 허리를 편다 (천장이 낮아지면 다시 숙인다).
func _update_crouch(delta: float) -> void:
	var wants_crouch: bool = Input.is_action_pressed("crouch") and not _input_blocked()
	if wants_crouch and (not is_crouching or crouch_body_height > crouch_height):
		var tuck: float = (stand_height if not is_crouching else crouch_body_height) - crouch_height
		is_crouching = true
		if not is_on_floor():
			# 줄어든 몸은 원래 몸의 위쪽 부분이라 늘 빈자리다.
			global_position.y += tuck
			_head.position.y -= tuck
		_set_crouch_height(crouch_height)
	elif not wants_crouch and is_crouching:
		var legs: float = stand_height - crouch_body_height
		if is_on_floor():
			if _can_stand():
				is_crouching = false
				_apply_body_height(stand_height)
			else:
				_fit_to_ceiling()
		elif _can_stand(-legs):
			# 공중에서 다리를 편다 (다리 편 몸 자리가 막혀 있으면 웅크린 채 내려가다 자리가 생기면 편다).
			is_crouching = false
			global_position.y -= legs
			_head.position.y += legs
			_apply_body_height(stand_height)
	var target_eye: float = lerpf(crouch_eye_height, stand_eye_height, crouch_stand_ratio()) if is_crouching else stand_eye_height
	_head.position.y = lerpf(_head.position.y, target_eye, clampf(crouch_transition_speed * delta, 0.0, 1.0))


## 웅크린 몸이 얼마나 펴졌는지 (0 끝까지 웅크림 ~ 1 서 있음).
func crouch_stand_ratio() -> float:
	if not is_crouching:
		return 1.0
	return clampf((crouch_body_height - crouch_height) / (stand_height - crouch_height), 0.0, 1.0)


func _set_crouch_height(height: float) -> void:
	crouch_body_height = height
	_apply_body_height(height)


## HeadroomCast를 웅크린 몸 꼭대기에서 위로 밀어 천장까지 높이를 재고, 천장 아래 headroom_margin까지 몸을 맞춘다.
func _fit_to_ceiling() -> void:
	_headroom_cast.force_shapecast_update()
	var free_height: float = crouch_height + _headroom_cast.get_closest_collision_safe_fraction() * (stand_height - crouch_height)
	var height: float = clampf(free_height - headroom_margin, crouch_height, stand_height)
	if absf(height - crouch_body_height) > 0.01:
		_set_crouch_height(height)


func _apply_body_height(height: float) -> void:
	_body_shape.height = height
	_collision.position.y = height * 0.5


## 서 있는 키 원기둥(StandCheck)을 발 높이 + feet_offset에 놓아보고, 막힌 곳이 없을 때만 true.
## 바닥에서 일어설 때는 0(머리 위 확인), 공중에서 다리를 펼 때는 -(서 있는 키 - 웅크린 키)(발밑 확인).
func _can_stand(feet_offset: float = 0.0) -> bool:
	var base_y: float = stand_height * 0.5 + 0.05
	_stand_check.position.y = base_y + feet_offset
	_stand_check.force_shapecast_update()
	_stand_check.position.y = base_y
	return not _stand_check.is_colliding()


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


## Q/E 기울이기: 눈(Head)을 옆으로 옮기고 같은 쪽으로 기울인다. 둘 다 누르면 0.
## 기울이는 쪽에 벽이 있으면 벽 앞 lean_wall_margin까지만 옮긴다.
func _update_lean(delta: float, lean_input: float) -> void:
	var side: float = signf(lean_input)
	var target: float = side * _lean_room(side) if side != 0.0 else 0.0
	# 지수 감쇠로 따라간다: 처음 빠르고 끝에서 부드럽고, 중간에 방향이 바뀌어도 이어진다. lean_time에 약 95%.
	var rate: float = 3.0 / lean_time if lean_time > 0.0 else 1000.0
	_lean = lerpf(_lean, target, 1.0 - exp(-rate * delta))
	_head.position.x = _lean
	# 왼쪽(음수)으로 기울면 rotation.z 양수(화면이 왼쪽으로 기움).
	_head.rotation.z = -deg_to_rad(lean_roll_degrees) * (_lean / lean_offset) if lean_offset > 0.0 else 0.0


## 기울이는 쪽(side: -1 왼쪽, 1 오른쪽)으로 눈을 옮길 수 있는 거리. LeanRay를 눈높이에서 옆으로 쏴 벽까지 거리를 잰다.
func _lean_room(side: float) -> float:
	var reach: float = lean_offset + lean_wall_margin
	_lean_ray.position = Vector3(0.0, _head.position.y, 0.0)
	_lean_ray.target_position = Vector3(side * reach, 0.0, 0.0)
	_lean_ray.force_raycast_update()
	if not _lean_ray.is_colliding():
		return lean_offset
	var distance: float = _lean_ray.global_position.distance_to(_lean_ray.get_collision_point())
	return clampf(distance - lean_wall_margin, 0.0, lean_offset)


## 급정거 쏠림: 이번 프레임에 줄어든 수평 속도(speed_drop, m/s)로 감속 세기를 재서, 숙일 목표 각도를 정하고
## 덜 감쇠된 스프링으로 따라간다. 감속이 끝나면 목표가 0이 되어 살짝 넘어갔다 돌아온다. 공중에서는 숙이지 않는다.
func _update_brake_pitch(delta: float, speed_drop: float) -> void:
	var braking: float = 0.0
	if is_on_floor() and speed_drop > 0.0 and deceleration > 0.0:
		braking = clampf(speed_drop / delta / deceleration, 0.0, 1.0)
	var target: float = -deg_to_rad(brake_pitch_max_degrees) * braking
	var w: float = brake_spring_speed
	_brake_pitch_velocity += (w * w * (target - _brake_pitch) - 2.0 * brake_spring_damping * w * _brake_pitch_velocity) * delta
	_brake_pitch += _brake_pitch_velocity * delta
