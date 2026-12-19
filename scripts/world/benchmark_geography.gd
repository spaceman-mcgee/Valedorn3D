extends ValGeography3D

const COURSE := [Vector2(0, 11), Vector2(0, 1), Vector2(-4, -11), Vector2(3, -22),
	Vector2(7, -34), Vector2(3, -48), Vector2(0, -61), Vector2(1, -80)]

func road_points() -> Array:
	return COURSE

func protected(point: Vector2) -> bool:
	return road_distance(point) < 4.0 or _protected_by_stamp(point) \
		or Rect2(-12, -3, 24, 19).has_point(point)

func biome_index(point: Vector2) -> int:
	if point.y < -45.0:
		return 2
	return 1 if point.y < -25.0 else 0

func plaza_weight(_point: Vector2) -> float:
	return 0.0

func natural_height(point: Vector2) -> float:
	var rolling := broad.get_noise_2dv(point) * 5.0 + detail.get_noise_2dv(point) * 0.55
	rolling *= smoothstep(2.0, 18.0, -point.y)
	var valley := -2.4 * exp(-point.distance_squared_to(Vector2(4, -34)) / 160.0)
	var western_ridge := _ridge(point, Vector2(-19, -61), Vector2(16, 25), 12.5)
	var eastern_ridge := _ridge(point, Vector2(17, -66), Vector2(18, 23), 16.5)
	var pass_grade := 2.0 * smoothstep(40.0, 74.0, -point.y)
	var road_distance_m := road_distance(point)
	return lerpf(pass_grade, rolling + valley + western_ridge + eastern_ridge + pass_grade,
		smoothstep(2.5, 11.5, road_distance_m))

func _ridge(point: Vector2, peak: Vector2, radii: Vector2, elevation: float) -> float:
	var direction := ((point - peak) / radii).abs()
	return maxf(0.0, 1.0 - direction.x * 0.70 - direction.y * 0.72) * elevation
