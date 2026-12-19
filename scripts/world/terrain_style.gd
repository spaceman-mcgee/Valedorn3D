class_name ValTerrainStyle3D
extends Resource

@export_enum("1 meter:1", "2 meters:2", "3 meters:3") var vertex_spacing := 2
@export var flat_shading := true
@export_range(0.0, 0.15) var color_variation := 0.035
@export_range(0.65, 1.0) var roughness := 0.97

@export_group("Palette")
@export var temperate_grass := Color("#515c3a")
@export var forest_ground := Color("#394632")
@export var dirt := Color("#77644e")
@export var gravel := Color("#696452")
@export var bedrock := Color("#585952")
@export var mountain_stone := Color("#696b66")
@export var mud := Color("#504436")
@export var sand := Color("#a18e6d")
@export var snow := Color("#b6beb6")

@export_group("Surface Overrides")
@export var tint := Color.WHITE
@export_range(0.0, 1.0) var wetness := 0.0
@export_range(0.0, 1.0) var snow_cover := 0.0

func ground_color(map: ValGeography3D, point: Vector2, biomes: Array[ValBiome3D]) -> Color:
	var index := map.biome_index(point)
	var biome := biomes[index]
	var base := forest_ground if index == 1 else temperate_grass
	if index == 2:
		base = mountain_stone
	base = base.lerp(biome.ground_color, 0.18)
	var height := map.height_at(point)
	var slope := map.slope_at(point)
	var moisture := map.moisture_at(point)
	base = base.lerp(mud, smoothstep(0.60, 0.9, moisture) * (1.0 - smoothstep(0.10, 0.42, slope)) * 0.48)
	base = base.lerp(sand, (1.0 - smoothstep(-3.0, -0.6, height)) * (1.0 - moisture) * 0.42)
	base = base.lerp(mountain_stone, smoothstep(6.0, 17.0, height))
	base = base.lerp(bedrock, smoothstep(0.22, 0.9, slope) * 0.82)
	var road := 1.0 - smoothstep(1.25, 3.3, map.road_distance(point))
	base = base.lerp(dirt, road)
	base = base.lerp(gravel, map.plaza_weight(point))
	var paint: Dictionary = map.paint_at(point)
	if not paint.is_empty():
		base = base.lerp(paint.color, paint.weight)
	var variation := map.detail.get_noise_2dv(point) * color_variation
	return base.lightened(variation) if variation >= 0.0 else base.darkened(-variation)
