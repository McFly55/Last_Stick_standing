class_name Fighter
extends CharacterBody2D

signal died(fighter)

const GRAVITY: float = 1500.0
const ACCELERATION: float = 1800.0
const MAX_GRENADES: int = 6

var fighter_id: int = 0
var definition: CharacterDefinition
var catalog: ItemCatalog
var display_name: String = ""
var color: Color = Color.WHITE
var max_health: float = 100.0
var health: float = 100.0
var move_speed: float = 260.0
var jump_force: float = 560.0
var facing: int = 1
var inventory: Array[String] = []
var equipped_index: int = 0
var armor: ItemDefinition
var armor_durability: float = 0.0
var grenades: int = 0
var alive: bool = true
var attack_cooldown: float = 0.0
var grenade_cooldown: float = 0.0
var attack_flash: float = 0.0
var animation_time: float = 0.0
var last_attacker_id: int = 0

func setup(id_value: int, character: CharacterDefinition, item_catalog: ItemCatalog) -> void:
	fighter_id = id_value
	definition = character
	catalog = item_catalog
	display_name = character.display_name
	color = character.color
	max_health = character.max_health
	health = character.max_health
	move_speed = character.move_speed
	jump_force = character.jump_force
	inventory = [character.starting_weapon]
	collision_layer = 2
	collision_mask = 1
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(34.0, 64.0)
	collision.shape = shape
	add_child(collision)

func simulate_movement(command: PlayerCommand, delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	grenade_cooldown = maxf(0.0, grenade_cooldown - delta)
	attack_flash = maxf(0.0, attack_flash - delta)
	if not alive:
		return
	animation_time += delta
	var axis := clampf(command.move_axis, -1.0, 1.0)
	if absf(command.aim_axis) > 0.1:
		facing = 1 if command.aim_axis > 0.0 else -1
	elif absf(axis) > 0.1:
		facing = 1 if axis > 0.0 else -1
	velocity.x = move_toward(velocity.x, axis * move_speed, ACCELERATION * delta)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	if command.jump and is_on_floor():
		velocity.y = -jump_force
	move_and_slide()
	queue_redraw()

func cycle_weapon() -> void:
	if inventory.size() > 1:
		equipped_index = (equipped_index + 1) % inventory.size()
		queue_redraw()

func give_weapon(item_id: String) -> bool:
	if inventory.has(item_id):
		return false
	inventory.append(item_id)
	equipped_index = inventory.size() - 1
	queue_redraw()
	return true

func equip_armor(item: ItemDefinition) -> void:
	armor = item
	armor_durability = item.armor_durability
	queue_redraw()

func add_grenades(amount: int) -> void:
	grenades = mini(MAX_GRENADES, grenades + amount)
	queue_redraw()

func equipped_item() -> ItemDefinition:
	if inventory.is_empty() or equipped_index < 0 or equipped_index >= inventory.size():
		return null
	return catalog.get_item(inventory[equipped_index])

func take_damage(amount: float, attacker_id: int, hit_direction: float = 0.0, knockback: float = 0.0) -> float:
	if not alive or amount <= 0.0:
		return 0.0
	last_attacker_id = attacker_id
	var remaining := amount
	if armor != null and armor_durability > 0.0:
		var absorbed := minf(remaining * armor.armor_absorption, armor_durability)
		armor_durability -= absorbed
		remaining -= absorbed
		if armor_durability <= 0.0:
			armor = null
			armor_durability = 0.0
	health = maxf(0.0, health - remaining)
	if knockback > 0.0:
		velocity += Vector2(hit_direction * knockback, -knockback * 0.35)
	if health <= 0.0:
		alive = false
		collision_layer = 0
		collision_mask = 0
		velocity = Vector2.ZERO
		died.emit(self)
	queue_redraw()
	return remaining

func _draw() -> void:
	var body_color := color if alive else Color(0.25, 0.27, 0.3)
	var stride := sin(animation_time * 12.0) * 8.0 if alive and absf(velocity.x) > 20.0 else 0.0
	draw_circle(Vector2(0.0, -45.0), 12.0, body_color)
	draw_line(Vector2(0.0, -32.0), Vector2(0.0, 10.0), body_color, 5.0, true)
	draw_line(Vector2(0.0, 10.0), Vector2(-12.0 + stride, 32.0), body_color, 5.0, true)
	draw_line(Vector2(0.0, 10.0), Vector2(12.0 - stride, 32.0), body_color, 5.0, true)
	draw_line(Vector2(0.0, -22.0), Vector2(facing * 20.0, -4.0), body_color, 4.0, true)
	draw_line(Vector2(0.0, -20.0), Vector2(-facing * 16.0, -2.0), body_color, 4.0, true)
	if armor != null:
		draw_line(Vector2(0.0, -28.0), Vector2(0.0, 4.0), armor.color, 11.0, true)
	var weapon := equipped_item()
	if weapon != null and alive:
		var hand := Vector2(facing * 20.0, -4.0)
		if weapon.kind == ItemDefinition.Kind.RANGED:
			draw_line(hand, hand + Vector2(facing * 24.0, 0.0), weapon.color, 6.0, true)
		elif weapon.kind == ItemDefinition.Kind.MELEE:
			draw_line(hand, hand + Vector2(facing * 30.0, -20.0), weapon.color, 4.0, true)
	if attack_flash > 0.0 and weapon != null:
		var reach := weapon.attack_range
		draw_arc(Vector2(0.0, -8.0), reach * 0.65, -1.2 if facing > 0 else 1.9, 1.2 if facing > 0 else 4.3, 20, Color(1.0, 0.9, 0.4, attack_flash * 5.0), 3.0, true)
	draw_rect(Rect2(-35.0, -76.0, 70.0, 7.0), Color(0.08, 0.08, 0.1))
	draw_rect(Rect2(-35.0, -76.0, 70.0 * health / max_health, 7.0), Color(0.2, 0.9, 0.35) if alive else Color(0.3, 0.3, 0.3))
	draw_string(ThemeDB.fallback_font, Vector2(-60.0, -84.0), display_name, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, body_color)
