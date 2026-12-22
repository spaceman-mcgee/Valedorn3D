class_name ValEquipmentVisual3D
extends Resource

const SLOTS := [&"headpiece", &"chestpiece", &"gauntlets", &"greaves", &"boots", &"main_hand", &"off_hand"]
enum Binding { RIGID, SKINNED }
@export var id: StringName
@export var slot: StringName
@export var model: PackedScene
@export var male_fit: PackedScene
@export var female_fit: PackedScene
@export var fallback: PackedScene
@export var binding := Binding.RIGID
@export var socket: StringName
@export var local_transform := Transform3D.IDENTITY
@export var covered_regions: Array[StringName]
@export var hide_hair := false
@export var allowed_races: Array[String]
@export var material_override: Material

func model_for(body_type: String) -> PackedScene:
	var fit := female_fit if body_type == "female" else male_fit
	return fit if fit != null else (model if model != null else fallback)
