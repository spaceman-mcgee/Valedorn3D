class_name ValImpactStyle3D
extends Resource

@export var terrain_effect: PackedScene
@export var target_effect: PackedScene
@export var sound: AudioStream
@export_range(0.1, 5.0) var cleanup_seconds := 0.55

func spawn(parent: Node3D, point: Vector3, normal: Vector3, damaged: bool) -> void:
	var effect := target_effect if damaged else terrain_effect
	if effect == null and sound == null:
		return
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.global_position = point
	if not normal.is_zero_approx():
		holder.look_at(point - normal, Vector3.RIGHT if absf(normal.y) > 0.98 else Vector3.UP)
	if effect != null:
		holder.add_child(effect.instantiate())
	if sound != null:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = sound
		holder.add_child(audio)
		audio.play()
	holder.get_tree().create_timer(cleanup_seconds, false).timeout.connect(holder.queue_free)
