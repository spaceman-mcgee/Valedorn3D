class_name ValTerrainStamp3D
extends Resource
## Editor-authored mask shared by the height sampler and material palette.

@export var center := Vector2.ZERO
@export var radius := Vector2(5.0, 5.0)
@export_range(0.05, 0.95) var feather := 0.35
@export var flatten := false
@export var elevation := 0.0
@export var paint := false
@export var color := Color("#696452")
@export var protect_props := true

func weight(point: Vector2) -> float:
	var distance := ((point - center) / radius.abs().max(Vector2.ONE)).length()
	return 1.0 - smoothstep(1.0 - feather, 1.0, distance)
