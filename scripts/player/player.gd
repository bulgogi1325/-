class_name Player
extends CharacterBody3D
## 1인칭 플레이어 이동: 걷기, 달리기, 웅크리기, 점프, 무릎 높이 턱 오르기, 마우스 시점,
## 걸음 흔들림, 옆걸음 기울기, Q/E 기울이기, 착지 무릎 굽힘. (옛 프로젝트 player.gd에서 이동 부분만 가져옴)
## 가파른 비탈(floor_max_angle 45도 넘음)은 Godot 기본 동작대로 벽으로 막고, 그 위에 서면 중력으로 미끄러져 내려온다.
## 걸음과 착지마다 NoiseBus로 소음을 보낸다. 콘솔(DevConsole)의 noclip, player.speed를 받는다.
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
@export var crouch_noise_radius: float = 1.0
@export var walk_noise_radius: float = 7.0
@export var sprint_noise_radius: float = 15.0
## 착지 소음 반경 = land_noise_radius x √(높이 / land_noise_full_height), land_noise_min_radius ~ land_noise_radius 사이.
@export var land_noise_radius: float = 30.0
@export var land_noise_full_height: float = 3.0
@export var land_noise_min_radius: float = 8.0

@export_group("Jump")
@export var jump_velocity: float = 4.5

@export_group("Step")
## 걸어서 자동으로 올라서는 턱 높이(m). 무릎 높이.
@export var max_step_height: float = 0.4
## 계단 한 칸을 오르거나 내려간 뒤 stair_slow_time초 동안 속도에 곱하는 값 (계단 위에 있는 동안 계속 느림).
@export var stair_up_speed_factor: float = 0.55
@export var stair_down_speed_factor: float = 0.7
@export var stair_slow_time: float = 0.35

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
@export var sprint_bob_vertical: float = 0.045
@export var crouch_bob_side: float = 0.001
@export var walk_bob_side: float = 0.002
@export var sprint_bob_side: float = 0.012
@export var crouch_bob_roll_degrees: float = 0.05
@export var walk_bob_roll_degrees: float = 0.1
@export var sprint_bob_roll_degrees: float = 0.4
@export var bob_smooth_speed: float = 15.0
## 달리기 발 구르기: 발이 닿는 순간(가장 낮은 곳)이 V자로 꺾이는 정도 (0 부드러운 물결 ~ 1 V자). 걷기와 웅크림은 0.
@export_range(0.0, 1.0) var sprint_bob_sharpness: float = 1.0
## 옆으로 걸을 때 화면이 기우는 각도(도)와 따라가는 빠르기.
@export var strafe_roll_degrees: float = 1.5
@export var strafe_tilt_speed: float = 10.0

@export_group("Aim Sway")
## 호흡: 시선(조준점)이 숨 박자로 오르내리고 좌우로 살짝 움직인다 (두 숨에 한 번 좌우를 오가 작은 8자).
## 가만히 있을 때 값과 숨이 가장 찰 때 값 사이를 숨 찬 정도(0~1)로 섞는다.
@export var breath_calm_period: float = 4.0
@export var breath_tired_period: float = 1.6
@export var breath_calm_pitch_degrees: float = 0.15
@export var breath_tired_pitch_degrees: float = 0.5
@export var breath_calm_yaw_degrees: float = 0.08
@export var breath_tired_yaw_degrees: float = 0.25
## 달려서 숨이 가장 차기까지 걸리는 시간(초)과, 멈춘 뒤 가라앉는 시간(초). 나중에 스테미나와 잇는다.
@export var breath_build_time: float = 4.0
@export var breath_recover_time: float = 5.0
## 발걸음 진동: 시선이 걸음 박자로 이만큼(도) 부드럽게 오르내린다. 다리보다 step_nod_lag 걸음만큼 늦게 따라와 스윙처럼 보인다.
@export var step_nod_lag: float = 0.125
@export var crouch_step_nod_degrees: float = 0.1
@export var walk_step_nod_degrees: float = 0.15
@export var sprint_step_nod_degrees: float = 0.35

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
## 가던 방향으로 쏠린다: 앞으로 가다 멈추면 숙이고, 뒤로 가다 멈추면 젖히고, 옆으로 가다 멈추면 그쪽으로 기운다.
## brake_pitch_max_degrees: deceleration만큼 감속할 때 쏠리는 각도(도).
@export var brake_pitch_max_degrees: float = 1.25
## 스프링 빠르기(라디안/초). 높을수록 빨리 숙이고 빨리 돌아온다.
@export var brake_spring_speed: float = 12.0
## 스프링 감쇠(0~1). 낮을수록 멈춘 뒤 더 출렁인다 (0.45에서 약 20% 넘어감).
@export_range(0.0, 1.0) var brake_spring_damping: float = 0.45
@export var land_pitch_max_degrees: float = 6.0
@export var land_shake_max: float = 0.02
## 착지 감속: land_stop_min_height(m) 이상에서 떨어지면 착지 뒤 속도 한도가 스프링처럼 부드럽게 내려갔다 돌아온다.
## 가장 낮을 때 착지 속도의 land_stop_keep_ratio(land_stop_min_height에서) ~ 0(land_stop_full_height에서)이 남는다.
## land_stop_min_time ~ land_stop_max_time(초): 가장 느려지기까지 걸리는 시간 (높을수록 길다). 약 2.7배 시간까지 점프 못 함.
@export var land_stop_min_height: float = 1.5
@export var land_stop_full_height: float = 5.0
@export var land_stop_min_time: float = 0.05
@export var land_stop_max_time: float = 0.2
@export_range(0.0, 1.0) var land_stop_keep_ratio: float = 0.8

const GROUP: StringName = &"player"
## 턱을 오르내려 몸 높이가 이보다 크게 바뀌면 카메라를 천천히 따라가게 한다 (m).
const STEP_SMOOTH_MIN: float = 0.05
## 한 프레임에 이보다 많이 내려가면(바닥에 붙은 채) 계단 한 칸을 내려간 것으로 본다 (m).
const STAIR_DOWN_MIN: float = 0.095
const STRAFE_TILT_MAX: float = 1.5
## 턱 높이가 딱 max_step_height일 때도 오르도록 더하는 여유(m). 충돌 여백 때문에 딱 맞는 높이는 조금 높게 잡힌다.
## 내려가기 보조 선이 시작하는 높이(발 위, m).
const STEP_DOWN_RAY_START: float = 0.05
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
## 급정거 쏠림 스프링의 지금 각도(라디안, x 숙임 음수 아래, y 기울기 음수 오른쪽)와 속도.
var _brake_tilt: Vector2 = Vector2.ZERO
var _brake_tilt_velocity: Vector2 = Vector2.ZERO
var _stair_timer: float = 0.0
## 지금 계단 감속 값 (오를 때/내려갈 때).
var _stair_factor: float = 1.0
## 들고 있는 물건 무게에 따른 이동 빠르기 배율 (Carry가 정함, 1이면 그대로).
var carry_speed_factor: float = 1.0
## 공중에서 쓰는 목표 속도: 땅을 떠날 때의 목표 속도 (공중에서 웅크리거나 달리기 키를 떼도 줄지 않는다).
var _air_speed: float = 0.0
## 지금 기운 거리(m, 음수 왼쪽).
var _lean: float = 0.0
## 시점 위아래 각도(라디안, 양수 위).
var _look_pitch: float = 0.0
var _bob_phase: float = 0.0
var _bob_amplitude: Vector3 = Vector3.ZERO
## 착지 감속: 지난 시간(초, 음수면 꺼짐), 가장 느려지기까지 시간(초), 깊이(0~1), 기준 속도(m/s, 착지 속도).
var _land_slow_time: float = -1.0
var _land_slow_peak: float = 0.1
var _land_slow_depth: float = 0.0
var _land_slow_speed: float = 0.0
## 숨 찬 정도(0 가만 ~ 1 가장 참)와 호흡 진행도(숨 수).
var exertion: float = 0.0
var _breath_phase: float = 0.0
## 지금 발걸음 진동 크기(라디안).
var _step_nod: float = 0.0
## 지금 발 구르기 정도 (달리기로 바뀌면 부드럽게 따라감).
var _bob_sharpness: float = 0.0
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
## 내려가기 보조 (RayCast3D, 평소 꺼 둠). 몸 한가운데에서 아래로 쏴 다음 계단 단을 찾는다.
@onready var _step_down_ray: RayCast3D = $StepDownRay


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
	_step_down_ray.position = Vector3(0.0, STEP_DOWN_RAY_START, 0.0)
	_step_down_ray.target_position = Vector3(0.0, -(STEP_DOWN_RAY_START + max_step_height + STEP_TOLERANCE), 0.0)
	_step_down_ray.collision_mask = collision_mask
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
## 위아래 각도는 _look_pitch에 따로 두고 넣는다 (Head에는 기울이기 롤도 있어, 각도를 다시 읽으면 90도 근처에서 뒤집혀 제한이 풀린다).
func add_look_rotation(pitch: float, yaw: float) -> void:
	rotate_y(yaw)
	var max_pitch: float = deg_to_rad(max_pitch_degrees)
	_look_pitch = clampf(_look_pitch + pitch, -max_pitch, max_pitch)
	_head.rotation.x = _look_pitch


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
	elif Input.is_action_just_pressed("jump") and not _input_blocked() and not _land_slow_blocks_jump():
		velocity.y = jump_velocity

	var land_cap: float = _update_land_slow(delta)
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
	target_speed *= carry_speed_factor
	if land_cap >= 0.0:
		target_speed = minf(target_speed, land_cap)
	# 공중에서는 땅을 떠날 때의 속도를 쓴다 (방향은 바꿀 수 있음).
	if is_on_floor():
		_air_speed = target_speed
	else:
		target_speed = _air_speed
	# 계단(턱)을 오르는 중이면 느려진다.
	if _stair_timer > 0.0:
		_stair_timer -= delta
		target_speed *= _stair_factor
	var target_velocity: Vector3 = direction * target_speed
	var rate: float = deceleration if direction == Vector3.ZERO else acceleration
	var velocity_before := Vector3(velocity.x, 0.0, velocity.z)
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)
	if land_cap >= 0.0 and Vector2(velocity.x, velocity.z).length() > land_cap:
		var flat := Vector2(velocity.x, velocity.z).limit_length(land_cap)
		velocity.x = flat.x
		velocity.z = flat.y
	_update_brake_tilt(delta, velocity_before, Vector3(velocity.x, 0.0, velocity.z))

	var fall_speed: float = -velocity.y
	var was_on_floor: bool = is_on_floor()
	var y_before: float = global_position.y
	if StepClimber.try_step_up(self, delta, max_step_height + STEP_TOLERANCE) > 0.0:
		_stair_timer = stair_slow_time
		_stair_factor = stair_up_speed_factor
	var move_velocity: Vector3 = velocity
	move_and_slide()
	_push_bodies(move_velocity)
	_step_down(was_on_floor)
	_smooth_step(was_on_floor, y_before)
	_update_landing(fall_speed)
	_update_step_noise(delta)
	_update_head_bob(delta)


## 턱을 오르내려 몸 높이가 갑자기 바뀌면, 카메라(Head)는 원래 높이에 남겨 두고 웅크리기 보간으로 천천히 따라가게 한다.
## 내려가기 보조: 지난 프레임에 땅에 있다가 점프 없이 공중이 되면, 몸 한가운데 아래 max_step_height 안에 바닥이 있는지 보고 그 높이로 붙인다.
## Godot 바닥 붙기(floor_snap)는 벗어나는 계단 단의 앞 모서리에 몸 테두리가 먼저 닿아 그 면을 45도 넘는 벽으로 읽고 포기한다.
## 몸 한가운데는 이미 아래 단 위에 있어 모서리에 걸리지 않는다.
func _step_down(was_on_floor: bool) -> void:
	if not was_on_floor or is_on_floor() or velocity.y > 0.0 or max_step_height <= 0.0:
		return
	_step_down_ray.force_raycast_update()
	if not _step_down_ray.is_colliding():
		return
	if _step_down_ray.get_collision_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	global_position.y = _step_down_ray.get_collision_point().y
	velocity.y = 0.0
	apply_floor_snap()


## 몸으로 물리 물건(RigidBody3D)을 민다. CharacterBody3D는 기본으로 물건을 벽처럼 여겨 밀지 않으므로,
## 부딪힌 방향(수평)으로 물건이 내 속도만큼 움직이도록 모자란 만큼만 충격을 준다 (무게만큼 힘이 든다).
func _push_bodies(move_velocity: Vector3) -> void:
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(i)
		var body := collision.get_collider() as RigidBody3D
		if body == null:
			continue
		var push_dir: Vector3 = -collision.get_normal()
		push_dir.y = 0.0
		if push_dir.length_squared() < 0.0001:
			continue
		push_dir = push_dir.normalized()
		var my_speed: float = maxf(Vector3(move_velocity.x, 0.0, move_velocity.z).dot(push_dir), 0.0)
		var missing: float = my_speed - body.linear_velocity.dot(push_dir)
		if missing > 0.0:
			body.apply_impulse(push_dir * missing * body.mass, collision.get_position() - body.global_position)


func _smooth_step(was_on_floor: bool, y_before: float) -> void:
	if not (was_on_floor and is_on_floor()):
		return
	var dy: float = global_position.y - y_before
	# 한 칸 내려감 (가장 가파른 45도 비탈을 달려 내려가도 한 프레임 0.092m라 비탈은 해당 안 됨, 가장 낮은 계단 단 0.1m는 해당).
	if dy < -STAIR_DOWN_MIN:
		_stair_timer = stair_slow_time
		_stair_factor = stair_down_speed_factor
	if absf(dy) > STEP_SMOOTH_MIN:
		_head.position.y -= dy


## 막 착지했으면 떨어진 높이만큼 소음을 내고 무릎을 굽힌다.
func _update_landing(fall_speed: float) -> void:
	var on_floor: bool = is_on_floor()
	if on_floor and not _was_on_floor and fall_speed >= min_land_fall_speed:
		_emit_noise(_land_noise_radius(fall_speed))
		_start_land_dip(fall_speed)
		_start_land_stop(fall_speed)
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
## 높은 곳에서 떨어지면 착지 감속을 건다: 높이에 따라 깊이와 가장 느려지기까지 시간을 정한다.
func _start_land_stop(fall_speed: float) -> void:
	var gravity: float = get_gravity().length()
	if gravity <= 0.0:
		return
	var fall_height: float = fall_speed * fall_speed / (2.0 * gravity)
	if fall_height < land_stop_min_height:
		return
	var ratio: float = clampf(inverse_lerp(land_stop_min_height, land_stop_full_height, fall_height), 0.0, 1.0)
	_land_slow_peak = maxf(lerpf(land_stop_min_time, land_stop_max_time, ratio), 0.01)
	_land_slow_depth = 1.0 - lerpf(land_stop_keep_ratio, 0.0, ratio)
	_land_slow_speed = Vector2(velocity.x, velocity.z).length()
	_land_slow_time = 0.0


## 착지 감속의 속도 한도(m/s). 꺼져 있으면 -1. 한도 = 착지 속도 x (1 - 깊이 x f), f = (t/T)e^(1 - t/T):
## 0에서 시작해 T초에 1(가장 느림)이 되고 부드럽게 0으로 돌아오는 스프링 모양. 6T가 지나면 끈다.
func _update_land_slow(delta: float) -> float:
	if _land_slow_time < 0.0:
		return -1.0
	_land_slow_time += delta
	var x: float = _land_slow_time / _land_slow_peak
	if x > 6.0:
		_land_slow_time = -1.0
		return -1.0
	return _land_slow_speed * (1.0 - _land_slow_depth * x * exp(1.0 - x))


func _land_slow_blocks_jump() -> bool:
	return _land_slow_time >= 0.0 and _land_slow_time < 2.7 * _land_slow_peak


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
	var target_sharpness: float = 0.0
	var target_nod: float = 0.0
	var interval: float = walk_step_interval
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var moving: bool = is_on_floor() and speed >= 0.5
	if moving:
		var state_speed: float = walk_speed
		target_amplitude = Vector3(walk_bob_side, walk_bob_vertical, deg_to_rad(walk_bob_roll_degrees))
		target_nod = walk_step_nod_degrees
		if is_crouching:
			interval = crouch_step_interval
			state_speed = crouch_speed
			target_amplitude = Vector3(crouch_bob_side, crouch_bob_vertical, deg_to_rad(crouch_bob_roll_degrees))
			target_nod = crouch_step_nod_degrees
		elif is_sprinting:
			interval = sprint_step_interval
			state_speed = sprint_speed
			target_amplitude = Vector3(sprint_bob_side, sprint_bob_vertical, deg_to_rad(sprint_bob_roll_degrees))
			target_sharpness = sprint_bob_sharpness
			target_nod = sprint_step_nod_degrees
		var speed_ratio: float = clampf(speed / state_speed, 0.0, 1.0) if state_speed > 0.0 else 1.0
		target_amplitude *= speed_ratio
		target_nod *= speed_ratio
		if not _was_bobbing:
			_bob_phase = 0.0
	_was_bobbing = moving
	_bob_amplitude = _bob_amplitude.lerp(target_amplitude, clampf(bob_smooth_speed * delta, 0.0, 1.0))
	_bob_sharpness = lerpf(_bob_sharpness, target_sharpness, clampf(bob_smooth_speed * delta, 0.0, 1.0))
	_step_nod = lerpf(_step_nod, deg_to_rad(target_nod), clampf(bob_smooth_speed * delta, 0.0, 1.0))
	# 진행도가 정수일 때(한 걸음 순간) 가장 낮다. 옆과 롤은 두 걸음에 한 번 오가고, 옆으로 쏠리는 쪽으로 기운다.
	var side: float = sin(PI * _bob_phase)
	# 위아래: 부드러운 물결(-cos)과 발 구르기(2|sin| - 1, 가장 낮은 곳이 V자)를 섞는다. 둘 다 -1 ~ 1, 한 걸음 순간 -1.
	var wave: float = lerpf(-cos(TAU * _bob_phase), 2.0 * absf(side) - 1.0, _bob_sharpness)
	var offset := Vector3(_bob_amplitude.x * side, _bob_amplitude.y * wave, 0.0)
	# 옆걸음 기울기: 실제로 옆으로 움직이는 속도를 따라가서, 벽에 막혀 못 움직이면 기울지 않는다.
	var sideways: float = global_basis.x.dot(velocity) / walk_speed if walk_speed > 0.0 else 0.0
	sideways = clampf(sideways, -STRAFE_TILT_MAX, STRAFE_TILT_MAX)
	strafe_tilt = lerpf(strafe_tilt, sideways, 1.0 - exp(-strafe_tilt_speed * delta))
	var breath: Vector2 = _update_breath(delta, moving and is_sprinting)
	_camera_shake.set_movement(offset, -_bob_amplitude.z * side - deg_to_rad(strafe_roll_degrees) * strafe_tilt + _brake_tilt.y,
			_brake_tilt.x - _step_nod * cos(TAU * (_bob_phase - step_nod_lag)) + breath.x, breath.y)
	if moving:
		_bob_phase += delta / interval


## 웅크리기. 바닥에서는 머리 쪽을 줄이고(눈높이가 천천히 내려감), 공중에서는 다리를 접어 발 쪽을 줄인다
## (몸을 줄어든 만큼 올리고 Head를 같은 만큼 내려 카메라가 점프 궤적 그대로 간다. 발이 높아져 더 높은 곳에 올라설 수 있다).
## 바닥에서 Ctrl을 뗐는데 다 일어설 수 없으면 천장 아래 headroom_margin까지 허리를 편다 (천장이 낮아지면 다시 숙인다).
func _update_crouch(delta: float) -> void:
	var wants_crouch: bool = Input.is_action_pressed("crouch") and not _input_blocked()
	# 서 있는 몸이 들어가지 않는 곳(난간 위와 위층 바닥 사이 등)에 서면 저절로 웅크려 남은 공간에 맞춘다. 공간이 생기면 아래에서 다시 일어선다.
	if not is_crouching and is_on_floor() and not _can_stand():
		is_crouching = true
		_set_crouch_height(crouch_height)
		_fit_to_ceiling()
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


## 걷기 속도(m/s)를 바꾼다 (콘솔 player.speed). 달리기, 웅크려 걷기는 처음 비율대로 함께 바뀐다. 노클립 속도도 같은 비율.
func set_walk_speed(speed: float) -> void:
	var ratio: float = speed / maxf(_base_walk_speed, 0.001)
	walk_speed = speed
	sprint_speed = _base_sprint_speed * ratio
	crouch_speed = _base_crouch_speed * ratio


## 처음 걷기 속도 (콘솔 player.speed reset).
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


## 급정거 쏠림: 이번 프레임의 수평 속도 변화(세계 방향)를 몸 기준 앞/오른쪽으로 나눠 감속 세기를 재고,
## 가던 방향으로 쏠릴 목표 각도를 정해 덜 감쇠된 스프링으로 따라간다. 감속이 끝나면 목표가 0이 되어 살짝 넘어갔다 돌아온다.
## 속도가 줄어드는 동안만, 땅에서만 쏠린다. 마우스로 몸을 돌려도 세계 방향 속도는 그대로라 쏠리지 않는다.
func _update_brake_tilt(delta: float, before: Vector3, after: Vector3) -> void:
	var target := Vector2.ZERO
	if is_on_floor() and after.length() < before.length() and deceleration > 0.0:
		var drop: Vector3 = (before - after) / (deceleration * delta)
		var ratio := Vector2(drop.dot(-global_transform.basis.z), drop.dot(global_transform.basis.x)).limit_length(1.0)
		target = -deg_to_rad(brake_pitch_max_degrees) * ratio
	var w: float = brake_spring_speed
	_brake_tilt_velocity += (w * w * (target - _brake_tilt) - 2.0 * brake_spring_damping * w * _brake_tilt_velocity) * delta
	_brake_tilt += _brake_tilt_velocity * delta


## 호흡: 달리는 동안 숨이 차오르고(breath_build_time), 아니면 가라앉는다(breath_recover_time).
## 숨 찬 정도로 박자와 크기를 섞어 시선 각도(라디안, x 위아래, y 좌우)를 돌려준다.
func _update_breath(delta: float, sprinting: bool) -> Vector2:
	if sprinting:
		exertion = minf(exertion + delta / maxf(breath_build_time, 0.01), 1.0)
	else:
		exertion = maxf(exertion - delta / maxf(breath_recover_time, 0.01), 0.0)
	_breath_phase = fmod(_breath_phase + delta / lerpf(breath_calm_period, breath_tired_period, exertion), 2.0)
	var pitch: float = deg_to_rad(lerpf(breath_calm_pitch_degrees, breath_tired_pitch_degrees, exertion)) * sin(TAU * _breath_phase)
	var yaw: float = deg_to_rad(lerpf(breath_calm_yaw_degrees, breath_tired_yaw_degrees, exertion)) * sin(PI * _breath_phase)
	return Vector2(pitch, yaw)
