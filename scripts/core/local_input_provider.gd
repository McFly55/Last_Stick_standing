class_name LocalInputProvider
extends CommandProvider

var action_prefix: String
var sequence: int = 0

func _init(prefix: String) -> void:
	action_prefix = prefix

func sample(_match, _fighter: Fighter, _delta: float) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.sequence = sequence
	sequence += 1
	command.move_axis = Input.get_axis(action_prefix + "_left", action_prefix + "_right")
	command.aim_axis = command.move_axis
	command.jump = Input.is_action_just_pressed(action_prefix + "_jump")
	command.attack_down = Input.is_action_pressed(action_prefix + "_attack")
	command.grenade = Input.is_action_just_pressed(action_prefix + "_grenade")
	command.cycle_weapon = Input.is_action_just_pressed(action_prefix + "_cycle")
	return command
