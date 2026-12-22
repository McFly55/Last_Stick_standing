class_name ItemCatalog
extends Resource

@export var items: Array[ItemDefinition] = []

func get_item(item_id: String) -> ItemDefinition:
	for item in items:
		if item != null and item.id == item_id:
			return item
	return null
