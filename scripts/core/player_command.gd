class_name PlayerCommand
extends RefCounted

var sequence: int = 0
var move_axis: float = 0.0
var aim_axis: float = 0.0
var jump: bool = false
var attack_down: bool = false
var grenade: bool = false
var cycle_weapon: bool = false

func to_dict() -> Dictionary:
	return {
		"sequence": sequence,
		"move_axis": move_axis,
		"aim_axis": aim_axis,
		"jump": jump,
		"attack_down": attack_down,
		"grenade": grenade,
		"cycle_weapon": cycle_weapon,
	}

static func from_dict(data: Dictionary) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.sequence = int(data.get("sequence", 0))
	command.move_axis = clampf(float(data.get("move_axis", 0.0)), -1.0, 1.0)
	command.aim_axis = clampf(float(data.get("aim_axis", 0.0)), -1.0, 1.0)
	command.jump = bool(data.get("jump", false))
	command.attack_down = bool(data.get("attack_down", false))
	command.grenade = bool(data.get("grenade", false))
	command.cycle_weapon = bool(data.get("cycle_weapon", false))
	return command
