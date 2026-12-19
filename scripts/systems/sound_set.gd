class_name SoundSet
extends Resource
## 한 가지 소리(발소리 한 동작 등)의 후보 묶음. 소리마다 .tres 하나 (data/sounds/).
## 재생할 때마다 후보 하나를 무작위로 고르고(바로 앞과 같은 것은 피함), 높낮이를 pitch_min ~ pitch_max에서 무작위로 바꾼다.
## 녹음마다 크기가 달라 volumes_db로 후보마다 맞춘다.
## 소리가 난 곳의 울림 공간(IndoorProbe)에 맞는 잔향 버스(default_bus_layout.tres)로 보낸다. 실외는 Master.

const SPACE_BUSES: Dictionary = {
	IndoorProbe.Space.SMALL: &"IndoorSmall",
	IndoorProbe.Space.LARGE: &"IndoorLarge",
	IndoorProbe.Space.OPEN: &"IndoorOpen",
}

@export var streams: Array[AudioStream] = []
## 후보마다 더하는 소리 크기(dB). 비거나 모자라면 0.
@export var volumes_db: PackedFloat32Array = PackedFloat32Array()
## 묶음 전체에 더하는 소리 크기(dB).
@export var volume_db: float = 0.0
@export var pitch_min: float = 0.95
@export var pitch_max: float = 1.05
## 소리 크기가 줄기 시작하는 거리(m, AudioStreamPlayer3D.unit_size)와 들리는 최대 거리(m, 0이면 끝 없음).
@export var unit_size: float = 10.0
@export var max_distance: float = 0.0

var _last: int = -1


## at(월드 위치)에서 한 번 재생한다. follow가 있으면 그 노드에 붙어 따라다닌다. 재생기를 돌려준다 (후보가 없으면 null).
## volume_offset_db: 이번 재생만 더하는 소리 크기 (웅크리기, 떨어진 높이 등).
func play_3d(context: Node, at: Vector3, follow: Node3D = null, volume_offset_db: float = 0.0) -> AudioStreamPlayer3D:
	if streams.is_empty() or context == null or not context.is_inside_tree():
		return null
	var i: int = randi() % streams.size()
	if streams.size() > 1 and i == _last:
		i = (i + 1 + randi() % (streams.size() - 1)) % streams.size()
	_last = i
	var stream: AudioStream = streams[i]
	if stream == null:
		return null
	var parent: Node = follow if follow != null else context.get_tree().current_scene
	if parent == null:
		return null
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db + volume_offset_db + (volumes_db[i] if i < volumes_db.size() else 0.0)
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	player.unit_size = unit_size
	player.max_distance = max_distance
	parent.add_child(player)
	if follow != null:
		player.position = Vector3.ZERO
	else:
		player.global_position = at
	# 소리가 난 곳의 울림 공간에 맞는 잔향 버스로 (버스가 없으면 Master).
	var bus: StringName = SPACE_BUSES.get(IndoorProbe.space_at(player.get_world_3d(), player.global_position), &"Master")
	if AudioServer.get_bus_index(bus) >= 0:
		player.bus = bus
	player.play()
	player.finished.connect(player.queue_free)
	# finished가 오지 않는 경우(소리 장치 없음 등)에도 소리 길이가 지나면 지운다.
	context.get_tree().create_timer(stream.get_length() / player.pitch_scale + 0.5, false).timeout.connect(func() -> void:
		if is_instance_valid(player):
			player.queue_free())
	return player
