@tool
class_name Door
extends Node3D
## 문틀과 문짝 세트. 이 노드를 벽 구멍 한가운데 바닥에 놓고 구멍 크기(opening_width, opening_height)와 벽 두께(wall_depth)를 넣는다.
## 로컬 X = 구멍 너비 방향(경첩은 -X 쪽), 로컬 Z = 문이 열리는 쪽. 문틀(기둥, 가로대, 닫힌 문이 기대는 턱)과 문짝, 경첩을 그 크기로 만든다.
## 문짝(Panel, RigidBody3D)은 HingeJoint3D(Godot 기본)로 0 ~ open_angle_degrees만 돈다. 몸으로 밀거나 F로 잡아 끌어서 연다 (Carry, grab_only 그룹).
## F를 짧게 누르면(toggle) 경첩 모터로 열리거나 닫힌다. 완전히 닫히면 걸쇠가 걸려 고정된다(freeze, 밀어도 안 열림).
## 도어클로저가 있는 문(closer_preload > 0, 철문)은 열려 있는 동안 늘 닫히는 쪽으로 당겨진다 (스프링 + 유압 빠르기 한계).
## 움직이는 빠르기만큼 소음을 내고, 쾅 닫히면 세기만큼 큰 소음을 낸다 (DoorStats).

const GRAB_ONLY_GROUP: StringName = &"grab_only"
## 모터 목표 속도의 부호 (+면 여는 쪽). 시험으로 정한다.
const MOTOR_SIGN: float = 1.0
## 손잡이 자리: 경첩 반대쪽 끝에서 안쪽으로(m), 바닥에서 높이(m).
const HANDLE_INSET: float = 0.08
const HANDLE_HEIGHT: float = 1.0
## 경첩 핀이 벽면보다 바깥으로 나온 거리(m). 문짝 앞면도 여기 맞춘다.
const HINGE_OUT: float = 0.005

@export var stats: DoorStats
## 벽 구멍 너비, 높이, 벽 두께(m).
@export var opening_width: float = 1.0:
	set(value):
		opening_width = value
		_rebuild_if_ready()
@export var opening_height: float = 2.2:
	set(value):
		opening_height = value
		_rebuild_if_ready()
@export var wall_depth: float = 0.3:
	set(value):
		wall_depth = value
		_rebuild_if_ready()
## 처음에 걸쇠가 걸린 채(닫힘) 시작한다.
@export var start_latched: bool = true

var latched: bool = false

var _closed_transform: Transform3D = Transform3D.IDENTITY
var _prev_angle: float = 0.0
var _prev_speed: float = 0.0
var _creak_timer: float = 0.0
var _relatch_timer: float = 0.0
var _panel_width: float = 0.9
## 걸쇠를 푼 뒤 걸쇠 각도의 3배 넘게 한 번 열려야 다시 걸린다 (닫힌 채로 바로 다시 걸리지 않게).
var _armed: bool = false
## Carry가 잡고 있으면 true (모터를 멈춘다. 도어클로저는 계속 당긴다).
var held: bool = false:
	set(value):
		held = value
		if value:
			stop_drive()
			_blocked_closing = false
## 모터로 가는 목표 각도(라디안, 음수면 모터 꺼짐)와 빠르기.
var _drive_target: float = -1.0
var _drive_speed: float = 0.0
var _drive_time: float = 0.0
var _block_timer: float = 0.0
## 닫다가 막혀 멈췄으면 true (다음 F는 열기). 다시 움직이거나 잡으면 지운다.
var _blocked_closing: bool = false

@onready var _panel: RigidBody3D = $Panel
@onready var _joint: HingeJoint3D = $HingeJoint3D
@onready var _frame: StaticBody3D = $Frame


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	_panel.add_to_group(GRAB_ONLY_GROUP)
	_panel.contact_monitor = true
	_panel.max_contacts_reported = 4
	_panel.body_entered.connect(_on_panel_body_entered)
	if stats:
		_panel.mass = stats.mass
		_panel.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		_panel.angular_damp = stats.hinge_damp
		var material := PhysicsMaterial.new()
		material.bounce = stats.bounce
		material.friction = stats.friction
		_panel.physics_material_override = material
		_joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		_joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, 0.0)
		_joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(stats.open_angle_degrees))
	# 문짝 자리를 바꾼 뒤 경첩을 다시 잇는다.
	_joint.node_a = NodePath()
	_joint.node_a = _joint.get_path_to(_panel)
	_closed_transform = _panel.global_transform
	if start_latched:
		_set_latched(true)


func _rebuild_if_ready() -> void:
	if is_node_ready():
		_build()


## 문틀 조각과 문짝 크기, 경첩 자리를 구멍 크기에 맞춘다. 에디터에서도 보이게 만든다 (조각은 저장하지 않음).
func _build() -> void:
	var t: float = stats.thickness if stats else 0.04
	var jamb: float = stats.frame_thickness if stats else 0.05
	var gap: float = stats.frame_gap if stats else 0.01
	var stop: float = stats.stop_size if stats else 0.02
	var half_w: float = opening_width * 0.5
	var half_d: float = wall_depth * 0.5
	for child: Node in _frame.get_children():
		child.free()
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = stats.color if stats else Color(0.42, 0.3, 0.2)
	frame_material.metallic = stats.metallic if stats else 0.0
	frame_material.roughness = 0.7
	($Panel/MeshInstance3D as MeshInstance3D).material_override = frame_material
	# 기둥 둘, 가로대.
	_add_piece(Vector3(jamb, opening_height, wall_depth), Vector3(-half_w + jamb * 0.5, opening_height * 0.5, 0.0), frame_material)
	_add_piece(Vector3(jamb, opening_height, wall_depth), Vector3(half_w - jamb * 0.5, opening_height * 0.5, 0.0), frame_material)
	_add_piece(Vector3(opening_width, jamb, wall_depth), Vector3(0.0, opening_height - jamb * 0.5, 0.0), frame_material)
	# 문짝: 앞면(여는 쪽)이 벽면보다 HINGE_OUT만큼 바깥. 턱은 문짝 뒤(-Z)에 붙어 닫힌 문이 기댄다.
	# 실제 문처럼 경첩 핀이 벽면 바깥에 있어야 90°를 넘겨 열 때 문짝 뒤 모서리가 문틀 기둥을 파고들지 않는다.
	var panel_z: float = half_d + HINGE_OUT - t * 0.5
	var stop_z: float = panel_z - t * 0.5 - stop * 0.5 - 0.002
	var inner_w: float = opening_width - jamb * 2.0
	var inner_h: float = opening_height - jamb
	_add_piece(Vector3(stop, inner_h, stop), Vector3(-half_w + jamb + stop * 0.5, inner_h * 0.5, stop_z), frame_material)
	_add_piece(Vector3(stop, inner_h, stop), Vector3(half_w - jamb - stop * 0.5, inner_h * 0.5, stop_z), frame_material)
	_add_piece(Vector3(inner_w, stop, stop), Vector3(0.0, inner_h - stop * 0.5, stop_z), frame_material)
	var panel_w: float = inner_w - gap * 2.0
	var panel_h: float = inner_h - gap - 0.05
	_panel_width = panel_w
	var box := BoxShape3D.new()
	box.size = Vector3(panel_w, panel_h, t)
	($Panel/CollisionShape3D as CollisionShape3D).shape = box
	var mesh := BoxMesh.new()
	mesh.size = box.size
	($Panel/MeshInstance3D as MeshInstance3D).mesh = mesh
	# 경첩은 문짝의 -X 끝, 여는 쪽 면 모서리 (벽면에서 HINGE_OUT 바깥).
	var hinge := Vector3(-half_w + jamb + gap, 0.0, panel_z + t * 0.5)
	_panel.transform = Transform3D(Basis.IDENTITY, Vector3(hinge.x + panel_w * 0.5, 0.05 + panel_h * 0.5, panel_z))
	_joint.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(hinge.x, opening_height * 0.5, hinge.z))
	_build_handles(panel_w, panel_h, t)


## 문짝 양쪽 면에 레버 손잡이(둥근 받침, 목, 경첩 쪽으로 뻗은 막대)를 단다. 경첩 반대쪽 끝에서 HANDLE_INSET 안쪽, 바닥에서 HANDLE_HEIGHT.
func _build_handles(panel_w: float, panel_h: float, t: float) -> void:
	var old: Node = _panel.get_node_or_null("Handles")
	if old:
		_panel.remove_child(old)
		old.free()
	var handles := Node3D.new()
	handles.name = "Handles"
	_panel.add_child(handles)
	var material := StandardMaterial3D.new()
	material.albedo_color = stats.handle_color if stats else Color(0.25, 0.25, 0.27)
	material.metallic = 0.8
	material.roughness = 0.4
	var x: float = panel_w * 0.5 - HANDLE_INSET
	var y: float = HANDLE_HEIGHT - (0.05 + panel_h * 0.5)
	for side: float in [1.0, -1.0]:
		var face: float = side * t * 0.5
		var rose := CylinderMesh.new()
		rose.top_radius = 0.028
		rose.bottom_radius = 0.028
		rose.height = 0.01
		rose.radial_segments = 8
		_add_handle_part(handles, rose, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, face + side * 0.005)), material)
		var neck := CylinderMesh.new()
		neck.top_radius = 0.008
		neck.bottom_radius = 0.008
		neck.height = 0.045
		neck.radial_segments = 6
		_add_handle_part(handles, neck, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, face + side * 0.0275)), material)
		var lever := BoxMesh.new()
		lever.size = Vector3(0.12, 0.018, 0.018)
		_add_handle_part(handles, lever, Transform3D(Basis.IDENTITY, Vector3(x - 0.05, y, face + side * 0.05)), material)


func _add_handle_part(parent: Node3D, mesh: Mesh, xform: Transform3D, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = xform
	part.material_override = material
	parent.add_child(part)


func _add_piece(size: Vector3, center: Vector3, material: Material) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	_frame.add_child(shape)
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.position = center
	mesh_node.material_override = material
	_frame.add_child(mesh_node)


## 닫힌 자리에서 열린 각도(라디안, 0 ~ 열림 한계).
func open_angle() -> float:
	var x: Vector3 = _panel.global_basis.x
	x.y = 0.0
	var closed_x: Vector3 = _closed_transform.basis.x
	closed_x.y = 0.0
	return absf(closed_x.normalized().signed_angle_to(x.normalized(), Vector3.UP))


## 걸쇠를 푼다 (잡거나 열기 전에). 걸려 있지 않으면 아무것도 하지 않는다.
func unlatch() -> void:
	if not latched:
		return
	_set_latched(false)
	_relatch_timer = stats.relatch_delay if stats else 0.5


## 지금 F를 짧게 누르면 열리는지(true) 닫히는지(false). 안내 글자가 쓴다.
func toggle_opens() -> bool:
	var opening: bool = _drive_target > 0.0
	var closing: bool = _drive_target == 0.0
	return latched or closing or _blocked_closing or (not opening and open_angle() < deg_to_rad(10.0))


## F 짧게: 닫혀 있으면 열고, 열려 있으면 닫는다 (모터가 여는 중이면 닫고, 닫는 중이면 연다).
func toggle() -> void:
	if toggle_opens():
		open_door()
	else:
		close_door(stats.motor_speed if stats else 4.0)
	if stats and stats.toggle_noise_radius > 0.0:
		NoiseBus.emit_noise(_panel.global_position, stats.toggle_noise_radius, _panel)


func open_door() -> void:
	unlatch()
	_drive_to(deg_to_rad(stats.toggle_open_degrees if stats else 90.0), stats.motor_speed if stats else 1.5)


func close_door(speed: float) -> void:
	if latched:
		return
	_drive_to(0.0, speed)


func stop_drive() -> void:
	_drive_target = -1.0
	if is_node_ready():
		_joint.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, false)


## 무언가에 막혀 모터를 끄고 그 자리에 세운다. 닫다가 막혔으면 다음 F는 열기다.
func _stop_blocked() -> void:
	_blocked_closing = _drive_target == 0.0
	stop_drive()
	_panel.angular_velocity = Vector3.ZERO
	_panel.linear_velocity = Vector3.ZERO


func _drive_to(target: float, speed: float) -> void:
	_blocked_closing = false
	_drive_target = target
	_drive_speed = speed
	_drive_time = 0.0
	_block_timer = 0.0
	_panel.sleeping = false


## 모터: 목표 각도 쪽으로 _drive_speed로 돌고, 목표 soft_degrees 앞부터 soft_speed까지 느려진다.
## 열기는 목표 2도 앞에서 멈추고, 닫기는 걸쇠가 걸리면 멈춘다. 무언가에 막혀 제대로 돌지 못하면 모터를 끈다 (물리 문).
func _update_drive(angle: float, delta: float) -> void:
	if _drive_target < 0.0:
		return
	var diff: float = _drive_target - angle
	if _drive_target > 0.0 and diff < deg_to_rad(2.0):
		stop_drive()
		# 다 열린 자리에 멈춰 세운다 (남은 빠르기로 끝까지 튕겨 가지 않게).
		_panel.angular_velocity = Vector3.ZERO
		_panel.linear_velocity = Vector3.ZERO
		return
	var soft: float = deg_to_rad(stats.soft_degrees)
	var speed: float = _drive_speed
	if absf(diff) < soft:
		speed = minf(speed, lerpf(stats.soft_speed, _drive_speed, absf(diff) / soft))
	_drive_time += delta
	# 바로 앞(1도)에 무거운 것이 있으면 멈추고, 그보다 먼 앞(빠르기 x block_lookahead_time)에 있으면 끝 구간 빠르기로 줄여 다가간다 (닿을 듯 멈춤, 밀어내지 않음).
	if _heavy_ahead(signf(diff) * deg_to_rad(1.0)):
		_stop_blocked()
		return
	if _heavy_ahead(signf(diff) * (maxf(speed, absf(_panel.angular_velocity.y)) * stats.block_lookahead_time + deg_to_rad(1.0))):
		speed = minf(speed, stats.soft_speed)
	if _drive_time > 0.1 and absf(_panel.angular_velocity.y) < speed * stats.block_speed_ratio:
		_block_timer += delta
		if _block_timer >= stats.block_time:
			_stop_blocked()
			return
	else:
		_block_timer = 0.0
	_joint.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
	_joint.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, signf(diff) * speed * MOTOR_SIGN)
	_joint.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, stats.motor_max_impulse if stats else 40.0)
	_panel.sleeping = false


## 문짝을 경첩 축으로 step(라디안, +면 여는 쪽)만큼 더 돌린 자리에 무거운 물건이나 캐릭터가 있으면 true.
func _heavy_ahead(step: float) -> bool:
	var shape_node: CollisionShape3D = _panel.get_node("CollisionShape3D")
	var hinge: Vector3 = _joint.global_position
	var turn := Transform3D(Basis(Vector3.UP, -step), Vector3.ZERO)
	var moved: Transform3D = Transform3D(Basis.IDENTITY, hinge) * turn * Transform3D(Basis.IDENTITY, -hinge) * shape_node.global_transform
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape_node.shape
	query.transform = moved
	query.exclude = [_panel.get_rid(), _frame.get_rid()]
	for hit: Dictionary in _panel.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var body: Object = hit.get("collider")
		if body is CharacterBody3D or (body is RigidBody3D and (body as RigidBody3D).mass >= stats.block_mass):
			return true
	return false


## 모터로 움직이다 무거운 물건(block_mass 이상)이나 캐릭터에 닿으면 모터를 끄고 그 자리에 세운다 (물리 문으로 돌아감).
func _on_panel_body_entered(body: Node) -> void:
	if _drive_target < 0.0 or stats == null:
		return
	var heavy: bool = body is CharacterBody3D or (body is RigidBody3D and (body as RigidBody3D).mass >= stats.block_mass)
	if not heavy:
		return
	_stop_blocked()


## 도어클로저: 모터로 움직이지 않는 동안 닫히는 쪽(+Y 회전, 여는 쪽은 -Y)으로 당긴다.
## 힘 = (예압 + 스프링 x 각도) x (1 - 닫히는 빠르기 / 최대 빠르기): 빠를수록 줄고, 최대를 넘으면 거꾸로 붙잡는다.
func _apply_closer(angle: float) -> void:
	if stats.closer_preload <= 0.0 or _drive_target >= 0.0:
		return
	var closing_speed: float = _panel.angular_velocity.y
	var pull: float = stats.closer_preload + stats.closer_spring * angle
	var factor: float = clampf(1.0 - closing_speed / maxf(stats.closer_max_speed, 0.001), -2.0, 1.0)
	_panel.apply_torque(Vector3.UP * pull * factor)


## 경첩 기준 회전 속도 speed(rad/s, +면 여는 쪽)가 되도록 문짝 끝을 민다.
func push_open(speed: float) -> void:
	var width: float = _panel_width
	var inertia: float = _panel.mass * width * width / 3.0
	var lever: float = width * 0.9
	_panel.sleeping = false
	_panel.apply_impulse(_panel.global_basis.z * (speed * inertia / lever), _panel.global_basis.x * width * 0.4)


func _set_latched(value: bool) -> void:
	latched = value
	_armed = false
	if value:
		stop_drive()
	if value:
		_panel.global_transform = _closed_transform
		_panel.linear_velocity = Vector3.ZERO
		_panel.angular_velocity = Vector3.ZERO
	_panel.freeze = value
	_panel.sleeping = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or stats == null or latched:
		return
	var angle: float = open_angle()
	var speed: float = absf(_panel.angular_velocity.y)
	_creak_timer = maxf(_creak_timer - delta, 0.0)
	_relatch_timer = maxf(_relatch_timer - delta, 0.0)
	var slam_angle: float = deg_to_rad(stats.slam_angle_degrees)
	var closing: bool = angle < _prev_angle
	var driving: bool = _drive_target >= 0.0
	if driving:
		pass
	elif angle <= slam_angle and _prev_angle > slam_angle and _prev_speed >= stats.slam_min_speed:
		var slam_radius: float = stats.slam_max_radius * minf(_prev_speed / maxf(stats.slam_full_speed, 0.001), 1.0)
		NoiseBus.emit_noise(_panel.global_position, slam_radius, _panel)
		_creak_timer = stats.creak_interval
	elif speed >= stats.creak_min_speed and _creak_timer <= 0.0 and not (closing and angle <= slam_angle):
		_creak_timer = stats.creak_interval
		var radius: float = stats.creak_max_radius * minf(speed / maxf(stats.creak_full_speed, 0.001), 1.0)
		NoiseBus.emit_noise(_panel.global_position, radius, _panel)
	_prev_angle = angle
	_prev_speed = speed
	_update_drive(angle, delta)
	_apply_closer(angle)
	var latch_angle: float = deg_to_rad(stats.latch_angle_degrees)
	if angle > latch_angle * 3.0:
		_armed = true
	# 다 닫혔거나(latch_angle), 빠르게(slam_latch_speed 이상) 닫히며 쾅 닫힘 범위(slam_angle) 안에 들어오면 걸쇠가 걸린다 (문틀에 튕기기 전에 잡는다).
	# 모터로 닫거나 천천히 닫히면(도어클로저) latch_angle까지 실제로 다가가서 걸려 끝에 확 건너뛰지 않는다.
	if _armed and _relatch_timer <= 0.0 and (angle <= latch_angle or (closing and not driving and angle <= slam_angle and speed >= stats.slam_latch_speed)):
		_set_latched(true)
