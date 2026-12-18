class_name ValMeshTerrain3D
extends RefCounted

var ground_material := StandardMaterial3D.new()

func _init() -> void:
	ground_material.vertex_color_use_as_albedo = true
	ground_material.roughness = 1.0

func build(chunk: Node3D, origin: Vector2, map: ValGeography3D, biomes: Array[ValBiome3D]) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var edge := ValGeography3D.CHUNK_SIZE
	var heights := PackedFloat32Array()
	var colors := PackedColorArray()
	for z in edge + 1:
		for x in edge + 1:
			var point := origin + Vector2(x, z)
			heights.append(map.height_at(point))
			var color := biomes[map.biome_index(point)].ground_color
			var gravel := Color("#6c6350") if point.distance_to(Vector2(0, 0)) < 5.0 else Color("#72604a")
			var road_mix := 1.0 - smoothstep(1.25, 2.8, map.road_distance(point))
			if point.length() < 5.0:
				road_mix = maxf(road_mix, 1.0 - smoothstep(3.8, 5.1, point.length()))
			colors.append(color.lerp(gravel, road_mix).lightened(map.detail.get_noise_2dv(point) * 0.10))
	for z in edge:
		for x in edge:
			for offset: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE,
					Vector2i.ZERO, Vector2i.ONE, Vector2i.DOWN]:
				var point := Vector2i(x, z) + offset
				var index := point.y * (edge + 1) + point.x
				surface.set_color(colors[index])
				surface.add_vertex(Vector3(point.x, heights[index], point.y))
	surface.generate_normals()
	var mesh := surface.commit()
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = ground_material
	chunk.add_child(visual)
	visual.create_trimesh_collision()
