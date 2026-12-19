class_name Carry
extends Node
## 물리 물건 들기, 돌리기, 던지기. 맵의 어떤 RigidBody3D든 따로 코드 없이 된다 (carry_max_mass 이하, freeze 아닌 것).
## F(interact)를 carry_hold_time초 동안 누르고 있으면 화면 가운데(AimRay)가 가리킨 물건을 든다.
## 든 물건은 있던 자리에서 살짝(pick_lift) 떠서, 그 거리와 높이를 지킨 채 시선을 따라온다. 마우스 휠로 거리를 당기고 민다 (물리 속도로 끌어당겨 벽은 뚫지 않는다). 몸과는 부딪히지 않는다.
## 들고 있을 때: F 한 번 -> 내려놓기, 마우스 왼쪽(fire) -> 던지기, 오른쪽(aim)을 누른 채 마우스 이동 -> 돌리기(시점은 그대로).
## 너무 멀어지면(벽에 걸림) 저절로 놓는다.
## grab_only 그룹 물건(문짝 등, 무게 제한 없음)은 들지 않고 잡기만 한다: 잡은 자리가 시선 앞 같은 거리를 따라오도록 그 자리에 힘을 준다 (던지기, 돌리기 없음).
## 물건에 is_held 속성이 있으면(PhysicsProp) 들고 있는 동안 true로 둔다. PropStats가 있으면 hold_distance를 쓴다.

## 들 수 있는 물건이 이 거리(m) 안, 시선에서 near_angle_degrees 안에 보이면(벽에 안 가림) 화면 가운데에 점을 띄운다.
@export var near_distance: float = 2.0
@export var near_angle_degrees: float = 10.0
## F를 누르고 있어야 하는 시간(초).
@export var carry_hold_time: float = 0.3
## 이보다 무거운 물건(kg)은 들지 못한다.
@export var carry_max_mass: float = 40.0
## 들고 있으면 이동 빠르기 배율 = 1 - (무게 / carry_max_mass) x 이 값. 최대 무게면 이만큼 느려진다 (문 잡기는 그대로).
@export var carry_slow_max: float = 0.8
## 데이터가 없는 물건의 가장 가까운 거리 = 물건 반지름(충돌 모양 크기) + 이 값(m). 데이터가 있으면 PropStats.hold_distance.
@export var hold_margin: float = 0.25
## 들 때 물건이 있던 자리에서 이만큼(m) 위로 띄운다. 거리는 들 때 카메라와 물건 사이 거리 그대로 (가장 가까운 거리 ~ near_distance).
@export var pick_lift: float = 0.15
## 마우스 휠 한 칸에 당기거나 미는 거리(m). 휠 위(carry_farther) 멀게, 휠 아래(carry_closer) 가깝게.
@export var wheel_step: float = 0.15
## 든 물건을 자리로 끌어당기는 세기(1/초). 무게감: 따라오는 최대 속도 = carry_speed_strength / 무게 (follow_max_speed까지),
## 속도를 바꾸는 가속도 = carry_force / 무게 (m/s², 가벼운 물건은 바로 따라온다). 무거울수록 시선을 휘두르면 뒤처져 따라온다.
@export var follow_gain: float = 15.0
@export var follow_max_speed: float = 12.0
@export var carry_speed_strength: float = 60.0
@export var carry_force: float = 300.0
## 든 물건을 목표 방향으로 돌리는 세기(1/초). 최대 회전 속도(라디안/초) = turn_strength / 무게, turn_max_speed까지.
@export var turn_gain: float = 15.0
@export var turn_max_speed: float = 20.0
@export var turn_strength: float = 40.0
## 든 물건이 자리에서 이만큼(m) 넘게 떨어지면 놓는다.
@export var drop_distance: float = 3.0
## 돌리기: 마우스 1픽셀당 라디안.
@export var rotate_sensitivity: float = 0.005
## 돌리기 목표가 실제 물건 방향보다 이만큼(도) 넘게 앞서지 못한다. 넘으면 짧은 쪽으로 거꾸로 돌기 때문이다.
@export var rotate_max_lead_degrees: float = 60.0
## 돌리던 마우스가 이만큼(초) 멈추면 물건도 그 자리에서 멈춘다.
@export var rotate_stop_time: float = 0.05
## 던지는 속도(m/s) = throw_strength / 무게, throw_max_speed까지. 빠를수록 throw_up_speed만큼 살짝 위로, throw_spin만큼 돈다.
@export var throw_strength: float = 40.0
@export var throw_max_speed: float = 12.0
@export var throw_up_speed: float = 1.5
@export var throw_spin: float = 8.0
## 던질 때 회전 축을 앞으로 구르는 축에서 무작위로 이만큼(0~1) 비튼다. 실제로 던질 때처럼 조금씩 다르게 돈다.
@export var throw_spin_wobble: float = 0.5
## 잡기(grab_only): 잡은 자리가 따라오는 최대 속도(m/s), 그 자리가 이만큼(m) 넘게 떨어지면 놓는다.
@export var grab_max_speed: float = 4.0
@export var grab_drop_distance: float = 1.2
@export var aim_ray_path: NodePath = ^"../Head/CameraShake/Camera3D/AimRay"
@export var progress_bar_path: NodePath = ^"../Hud/CarryProgress"
@export var center_dot_path: NodePath = ^"../Hud/CenterDot"
## 문을 바라볼 때 뜨는 안내 (F) 열기 / F) 닫기, 번역 키).
@export var prompt_path: NodePath = ^"../Hud/InteractPrompt"

var held: RigidBody3D = null

var _hold_time: float = 0.0
var _target: RigidBody3D = null
var _hold_distance: float = 1.0
## _find_contacts가 찾은 면 방향들과 그쪽으로 들어갈 수 있는 가장 빠른 속도 (프레임마다 새로 채움).
var _contact_normals: PackedVector3Array = []
var _contact_limits: PackedFloat32Array = []
## 맞닿은 움직이는 물리 물건 (벽이면 null).
var _contact_bodies: Array[RigidBody3D] = []
## 시선 앞 자리에서 위로 더하는 높이(m). 들 때 물건이 있던 높이 + pick_lift를 지키려고 구한다.
var _hold_lift: float = 0.0
## 든 물건의 방향 (몸 기준). 몸을 돌려도 몸 기준으로 그대로 유지한다.
var _hold_basis: Basis = Basis.IDENTITY
var _held_gravity_scale: float = 1.0
## 잡기 모드(grab_only)이면 true. 잡은 자리 (물건 기준).
var _grabbing: bool = false
var _press_valid: bool = false
var _grab_local: Vector3 = Vector3.ZERO
## 돌리기 마우스 입력이 rotate_stop_time초 동안 없으면 목표를 지금 방향으로 맞춰 바로 멈춘다 (프레임이 낮아 입력이 띄엄띄엄 와도 끊기지 않게 짧게 기다림).
var _rotated_now: bool = false
var _was_rotating: bool = false
var _rotate_idle: float = 0.0

@onready var _player: CharacterBody3D = get_parent() as CharacterBody3D
@onready var _aim_ray: RayCast3D = get_node(aim_ray_path) as RayCast3D
@onready var _camera: Camera3D = _aim_ray.get_parent() as Camera3D
@onready var _progress: ProgressBar = get_node(progress_bar_path) as ProgressBar
@onready var _center_dot: Control = get_node(center_dot_path) as Control
@onready var _prompt: Label = get_node(prompt_path) as Label


func _ready() -> void:
	_aim_ray.add_exception(_player)
	_progress.visible = false
	_center_dot.visible = false
	_prompt.visible = false


## 들고 있는 동안 오른쪽 버튼을 누른 채 마우스를 움직이면 물건을 돌리고, 시점 회전(Player)으로 넘기지 않는다.
func _unhandled_input(event: InputEvent) -> void:
	if held == null or _grabbing or _blocked():
		return
	if event is InputEventMouseMotion and Input.is_action_pressed(&"aim"):
		_rotate_held((event as InputEventMouseMotion).relative)
		_rotated_now = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"carry_farther") or event.is_action_pressed(&"carry_closer"):
		var step: float = wheel_step if event.is_action_pressed(&"carry_farther") else -wheel_step
		_hold_distance = clampf(_hold_distance + step, _hold_distance_of(held), near_distance)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var blocked: bool = _blocked()
	if held:
		if not is_instance_valid(held):
			held = null
			_set_player_speed_factor(1.0)
		elif not blocked and Input.is_action_just_pressed(&"interact"):
			drop()
		elif not blocked and not _grabbing and Input.is_action_just_pressed(&"fire"):
			throw()
		else:
			_follow(delta)
		_set_progress(0.0)
		_center_dot.visible = false
		_prompt.visible = false
		return
	_center_dot.visible = _target != null or _has_near_item()
	_update_pick(not blocked and Input.is_action_pressed(&"interact"), not blocked and Input.is_action_just_pressed(&"interact"), delta)
	_update_prompt()


## 바라보는 것이 문이면 다음 F가 열지 닫을지 안내한다.
func _update_prompt() -> void:
	var door := _target.get_parent() as Door if _target else null
	_prompt.visible = door != null and held == null
	if door:
		_prompt.text = &"PROMPT_DOOR_OPEN" if door.toggle_opens() else &"PROMPT_DOOR_CLOSE"


func _blocked() -> bool:
	return DevConsole.is_open or get_tree().paused


func _update_pick(holding_key: bool, just_pressed: bool, delta: float) -> void:
	var target: RigidBody3D = null
	_aim_ray.force_raycast_update()
	if _aim_ray.is_colliding():
		target = _aim_ray.get_collider() as RigidBody3D
		if target and not _can_carry(target):
			target = null
	# 이번 누름이 물건을 들지 않은 상태에서 시작했을 때만 센다 (내려놓은 F를 아직 떼지 않았으면 무시).
	if just_pressed:
		_press_valid = true
	# 문: carry_hold_time 전에 떼면(짧게) 열고 닫는다. 꾹 누르면 아래에서 잡는다.
	if not holding_key:
		if _press_valid and _target and _hold_time > 0.0 and _hold_time < carry_hold_time:
			var door := _target.get_parent() as Door
			if door:
				door.toggle()
		_press_valid = false
	if not holding_key or not _press_valid or target == null or target != _target:
		_hold_time = 0.0
	_target = target
	if holding_key and _press_valid and target:
		_hold_time += delta
		if _hold_time >= carry_hold_time:
			_pick_up(target)
			return
	_set_progress(_hold_time / carry_hold_time if holding_key and _press_valid and target else 0.0)


func _pick_up(item: RigidBody3D) -> void:
	held = item
	_press_valid = false
	_hold_time = 0.0
	_grabbing = item.is_in_group(Door.GRAB_ONLY_GROUP)
	if _grabbing:
		_press_valid = false
		var door := item.get_parent() as Door
		if door:
			door.unlatch()
			door.held = true
		var point: Vector3 = _aim_ray.get_collision_point()
		_grab_local = item.to_local(point)
		_hold_distance = _camera.global_position.distance_to(point)
		item.sleeping = false
		_set_progress(0.0)
		return
	# 있던 자리에서 살짝 띄운 곳을 지금 시선 기준 거리와 높이로 바꿔 둔다 (끌어당기지 않음).
	var lifted: Vector3 = item.global_position + Vector3.UP * pick_lift
	_hold_distance = clampf(_camera.global_position.distance_to(lifted), _hold_distance_of(item), near_distance)
	_hold_lift = lifted.y - (_camera.global_transform * Vector3(0.0, 0.0, -_hold_distance)).y
	_hold_basis = (_player.global_basis.orthonormalized().inverse() * item.global_basis.orthonormalized()).orthonormalized()
	_held_gravity_scale = item.gravity_scale
	item.gravity_scale = 0.0
	item.sleeping = false
	if &"is_held" in item:
		item.set(&"is_held", true)
	item.add_collision_exception_with(_player)
	_player.add_collision_exception_with(item)
	_set_player_speed_factor(1.0 - clampf(item.mass / maxf(carry_max_mass, 0.001), 0.0, 1.0) * carry_slow_max)
	_set_progress(0.0)


## 내려놓기: 지금 움직이는 속도 그대로 떨어진다 (몸 기준 속도는 그 무게의 던지기 속도까지).
func drop() -> void:
	if held == null:
		return
	if _grabbing:
		_grabbing = false
		var door := held.get_parent() as Door if is_instance_valid(held) else null
		if door:
			door.held = false
		held = null
		return
	if is_instance_valid(held):
		var own: Vector3 = (held.linear_velocity - _player.velocity).limit_length(_max_release_speed(held))
		held.linear_velocity = _player.velocity + own
		held.gravity_scale = _held_gravity_scale
		if &"is_held" in held:
			held.set(&"is_held", false)
		held.remove_collision_exception_with(_player)
		_player.remove_collision_exception_with(held)
	held = null
	_set_player_speed_factor(1.0)


func _set_player_speed_factor(factor: float) -> void:
	if &"carry_speed_factor" in _player:
		_player.set(&"carry_speed_factor", factor)


## 그 무게로 낼 수 있는 가장 빠른 속도(m/s): 던지기 속도와 같다. 놓을 때 휘두른 속도가 이를 넘지 않게 한다.
func _max_release_speed(item: RigidBody3D) -> float:
	return minf(throw_strength / maxf(item.mass, 0.001), throw_max_speed)


## 던지기: 보는 방향으로 무게에 맞는 속도와 회전을 주고 놓는다 (내 이동 속도도 더한다).
func throw() -> void:
	if held == null:
		return
	var item: RigidBody3D = held
	var speed: float = _max_release_speed(item)
	var ratio: float = speed / maxf(throw_max_speed, 0.001)
	var forward: Vector3 = -_camera.global_basis.z
	drop()
	item.linear_velocity = forward * speed + Vector3.UP * throw_up_speed * ratio + _player.velocity
	var wobble: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * throw_spin_wobble
	var axis: Vector3 = (-_camera.global_basis.x + wobble).normalized()
	item.angular_velocity = axis * throw_spin * ratio * randf_range(0.7, 1.0)


func _follow(delta: float) -> void:
	if _grabbing:
		_follow_grab(delta)
		return
	# 돌리던 마우스가 rotate_stop_time 멈추거나 오른쪽 버튼을 놓으면, 남은 앞선 만큼 마저 돌지 않게 목표를 지금 방향으로 맞춘다.
	if _rotated_now:
		_was_rotating = true
		_rotate_idle = 0.0
	elif _was_rotating:
		_rotate_idle += delta
		if _rotate_idle >= rotate_stop_time or not Input.is_action_pressed(&"aim"):
			_hold_basis = (_player.global_basis.orthonormalized().inverse() * held.global_basis.orthonormalized()).orthonormalized()
			_was_rotating = false
	_rotated_now = false
	var target: Vector3 = _camera.global_transform * Vector3(0.0, 0.0, -_hold_distance) + Vector3.UP * _hold_lift
	var offset: Vector3 = target - held.global_position
	if offset.length() > drop_distance:
		drop()
		return
	var mass: float = maxf(held.mass, 0.001)
	var want_velocity: Vector3 = (offset * follow_gain).limit_length(minf(carry_speed_strength / mass, follow_max_speed)) + _player.velocity
	# 목표가 벽 속이면 벽 쪽으로 들어가는 속도만 빼서 (움직이는 물건은 파고드는 대신 힘으로 밀며) 벽에 대고 멈추거나 벽을 따라 미끄러진다 (계속 밀어 넣어 떨리지 않게).
	_find_contacts(held, want_velocity * delta)
	_push_contacts(held, want_velocity, delta)
	want_velocity = _without_into(want_velocity)
	held.linear_velocity = _without_into(held.linear_velocity.move_toward(want_velocity, carry_force / mass * delta))
	# 몸 기준 방향을 따라 돈다.
	var want: Basis = (_player.global_basis.orthonormalized() * _hold_basis).orthonormalized()
	var turn: Quaternion = (want * held.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	var angle: float = turn.get_angle()
	if angle > PI:
		angle -= TAU
	var spin: Vector3 = turn.get_axis() * angle * turn_gain if absf(angle) > 0.0001 else Vector3.ZERO
	held.angular_velocity = spin.limit_length(minf(turn_strength / mass, turn_max_speed))


## 잡은 자리가 시선 앞 같은 거리를 따라오도록 그 자리에 충격을 준다 (경첩에 매인 문은 그만큼 돈다). 한 프레임 힘은 carry_force까지.
## item을 motion만큼 옮기면 닿는 것들(이미 맞닿아 있는 것도 포함)을 _contact_normals(면 방향)와
## _contact_limits(그 면 쪽으로 들어갈 수 있는 가장 빠른 속도)에 채운다.
## 움직이지 않는 것(벽, 바닥, freeze)은 0: 들어가지 못한다.
## 움직이는 물리 물건은 그 물건이 지금 비켜나는 속도까지만 따라간다 (파고들지 않음). 밀려던 만큼은 _push_contacts가 힘으로 전한다.
func _find_contacts(item: RigidBody3D, motion: Vector3) -> void:
	_contact_normals.clear()
	_contact_limits.clear()
	_contact_bodies.clear()
	var collision := KinematicCollision3D.new()
	if not item.test_move(item.global_transform, motion, collision, 0.001, true, 4):
		return
	for i: int in collision.get_collision_count():
		var n: Vector3 = collision.get_normal(i)
		var limit: float = 0.0
		var other := collision.get_collider(i) as RigidBody3D
		if other != null and other.freeze:
			other = null
		if other != null:
			limit = maxf(-other.linear_velocity.dot(n), 0.0)
		_contact_normals.append(n)
		_contact_limits.append(limit)
		_contact_bodies.append(other)


## 손에 쥔 물건으로 다른 물리 물건을 민다: velocity(원하는 속도)가 한계를 넘어 파고들려던 만큼,
## 그 물건을 밀어내는 충격을 준다. 충격 = 파고들려던 속도 x 줄인 질량(든 물건 x 상대 / 둘의 합, 가벼운 쪽에 가깝다):
## 가벼운 것으로 무거운 것을 밀면 거의 안 밀리고, 무거운 것으로 가벼운 것을 밀면 잘 밀린다. 한 프레임 충격은 carry_force x delta까지.
func _push_contacts(item: RigidBody3D, velocity: Vector3, delta: float) -> void:
	for i: int in _contact_normals.size():
		var other: RigidBody3D = _contact_bodies[i]
		if other == null:
			continue
		var excess: float = -velocity.dot(_contact_normals[i]) - _contact_limits[i]
		if excess > 0.0:
			var reduced_mass: float = item.mass * other.mass / maxf(item.mass + other.mass, 0.001)
			other.apply_central_impulse(-_contact_normals[i] * minf(excess * reduced_mass, carry_force * delta))


## velocity에서 각 면 쪽으로 들어가는 속도가 그 면의 한계를 넘는 만큼 뺀다.
func _without_into(velocity: Vector3) -> Vector3:
	for i: int in _contact_normals.size():
		var into: float = -velocity.dot(_contact_normals[i])
		if into > _contact_limits[i]:
			velocity += _contact_normals[i] * (into - _contact_limits[i])
	return velocity


func _follow_grab(delta: float) -> void:
	var point: Vector3 = held.to_global(_grab_local)
	var target: Vector3 = _camera.global_transform * Vector3(0.0, 0.0, -_hold_distance)
	var offset: Vector3 = target - point
	if offset.length() > grab_drop_distance:
		drop()
		return
	var arm: Vector3 = point - held.global_position
	var point_velocity: Vector3 = held.linear_velocity + held.angular_velocity.cross(arm)
	var want: Vector3 = (offset * follow_gain).limit_length(grab_max_speed)
	var impulse: Vector3 = ((want - point_velocity) * held.mass * 0.4).limit_length(carry_force * delta)
	held.sleeping = false
	held.apply_impulse(impulse, arm)


## 마우스 움직임(픽셀)만큼 든 물건의 목표 방향을 돌린다: 좌우는 화면 위쪽 축, 위아래는 화면 오른쪽 축.
func _rotate_held(motion: Vector2) -> void:
	var view: Basis = _camera.global_basis.orthonormalized()
	var body: Basis = _player.global_basis.orthonormalized()
	var world: Basis = body * _hold_basis
	world = Basis(view.y, motion.x * rotate_sensitivity) * world
	world = Basis(view.x, motion.y * rotate_sensitivity) * world
	# 목표가 실제 물건보다 너무 앞서면(무거워 천천히 돎) 앞선 만큼을 줄인다. 180도를 넘으면 반대로 도는 문제를 막는다.
	var current: Basis = held.global_basis.orthonormalized()
	var lead: Quaternion = (world.orthonormalized() * current.inverse()).get_rotation_quaternion()
	if lead.w < 0.0:
		lead = -lead
	var max_lead: float = deg_to_rad(rotate_max_lead_degrees)
	if lead.get_angle() > max_lead:
		world = Basis(lead.get_axis().normalized(), max_lead) * current
	_hold_basis = (body.inverse() * world).orthonormalized()


## 들었을 때 눈앞 거리: PropStats가 있으면 그 값, 없으면 충돌 모양 크기로 구한 반지름 + hold_margin.
func _hold_distance_of(item: RigidBody3D) -> float:
	var stats: PropStats = item.get(&"stats") as PropStats if &"stats" in item else null
	if stats:
		return stats.hold_distance
	var radius: float = 0.0
	for child: Node in item.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node and shape_node.shape:
			var box: AABB = shape_node.shape.get_debug_mesh().get_aabb()
			radius = maxf(radius, (box.size * 0.5).length() + shape_node.position.length())
	return radius + hold_margin


## 들 수 있는 물건이 near_distance 안, 시선에서 near_angle_degrees 안에 있고 사이를 막는 것이 없으면 true.
func _has_near_item() -> bool:
	var origin: Vector3 = _camera.global_position
	var forward: Vector3 = -_camera.global_basis.z
	var max_angle: float = deg_to_rad(near_angle_degrees)
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = near_distance
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.exclude = [_player.get_rid()]
	for hit: Dictionary in space.intersect_shape(query, 32):
		var item := hit.get("collider") as RigidBody3D
		if item == null or not _can_carry(item):
			continue
		var to_item: Vector3 = item.global_position - origin
		if to_item.length() > near_distance or forward.angle_to(to_item) > max_angle:
			continue
		var ray := PhysicsRayQueryParameters3D.create(origin, item.global_position)
		ray.exclude = [_player.get_rid()]
		var blocker: Dictionary = space.intersect_ray(ray)
		if blocker.is_empty() or blocker.get("collider") == item:
			return true
	return false


func _can_carry(item: RigidBody3D) -> bool:
	return item.is_in_group(Door.GRAB_ONLY_GROUP) or (not item.freeze and item.mass <= carry_max_mass)


func _set_progress(ratio: float) -> void:
	_progress.visible = ratio > 0.0
	_progress.value = ratio * 100.0
