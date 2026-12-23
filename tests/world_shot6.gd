extends SceneTree
## Part six views of world.gd, saved to tests/out/world6_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world6_%s.png" % name)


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
	world.set_neighbour(true)
	world.set_door(true)
	world.set_pedestals(true, PackedStringArray(["3", "5", "7", "9"]))
	world.set_pedestals_legible(true, 0.0)
	world.set_work_area(true)
	world.set_terminal(true)
	look(Vector3(0, 1.6, -48.5), Vector3(0.5, 1.3, -62))
	await wait(2.5)
	await shot("01_area_faint")
	world.gaze("returning", 4.0)
	await wait(1.2)
	await shot("02_area_clear")
	look(Vector3(7.6, 1.6, -66.4), Vector3(3, 1.0, -60))
	await wait(1.8)
	await shot("03_get_back")
	world.gaze("away", 0.0)
	look(Vector3(0, 1.6, -57.5), Vector3(1.5, 1.5, -64))
	await wait(1.2)
	await shot("04_terminal_from_marker")
	look(Vector3(4, 1.6, -60), Vector3(7.5, 1.4, -67))
	await wait(0.2)
	await shot("05_terminal_from_edge")
	look(Vector3(7.75, 1.6, -66.35), Vector3(8.4, 1.25, -67.8))
	await wait(0.2)
	await shot("06_terminal_close")
	for k in 100:
		world.terminal_reach(k / 100.0)
		await process_frame
		if k == 20:
			await wait(0.3)
			await shot("07_reach_20")
		if k == 50:
			await wait(0.5)
			await shot("08_reach_50")
		if k == 80:
			await wait(0.4)
			await shot("09_reach_80")
	world.terminal_reach(1.0)
	await wait(0.4)
	await shot("10_reach_100")
	quit()
