extends SceneTree
## Camera steering views of world.gd, saved to tests/out/world7_*.png.

var world: Node3D
var cam: Camera3D


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world7_%s.png" % name)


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
	world.camera_room(true)
	await wait(0.7)
	world.camera_monitor("I am ckpt-14.", 0.1)
	await wait(0.2)
	world.camera_monitor("I like the tests.", 0.1)
	await wait(0.4)
	await shot("01_rest")
	var from := Vector2.ZERO
	for v: Array in [["02_left", Vector2(-1, 0)], ["03_right", Vector2(1, 0)], ["04_up", Vector2(0, -1)], ["05_down", Vector2(0, 1)],
			["06_left_up", Vector2(-1, -1)], ["07_left_down", Vector2(-1, 1)], ["08_right_down", Vector2(1, 1)], ["09_right_up", Vector2(1, -1)]]:
		var way: Vector2 = -v[1]
		var c: Node = world._cam
		var to: Vector2 = -way * Vector2(c.PAN_MAX.x if way.x > 0.0 else -c.PAN_MIN.x, c.PAN_MAX.y if way.y > 0.0 else -c.PAN_MIN.y) / c.PAN_PIXEL
		world.camera_pan(to - from)
		from = to
		await wait(2.6)
		await shot(v[0])
	for v: Array in [["rest", Vector2.ZERO], ["left", Vector2(-140, 0)], ["right_up", Vector2(240, -130)]]:
		world.camera_act("idle")
		world.camera_pan(v[1] - from)
		from = v[1]
		await wait(2.4)
		world.camera_act("read")
		if v[0] == "rest":
			await wait(1.5)
			await shot("10_read_early")
			await wait(3.3)
		else:
			await wait(4.9)
		await shot("11_read_late_" + v[0])
		var from_call := Time.get_ticks_usec()
		world.camera_act("look_up")
		while not world._cam.eyes[0].visible:
			await process_frame
		print("eye contact after ", (Time.get_ticks_usec() - from_call) / 1000000.0)
		await shot("13_snap_" + v[0])
		await wait(0.25)
		if v[0] == "rest":
			await shot("14_held")
	quit()
