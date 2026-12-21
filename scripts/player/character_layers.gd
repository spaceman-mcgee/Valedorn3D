class_name ValCharacterLayers3D
extends Node3D

var model_root: Node3D
var appearance: ValCharacterAppearance3D
var worn := {}

func apply_layers(layers: Array[ValEquipmentVisual3D]) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	worn.clear()
	var hidden := {}
	var hide_hair := false
	var ordered := appearance.base_garments + appearance.racial_attachments + layers
	for layer: ValEquipmentVisual3D in ordered:
		if layer == null or (not layer.allowed_races.is_empty() and appearance.race not in layer.allowed_races):
			continue
		var packed := layer.model_for(appearance.body_type)
		if packed == null:
			continue
		var item := packed.instantiate() as Node3D
		if item == null:
			continue
		if layer.binding == ValEquipmentVisual3D.Binding.SKINNED and not _bind_skin(item):
			item.free()
			continue
		add_child(item)
		var socket := _find_node(appearance.equipment_sockets.get(layer.socket, NodePath()))
		var mount := socket.global_transform if socket != null and layer.binding == ValEquipmentVisual3D.Binding.RIGID \
			else model_root.global_transform
		item.global_transform = mount * layer.local_transform
		if socket != null and layer.binding == ValEquipmentVisual3D.Binding.RIGID:
			var remote := RemoteTransform3D.new()
			remote.transform = layer.local_transform
			socket.add_child(remote)
			remote.remote_path = remote.get_path_to(item)
			item.tree_exiting.connect(remote.queue_free, CONNECT_ONE_SHOT)
		if layer.material_override != null:
			for mesh: MeshInstance3D in _meshes(item):
				mesh.material_override = layer.material_override
		worn[layer.id] = item
		for region in layer.covered_regions:
			hidden[region] = true
		hide_hair = hide_hair or layer.hide_hair
	for region in appearance.body_regions:
		var part := _find_node(appearance.body_regions[region])
		if part != null:
			part.visible = not hidden.has(region)
	var hair := _find_node(appearance.hair_path)
	if hair != null:
		hair.visible = not hide_hair

func _find_node(path: NodePath) -> Node3D:
	return model_root.get_node_or_null(path) as Node3D if not path.is_empty() else null

func _meshes(item: Node3D) -> Array[Node]:
	var meshes := item.find_children("*", "MeshInstance3D", true, false)
	if item is MeshInstance3D:
		meshes.push_front(item)
	return meshes

func _bind_skin(item: Node3D) -> bool:
	var target := _find_node(appearance.skeleton_path) as Skeleton3D
	if target == null or not target.is_inside_tree():
		return false
	var source_rigs: Array[Skeleton3D] = []
	var meshes := _meshes(item)
	for mesh: MeshInstance3D in meshes:
		var source := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		if mesh.skin == null or source == null or source.get_bone_count() != target.get_bone_count():
			return false
		for index in target.get_bone_count():
			if source.get_bone_name(index) != target.get_bone_name(index) \
					or source.get_bone_parent(index) != target.get_bone_parent(index) \
					or not source.get_bone_rest(index).is_equal_approx(target.get_bone_rest(index)):
				return false
		for bind in mesh.skin.get_bind_count():
			var name := mesh.skin.get_bind_name(bind)
			var bone := target.find_bone(name) if name != &"" else mesh.skin.get_bind_bone(bind)
			if bone < 0 or bone >= target.get_bone_count() or not mesh.skin.get_bind_pose(bind).is_finite():
				return false
		if not source_rigs.has(source):
			source_rigs.append(source)
	## Mesh paths are assigned after entering the tree and the imported skeletons are removed.
	item.ready.connect(func():
		for mesh: MeshInstance3D in meshes:
			mesh.skeleton = mesh.get_path_to(target)
		for source in source_rigs:
			source.queue_free(), CONNECT_ONE_SHOT)
	return not meshes.is_empty()
