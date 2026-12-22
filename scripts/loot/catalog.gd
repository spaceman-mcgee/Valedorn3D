class_name ValLootCatalog3D
extends Resource

@export var items: Array[ValLootItem3D]

func item(id: String) -> ValLootItem3D:
	for entry in items:
		if entry != null and entry.id == id:
			return entry
	return null
