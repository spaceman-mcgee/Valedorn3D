class_name ValMeshTerrain3D
extends RefCounted

const SURFACE_SHADER := preload("res://shaders/terrain.gdshader")
const FORWARD_TRIANGLES := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE,
	Vector2i.ZERO, Vector2i.ONE, Vector2i.DOWN]
const REVERSE_TRIANGLES := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN,
	Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
var style: ValTerrainStyle3D
var ground_material := ShaderMaterial.new()

func configure(settings: ValTerrainStyle3D) -> void:
	style = settings
	ground_material.shader = SURFACE_SHADER
	ground_material.set_shader_parameter("matte_roughness", style.roughness)
	ground_material.set_shader_parameter("terrain_tint", style.tint)
	ground_material.set_shader_parameter("wetness", style.wetness)
	ground_material.set_shader_parameter("snow_cover", style.snow_cover)
	ground_material.set_shader_parameter("snow_color", style.snow)

func _step() -> int:
	return clampi(style.vertex_spacing, 1, 3)

func _forward_diagonal(cell: Vector2) -> bool:
	return posmod(roundi(cell.x / _step()) + roundi(cell.y / _step()), 2) == 0

## Samples the same planes used by render geometry and collision.
func surface_height(map: ValGeography3D, point: Vector2) -> float:
	var step := float(_step())
	var corner := (point / step).floor() * step
	var uv := (point - corner) / step
	var a := map.height_at(corner)
	var b := map.height_at(corner + Vector2(step, 0))
	var c := map.height_at(corner + Vector2(0, step))
	var d := map.height_at(corner + Vector2.ONE * step)
	if _forward_diagonal(corner):
		if uv.x >= uv.y:
			return a * (1.0 - uv.x) + b * (uv.x - uv.y) + d * uv.y
		return a * (1.0 - uv.y) + c * (uv.y - uv.x) + d * uv.x
	if uv.x + uv.y <= 1.0:
		return a * (1.0 - uv.x - uv.y) + b * uv.x + c * uv.y
	return b * (1.0 - uv.y) + c * (1.0 - uv.x) + d * (uv.x + uv.y - 1.0)

func build(chunk: Node3D, origin: Vector2, map: ValGeography3D, biomes: Array[ValBiome3D]) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var step := _step()
	@warning_ignore("integer_division")
	var edge := ValGeography3D.CHUNK_SIZE / step
	var heights := PackedFloat32Array()
	var colors := PackedColorArray()
	var norms := PackedVector3Array()
	for z in edge + 1:
		for x in edge + 1:
			var point := origin + Vector2(x, z) * step
			heights.append(map.height_at(point))
			colors.append(style.ground_color(map, point, biomes))
			if not style.flat_shading:
				var dx := (map.height_at(point + Vector2.RIGHT * step) - map.height_at(point - Vector2.RIGHT * step))
				var dz := (map.height_at(point + Vector2.DOWN * step) - map.height_at(point - Vector2.DOWN * step))
				norms.append(Vector3(-dx, 2.0 * step, -dz).normalized())
	for z in edge:
		for x in edge:
			var offsets := FORWARD_TRIANGLES if _forward_diagonal(origin + Vector2(x, z) * step) else REVERSE_TRIANGLES
			for offset: Vector2i in offsets:
				var point := Vector2i(x, z) + offset
				var index := point.y * (edge + 1) + point.x
				surface.set_color(colors[index])
				if not style.flat_shading:
					surface.set_normal(norms[index])
				surface.add_vertex(Vector3(point.x * step, heights[index], point.y * step))
	if style.flat_shading:
		surface.generate_normals()
	var visual := MeshInstance3D.new()
	visual.mesh = surface.commit()
	visual.material_override = ground_material
	chunk.add_child(visual)
	visual.create_trimesh_collision()
