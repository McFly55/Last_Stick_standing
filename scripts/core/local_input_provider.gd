class_name LocalInputProvider
extends CommandProvider

var player_index: int
var action_prefix: String
var mouse_aim: bool
var sequence: int = 0

func _init(index: int, use_mouse_aim: bool = false) -> void:
	player_index = index
	action_prefix = "p%d_" % player_index
	mouse_aim = use_mouse_aim

func sample(_match, fighter: Fighter, _delta: float) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.sequence = sequence
	sequence += 1
	command.move_axis = Input.get_axis(action_prefix + "left", action_prefix + "right")
	command.slide_down = Input.is_action_pressed(action_prefix + "slide")
	command.jump = Input.is_action_just_pressed(action_prefix + "jump")
	command.attack_down = Input.is_action_pressed(action_prefix + "attack")
	command.block_down = Input.is_action_pressed(action_prefix + "block")
	command.grenade = Input.is_action_just_pressed(action_prefix + "grenade")
	command.weapon_next = Input.is_action_just_pressed(action_prefix + "weapon_next")
	command.weapon_previous = Input.is_action_just_pressed(action_prefix + "weapon_previous")
	for slot in range(6):
		if Input.is_action_just_pressed(action_prefix + "weapon_%d" % (slot + 1)):
			command.weapon_slot = slot
	if mouse_aim:
		var target := fighter.get_global_mouse_position()
		var offset := target - fighter.global_position
		command.aim_direction = offset.normalized() if offset.length_squared() > 0.01 else Vector2(fighter.facing, 0.0)
		command.aim_position = target
		command.has_aim_position = true
	else:
		var aim := Input.get_vector(action_prefix + "aim_left", action_prefix + "aim_right", action_prefix + "aim_up", action_prefix + "aim_down")
		if aim.length_squared() < 0.01:
			aim = fighter.aim_direction if fighter.aim_direction.length_squared() > 0.01 else Vector2(fighter.facing, 0.0)
		command.aim_direction = aim.normalized()
		command.aim_position = fighter.global_position + command.aim_direction * 160.0
		command.has_aim_position = true
		command.show_reticle = true
	command.aim_axis = command.aim_direction.x
	return command
