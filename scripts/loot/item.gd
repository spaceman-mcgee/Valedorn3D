class_name ValLootItem3D
extends Resource

@export var id: String
@export var title: String
@export_multiline var description: String
@export_enum("currency", "gemstone", "material", "equipment") var category := "gemstone"
@export_range(1, 100000) var stack_limit := 49
@export var base_value := 0
@export var rarity: String
@export var visual: ValLootVisual3D
