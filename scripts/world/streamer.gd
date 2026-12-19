class_name ValWorld3D
extends Node3D

const SHRINE := preload("res://scenes/structures/woodland_shrine.tscn")
const WIDTH := ValGeography3D.CHUNK_SIZE
@export var seed_value := 42017
@export_range(1, 3) var preload_distance := 1
@export var geography_script: GDScript = preload("res://scripts/world/geography.gd")
@export_range(0.0, 2.0) var elevation_amplitude := 1.0
@export var terrain_style: ValTerrainStyle3D = ValTerrainStyle3D.new()
@export var terrain_stamps: Array[ValTerrainStamp3D] = []
@export var spawn_optional_shrines := true
@export var backend: GDScript = preload("res://scripts/world/mesh_terrain.gd")
@export var biomes: Array[ValBiome3D] = [
	preload("res://resources/world/grassland.tres"), preload("res://resources/world/greenfold.tres"),
	preload("res://resources/world/rocky.tres")]
var chunks := {}
var generation_peak_ms := 0.0
var map: ValGeography3D
var last_center := Vector2i(999, 999)
var terrain: RefCounted
var target: Node3D
var landmarks := {}

func _ready() -> void:
	map = geography_script.new(seed_value)
	map.elevation_amplitude = elevation_amplitude
	map.stamps = terrain_stamps
	terrain = backend.new()
	terrain.configure(terrain_style)
	for marker: ValStructure3D in $Landmarks.get_children():
		if marker.scene != null and marker.eligible(seed_value, false):
			var structure := marker.scene.instantiate() as Node3D
			marker.add_child(structure)
			landmarks[marker.stable_id] = marker

func _physics_process(_delta: float) -> void:
	if is_instance_valid(target):
		update_at(target.global_position)

func update_at(location: Vector3) -> void:
	var center := Vector2i(floori(location.x / WIDTH), floori(location.z / WIDTH))
	if center == last_center:
		return
	last_center = center
	for z in range(-preload_distance, preload_distance + 1):
		for x in range(-preload_distance, preload_distance + 1):
			var cell := center + Vector2i(x, z)
			if cell.x >= -ValGeography3D.WORLD_RADIUS and cell.x < ValGeography3D.WORLD_RADIUS and cell.y >= -ValGeography3D.WORLD_RADIUS and cell.y < ValGeography3D.WORLD_RADIUS and not chunks.has(cell):
				build(cell)
	for cell: Vector2i in chunks.keys():
		var offset := (cell - center).abs()
		if maxi(offset.x, offset.y) > preload_distance + 1:
			var chunk: Node3D = chunks[cell]
			for marker in chunk.get_children():
				if marker is ValStructure3D:
					landmarks.erase(marker.stable_id)
			chunk.queue_free()
			chunks.erase(cell)

func build(cell: Vector2i) -> void:
	var started := Time.get_ticks_usec()
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [cell.x, cell.y]
	var origin := Vector2(cell) * WIDTH
	chunk.position = Vector3(origin.x, 0, origin.y)
	$Chunks.add_child(chunk)
	chunks[cell] = chunk
	terrain.build(chunk, origin, map, biomes)
	if spawn_optional_shrines:
		_place_structure(chunk, origin, cell)
	_place_props(chunk, origin, cell)
	_place_boundary(chunk, origin, cell)
	generation_peak_ms = maxf(generation_peak_ms, (Time.get_ticks_usec() - started) / 1000.0)

func _place_props(chunk: Node3D, origin: Vector2, cell: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, cell.x, cell.y, "vegetation"])
	var biome := biomes[map.biome_index(origin + Vector2.ONE * WIDTH / 2.0)]
	var placed: Array[Vector2] = []
	for index in biome.vegetation_count:
		var local := Vector2(rng.randf_range(1.5, WIDTH - 1.5), rng.randf_range(1.5, WIDTH - 1.5))
		var point := origin + local
		if map.protected(point) or map.slope_at(point) > biome.maximum_prop_slope or _near_landmark(point):
			continue
		if placed.any(func(previous: Vector2) -> bool: return previous.distance_to(local) < biome.minimum_spacing):
			continue
		placed.append(local)
		var base := Vector3(local.x, terrain.surface_height(map, point), local.y)
		if biome.id == &"rocky" or index % 5 == 0:
			var rock := SphereMesh.new()
			rock.radius = 0.65
			rock.height = 0.85
			rock.radial_segments = 5
			rock.rings = 2
			ValPropFactory3D.solid(chunk, rock, base + Vector3.UP * 0.35, Color("#66675d"), Vector3(0.9, 0.8, 0.9))
		else:
			var size_multiplier := rng.randf_range(0.78, 1.42)
			ValPropFactory3D.box(chunk, Vector3(0.32, 1.65, 0.32), base + Vector3.UP * 0.8, Color("#554035"))
			var canopy := CylinderMesh.new()
			canopy.top_radius = 0.12
			canopy.bottom_radius = 1.24 * size_multiplier
			canopy.height = 3.5 * size_multiplier
			canopy.radial_segments = 6
			ValPropFactory3D.solid(chunk, canopy, base + Vector3.UP * (1.1 + canopy.height * 0.5), Color("#2e4531"))

func _place_structure(chunk: Node3D, origin: Vector2, cell: Vector2i) -> void:
	if cell.y >= -1:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, cell.x, cell.y, "structures"])
	var local := Vector2(rng.randf_range(5.0, 19.0), rng.randf_range(5.0, 19.0))
	var point := origin + local
	var marker := ValStructure3D.new()
	marker.stable_id = StringName("shrine_%d_%d" % [cell.x, cell.y])
	marker.title = "Woodland shrine"
	marker.policy = ValStructure3D.Policy.PROBABILISTIC
	if not marker.eligible(rng.seed, false) or map.protected(point) or map.road_distance(point) < 6.0 \
			or map.slope_at(point) > 0.12 or not map.biome_index(point) in marker.allowed_biomes:
		marker.free()
		return
	marker.position = Vector3(local.x, terrain.surface_height(map, point), local.y)
	chunk.add_child(marker)
	marker.add_child(SHRINE.instantiate())
	landmarks[marker.stable_id] = marker

func _place_boundary(chunk: Node3D, origin: Vector2, cell: Vector2i) -> void:
	var limit := ValGeography3D.WORLD_RADIUS
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var boundary := -limit if side.x < 0 or side.y < 0 else limit - 1
		if (cell.x if side.x != 0 else cell.y) != boundary:
			continue
		for index in range(2, WIDTH, 4):
			var point := Vector2(0.9 if side.x < 0 else WIDTH - 0.9, index) if side.x != 0 				else Vector2(index, 0.9 if side.y < 0 else WIDTH - 0.9)
			var size := Vector3(1.9, 2.8, 4.0) if side.x != 0 else Vector3(4.0, 2.8, 1.9)
			var color := Color("#494c46").lightened((index % 3) * 0.035)
			ValPropFactory3D.box(chunk, size, Vector3(point.x, terrain.surface_height(map, origin + point) + 0.8, point.y), color)


func _near_landmark(point: Vector2) -> bool:
	for marker: ValStructure3D in landmarks.values():
		var position_2d := Vector2(marker.global_position.x, marker.global_position.z)
		if position_2d.distance_to(point) < marker.footprint_radius + 0.75:
			return true
	return false

func rebuild_surface() -> void:
	for chunk: Node3D in chunks.values():
		for marker in chunk.get_children():
			if marker is ValStructure3D:
				landmarks.erase(marker.stable_id)
		$Chunks.remove_child(chunk)
		chunk.queue_free()
	chunks.clear()
	last_center = Vector2i(999, 999)
	map.elevation_amplitude = elevation_amplitude
	terrain.configure(terrain_style)
	update_at(target.global_position)
