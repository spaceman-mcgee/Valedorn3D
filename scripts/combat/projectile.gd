class_name ValProjectile3D
extends Node3D

var direction := Vector3.FORWARD
var speed := 19.0
var damage := 10.0
var radius := 0.0
var remaining := 1.8

func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.14 if radius > 0.0 else 0.085
	sphere.height = sphere.radius * 2.0
	sphere.radial_segments = 6
	sphere.rings = 3
	ValPropFactory3D.solid(self, sphere, Vector3.ZERO, Color("#faa058") if radius > 0.0 else Color("#8ee9fa"))

func _physics_process(delta: float) -> void:
	var destination := global_position + direction * speed * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, destination, 5)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var body: Node3D = hit.collider
		global_position = hit.position
		if radius > 0.0:
			ValTargeting3D.strike(self, global_position - Vector3.UP * 0.45, radius, damage)
			ValCombatVisuals3D.pulse(get_tree().current_scene, global_position - Vector3.UP * 0.5, radius, Color("#e59248"))
		elif body.has_method("receive_hit"):
			body.receive_hit(damage, direction * 1.8)
		queue_free()
		return
	global_position = destination
	remaining -= delta
	if remaining <= 0.0:
		queue_free()
