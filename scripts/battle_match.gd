class_name BattleMatch
extends Node2D

signal announcement(text: String)
signal match_finished(winner_text: String)

var level_definition: LevelDefinition
var catalog: ItemCatalog
var fighters: Array[Fighter] = []
var pickups: Array[LootPickup] = []
var projectiles: Array[Projectile] = []
var grenades: Array[Grenade] = []
var match_over: bool = false
var winner_text: String = ""
var elapsed: float = 0.0

func setup(level: LevelDefinition, item_catalog: ItemCatalog, characters: Array[CharacterDefinition]) -> void:
	level_definition = level
	catalog = item_catalog
	var game_level := GameLevel.new()
	add_child(game_level)
	game_level.build(level_definition)
	for index in range(characters.size()):
		var fighter := Fighter.new()
		fighter.setup(index + 1, characters[index], catalog)
		fighter.position = level_definition.spawn_points[index % level_definition.spawn_points.size()]
		add_child(fighter)
		fighter.died.connect(_on_fighter_died)
		fighters.append(fighter)
	for index in range(mini(level_definition.loot_item_ids.size(), level_definition.loot_positions.size())):
		spawn_pickup(level_definition.loot_item_ids[index], level_definition.loot_positions[index])

func simulate(commands: Dictionary, delta: float) -> void:
	if match_over:
		return
	elapsed += delta
	for fighter in fighters:
		if not fighter.alive:
			continue
		var command: PlayerCommand = commands.get(fighter.fighter_id, PlayerCommand.new())
		fighter.simulate_movement(command, delta)
		if command.cycle_weapon or command.weapon_next:
			fighter.cycle_weapon(1)
		if command.weapon_previous:
			fighter.cycle_weapon(-1)
		if command.weapon_slot >= 0:
			fighter.select_weapon(command.weapon_slot)
		if command.attack_down:
			try_attack(fighter)
		if command.grenade:
			try_throw_grenade(fighter)
		if fighter.position.y > level_definition.world_size.y + 120.0:
			apply_damage(fighter, 9999.0, 0)
	_collect_pickups()
	for projectile in projectiles.duplicate():
		if is_instance_valid(projectile) and not projectile.is_queued_for_deletion():
			projectile.simulate(delta, self)
	for grenade in grenades.duplicate():
		if is_instance_valid(grenade) and not grenade.is_queued_for_deletion():
			grenade.simulate(delta, self)
	_cleanup_projectiles()
	_check_match_over()

func try_attack(fighter: Fighter) -> void:
	if not fighter.alive or fighter.attack_cooldown > 0.0 or fighter.is_blocking or match_over:
		return
	var item := fighter.equipped_item()
	if item == null or item.kind not in [ItemDefinition.Kind.MELEE, ItemDefinition.Kind.RANGED]:
		return
	fighter.attack_cooldown = item.cooldown
	fighter.attack_flash = 0.18
	if item.kind == ItemDefinition.Kind.RANGED:
		var projectile := Projectile.new()
		projectile.setup(fighter, item)
		add_child(projectile)
		projectiles.append(projectile)
		return
	for other in get_alive_enemies(fighter):
		var offset := other.position - fighter.position
		if offset.length() > item.attack_range:
			continue
		if offset.length_squared() > 18.0 * 18.0 and offset.normalized().dot(fighter.aim_direction) < 0.35:
			continue
		apply_damage(other, item.damage, fighter.fighter_id, offset.normalized(), item.knockback)

func try_throw_grenade(fighter: Fighter) -> void:
	if not fighter.alive or fighter.grenades <= 0 or fighter.grenade_cooldown > 0.0 or fighter.is_blocking or match_over:
		return
	var item := catalog.get_item("grenade")
	if item == null:
		return
	fighter.grenades -= 1
	fighter.grenade_cooldown = 0.8
	var grenade := Grenade.new()
	grenade.setup(fighter, item)
	add_child(grenade)
	grenades.append(grenade)

func apply_damage(target: Fighter, amount: float, attacker_id: int, hit_direction: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if not target.alive or match_over:
		return
	var applied := target.take_damage(amount, attacker_id, hit_direction, knockback)
	if applied > 0.0:
		spawn_effect(target.position + Vector2(0.0, -20.0), 18.0, Color(1.0, 0.3, 0.25), 0.2)

func explode(at: Vector2, attacker_id: int, item: ItemDefinition) -> void:
	spawn_effect(at, item.explosion_radius, item.color, 0.45)
	for fighter in fighters:
		if not fighter.alive:
			continue
		var offset := fighter.position - at
		var distance := offset.length()
		if distance > item.explosion_radius:
			continue
		var strength := 1.0 - 0.55 * distance / item.explosion_radius
		apply_damage(fighter, item.damage * strength, attacker_id, offset.normalized(), item.knockback * strength)

func spawn_pickup(item_id: String, at: Vector2) -> LootPickup:
	var item := catalog.get_item(item_id)
	if item == null:
		push_warning("Unbekanntes Item: " + item_id)
		return null
	var pickup := LootPickup.new()
	pickup.setup(item)
	pickup.position = at
	add_child(pickup)
	pickups.append(pickup)
	return pickup

func spawn_effect(at: Vector2, radius: float, color: Color, duration: float) -> void:
	var effect := Effect.new()
	effect.setup(radius, color, duration)
	effect.position = at
	add_child(effect)

func get_fighter(id: int) -> Fighter:
	for fighter in fighters:
		if fighter.fighter_id == id:
			return fighter
	return null

func get_alive_fighters() -> Array[Fighter]:
	var result: Array[Fighter] = []
	for fighter in fighters:
		if fighter.alive:
			result.append(fighter)
	return result

func get_alive_enemies(fighter: Fighter) -> Array[Fighter]:
	var result: Array[Fighter] = []
	for other in fighters:
		if other.fighter_id != fighter.fighter_id and other.alive:
			result.append(other)
	return result

func nearest_useful_pickup(fighter: Fighter, maximum_distance: float) -> LootPickup:
	var nearest: LootPickup
	var nearest_distance := maximum_distance * maximum_distance
	for pickup in pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion() or not is_pickup_useful(fighter, pickup):
			continue
		var distance := fighter.position.distance_squared_to(pickup.position)
		if distance < nearest_distance:
			nearest = pickup
			nearest_distance = distance
	return nearest

func is_pickup_useful(fighter: Fighter, pickup: LootPickup) -> bool:
	match pickup.item.kind:
		ItemDefinition.Kind.MELEE, ItemDefinition.Kind.RANGED:
			return not fighter.inventory.has(pickup.item.id)
		ItemDefinition.Kind.ARMOR:
			if fighter.armor == null:
				return true
			if pickup.item.id == fighter.armor.id:
				return fighter.armor_durability < pickup.item.armor_durability
			return pickup.item.armor_absorption > fighter.armor.armor_absorption
		ItemDefinition.Kind.GRENADE:
			return fighter.grenades < Fighter.MAX_GRENADES
	return false

func _collect_pickups() -> void:
	for pickup in pickups.duplicate():
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		for fighter in fighters:
			if not fighter.alive or fighter.position.distance_to(pickup.position) > 52.0:
				continue
			var collected := false
			match pickup.item.kind:
				ItemDefinition.Kind.MELEE, ItemDefinition.Kind.RANGED:
					collected = fighter.give_weapon(pickup.item.id)
				ItemDefinition.Kind.ARMOR:
					if is_pickup_useful(fighter, pickup):
						fighter.equip_armor(pickup.item)
						collected = true
				ItemDefinition.Kind.GRENADE:
					if fighter.grenades < Fighter.MAX_GRENADES:
						fighter.add_grenades(2)
						collected = true
			if collected:
				announcement.emit("%s: %s aufgenommen" % [fighter.display_name, pickup.item.display_name])
				pickup.queue_free()
				pickups.erase(pickup)
				break

func _on_fighter_died(fighter: Fighter) -> void:
	announcement.emit("%s ist ausgeschieden" % fighter.display_name)
	var drop_index := 0
	for item_id in fighter.inventory:
		if item_id != fighter.definition.starting_weapon:
			spawn_pickup(item_id, fighter.position + Vector2(drop_index * 28 - 28, -20))
			drop_index += 1
	if fighter.armor != null:
		spawn_pickup(fighter.armor.id, fighter.position + Vector2(drop_index * 28 - 28, -20))
	if fighter.grenades > 0:
		spawn_pickup("grenade", fighter.position + Vector2(0.0, -45.0))

func _check_match_over() -> void:
	if match_over or fighters.is_empty():
		return
	var alive := get_alive_fighters()
	if alive.size() > 1:
		return
	match_over = true
	winner_text = "%s gewinnt!" % alive[0].display_name if alive.size() == 1 else "Unentschieden"
	match_finished.emit(winner_text)
	announcement.emit(winner_text)

func _cleanup_projectiles() -> void:
	for projectile in projectiles.duplicate():
		if not is_instance_valid(projectile) or projectile.is_queued_for_deletion():
			projectiles.erase(projectile)
	for grenade in grenades.duplicate():
		if not is_instance_valid(grenade) or grenade.is_queued_for_deletion():
			grenades.erase(grenade)
	for pickup in pickups.duplicate():
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			pickups.erase(pickup)
