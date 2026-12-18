extends Node
## 소음 이벤트 전달 (오토로드: NoiseBus).
## 소리를 내는 쪽은 emit_noise()만 부르고, 듣는 쪽은 noise_emitted 시그널에만 반응한다.

signal noise_emitted(event: NoiseEvent)

## 소음이 퍼진 범위를 바닥에 잠깐 1픽셀 선 원과 반지름 숫자(m)로 표시한다. 디버그 모드(DebugMode, F3)와 소음 버튼이 켜져 있을 때만.
## 가볍게: 반지름 1m 원(선 64개)과 재질은 처음 한 번만 만들어 모든 표시가 같이 쓰고, 원은 반지름만큼 늘린다.
## 사라질 때는 표시마다 GeometryInstance3D.transparency만 바꾼다.
var debug_color: Color = Color(1.0, 0.85, 0.2, 0.8)
var debug_duration: float = 0.6
## 원을 이루는 선 개수.
const DEBUG_CIRCLE_SEGMENTS: int = 64
## 반지름 숫자 글자 크기. 맵 표지판(test_map의 Label3D)과 같게: 기본 글꼴, 64, 기본 pixel_size와 테두리, 거리에 따라 작아짐.
const DEBUG_LABEL_FONT_SIZE: int = 64

var _circle_mesh: ArrayMesh = null
var _circle_material: StandardMaterial3D = null


## instigator: 소리를 일으킨 쪽 (예: 캔을 친 적). 생략하면 없음.
## struck: 소리가 난 곳의 맞은 물체 (예: 탄이 맞은 적 몸). 생략하면 없음.
func emit_noise(position: Vector3, radius: float, source: Node = null, instigator: Node = null, struck: Node = null) -> void:
	if radius <= 0.0:
		return
	var event := NoiseEvent.new(position, radius, source, instigator, struck)
	noise_emitted.emit(event)
	if DebugMode.draws_noise():
		_draw_debug(event)


func _draw_debug(event: NoiseEvent) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	if _circle_mesh == null:
		_build_debug_circle()

	var circle := MeshInstance3D.new()
	circle.mesh = _circle_mesh
	circle.material_override = _circle_material
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(circle)
	circle.global_position = event.position + Vector3.UP * 0.05
	circle.scale = Vector3(event.radius, 1.0, event.radius)

	# 반지름 숫자: 원 위 가장자리(바라보는 쪽과 상관없이 북쪽)에, 늘 카메라를 보고 벽 뒤에서도 보인다.
	var label := Label3D.new()
	label.text = "%.1f" % event.radius
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = DEBUG_LABEL_FONT_SIZE
	label.modulate = debug_color
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(label)
	label.global_position = event.position + Vector3(0.0, 0.3, -event.radius)

	var tween: Tween = circle.create_tween().set_parallel()
	tween.tween_property(circle, "transparency", 1.0, debug_duration)
	tween.tween_property(label, "transparency", 1.0, debug_duration)
	tween.chain().tween_callback(func() -> void:
		circle.queue_free()
		label.queue_free())


func _build_debug_circle() -> void:
	var points := PackedVector3Array()
	for i: int in DEBUG_CIRCLE_SEGMENTS + 1:
		var angle: float = TAU * i / DEBUG_CIRCLE_SEGMENTS
		points.append(Vector3(cos(angle), 0.0, sin(angle)))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	_circle_mesh = ArrayMesh.new()
	_circle_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP, arrays)

	_circle_material = StandardMaterial3D.new()
	_circle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_circle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_circle_material.no_depth_test = true
	_circle_material.albedo_color = debug_color
