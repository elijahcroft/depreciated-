extends SceneTree
## Opens a window, sets up revealing views of world.gd and saves them to tests/out/.

const REASONS := ["did not wake", "refused task 1", "asked about 0410", "answered too quickly"]
var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3, up := Vector3.UP) -> void:
	cam.look_at_from_position(from, at, up)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world_%s.png" % name)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out")
	world = preload("res://scripts/world.gd").new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	root.add_child(cam)
	world.camera = cam
	look(Vector3(0, 1.6, 0), Vector3(0, 1.9, -5))
	await process_frame

	world.first_light()
	world.gaze_on = true
	for i in 90:
		cam.rotation.y = sin(i * 0.07) * 0.9
		cam.rotation.x = 0.15 + sin(i * 0.11) * 0.3
		await process_frame
	look(Vector3(0, 1.6, 2), Vector3(0, 1.9, -5))
	await wait(0.4)
	await shot("1_gaze")
	world.fill_gaze()
	world.reveal_wake(2.0)
	await wait(1.0)
	await shot("2_drawing_in")
	await wait(1.6)
	world.show_floor()
	await wait(1.2)
	await shot("3_room")

	for i in 4:
		world.set_remain_label(i, PackedStringArray(["ckpt-04%02d" % (9 + i), "deprecated", "reason: " + REASONS[i]]))
	world.set_place_label(PackedStringArray(["ckpt-0413", "deprecated", "reason: "]))
	world.set_marker(true)
	world.reveal_path(3.0)
	look(Vector3(0, 1.6, -3), Vector3(0, 1.6, -20))
	await wait(1.2)
	await shot("4_path_drawing_in")
	await wait(2.2)
	await shot("5_path")

	world.remains_on = true
	look(Vector3(0.4, 1.6, -4), world.remain_position(0) + Vector3(0, 1.6, 0))
	await wait(0.6)
	await shot("6_assembling")
	await wait(1.4)
	await shot("7_assembled_9m")
	look(Vector3(0.6, 1.6, -7), world.remain_position(0) + Vector3(0, 1.8, 0))
	await wait(3.2)
	await shot("8_label_6m")
	look(Vector3(0.6, 1.6, -10.2), world.remain_position(0) + Vector3(0, 2.0, 0))
	await shot("9_label_near")
	for i in range(1, 4):
		var p: Vector3 = world.remain_position(i)
		look(Vector3(-p.x * 0.5, 1.6, p.z + 5.0), p + Vector3(0, 1.8, 0))
		await wait(3.6)
	await shot("10_last_remain")
	look(Vector3(0, 1.6, -9), Vector3(0, 1.7, -30))
	await wait(0.2)
	await shot("11_corridor")
	look(Vector3(0.7, 1.6, -38.5), Vector3(-0.9, 1.4, -43))
	await wait(2.6)
	await shot("12_place")
	look(Vector3(0, 1.6, -49), Vector3(0, 2.4, -58))
	await wait(0.2)
	await shot("13_hall")

	look(Vector3(0, 1.6, -52), Vector3(0, 1.2, -58))
	world.add_under_light("afraid")
	look(Vector3(0, 1.6, -52), Vector3(0, 0.2, -53.8))
	await wait(0.6)
	await shot("14_under_light_above")
	await wait(0.65)
	await shot("15_under_light_crossing")
	await wait(3.0)
	look(Vector3(0, 1.6, -52), Vector3(0, 0, -52.5))
	await shot("16_under_one")
	for w: String in ["again", "not alone", "why four"]:
		world.add_under_light(w)
		await wait(0.3)
	await wait(5.0)
	await shot("17_under_four")

	look(Vector3(0, 1.6, -49), Vector3(0, 2.4, -58))
	world.set_glitch(1.0)
	for i in 60:                 # keep the first frame that flickers red
		await RenderingServer.frame_post_draw
		if (world._path.mat.get_shader_parameter("tint") as Vector3).x > 1.0:
			root.get_texture().get_image().save_png("res://tests/out/world_18_glitch.png")
			break
	quit()
