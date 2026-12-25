extends Node3D

@export var animation_source: PackedScene = preload("res://playeranimations.glb")
@export var animation_names: Array[StringName] = [&"idle_empty", &"idle_warrior", &"idle_ranger", &"walking_empty"]

func _enter_tree() -> void:
	var body := $ModelBasis/Imported as Node3D
	var skeleton := body.get_node("Armature/Skeleton3D") as Skeleton3D
	for attachment: BoneAttachment3D in [$ModelBasis/LeftHand, $ModelBasis/RightHand]:
		var grip := attachment.get_child(0) as Marker3D
		var imported := body.get_node_or_null(String(grip.name).replace(".", "_")) as Node3D
		var bone := skeleton.find_bone(attachment.bone_name)
		if imported == null or bone < 0:
			push_error("Missing authored grip or bone for %s." % grip.name)
			continue
		var model_scale: Vector3 = $ModelBasis.scale.abs()
		var socket := body.transform * imported.transform
		var bone_rest := body.transform * (skeleton.get_parent() as Node3D).transform * skeleton.transform * skeleton.get_bone_global_rest(bone)
		# The socket position follows the scaled body. Equipment remains at authored meter scale.
		socket.basis = socket.basis.scaled_local(Vector3.ONE / model_scale)
		grip.transform = bone_rest.affine_inverse() * socket

	# Copy the authored skeletal clips onto the current render rig. The source body stays off-tree.
	var source := animation_source.instantiate()
	var original := source.get_node("AnimationPlayer") as AnimationPlayer
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	body.add_child(player)
	var library := AnimationLibrary.new()
	for clip in animation_names:
		if original.has_animation(clip):
			library.add_animation(clip, original.get_animation(clip))
		else:
			push_warning("Authored character clip missing: %s" % clip)
	player.add_animation_library(&"", library)
	source.free()
