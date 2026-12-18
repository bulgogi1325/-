class_name PhysicsProp
extends RigidBody3D
## 밀고 넘어뜨리고 들 수 있는 물리 물건 (드럼통, 깡통 등). 멈추면 Godot 기본 잠자기(can_sleep)로 물리 계산을 쉰다.
## 무언가에 세게 부딪히면 그 세기만큼 소음을 낸다 (PropStats). 들고 있는 동안은 소음을 내지 않는다.

const GROUP: StringName = &"carryable"
## 가벼운 물건 충돌 층 (3번, light_props). 캐릭터의 충돌 마스크(1번)에는 없어서 캐릭터는 못 느끼고, 물건 마스크는 1번과 3번을 봐서 캐릭터, 세상, 다른 물건과 부딪힌다.
const LIGHT_PROPS_LAYER: int = 1 << 2

@export var stats: PropStats

var is_held: bool = false

var _prev_speed: float = 0.0
var _noise_cooldown: float = 0.0
var _slow_time: float = 0.0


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


func _on_body_entered(_body: Node) -> void:
	if stats == null or is_held or _noise_cooldown > 0.0 or _prev_speed < stats.min_impact_speed:
		return
	_noise_cooldown = stats.noise_cooldown
	var radius: float = stats.impact_noise_max_radius * minf(_prev_speed / maxf(stats.impact_full_speed, 0.001), 1.0)
	NoiseBus.emit_noise(global_position, radius, self)
