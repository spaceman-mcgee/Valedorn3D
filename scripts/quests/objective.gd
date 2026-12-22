class_name ValQuestObjective
extends Resource

@export var id: String
@export var title: String
@export var event_id: String
@export_range(1, 10000) var target := 1
@export var reveal_flags: PackedStringArray
@export var required := true
