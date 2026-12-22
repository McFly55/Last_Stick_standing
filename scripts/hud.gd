class_name GameHud
extends Control

var battle_match: BattleMatch
var settings: InputSettings
var local_player_count: int = 2
var message: String = ""
var message_time: float = 0.0

func bind(match_reference: BattleMatch, input_settings: InputSettings = null, players: int = 2) -> void:
	battle_match = match_reference
	settings = input_settings if input_settings != null else GameSession.get_input_settings()
	local_player_count = players
	match_reference.announcement.connect(show_message)

func show_message(text: String) -> void:
	message = text
	message_time = 2.5

func _process(delta: float) -> void:
	message_time = maxf(0.0, message_time - delta)
	queue_redraw()

func _draw() -> void:
	if battle_match == null:
		return
	var font := ThemeDB.fallback_font
	for index in range(battle_match.fighters.size()):
		var fighter := battle_match.fighters[index]
		var x := 18.0 + index * 418.0
		draw_rect(Rect2(x, 16.0, 400.0, 106.0), Color(0.02, 0.03, 0.05, 0.88))
		draw_rect(Rect2(x, 16.0, 400.0, 106.0), fighter.color, false, 2.0)
		var state_text := ""
		if fighter.is_blocking:
			state_text = "  BLOCK"
		elif fighter.is_sliding:
			state_text = "  SLIDE"
		elif fighter.is_ducking:
			state_text = "  DUCK"
		draw_string(font, Vector2(x + 12.0, 39.0), fighter.display_name + state_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, fighter.color)
		draw_rect(Rect2(x + 12.0, 49.0, 250.0, 12.0), Color(0.15, 0.16, 0.19))
		draw_rect(Rect2(x + 12.0, 49.0, 250.0 * fighter.health / fighter.max_health, 12.0), Color(0.2, 0.85, 0.35))
		draw_string(font, Vector2(x + 272.0, 61.0), "%d HP" % ceili(fighter.health), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color.WHITE)
		var weapon := fighter.equipped_item()
		var weapon_name := weapon.display_name if weapon != null else "-"
		draw_string(font, Vector2(x + 12.0, 82.0), "Waffe %d: %s   Granaten: %d" % [fighter.equipped_index + 1, weapon_name, fighter.grenades], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color(0.85, 0.88, 0.95))
		var armor_text := "keine" if fighter.armor == null else "%s (%d)" % [fighter.armor.display_name, ceili(fighter.armor_durability)]
		draw_string(font, Vector2(x + 12.0, 103.0), "Rüstung: " + armor_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color(0.65, 0.75, 0.85))
		draw_string(font, Vector2(x + 12.0, 119.0), _weapon_slots(fighter), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.55, 0.6, 0.7))
	draw_rect(Rect2(18.0, 630.0, 1244.0, 76.0), Color(0.02, 0.03, 0.05, 0.92))
	for player_index in range(1, local_player_count + 1):
		draw_string(font, Vector2(32.0, 651.0 + (player_index - 1) * 20.0), _control_text(player_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(0.55, 0.75, 1.0) if player_index == 1 else Color(1.0, 0.7, 0.45))
	draw_string(font, Vector2(32.0, 696.0), "R: Neustart    Esc: Hauptmenü    Loot automatisch einsammeln", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(0.7, 0.72, 0.78))
	if message_time > 0.0 and not battle_match.match_over:
		draw_string(font, Vector2(340.0, 151.0), message, HORIZONTAL_ALIGNMENT_CENTER, 600.0, 20, Color(1.0, 0.9, 0.55))
	if battle_match.match_over:
		draw_rect(Rect2(365.0, 275.0, 550.0, 145.0), Color(0.02, 0.03, 0.05, 0.94))
		draw_rect(Rect2(365.0, 275.0, 550.0, 145.0), Color(0.95, 0.75, 0.3), false, 3.0)
		draw_string(font, Vector2(390.0, 330.0), battle_match.winner_text, HORIZONTAL_ALIGNMENT_CENTER, 500.0, 32, Color(1.0, 0.85, 0.4))
		draw_string(font, Vector2(390.0, 380.0), "R: neue Runde    Esc: Hauptmenü", HORIZONTAL_ALIGNMENT_CENTER, 500.0, 20, Color.WHITE)
	if _mouse_aim_enabled() and not battle_match.match_over:
		_draw_crosshair(get_local_mouse_position())

func _mouse_aim_enabled() -> bool:
	for player_index in range(1, local_player_count + 1):
		if settings.get_aim_mode(player_index) == "mouse":
			return true
	return false

func _draw_crosshair(position: Vector2) -> void:
	var color := Color(1.0, 0.9, 0.35, 0.95)
	draw_arc(position, 10.0, 0.0, TAU, 32, color, 2.0, true)
	draw_line(position + Vector2(-17.0, 0.0), position + Vector2(-5.0, 0.0), color, 2.0)
	draw_line(position + Vector2(5.0, 0.0), position + Vector2(17.0, 0.0), color, 2.0)
	draw_line(position + Vector2(0.0, -17.0), position + Vector2(0.0, -5.0), color, 2.0)
	draw_line(position + Vector2(0.0, 5.0), position + Vector2(0.0, 17.0), color, 2.0)
	draw_circle(position, 2.0, color)

func _control_text(player_index: int) -> String:
	var prefix := "P%d  " % player_index
	return prefix + "%s/%s Laufen  %s Slide  %s Sprung  %s Angriff  %s Block  %s/%s Waffe" % [
		settings.get_binding_text(player_index, "left"), settings.get_binding_text(player_index, "right"),
		settings.get_binding_text(player_index, "slide"), settings.get_binding_text(player_index, "jump"),
		settings.get_binding_text(player_index, "attack"), settings.get_binding_text(player_index, "block"),
		settings.get_binding_text(player_index, "weapon_previous"), settings.get_binding_text(player_index, "weapon_next"),
	]

func _weapon_slots(fighter: Fighter) -> String:
	var parts: Array[String] = []
	for index in range(fighter.inventory.size()):
		parts.append("%d %s" % [index + 1, fighter.catalog.get_item(fighter.inventory[index]).display_name])
	return "  ".join(parts)
