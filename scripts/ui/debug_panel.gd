extends Control
## 디버그 버튼 줄과 정보 표시. 디버그 모드(DebugMode, F3)가 켜져 있을 때만 보인다.
## 버튼은 누를 때마다 켜짐/꺼짐이 바뀌고, 켜진 버튼은 눌린 모양이다. 커서는 Alt를 누르는 동안 나온다(DebugMode).
## 화면 글자는 번역 키(data/translations/text.csv)로 쓴다.
## 정보는 정보 버튼이 켜져 있을 때 stats_interval초마다 갱신한다.

## 플레이어 (이 패널은 플레이어 씬 안 DebugLayer 아래에 있다).
@export var player_path: NodePath = ^"../.."
## 정보 갱신 간격(초).
@export var stats_interval: float = 0.25

var _stats_timer: float = 0.0

@onready var _player: Player = get_node_or_null(player_path) as Player
@onready var _noise_button: Button = $Buttons/NoiseRings
@onready var _stats_button: Button = $Buttons/Stats
@onready var _stats_label: Label = $StatsLabel


func _ready() -> void:
	_noise_button.button_pressed = DebugMode.noise_rings
	_stats_button.button_pressed = DebugMode.show_stats
	_noise_button.toggled.connect(DebugMode.set_noise_rings)
	_stats_button.toggled.connect(DebugMode.set_show_stats)
	DebugMode.toggled.connect(_on_debug_changed.unbind(1))
	DebugMode.options_changed.connect(_on_debug_changed)
	_on_debug_changed()


func _on_debug_changed() -> void:
	visible = DebugMode.enabled
	_stats_label.visible = DebugMode.show_stats
	_stats_timer = 0.0


func _process(delta: float) -> void:
	if not visible or not _stats_label.visible:
		return
	_stats_timer -= delta
	if _stats_timer > 0.0:
		return
	_stats_timer = stats_interval
	_stats_label.text = _build_stats()


func _build_stats() -> String:
	var lines: PackedStringArray = []
	var fps: float = Performance.get_monitor(Performance.TIME_FPS)
	lines.append(tr("DEBUG_FPS").format({"fps": roundi(fps), "ms": "%.1f" % (1000.0 / maxf(fps, 1.0))}))
	if _player:
		var p: Vector3 = _player.global_position
		var flat := Vector3(_player.velocity.x, 0.0, _player.velocity.z)
		lines.append(tr("DEBUG_POSITION").format({"pos": "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]}))
		lines.append(tr("DEBUG_SPEED").format({"speed": "%.2f" % flat.length()}))
		lines.append(tr("DEBUG_STATE").format({"state": tr(_state_key())}))
		lines.append(tr("DEBUG_LAST_NOISE").format({"radius": "%.1f" % _player.last_noise_radius}))
	return "\n".join(lines)


## 지금 상태의 번역 키.
func _state_key() -> String:
	if _player.noclip:
		return "STATE_NOCLIP"
	if not _player.is_on_floor():
		return "STATE_AIR"
	if _player.is_crouching:
		return "STATE_CROUCH"
	if _player.is_sprinting:
		return "STATE_SPRINT"
	if Vector2(_player.velocity.x, _player.velocity.z).length() >= 0.5:
		return "STATE_WALK"
	return "STATE_IDLE"
