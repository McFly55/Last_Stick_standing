class_name BotController
extends CommandProvider

var sequence: int = 0
var think_timer: float = 0.0
var grenade_timer: float = 1.5
var strafe_timer: float = 0.0
var strafe_direction: float = 0.0
var target_id: int = 0
var random := RandomNumberGenerator.new()

func _init() -> void:
	random.seed = 7331

func sample(battle_match, fighter: Fighter, delta: float) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.sequence = sequence
	sequence += 1
	if not fighter.alive:
		return command
	think_timer -= delta
	grenade_timer -= delta
	strafe_timer -= delta
	if think_timer <= 0.0:
		target_id = _nearest_enemy_id(battle_match, fighter)
		think_timer = random.randf_range(0.08, 0.16)
	var target: Fighter = battle_match.get_fighter(target_id)
	if target == null or not target.alive:
		target = _nearest_enemy(battle_match, fighter)
		target_id = target.fighter_id if target != null else 0
	var pickup: LootPickup = battle_match.nearest_useful_pickup(fighter, 420.0)
	if target == null and pickup == null:
		return command
	var needs_loot := fighter.inventory.size() <= 1 or fighter.armor == null or fighter.grenades == 0
	var engaging := target != null and (pickup == null or not needs_loot)
	var destination := target.position if engaging else pickup.position
	var offset := destination - fighter.position
	command.aim_direction = offset.normalized() if offset.length_squared() > 0.01 else fighter.aim_direction
	command.aim_position = destination
	command.has_aim_position = true
	command.aim_axis = command.aim_direction.x
	var weapon := fighter.equipped_item()
	if weapon == null:
		return command
	if engaging:
		var distance := absf(offset.x)
		if weapon.kind == ItemDefinition.Kind.RANGED:
			if distance > 340.0:
				command.move_axis = signf(offset.x)
			elif distance < 150.0:
				command.move_axis = -signf(offset.x)
		else:
			if distance > weapon.attack_range * 0.72:
				command.move_axis = signf(offset.x)
		if strafe_timer <= 0.0:
			strafe_timer = random.randf_range(0.5, 1.1)
			strafe_direction = random.randf_range(-1.0, 1.0)
		if absf(command.move_axis) < 0.1:
			command.move_axis = strafe_direction * 0.35
		var vertical_distance := absf(offset.y)
		if weapon.kind == ItemDefinition.Kind.MELEE:
			command.attack_down = offset.length() <= weapon.attack_range and vertical_distance < 100.0
		else:
			command.attack_down = offset.length() <= weapon.attack_range and vertical_distance < 240.0
		if fighter.grenades > 0 and grenade_timer <= 0.0 and distance > 180.0 and distance < 480.0 and vertical_distance < 140.0:
			command.grenade = true
			grenade_timer = random.randf_range(2.5, 4.0)
	else:
		command.move_axis = signf(offset.x) if absf(offset.x) > 24.0 else 0.0
	if fighter.is_on_wall() and fighter.is_on_floor():
		command.jump = true
	elif offset.y < -55.0 and fighter.is_on_floor():
		command.jump = true
	elif engaging and absf(offset.x) > 180.0 and fighter.is_on_floor() and random.randf() < 0.015:
		command.jump = true
	return command

func _nearest_enemy_id(battle_match, fighter: Fighter) -> int:
	var enemy := _nearest_enemy(battle_match, fighter)
	return enemy.fighter_id if enemy != null else 0

func _nearest_enemy(battle_match, fighter: Fighter) -> Fighter:
	var nearest: Fighter
	var nearest_distance := INF
	for other in battle_match.get_alive_enemies(fighter):
		var distance := fighter.position.distance_squared_to(other.position)
		if distance < nearest_distance:
			nearest = other
			nearest_distance = distance
	return nearest
