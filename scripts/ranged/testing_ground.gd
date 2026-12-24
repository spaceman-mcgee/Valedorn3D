extends Node3D

const DUMMY := preload("res://scenes/combat/target.tscn")
const TARGETS := [Vector3(-1.7, 0.1, -5), Vector3(0, 0.1, -9), Vector3(2.1, 0.1, -13)]
@onready var bow: ValModularBow3D = $Bow
@onready var camera: Camera3D = $Camera3D
@onready var projectiles: Node3D = $Projectiles
var targets: Array[ValTarget3D] = []
var hud: Label
var strength: ProgressBar
var reticle: MeshInstance3D
var debug_mesh: MeshInstance3D
var markers: Array[MeshInstance3D] = []
var aim := Vector3(0, 1.32, -8)
var last_sweep := PackedVector3Array()
var last_impact := Vector3.INF
var result := "No shot recorded"
var debug_enabled := false
var debug_material := StandardMaterial3D.new()

func _ready() -> void:
	camera.look_at(Vector3(0, 0.95, -5.0))
	ValPropFactory3D.box(self, Vector3(18, 0.4, 24), Vector3(0, -0.2, -7), Color("#495940"))
	ValPropFactory3D.box(self, Vector3(1.15, 2.0, 0.5), Vector3(-3, 1, -7), Color("#82776a"))
	ValPropFactory3D.box(self, Vector3(0.45, 1.05, 0.45), Vector3(0, 0.525, 0), Color("#58463a"), false)
	for z in [-4, -8, -12]:
		ValPropFactory3D.box(self, Vector3(4.0, 0.014, 0.04), Vector3(0, 0.01, z), Color("#a08957"), false)
	_reset()
	reticle = _marker(0.10, Color("#d8be74"))
	debug_mesh = MeshInstance3D.new()
	add_child(debug_mesh)
	debug_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	debug_material.albedo_color = Color("#6de5ea")
	for color in [Color.SKY_BLUE, Color.TOMATO, Color.GOLD, Color.LAWN_GREEN, Color.WHITE]:
		markers.append(_marker(0.028, color))
	bow.arrow_fired.connect(_track_shot)
	var ui := CanvasLayer.new()
	add_child(ui)
	var panel := PanelContainer.new()
	ui.add_child(panel)
	panel.theme = ValUIStyle.THEME
	panel.position = Vector2(24, 24)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	rows.add_child(ValUIStyle.label("Bow Testing Ground", &"Heading"))
	rows.add_child(ValUIStyle.label("Aim mouse   ·   Hold LMB to draw   ·   Release to fire
Esc cancel   ·   R reset   ·   F3 debug", &"Muted"))
	hud = ValUIStyle.label("")
	rows.add_child(hud)
	strength = ProgressBar.new()
	strength.show_percentage = false
	strength.max_value = 1
	strength.custom_minimum_size.y = 12
	rows.add_child(strength)

func _physics_process(delta: float) -> void:
	if not bow.valid:
		return
	var mouse := get_viewport().get_mouse_position()
	var start := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	var query := PhysicsRayQueryParameters3D.create(start, start + direction * 100, 5)
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var fallback: Variant = Plane(Vector3.UP, 1.32).intersects_ray(start, direction)
	if not hit.is_empty():
		aim = hit.position
		# Aim slightly into the visible collider so a hit on a near-facing edge is stable.
		aim += direction * 0.025
		var target := hit.collider as ValTarget3D
		if target != null:
			# From an oblique camera, the visible edge can be outside the bow's line of fire.
			aim.x = target.global_position.x
			aim.z = target.global_position.z
	elif fallback is Vector3:
		aim = fallback
	bow.set_aim_target(aim)
	bow.update_draw(delta)
	reticle.global_position = aim
	strength.value = bow.draw_amount
	var hp := PackedStringArray()
	for target in targets:
		hp.append("%.0f" % target.health)
	hud.text = "%s  ·  %.0f%%  ·  %.2f / %.2f s\n%.1f m/s  ·  %.1f HP  ·  %d projectiles\nTargets  %s\n%s" % [
		ValModularBow3D.State.keys()[bow.state], bow.draw_amount * 100, bow.draw_amount * bow.data.full_draw_seconds,
		bow.data.full_draw_seconds, bow.data.speed_at(bow.draw_amount), bow.data.damage_at(bow.draw_amount),
		projectiles.get_child_count(), " / ".join(hp), result]
	_debug_draw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			bow.begin_draw()
		else:
			bow.release()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: bow.cancel_draw()
			KEY_R: _reset()
			KEY_F3:
				debug_enabled = not debug_enabled
				for shot: ValSweptArrow3D in projectiles.get_children():
					_watch_sweep(shot)

func _reset() -> void:
	bow.cancel_draw()
	for shot in projectiles.get_children():
		shot.set_physics_process(false)
		projectiles.remove_child(shot)
		shot.queue_free()
	for target in targets:
		remove_child(target)
		target.queue_free()
	targets.clear()
	for index in TARGETS.size():
		var target := DUMMY.instantiate() as ValTarget3D
		target.name = "Dummy%d" % (index + 1)
		target.position = TARGETS[index]
		target.max_health = 35.0
		add_child(target)
		target.get_node("HealthLabel").text = "35 / 35"
		targets.append(target)
	last_sweep.clear()
	last_impact = Vector3.INF
	result = "No shot recorded"

func _marker(radius: float, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	var instance := ValPropFactory3D.solid(self, mesh, Vector3.ZERO, color)
	instance.hide()
	return instance

func _track_shot(shot: ValSweptArrow3D) -> void:
	shot.impacted.connect(_on_impact)
	_watch_sweep(shot)

func _watch_sweep(shot: ValSweptArrow3D) -> void:
	if debug_enabled and not shot.swept.is_connected(_on_sweep):
		shot.swept.connect(_on_sweep)
	elif not debug_enabled and shot.swept.is_connected(_on_sweep):
		shot.swept.disconnect(_on_sweep)

func _on_sweep(from: Vector3, to: Vector3) -> void:
	last_sweep = PackedVector3Array([from, to])

func _on_impact(point: Vector3, collider: Node, damaged: bool) -> void:
	last_impact = point
	result = "Hit %s" % collider.name if damaged else "Stopped by %s" % collider.name

func _debug_draw() -> void:
	reticle.show()
	debug_mesh.visible = debug_enabled
	for marker in markers:
		marker.hide()
	if not debug_enabled:
		return
	var positions := [bow.rest.global_position, bow.drawn.global_position, bow.nock.global_position,
		bow.arrow.tip.global_position if is_instance_valid(bow.arrow) else Vector3.INF, last_impact]
	for i in positions.size():
		if positions[i].is_finite():
			markers[i].global_position = positions[i]
			markers[i].show()
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES, debug_material)
	lines.surface_add_vertex(bow.global_position)
	lines.surface_add_vertex(bow.global_position - bow.global_basis.z * 3.0)
	for point in last_sweep:
		lines.surface_add_vertex(point)
	lines.surface_end()
	debug_mesh.mesh = lines
