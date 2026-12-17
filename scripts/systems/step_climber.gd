class_name StepClimber
extends RefCounted
## 무릎 높이 이하의 턱(계단 단, 낮은 물건)을 자동으로 올라서게 하는 공통 처리.
## 플레이어와 적이 move_and_slide() 바로 앞에서 부른다.
## 앞이 벽처럼 막혔을 때만 검사한다: 위로 올릴 공간이 있고, 가장 낮은 높이부터 올려 앞으로 갈 수 있는 높이를 찾고,
## 그 자리에 디딜 바닥이 있으면 몸을 그 높이로 올린다. 경사로처럼 걸어서 오를 수 있는 면은 건드리지 않는다.

## 이보다 낮은 차이는 무시한다 (m).
const MIN_STEP: float = 0.02
## 앞이 막혔는지 확인하는 최소 거리 (m). 느리게 걸어도 턱 바로 앞에서 올라서게 한다.
const FORWARD_PROBE: float = 0.1
## 올라설 높이를 찾을 때 한 번에 더 올려 보는 높이 (m). 낮은 높이부터 이만큼씩 올려 본다.
const LIFT_STEP: float = 0.05
## 경사면에 닿았을 때, 지난 이동 속도가 가려던 속도의 이 비율보다 느리면 막힌 것으로 본다.
const STALL_RATIO: float = 0.5
## 올라설 때 몸이 턱 위에 최소한 걸쳐 놓이는 거리 (m).
const STEP_SUPPORT: float = 0.05


## 올라선 높이(m)를 돌려준다. 올라서지 않았으면 0.
static func try_step_up(body: CharacterBody3D, delta: float, max_height: float) -> float:
	if max_height <= 0.0 or not body.is_on_floor():
		return 0.0
	var horizontal := Vector3(body.velocity.x, 0.0, body.velocity.z)
	var speed: float = horizontal.length()
	if speed < 0.01:
		return 0.0
	var forward: Vector3 = horizontal / speed * maxf(speed * delta, FORWARD_PROBE)
	var start: Transform3D = body.global_transform

	# 1) 앞이 벽처럼 막혔는지 (걸어 오를 수 있는 경사면이면 그냥 둔다)
	var wall_hit := KinematicCollision3D.new()
	if not body.test_move(start, forward, wall_hit):
		return 0.0
	# 걸어 오를 수 있는 경사면이면 보통은 move_and_slide에 맡긴다. 다만 지난 이동에서 가려던 속도의 STALL_RATIO도
	# 못 갔으면(문턱의 비스듬한 모서리에 걸리고 위는 문 윗틀에 막혀 끼임) 턱으로 보고 아래 검사를 한다.
	if wall_hit.get_normal().angle_to(Vector3.UP) <= body.floor_max_angle:
		var real: Vector3 = body.get_real_velocity()
		real.y = 0.0
		if real.length() > speed * STALL_RATIO:
			return 0.0
	# 턱이 이번 틱 이동 거리보다 멀면 아직 올라서지 않는다 (move_and_slide가 턱 앞까지 데려간다).
	# 미리 올라서면 남은 거리만큼 앞으로 순간이동해 계단에서 빨라진다.
	var wall_distance: float = wall_hit.get_travel().length()
	if wall_distance > speed * delta:
		return 0.0
	# 캔 같은 물리 물체는 턱으로 보지 않는다 (올라서면 몸과 바닥 사이에 끼었다가 튕겨 나간다)
	if wall_hit.get_collider() is RigidBody3D:
		return 0.0

	# 2) 위로 올릴 수 있는 높이 (천장이 있으면 그 아래까지)
	var room: float = max_height
	var up_hit := KinematicCollision3D.new()
	if body.test_move(start, Vector3.UP * max_height, up_hit):
		room = up_hit.get_travel().y
	if room <= 0.0:
		return 0.0

	# 2-1) 한도까지 들어도 앞이 막히면(비스듬히 닿은 난간, 벽) 그 면을 따라 미끄러지는 방향으로 다시 본다.
	# 퀘이크 계열처럼 들어 올린 높이에서도 미끄러지며 가게 해서, 난간에 닿은 채 비스듬히 걸어도 계단을 오른다.
	# 미끄러지는 방향에 턱이 없으면(턱 앞면을 따라 걷는 중) move_and_slide에 맡긴다.
	var top: Transform3D = start
	top.origin += Vector3.UP * room
	var top_hit := KinematicCollision3D.new()
	if body.test_move(top, forward, top_hit):
		var side_normal: Vector3 = top_hit.get_normal()
		side_normal.y = 0.0
		if side_normal.length() < 0.01:
			return 0.0
		forward = forward.slide(side_normal.normalized())
		if forward.length() < 0.005:
			return 0.0
		wall_hit = KinematicCollision3D.new()
		if not body.test_move(start, forward, wall_hit):
			return 0.0
		if wall_hit.get_normal().angle_to(Vector3.UP) <= body.floor_max_angle:
			return 0.0
		wall_distance = wall_hit.get_travel().length()
		if wall_distance > speed * delta:
			return 0.0
		if wall_hit.get_collider() is RigidBody3D:
			return 0.0

	# 3) 낮은 높이부터 LIFT_STEP씩 올려 보며, 앞으로 갈 수 있는 가장 낮은 높이를 찾는다.
	# 한 번에 한도까지 올리면 문 윗틀처럼 낮은 천장에 머리가 걸려 낮은 문턱도 못 넘는다.
	var lift: float = 0.0
	var raised: Transform3D = start
	var passable: bool = false
	while lift < room:
		lift = minf(lift + LIFT_STEP, room)
		raised = start
		raised.origin += Vector3.UP * lift
		if not body.test_move(raised, forward):
			passable = true
			break
	if not passable:
		return 0.0
	raised.origin += forward
	# 옮길 자리: 앞으로 가는 것은 이번 틱 move_and_slide에 맡기고(두 번 가면 계단에서 빨라진다), 이동이 끝났을 때
	# 몸이 턱 위에 STEP_SUPPORT만큼 걸치도록 모자란 만큼만 민다 (보통 0~몇 cm).
	# 모서리 끝에 겨우 걸치면 미끄러져 떨어지며 걸린다.
	var forward_length: float = forward.length()
	var placed_length: float = clampf(wall_distance + STEP_SUPPORT - speed * delta, 0.0, forward_length)
	var placed: Vector3 = start.origin + forward / forward_length * placed_length

	# 4) 다시 내려가며 디딜 바닥을 찾는다.
	# 몸 아랫부분이 둥글어서 턱 모서리에 걸쳐 닿으므로, 닿은 면의 기울기는 보지 않고 높이만 본다.
	var down_hit := KinematicCollision3D.new()
	if not body.test_move(raised, Vector3.DOWN * lift, down_hit):
		# 앞자리 바닥이 지금보다 높지 않다: 턱이 아니라 문턱의 비스듬한 모서리 같은 얇은 걸림이다.
		# 살짝 들어 넘긴 자리(앞이 비어 있음을 위에서 확인)로 옮기고, 바닥 붙기와 중력이 내려 준다.
		body.global_position = placed + Vector3.UP * lift
		return 0.0
	if down_hit.get_collider() is RigidBody3D:
		return 0.0
	var height: float = lift + down_hit.get_travel().y
	if height > max_height:
		return 0.0
	if height < MIN_STEP:
		# 앞자리 바닥 높이가 거의 같다: 문턱의 비스듬한 모서리 같은 얇은 걸림. 넘긴 자리 바닥으로 옮긴다.
		body.global_position = placed + Vector3.UP * (lift + down_hit.get_travel().y)
		return 0.0
	# 높이만 올리면 몸이 턱 바깥에 떠 있어 바닥 붙기(floor snap)로 다시 내려가므로, 턱 위 자리 쪽으로 옮긴다.
	body.global_position = placed + Vector3.UP * height
	return height
