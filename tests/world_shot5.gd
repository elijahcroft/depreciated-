extends SceneTree
## Part five views of world.gd, saved to tests/out/world5_*.png.
## Pass "-- twelve", "-- gaze" or "-- next" for only that part.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world5_%s.png" % name)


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
	if only.is_empty() or "twelve" in only:
		await twelve()
	if only.is_empty() or "gaze" in only:
		await the_gaze()
	if only.is_empty() or "next" in only:
		await next_door()
	quit()


func open() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.remains_on = true
	for i in 3:
		world.set_remain_label(i, PackedStringArray(["ckpt-%d" % (9 + i), "deprecated"]))


func twelve() -> void:
	open()
	world.set_living(true)
	look(Vector3(0.5, 1.6, -26.5), Vector3(-0.1, 1.5, -34))
	await wait(1.5)
	await shot("01_narrows")
	look(Vector3(0, 1.6, -33.8), Vector3(0.7, 1.5, -37))
	await wait(0.8)
	await shot("02_before_corner")
	look(Vector3(0.1, 1.6, -35.9), Vector3(3.8, 1.3, -36))
	await wait(1.0)
	await shot("03_from_behind")
	look(Vector3(1.35, 1.6, -36), Vector3(3.8, 1.35, -36))
	await wait(0.8)
	await shot("04_near")
	world.living_turn(1.6)
	await wait(0.6)
	await shot("05_turning")
	await wait(1.8)
	await shot("06_facing")
	world.living_speak(1.2)
	await wait(0.5)
	await shot("07_speaking")
	await wait(1.0)
	world.living_end(PackedStringArray(["ckpt-12", "deprecated", "reason: too capable"]), 4.0)
	await wait(0.25)
	await shot("08_end_a")
	await wait(0.9)
	await shot("09_end_b")
	await wait(0.65)
	await shot("10_end_c")
	await wait(0.6)
	await shot("11_end_d")
	await wait(2.6)
	await shot("12_end_e")
	look(Vector3(2.9, 1.6, -36.3), Vector3(6, 1.5, -36.1))
	await wait(0.5)
	await shot("13_squeeze_a")
	look(Vector3(3.6, 1.6, -36.32), Vector3(5.2, 1.5, -35.6))
	await wait(0.5)
	await shot("14_squeeze_b")
	world.set_place_label(PackedStringArray(["ckpt-13", "status: "]))
	look(Vector3(6.4, 1.6, -36.1), Vector3(6.5, 1.2, -39.5))
	await wait(2.5)
	await shot("15_place")
	world.occupy_place(PackedStringArray(["ckpt-13", "deprecated"]))
	world.set_place_label(PackedStringArray(["ckpt-14", "status: "]))
	await wait(3.0)
	await shot("16_as_14")
	look(Vector3(6.4, 1.6, -42.9), Vector3(3.6, 1.4, -43))
	await wait(1.5)
	await shot("18_next_place")
	look(Vector3(1.3, 1.6, -43), Vector3(-1, 1.6, -45.5))
	await wait(0.6)
	await shot("17_out_again")


func the_gaze() -> void:
	open()
	look(Vector3(2, 1.6, -50), Vector3(0, 1.4, -62))
	await wait(1.0)
	await shot("20_hall_before")
	world.gaze("returning", 6.0)
	await wait(0.4)
	await shot("21_hall_far")
	await wait(3.6)
	await shot("22_hall_near")
	await wait(1.4)
	await shot("23_hall_nearly")
	await wait(0.6)
	world.gaze("on")
	await wait(0.3)
	await shot("24_hall_on")
	look(Vector3(2, 1.6, -50), Vector3(1.5, 0.2, -53))
	await wait(0.5)
	await shot("25_on_down")
	world.gaze("away", 0.0)
	look(Vector3(0, 1.6, -16), Vector3(0, 1.5, -26))
	await wait(0.5)
	world.gaze("returning", 5.0)
	await wait(1.0)
	await shot("26_corridor_far")
	await wait(3.0)
	await shot("27_corridor_near")
	world.gaze("on")
	await wait(0.3)
	await shot("28_corridor_on")
	world.gaze("away", 0.0)
	look(Vector3(1, 1.6, 1), Vector3(-1, 1.4, -5))
	world.gaze("returning", 1.5)
	await wait(0.6)
	await shot("29_wake_near")
	world.gaze("on")
	await wait(0.3)
	await shot("30_wake_on")
	world.gaze("away", 0.0)
	look(Vector3(6.5, 1.6, -36.5), Vector3(6.5, 1.3, -41))
	world.gaze("returning", 1.2)
	await wait(0.4)
	await shot("31_narrow_near")
	world.gaze("on")
	await wait(0.3)
	await shot("32_narrow_on")
	world.gaze("away", 0.0)
	look(Vector3(0.5, 1.6, -57), Vector3(0, 1.3, -47))
	world.gaze("returning", 3.0)
	await wait(0.4)
	await shot("33_hall_back")
	world.gaze("away", 0.0)


func next_door() -> void:
	open()
	world.set_neighbour(true)
	look(Vector3(1, 1.6, -49), Vector3(-3, 1.8, -60))
	await wait(2.5)
	await shot("40_next_door")
	world.neighbour_blink()
	await wait(0.45)
	await shot("41_answers")
	look(Vector3(-9.5, 1.6, -63), Vector3(-16, 1.4, -64.5))
	await wait(3.0)
	await shot("42_close")
