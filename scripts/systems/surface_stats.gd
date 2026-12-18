class_name SurfaceStats
extends Resource
## 물체 겉면의 재질 (data/surfaces/*.tres). 물체(충돌체)에 메타 "surface"로 붙인다. 붙이지 않은 물체는 DEFAULT 재질.
## 지금은 발소리만 있다. 총알 관통 단계 같은 탄도 값은 사격을 만들 때 더한다.

## 메타 "surface"가 없는 물체의 재질.
const DEFAULT_PATH: String = "res://data/surfaces/dirt.tres"
const META: StringName = &"surface"

## 화면에 보일 이름의 번역 키 (디버그, 시험 맵 표시용).
@export var name_key: String = ""

@export_group("Footsteps")
## 이 재질을 밟을 때 발소리: 걷기(웅크리기는 걷기를 작게), 달리기, 점프 시작, 착지. 비우면 걷기 소리로 대신한다.
@export var footstep_walk: SoundSet
@export var footstep_run: SoundSet
@export var footstep_jump: SoundSet
@export var footstep_land: SoundSet

static var _default: SurfaceStats


## 메타 "surface"가 없는 물체의 재질 (처음 부를 때 불러 둔다).
static func default_surface() -> SurfaceStats:
	if _default == null:
		_default = load(DEFAULT_PATH) as SurfaceStats
	return _default


## 물체의 재질: 메타 "surface"가 있으면 그것, 없으면 기본 재질.
static func of(collider: Object) -> SurfaceStats:
	if collider != null and collider.has_meta(META):
		var surface: SurfaceStats = collider.get_meta(META) as SurfaceStats
		if surface != null:
			return surface
	return default_surface()


func walk() -> SoundSet:
	return footstep_walk


func run() -> SoundSet:
	return footstep_run if footstep_run != null else footstep_walk


func jump() -> SoundSet:
	return footstep_jump


func land() -> SoundSet:
	return footstep_land if footstep_land != null else footstep_walk
