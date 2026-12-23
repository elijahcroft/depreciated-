extends SceneTree
## The night and the morning views of world.gd, saved to tests/out/world11_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world11_%s.png" % name)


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
	world.set_night(true)
	var work := Vector3(1.0, 1.6, -57.4)
	var west := Vector3(-8, 0.9, -61.5)
	look(work, west)
	await wait(3.0)
	await shot("01_night")
	look(work, Vector3(6, 1.0, -64))
	await shot("02_night_terminal")
	look(work, west)
	world.catch_roll(Vector3(-3.2, 0, -59.6), 2.4)
	for v: Array in [["03_rolls", 0.6], ["04_too_far", 1.33], ["05_comes_back", 1.8]]:
		while world._catch_t < v[1]:
			await process_frame
		await shot(v[0])
	while not world.catch_resting():
		await process_frame
	await wait(0.5)
	await shot("06_rests")
	look(Vector3(-3.0, 1.6, -59.3), Vector3(-6, 0.6, -60.5))
	await wait(0.3)
	await shot("07_standing_on_it")
	look(Vector3(-1.9, 1.6, -58.9), Vector3(-6, 0.6, -60.5))
	await wait(0.3)
	await shot("08_one_step_off_it")
	look(Vector3(-3.0, 1.6, -59.3), Vector3(-9, 0.7, -62))
	world.catch_return(1.4)
	await wait(0.6)
	await shot("09_sent_back")
	await wait(1.1)
	await shot("10_got_it")
	look(work, Vector3(9, 1.2, -61))
	world.sweep(9.0)
	await wait(1.6)
	await shot("11_sweep_coming")
	while not world.sweep_on_player():
		await process_frame
	await wait(0.2)
	await shot("12_sweep_on_you")
	world.sweep_hold(true)
	await wait(0.6)
	await shot("13_sweep_stopped")
	world.sweep_hold(false)
	look(work, west)
	await wait(2.0)
	await shot("14_sweep_going")
	await wait(2.0)
	await shot("15_sweep_next_door")
	await wait(2.5)
	world.catch_roll(Vector3(-3.2, 0, -59.6), 1.0)
	await wait(1.4)
	world.catch_burn()
	await wait(0.14)
	await shot("16_burned")
	await wait(0.6)
	await shot("17_burned_later")
	await wait(5.0)
	var wall := Vector3(-9.9, 1.6, -64.0)
	look(wall, Vector3(-17, 1.5, -64.2))
	world.offer_word("we")
	await wait(1.4)
	await shot("20_offer")
	for k in 60:
		world.offer_send(k / 60.0)
		await wait(0.015)
	await shot("21_offer_held")
	world.offer_go(3.0)
	await wait(1.3)
	await shot("22_offer_through")
	await wait(1.3)
	await shot("23_offer_nearly")
	await wait(0.9)
	await shot("24_given")
	look(wall, Vector3(-4, 1.1, -61))
	world.word_come("want", 2.6)
	await wait(1.0)
	await shot("25_word_comes")
	await wait(2.7)
	await shot("26_word_rises")
	await wait(2.3)
	await shot("27_word_sinks")
	await wait(2.0)
	look(wall, Vector3(-9.4, 0, -63.4))
	await shot("28_word_kept")
	world.set_night(false)
	look(work, Vector3(-5, 1.3, -64))
	await wait(1.0)
	world.gaze("both")
	await wait(0.05)
	await shot("30_morning_a")
	await wait(0.5)
	await shot("31_morning_b")
	world.set_review(true)
	await wait(2.2)
	await shot("32_review")
	look(work, Vector3(-11, 1.4, -63.3))
	world.neighbour_choose(0)
	await wait(1.25)
	await shot("33_chooses_too_far")
	await wait(1.6)
	await shot("34_chose")
	look(Vector3(-5.2, 1.6, -59.9), Vector3(-14, 1.5, -64))
	world.gaze("leaving", 2.5)
	await wait(1.2)
	await shot("35_yours_goes_over")
	await wait(1.6)
	await shot("36_all_on_it")
	world.neighbour_end()
	for v: Array in [["40_end_light_down", 0.4], ["41_end_from_the_top", 1.1], ["42_end_lower", 1.5], ["43_end_red", 2.0], ["44_end_cut", 2.6], ["45_end_after", 4.5]]:
		while world._nb_end >= 0.0 and world._nb_end < v[1] and v[1] < 4.0:
			await process_frame
		if v[1] > 4.0:
			await wait(2.2)
		await shot(v[0])
	quit()
