extends Node
## 소음 이벤트 전달 (오토로드: NoiseBus).
## 소리를 내는 쪽은 emit_noise()만 부르고, 듣는 쪽은 noise_emitted 시그널에만 반응한다.

signal noise_emitted(event: NoiseEvent)

## 소음이 퍼진 범위를 바닥에 잠깐 원(고리)으로 표시한다. 디버그 모드(DebugMode, F3)와 소음 링 버튼이 켜져 있을 때만.
var debug_color: Color = Color(1.0, 0.85, 0.2, 0.8)
var debug_duration: float = 0.6


## instigator: 소리를 일으킨 쪽 (예: 캔을 친 적). 생략하면 없음.
## struck: 소리가 난 곳의 맞은 물체 (예: 탄이 맞은 적 몸). 생략하면 없음.
func emit_noise(position: Vector3, radius: float, source: Node = null, instigator: Node = null, struck: Node = null) -> void:
	if radius <= 0.0:
		return
	var event := NoiseEvent.new(position, radius, source, instigator, struck)
	noise_emitted.emit(event)
	if DebugMode.draws_noise_rings():
		_draw_debug(event)


func _draw_debug(event: NoiseEvent) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var ring := TorusMesh.new()
	ring.inner_radius = maxf(event.radius - 0.08, 0.0)
	ring.outer_radius = event.radius
	ring.rings = 48
	ring.ring_segments = 4

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.albedo_color = debug_color

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = ring
	mesh_instance.material_override = material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(mesh_instance)
	mesh_instance.global_position = event.position + Vector3.UP * 0.05

	var tween: Tween = mesh_instance.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, debug_duration)
	tween.tween_callback(mesh_instance.queue_free)
