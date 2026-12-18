class_name PhysicsProp
extends RigidBody3D
## 밀고 넘어뜨리고 들 수 있는 물리 물건 (드럼통, 깡통 등). 멈추면 Godot 기본 잠자기(can_sleep)로 물리 계산을 쉰다.
## 무언가에 세게 부딪히면 그 세기만큼 소음을 낸다 (PropStats). 들고 있는 동안은 소음을 내지 않는다.

const GROUP: StringName = &"carryable"
## 가벼운 물건 충돌 층 (3번, light_props). 캐릭터의 충돌 마스크(1번)에는 없어서 캐릭터는 못 느끼고, 물건 마스크는 1번과 3번을 봐서 캐릭터, 세상, 다른 물건과 부딪힌다.
const LIGHT_PROPS_LAYER: int = 1 << 2
## 가벼운 물건을 캐릭터가 밟으면: 캐릭터는 가벼운 물건을 못 느껴 그대로 내려오므로, 충돌을 두면 엔진이 물건을 아래(바닥 속)로 밀어낸다.
## 그래서 위에 캐릭터가 오면 미리 충돌만 끄고, 발이 실제로 윗면에 닿는 순간(STOMP_TOUCH_MARGIN) 튕겨 넘어뜨린다.
## 옆 빠르기(m/s) = STOMP_KICK_SPEED + 떨어지던 빠르기 x STOMP_FALL_FACTOR (최대 STOMP_KICK_MAX), 위로 STOMP_POP_SPEED, 캐릭터 반대쪽으로 넘어지는 회전 STOMP_SPIN(rad/s).
const STOMP_KICK_SPEED: float = 1.5
const STOMP_FALL_FACTOR: float = 0.3
const STOMP_KICK_MAX: float = 4.0
const STOMP_POP_SPEED: float = 1.0
const STOMP_SPIN: float = 8.0
## 발이 윗면 + 이 높이(m) 아래로 오고, 가로로 STOMP_TOUCH_DISTANCE(m) 안이면 실제로 밟은 것.
const STOMP_TOUCH_MARGIN: float = 0.03
const STOMP_TOUCH_DISTANCE: float = 0.3
## 캐릭터와 가로 거리가 이만큼(m) 벌어지면 다시 충돌을 켠다 (캐릭터 몸 밖으로 빠져나옴).
const STOMP_CLEAR_DISTANCE: float = 0.5
## 미리 살피기: 물건 위 이 높이(m) 안, 가로 STOMP_CLEAR_DISTANCE 안에 캐릭터 발이 있으면 닿기 전에 충돌을 끈다 (빨리 떨어져도 바닥 속으로 안 밀림).
const STOMP_LOOK_HEIGHT: float = 1.0

@export var stats: PropStats

var is_held: bool = false

var _prev_speed: float = 0.0
var _noise_cooldown: float = 0.0
var _slow_time: float = 0.0
## 밟아서 충돌을 꺼 둔 캐릭터들.
var _stomped_by: Array[CharacterBody3D] = []
var _stomp_query: PhysicsShapeQueryParameters3D
## 충돌을 꺼 둔 캐릭터 가운데 이미 밟혀 튕긴 캐릭터들 (한 번만 튕김).
var _stomp_kicked: Array[CharacterBody3D] = []
## 물건 충돌 모양의 자기 기준 상자 (윗면 높이 계산용).
var _shape_box: AABB = AABB()


func _ready() -> void:
	add_to_group(GROUP)
	if stats:
		mass = stats.mass
		var material := PhysicsMaterial.new()
		material.bounce = stats.bounce
		material.friction = stats.friction
		physics_material_override = material
		if not stats.blocks_characters:
			collision_layer = LIGHT_PROPS_LAYER
			collision_mask = 1 | LIGHT_PROPS_LAYER
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_noise_cooldown = maxf(_noise_cooldown - delta, 0.0)
	_prev_speed = linear_velocity.length()
	_update_settle(delta)
	_update_stomp()


## 밟아서 충돌을 꺼 둔 캐릭터가 몸 밖으로 나오면(가로 STOMP_CLEAR_DISTANCE) 다시 켠다. 밟힘 알아채기는 _integrate_forces에서 한다.
func _update_stomp() -> void:
	if stats == null or stats.blocks_characters:
		return
	for i: int in range(_stomped_by.size() - 1, -1, -1):
		var who: CharacterBody3D = _stomped_by[i]
		if not is_instance_valid(who):
			_stomped_by.remove_at(i)
			continue
		var gap := Vector2(global_position.x - who.global_position.x, global_position.z - who.global_position.z)
		if gap.length() >= STOMP_CLEAR_DISTANCE:
			remove_collision_exception_with(who)
			_stomped_by.remove_at(i)
			_stomp_kicked.erase(who)
		elif not _stomp_kicked.has(who) and not is_held and who.global_position.y <= _top_height() + STOMP_TOUCH_MARGIN and gap.length() < STOMP_TOUCH_DISTANCE:
			_stomp_react(who)
	if is_held:
		return
	if _stomp_query == null:
		var sphere := SphereShape3D.new()
		sphere.radius = maxf(STOMP_CLEAR_DISTANCE, STOMP_LOOK_HEIGHT * 0.5)
		_stomp_query = PhysicsShapeQueryParameters3D.new()
		_stomp_query.shape = sphere
		_stomp_query.collision_mask = 1
		_stomp_query.exclude = [get_rid()]
	_stomp_query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * STOMP_LOOK_HEIGHT * 0.5)
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(_stomp_query, 8):
		var who := hit.get("collider") as CharacterBody3D
		if who == null or _stomped_by.has(who):
			continue
		var feet: Vector3 = who.global_position
		var gap := Vector2(global_position.x - feet.x, global_position.z - feet.z)
		if feet.y > global_position.y and feet.y < global_position.y + STOMP_LOOK_HEIGHT and gap.length() < STOMP_CLEAR_DISTANCE:
			add_collision_exception_with(who)
			_stomped_by.append(who)


## 닿은 채 아주 느린 상태가 settle_time초 이어지면 잠재운다 (바닥, 벽에만 닿아 있을 때).
func _update_settle(delta: float) -> void:
	if stats == null or sleeping or is_held or get_contact_count() == 0 \
			or linear_velocity.length() > stats.settle_speed or angular_velocity.length() > stats.settle_angular_speed:
		_slow_time = 0.0
		return
	# 다른 물리 물건과 맞닿아 있으면(쌓인 물건) 엔진이 재우게 둔다. 억지로 재우면 서로 깨워서 잠들지 못한다.
	for body: Node3D in get_colliding_bodies():
		if body is RigidBody3D:
			_slow_time = 0.0
			return
	_slow_time += delta
	if _slow_time >= stats.settle_time:
		_slow_time = 0.0
		sleeping = true


## 닿아 있는 동안만 감속한다 (날아가는 동안은 그대로).
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if stats == null or is_held or state.get_contact_count() == 0:
		return
	if not stats.blocks_characters and _check_stomp(state):
		return
	# 거의 멈춘 물건은 건드리지 않는다 (속도를 넣으면 물리 엔진이 물건을 깨워 잠들지 못한다).
	if state.linear_velocity.length() < 0.02 and state.angular_velocity.length() < 0.05:
		return
	var step: float = state.step
	var linear_damp_now: float = stats.contact_linear_damp
	var angular_damp_now: float = stats.contact_angular_damp
	if state.linear_velocity.length() < stats.settle_speed:
		linear_damp_now = maxf(linear_damp_now, stats.settle_damp)
		angular_damp_now = maxf(angular_damp_now, stats.settle_damp)
	state.linear_velocity *= maxf(1.0 - linear_damp_now * step, 0.0)
	state.angular_velocity *= maxf(1.0 - angular_damp_now * step, 0.0)


## 가벼운 물건만: 닿은 캐릭터의 발이 물건 중심보다 위면 밟힌 것. 그 캐릭터와 충돌을 끄고 옆으로 차 낸다 (아래 속도는 지움).
## 물리 계산 안에서 바로 처리해야 엔진이 물건을 바닥 속으로 밀어 넣기 전에 막는다 (get_colliding_bodies는 한 프레임 늦음).
func _check_stomp(state: PhysicsDirectBodyState3D) -> bool:
	var origin: Vector3 = state.transform.origin
	for i: int in state.get_contact_count():
		var who := state.get_contact_collider_object(i) as CharacterBody3D
		if who == null or _stomped_by.has(who) or who.global_position.y <= origin.y:
			continue
		_stomped_by.append(who)
		add_collision_exception_with.call_deferred(who)
		_stomp_react.call_deferred(who)
		state.linear_velocity.y = maxf(state.linear_velocity.y, 0.0)
		return true
	return false


## 실제로 밟힘: 캐릭터 반대쪽 옆으로 튕기고, 살짝 튀며, 그쪽으로 넘어지게 돌리고, 떨어지던 빠르기만큼 소음을 낸다.
func _stomp_react(who: CharacterBody3D) -> void:
	if not is_instance_valid(who) or _stomp_kicked.has(who):
		return
	_stomp_kicked.append(who)
	var fall: float = maxf(-who.velocity.y, 0.0)
	var away := Vector3(global_position.x - who.global_position.x, 0.0, global_position.z - who.global_position.z)
	if away.length() < 0.01:
		away = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	away = away.normalized()
	var side_speed: float = minf(STOMP_KICK_SPEED + fall * STOMP_FALL_FACTOR, STOMP_KICK_MAX)
	sleeping = false
	linear_velocity = away * side_speed + Vector3.UP * STOMP_POP_SPEED
	var tip_axis: Vector3 = Vector3.UP.cross(away)
	var wobble := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * STOMP_SPIN * 0.3
	angular_velocity = tip_axis * STOMP_SPIN + wobble
	if stats and fall >= stats.min_impact_speed and _noise_cooldown <= 0.0:
		_noise_cooldown = stats.noise_cooldown
		NoiseBus.emit_noise(global_position, stats.impact_noise_max_radius * minf(fall / maxf(stats.impact_full_speed, 0.001), 1.0), self)


## 물건 충돌 모양의 지금 윗면 높이 (세계 y).
func _top_height() -> float:
	if _shape_box.size == Vector3.ZERO:
		for child: Node in get_children():
			var shape_node := child as CollisionShape3D
			if shape_node and shape_node.shape:
				_shape_box = shape_node.transform * shape_node.shape.get_debug_mesh().get_aabb()
				break
	var box: AABB = global_transform * _shape_box
	return box.end.y


func _on_body_entered(_body: Node) -> void:
	if stats == null or is_held or _noise_cooldown > 0.0 or _prev_speed < stats.min_impact_speed:
		return
	_noise_cooldown = stats.noise_cooldown
	var radius: float = stats.impact_noise_max_radius * minf(_prev_speed / maxf(stats.impact_full_speed, 0.001), 1.0)
	NoiseBus.emit_noise(global_position, radius, self)
