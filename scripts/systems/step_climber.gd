class_name StepClimber
extends RefCounted
## 무릎 높이 이하의 턱(계단 단, 낮은 물건)을 올라서게 하는 공통 처리 (캡슐 몸 + 쓸어 보기, 언리얼/유니티와 같은 업계 표준).
## 낮은 걸림(약 6cm 이하)은 캡슐의 둥근 바닥이 Godot move_and_slide만으로 타고 넘는다. 이 처리는 그보다 높아
## 닿은 면이 설 수 없는 기울기(floor_max_angle 넘음)로 막혔을 때만 한다.
## 플레이어가 move_and_slide() 바로 앞에서 부른다. 이번 틱 이동을 실제로 쓸어 본다:
## 1) 위로 들고 2) 그 높이에서 앞으로 (벽에 닿으면 따라 미끄러짐) 3) 아래로 내려 디딜 바닥을 찾는다.
## 내려앉은 자리는 Godot가 바닥으로 볼 수 있어야 한다 (둥근 바닥이 모서리에 닿은 방향이 설 수 있는 기울기).
## 모자라면 그렇게 될 때까지 모서리 안쪽으로 조금씩 민다 (둥근 바닥이 모서리에 걸려 못 밀면 천장까지 더 들어 올려 민다).
## 몸은 충돌 검사로 쓸어 본 자리에만 놓인다.
## 옮겼으면 이번 틱 수평 이동은 이미 한 것이므로, 부른 쪽은 move_and_slide에서 수평 이동을 빼야 한다 (계단에서 빨라지지 않게).
## 옮긴 다음 틱에 몸이 다시 원래 높이로 떨어졌으면, 그 자리를 떠날 때까지 다시 시도하지 않는다 (되풀이 떨림 막기).

## 이보다 낮은 높이 차는 턱으로 치지 않는다 (m). 부른 쪽이 계단 감속을 줄지 정할 때도 쓴다.
const MIN_STEP: float = 0.02
## 들어 올릴 높이를 찾을 때 한 번에 더 올려 보는 높이 (m). 낮은 높이부터 올려 앞으로 다 갈 수 있는 가장 낮은 높이를 쓴다.
## 한 번에 한도까지 들면 문 윗틀처럼 낮은 천장에 머리가 걸려 낮은 문턱도 못 넘는다.
const LIFT_STEP: float = 0.05
## 들어 올린 높이에서 앞으로 갈 때 벽을 따라 미끄러지는 횟수.
const SLIDE_ITERATIONS: int = 2
## 내려앉은 자리가 바닥으로 안 잡히면 이만큼씩(m) 더 밀어 본다.
const SUPPORT_STEP: float = 0.03
## 더 밀어 보는 최대 거리 (m). 반지름 0.2 캡슐은 모서리에서 약 6cm 들어가면 바닥으로 잡힌다.
const SUPPORT_MAX: float = 0.12
## 모서리 안쪽으로 밀 때, 그 방향과 가려는 방향의 내적이 이보다 작으면 밀지 않는다 (약 70도 넘게 꺾이면 안 밂).
const PUSH_MIN_DOT: float = 0.34
## 바닥으로 볼 때 floor_max_angle보다 이만큼 여유를 둔다 (경계에 걸치면 다음 틱에 미끄러진다).
const FLOOR_MARGIN: float = deg_to_rad(5.0)
## 내려앉을 면 자체가 이보다 가파르면 올라서지 않는다 (경사로 옆면에서 가파른 경사로로 올라서면 버티지 못한다).
const MAX_LANDING_ANGLE: float = deg_to_rad(35.0)
## 내려앉은 면의 기울기를 볼 때, 닿은 곳에서 가는 방향으로 이만큼(m) 들어간 곳을 광선으로 본다 (모서리가 아닌 면을 본다).
const SURFACE_NUDGE: float = 0.02
## 실패한 자리에서 이만큼(m) 벗어나기 전에는 다시 올라서지 않는다.
const FAIL_RADIUS: float = 0.2

const _META_LAST: StringName = &"_step_climber_last"
const _META_BLOCK: StringName = &"_step_climber_block"


## 올라섰으면 올라선 턱 높이(m, 윗면 기준, 0 이상. MIN_STEP보다 낮으면 모서리를 넘기만 함), 아니면 -1을 돌려준다.
## 0 이상이면 이번 틱 수평 이동을 이미 했다.
## grounded: 땅 위인지 (부른 쪽이 정한다. 둥근 바닥이 턱 모서리를 타고 내려가는 중에는 Godot가 공중으로 보지만 땅 위다).
static func try_step_up(body: CharacterBody3D, delta: float, max_height: float, grounded: bool) -> float:
	_update_fail_guard(body)
	if max_height <= 0.0 or not grounded:
		return -1.0
	var motion := Vector3(body.velocity.x, 0.0, body.velocity.z) * delta
	var distance: float = motion.length()
	if distance < 0.0005:
		return -1.0
	if _blocked_here(body):
		return -1.0
	var start: Transform3D = body.global_transform

	# 1) 앞이 설 수 없는 면에 막혔는지. 둥근 바닥이 넘을 수 있는 낮은 걸림과 걸어 오를 수 있는 비탈은 move_and_slide에 맡긴다.
	var flat_hit := KinematicCollision3D.new()
	if not body.test_move(start, motion, flat_hit):
		return -1.0
	if flat_hit.get_collider() is RigidBody3D:
		return -1.0
	if flat_hit.get_normal().angle_to(Vector3.UP) <= body.floor_max_angle:
		return -1.0
	# 얼마나 갔는지는 가려던 방향으로 간 거리로 잰다 (벽을 따라 옆으로 미끄러진 것은 덜 친다: 비스듬히 계단 옆면에 닿으면
	# 낮게 들어 옆면을 따라 미끄러지는 것보다 계단 위로 올라서는 쪽을 고르게).
	var move_dir: Vector3 = motion / distance
	var ground_progress: float = (_slide(body, start, motion) - start.origin).dot(move_dir)

	# 2) 위로 들 수 있는 높이 (천장이 있으면 그 아래까지)
	var room: float = max_height
	var up_hit := KinematicCollision3D.new()
	if body.test_move(start, Vector3.UP * max_height, up_hit):
		room = up_hit.get_travel().y
	if room <= MIN_STEP:
		return -1.0

	# 3) 낮은 높이부터 들어 올려 앞으로 쓸어 보고, 아무것에도 안 닿고 다 갈 수 있는 가장 낮은 높이 (없으면 가장 멀리 간 높이)를 쓴다.
	# 벽을 따라 미끄러져 거의 다 간 높이는 고르지 않는다 (계단 옆면을 비스듬히 스칠 때 올라서지 않고 옆면만 따라가게 된다).
	var best_lift: float = 0.0
	var best_end: Vector3 = start.origin
	var best_progress: float = 0.0
	var lift: float = 0.0
	while lift < room:
		lift = minf(lift + LIFT_STEP, room)
		var raised: Transform3D = start
		raised.origin.y += lift
		if not body.test_move(raised, motion):
			best_progress = distance
			best_lift = lift
			best_end = raised.origin + motion
			break
		var end: Vector3 = _slide(body, raised, motion)
		var progress: float = (end - raised.origin).dot(move_dir)
		if progress > best_progress + 0.001:
			best_progress = progress
			best_lift = lift
			best_end = end
	# 땅에서 가는 만큼만 가도 올라선다 (안 오르면 턱 앞면에 부딪혀 속도를 잃는다).
	if best_progress < 0.0005 or best_progress < ground_progress - 0.001:
		return -1.0
	var direction: Vector3 = _horizontal(best_end - start.origin).normalized()

	# 4) 아래로 내려 디딜 바닥을 찾는다. 바닥으로 안 잡히면(둥근 바닥이 모서리 바깥쪽에 닿음) SUPPORT_STEP씩 더 밀어 본다.
	var top := Transform3D(start.basis, best_end)
	var pushed: float = 0.0
	while true:
		var down_hit := KinematicCollision3D.new()
		if not body.test_move(top, Vector3.DOWN * best_lift, down_hit):
			return -1.0
		if down_hit.get_collider() is RigidBody3D:
			return -1.0
		# 내려앉을 면 (모서리가 아닌 윗면). 둥근 바닥은 모서리에 걸치면 실제 턱보다 낮게 앉으므로 턱 높이는 윗면으로 잰다.
		var surface: Dictionary = _surface(body, down_hit, direction)
		if (surface["normal"] as Vector3).angle_to(Vector3.UP) > minf(body.floor_max_angle, MAX_LANDING_ANGLE):
			return -1.0
		if (surface["position"] as Vector3).y - start.origin.y > max_height:
			return -1.0
		if down_hit.get_normal().angle_to(Vector3.UP) <= body.floor_max_angle - FLOOR_MARGIN:
			var final_position: Vector3 = top.origin + down_hit.get_travel()
			var height: float = maxf(final_position.y - start.origin.y, 0.0)
			body.global_position = final_position
			if height >= MIN_STEP:
				body.set_meta(_META_LAST, [Engine.get_physics_frames(), final_position.y])
			# 돌려주는 높이는 턱 윗면 기준 (캡슐은 모서리에 걸쳐 일부만 오른 뒤 남은 높이를 타고 넘으므로 몸 높이 차는 실제 턱보다 작다).
			return maxf((surface["position"] as Vector3).y - start.origin.y, height)
		if pushed >= SUPPORT_MAX:
			return -1.0
		# 모서리 안쪽(닿은 방향의 반대)으로 민다. 비스듬히 계단 옆면으로 다가가면 가는 방향과 모서리 안쪽이 다르다.
		# 모서리 안쪽이 가려는 방향과 거의 직각이면(옆면을 나란히 스침) 밀지 않는다: 원하지 않는 옆 계단으로 올라서지 않게.
		var push: Vector3 = -_horizontal(down_hit.get_normal())
		if push.length() < 0.01:
			push = direction
		push = push.normalized()
		if push.dot(move_dir) < PUSH_MIN_DOT:
			return -1.0
		var next: Vector3 = _slide(body, top, push * SUPPORT_STEP)
		if _horizontal(next - top.origin).length() < SUPPORT_STEP * 0.5 and best_lift < room:
			# 둥근 바닥이 턱 모서리에 걸려 못 민다: 들 수 있는 만큼(천장까지) 더 들어서 다시 민다.
			var raise_hit := KinematicCollision3D.new()
			var raise: float = room - best_lift
			if body.test_move(top, Vector3.UP * raise, raise_hit):
				raise = raise_hit.get_travel().y
			top.origin.y += raise
			best_lift += raise
			next = _slide(body, top, push * SUPPORT_STEP)
		if _horizontal(next - top.origin).length() < SUPPORT_STEP * 0.5:
			return -1.0
		pushed += SUPPORT_STEP
		top.origin = next
	return -1.0


## from에서 motion만큼 쓸어 가며, 벽에 닿으면 SLIDE_ITERATIONS번까지 수평으로 따라 미끄러진다. 끝 위치를 돌려준다.
static func _slide(body: CharacterBody3D, from: Transform3D, motion: Vector3) -> Vector3:
	var pose: Transform3D = from
	var remaining: Vector3 = motion
	for i: int in SLIDE_ITERATIONS + 1:
		var hit := KinematicCollision3D.new()
		if not body.test_move(pose, remaining, hit):
			pose.origin += remaining
			break
		pose.origin += hit.get_travel()
		var normal: Vector3 = _horizontal(hit.get_normal())
		if normal.length() < 0.01:
			break
		remaining = _horizontal(hit.get_remainder().slide(normal.normalized()))
		if remaining.length() < 0.0005:
			break
	return pose.origin


## 내려앉은 면 {normal, position}. 닿은 곳에서 물체 안쪽(닿은 방향의 반대, 수평)으로, 안 되면 가는 방향으로
## SURFACE_NUDGE 들어간 곳을 위에서 광선으로 본다 (둥근 바닥이 모서리에 닿으면 닿은 방향은 모서리 쪽으로 기운다). 못 맞히면 닿은 곳.
static func _surface(body: CharacterBody3D, hit: KinematicCollision3D, direction: Vector3) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var inward: Vector3 = -_horizontal(hit.get_normal())
	var nudges: Array[Vector3] = [direction]
	if inward.length() > 0.01:
		nudges.push_front(inward.normalized())
	for nudge: Vector3 in nudges:
		var point: Vector3 = hit.get_position() + nudge * SURFACE_NUDGE
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.05, point + Vector3.DOWN * 0.1, body.collision_mask)
		query.exclude = [body.get_rid()]
		var ray: Dictionary = space.intersect_ray(query)
		if not ray.is_empty():
			return ray
	return {"normal": hit.get_normal(), "position": hit.get_position()}


## 지난 틱에 올라섰는데 몸이 다시 그보다 낮아졌으면, 지금 자리를 실패한 자리로 적는다.
static func _update_fail_guard(body: CharacterBody3D) -> void:
	if not body.has_meta(_META_LAST):
		return
	var last: Array = body.get_meta(_META_LAST)
	if int(last[0]) == Engine.get_physics_frames():
		return
	if int(last[0]) == Engine.get_physics_frames() - 1 and body.global_position.y < float(last[1]) - MIN_STEP:
		body.set_meta(_META_BLOCK, body.global_position)
	body.remove_meta(_META_LAST)


## 실패한 자리에서 FAIL_RADIUS 안이면 true. 벗어났으면 기록을 지운다.
static func _blocked_here(body: CharacterBody3D) -> bool:
	if not body.has_meta(_META_BLOCK):
		return false
	var at: Vector3 = body.get_meta(_META_BLOCK)
	if _horizontal(body.global_position - at).length() < FAIL_RADIUS:
		return true
	body.remove_meta(_META_BLOCK)
	return false


static func _horizontal(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
