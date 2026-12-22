extends SceneTree

const CATALOG = preload("res://resources/items/catalog.tres")
const LEVEL = preload("res://resources/levels/training_grounds.tres")
const CHARACTERS = [
	preload("res://resources/characters/player_one.tres"),
	preload("res://resources/characters/player_two.tres"),
	preload("res://resources/characters/bot.tres"),
]

var checks: int = 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _test_main_scene_and_local_input()
	_test_catalog_and_command_serialization()
	await _test_movement_and_jump()
	await _test_platform_reachability()
	await _test_pickups()
	await _test_armor()
	await _test_melee()
	await _test_ranged_attack()
	await _test_grenade()
	await _test_bot()
	await _test_bot_round()
	await _test_victory()
	if failures.is_empty():
		print("OK: %d Prüfungen bestanden" % checks)
		quit(0)
	else:
		for failure in failures:
			printerr("FEHLER: " + failure)
		printerr("%d von %d Prüfungen fehlgeschlagen" % [failures.size(), checks])
		quit(1)

func _test_main_scene_and_local_input() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	await process_frame
	_check(main.battle_match.fighters.size() == 3, "Die Hauptszene erzeugt zwei Spieler und einen Bot")
	_check(main.battle_match.pickups.size() == LEVEL.loot_positions.size(), "Alle Level-Drops werden erzeugt")
	_check(main.camera.battle_match == main.battle_match, "Die Kamera ist an das Match gebunden")
	_check(main.hud.battle_match == main.battle_match, "Das HUD ist an das Match gebunden")
	_check(main.providers[1] is LocalInputProvider and main.providers[2] is LocalInputProvider, "Beide lokalen Spieler haben Eingabe-Provider")
	_check(main.providers[3] is BotController, "Der dritte Kämpfer wird vom Bot gesteuert")
	Input.action_press("p1_right")
	var command_p1: PlayerCommand = main.providers[1].sample(main.battle_match, main.battle_match.fighters[0], 1.0 / 60.0)
	Input.action_release("p1_right")
	Input.action_press("p2_left")
	var command_p2: PlayerCommand = main.providers[2].sample(main.battle_match, main.battle_match.fighters[1], 1.0 / 60.0)
	Input.action_release("p2_left")
	_check(is_equal_approx(command_p1.move_axis, 1.0), "Spieler 1 wird über die erste Tastenbelegung gesteuert")
	_check(is_equal_approx(command_p2.move_axis, -1.0), "Spieler 2 wird unabhängig über die zweite Tastenbelegung gesteuert")
	main.queue_free()
	await process_frame

func _test_catalog_and_command_serialization() -> void:
	_check(CATALOG.items.size() == 6, "Der Item-Katalog enthält alle sechs Prototyp-Items")
	_check(CATALOG.get_item("pistol").kind == ItemDefinition.Kind.RANGED, "Die Pistole ist als Fernkampfwaffe konfiguriert")
	_check(CATALOG.get_item("heavy_armor").armor_absorption > CATALOG.get_item("light_armor").armor_absorption, "Schwere Rüstung schützt stärker als leichte Rüstung")
	var original := PlayerCommand.new()
	original.sequence = 42
	original.move_axis = -0.75
	original.aim_axis = 1.0
	original.jump = true
	original.attack_down = true
	original.grenade = true
	original.cycle_weapon = true
	var copy := PlayerCommand.from_dict(original.to_dict())
	_check(copy.sequence == 42 and is_equal_approx(copy.move_axis, -0.75) and copy.jump and copy.attack_down and copy.grenade and copy.cycle_weapon, "Spielbefehle lassen sich für einen zukünftigen Netzwerk-Transport serialisieren")

func _test_movement_and_jump() -> void:
	var battle_match := _create_match()
	var fighter := battle_match.fighters[0]
	fighter.position = Vector2(500.0, 608.0)
	await physics_frame
	await physics_frame
	var start_x := fighter.position.x
	for index in range(20):
		var command := PlayerCommand.new()
		command.move_axis = 1.0
		battle_match.simulate({1: command}, 1.0 / 60.0)
		await physics_frame
	_check(fighter.position.x > start_x + 20.0, "Bewegungsbefehle bewegen den CharacterBody2D")
	var jump := PlayerCommand.new()
	jump.jump = true
	battle_match.simulate({1: jump}, 1.0 / 60.0)
	_check(fighter.velocity.y < 0.0, "Ein Sprungbefehl erzeugt Aufwärtsbewegung")
	await _destroy_match(battle_match)

func _test_platform_reachability() -> void:
	var battle_match := _create_match()
	var fighter := battle_match.fighters[0]
	fighter.position = Vector2(1580.0, 608.0)
	battle_match.fighters[1].position = Vector2(300.0, 608.0)
	battle_match.fighters[2].position = Vector2(2300.0, 608.0)
	battle_match.simulate({}, 1.0 / 60.0)
	await physics_frame
	await physics_frame
	var reached_platform := false
	for index in range(100):
		var command := PlayerCommand.new()
		command.move_axis = 1.0
		command.aim_axis = 1.0
		command.jump = index == 0
		battle_match.simulate({1: command}, 1.0 / 60.0)
		await physics_frame
		if fighter.is_on_floor() and absf(fighter.position.y - 458.0) < 3.0 and fighter.position.x >= 1640.0 and fighter.position.x <= 1940.0:
			reached_platform = true
			break
	_check(reached_platform, "Die höchste Plattform ist mit einem echten Bewegungssprung erreichbar")
	await _destroy_match(battle_match)

func _test_pickups() -> void:
	var battle_match := _create_match()
	var fighter := battle_match.fighters[0]
	battle_match.spawn_pickup("sword", fighter.position)
	battle_match.spawn_pickup("light_armor", fighter.position)
	battle_match.spawn_pickup("grenade", fighter.position)
	battle_match.simulate({}, 1.0 / 60.0)
	_check(fighter.inventory.has("sword") and fighter.equipped_item().id == "sword", "Waffen-Drops werden aufgenommen und ausgerüstet")
	_check(fighter.armor != null and fighter.armor.id == "light_armor", "Rüstungs-Drops werden automatisch ausgerüstet")
	_check(fighter.grenades == 2, "Granaten-Drops füllen das Granateninventar")
	fighter.cycle_weapon()
	_check(fighter.equipped_item().id == "fists", "Der Waffenwechsel wechselt zwischen gesammelten Waffen")
	fighter.equip_armor(CATALOG.get_item("heavy_armor"))
	var light_armor := battle_match.spawn_pickup("light_armor", fighter.position)
	battle_match.simulate({}, 1.0 / 60.0)
	_check(fighter.armor.id == "heavy_armor" and is_instance_valid(light_armor), "Leichte Rüstung ersetzt keine stärkere Rüstung")
	await _destroy_match(battle_match)

func _test_armor() -> void:
	var battle_match := _create_match()
	var fighter := battle_match.fighters[0]
	fighter.equip_armor(CATALOG.get_item("light_armor"))
	var applied := fighter.take_damage(40.0, 2)
	_check(is_equal_approx(applied, 32.0) and is_equal_approx(fighter.health, 68.0), "Leichte Rüstung reduziert eingehenden Schaden um 20 Prozent")
	_check(is_equal_approx(fighter.armor_durability, 37.0), "Absorbierter Schaden verbraucht Rüstungshaltbarkeit")
	fighter.armor_durability = 5.0
	fighter.take_damage(100.0, 2)
	_check(fighter.armor == null and fighter.health == 0.0, "Erschöpfte Rüstung bricht und restlicher Schaden erreicht die Gesundheit")
	await _destroy_match(battle_match)

func _test_melee() -> void:
	var battle_match := _create_match()
	var attacker := battle_match.fighters[0]
	var target := battle_match.fighters[1]
	attacker.position = Vector2(500.0, 608.0)
	target.position = Vector2(550.0, 608.0)
	attacker.facing = 1
	attacker.give_weapon("sword")
	battle_match.try_attack(attacker)
	_check(is_equal_approx(target.health, 68.0), "Der Nahkampf trifft einen Gegner in Reichweite und Blickrichtung")
	battle_match.try_attack(attacker)
	_check(is_equal_approx(target.health, 68.0), "Die Abklingzeit verhindert sofortige doppelte Nahkampftreffer")
	await _destroy_match(battle_match)

func _test_ranged_attack() -> void:
	var battle_match := _create_match()
	var attacker := battle_match.fighters[0]
	var target := battle_match.fighters[1]
	attacker.position = Vector2(400.0, 608.0)
	target.position = Vector2(650.0, 608.0)
	battle_match.fighters[2].position = Vector2(2200.0, 608.0)
	attacker.facing = 1
	attacker.give_weapon("pistol")
	await physics_frame
	await physics_frame
	battle_match.try_attack(attacker)
	_check(battle_match.projectiles.size() == 1, "Die Fernkampfwaffe erzeugt ein Projektil")
	for index in range(40):
		battle_match.simulate({}, 1.0 / 60.0)
		await physics_frame
		if target.health < 100.0:
			break
	_check(target.health < 100.0, "Ein Projektil trifft einen Gegner über die Physikabfrage")
	await _destroy_match(battle_match)

func _test_grenade() -> void:
	var battle_match := _create_match()
	var attacker := battle_match.fighters[0]
	var target := battle_match.fighters[1]
	attacker.position = Vector2(400.0, 608.0)
	target.position = Vector2(760.0, 608.0)
	battle_match.fighters[2].position = Vector2(2200.0, 608.0)
	attacker.facing = 1
	attacker.add_grenades(1)
	await physics_frame
	await physics_frame
	battle_match.try_throw_grenade(attacker)
	_check(attacker.grenades == 0 and battle_match.grenades.size() == 1, "Das Werfen verbraucht eine Granate und erzeugt einen Granatenkörper")
	var grenade := battle_match.grenades[0]
	grenade.position = target.position + Vector2(0.0, -60.0)
	grenade.velocity = Vector2.ZERO
	grenade.fuse = 0.05
	for index in range(100):
		battle_match.simulate({}, 1.0 / 60.0)
		await physics_frame
		if target.health < 100.0:
			break
	_check(target.health < 100.0, "Die Granate explodiert nach ihrer Zündzeit und verletzt Gegner im Radius")
	await _destroy_match(battle_match)

func _test_bot() -> void:
	var battle_match := _create_match()
	var bot := battle_match.fighters[2]
	bot.position = Vector2(2000.0, 608.0)
	battle_match.fighters[0].position = Vector2(300.0, 608.0)
	battle_match.fighters[1].position = Vector2(500.0, 608.0)
	for pickup in battle_match.pickups:
		pickup.queue_free()
	battle_match.pickups.clear()
	battle_match.spawn_pickup("sword", bot.position + Vector2(100.0, 0.0))
	var controller := BotController.new()
	var loot_command := controller.sample(battle_match, bot, 1.0 / 60.0)
	_check(loot_command.move_axis > 0.0, "Der Bot steuert offene Ausrüstung über denselben Befehlstyp wie Menschen an")
	for pickup in battle_match.pickups:
		pickup.queue_free()
	battle_match.pickups.clear()
	bot.give_weapon("sword")
	bot.equip_armor(CATALOG.get_item("heavy_armor"))
	bot.add_grenades(2)
	battle_match.fighters[0].position = bot.position + Vector2(50.0, 0.0)
	controller.think_timer = 0.0
	var attack_command := controller.sample(battle_match, bot, 1.0 / 60.0)
	_check(attack_command.attack_down, "Der Bot angreift einen Gegner in Nahkampfreichweite")
	await _destroy_match(battle_match)

func _test_bot_round() -> void:
	var battle_match := _create_match()
	var bot := battle_match.fighters[2]
	var controller := BotController.new()
	var start_position := bot.position
	for index in range(1800):
		if battle_match.match_over:
			break
		var command := controller.sample(battle_match, bot, 1.0 / 60.0)
		battle_match.simulate({3: command}, 1.0 / 60.0)
		await physics_frame
	var moved := bot.position.distance_to(start_position) > 100.0
	var equipped := bot.inventory.size() > 1 or bot.armor != null or bot.grenades > 0
	var fought := battle_match.fighters[0].health < 100.0 or battle_match.fighters[1].health < 100.0 or bot.health < 100.0
	_check(moved and equipped, "Der Bot bewegt sich in einer echten Runde und sammelt Ausrüstung")
	_check(fought or battle_match.match_over, "Der Bot nimmt in einer echten Runde am Kampf teil")
	await _destroy_match(battle_match)

func _test_victory() -> void:
	var battle_match := _create_match()
	var winner := battle_match.fighters[0]
	battle_match.apply_damage(battle_match.fighters[1], 9999.0, winner.fighter_id)
	battle_match.apply_damage(battle_match.fighters[2], 9999.0, winner.fighter_id)
	battle_match.simulate({}, 1.0 / 60.0)
	_check(battle_match.match_over and battle_match.winner_text == "Spieler 1 gewinnt!", "Der letzte überlebende Kämpfer gewinnt die Runde")
	await _destroy_match(battle_match)

func _create_match() -> BattleMatch:
	var battle_match := BattleMatch.new()
	root.add_child(battle_match)
	var characters: Array[CharacterDefinition] = []
	for character in CHARACTERS:
		characters.append(character)
	battle_match.setup(LEVEL, CATALOG, characters)
	return battle_match

func _destroy_match(battle_match: BattleMatch) -> void:
	battle_match.queue_free()
	await process_frame

func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
