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

func _ready() -> void:
	_setup_input_actions()
	if character_definitions.is_empty():
		for character in DEFAULT_CHARACTERS:
			character_definitions.append(character)
	battle_match.setup(level_definition, item_catalog, character_definitions)
	for index in range(character_definitions.size()):
		var fighter_id := index + 1
		if index == 0:
			providers[fighter_id] = LocalInputProvider.new("p1")
		elif index == 1:
			providers[fighter_id] = LocalInputProvider.new("p2")
		else:
			providers[fighter_id] = BotController.new()
	camera.bind(battle_match)
	hud.bind(battle_match)

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("quit"):
		get_tree().quit()
		return
	if battle_match.match_over:
		return
	var commands: Dictionary = {}
	for fighter in battle_match.fighters:
		if not fighter.alive:
			continue
		var provider: CommandProvider = providers.get(fighter.fighter_id)
		commands[fighter.fighter_id] = provider.sample(battle_match, fighter, delta) if provider != null else PlayerCommand.new()
	battle_match.simulate(commands, delta)

func _setup_input_actions() -> void:
	_bind_action("p1_left", KEY_A)
	_bind_action("p1_right", KEY_D)
	_bind_action("p1_jump", KEY_W)
	_bind_action("p1_attack", KEY_F)
	_bind_action("p1_cycle", KEY_Q)
	_bind_action("p1_grenade", KEY_G)
	_bind_action("p2_left", KEY_LEFT)
	_bind_action("p2_right", KEY_RIGHT)
	_bind_action("p2_jump", KEY_UP)
	_bind_action("p2_attack", KEY_K)
	_bind_action("p2_cycle", KEY_J)
	_bind_action("p2_grenade", KEY_L)
	_bind_action("restart", KEY_R)
	_bind_action("quit", KEY_ESCAPE)

func _bind_action(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if InputMap.action_get_events(action).is_empty():
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
