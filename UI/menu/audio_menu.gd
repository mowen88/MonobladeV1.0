extends VBoxContainer

@export var reset_sound: AudioStream
@export var normal_icon_texture: Texture2D
@export var highlighted_icon_texture: Texture2D

signal back_requested
signal volume_changed(bus_name: String, value: float)

const DEFAULT_VOLUME: float = 1.0
const BUS_ORDER: Array[String] = ["Master", "Music", "SFX"]

var settings_map: Dictionary = {}
var icon_map: Dictionary = {}
var _current_icon: TextureRect = null

@onready var reset_defaults_button: Button = $ResetDefaultsButton
@onready var done_button: Button = $DoneButton

func _ready() -> void:
	settings_map = {
		"Master": $MasterRow/MasterSlider,
		"Music": $MusicRow/MusicSlider,
		"SFX": $SFXRow/SFXSlider,
	}
	icon_map = {
		"Master": $MasterRow/Icon,
		"Music": $MusicRow/Icon,
		"SFX": $SFXRow/Icon,
	}

	# 1. Set values FIRST
	for bus_name in BUS_ORDER:
		var slider: Range = settings_map[bus_name]
		var key := bus_name + " Volume"
		slider.value = SaveManager.SETTINGS_DATA.get(key, DEFAULT_VOLUME)
		_set_icon_highlighted(icon_map.get(bus_name) as TextureRect, false)

	# 2. Connect slider signals SECOND
	for bus_name in BUS_ORDER:
		var slider: Range = settings_map[bus_name]
		slider.value_changed.connect(_on_slider_changed.bind(bus_name))

	# 3. Wire buttons
	if reset_defaults_button:
		reset_defaults_button.pressed.connect(_on_reset_defaults_requested)
	if done_button:
		done_button.pressed.connect(func(): back_requested.emit())

	# 4. Wire focus & hover so mouse and cursor keys override each other cleanly
	_setup_navigation_and_hover()

func _setup_navigation_and_hover() -> void:
	var focusables: Array[Control] = []

	for bus_name in BUS_ORDER:
		var slider := settings_map.get(bus_name) as Control
		var icon := icon_map.get(bus_name) as TextureRect
		if slider:
			slider.focus_mode = Control.FOCUS_ALL
			focusables.append(slider)
			_bind_item_events(slider, icon)

		# Allow hovering/clicking the row icon itself to focus that row's slider
		if icon:
			icon.mouse_filter = Control.MOUSE_FILTER_STOP
			if not icon.mouse_entered.is_connected(_on_item_mouse_entered):
				icon.mouse_entered.connect(_on_item_mouse_entered.bind(slider, icon))

	if reset_defaults_button:
		reset_defaults_button.focus_mode = Control.FOCUS_ALL
		focusables.append(reset_defaults_button)
		_bind_item_events(reset_defaults_button, null)

	if done_button:
		done_button.focus_mode = Control.FOCUS_ALL
		focusables.append(done_button)
		_bind_item_events(done_button, null)

	for i in range(focusables.size()):
		var current := focusables[i]
		var prev := focusables[posmod(i - 1, focusables.size())]
		var next := focusables[posmod(i + 1, focusables.size())]

		current.focus_neighbor_top = current.get_path_to(prev)
		current.focus_neighbor_bottom = current.get_path_to(next)
		current.focus_previous = current.get_path_to(prev)
		current.focus_next = current.get_path_to(next)

func _bind_item_events(ctrl: Control, icon: TextureRect) -> void:
	if not ctrl.focus_entered.is_connected(_on_item_focus_entered):
		ctrl.focus_entered.connect(_on_item_focus_entered.bind(icon))
	if not ctrl.mouse_entered.is_connected(_on_item_mouse_entered):
		ctrl.mouse_entered.connect(_on_item_mouse_entered.bind(ctrl, icon))

func _on_item_mouse_entered(ctrl: Control, icon: TextureRect) -> void:
	if not is_visible_in_tree():
		return
	if ctrl and not ctrl.has_focus():
		ctrl.grab_focus()
	_set_active_icon(icon)

func _on_item_focus_entered(icon: TextureRect) -> void:
	if not is_visible_in_tree():
		return
	_set_active_icon(icon)

func _set_active_icon(new_icon: TextureRect) -> void:
	if _current_icon and _current_icon != new_icon:
		_set_icon_highlighted(_current_icon, false)

	_current_icon = new_icon
	if _current_icon:
		_set_icon_highlighted(_current_icon, true)

func _set_icon_highlighted(icon: TextureRect, highlighted: bool) -> void:
	if not icon:
		return
	# Swap your pre-made highlighted / normal icon textures here
	if highlighted and highlighted_icon_texture:
		icon.texture = highlighted_icon_texture
	elif not highlighted and normal_icon_texture:
		icon.texture = normal_icon_texture

func _on_reset_defaults_requested() -> void:
	AudioManager.play_sfx(reset_sound)
	for bus_name in settings_map:
		var slider: Range = settings_map[bus_name]
		slider.set_value_no_signal(DEFAULT_VOLUME)
		_on_slider_changed(DEFAULT_VOLUME, bus_name)

func _on_slider_changed(value: float, bus_name: String) -> void:
	var key := bus_name + " Volume"
	SaveManager.SETTINGS_DATA[key] = value
	if SaveManager.has_method("update_setting"):
		SaveManager.update_setting(key, value)

	_apply_volume_to_server(bus_name, value)
	volume_changed.emit(bus_name, value)

func _apply_volume_to_server(bus_name: String, linear_value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		push_error("AudioMenu: Audio bus '" + bus_name + "' was not found in your Godot project!")
		return

	var db_value := linear_to_db(linear_value)
	AudioServer.set_bus_volume_db(bus_index, db_value)
	AudioServer.set_bus_mute(bus_index, linear_value <= 0.0)
