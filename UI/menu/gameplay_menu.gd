extends VBoxContainer

@export var reset_sound: AudioStream

signal back_requested
signal reset_defaults_requested
signal option_changed(option_key: String, index: int, value: String)

@onready var language_button: Button = $LanguageButton
@onready var rumble_button: Button = $RumbleButton
@onready var screenshake_button: Button = $ScreenshakeButton
@onready var reset_defaults_button: Button = $ResetDefaultsButton
@onready var done_button: Button = $DoneButton

const LANGUAGE_LOCALES: Array[String] = ["en", "pl", "fr", "es", "de"]
const SCREENSHAKE_OPTIONS: Array[String] = ["MENU_SCREENSHAKE_ON", "MENU_SCREENSHAKE_OFF"]
const RUMBLE_OPTIONS: Array[String] = ["MENU_RUMBLE_ON", "MENU_RUMBLE_OFF"]

var _language_index: int = 0
var _screenshake_index: int = 0
var _rumble_index: int = 0

func _ready() -> void:
	_load_initial_state()

	language_button.pressed.connect(_on_language_pressed)
	language_button.gui_input.connect(_on_language_gui_input)

	screenshake_button.pressed.connect(_on_screenshake_pressed)
	screenshake_button.gui_input.connect(_on_screenshake_gui_input)

	rumble_button.pressed.connect(_on_rumble_pressed)
	rumble_button.gui_input.connect(_on_rumble_gui_input)

	reset_defaults_button.pressed.connect(_on_reset_defaults_pressed)
	done_button.pressed.connect(_on_back_requested)

	_apply_language(_language_index, false)
	_apply_screenshake(_screenshake_index, false)
	_apply_rumble(_rumble_index, false)

func _load_initial_state() -> void:
	if not has_node("/root/SaveManager"):
		return

	var settings: Dictionary = SaveManager.SETTINGS_DATA
	if settings.has("Screenshake"):
		_screenshake_index = 0 if bool(settings["Screenshake"]) else 1
	if settings.has("Vibration"):
		_rumble_index = 0 if bool(settings["Vibration"]) else 1
	if settings.has("Language"):
		var saved_lang := str(settings["Language"])
		var idx := LANGUAGE_LOCALES.find(saved_lang)
		if idx != -1:
			_language_index = idx

# --- Language ---

func _on_language_pressed() -> void:
	AudioManager.play_sfx(reset_sound)
	_toggle_language(1)

func _on_language_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		AudioManager.play_sfx(reset_sound)
		_toggle_language(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		AudioManager.play_sfx(reset_sound)
		_toggle_language(1)
		accept_event()

func _toggle_language(delta: int) -> void:
	_language_index = posmod(_language_index + delta, LANGUAGE_LOCALES.size())
	_apply_language(_language_index, true)

func _apply_language(index: int, emit_change: bool) -> void:
	_language_index = posmod(index, LANGUAGE_LOCALES.size())
	var locale := LANGUAGE_LOCALES[_language_index]

	TranslationServer.set_locale(locale)

	if has_node("/root/SaveManager"):
		if emit_change:
			SaveManager.update_setting("Language", locale)
		else:
			SaveManager.SETTINGS_DATA["Language"] = locale

	language_button.text = tr("MENU_LOCALE")
	screenshake_button.text = tr(SCREENSHAKE_OPTIONS[_screenshake_index])
	rumble_button.text = tr(RUMBLE_OPTIONS[_rumble_index])

	if emit_change:
		option_changed.emit("Language", _language_index, locale)

# --- Screenshake ---

func _on_screenshake_pressed() -> void:
	AudioManager.play_sfx(reset_sound)
	_toggle_screenshake(1)

func _on_screenshake_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		AudioManager.play_sfx(reset_sound)
		_toggle_screenshake(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		AudioManager.play_sfx(reset_sound)
		_toggle_screenshake(1)
		accept_event()

func _toggle_screenshake(delta: int) -> void:
	_screenshake_index = posmod(_screenshake_index + delta, SCREENSHAKE_OPTIONS.size())
	_apply_screenshake(_screenshake_index, true)

func _apply_screenshake(index: int, emit_change: bool) -> void:
	_screenshake_index = posmod(index, SCREENSHAKE_OPTIONS.size())
	var is_on := (_screenshake_index == 0)
	var label_key := SCREENSHAKE_OPTIONS[_screenshake_index]

	if emit_change:
		SaveManager.update_setting("Screenshake", is_on)
	else:
		SaveManager.SETTINGS_DATA["Screenshake"] = is_on

	screenshake_button.text = tr(label_key)

	if emit_change:
		option_changed.emit("Screenshake", _screenshake_index, label_key)

# --- Rumble ---

func _on_rumble_pressed() -> void:
	AudioManager.play_sfx(reset_sound)
	_toggle_rumble(1)

func _on_rumble_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		AudioManager.play_sfx(reset_sound)
		_toggle_rumble(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		AudioManager.play_sfx(reset_sound)
		_toggle_rumble(1)
		accept_event()

func _toggle_rumble(delta: int) -> void:
	_rumble_index = posmod(_rumble_index + delta, RUMBLE_OPTIONS.size())
	_apply_rumble(_rumble_index, true)

func _apply_rumble(index: int, emit_change: bool) -> void:
	_rumble_index = posmod(index, RUMBLE_OPTIONS.size())
	var is_on := (_rumble_index == 0)
	var label_key := RUMBLE_OPTIONS[_rumble_index]

	if emit_change:
		SaveManager.update_setting("Vibration", is_on)
	else:
		SaveManager.SETTINGS_DATA["Vibration"] = is_on

	rumble_button.text = tr(label_key)

	if emit_change:
		option_changed.emit("Rumble", _rumble_index, label_key)

func _on_reset_defaults_pressed() -> void:
	AudioManager.play_sfx(reset_sound)
	_apply_screenshake(0, true)
	_apply_rumble(0, true)
	reset_defaults_requested.emit()

func _on_back_requested() -> void:
	back_requested.emit()
