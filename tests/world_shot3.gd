extends SceneTree
## Part three views of world.gd, saved to tests/out/world3_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world3_%s.png" % name)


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
	world.fill_gaze()
	world.reveal_wake(0.0)
	world.show_floor()

	# forty thoughts, had while wandering about the room
	world.add_thought_light()
	await wait(0.9)
	await shot("01_first_thought")
	for i in 39:
		var a := randf() * TAU
		var from := Vector3(randf_range(-3.2, 3.2), 1.6, randf_range(-3.2, 3.2))
		look(from, from + Vector3(sin(a), 0, cos(a)))
		world.add_thought_light()
	look(Vector3(0, 1.6, 0), Vector3(0, 1.7, -5))
	await wait(2.5)
	await shot("02_thoughts_middle")
	look(Vector3(4.2, 1.6, 4.2), Vector3(-2, 1.4, -3))
	await shot("03_thoughts_corner")
	world.thought_lights_out(3.0)
	await wait(1.1)
	await shot("04_thoughts_going")

	await wait(2.2)
	look(Vector3(0, 1.6, 0), Vector3(0, 1.8, -5))
	world.glimpse_beyond(6.0)
	await wait(0.9)
	await shot("05_beyond_opening")
	await wait(2.0)
	await shot("06_beyond_room")
	look(Vector3(0, 1.6, 0), Vector3(-5, 4.2, -3))
	await shot("07_beyond_room_up")
	await wait(3.5)

	world.add_under_light("I")
	world.add_under_light("want")
	await wait(4.0)
	look(Vector3(0, 1.6, 0), Vector3(0, -4, -0.9))
	await shot("08_sky_down")
	look(Vector3(0, 1.6, 0), Vector3(0, 0, -1.9))
	await shot("09_sky_glance")

	look(Vector3(0, 1.6, -9), Vector3(0, 1.6, -30))
	world.reveal_path(3.0, true)
	world.set_marker(true)
	world.remains_on = true
	await wait(0.5)
	await shot("10_follow_arriving")
	while cam.position.z > -24.0:          # at walking speed
		await process_frame
		cam.position.z -= 3.6 * root.get_process_delta_time()
	await shot("11_follow_ahead")
	look(cam.position, Vector3(0, 1.6, 0))
	await process_frame
	await shot("12_follow_back_at_once")
	await wait(0.6)
	await shot("13_follow_back_forming")
	await wait(1.6)
	await shot("14_follow_back")
	look(Vector3(0, 1.6, -38), Vector3(0, 1.8, -58))
	await wait(1.4)
	await shot("15_follow_hall")
	await wait(2.2)
	look(Vector3(0, 1.6, -55), Vector3(-6, 3.2, -69))
	world.glimpse_beyond(6.0)
	await wait(3.0)
	await shot("16_beyond_hall")
	quit()
