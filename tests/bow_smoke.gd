extends SceneTree

const SCENE := preload("res://scenes/ranged/bow_testing_ground.tscn")

class HurtboxTarget extends Node3D:
	var received: Array[float] = []
	func receive_hit(amount: float, _force: Vector3) -> bool:
		received.append(amount)
		return true

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, description: String) -> void:
	if not value:
		failures += 1
		push_error(description)

func run() -> void:
	var lab := SCENE.instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	var bow: ValModularBow3D = lab.bow
	check(bow.valid, "Bow references and blend shape must resolve")
	if not bow.valid:
		quit(1)
		return
	check(bow.visual.find_child("Arrow_Root", true, false) == null, "Bow retained the embedded arrow")
	bow.set_aim_target(Vector3(0, 1.32, -10))
	var grip := bow.global_position
	check(not is_instance_valid(bow.arrow), "Resting bow has an arrow")
	check(bow.begin_draw() and not bow.begin_draw(), "Begin must create exactly one arrow")
	if not is_instance_valid(bow.arrow):
		quit(1)
		return
	check(bow.arrow.get_parent() == bow.nock and not bow.arrow.is_physics_processing(), "Nocked arrow simulated flight")
	check(is_equal_approx(bow.arrow.to_local(bow.arrow.tip.global_position).z, -0.752639), "Arrow lost its authored nock-to-tip length")
	bow.update_draw(0.5)
	check(is_equal_approx(bow.draw_amount, 0.5), "Half draw amount")
	check(bow.nock.global_position.is_equal_approx(bow.rest.global_position.lerp(bow.drawn.global_position, 0.5)), "Nock midpoint")
	check(is_equal_approx(bow.string_mesh.get_blend_shape_value(bow.string_shape), 0.5), "Bow_Draw midpoint")
	var direction := -bow.arrow.global_basis.z.normalized()
	check(direction.dot(bow.nock.global_position.direction_to(bow.arrow_rest.global_position)) > 0.9999, "Nocked shaft missed ArrowRest")
	check((bow.arrow.tip.global_position - bow.nock.global_position).normalized().dot(direction) > 0.9999, "ArrowTip received a second rotation")
	for heading in 8:
		var aim := bow.global_position + Vector3.FORWARD.rotated(Vector3.UP, heading * TAU / 8.0) * 10.0
		bow.set_aim_target(aim)
		check((-bow.arrow.global_basis.z).dot(bow.nock.global_position.direction_to(aim)) > 0.999,
			"Aimed shaft missed heading %d" % heading)
	bow.set_aim_target(Vector3(2, 2, -10))
	check(bow.global_position.is_equal_approx(grip), "Aim moved grip")
	var before := bow.arrow.global_transform
	var shot := bow.release()
	check(shot != null and shot.get_parent() == lab.projectiles, "Arrow did not detach into world container")
	check(shot.global_transform.is_equal_approx(before) and shot.velocity.is_equal_approx(-before.basis.z.normalized() * 26.0),
		"Release changed pose or used wrong forward")
	check(is_instance_valid(shot.trail) and shot.visual.find_child("BowBody", true, false) == null, "Flight presentation missing")
	check(is_equal_approx(shot.damage, 8.0) and bow.release() == null, "Charge or duplicate release")
	bow.update_draw(0.08)
	bow.update_draw(0.1)
	check(bow.state == ValModularBow3D.State.REST and bow.draw_amount == 0.0, "Bow failed to recover")
	await physics_frame
	await physics_frame
	check(shot.velocity.y < (-before.basis.z.normalized() * 26.0).y, "No gravity")
	shot.queue_free()
	check(bow.begin_draw(), "Bow could not draw again")
	bow.update_draw(4)
	check(bow.draw_amount == 1.0 and bow.state == ValModularBow3D.State.FULL, "Charge did not cap")
	bow.cancel_draw()
	check(bow.arrow == null and bow.release() == null, "Cancel left a pending projectile")
	bow.set_aim_target(Vector3(0.2, 1.32, -10))
	check(bow.begin_draw(), "Second launch failed to nock")
	bow.update_draw(1.0)
	var flight := bow.release()
	var target := HurtboxTarget.new()
	root.add_child(target)
	# A 1 cm thick hurtbox is much thinner than a 40 m/s step.
	target.global_position = flight.tip.global_position + flight.velocity.normalized() * 1.3
	var area := Area3D.new()
	area.collision_layer = 4
	target.add_child(area)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.0, 0.01)
	shape.shape = box
	area.add_child(shape)
	await create_timer(0.2).timeout
	check(target.received == [12.0], "Swept tip missed thin hurtbox or applied damage twice")
	check(flight.spent and not flight.flying, "Arrow failed to stop at impact")
	check(not is_instance_valid(flight.trail), "Impact retained a projectile trail")
	check(absf(flight.tip.global_position.z - target.global_position.z) < 0.02, "Arrow tip did not stop at contact")
	bow.cancel_draw()
	target.queue_free()
	bow.set_aim_target(Vector3(-3, 1.32, -7))
	bow.begin_draw()
	bow.update_draw(1.0)
	var blocked := bow.release()
	await create_timer(0.4).timeout
	check(blocked.spent and blocked.tip.global_position.z > -7.4, "Obstacle failed to stop shot")
	bow.cancel_draw()
	var dummy: ValTarget3D = lab.targets[0]
	bow.set_aim_target(dummy.global_position + Vector3.UP * 0.95)
	bow.begin_draw()
	bow.update_draw(1.0)
	bow.release()
	await create_timer(0.25).timeout
	check(is_equal_approx(dummy.health, 23.0), "Training dummy Body3D did not receive a full-charge hit")
	if failures == 0:
		print("PASS modular bow. Asset axes, draw, nock, charge, cancel, release pose, gravity, swept Area3D hit, obstacle, one-time damage.")
	quit(int(failures > 0))
