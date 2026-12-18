extends CanvasLayer
## 디버그 콘솔 (오토로드: DevConsole). ` 키(console_toggle)로 열고 닫는다. 에디터에서 실행할 때(디버그 빌드)만 열린다.
## 열려 있는 동안 마우스 커서가 나오고 플레이어 이동 입력은 막힌다 (Player._input_blocked). Esc로도 닫힌다.
## 명령: help, clear, fps [1 | 0], noclip, player.speed [값 | reset], player.placeatme <ID> [수량], lang [ko | en], disable, enable. 명령 이름은 "분류.이름" 꼴 (밑줄 대신 점).
## 콘솔이 열린 채 게임 화면을 왼쪽 클릭하면 마우스 자리로 광선을 쏴 맞은 물체를 고르고 ID(stats의 code)와 노드 이름을 쓴다.
## disable: 고른 물체를 숨기고 충돌, 물리, 처리를 끈다 (지우지 않음). enable: 고른 물체(숨긴 것이 아니면 마지막에 숨긴 것)를 되돌린다.
## 화면 글자는 번역 키(data/translations/text.csv)로 쓴다. 위아래 화살표로 이전 명령을 다시 불러온다.
## player.placeatme: ID 목록(data/object_codes.tres)의 물체를 플레이어 둘레 2m 안에 수량만큼 고르게 놓는다 (바닥 위, 넘치면 위층, 문은 플레이어를 봄).
## (god, 적 속도, 시간대, player.additem은 그 시스템을 가져올 때 더한다)

## 콘솔 창 높이 (화면 높이 비율).
const PANEL_HEIGHT_RATIO: float = 0.4
const SPEED_MIN: float = 0.1
const SPEED_MAX: float = 100.0
## 클릭으로 물체를 고르는 광선 길이(m).
const PICK_DISTANCE: float = 100.0
## player.placeatme: 플레이어 둘레 고리(안쪽 PLACE_INNER ~ 바깥 PLACE_OUTER, m)에 해바라기 씨 배열로 고르게 놓는다.
## 한 층에 물체 바닥 넓이로 들어가는 만큼 놓고, 넘치면 물체 높이만큼 위에 다음 층을 놓는다. 수량 제한은 없고 PLACE_WARN_COUNT를 넘으면 안내만 한다.
const PLACE_INNER: float = 0.6
const PLACE_OUTER: float = 2.0
const PLACE_WARN_COUNT: int = 200
## 한 층에 채우는 비율 (고리 넓이 x 이 값 / 물체 바닥 넓이). 1보다 작아야 서로 덜 겹친다.
const PLACE_PACKING: float = 0.6
## 해바라기 씨 배열의 각도 간격 (황금각, 라디안).
const GOLDEN_ANGLE: float = 2.39996323
const OBJECT_CODES: ObjectCodes = preload("res://data/object_codes.tres")

var is_open: bool = false

var _panel: PanelContainer
var _log: RichTextLabel
var _input_line: LineEdit
var _history: PackedStringArray = PackedStringArray()
## 위아래 화살표로 고른 이전 명령 위치 (_history.size()면 새 입력).
var _history_index: int = 0
## 열기 전 마우스 모드 (닫을 때 되돌림).
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
## fps 1로 켜는 화면 오른쪽 위 FPS 표시 (fps 0으로 끔). 콘솔이 닫혀 있어도 보인다.
var _fps_label: Label
## 콘솔 기록: [번역 키 또는 그대로 쓸 글, 값 사전, 그대로 쓰는지]. 언어가 바뀌면 이것으로 기록을 다시 그린다.
var _entries: Array = []
## 클릭으로 고른 물체, 숨긴 물체들 (숨긴 차례대로).
var _selected: Node3D = null
var _disabled: Array[Node3D] = []

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_set_open(false)
	Settings.changed.connect(_on_settings_changed)


func _on_settings_changed(key: StringName) -> void:
	if key == &"locale":
		_redraw_log()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = PANEL_HEIGHT_RATIO
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.75)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	_panel.add_theme_stylebox_override(&"panel", style)
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.focus_mode = Control.FOCUS_NONE
	column.add_child(_log)
	_input_line = LineEdit.new()
	_input_line.placeholder_text = "CONSOLE_PLACEHOLDER"
	_input_line.text_submitted.connect(_on_submitted)
	_input_line.gui_input.connect(_on_input_line_gui_input)
	column.add_child(_input_line)
	_print_key("CONSOLE_WELCOME")
	_fps_label = Label.new()
	_fps_label.anchor_left = 1.0
	_fps_label.anchor_right = 1.0
	_fps_label.offset_left = -220.0
	_fps_label.offset_right = -8.0
	_fps_label.offset_top = 8.0
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_fps_label.add_theme_constant_override(&"outline_size", 4)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.visible = false
	add_child(_fps_label)


func _process(_delta: float) -> void:
	if _fps_label.visible:
		var fps: float = Engine.get_frames_per_second()
		_fps_label.text = tr("FPS_LINE").format({"fps": roundi(fps), "ms": "%.1f" % (1000.0 / maxf(fps, 0.001))})


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.is_action_pressed(&"console_toggle"):
		_set_open(not is_open)
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_cancel"):
		_set_open(false)
		get_viewport().set_input_as_handled()
	elif is_open and event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and not _panel.get_global_rect().has_point((event as InputEventMouseButton).position):
		_select_at((event as InputEventMouseButton).position)
		get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	if open == is_open and _panel.visible == open:
		return
	is_open = open
	_panel.visible = open
	if open:
		_mouse_mode_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_history_index = _history.size()
		_input_line.clear()
		_input_line.grab_focus()
	else:
		_input_line.release_focus()
		if _mouse_mode_before == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_input_line_gui_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed) or _history.is_empty():
		return
	var key: InputEventKey = event
	if key.keycode == KEY_UP:
		_history_index = maxi(_history_index - 1, 0)
	elif key.keycode == KEY_DOWN:
		_history_index = mini(_history_index + 1, _history.size())
	else:
		return
	_input_line.text = _history[_history_index] if _history_index < _history.size() else ""
	_input_line.caret_column = _input_line.text.length()
	_input_line.accept_event()


func _on_submitted(text: String) -> void:
	_input_line.clear()
	var line: String = text.strip_edges()
	if line.is_empty():
		return
	_history.append(line)
	_history_index = _history.size()
	_print("> " + line)
	_run(line)


func _run(line: String) -> void:
	var parts: PackedStringArray = line.split(" ", false)
	var command: String = parts[0].to_lower()
	var argument: String = parts[1].to_lower() if parts.size() > 1 else ""
	var argument2: String = parts[2].to_lower() if parts.size() > 2 else ""
	match command:
		"help":
			for key: String in ["CONSOLE_HELP_HELP", "CONSOLE_HELP_CLEAR", "CONSOLE_HELP_FPS", "CONSOLE_HELP_NOCLIP", "CONSOLE_HELP_SPEED", "CONSOLE_HELP_PLACE", "CONSOLE_HELP_LANG", "CONSOLE_HELP_SELECT", "CONSOLE_HELP_DISABLE", "CONSOLE_HELP_ENABLE"]:
				_print_key(key)
		"clear":
			_entries.clear()
			_log.clear()
		"fps":
			if argument == "1" or argument == "0":
				_fps_label.visible = argument == "1"
				_print_key("CONSOLE_FPS_STATE", {"state": _on_off(_fps_label.visible)})
			else:
				_print_key("CONSOLE_FPS_USAGE")
		"noclip":
			var player: Player = _player()
			if player:
				player.set_noclip(not player.noclip)
				_print_key("CONSOLE_NOCLIP_STATE", {"state": _on_off(player.noclip)})
		"player.speed":
			_player_speed_command(argument)
		"player.placeatme":
			_place_at_me(argument, argument2)
		"lang":
			_lang_command(argument)
		"disable":
			_disable_selected()
		"enable":
			_enable_selected()
		_:
			_print_key("CONSOLE_UNKNOWN", {"command": command})


## player.speed [값 | reset]: 값이 없으면 지금 속도를 보여 준다.
func _player_speed_command(argument: String) -> void:
	var player: Player = _player()
	if player == null:
		return
	if argument.is_empty():
		_print_key("CONSOLE_SPEED_SHOW", {"speed": "%.2f" % player.walk_speed, "base": "%.2f" % player.base_walk_speed()})
		return
	var speed: float = player.base_walk_speed() if argument == "reset" else _parse_speed(argument)
	if speed < 0.0:
		return
	player.set_walk_speed(speed)
	_print_key("CONSOLE_SPEED_SET", {"speed": "%.2f" % player.walk_speed, "sprint": "%.2f" % player.sprint_speed, "crouch": "%.2f" % player.crouch_speed})


## lang [언어 코드]: 값이 없으면 지금 언어를 보여 준다. 바꾸면 설정(Settings)에 저장한다.
func _lang_command(argument: String) -> void:
	var locales: PackedStringArray = Settings.available_locales()
	var list: String = ", ".join(locales)
	if argument.is_empty():
		_print_key("CONSOLE_LANG_SHOW", {"locale": Settings.locale, "list": list})
	elif not locales.has(argument):
		_print_key("CONSOLE_LANG_UNKNOWN", {"locale": argument, "list": list})
	else:
		Settings.set_value(&"locale", argument)
		_print_key("CONSOLE_LANG_SHOW", {"locale": Settings.locale, "list": list})


## 켜짐/꺼짐 번역 키 (StringName이라 줄을 그릴 때 번역된다).
func _on_off(value: bool) -> StringName:
	return &"CONSOLE_ON" if value else &"CONSOLE_OFF"


## 속도 값(m/s)을 읽는다. 숫자가 아니면 -1. SPEED_MIN ~ SPEED_MAX로 제한.
func _parse_speed(argument: String) -> float:
	if not argument.is_valid_float():
		_print_key("CONSOLE_NOT_NUMBER", {"value": argument})
		return -1.0
	return clampf(argument.to_float(), SPEED_MIN, SPEED_MAX)


## player.placeatme <ID> [수량]: 플레이어 둘레 고리에 고르게 놓는다. 바닥은 위에서 아래로 광선을 쏴 찾는다.
func _place_at_me(code_argument: String, count_argument: String) -> void:
	var code: String = code_argument.to_upper()
	var list: String = ", ".join(OBJECT_CODES.scenes.keys())
	if code.is_empty() or not OBJECT_CODES.scenes.has(code):
		_print_key("CONSOLE_PLACE_UNKNOWN", {"code": code_argument, "list": list})
		return
	var count: int = 1
	if not count_argument.is_empty():
		if not count_argument.is_valid_int() or count_argument.to_int() < 1:
			_print_key("CONSOLE_NOT_NUMBER", {"value": count_argument})
			return
		count = count_argument.to_int()
	var player: Player = _player()
	if player == null:
		return
	if count > PLACE_WARN_COUNT:
		_print_key("CONSOLE_PLACE_MANY")
	var scene: PackedScene = OBJECT_CODES.scenes[code]
	var sample: Node3D = scene.instantiate() as Node3D
	var footprint: Vector3 = _footprint(sample)
	sample.free()
	var ring_area: float = PI * (PLACE_OUTER * PLACE_OUTER - PLACE_INNER * PLACE_INNER)
	var per_layer: int = maxi(int(ring_area * PLACE_PACKING / maxf(footprint.x * footprint.z, 0.0001)), 1)
	var parent: Node = get_tree().current_scene
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var origin: Vector3 = player.global_position
	for i: int in count:
		var layer_index: int = i / per_layer
		var slot: int = i % per_layer
		var in_layer: int = mini(per_layer, count - layer_index * per_layer)
		# 고리 넓이를 고르게 나누도록 반지름을 넓이 비율로 정한다 (해바라기 씨 배열).
		var t: float = (slot + 0.5) / in_layer
		var radius: float = sqrt(lerpf(PLACE_INNER * PLACE_INNER, PLACE_OUTER * PLACE_OUTER, t))
		var spot: Vector3 = origin + Vector3.RIGHT.rotated(Vector3.UP, slot * GOLDEN_ANGLE + layer_index * 0.5) * radius
		var down := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 3.0, spot + Vector3.DOWN * 10.0)
		down.exclude = [player.get_rid()]
		var floor_hit: Dictionary = space.intersect_ray(down)
		spot.y = (floor_hit["position"] as Vector3).y if not floor_hit.is_empty() else origin.y
		var object: Node3D = scene.instantiate() as Node3D
		if OBJECT_CODES.stats.has(code):
			object.set(&"stats", OBJECT_CODES.stats[code])
		# 문은 플레이어를 보게 돌리고, 물리 물건은 바닥에 닿게 올린다. 경첩은 자리를 정한 뒤 붙으므로 add_child 전에 놓는다.
		var away: Vector3 = (spot - origin) * Vector3(1, 0, 1)
		var facing: Basis = Basis.looking_at(away, Vector3.UP) if object is Door and away.length() > 0.01 else Basis.IDENTITY
		var lift: float = _bottom_offset(object) + layer_index * (footprint.y + 0.02)
		object.transform = Transform3D(facing, spot + Vector3.UP * lift)
		parent.add_child(object)
	_print_key("CONSOLE_PLACED", {"code": code, "count": count})


## 물체 충돌 모양의 크기 (x 너비, y 높이, z 깊이, m). 충돌 모양이 없으면 1m 상자.
func _footprint(object: Node3D) -> Vector3:
	var box := AABB()
	var found: bool = false
	for child: Node in object.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node and shape_node.shape:
			var part: AABB = shape_node.transform * shape_node.shape.get_debug_mesh().get_aabb()
			box = part if not found else box.merge(part)
			found = true
	return box.size if found else Vector3.ONE


## 물리 물건의 원점에서 충돌 모양 바닥까지 높이 (바닥에 올려놓을 때 더함). 충돌 모양이 없으면 0.
func _bottom_offset(object: Node3D) -> float:
	if not object is RigidBody3D:
		return 0.0
	var bottom: float = 0.0
	for child: Node in object.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node and shape_node.shape:
			var box: AABB = shape_node.transform * shape_node.shape.get_debug_mesh().get_aabb()
			bottom = minf(bottom, box.position.y)
	return -bottom + 0.01


## 마우스 자리(화면 좌표)로 광선을 쏴 맞은 물체를 고른다. 문짝이나 문틀이면 문 전체.
func _select_at(screen_position: Vector2) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var from: Vector3 = camera.project_ray_origin(screen_position)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(screen_position) * PICK_DISTANCE)
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player:
		query.exclude = [player.get_rid()]
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)
	var collider := hit.get("collider") as Node
	if collider == null:
		_print_key("CONSOLE_NOTHING_HIT")
		return
	_selected = _object_root(collider)
	_print_key("CONSOLE_SELECTED", _object_args(_selected))


## 맞은 충돌체에서 고를 물체: 문(Door)의 조각이면 문, 아니면 그 물체.
func _object_root(node: Node) -> Node3D:
	var walk: Node = node
	while walk:
		if walk is Door:
			return walk as Node3D
		walk = walk.get_parent()
	return node as Node3D


## 물체 ID: 그 물체의 stats 리소스에 적힌 code. 없으면 "ID 없음".
func _object_args(object: Node3D) -> Dictionary:
	var stats: Resource = object.get(&"stats") as Resource if &"stats" in object else null
	var code: String = String(stats.get(&"code")) if stats and &"code" in stats else ""
	return {"code": code if not code.is_empty() else &"CONSOLE_NO_ID", "name": object.name}


func _disable_selected() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_print_key("CONSOLE_NO_SELECTION")
		return
	if not _disabled.has(_selected):
		_set_object_enabled(_selected, false)
		_disabled.append(_selected)
	_print_key("CONSOLE_DISABLED", _object_args(_selected))


func _enable_selected() -> void:
	var target: Node3D = _selected if _selected and is_instance_valid(_selected) and _disabled.has(_selected) else null
	if target == null:
		while not _disabled.is_empty() and not is_instance_valid(_disabled[-1]):
			_disabled.pop_back()
		target = _disabled[-1] if not _disabled.is_empty() else null
	if target == null:
		_print_key("CONSOLE_NOTHING_DISABLED")
		return
	_disabled.erase(target)
	_set_object_enabled(target, true)
	_print_key("CONSOLE_ENABLED", _object_args(target))


## 숨기기: 보이지 않게 하고 처리를 끈다 (물리 몸은 처리가 꺼지면 물리 세계에서 빠진다). CSG 모양은 충돌도 끈다.
func _set_object_enabled(object: Node3D, enabled: bool) -> void:
	object.visible = enabled
	if enabled:
		object.process_mode = object.get_meta(&"console_process_mode", Node.PROCESS_MODE_INHERIT)
		if object.has_meta(&"console_use_collision"):
			(object as CSGShape3D).use_collision = object.get_meta(&"console_use_collision")
	else:
		object.set_meta(&"console_process_mode", object.process_mode)
		object.process_mode = Node.PROCESS_MODE_DISABLED
		if object is CSGShape3D:
			object.set_meta(&"console_use_collision", (object as CSGShape3D).use_collision)
			(object as CSGShape3D).use_collision = false


func _player() -> Player:
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null:
		_print_key("CONSOLE_NO_PLAYER")
	return player


## 번역하지 않고 그대로 쓰는 줄 (입력한 명령).
func _print(text: String) -> void:
	_entries.append([text, {}, true])
	_append_line(text)


## 번역 키 줄. args 값 중 StringName은 번역 키로 보고 그릴 때 번역한다.
func _print_key(key: String, args: Dictionary = {}) -> void:
	_entries.append([key, args, false])
	_append_line(_render(key, args))


func _render(key: String, args: Dictionary) -> String:
	var values: Dictionary = {}
	for name: Variant in args:
		var value: Variant = args[name]
		values[name] = tr(value) if value is StringName else value
	return tr(key).format(values) if not values.is_empty() else tr(key)


## 지금 언어로 기록 전체를 다시 그린다.
func _redraw_log() -> void:
	_log.clear()
	for entry: Array in _entries:
		_append_line(entry[0] if entry[2] else _render(entry[0], entry[1]))


func _append_line(text: String) -> void:
	_log.append_text(text.replace("[", "[lb]") + "\n")
