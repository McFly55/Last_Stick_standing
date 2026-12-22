class_name GameLevel
extends Node2D

var definition: LevelDefinition

func build(level_definition: LevelDefinition) -> void:
	definition = level_definition
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	for rectangle in definition.platforms:
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rectangle.size
		collision.shape = shape
		collision.position = rectangle.position + rectangle.size * 0.5
		collision.one_way_collision = rectangle.size.y <= 40.0 and rectangle.position.x >= 0.0 and rectangle.position.x + rectangle.size.x <= definition.world_size.x
		body.add_child(collision)
	add_child(body)
	queue_redraw()

func _draw() -> void:
	if definition == null:
		return
	draw_rect(Rect2(Vector2.ZERO, definition.world_size), definition.background_color)
	for index in range(8):
		var x := float(index) * 380.0 - 120.0
		var height := 170.0 + float((index * 73) % 130)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 640.0), Vector2(x + 190.0, 640.0 - height), Vector2(x + 380.0, 640.0)]), Color(0.07, 0.09, 0.14))
	for index in range(32):
		var point := Vector2(float((index * 193) % 2560), float((index * 47) % 330) + 30.0)
		draw_circle(point, 1.5, Color(0.5, 0.65, 0.85, 0.45))
	for rectangle in definition.platforms:
		if rectangle.position.x < 0.0 or rectangle.position.x + rectangle.size.x > definition.world_size.x:
			continue
		var platform_color := Color(0.12, 0.17, 0.22) if rectangle.size.y > 40.0 else Color(0.16, 0.23, 0.29)
		draw_rect(rectangle, platform_color)
		draw_line(rectangle.position, rectangle.position + Vector2(rectangle.size.x, 0.0), Color(0.25, 0.65, 0.55), 4.0)
