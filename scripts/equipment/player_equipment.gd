class_name ValPlayerEquipment3D
extends Node

signal changed
var training_layers: Array[ValEquipmentVisual3D] = []

## A single main-hand loadout reference. Inventory ownership is not implemented yet.
@export var available_weapons: Array[ValWeaponDefinition3D] = []
var active_weapon: ValWeaponDefinition3D
var current_class: StringName
var training_bow_held := false
@onready var visual := get_node("../Visual") as ValCharacterModel3D

func use_class(profile: ValClassProfile3D) -> void:
	if current_class == profile.id:
		return
	current_class = profile.id
	if profile.starting_weapon != null:
		equip(profile.starting_weapon.id)
	else:
		equip(&"")

func equip(id: StringName) -> bool:
	var selected: ValWeaponDefinition3D
	if id != &"":
		for definition in available_weapons:
			if definition.id == id and current_class in definition.compatible_classes:
				selected = definition
				break
		if selected == null:
			return false
	active_weapon = selected
	visual.show_weapon(selected, uses_placeholder_weapon())
	changed.emit()
	return true

func equipped_id() -> StringName:
	return active_weapon.id if active_weapon != null else &""


func set_training_layer(layer: ValEquipmentVisual3D) -> void:
	training_layers.clear()
	if layer != null:
		training_layers.append(layer)
	visual.show_layers(training_layers)
	changed.emit()

func uses_placeholder_weapon() -> bool:
	return current_class in [&"magister", &"hierophant"]
