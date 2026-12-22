class_name ValQuestDefinition
extends Resource

@export var id: String
@export var storyline_id: String
@export var title: String
@export_multiline var description: String
@export var order := 0
@export var objectives: Array[ValQuestObjective]
@export var prerequisites: PackedStringArray
@export var any_prerequisite: PackedStringArray
@export var successors: PackedStringArray
@export var discovery_flags: PackedStringArray
@export var activation_flags: PackedStringArray
@export var completion_flags: PackedStringArray
@export var locations: PackedStringArray
@export var characters: PackedStringArray
@export var rewards: PackedStringArray
@export var reward_reveal_flags: PackedStringArray
