extends SceneTree
## The flare views of world.gd, saved to tests/out/world9_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world9_%s.png" % name)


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
	world.set_sign("")
	world.set_pedestals(true, PackedStringArray(["2", "4", "6", "9"]))
	world.set_pedestals_legible(true, 0.0)
	world.set_door(true)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_neighbour(true)
	var here := Vector3(7.6, 1.6, -66.3)
	var screen := Vector3(8.4, 1.3, -67.8)
	var hall := Vector3(-1.0, 1.1, -59.5)
	var left := Vector3(-11.0, 1.3, -64.0)
	look(here, left)
	await wait(3.0)
	await shot("01_before")
	for pass_i in 2:
		var tag: String = ["a", "b"][pass_i]
		look(here, hall if pass_i == 0 else screen)
		world.gaze("hunting", 3.5)
		while world._gaze_left > 2.9:
			await process_frame
		await shot("02_hunting_early_" + tag)
		while world._gaze_left > 1.75:
			await process_frame
		await shot("03_hunting_half_" + tag)
		while world._gaze_left > 0.6:
			await process_frame
		await shot("04_one_step_" + tag)
		if pass_i == 0:
			look(here, left)
			await shot("05_one_step_facing_left")
			look(here, hall)
		world.neighbour_flare()
		world.gaze("turned", 2.5)
		while world._nf_t < 0.12:
			await process_frame
		await shot("06_flare_" + tag)
		if pass_i == 0:
			look(here, left)
			await shot("07_flare_facing_left")
			look(here, hall)
		for v: Array in [["08_looks_round_", 0.4], ["09_goes_", 1.4], ["10_through_", 2.1]]:
			while world._spot_for - world._gaze_left < v[1]:
				await process_frame
			await shot(v[0] + tag)
		world.neighbour_watch(1.0)
		await wait(1.0)
		await shot("11_watched_" + tag)
		world.neighbour_watch(0.0)
		world.gaze("away", 0.5)
		await wait(1.5)
		look(here, left)
		await wait(0.3)
		await shot("12_after_" + tag)
	quit()
