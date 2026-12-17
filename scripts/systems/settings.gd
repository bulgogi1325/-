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


func _ready() -> void:
	_load()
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
			# 창 제목도 지금 언어의 게임 이름으로 (번역 키 GAME_TITLE).
			if DisplayServer.get_name() != "headless":
				get_window().title = tr("GAME_TITLE")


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
	for key: String in ["mouse_sensitivity", "fov", "master_volume", "fullscreen", "vsync", "locale"]:
		config.set_value(SECTION, key, get(key))
	config.save(SAVE_PATH)
