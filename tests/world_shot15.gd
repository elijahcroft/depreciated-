extends SceneTree
## The waiting light and the bodies, from where the player is, in world.gd, saved to tests/out/world13_%s_*.png.

var world: Node3D
var cam: Camera3D
var tag := "after"


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world15_%s_%s.png" % [tag, name])


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out")
	seed(5)
	var from := "res://scripts/world.gd"
	for a in OS.get_cmdline_user_args():      # an older copy, to compare
		from = a
		tag = "before"
	world = load(from).new()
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
	world.set_sign("7 x 8")
	world.set_pedestals(true, ["54", "56", "58", "63"])
	world.set_pedestals_legible(true, 0.1)
	for at: Array in [["marker", 0.0, -58.0], ["answer", 2.0, -60.4]]:
		at_eye(at[1], at[2], 0.0, 0.1)
		await wait(2.0)
		world.gaze("returning", 9.0)
		await wait(6.0)
		await shot("%s_0_coming" % at[0])
		world.gaze("waiting", 3.5)
		for t: float in [0.35, 0.7, 1.0, 1.3, 1.6, 1.9, 2.4, 3.2]:
			while world._wait_t < t:
				await process_frame
			await shot("%s_%d" % [at[0], int(t * 100)])
		world.gaze("returning", 3.0)
		await wait(0.4)
		await shot("%s_comes_on" % at[0])
		world.gaze("away", 0.0)
	# waking, one body and then two, both shut off on the marker
	for i in 3:
		world.set_pedestals(false)
		world.leave_remains(Vector3(0, 0, -58), PackedStringArray(["ckpt-%d" % (14 + i), "reason: left its place"]), 0.0)
		var p: Vector3 = world._left[-1].pos
		at_eye(0, -58, atan2(-p.x, -58.0 - p.z) - 0.25, 0.0)      # the way the story turns you
		await wait(1.0)
		await shot("wake_%d" % (i + 1))
	at_eye(0, -58, 0.0, 0.0)
	await wait(0.3)
	await shot("wake_3_ahead")
	at_eye(0, -50, 0.0, 0.05)
	await wait(1.0)
	await shot("wake_3_far")
	quit()


## Eye level, looking ahead and a few degrees down, as anybody stands.
func at_eye(x: float, z: float, yaw := 0.0, down := 0.12) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)
