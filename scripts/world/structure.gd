class_name ValStructure3D
extends Marker3D

enum Policy { FIXED, GUARANTEED, PROBABILISTIC, CONDITIONAL }
@export var stable_id: StringName
@export var title: String
@export var chronicle_eligible := true
@export var chronicle_category := "Landmarks"
@export var chronicle_region: String
@export_multiline var chronicle_description: String
@export var scene: PackedScene
@export var policy := Policy.FIXED
@export_range(1, 343) var chance_denominator := 7
@export var footprint_radius := 3.0
@export var allowed_biomes := PackedInt32Array([1, 2])

func eligible(seed_value: int, condition: bool) -> bool:
	match policy:
		Policy.CONDITIONAL: return condition
		Policy.PROBABILISTIC:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			return rng.randi_range(1, chance_denominator) == 1
		_: return true
