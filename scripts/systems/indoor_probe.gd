class_name IndoorProbe
extends RefCounted
## 한 위치의 울림 공간을 정한다 (소리 잔향 버스 고르기에 쓴다).
## 머리 높이에서 위쪽 반구와 수평으로 선을 여러 개 쏘아, "옆이 얼마나 가까이 막혔나"와 "지붕이 있나"를 따로 잰다.
## 선 하나만 쏘면 천장의 작은 구멍 하나로 실외가 되므로, 여러 각도로 잰다.
## - 작은 실내 / 큰 실내: 옆과 지붕이 모두 막힘 (방, 집, 창고, 쇼핑몰 상점가). 크기로 나눔.
## - 위가 열린 실내: 지붕은 열렸지만 사방이 가깝고 높은 벽인 넓은 공간 (지붕이 뚫린 아트리움, 큰 안뜰).
## - 실외: 옆이 뚫린 곳. 위가 막혀도 옆으로 하늘이 보이면 실외 (발코니 아래, 처마 밑).
## 수평 선은 먼 벽일수록 덜 친다: 40m 밖의 담은 바로 옆 벽만큼 소리를 가두지 않는다.

enum Space { OUTDOOR, SMALL, LARGE, OPEN }

## 옆 막힘(수평 선의 거리 가중 점수)이 이 값 미만이면 실외.
const LATERAL_MIN: float = 0.6
## 수평 선이 이 거리(m) 안에서 막히면 1점, NEAR ~ FAR 사이는 멀수록 줄어 FAR에서 0점.
const LATERAL_NEAR: float = 20.0
const LATERAL_FAR: float = 45.0
## 지붕 막힘(60°와 바로 위 선이 막힌 비율)이 이 값 이상이면 지붕이 있는 곳.
const ROOF_MIN: float = 0.6
## 소리가 어디로 빠지는지가 중요하다: 지붕이 있으면 옆으로 빠지는 것만 남으므로 30° 선이 이 비율 이상 막혀야 실내
## (발코니, 처마 밑은 30°로 하늘이 보여 걸러짐).
const COVERED_WALL_MIN: float = 0.75
## 지붕이 열렸으면 소리가 위로 빠지므로 30° 선은 이 비율만 막혀도 된다 (둘러싼 벽이 높음. 골목, 참호, 낮은 담은 걸러짐).
const OPEN_WALL_MIN: float = 0.6
## 지붕 아래인데 30° 선이 LOOK_OUT_WALL_MIN ~ COVERED_WALL_MIN 사이로 막힌 애매한 곳은, 뚫린 쪽으로 이만큼(m) 나간 곳을 한 번 더 잰다.
## 그곳이 위가 열린 실내면 (아트리움 가장자리, 2층 복도 밑) 이곳도 그 일부, 아니면 실외 (발코니, 처마 밑이 마당을 보는 경우).
const LOOK_OUT_DISTANCE: float = 6.0
const LOOK_OUT_WALL_MIN: float = 0.5
## 수평 선이 막힌 평균 거리(m)가 이 값 이상 (넓은 공간. 건물 사이 좁은 틈은 걸러짐).
const OPEN_DISTANCE: float = 10.0
## 실내 크기: 수평과 30° 선의 평균 거리(m, 안 막힌 선은 선 길이)가 이 값 이상이면 큰 실내.
## 바닥 넓이와 벽 높이를 함께 본다 (낮은 천장 선은 빼서 천장 높이에 끌려가지 않게).
const LARGE_SIZE: float = 7.0
## 선을 쏘는 높이 (위치에서 위로, m). 머리 높이쯤: 발밑 바닥, 난간(1m), 낮은 엄폐물에 수평선이 막히지 않게.
const START_HEIGHT: float = 1.5
## 충돌층: world(1)만. 문도 world라 닫힌 문은 막힌 것으로 친다.
const MASK: int = 1
## 각 줄: [위로 기운 각도(도), 방향 수, 선 길이(m)]. 모두 1 + 12 x 3 = 37개.
const RINGS: Array = [
	[90.0, 1, 40.0],
	[60.0, 12, 40.0],
	[30.0, 12, 45.0],
	[0.0, 12, LATERAL_FAR],
]

static var _dirs: PackedVector3Array = PackedVector3Array()
static var _lengths: PackedFloat32Array = PackedFloat32Array()
static var _pitches: PackedFloat32Array = PackedFloat32Array()


## at의 측정값:
## lateral(옆 막힘, 수평 선 거리 가중 0~1), roof(지붕 막힘, 60°와 위 선 비율), wall(30° 선 막힌 비율),
## distance(수평 선이 막힌 평균 거리, m), size(수평과 30° 선의 평균 거리, 안 막힌 선은 선 길이, m).
static func measure(world: World3D, at: Vector3) -> Dictionary:
	var out: Dictionary = {"lateral": 0.0, "roof": 0.0, "wall": 0.0, "distance": 0.0, "size": 0.0, "open_dir": Vector3.ZERO}
	if world == null:
		return out
	_build_dirs()
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var from: Vector3 = at + Vector3.UP * START_HEIGHT
	var lateral: float = 0.0
	var side_n: int = 0
	var side_hits: int = 0
	var roof: int = 0
	var roof_n: int = 0
	var wall: int = 0
	var wall_n: int = 0
	var dist_sum: float = 0.0
	var size_sum: float = 0.0
	var open_dir: Vector3 = Vector3.ZERO
	for i: int in _dirs.size():
		var query := PhysicsRayQueryParameters3D.create(from, from + _dirs[i] * _lengths[i], MASK)
		var hit: Dictionary = space.intersect_ray(query)
		var is_hit: bool = not hit.is_empty()
		var dist: float = from.distance_to(hit["position"]) if is_hit else _lengths[i]
		var pitch: float = _pitches[i]
		if pitch <= 30.0:
			size_sum += dist
		if pitch == 0.0:
			side_n += 1
			if is_hit:
				side_hits += 1
				dist_sum += dist
				lateral += clampf((LATERAL_FAR - dist) / (LATERAL_FAR - LATERAL_NEAR), 0.0, 1.0)
		elif pitch == 30.0:
			wall_n += 1
			wall += int(is_hit)
			if not is_hit:
				open_dir += Vector3(_dirs[i].x, 0.0, _dirs[i].z)
		else:
			roof_n += 1
			roof += int(is_hit)
	out["lateral"] = lateral / float(maxi(side_n, 1))
	out["roof"] = float(roof) / float(maxi(roof_n, 1))
	out["wall"] = float(wall) / float(maxi(wall_n, 1))
	out["distance"] = dist_sum / float(maxi(side_hits, 1))
	out["size"] = size_sum / float(maxi(side_n + wall_n, 1))
	out["open_dir"] = open_dir.normalized()
	return out


## at의 울림 공간 (Space).
static func space_at(world: World3D, at: Vector3) -> Space:
	var m: Dictionary = measure(world, at)
	var result: Space = classify(m)
	if result == Space.OUTDOOR and _is_covered_borderline(m):
		var dir: Vector3 = m["open_dir"]
		var from: Vector3 = at + Vector3.UP * START_HEIGHT
		var hit: Dictionary = world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * LOOK_OUT_DISTANCE, MASK))
		var reach: float = (from.distance_to(hit["position"]) - 0.5) if not hit.is_empty() else LOOK_OUT_DISTANCE
		if reach > 1.0 and classify(measure(world, at + dir * reach)) == Space.OPEN:
			result = Space.OPEN
	return result


## 지붕 아래에서 옆이 조금 뚫린 애매한 곳 (뚫린 쪽을 한 번 더 볼 곳).
static func _is_covered_borderline(m: Dictionary) -> bool:
	return m["lateral"] >= LATERAL_MIN and m["roof"] >= ROOF_MIN and m["wall"] >= LOOK_OUT_WALL_MIN and m["wall"] < COVERED_WALL_MIN and (m["open_dir"] as Vector3) != Vector3.ZERO


static func classify(m: Dictionary) -> Space:
	if m["lateral"] < LATERAL_MIN:
		return Space.OUTDOOR
	if m["roof"] >= ROOF_MIN:
		if m["wall"] < COVERED_WALL_MIN:
			return Space.OUTDOOR
		return Space.LARGE if m["size"] >= LARGE_SIZE else Space.SMALL
	if m["wall"] >= OPEN_WALL_MIN and m["distance"] >= OPEN_DISTANCE:
		return Space.OPEN
	return Space.OUTDOOR


static func is_indoor(world: World3D, at: Vector3) -> bool:
	return space_at(world, at) != Space.OUTDOOR


static func _build_dirs() -> void:
	if not _dirs.is_empty():
		return
	for ring: Array in RINGS:
		var pitch_deg: float = ring[0]
		var pitch: float = deg_to_rad(pitch_deg)
		var count: int = ring[1]
		for k: int in count:
			# 30° 줄은 반 칸 돌려 수평, 60° 줄과 엇갈리게.
			var yaw: float = TAU * float(k) / float(count) + (PI / float(count) if pitch_deg == 30.0 else 0.0)
			_dirs.append(Vector3(cos(pitch) * cos(yaw), sin(pitch), cos(pitch) * sin(yaw)))
			_lengths.append(ring[2])
			_pitches.append(pitch_deg)
