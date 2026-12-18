class_name ValGeography3D
extends RefCounted

const CHUNK_SIZE := 24
const WORLD_RADIUS := 4
const VERSION := 1
const SETTLEMENT := Rect2(-21, -22, 42, 46)
const TRAINING := Rect2(-15, 24, 30, 24)
const ROAD := [Vector2(0, 48), Vector2(0, 12), Vector2(-2, -19),
	Vector2(4, -39), Vector2(13, -57), Vector2(10, -96)]

var detail := FastNoiseLite.new()
var broad := FastNoiseLite.new()

func _init(seed_value: int) -> void:
	detail.seed = seed_value
	detail.frequency = 0.092
	broad.seed = seed_value + 37
	broad.frequency = 0.025

func road_distance(point: Vector2) -> float:
	var nearest := INF
	for index in range(1, ROAD.size()):
		var projected := Geometry2D.get_closest_point_to_segment(point, ROAD[index - 1], ROAD[index])
		nearest = minf(nearest, point.distance_to(projected))
	return nearest

func protected(point: Vector2) -> bool:
	return SETTLEMENT.has_point(point) or TRAINING.has_point(point) or road_distance(point) < 3.5

func biome_index(point: Vector2) -> int:
	if point.x > 32.0 and not protected(point):
		return 2
	return 1 if point.y < -21.0 else 0

func height_at(point: Vector2) -> float:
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
