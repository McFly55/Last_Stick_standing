class_name CommandProvider
extends RefCounted

func sample(_match, _fighter: Fighter, _delta: float) -> PlayerCommand:
	return PlayerCommand.new()
