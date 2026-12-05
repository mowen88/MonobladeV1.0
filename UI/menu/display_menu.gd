extends VBoxContainer

@export var reset_sound: AudioStream

signal back_requested
signal reset_defaults_requested
signal option_changed(option_key: String, index: int, value: String)

@onready var fullscreen_button: Button = $FullscreenButton
@onready var v_sync_button: Button = $VSyncButton
@onready var fps_button: Button = $FPSButton

@onready var reset_defaults_button: Button = $ResetDefaultsButton
@onready var done_button: Button = $DoneButton

const FULLSCREEN_OPTIONS: Array[String] = ["MENU_FULLSCREEN", "MENU_WINDOWED", "MENU_BORDERLESS"]
const VSYNC_OPTIONS: Array[String] = ["MENU_VSYNC_ON", "MENU_VSYNC_OFF"]
const FPS_OPTIONS: Array[String] = ["MENU_30_FPS", "MENU_60_FPS", "MENU_120_FPS", "MENU_UNCAPPED_FPS"]
const FPS_VALUES: Array[int] = [30, 60, 120, 0]

var _fullscreen_index: int = 0
var _v_sync_index: int = 0
var _fps_index: int = 1

func _ready() -> void:
	_load_initial_state()

	fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	fullscreen_button.gui_input.connect(_on_fullscreen_gui_input)

	v_sync_button.pressed.connect(_on_v_sync_pressed)
	v_sync_button.gui_input.connect(_on_v_sync_gui_input)

	fps_button.pressed.connect(_on_fps_pressed)
	fps_button.gui_input.connect(_on_fps_gui_input)

	reset_defaults_button.pressed.connect(_on_reset_defaults_pressed)
	done_button.pressed.connect(_on_back_requested)

	_apply_fullscreen(_fullscreen_index, false)
	_apply_v_sync(_v_sync_index, false)
	_apply_fps(_fps_index, false)
	refresh_labels()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready() and is_visible_in_tree():
		refresh_labels()

func refresh_labels() -> void:
	if fullscreen_button:
		fullscreen_button.text = tr(FULLSCREEN_OPTIONS[_fullscreen_index])
	if v_sync_button:
		v_sync_button.text = tr(VSYNC_OPTIONS[_v_sync_index])
	if fps_button:
		fps_button.text = tr(FPS_OPTIONS[_fps_index])

func _load_initial_state() -> void:
	if not has_node("/root/SaveManager"):
		return

	var settings: Dictionary = SaveManager.SETTINGS_DATA
	if settings.has("Fullscreen"):
		var saved_fs: Variant = settings["Fullscreen"]
		if saved_fs is int:
			_fullscreen_index = clampi(int(saved_fs), 0, FULLSCREEN_OPTIONS.size() - 1)
		elif saved_fs is bool:
			_fullscreen_index = 0 if saved_fs else 1
		else:
			var idx := FULLSCREEN_OPTIONS.find(str(saved_fs))
			if idx != -1:
				_fullscreen_index = idx
	if settings.has("VSync"):
		_v_sync_index = 0 if bool(settings["VSync"]) else 1
	if settings.has("FPS"):
		var saved_fps: Variant = settings["FPS"]
		if saved_fps is int or saved_fps is float:
			var idx := FPS_VALUES.find(int(saved_fps))
			if idx != -1:
				_fps_index = idx
		else:
			var idx := FPS_OPTIONS.find(str(saved_fps))
			if idx != -1:
				_fps_index = idx

# --- Fullscreen / Display Mode ---

func _on_fullscreen_pressed() -> void:
	AudioManager.play_sfx(reset_sound)
	_toggle_fullscreen(1)

func _on_fullscreen_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		AudioManager.play_sfx(reset_sound)
		_toggle_fullscreen(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		AudioManager.play_sfx(reset_sound)
		_toggle_fullscreen(1)
		accept_event()

func _toggle_fullscreen(delta: int) -> void:
	_fullscreen_index = posmod(_fullscreen_index + delta, FULLSCREEN_OPTIONS.size())
	_apply_fullscreen(_fullscreen_index, true)

func _apply_fullscreen(index: int, emit_change: bool) -> void:
	_fullscreen_index = posmod(index, FULLSCREEN_OPTIONS.size())
	var label_key := FULLSCREEN_OPTIONS[_fullscreen_index]

	match _fullscreen_index:
		0: # Fullscreen (Exclusive)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		1: # Windowed
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		2: # Borderless (Borderless Fullscreen)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	if has_node("/root/SaveManager"):
		if emit_change:
			SaveManager.update_setting("Fullscreen", label_key)
		else:
			SaveManager.SETTINGS_DATA["Fullscreen"] = label_key

	fullscreen_button.text = tr(label_key)

	if emit_change:
		option_changed.emit("Fullscreen", _fullscreen_index, label_key)

# --- VSync ---

func _on_v_sync_pressed() -> void:
	AudioManager.play_sfx(reset_sound)
	_toggle_v_sync(1)

func _on_v_sync_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		AudioManager.play_sfx(reset_sound)
		_toggle_v_sync(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		AudioManager.play_sfx(reset_sound)
		_toggle_v_sync(1)
		accept_event()

func _toggle_v_sync(delta: int) -> void:
	_v_sync_index = posmod(_v_sync_index + delta, VSYNC_OPTIONS.size())
	_apply_v_sync(_v_sync_index, true)

func _apply_v_sync(index: int, emit_change: bool) -> void:
	_v_sync_index = posmod(index, VSYNC_OPTIONS.size())
	var is_on := (_v_sync_index == 0)
	var label_key := VSYNC_OPTIONS[_v_sync_index]

	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if is_on else DisplayServer.VSYNC_DISABLED
	)

	if has_node("/root/SaveManager"):
		if emit_change:
			SaveManager.update_setting("VSync", is_on)
		else:
			SaveManager.SETTINGS_DATA["VSync"] = is_on

	v_sync_button.text = tr(label_key)

	if emit_change:
		option_changed.emit("VSync", _v_sync_index, label_key)

# --- FPS ---

func _on_fps_pressed() -> void:
	AudioManager.play_sfx(reset_sound)
	_toggle_fps(1)

func _on_fps_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		_toggle_fps(-1)
		accept_event()
		AudioManager.play_sfx(reset_sound)
	elif event.is_action_pressed("ui_right"):
		_toggle_fps(1)
		accept_event()
		AudioManager.play_sfx(reset_sound)

func _toggle_fps(delta: int) -> void:
	_fps_index = posmod(_fps_index + delta, FPS_OPTIONS.size())
	_apply_fps(_fps_index, true)

func _apply_fps(index: int, emit_change: bool) -> void:
	_fps_index = posmod(index, FPS_OPTIONS.size())
	var label_key := FPS_OPTIONS[_fps_index]
	var max_fps := FPS_VALUES[_fps_index]

	Engine.max_fps = max_fps

	if has_node("/root/SaveManager"):
		if emit_change:
			SaveManager.update_setting("FPS", max_fps)
		else:
			SaveManager.SETTINGS_DATA["FPS"] = max_fps

	fps_button.text = tr(label_key)

	if emit_change:
		option_changed.emit("FPS", _fps_index, label_key)

func _on_reset_defaults_pressed() -> void:
	_apply_fullscreen(0, true)
	_apply_v_sync(0, true)
	_apply_fps(1, true)
	reset_defaults_requested.emit()
	AudioManager.play_sfx(reset_sound)

func _on_back_requested() -> void:
	back_requested.emit()
