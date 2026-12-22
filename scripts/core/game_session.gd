class_name GameSession
extends RefCounted

static var local_player_count: int = 1
static var input_settings: InputSettings

static func get_input_settings() -> InputSettings:
	if input_settings == null:
		input_settings = InputSettings.new()
		input_settings.load_from_disk()
		input_settings.apply_to_input_map()
	return input_settings
