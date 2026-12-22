class_name GameCamera
extends Camera2D

var battle_match: BattleMatch

func bind(match_reference: BattleMatch) -> void:
	battle_match = match_reference
	limit_left = 0
	limit_top = 0
	limit_right = int(match_reference.level_definition.world_size.x)
	limit_bottom = int(match_reference.level_definition.world_size.y)
	position = Vector2(640.0, 360.0)

func _process(delta: float) -> void:
	if battle_match == null:
		return
	var alive := battle_match.get_alive_fighters()
	if alive.is_empty():
		return
	var minimum_x := alive[0].position.x
	var maximum_x := alive[0].position.x
	var center := Vector2.ZERO
	for fighter in alive:
		minimum_x = minf(minimum_x, fighter.position.x)
		maximum_x = maxf(maximum_x, fighter.position.x)
		center += fighter.position
	center /= alive.size()
	var spread := maximum_x - minimum_x
	var desired_zoom := clampf(1000.0 / (spread + 500.0), 0.55, 1.0)
	zoom = zoom.lerp(Vector2.ONE * desired_zoom, 1.0 - exp(-delta * 3.0))
	position.x = lerpf(position.x, center.x, 1.0 - exp(-delta * 4.0))
	position.y = 360.0
