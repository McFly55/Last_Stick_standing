class_name Grenade
extends CharacterBody2D

var item: ItemDefinition
var owner_id: int = 0
var fuse: float = 1.5
var color: Color = Color.WHITE

func setup(shooter: Fighter, item_definition: ItemDefinition) -> void:
	item = item_definition
	owner_id = shooter.fighter_id
	fuse = item.fuse_time
	color = item.color
	position = shooter.position + Vector2(0.0, -30.0) + shooter.aim_direction * 28.0
	velocity = shooter.aim_direction * 380.0 + Vector2(0.0, -180.0)
	collision_layer = 0
	collision_mask = 1
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	collision.shape = shape
	add_child(collision)

func simulate(delta: float, battle_match: BattleMatch) -> void:
	velocity.y += 1200.0 * delta
	var collision := move_and_collide(velocity * delta)
	if collision != null:
		velocity = velocity.bounce(collision.get_normal()) * 0.45
	fuse -= delta
	if fuse <= 0.0:
		battle_match.explode(position, owner_id, item)
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var blink := Color.WHITE if fmod(fuse, 0.3) < 0.15 else color
	draw_circle(Vector2.ZERO, 8.0, blink)
	draw_line(Vector2(2.0, -7.0), Vector2(7.0, -13.0), color, 3.0, true)
