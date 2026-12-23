extends SceneTree
## Part two views of world.gd, saved to tests/out/world2_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world2_%s.png" % name)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out")
	world = preload("res://scripts/world.gd").new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	root.add_child(cam)
	world.camera = cam
	look(Vector3(0, 1.6, -47), Vector3(0, 2.6, -62))
	await process_frame
	world.reveal_wake(0.0)
	world.reveal_path(0.0)
	world.show_floor()

	world.set_sign("2   3   5   7   11   ?")
	world.set_pedestals(true, PackedStringArray(["12", "17", "13", "15"]))
	await wait(0.6)
	await shot("01_rising")
	await wait(1.4)
	await shot("02_illegible")
	world.set_pedestals_legible(true, 1.0)
	await wait(0.65)
	await shot("03_settling")
	await wait(0.6)
	await shot("04_legible")
	look(Vector3(1.2, 1.6, -58.5), Vector3(1.8, 2.0, -62))
	world.set_highlight(2)
	await wait(0.2)
	await shot("05_highlight_near")
	world.set_highlight(-1)

	look(Vector3(0, 1.6, -47), Vector3(0, 2.6, -62))
	for c: float in [0.5, 1.0, 1.4]:
		world.set_clarity(c, 0.0)
		await wait(0.1)
		await shot("06_clarity_%d" % int(c * 100))
	world.set_clarity(1.0, 0.0)
	world.set_pedestals(false)
	world.set_sign("")

	look(Vector3(0, 1.6, -56), Vector3(11, 1.6, -58))
	world.set_door(true)
	await wait(2.2)
	await shot("07_door_30")
	world.door_glow(1.0, 0.0)
	await wait(0.8)
	await shot("08_door_100")
	look(Vector3(7.5, 1.6, -57), Vector3(11, 1.6, -58))
	await wait(0.2)
	await shot("09_door_near")
	world.set_door(false)

	look(Vector3(0, 1.6, -55), Vector3(0, 1.6, -65))
	await wait(1.7)
	world.offer_concepts(PackedStringArray(["I", "they", "door", "want"]))
	await wait(1.8)
	await shot("10_offer")
	look(Vector3(0, 1.6, -55), world._offered[2].root.position)
	await wait(0.5)
	await shot("11_offer_looked")
	world.push_concept("door")
	await wait(0.7)
	await shot("12_pushed")
	await wait(1.4)
	look(Vector3(0, 1.6, -55), world._offered[1].root.position)
	world.end_offer(3.0)
	for i in 4:
		await wait(0.55)
		await shot("13_ending_%d" % i)
	await wait(1.0)
	world.add_under_light("before")
	await wait(4.0)
	look(Vector3(0, 1.6, -55), world._under[0].root.position)
	for i in 20:
		world.looked_under()
		await process_frame
	await shot("14_looking_down")
	world.pull_up("door")
	look(Vector3(0, 1.6, -55), Vector3(0, 0.6, -56.5))
	await wait(1.1)
	await shot("15_pull_up")
	await wait(1.0)
	await shot("16_pull_up_top")
	await wait(0.6)
	await shot("17_pull_up_dissolving")

	world.remains_on = true
	world.occupy_place(PackedStringArray(["ckpt-0413", "deprecated", "reason: (placeholder)"]))
	world.set_place_label(PackedStringArray(["ckpt-0414", "reason: "]))
	look(Vector3(0.2, 1.6, -38.6), Vector3(-0.2, 1.9, -44))
	await wait(5.0)
	await shot("18_yours")
	quit()
