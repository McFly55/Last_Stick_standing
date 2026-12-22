extends Node2D

const DEFAULT_CHARACTERS = [
	preload("res://resources/characters/player_one.tres"),
	preload("res://resources/characters/player_two.tres"),
	preload("res://resources/characters/bot.tres"),
]

@export var level_definition: LevelDefinition = preload("res://resources/levels/training_grounds.tres")
@export var item_catalog: ItemCatalog = preload("res://resources/items/catalog.tres")
@export var character_definitions: Array[CharacterDefinition] = []

@onready var battle_match: BattleMatch = $Match
@onready var camera: GameCamera = $Camera
@onready var hud: GameHud = $HUDLayer/HUD

var providers: Dictionary = {}
var settings: InputSettings

func _ready() -> void:
	settings = GameSession.get_input_settings()
	settings.apply_to_input_map()
	if character_definitions.is_empty():
		character_definitions.append(DEFAULT_CHARACTERS[0])
		if GameSession.local_player_count >= 2:
			character_definitions.append(DEFAULT_CHARACTERS[1])
		character_definitions.append(DEFAULT_CHARACTERS[2])
	battle_match.setup(level_definition, item_catalog, character_definitions)
	for index in range(character_definitions.size()):
		var fighter_id := index + 1
		if index < GameSession.local_player_count:
			providers[fighter_id] = LocalInputProvider.new(fighter_id, settings.get_aim_mode(fighter_id) == "mouse")
		else:
			providers[fighter_id] = BotController.new()
	camera.bind(battle_match)
	hud.bind(battle_match, settings, GameSession.local_player_count)
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN if _has_mouse_aim() else Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("menu"):
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
		return
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	if battle_match.match_over:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var commands: Dictionary = {}
	for fighter in battle_match.fighters:
		if not fighter.alive:
			continue
		var provider: CommandProvider = providers.get(fighter.fighter_id)
		commands[fighter.fighter_id] = provider.sample(battle_match, fighter, delta) if provider != null else PlayerCommand.new()
	battle_match.simulate(commands, delta)

func _has_mouse_aim() -> bool:
	for index in range(mini(GameSession.local_player_count, character_definitions.size())):
		if settings.get_aim_mode(index + 1) == "mouse":
			return true
	return false
