class_name Fighter
extends CharacterBody2D

signal died(fighter)

const GRAVITY: float = 1500.0
const ACCELERATION: float = 1800.0
const MAX_GRENADES: int = 6
const SLIDE_SPEED: float = 430.0
const SLIDE_DURATION: float = 0.32
const BLOCK_DAMAGE_MULTIPLIER: float = 0.25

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
var aim_direction: Vector2 = Vector2.RIGHT
var aim_position: Vector2 = Vector2.ZERO
var reticle_visible: bool = false
var inventory: Array[String] = []
var equipped_index: int = 0
var armor: ItemDefinition
var armor_durability: float = 0.0
var grenades: int = 0
var alive: bool = true
var attack_cooldown: float = 0.0
var grenade_cooldown: float = 0.0
var attack_flash: float = 0.0
var block_flash: float = 0.0
var animation_time: float = 0.0
var last_attacker_id: int = 0
var is_ducking: bool = false
var is_sliding: bool = false
var is_blocking: bool = false
var slide_timer: float = 0.0
var slide_direction: int = 1
var slide_was_down: bool = false
var collision: CollisionShape2D
var body_shape: RectangleShape2D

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
	collision = CollisionShape2D.new()
	body_shape = RectangleShape2D.new()
	body_shape.size = Vector2(34.0, 64.0)
	collision.shape = body_shape
	add_child(collision)

func simulate_movement(command: PlayerCommand, delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	grenade_cooldown = maxf(0.0, grenade_cooldown - delta)
	attack_flash = maxf(0.0, attack_flash - delta)
	block_flash = maxf(0.0, block_flash - delta)
	if not alive:
		return
	animation_time += delta
	var axis := clampf(command.move_axis, -1.0, 1.0)
	if command.aim_direction.length_squared() > 0.001:
		aim_direction = command.aim_direction.normalized()
	elif absf(command.aim_axis) > 0.1:
		aim_direction = Vector2(signf(command.aim_axis), 0.0)
	elif absf(axis) > 0.1 and not command.has_aim_position:
		aim_direction = Vector2(signf(axis), 0.0)
	if absf(aim_direction.x) > 0.05:
		facing = 1 if aim_direction.x > 0.0 else -1
	aim_position = command.aim_position if command.has_aim_position else position + aim_direction * 160.0
	reticle_visible = command.show_reticle
	var slide_pressed := command.slide_down and not slide_was_down
	slide_was_down = command.slide_down
	if command.jump and is_on_floor():
		is_sliding = false
		slide_timer = 0.0
		_set_ducked(false)
		velocity.y = -jump_force
	else:
		if command.slide_down and is_on_floor():
			if slide_pressed and (absf(velocity.x) > 35.0 or absf(axis) > 0.1):
				is_sliding = true
				slide_timer = SLIDE_DURATION
				var direction_value := velocity.x if absf(velocity.x) > 35.0 else axis
				slide_direction = 1 if direction_value >= 0.0 else -1
				velocity.x = slide_direction * SLIDE_SPEED
			_set_ducked(true)
		else:
			is_sliding = false
			slide_timer = 0.0
			_set_ducked(false)
	if is_sliding:
		slide_timer -= delta
		velocity.x = move_toward(velocity.x, slide_direction * SLIDE_SPEED, 900.0 * delta)
		if slide_timer <= 0.0:
			is_sliding = false
	else:
		var speed := move_speed
		if is_ducking or command.block_down:
			speed *= 0.45
		velocity.x = move_toward(velocity.x, axis * speed, ACCELERATION * delta)
	is_blocking = command.block_down and not is_sliding
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	move_and_slide()
	queue_redraw()

func cycle_weapon(direction: int = 1) -> void:
	if inventory.size() > 1:
		equipped_index = (equipped_index + direction + inventory.size()) % inventory.size()
		queue_redraw()

func select_weapon(slot: int) -> void:
	if slot >= 0 and slot < inventory.size():
		equipped_index = slot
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

func take_damage(amount: float, attacker_id: int, hit_direction: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> float:
	if not alive or amount <= 0.0:
		return 0.0
	last_attacker_id = attacker_id
	var remaining := amount
	if is_blocking and hit_direction.length_squared() > 0.001:
		var incoming := hit_direction.normalized()
		if aim_direction.dot(-incoming) > 0.15:
			remaining *= BLOCK_DAMAGE_MULTIPLIER
			block_flash = 0.18
	if armor != null and armor_durability > 0.0:
		var absorbed := minf(remaining * armor.armor_absorption, armor_durability)
		armor_durability -= absorbed
		remaining -= absorbed
		if armor_durability <= 0.0:
			armor = null
			armor_durability = 0.0
	health = maxf(0.0, health - remaining)
	if knockback > 0.0 and hit_direction.length_squared() > 0.001:
		velocity += Vector2(hit_direction.normalized().x * knockback, -knockback * 0.35)
	if health <= 0.0:
		alive = false
		collision_layer = 0
		collision_mask = 0
		velocity = Vector2.ZERO
		died.emit(self)
	queue_redraw()
	return remaining

func _set_ducked(value: bool) -> void:
	if is_ducking == value:
		return
	is_ducking = value
	body_shape.size = Vector2(34.0, 36.0 if value else 64.0)
	collision.position.y = 14.0 if value else 0.0
	queue_redraw()

func _draw() -> void:
	var body_color := color if alive else Color(0.25, 0.27, 0.3)
	var crouch_offset := 14.0 if is_ducking else 0.0
	var stride := sin(animation_time * 12.0) * 8.0 if alive and absf(velocity.x) > 20.0 and not is_ducking else 0.0
	var head := Vector2(0.0, -45.0 + crouch_offset)
	var shoulder := Vector2(0.0, -22.0 + crouch_offset)
	draw_circle(head, 12.0, body_color)
	draw_line(Vector2(0.0, -32.0 + crouch_offset), Vector2(0.0, 10.0), body_color, 5.0, true)
	draw_line(Vector2(0.0, 10.0), Vector2(-12.0 + stride, 32.0), body_color, 5.0, true)
	draw_line(Vector2(0.0, 10.0), Vector2(12.0 - stride, 32.0), body_color, 5.0, true)
	var hand := shoulder + aim_direction * 20.0
	draw_line(shoulder, hand, body_color, 4.0, true)
	draw_line(shoulder, shoulder - aim_direction * 16.0, body_color, 4.0, true)
	if armor != null:
		draw_line(Vector2(0.0, -28.0 + crouch_offset), Vector2(0.0, 4.0), armor.color, 11.0, true)
	var weapon := equipped_item()
	if weapon != null and alive:
		if weapon.kind == ItemDefinition.Kind.RANGED:
			draw_line(hand, hand + aim_direction * 24.0, weapon.color, 6.0, true)
		elif weapon.kind == ItemDefinition.Kind.MELEE:
			draw_line(hand, hand + aim_direction * 30.0, weapon.color, 4.0, true)
	if attack_flash > 0.0 and weapon != null:
		var reach := weapon.attack_range
		var angle := aim_direction.angle()
		draw_arc(Vector2(0.0, -8.0 + crouch_offset), reach * 0.65, angle - 0.7, angle + 0.7, 20, Color(1.0, 0.9, 0.4, attack_flash * 5.0), 3.0, true)
	if is_blocking or block_flash > 0.0:
		var shield_center := Vector2(0.0, -8.0 + crouch_offset) + aim_direction * 30.0
		var side := Vector2(-aim_direction.y, aim_direction.x) * 19.0
		var shield_color := Color(0.35, 0.85, 1.0, 0.95) if is_blocking else Color(0.35, 0.85, 1.0, block_flash * 5.0)
		draw_line(shield_center - side, shield_center + side, shield_color, 6.0, true)
	if reticle_visible and alive:
		var target := to_local(aim_position)
		draw_arc(target, 10.0, 0.0, TAU, 24, color, 2.0, true)
		draw_line(target + Vector2(-15.0, 0.0), target + Vector2(-5.0, 0.0), color, 2.0)
		draw_line(target + Vector2(5.0, 0.0), target + Vector2(15.0, 0.0), color, 2.0)
		draw_line(target + Vector2(0.0, -15.0), target + Vector2(0.0, -5.0), color, 2.0)
		draw_line(target + Vector2(0.0, 5.0), target + Vector2(0.0, 15.0), color, 2.0)
	draw_rect(Rect2(-35.0, -76.0 + crouch_offset, 70.0, 7.0), Color(0.08, 0.08, 0.1))
	draw_rect(Rect2(-35.0, -76.0 + crouch_offset, 70.0 * health / max_health, 7.0), Color(0.2, 0.9, 0.35) if alive else Color(0.3, 0.3, 0.3))
	draw_string(ThemeDB.fallback_font, Vector2(-60.0, -84.0 + crouch_offset), display_name, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, body_color)
