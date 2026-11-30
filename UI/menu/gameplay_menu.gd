extends VBoxContainer

signal back_requested
signal reset_defaults_requested
signal option_changed(option_key: String, index: int, value: String)

@onready var language_row_scene: HBoxContainer = $LanguageRowScene
@onready var rumble_row_scene: HBoxContainer = $RumbleRowScene
@onready var screenshake_row_scene: HBoxContainer = $ScreenshakeRowScene
@onready var reset_defaults_button: Button = $ResetDefaultsButton
@onready var done_button: Button = $DoneButton

@onready var _row_map: Dictionary = {
	"Language": language_row_scene,
	"Screenshake": screenshake_row_scene,
	"Rumble": rumble_row_scene,
}

const ROW_OPTIONS: Dictionary = {
	"Language": ["English Language", "Polish Language", "French Language", "Spanish Language", "German Language"],
	"Screenshake": ["Screenshake On", "Screenshake Off"],
	"Rumble": ["Rumble On", "Rumble Off"],
}

var _row_indices: Dictionary = {
	"Language": 0,
	"Screenshake": 0,
	"Rumble": 0,
}

func _ready() -> void:
	for option_key in ROW_OPTIONS.keys():
		_wire_row_arrows(option_key, _row_map.get(option_key))
		_apply_option_index(option_key, int(_row_indices.get(option_key, 0)), false)

	if reset_defaults_button:
		reset_defaults_button.pressed.connect(_on_reset_defaults_pressed)
	if done_button:
		done_button.pressed.connect(_on_back_requested)

func _wire_row_arrows(option_key: String, row: Node) -> void:
	if not row:
		return
		
	var left_btn := row.get_node_or_null("LeftButton") as BaseButton
	var right_btn := row.get_node_or_null("RightButton") as BaseButton

	left_btn.pressed.connect(_step_row_option.bind(option_key, -1))
	right_btn.pressed.connect(_step_row_option.bind(option_key, 1))

func _step_row_option(option_key: String, delta: int) -> void:
	var options: Array = ROW_OPTIONS.get(option_key, [])
	if options.is_empty():
		return

	var current_idx: int = int(_row_indices.get(option_key, 0))
	var next_idx := posmod(current_idx + delta, options.size())
	_apply_option_index(option_key, next_idx, true)

func _apply_option_index(option_key: String, index: int, emit_change: bool = true) -> void:
	var options: Array = ROW_OPTIONS.get(option_key, [])
	if options.is_empty():
		return

	var wrapped_idx := posmod(index, options.size())
	_row_indices[option_key] = wrapped_idx

	var option_value := str(options[wrapped_idx])
	var row: Node = _row_map.get(option_key)
	set_row_label_text(row, tr(option_value))

	if emit_change:
		option_changed.emit(option_key, wrapped_idx, option_value)

func set_row_option_index(option_key: String, index: int, emit_change: bool = false) -> void:
	_apply_option_index(option_key, index, emit_change)

func get_row_option_index(option_key: String) -> int:
	return int(_row_indices.get(option_key, 0))

func set_row_label_text(row: Node, text: String) -> void:
	if not row:
		return
	for child in row.get_children():
		if child is Label:
			child.text = text
			return

func _on_reset_defaults_pressed() -> void:
	for option_key in ROW_OPTIONS.keys():
		# Skip resetting language
		if option_key == "Language":
			continue
		_apply_option_index(option_key, 0, true)
		
	reset_defaults_requested.emit()

func _on_back_requested() -> void:
	back_requested.emit()
