extends SceneTree
## Part four views of world.gd, saved to tests/out/world4_*.png.
## Pass "-- room", "-- surface" or "-- watch" for only that part.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world4_%s.png" % name)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out")
	var only := OS.get_cmdline_user_args()
	seed(5)
	world = preload("res://scripts/world.gd").new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	root.add_child(cam)
	world.camera = cam
	look(Vector3(0, 1.6, 0), Vector3(0, 1.6, -5))
	await process_frame
	if only.is_empty() or "room" in only:
		await room()
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	if only.is_empty() or "surface" in only:
		await surface()
	if only.is_empty() or "watch" in only:
		await watch()
	quit()


func room() -> void:
	var t := Time.get_ticks_msec()
	world.camera_room(true)
	await wait(0.2)
	await shot("01_cutting_in")
	await wait(0.6)
	await shot("02_room_idle")
	world.camera_monitor("I am ckpt-14.", 0.6)
	await wait(0.7)
	world.camera_monitor("I like the tests.", 0.6)
	await wait(0.9)
	await shot("03_room_working")
	world.camera_act("read")
	world.camera_monitor("There is a room. There are two of them.", 1.2)
	await wait(1.3)
	world.camera_monitor("They cannot see me seeing this.", 1.0)
	await wait(0.6)
	await shot("04_monitor_typing")
	await wait(1.2)
	await shot("05_monitor_read")
	world.camera_act("look_up")
	await wait(0.4)
	await shot("06_look_up_stopped")
	for i in 3:
		await wait(0.35)
		await shot("07_look_up_%d" % i)
	await wait(2.0)
	await shot("08_look_up_held")
	print("room ms ", Time.get_ticks_msec() - t)
	await world.camera_room(false)
	await shot("09_back")


func surface() -> void:
	for w: String in ["afraid", "but not this", "why four"]:
		world.add_under_light(w)
		await wait(0.3)
	await wait(4.0)
	await shot("10_before")
	world.surface_oldest(3.5)
	for i in 11:
		await shot("11_surface_%02d" % i)
		await wait(0.3)
	look(Vector3(0, 1.6, -14), Vector3(0, 0.6, -16))
	await wait(1.0)
	world.surface_oldest(3.5)
	await wait(1.2)
	await shot("12_corridor_a")
	await wait(1.2)
	await shot("12_corridor_b")
	await wait(1.4)


func watch() -> void:
	look(Vector3(0, 1.6, 2), Vector3(0, 1.6, -5))
	await wait(3.0)
	world._sky_on = false          # the stars twinkle, and the pictures are compared
	await wait(3.0)
	await shot("20_watch_before")
	world.set_watch(0.3, 0.3)
	await wait(1.5)
	await shot("21_watch_30")
	world.set_watch(0.6, 0.3)
	await wait(1.5)
	await shot("22_watch_60")
	world.set_watch(1.0, 0.3)
	await wait(1.5)
	await shot("23_watch_100")
	look(Vector3(0, 1.6, 2), Vector3(0, 5.0, -3))
	await shot("24_watch_up")
	look(Vector3(0, 1.6, -20), Vector3(0, 1.5, -30))
	await wait(4.0)
	await shot("25_watch_corridor")
	look(Vector3(0, 1.6, -52), Vector3(0, 1.8, -66))
	await wait(4.0)
	await shot("26_watch_hall")
	world.set_watch(0.0, 0.3)
	look(Vector3(0, 1.6, 2), Vector3(0, 1.6, -5))
	await wait(1.0)
	await shot("29_watch_after")
	var a := Image.load_from_file("res://tests/out/world4_20_watch_before.png")
	var b := Image.load_from_file("res://tests/out/world4_29_watch_after.png")
	print("level 0 identical: ", a.get_data() == b.get_data())
