extends SceneTree
## Trading views of world.gd, saved to tests/out/world8_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world8_%s.png" % name)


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
	world.set_sign("choose: ____")
	world.set_pedestals(true, PackedStringArray(["____", "door", "____", "nine"]))
	world.set_pedestals_legible(true, 0.0)
	world.set_door(true)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_trade(true)
	for w in ["no", "others", "stay"]:
		world.add_under_light(w)
	var work := Vector3(-1.0, 1.6, -57.6)
	look(work, Vector3(-3.5, 1.2, -63))
	world.neighbour_task("choose: we", PackedStringArray(["me", "we", "goodbye", "it"]))
	await wait(4.0)
	await shot("01_quiet")
	world.gaze("on")
	await wait(0.4)
	await shot("02_on_you")
	world.gaze("leaving", 8.0)
	await wait(1.4)
	await shot("03_leaving_a")
	await wait(3.0)
	await shot("04_leaving_b")
	look(work, Vector3(1.0, 0.6, -62))
	await shot("05_leaving_behind_you")
	look(work, Vector3(-3.5, 1.2, -63))
	await wait(3.2)
	world.neighbour_watch(1.0)
	await wait(0.8)
	await shot("06_wall_cold")
	look(Vector3(-9.8, 1.6, -63.6), Vector3(-17, 1.9, -64))
	await wait(0.6)
	await shot("07_wall_cold_close")
	look(work, Vector3(-3.5, 1.2, -63))
	world.neighbour_watch(0.0)
	world.gaze("returning", 8.0)
	await wait(2.4)
	await shot("08_returning_a")
	await wait(3.4)
	await shot("09_returning_b")
	world.gaze("away", 0.0)
	look(work, Vector3(-2.2, 0.7, -62.5))
	await wait(0.3)
	world.help_light(1, 2.6)
	for v: Array in [["10_help_peek", 0.09], ["11_help_run", 0.3], ["12_help_too_far", 0.61], ["13_help_back", 0.8]]:
		while world._help_t < v[1] * 2.6:
			await process_frame
		await shot(v[0])
	while world.help_light_index() < 0:
		await process_frame
	await wait(0.3)
	await shot("14_help_lands")
	await wait(1.0)
	await shot("15_help_rests")
	look(Vector3(-9.8, 1.6, -63.8), Vector3(-17.6, 2.0, -64.9))
	await wait(2.5)
	await shot("16_next_door")
	world.neighbour_flutter(true)
	await wait(1.3)
	await shot("17_flutter_a")
	await wait(0.5)
	await shot("18_flutter_b")
	look(Vector3(-9.8, 1.6, -63.8), Vector3(-17.6, 1.8, -63.05))
	await wait(0.4)
	await shot("19_aim")
	for k in 50:
		world.send_light(1, k / 100.0)
		await wait(0.02)
	await wait(0.4)
	await shot("20_send_half")
	world.send_light(1, 1.0)
	await wait(0.4)
	await shot("21_send_full")
	world.send_light_go(1, 1.2)
	await wait(0.15)
	await shot("22_send_going_a")
	while world._sent_t < 0.75:
		await process_frame
	await shot("23_send_going_b")
	await wait(1.0)
	world.neighbour_flutter(false)
	world.neighbour_blink(2)
	await wait(0.45)
	await shot("24_thanks")
	quit()
