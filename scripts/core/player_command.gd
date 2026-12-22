class_name PlayerCommand
extends RefCounted

var sequence: int = 0
var move_axis: float = 0.0
var aim_axis: float = 0.0
var aim_direction: Vector2 = Vector2.ZERO
var aim_position: Vector2 = Vector2.ZERO
var has_aim_position: bool = false
var show_reticle: bool = false
var jump: bool = false
var slide_down: bool = false
var attack_down: bool = false
var block_down: bool = false
var grenade: bool = false
var cycle_weapon: bool = false
var weapon_next: bool = false
var weapon_previous: bool = false
var weapon_slot: int = -1

func to_dict() -> Dictionary:
	return {
		"sequence": sequence,
		"move_axis": move_axis,
		"aim_axis": aim_axis,
		"aim_x": aim_direction.x,
		"aim_y": aim_direction.y,
		"aim_position_x": aim_position.x,
		"aim_position_y": aim_position.y,
		"has_aim_position": has_aim_position,
		"show_reticle": show_reticle,
		"jump": jump,
		"slide_down": slide_down,
		"attack_down": attack_down,
		"block_down": block_down,
		"grenade": grenade,
		"cycle_weapon": cycle_weapon,
		"weapon_next": weapon_next,
		"weapon_previous": weapon_previous,
		"weapon_slot": weapon_slot,
	}

static func from_dict(data: Dictionary) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.sequence = int(data.get("sequence", 0))
	command.move_axis = clampf(float(data.get("move_axis", 0.0)), -1.0, 1.0)
	command.aim_axis = clampf(float(data.get("aim_axis", 0.0)), -1.0, 1.0)
	command.aim_direction = Vector2(float(data.get("aim_x", 0.0)), float(data.get("aim_y", 0.0)))
	command.aim_position = Vector2(float(data.get("aim_position_x", 0.0)), float(data.get("aim_position_y", 0.0)))
	command.has_aim_position = bool(data.get("has_aim_position", false))
	command.show_reticle = bool(data.get("show_reticle", false))
	command.jump = bool(data.get("jump", false))
	command.slide_down = bool(data.get("slide_down", false))
	command.attack_down = bool(data.get("attack_down", false))
	command.block_down = bool(data.get("block_down", false))
	command.grenade = bool(data.get("grenade", false))
	command.cycle_weapon = bool(data.get("cycle_weapon", false))
	command.weapon_next = bool(data.get("weapon_next", false))
	command.weapon_previous = bool(data.get("weapon_previous", false))
	command.weapon_slot = int(data.get("weapon_slot", -1))
	return command
