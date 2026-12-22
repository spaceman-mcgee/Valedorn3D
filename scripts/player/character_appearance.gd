class_name ValCharacterAppearance3D
extends Resource

@export_enum("human", "elf", "orc", "tiefling") var race := "human"
@export_enum("male", "female") var body_type := "male"
@export var body_model: PackedScene
@export var head_variant: StringName
@export var skin_color := Color("#c39a70")
@export var eye_color := Color("#605745")
@export var hair_style: StringName
@export var hair_color := Color("#48382c")
@export var facial_hair: StringName
@export var facial_values: Dictionary
@export var racial_attachments: Array[ValEquipmentVisual3D] = []
@export var base_garments: Array[ValEquipmentVisual3D] = []
@export var animation_player_path: NodePath
@export var animation_tree_path: NodePath
@export var skeleton_path: NodePath
@export var equipment_sockets: Dictionary
@export var body_regions: Dictionary
@export var hair_path: NodePath
