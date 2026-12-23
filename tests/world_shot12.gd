extends SceneTree
## The search under the floor of world.gd, saved to tests/out/world12_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world12_%s.png" % name)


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
	var here := Vector3(0, 1.6, -58.2)
	var door := Vector3(-14, 0.2, -63.6)
	look(Vector3(-2, 1.6, -58.5), door)
	await wait(2.5)
	world.search_next_door(6.0)
	for v: Array in [["01_next_comes_down", 0.8], ["02_next_through", 1.9], ["03_next_about", 2.7], ["04_next_stops", 5.0]]:
		while world._sn_t < v[1]:
			await process_frame
		await shot(v[0])
	await wait(1.2)
	for w: String in ["cold", "we"]:
		look(here, Vector3(0, 1.2, -62))
		world.add_under_light(w)
	world._under[1].tint = world.COL_NEXT.lerp(world.COL_WIRE, 0.25)
	await wait(2.6)
	world.under_follow(true)
	look(here, Vector3(-0.6, 0, -59.3))
	await wait(1.2)
	await shot("05_gathered")
	world.search(1, 8.0)
	look(here, Vector3(-4, 1.0, -61))
	await until(1.2)
	await shot("06_one_forward_early")
	await until(2.6)
	await shot("07_one_forward")
	look(here, Vector3(-3, 0, -58.8))
	await until(3.0)
	await shot("08_one_looking_left")
	# step over it: walk left at a walk
	var x := 0.0
	var t0: float = world._search_t
	var done := {}
	while world._search_t < 4.4:
		x = -3.6 * minf(world._search_t - t0, 0.75)
		look(Vector3(x, 1.6, -58.2), Vector3(x + 0.6, 0, -59.7))
		await process_frame
		for v: Array in [["09_stepping", 0.3], ["10_over", 0.55], ["11_clear", 1.1]]:
			if world._search_t - t0 > v[1] and not done.has(v[0]):
				done[v[0]] = true
				await shot(v[0])
	world.search_clear(0.2)
	look(here, Vector3(0, 1.0, -61))
	await wait(1.5)
	world.search(1, 8.0)
	await until(4.0)
	await shot("12_touched_forward")
	look(here, Vector3(-0.3, 0, -59.3))
	await until(4.25)
	await shot("13_touched_down")
	world.search_clear(0.2)
	await wait(0.4)
	world.search(2, 8.0)
	look(here, Vector3(0, 0.9, -61.5))
	await until(3.2)
	await shot("14_two")
	world.search_clear(0.2)
	await wait(0.4)
	world.search(2, 12.0, true)
	look(here, Vector3(0, 0.6, -61))
	await until(2.0)
	await shot("15_crossing")
	await until(2.9)
	await shot("16_crossing_near")
	look(Vector3(7.5, 1.6, -56.5), Vector3(0, 0, -60))
	await until(3.6)
	await shot("17_crossing_corner")
	quit()


func until(t: float) -> void:
	while world._search_t < t and world.search_running():
		await process_frame
