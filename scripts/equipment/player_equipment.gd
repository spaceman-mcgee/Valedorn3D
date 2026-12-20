class_name ValPlayerEquipment3D
extends Node

## A single main-hand loadout reference. Inventory ownership is not implemented yet.
@export var available_weapons: Array[ValWeaponDefinition3D] = []
var active_weapon: ValWeaponDefinition3D
var current_class: StringName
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
	visual.show_weapon(selected, current_class != &"warrior")
	return true

func equipped_id() -> StringName:
	return active_weapon.id if active_weapon != null else &""
