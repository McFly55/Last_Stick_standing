class_name InputSettings
extends RefCounted

const ACTIONS: Array[String] = [
	"left", "right", "slide", "jump", "attack", "block", "grenade",
	"weapon_next", "weapon_previous",
	"weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5", "weapon_6",
	"aim_left", "aim_right", "aim_up", "aim_down",
]

var profiles: Array[Dictionary] = []
var storage_path: String = "user://input_settings.cfg"

func _init() -> void:
	reset_defaults()

func reset_defaults() -> void:
	profiles.clear()
	profiles.append(_default_profile(1))
	profiles.append(_default_profile(2))

func reset_player(player_index: int) -> void:
	if player_index < 1 or player_index > profiles.size():
		return
	var previous_bindings: Dictionary = get_profile(player_index).get("bindings", {}).duplicate(true)
	profiles[player_index - 1] = _default_profile(player_index)
	var bindings: Dictionary = get_profile(player_index).get("bindings", {})
	for action in ACTIONS:
		var data: Dictionary = bindings.get(action, {})
		if data.is_empty():
			continue
		var conflict_found := false
		for other_player in range(1, profiles.size() + 1):
			if other_player == player_index:
				continue
			var other_bindings: Dictionary = get_profile(other_player).get("bindings", {})
			for other_action in other_bindings.keys():
				if other_bindings[other_action] == data:
					other_bindings[other_action] = {} if conflict_found else previous_bindings.get(action, {})
					conflict_found = true

func get_profile(player_index: int) -> Dictionary:
	return profiles[clampi(player_index - 1, 0, profiles.size() - 1)]

func get_aim_mode(player_index: int) -> String:
	return str(get_profile(player_index).get("aim_mode", "keys"))

func set_aim_mode(player_index: int, mode: String) -> void:
	if mode not in ["mouse", "keys"] or player_index < 1 or player_index > profiles.size():
		return
	get_profile(player_index)["aim_mode"] = mode
	if mode == "keys":
		_assign_aim_defaults(player_index)

func _assign_aim_defaults(player_index: int) -> void:
	var bindings: Dictionary = get_profile(player_index).get("bindings", {})
	var candidates: Array[Dictionary] = [
		{
			"aim_left": _key(KEY_LEFT), "aim_right": _key(KEY_RIGHT),
			"aim_up": _key(KEY_UP), "aim_down": _key(KEY_DOWN),
		},
		{
			"aim_left": _key(KEY_KP_4), "aim_right": _key(KEY_KP_6),
			"aim_up": _key(KEY_KP_8), "aim_down": _key(KEY_KP_5),
		},
	]
	for action in ["aim_left", "aim_right", "aim_up", "aim_down"]:
		if not bindings.get(action, {}).is_empty():
			continue
		for candidate in candidates:
			var data: Dictionary = candidate[action]
			if not _binding_in_use_elsewhere(player_index, action, data):
				bindings[action] = data
				break

func _binding_in_use_elsewhere(player_index: int, action: String, data: Dictionary) -> bool:
	for other_player in range(1, profiles.size() + 1):
		var other_bindings: Dictionary = get_profile(other_player).get("bindings", {})
		for other_action in other_bindings.keys():
			if other_player == player_index and other_action == action:
				continue
			if not other_bindings[other_action].is_empty() and other_bindings[other_action] == data:
				return true
	return false

func get_binding(player_index: int, action: String) -> Dictionary:
	var bindings: Dictionary = get_profile(player_index).get("bindings", {})
	return bindings.get(action, {})

func get_binding_text(player_index: int, action: String) -> String:
	return event_text(get_binding(player_index, action))

func set_binding(player_index: int, action: String, event: InputEvent) -> bool:
	var data := event_to_data(event)
	if data.is_empty() or is_reserved_event(event) or player_index < 1 or player_index > profiles.size():
		return false
	var bindings: Dictionary = get_profile(player_index).get("bindings", {})
	if not bindings.has(action):
		return false
	var previous: Dictionary = bindings.get(action, {})
	var conflict_player: int = 0
	var conflict_action: String = ""
	for other_player in range(1, profiles.size() + 1):
		var other_bindings: Dictionary = get_profile(other_player).get("bindings", {})
		for other_action in other_bindings.keys():
			if (other_player != player_index or other_action != action) and other_bindings[other_action] == data:
				if conflict_player == 0:
					conflict_player = other_player
					conflict_action = other_action
				else:
					other_bindings[other_action] = {}
	if conflict_player > 0:
		var conflict_bindings: Dictionary = get_profile(conflict_player).get("bindings", {})
		conflict_bindings[conflict_action] = previous
	bindings[action] = data
	return true

static func is_reserved_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		var code := key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
		return code == KEY_R or code == KEY_ESCAPE
	return false

func action_name(player_index: int, action: String) -> StringName:
	return StringName("p%d_%s" % [player_index, action])

func apply_to_input_map() -> void:
	for player_index in range(1, profiles.size() + 1):
		for action in ACTIONS:
			var input_action := action_name(player_index, action)
			if InputMap.has_action(input_action):
				InputMap.action_erase_events(input_action)
			else:
				InputMap.add_action(input_action)
			var event := event_from_data(get_binding(player_index, action))
			if event != null:
				InputMap.action_add_event(input_action, event)
	_bind_global_action("restart", KEY_R)
	_bind_global_action("menu", KEY_ESCAPE)

func load_from_disk() -> bool:
	var config := ConfigFile.new()
	if config.load(storage_path) != OK:
		return false
	for player_index in range(1, profiles.size() + 1):
		var section := "player_%d" % player_index
		var bindings: Dictionary = get_profile(player_index).get("bindings", {})
		for action in ACTIONS:
			if not config.has_section_key(section, action):
				continue
			var data: Variant = config.get_value(section, action)
			if data is Dictionary:
				var event := event_from_data(data)
				if event != null and not is_reserved_event(event):
					bindings[action] = data
		var aim_mode := str(config.get_value(section, "aim_mode", get_aim_mode(player_index)))
		if aim_mode in ["mouse", "keys"]:
			get_profile(player_index)["aim_mode"] = aim_mode
	return true

func save_to_disk() -> Error:
	var config := ConfigFile.new()
	for player_index in range(1, profiles.size() + 1):
		var section := "player_%d" % player_index
		config.set_value(section, "aim_mode", get_aim_mode(player_index))
		var bindings: Dictionary = get_profile(player_index).get("bindings", {})
		for action in ACTIONS:
			config.set_value(section, action, bindings.get(action, {}))
	return config.save(storage_path)

static func event_to_data(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		var physical := key_event.physical_keycode != 0
		var code := key_event.physical_keycode if physical else key_event.keycode
		if code == 0:
			return {}
		var data := {"type": "key", "code": int(code)}
		if not physical:
			data["physical"] = false
		return data
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return {"type": "mouse", "button": int(mouse_event.button_index)}
	return {}

static func event_from_data(data: Dictionary) -> InputEvent:
	match str(data.get("type", "")):
		"key":
			var key_event := InputEventKey.new()
			var code := int(data.get("code", 0))
			if bool(data.get("physical", true)):
				key_event.physical_keycode = code
			else:
				key_event.keycode = code
			return key_event if code != 0 else null
		"mouse":
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = int(data.get("button", 0))
			return mouse_event if mouse_event.button_index != 0 else null
	return null

static func event_text(data: Dictionary) -> String:
	if data.is_empty():
		return "—"
	if str(data.get("type", "")) == "mouse":
		match int(data.get("button", 0)):
			MOUSE_BUTTON_LEFT:
				return "Linksklick"
			MOUSE_BUTTON_RIGHT:
				return "Rechtsklick"
			MOUSE_BUTTON_MIDDLE:
				return "Mittelklick"
			MOUSE_BUTTON_WHEEL_UP:
				return "Mausrad hoch"
			MOUSE_BUTTON_WHEEL_DOWN:
				return "Mausrad runter"
			MOUSE_BUTTON_WHEEL_LEFT:
				return "Mausrad links"
			MOUSE_BUTTON_WHEEL_RIGHT:
				return "Mausrad rechts"
	var event := event_from_data(data)
	return event.as_text() if event != null else "—"

func _bind_global_action(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _default_profile(player_index: int) -> Dictionary:
	var bindings: Dictionary = {}
	if player_index == 1:
		bindings = {
			"left": _key(KEY_A), "right": _key(KEY_D), "slide": _key(KEY_S),
			"jump": _key(KEY_SPACE), "attack": _mouse(MOUSE_BUTTON_LEFT),
			"block": _mouse(MOUSE_BUTTON_RIGHT), "grenade": _key(KEY_G),
			"weapon_next": _mouse(MOUSE_BUTTON_WHEEL_DOWN),
			"weapon_previous": _mouse(MOUSE_BUTTON_WHEEL_UP),
			"aim_left": {}, "aim_right": {}, "aim_up": {}, "aim_down": {},
		}
		var number_keys: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
		for index in range(number_keys.size()):
			bindings["weapon_%d" % (index + 1)] = _key(number_keys[index])
		return {"name": "Spieler 1", "aim_mode": "mouse", "bindings": bindings}
	bindings = {
		"left": _key(KEY_J), "right": _key(KEY_L), "slide": _key(KEY_K),
		"jump": _key(KEY_I), "attack": _key(KEY_ENTER), "block": _key(KEY_SHIFT),
		"grenade": _key(KEY_O), "weapon_next": _key(KEY_N), "weapon_previous": _key(KEY_M),
		"aim_left": _key(KEY_LEFT), "aim_right": _key(KEY_RIGHT),
		"aim_up": _key(KEY_UP), "aim_down": _key(KEY_DOWN),
	}
	var function_keys: Array[Key] = [KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6]
	for index in range(function_keys.size()):
		bindings["weapon_%d" % (index + 1)] = _key(function_keys[index])
	return {"name": "Spieler 2", "aim_mode": "keys", "bindings": bindings}

static func _key(code: Key) -> Dictionary:
	return {"type": "key", "code": int(code)}

static func _mouse(button: MouseButton) -> Dictionary:
	return {"type": "mouse", "button": int(button)}
