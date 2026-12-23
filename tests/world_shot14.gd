extends SceneTree
## The scare changes in world.gd, saved to tests/out/world13_%s_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world14_%s.png" % name)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out")
	seed(5)
	world = preload("res://scripts/world.gd").new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	root.add_child(cam)
	world.camera = cam
	look(Vector3(0, 1.6, 0), Vector3(0, 1.6, -5))
	await process_frame
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_door(true)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_neighbour(true)
	world.set_lab_names(true)
	world.set_trade(true)
	world.set_pedestals(true, ["yes", "no", "1", "2"])
	world.set_pedestals_legible(true, 0.1)
	at_eye(0, -58, 0.75)
	await wait(2.0)
	world.gaze("returning", 9.0)
	await wait(6.0)
	await shot("01_coming")
	world.gaze("waiting", 3.5)
	for v: Array in [["02_waits", 0.6], ["03_looks_past", 1.3], ["04_crosses", 1.95], ["05_past", 2.4], ["06_on_you", 3.3]]:
		while world._wait_t < v[1]:
			await process_frame
		await shot(v[0])
	world.gaze("returning", world.gaze_rest())
	await wait(0.8)
	await shot("07_comes_on")
	world.gaze("away", 0.0)
	world.set_pedestals(false)
	world.set_night(true)
	at_eye(0, -58, 1.15)
	await wait(1.8)
	world.sweep(9.0)
	await wait(7.75)
	world.sweep_hold(true)
	await wait(0.6)
	while world.step_wave(world._clock * 2.0) < 0.5:
		await process_frame
	await shot("08_sweep_next_door")
	world.sweep_hold(false)
	await wait(2.0)
	world.set_night(false)
	for w: String in ["they change what they can read", "I want"]:
		world.add_under_light(w)
	at_eye(0, -58, 0.3)
	await wait(2.0)
	world.gaze("on")
	await wait(0.5)
	world.surface_oldest(1.0)
	for v: Array in [["09_read_a", 0.4], ["10_read_b", 0.7]]:
		while world._surfacing.size() and world._surfacing[0].t < v[1]:
			await process_frame
		await shot(v[0])
	await wait(1.0)
	world.shut_down_self(3.0)
	for v: Array in [["11_out_a", 0.25], ["12_out_b", 1.2], ["13_out_c", 1.8], ["14_out_d", 2.4]]:
		while world._shut_t < v[1]:
			await process_frame
		await shot(v[0])
	await wait(1.5)
	world.gaze("away", 0.0)
	world.leave_remains(Vector3(0, 0, -58), PackedStringArray(["ckpt-14", "reason: left its place"]), 2.6)
	world.shut_down_self(0.0)
	at_eye(0, -58)
	await wait(1.5)
	await shot("15_one_body")
	at_eye(0, -58, -0.55, -0.12)
	await wait(2.5)
	await shot("16_its_label")
	world.leave_remains(Vector3(-3.2, 0, -60.0), PackedStringArray(["ckpt-15", "reason: no answer"]), 0.5)
	at_eye(-1.6, -55.6, 0.35, -0.04)
	await wait(2.5)
	at_eye(-1.6, -55.6, -0.55, -0.04)
	await wait(2.5)
	at_eye(-1.0, -54.6, -0.02, -0.04)
	await wait(1.0)
	await shot("17_two_bodies")
	quit()


## Eye level, looking ahead and a few degrees down, as anybody stands.
func at_eye(x: float, z: float, yaw := 0.0, down := 0.12) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)
