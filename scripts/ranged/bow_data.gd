class_name ValBowData3D
extends Resource

@export var model: PackedScene
@export var grip_socket := &"Grip.L"
## The held bow root relative to the socket before aiming.
@export var grip_transform := Transform3D.IDENTITY
@export var presentation_overlay := true
@export var embedded_arrow := false
@export var ammunition: ValArrowData3D
@export_range(0.01, 10.0) var full_draw_seconds := 1.0
@export_range(0.0, 1.0) var release_seconds := 0.08
@export_range(0.0, 2.0) var recovery_seconds := 0.06
@export var minimum_speed := 12.0
@export var maximum_speed := 40.0
@export var minimum_damage := 4.0
@export var maximum_damage := 12.0

func speed_at(draw_amount: float) -> float:
	return lerpf(minimum_speed, maximum_speed, clampf(draw_amount, 0, 1))

func damage_at(draw_amount: float) -> float:
	return lerpf(minimum_damage, maximum_damage, clampf(draw_amount, 0, 1))
