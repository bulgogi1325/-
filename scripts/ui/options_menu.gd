extends CanvasLayer
## 일시 정지 창. Esc(ui_cancel)로 열면 게임이 멈추고 커서가 나온다. 버튼: 계속하기, 설정, 게임 종료.
## "설정"을 누르면 일시 정지 창 대신 설정 창(SettingsWindow)이 뜬다. 설정 창에서 Esc나 "뒤로"를 누르면 일시 정지 창으로 돌아온다.
## 콘솔이 열려 있으면 Esc는 콘솔이 먼저 가져간다. 화면 글자는 번역 키로 쓴다.

var is_open: bool = false

var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_CAPTURED

@onready var _root: Control = $Root
@onready var _pause_panel: Control = $Root/Center
@onready var _settings_window: Control = $Root/SettingsWindow
@onready var _resume_button: Button = $Root/Center/Panel/Column/Resume
@onready var _settings_button: Button = $Root/Center/Panel/Column/Settings
@onready var _quit_button: Button = $Root/Center/Panel/Column/Quit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_resume_button.pressed.connect(set_open.bind(false))
	_settings_button.pressed.connect(_show_settings.bind(true))
	_quit_button.pressed.connect(get_tree().quit)
	_settings_window.back_pressed.connect(_show_settings.bind(false))
	_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if is_open and _settings_window.visible:
		_show_settings(false)
	else:
		set_open(not is_open)
	get_viewport().set_input_as_handled()


func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_root.visible = open
	get_tree().paused = open
	if open:
		_show_settings(false)
		_mouse_mode_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _mouse_mode_before == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## 설정 창과 일시 정지 창 중 하나만 보인다.
func _show_settings(show: bool) -> void:
	_settings_window.visible = show
	_pause_panel.visible = not show
	if show:
		_settings_window.focus_first()
	else:
		_resume_button.grab_focus()
