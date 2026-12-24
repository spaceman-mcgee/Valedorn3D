class_name ValWorldLighting3D
extends Node3D

@export var environment_profile: Environment
@export var sun_color := Color("#fff1da")
@export_range(0.0, 3.0) var sun_energy := 1.0
@export_range(0.0, 90.0) var sun_elevation := 50.0
@export_range(-180.0, 180.0) var sun_heading := -35.0
@export_enum("Off", "2x", "4x", "8x") var msaa := 0
@export var directional_shadow_distance := 48.0
@export var shadow_bias := 0.16
@export var shadow_normal_bias := 1.40

@onready var environment := $WorldEnvironment as WorldEnvironment
@onready var sun := $Sun as DirectionalLight3D

func _ready() -> void:
	if environment_profile != null:
		environment.environment = environment_profile.duplicate() as Environment
	apply_sun()
	apply_quality()

func apply_sun() -> void:
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.rotation_degrees = Vector3(-sun_elevation, sun_heading, 0)

func apply_quality() -> void:
	get_viewport().msaa_3d = msaa as Viewport.MSAA
	sun.directional_shadow_max_distance = directional_shadow_distance
	sun.shadow_bias = shadow_bias
	sun.shadow_normal_bias = shadow_normal_bias
