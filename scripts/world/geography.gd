class_name ValGeography3D
extends RefCounted

const CHUNK_SIZE := 24
const WORLD_RADIUS := 4
const VERSION := 1
const SETTLEMENT := Rect2(-21, -22, 42, 46)
const TRAINING := Rect2(-15, 24, 30, 24)
const ROAD := [Vector2(0, 48), Vector2(0, 12), Vector2(-2, -19),
	Vector2(4, -39), Vector2(13, -57), Vector2(10, -96)]

var elevation_amplitude := 1.0
var stamps: Array[ValTerrainStamp3D] = []
var detail := FastNoiseLite.new()
var broad := FastNoiseLite.new()

func _init(seed_value: int) -> void:
	detail.seed = seed_value
	detail.frequency = 0.092
	broad.seed = seed_value + 37
	broad.frequency = 0.025

func road_points() -> Array:
	return ROAD

func road_distance(point: Vector2) -> float:
	var nearest := INF
	var road := road_points()
	for index in range(1, road.size()):
		var projected := Geometry2D.get_closest_point_to_segment(point, road[index - 1], road[index])
		nearest = minf(nearest, point.distance_to(projected))
	return nearest

func protected(point: Vector2) -> bool:
	return SETTLEMENT.has_point(point) or TRAINING.has_point(point) or road_distance(point) < 3.5 or _protected_by_stamp(point)

func biome_index(point: Vector2) -> int:
	if point.x > 32.0 and not protected(point):
		return 2
	return 1 if point.y < -21.0 else 0

func moisture_at(point: Vector2) -> float:
	return broad.get_noise_2dv(point + Vector2(381.0, -237.0)) * 0.5 + 0.5

func plaza_weight(point: Vector2) -> float:
	return 1.0 - smoothstep(3.8, 5.1, point.length())

func paint_at(point: Vector2) -> Dictionary:
	var result := {}
	for stamp in stamps:
		var blend := stamp.weight(point)
		if stamp.paint and blend > 0.0:
			if result.is_empty():
				result = {"color": stamp.color, "weight": blend}
			else:
				var combined: float = blend + result.weight * (1.0 - blend)
				result.color = result.color.lerp(stamp.color, blend / combined)
				result.weight = combined
	return result

func _protected_by_stamp(point: Vector2) -> bool:
	return stamps.any(func(stamp: ValTerrainStamp3D) -> bool:
		return stamp.protect_props and stamp.weight(point) > 0.0)

func height_at(point: Vector2) -> float:
	var height := natural_height(point) * elevation_amplitude
	for stamp in stamps:
		if stamp.flatten:
			height = lerpf(height, stamp.elevation, stamp.weight(point))
	return height

func natural_height(point: Vector2) -> float:
	var west_slope := smoothstep(23.0, 38.0, absf(point.x))
	var north_slope := smoothstep(22.0, 40.0, absf(point.y))
	var wilderness := maxf(west_slope, north_slope)
	if TRAINING.has_point(point):
		wilderness = 0.0
	var road_blend := smoothstep(1.8, 6.0, road_distance(point))
	var height := broad.get_noise_2dv(point) * 3.1 + detail.get_noise_2dv(point) * 0.7
	height += smoothstep(30.0, 70.0, point.x) * 7.0
	return height * wilderness * lerpf(0.43, 1.0, road_blend)

func slope_at(point: Vector2) -> float:
	return Vector2(height_at(point + Vector2.RIGHT) - height_at(point - Vector2.RIGHT),
		height_at(point + Vector2.DOWN) - height_at(point - Vector2.DOWN)).length() * 0.5
