class_name GameMenu
extends Control

const ACTION_LABELS := {
	"left": "Links laufen", "right": "Rechts laufen", "slide": "Ducken / Sliden",
	"jump": "Springen", "attack": "Angriff", "block": "Blocken / Sekundär",
	"grenade": "Granate werfen", "weapon_next": "Nächste Waffe",
	"weapon_previous": "Vorherige Waffe", "weapon_1": "Waffe Slot 1",
	"weapon_2": "Waffe Slot 2", "weapon_3": "Waffe Slot 3",
	"weapon_4": "Waffe Slot 4", "weapon_5": "Waffe Slot 5",
	"weapon_6": "Waffe Slot 6", "aim_left": "Ziel links",
	"aim_right": "Ziel rechts", "aim_up": "Ziel oben", "aim_down": "Ziel unten",
}

var settings: InputSettings
var main_page: Control
var controls_page: Control
var mode_option: OptionButton
var start_button: Button
var player_option: OptionButton
var aim_option: OptionButton
var bindings_list: VBoxContainer
var status_label: Label
var selected_player: int = 1
var capturing_action: String = ""
var capturing_player: int = 1

func _ready() -> void:
	settings = GameSession.get_input_settings()
	settings.apply_to_input_map()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_main_page()
	_build_controls_page()
	_show_main()

func _input(event: InputEvent) -> void:
	if capturing_action.is_empty():
		if controls_page != null and controls_page.visible and event.is_action_pressed("menu"):
			_show_main()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		if key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE:
			_cancel_capture()
		else:
			_finish_capture(key_event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		var wheel := mouse_event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
		if not mouse_event.pressed and not wheel:
			return
		_finish_capture(mouse_event)
		get_viewport().set_input_as_handled()

func _build_main_page() -> void:
	main_page = Control.new()
	main_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(main_page)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_page.add_child(center)
	var panel := _panel(Vector2(560.0, 500.0))
	center.add_child(panel)
	var margin := _margin(panel, 38)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	column.add_child(_label("LAST STICK STANDING", 32, Color(0.55, 0.8, 1.0), HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(_label("Lokales Battle Royale", 18, Color(0.65, 0.7, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(_spacer(12))
	mode_option = OptionButton.new()
	mode_option.add_item("1 Spieler gegen Bot")
	mode_option.add_item("2 Spieler lokal + Bot")
	mode_option.select(clampi(GameSession.local_player_count - 1, 0, 1))
	mode_option.custom_minimum_size.y = 44
	column.add_child(mode_option)
	start_button = _button("Spiel starten", 20)
	start_button.pressed.connect(_start_game)
	column.add_child(start_button)
	var controls_button := _button("Steuerung anpassen", 18)
	controls_button.pressed.connect(_show_controls)
	column.add_child(controls_button)
	var quit_button := _button("Beenden", 18)
	quit_button.pressed.connect(get_tree().quit)
	column.add_child(quit_button)
	column.add_child(_spacer(8))
	column.add_child(_label("Maus zielen  •  Esc im Spiel: Hauptmenü", 14, Color(0.55, 0.6, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	start_button.grab_focus()

func _build_controls_page() -> void:
	controls_page = Control.new()
	controls_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(controls_page)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 70)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	controls_page.add_child(margin)
	var panel := _panel(Vector2(1140.0, 664.0))
	margin.add_child(panel)
	var inner_margin := _margin(panel, 24)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	inner_margin.add_child(column)
	column.add_child(_label("Steuerung anpassen", 28, Color(0.55, 0.8, 1.0)))
	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation", 14)
	column.add_child(selectors)
	selectors.add_child(_label("Spieler", 16))
	player_option = OptionButton.new()
	player_option.add_item("Spieler 1")
	player_option.add_item("Spieler 2")
	player_option.select(selected_player - 1)
	player_option.item_selected.connect(_select_player)
	selectors.add_child(player_option)
	selectors.add_child(_label("Zielen", 16))
	aim_option = OptionButton.new()
	aim_option.add_item("Maus / Fadenkreuz")
	aim_option.add_item("Ziel-Tasten")
	aim_option.item_selected.connect(_select_aim_mode)
	selectors.add_child(aim_option)
	column.add_child(_label("Belegung anklicken, dann Taste, Maustaste oder Mausrad drücken. Esc bricht ab; R und Esc sind reserviert.", 14, Color(0.65, 0.7, 0.8)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1050.0, 385.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	bindings_list = VBoxContainer.new()
	bindings_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bindings_list.add_theme_constant_override("separation", 5)
	scroll.add_child(bindings_list)
	status_label = _label("", 14, Color(0.55, 0.85, 0.65))
	column.add_child(status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var reset_player := _button("Standard für Spieler", 15)
	reset_player.pressed.connect(_reset_player)
	buttons.add_child(reset_player)
	var reset_all := _button("Alle Standard", 15)
	reset_all.pressed.connect(_reset_all)
	buttons.add_child(reset_all)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	var back := _button("Zurück", 16)
	back.pressed.connect(_show_main)
	buttons.add_child(back)
	_rebuild_bindings()

func _rebuild_bindings() -> void:
	if bindings_list == null:
		return
	for child in bindings_list.get_children():
		bindings_list.remove_child(child)
		child.queue_free()
	player_option.select(selected_player - 1)
	aim_option.select(0 if settings.get_aim_mode(selected_player) == "mouse" else 1)
	if settings.get_aim_mode(selected_player) == "mouse":
		bindings_list.add_child(_label("Zielen mit der Maus: Der Charakter folgt dem Fadenkreuz in alle Richtungen.", 14, Color(0.55, 0.8, 1.0)))
	for action in InputSettings.ACTIONS:
		if action.begins_with("aim_") and settings.get_aim_mode(selected_player) == "mouse":
			continue
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 34
		row.add_theme_constant_override("separation", 12)
		bindings_list.add_child(row)
		var action_label := _label(ACTION_LABELS.get(action, action), 15)
		action_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(action_label)
		var binding_button := _button(settings.get_binding_text(selected_player, action), 14)
		binding_button.custom_minimum_size.x = 260
		binding_button.tooltip_text = "Neue Belegung drücken; Esc bricht ab"
		binding_button.pressed.connect(_begin_capture.bind(selected_player, action, binding_button))
		row.add_child(binding_button)

func _begin_capture(player_index: int, action: String, button: Button) -> void:
	capturing_player = player_index
	capturing_action = action
	button.text = "Drücke …"
	status_label.text = "Warte auf Eingabe für %s – Esc bricht ab." % ACTION_LABELS.get(action, action)
	status_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))

func _finish_capture(event: InputEvent) -> void:
	var action := capturing_action
	var player_index := capturing_player
	capturing_action = ""
	if InputSettings.is_reserved_event(event):
		status_label.text = "R und Esc sind für Neustart und Hauptmenü reserviert."
		status_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.35))
		_rebuild_bindings()
		return
	if settings.set_binding(player_index, action, event):
		settings.save_to_disk()
		settings.apply_to_input_map()
		status_label.text = "Belegung gespeichert. Doppelte Belegungen wurden profilübergreifend getauscht."
		status_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.65))
	_rebuild_bindings()

func _cancel_capture() -> void:
	capturing_action = ""
	status_label.text = "Belegung abgebrochen."
	_rebuild_bindings()

func _select_player(index: int) -> void:
	selected_player = index + 1
	capturing_action = ""
	_rebuild_bindings()

func _select_aim_mode(index: int) -> void:
	settings.set_aim_mode(selected_player, "mouse" if index == 0 else "keys")
	settings.save_to_disk()
	settings.apply_to_input_map()
	capturing_action = ""
	_rebuild_bindings()

func _reset_player() -> void:
	settings.reset_player(selected_player)
	settings.save_to_disk()
	settings.apply_to_input_map()
	capturing_action = ""
	_rebuild_bindings()

func _reset_all() -> void:
	settings.reset_defaults()
	settings.save_to_disk()
	settings.apply_to_input_map()
	capturing_action = ""
	_rebuild_bindings()

func _start_game() -> void:
	GameSession.local_player_count = mode_option.selected + 1
	settings.apply_to_input_map()
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _show_main() -> void:
	capturing_action = ""
	main_page.visible = true
	controls_page.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if start_button != null:
		start_button.grab_focus()

func _show_controls() -> void:
	main_page.visible = false
	controls_page.visible = true
	_rebuild_bindings()
	if player_option != null:
		player_option.grab_focus()

func _panel(minimum_size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = minimum_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.05, 0.08, 0.97)
	style.border_color = Color(0.2, 0.35, 0.5)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _margin(parent: Control, size: int) -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, size)
	parent.add_child(margin)
	return margin

func _label(text: String, size: int = 16, color: Color = Color(0.9, 0.93, 1.0), alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String, size: int = 16) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 40
	button.add_theme_font_size_override("font_size", size)
	button.focus_mode = Control.FOCUS_ALL
	return button

func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer
