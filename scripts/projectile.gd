class_name Projectile
extends Node2D

var velocity: Vector2 = Vector2.ZERO
var damage: float = 0.0
var knockback: float = 0.0
var owner_id: int = 0
var remaining_life: float = 1.0
var color: Color = Color.WHITE

func setup(shooter: Fighter, item: ItemDefinition) -> void:
	owner_id = shooter.fighter_id
	position = shooter.position + Vector2(0.0, -10.0) + shooter.aim_direction * 30.0
	velocity = shooter.aim_direction * item.projectile_speed
	damage = item.damage
	knockback = item.knockback
	remaining_life = item.attack_range / item.projectile_speed
	color = item.color

func simulate(delta: float, battle_match: BattleMatch) -> void:
	var start := position
	var end := start + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(start, end, 3)
	var shooter := battle_match.get_fighter(owner_id)
	if shooter != null:
		query.exclude = [shooter.get_rid()]
	var hit := battle_match.get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		position = hit.position
		var collider = hit.collider
		if collider is Fighter:
			battle_match.apply_damage(collider, damage, owner_id, velocity.normalized(), knockback)
		battle_match.spawn_effect(position, 14.0, color, 0.18)
		queue_free()
		return
	position = end
	remaining_life -= delta
	if remaining_life <= 0.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	draw_line(-velocity.normalized() * 12.0, Vector2.ZERO, color, 4.0, true)
	draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
