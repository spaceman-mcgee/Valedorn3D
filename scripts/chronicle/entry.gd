class_name ValChronicleEntry
extends Resource

@export_enum("Discoveries", "Bestiary", "People", "Lore", "Legacy") var section := "Discoveries"
@export var id: String
@export var title: String
@export var category: String
@export var region: String
@export var portrait: Texture2D
## Public text is shown only after the entry is recorded.
@export_multiline var introduction: String
## Fact ID -> authored plain-text passage.
@export var facts: Dictionary[String, String]
## Fact ID -> minimum unique encounters.
@export var encounter_thresholds: Dictionary[String, int]
## Typed references such as People:tamsin or Quests:l:alder.
@export var links: PackedStringArray
## Reading the document can reveal independently gated facts.
@export var reading_unlocks: Dictionary[String, String]
