extends CanvasLayer
## 디버그 콘솔 (오토로드: DevConsole). ` 키(console_toggle)로 열고 닫는다. 에디터에서 실행할 때(디버그 빌드)만 열린다.
## 열려 있는 동안 마우스 커서가 나오고 플레이어 이동 입력은 막힌다 (Player._input_blocked). Esc로도 닫힌다.
## 명령: help, clear, fps [1 | 0], noclip, player_speed [값 | reset], lang [ko | en].
## 화면 글자는 번역 키(data/translations/text.csv)로 쓴다. 위아래 화살표로 이전 명령을 다시 불러온다.
## (god, 적 속도, 시간대, 클릭한 물체 코드 보기는 그 시스템을 가져올 때 더한다)

## 콘솔 창 높이 (화면 높이 비율).
const PANEL_HEIGHT_RATIO: float = 0.4
const SPEED_MIN: float = 0.1
const SPEED_MAX: float = 100.0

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
	match command:
		"help":
			for key: String in ["CONSOLE_HELP_FPS", "CONSOLE_HELP_NOCLIP", "CONSOLE_HELP_SPEED", "CONSOLE_HELP_LANG", "CONSOLE_HELP_CLEAR"]:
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
		"player_speed":
			_player_speed_command(argument)
		"lang":
			_lang_command(argument)
		_:
			_print_key("CONSOLE_UNKNOWN", {"command": command})


## player_speed [값 | reset]: 값이 없으면 지금 속도를 보여 준다.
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
