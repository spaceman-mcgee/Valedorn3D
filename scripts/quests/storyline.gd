class_name ValStoryline
extends Resource

@export var id: String
@export var category_id: String
@export var title: String
@export_multiline var summary: String
@export var order := 0
@export var characters: PackedStringArray
@export var discovery_flags: PackedStringArray
@export var completion_flags: PackedStringArray
@export var completion_quests: PackedStringArray
@export var class_id: String
@export var specialization_id: String
@export var profession_id: String
@export var companion_id: String
@export var region_id: String
@export var icon: Texture2D
@export var accent := Color.TRANSPARENT
