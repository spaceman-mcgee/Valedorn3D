class_name ValArrowData3D
extends Resource

@export var model: PackedScene
@export var presentation_overlay := true
@export var embedded_bow := false
@export var nock_origin_name := &"Arrow_Root"
@export var tip_name := &"ArrowTip"
@export_range(0.0, 50.0) var gravity := 9.81
@export_range(0.05, 60.0) var lifetime := 10.0
@export_range(0.0, 10.0) var impact_lifetime := 1.0
@export_flags_3d_physics var collision_mask := 5
