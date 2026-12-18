extends Control
## 설정 창. 바꾸는 즉시 Settings(오토로드)에 넘겨 적용, 저장한다. "뒤로"를 누르면 back_pressed를 보낸다.
## 일시 정지 창(OptionsMenu) 안에서 쓰고, 나중에 시작 화면에서도 그대로 쓴다.
## 탭 두 개: 게임(감도, 화면, 언어 등), 조작(Settings.REBINDABLE_ACTIONS의 키 바꾸기. 버튼을 누르고 새 키나 마우스 버튼을 누르면 바뀐다, Esc는 취소).
## 화면 글자는 번역 키(data/translations/text.csv)로 쓴다. 칸 이름(Label), 버튼, 고르기 항목은 Godot가 자동 번역한다.

signal back_pressed

var _language: OptionButton
## 조작 탭: 동작 이름 -> 키 버튼. 새 키를 기다리는 동작 (없으면 &"").
var _bind_buttons: Dictionary = {}
var _waiting_action: StringName = &""

@onready var _tabs: TabContainer = $Center/Panel/Column/Tabs
@onready var _rows: GridContainer = $Center/Panel/Column/Tabs/General/Rows
@onready var _control_rows: GridContainer = $Center/Panel/Column/Tabs/Controls/Margin/Column/Rows
@onready var _reset_button: Button = $Center/Panel/Column/Tabs/Controls/Margin/Column/Reset
@onready var _back_button: Button = $Center/Panel/Column/Back


func _ready() -> void:
	_back_button.pressed.connect(back_pressed.emit)
	_add_slider(&"mouse_sensitivity", "OPT_MOUSE_SENS", Settings.MOUSE_SENSITIVITY_MIN, Settings.MOUSE_SENSITIVITY_MAX, 0.05, "%.2fx")
	_add_slider(&"fov", "OPT_FOV", Settings.FOV_MIN, Settings.FOV_MAX, 1.0, "%d°")
	_add_slider(&"master_volume", "OPT_MASTER_VOLUME", 0.0, 1.0, 0.01, "%d%%", 100.0)
	var window_mode: OptionButton = _add_choice("OPT_WINDOW_MODE", ["OPT_WINDOWED", "OPT_FULLSCREEN"], 1 if Settings.fullscreen else 0)
	window_mode.item_selected.connect(func(index: int) -> void: Settings.set_value(&"fullscreen", index == 1))
	var vsync := CheckButton.new()
	vsync.button_pressed = Settings.vsync
	vsync.toggled.connect(func(on: bool) -> void: Settings.set_value(&"vsync", on))
	_add_row("OPT_VSYNC", vsync)
	_language = _add_choice("OPT_LANGUAGE", [], 0)
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_fill_languages()
	_language.item_selected.connect(func(index: int) -> void: Settings.set_value(&"locale", _language.get_item_metadata(index)))
	_tabs.set_tab_title(0, "OPT_TAB_GENERAL")
	_tabs.set_tab_title(1, "OPT_TAB_CONTROLS")
	_build_controls()
	_reset_button.pressed.connect(func() -> void:
		_waiting_action = &""
		Settings.reset_controls())
	Settings.changed.connect(func(key: StringName) -> void:
		if key == &"controls" or key == &"locale":
			_refresh_bindings())


## 새 키를 기다리는 동안: 키보드 키나 마우스 버튼(휠 포함)을 누르면 그 키로 바꾼다. Esc는 취소. 그 입력은 다른 곳으로 넘기지 않는다.
func _input(event: InputEvent) -> void:
	if _waiting_action == &"" or not is_visible_in_tree():
		return
	var pressed_key: bool = event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo
	var pressed_mouse: bool = event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	if not pressed_key and not pressed_mouse:
		return
	get_viewport().set_input_as_handled()
	var action: StringName = _waiting_action
	_waiting_action = &""
	if pressed_key and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_refresh_bindings()
		return
	Settings.rebind(action, event)
	_refresh_bindings()


func _build_controls() -> void:
	for action: StringName in Settings.REBINDABLE_ACTIONS:
		var label := Label.new()
		label.text = "ACTION_" + String(action).to_upper()
		_control_rows.add_child(label)
		var button := Button.new()
		button.custom_minimum_size.x = 180.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.pressed.connect(func() -> void:
			_waiting_action = action
			_refresh_bindings())
		_control_rows.add_child(button)
		_bind_buttons[action] = button
	_refresh_bindings()


func _refresh_bindings() -> void:
	for action: StringName in _bind_buttons:
		var button: Button = _bind_buttons[action]
		button.text = tr("OPT_PRESS_KEY") if action == _waiting_action else Settings.event_text(Settings.get_binding(action))


## 창을 열 때 첫 칸에 초점을 준다.
func focus_first() -> void:
	_back_button.grab_focus()


## 슬라이더 한 줄: 설정 값 key를 min ~ max로 고른다. 옆 글자는 value_format(값 x display_scale).
func _add_slider(key: StringName, label_key: String, min_value: float, max_value: float, step: float, value_format: String, display_scale: float = 1.0) -> void:
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = float(Settings.get(key))
	slider.custom_minimum_size.x = 220.0
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value_label := Label.new()
	value_label.custom_minimum_size.x = 56.0
	value_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(slider)
	box.add_child(value_label)
	var show_value := func(value: float) -> void:
		var shown: float = value * display_scale
		value_label.text = value_format % (roundi(shown) if value_format.contains("%d") else shown)
	show_value.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		show_value.call(value)
		Settings.set_value(key, value))
	_add_row(label_key, box)


## 고르기 한 줄. item_keys는 번역 키.
func _add_choice(label_key: String, item_keys: Array, selected: int) -> OptionButton:
	var choice := OptionButton.new()
	for item_key: String in item_keys:
		choice.add_item(item_key)
	if choice.item_count > 0:
		choice.select(selected)
	_add_row(label_key, choice)
	return choice


func _add_row(label_key: String, control: Control) -> void:
	var label := Label.new()
	label.text = label_key
	_rows.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(control)


## 언어 고르기: 번역표에 있는 언어마다 그 언어로 쓴 이름(LANG_NAME)을 보인다.
func _fill_languages() -> void:
	_language.clear()
	for code: String in Settings.available_locales():
		var translation: Translation = TranslationServer.get_translation_object(code)
		var name: String = String(translation.get_message(&"LANG_NAME")) if translation else code
		_language.add_item(name if not name.is_empty() else code)
		_language.set_item_metadata(_language.item_count - 1, code)
		if code == Settings.locale:
			_language.select(_language.item_count - 1)
