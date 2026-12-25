class_name ValWeaponDefinition3D
extends Resource
const CATEGORY := "Weapon"
const STACKABLE := false

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var weapon_type := "One-handed sword"
@export var rarity := "Common"
@export var compatible_classes: Array[StringName] = []
@export var visual_definition: ValEquipmentVisual3D
@export var equipped_model: PackedScene
@export var icon: Texture2D
@export var grip_socket := &"Grip.R"
@export var grip_transform := Transform3D.IDENTITY

@export_group("Light Attack")
@export_range(0.0, 100.0) var base_damage := 12.0
@export_range(0.0, 10.0) var attack_reach := 2.0
@export_range(0.1, 3.0) var attack_speed_multiplier := 1.0
## Reserved for a future critical hit resolver.
@export var critical_hit_modifier := 0.0
@export var animation_profile: StringName
@export var trail_effect: PackedScene
