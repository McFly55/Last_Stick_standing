class_name GameHud
extends Control

var battle_match: BattleMatch
var message: String = ""
var message_time: float = 0.0

func bind(match_reference: BattleMatch) -> void:
	battle_match = match_reference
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
		draw_rect(Rect2(x, 16.0, 400.0, 96.0), Color(0.02, 0.03, 0.05, 0.88))
		draw_rect(Rect2(x, 16.0, 400.0, 96.0), fighter.color, false, 2.0)
		draw_string(font, Vector2(x + 12.0, 39.0), fighter.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, fighter.color)
		draw_rect(Rect2(x + 12.0, 49.0, 250.0, 12.0), Color(0.15, 0.16, 0.19))
		draw_rect(Rect2(x + 12.0, 49.0, 250.0 * fighter.health / fighter.max_health, 12.0), Color(0.2, 0.85, 0.35))
		draw_string(font, Vector2(x + 272.0, 61.0), "%d HP" % ceili(fighter.health), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color.WHITE)
		var weapon := fighter.equipped_item()
		var weapon_name := weapon.display_name if weapon != null else "-"
		draw_string(font, Vector2(x + 12.0, 82.0), "Waffe: %s   Granaten: %d" % [weapon_name, fighter.grenades], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color(0.85, 0.88, 0.95))
		var armor_text := "keine" if fighter.armor == null else "%s (%d)" % [fighter.armor.display_name, ceili(fighter.armor_durability)]
		draw_string(font, Vector2(x + 12.0, 103.0), "Rüstung: " + armor_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color(0.65, 0.75, 0.85))
	draw_rect(Rect2(18.0, 638.0, 1244.0, 68.0), Color(0.02, 0.03, 0.05, 0.9))
	draw_string(font, Vector2(32.0, 662.0), "P1: A/D bewegen, W springen, F angreifen, Q Waffe, G Granate", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color(0.55, 0.75, 1.0))
	draw_string(font, Vector2(32.0, 684.0), "P2: Pfeile bewegen/springen, K angreifen, J Waffe, L Granate", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color(1.0, 0.7, 0.45))
	draw_string(font, Vector2(32.0, 703.0), "R: Neustart    Esc: Beenden    Loot automatisch einsammeln", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color(0.7, 0.72, 0.78))
	if message_time > 0.0 and not battle_match.match_over:
		draw_string(font, Vector2(340.0, 145.0), message, HORIZONTAL_ALIGNMENT_CENTER, 600.0, 20, Color(1.0, 0.9, 0.55))
	if battle_match.match_over:
		draw_rect(Rect2(365.0, 275.0, 550.0, 145.0), Color(0.02, 0.03, 0.05, 0.94))
		draw_rect(Rect2(365.0, 275.0, 550.0, 145.0), Color(0.95, 0.75, 0.3), false, 3.0)
		draw_string(font, Vector2(390.0, 330.0), battle_match.winner_text, HORIZONTAL_ALIGNMENT_CENTER, 500.0, 32, Color(1.0, 0.85, 0.4))
		draw_string(font, Vector2(390.0, 380.0), "Drücke R für eine neue Runde", HORIZONTAL_ALIGNMENT_CENTER, 500.0, 20, Color.WHITE)
