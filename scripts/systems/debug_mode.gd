extends Node
## 디버그 모드 (오토로드: DebugMode). F3(debug_toggle)으로 켜고 끈다. 처음에는 꺼져 있다.
## 에디터에서 실행할 때(디버그 빌드)만 켤 수 있다. 켜지면 화면 위에 버튼 줄(DebugPanel)이 뜨고,
## 버튼으로 소음 링과 정보 표시를 따로 켜고 끈다. 디버그 모드가 꺼져 있으면 모두 보이지 않는다.
## 디버그 모드가 켜진 동안 Alt(debug_cursor)를 누르고 있으면 마우스 커서가 나와 버튼을 누를 수 있고, 떼면 다시 숨는다.
## (탄도 줄, 충돌 선, 적 머리 위 글자는 그 시스템을 가져올 때 여기에 버튼을 더한다)

signal toggled(enabled: bool)
## 버튼 하나의 켜짐이 바뀌었을 때.
signal options_changed

## 막힌 레이(선) 끝 X 표시의 크기(m, 한 획 길이의 절반). 모든 디버그 레이가 함께 쓴다.
const BLOCK_MARK_SIZE: float = 0.04

var enabled: bool = false
## 버튼별 켜짐: 소음 링, 정보 표시.
var noise_rings: bool = true
var show_stats: bool = true

## Alt로 커서를 꺼낸 상태인지. 뗄 때 이 경우에만 마우스를 다시 잡는다.
var _cursor_shown: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed(&"debug_toggle"):
		set_enabled(not enabled)


func _process(_delta: float) -> void:
	var want_cursor: bool = enabled and Input.is_action_pressed(&"debug_cursor")
	if want_cursor:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_cursor_shown = true
	elif _cursor_shown:
		_cursor_shown = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## from -> to 레이가 to에서 막혔을 때 그릴 X: 레이와 수직인 면의 두 획 (PRIMITIVE_LINES용 점 4개).
## 레이와 같은 색으로 그린다 (CLAUDE.md 디버그 표시 규칙).
func block_mark_lines(from: Vector3, to: Vector3) -> PackedVector3Array:
	var direction: Vector3 = (to - from).normalized()
	var side: Vector3 = direction.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = direction.cross(Vector3.RIGHT)
	side = side.normalized()
	var up: Vector3 = side.cross(direction).normalized()
	var a: Vector3 = (side + up) * BLOCK_MARK_SIZE
	var b: Vector3 = (side - up) * BLOCK_MARK_SIZE
	return PackedVector3Array([to - a, to + a, to - b, to + b])


## 소음 링을 그릴지 (디버그 모드와 버튼 모두 켜짐).
func draws_noise_rings() -> bool:
	return enabled and noise_rings


func set_enabled(value: bool) -> void:
	enabled = value
	toggled.emit(enabled)


func set_noise_rings(value: bool) -> void:
	noise_rings = value
	options_changed.emit()


func set_show_stats(value: bool) -> void:
	show_stats = value
	options_changed.emit()
