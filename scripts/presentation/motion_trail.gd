class_name ValMotionTrail3D
extends MultiMeshInstance3D

const POINTS := 20
const RIBBON := preload("res://resources/presentation/trail_quad.tres")
var style: ValTrailStyle3D
var points := PackedVector3Array()
var times := PackedFloat32Array()
var head := -1
var count := 0
var time := 0.0
var intensity := 1.0

func activate(profile: ValTrailStyle3D, strength := 1.0) -> void:
	style = profile
	intensity = strength
	points.resize(POINTS)
	times.resize(POINTS)
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = RIBBON
	multimesh.instance_count = POINTS - 1
	multimesh.visible_instance_count = 0
	set_process(false)

## Feed this the visible point after committing movement. Suitable for projectile or weapon-tip paths.
func sample(point: Vector3, delta: float) -> void:
	if style == null:
		return
	time += delta
	head = (head + 1) % POINTS
	count = mini(count + 1, POINTS)
	points[head] = point
	times[head] = time
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var camera_normal := camera.global_basis.z.normalized()
	var visible_segments := 0
	var lifespan := maxf(0.001, style.duration)
	for step in range(count - 1):
		var newer := posmod(head - step, POINTS)
		var older := posmod(newer - 1, POINTS)
		var fade := 1.0 - (time - times[older]) / lifespan
		if fade <= 0.0:
			break
		var axis := points[newer] - points[older]
		var side := camera_normal.cross(axis).normalized()
		if axis.length_squared() < 0.000001 or side.is_zero_approx():
			continue
		var length_axis := axis.normalized()
		var normal := length_axis.cross(side).normalized()
		var basis := Basis(length_axis * axis.length(), side * style.width * lerpf(0.45, 1.0, fade), normal)
		multimesh.set_instance_transform(visible_segments, Transform3D(basis, points[older] + axis * 0.5))
		var color := style.color
		color.a *= clampf(style.opacity * fade * intensity, 0, 1)
		multimesh.set_instance_color(visible_segments, color)
		visible_segments += 1
	multimesh.visible_instance_count = visible_segments
