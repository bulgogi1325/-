extends Node
## 게임 설정 (오토로드: Settings). 값을 바꾸면 바로 적용하고 user://settings.cfg에 저장한다. 시작할 때 불러온다.
## 다른 노드는 값을 읽거나 changed 시그널을 듣는다 (예: 플레이어는 감도와 시야각).

## 설정 하나가 바뀌었을 때 (key: 아래 변수 이름).
signal changed(key: StringName)

const SAVE_PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
const MOUSE_SENSITIVITY_MIN: float = 0.1
const MOUSE_SENSITIVITY_MAX: float = 3.0
const FOV_MIN: float = 60.0
const FOV_MAX: float = 100.0
## 번역이 비어 있을 때 쓰는 언어 (project.godot의 fallback과 같음).
const DEFAULT_LOCALE: String = "ko"
## 키 설정을 저장하는 칸 (동작 이름 -> 입력 이벤트 하나).
const CONTROLS_SECTION: String = "controls"
## 설정의 조작 탭에서 바꿀 수 있는 동작 (보이는 차례대로). 화면 이름은 번역 키 ACTION_<동작 이름 대문자>.
## 새 입력을 만들면 콘솔과 디버그 키 말고는 모두 여기에 넣는다.
const REBINDABLE_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"sprint", &"crouch", &"jump", &"lean_left", &"lean_right",
	&"interact", &"fire", &"aim", &"carry_farther", &"carry_closer",
]

## 마우스 감도 배율 (플레이어의 mouse_sensitivity에 곱함).
var mouse_sensitivity: float = 1.0
## 세로 시야각(도).
var fov: float = 75.0
## 전체 볼륨 (0 ~ 1, Master 버스).
var master_volume: float = 1.0
var fullscreen: bool = false
var vsync: bool = true
## 언어 코드 (번역표 data/translations/text.csv의 열 이름).
var locale: String = DEFAULT_LOCALE

## project.godot에 적힌 처음 키 (기본값으로 되돌릴 때 씀). 동작 이름 -> InputEvent 배열.
var _default_events: Dictionary = {}


func _ready() -> void:
	for action: StringName in REBINDABLE_ACTIONS:
		_default_events[action] = InputMap.action_get_events(action).duplicate()
	_load()
	_load_controls()
	for key: StringName in [&"master_volume", &"fullscreen", &"vsync", &"locale"]:
		_apply(key)


## 값을 바꾸고 적용, 저장한 뒤 changed를 보낸다. 범위를 벗어난 값은 잘라 낸다.
func set_value(key: StringName, value: Variant) -> void:
	match key:
		&"mouse_sensitivity":
			value = clampf(float(value), MOUSE_SENSITIVITY_MIN, MOUSE_SENSITIVITY_MAX)
		&"fov":
			value = clampf(float(value), FOV_MIN, FOV_MAX)
		&"master_volume":
			value = clampf(float(value), 0.0, 1.0)
		&"locale":
			if not available_locales().has(str(value)):
				return
	set(key, value)
	_apply(key)
	_save()
	changed.emit(key)


## 번역표에 있는 언어 코드들 (등록된 번역 리소스에서 읽는다).
func available_locales() -> PackedStringArray:
	var result := PackedStringArray()
	for code: String in TranslationServer.get_loaded_locales():
		if not result.has(code):
			result.append(code)
	result.sort()
	return result


func _apply(key: StringName) -> void:
	match key:
		&"master_volume":
			var bus: int = AudioServer.get_bus_index(&"Master")
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
			AudioServer.set_bus_mute(bus, master_volume <= 0.0)
		&"fullscreen":
			if DisplayServer.get_name() == "headless":
				return
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		&"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		&"locale":
			TranslationServer.set_locale(locale)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	for key: String in ["mouse_sensitivity", "fov", "master_volume", "fullscreen", "vsync", "locale"]:
		var value: Variant = config.get_value(SECTION, key, get(key))
		if typeof(value) == typeof(get(key)):
			set(key, value)
	if not available_locales().has(locale):
		locale = DEFAULT_LOCALE


func _save() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in ["mouse_sensitivity", "fov", "master_volume", "fullscreen", "vsync", "locale"]:
		config.set_value(SECTION, key, get(key))
	config.save(SAVE_PATH)


## 동작의 지금 키 (첫 입력 이벤트). 없으면 null.
func get_binding(action: StringName) -> InputEvent:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return events[0] if not events.is_empty() else null


## 동작의 키를 event 하나로 바꾼다. 다른 동작이 이미 그 키를 쓰면 두 동작의 키를 서로 바꾼다. 저장하고 changed(&"controls")를 보낸다.
func rebind(action: StringName, event: InputEvent) -> void:
	var clean: InputEvent = _clean_event(event)
	if clean == null or not REBINDABLE_ACTIONS.has(action):
		return
	var old: InputEvent = get_binding(action)
	for other: StringName in REBINDABLE_ACTIONS:
		if other != action and _same_input(get_binding(other), clean):
			_set_events(other, [old] if old else [])
	_set_events(action, [clean])
	_save_controls()
	changed.emit(&"controls")


## 모든 키를 project.godot의 처음 키로 되돌린다.
func reset_controls() -> void:
	for action: StringName in REBINDABLE_ACTIONS:
		_set_events(action, _default_events.get(action, []))
	_save_controls()
	changed.emit(&"controls")


## 키를 화면에 보일 글자로 (키보드는 지금 자판 배열의 글자, 마우스는 번역 키).
func event_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code: Key = key.keycode
		if key.physical_keycode != KEY_NONE:
			# 화면 없는 실행(headless)은 자판 배열을 모르므로 물리 키 이름을 그대로 쓴다.
			code = key.physical_keycode if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return tr("INPUT_MOUSE_LEFT")
			MOUSE_BUTTON_RIGHT:
				return tr("INPUT_MOUSE_RIGHT")
			MOUSE_BUTTON_MIDDLE:
				return tr("INPUT_MOUSE_MIDDLE")
			MOUSE_BUTTON_WHEEL_UP:
				return tr("INPUT_WHEEL_UP")
			MOUSE_BUTTON_WHEEL_DOWN:
				return tr("INPUT_WHEEL_DOWN")
			var other:
				return tr("INPUT_MOUSE_BUTTON").format({"n": other})
	return tr("INPUT_NONE")


## 누른 입력을 저장할 모양으로 (키보드는 물리 키, 마우스는 버튼 번호만). 쓸 수 없는 입력이면 null.
func _clean_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var source := event as InputEventKey
		var key := InputEventKey.new()
		key.physical_keycode = source.physical_keycode if source.physical_keycode != KEY_NONE else source.keycode
		return key
	if event is InputEventMouseButton:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = (event as InputEventMouseButton).button_index
		return mouse
	return null


func _same_input(a: InputEvent, b: InputEvent) -> bool:
	if a == null or b == null:
		return false
	if a is InputEventKey and b is InputEventKey:
		var ka := a as InputEventKey
		var kb := b as InputEventKey
		var code_a: Key = ka.physical_keycode if ka.physical_keycode != KEY_NONE else ka.keycode
		var code_b: Key = kb.physical_keycode if kb.physical_keycode != KEY_NONE else kb.keycode
		return code_a == code_b
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	return false


func _set_events(action: StringName, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func _load_controls() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK or not config.has_section(CONTROLS_SECTION):
		return
	for action: StringName in REBINDABLE_ACTIONS:
		var event: Variant = config.get_value(CONTROLS_SECTION, String(action), null)
		if event is InputEvent:
			_set_events(action, [_clean_event(event)])


## 키 설정만 다시 쓴다 (다른 설정 값은 그대로).
func _save_controls() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	if config.has_section(CONTROLS_SECTION):
		config.erase_section(CONTROLS_SECTION)
	for action: StringName in REBINDABLE_ACTIONS:
		var event: InputEvent = get_binding(action)
		if event:
			config.set_value(CONTROLS_SECTION, String(action), event)
	config.save(SAVE_PATH)
