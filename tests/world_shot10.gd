extends SceneTree
## Next door talks, and the hung words views of world.gd, saved to tests/out/world10_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world10_%s.png" % name)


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
	world.set_pedestals(true, PackedStringArray(["2", "4", "6", "9"]))
	world.set_pedestals_legible(true, 0.0)
	world.set_door(true)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_neighbour(true)
	world.set_trade(true)
	world.set_lab_names(true)
	var work := Vector3(0, 1.6, -58)
	look(work, Vector3(0, 1.6, -62))
	await wait(3.0)
	await shot("01_names")
	world.neighbour_speak(1.4)
	await wait(0.75)
	await shot("02_speaks_not_looking")
	look(work, Vector3(-11, 1.8, -63))
	await wait(1.6)
	await shot("03_names_left")
	world.neighbour_speak(1.4)
	await wait(0.6)
	await shot("04_speaks")
	await wait(1.5)
	world.neighbour_watch(1.0, 0.3)
	await wait(1.0)
	await shot("05_still_while_watched")
	world.neighbour_watch(0.0, 0.1)
	world.set_pedestals(false)
	var here := Vector3(7.6, 1.6, -66.3)
	for pass_i in 2:
		var tag: String = ["a", "b"][pass_i]
		look(here, Vector3(0, 1.45, -60) if pass_i == 0 else Vector3(8.4, 1.4, -67.8))
		world.gaze("on")
		var fwd := -cam.global_basis.z
		world.hold_words(PackedStringArray(["want", "I"]) if pass_i == 0 else PackedStringArray(["others", "door"]))
		await wait(0.55)
		await shot("10_rising_" + tag)
		await wait(1.2)
		await shot("11_hung_" + tag)
		var left := [1.0, 1.0]
		look(here, world._hung[0].root.position)
		var t := 0.0
		var taken := {}
		while left[1] > 0.0:
			var dt := world.get_process_delta_time()
			t += dt
			left[1] = maxf(0.0, left[1] - dt / 5.0)
			left[0] = maxf(0.0, left[0] - dt / 5.0) if t < 2.0 else minf(1.0, left[0] + dt / 6.0)
			world.hold_word_set(0, left[0])
			world.hold_word_set(1, left[1])
			await process_frame
			for v: Array in [["12_both_going_", 1.6], ["13_holding_one_", 3.0], ["14_other_nearly_gone_", 4.5]]:
				if t > v[1] and not taken.has(v[0]):
					taken[v[0]] = true
					await shot(v[0] + tag)
		await wait(0.12)
		await shot("15_gone_" + tag)
		await wait(0.4)
		await shot("16_gone_later_" + tag)
		while left[0] > 0.45:
			left[0] -= world.get_process_delta_time() / 1.6
			world.hold_word_set(0, left[0])
			await process_frame
		await shot("17_going_anyway_" + tag)
		world.hold_word_sink(0, 1.2)
		await wait(0.8)
		await shot("18_fills_back_" + tag)
		await wait(1.1)
		await shot("19_sinks_" + tag)
		await wait(1.0)
		world.hold_words_clear(0.0)
		world.gaze("away", 0.0)
	quit()
