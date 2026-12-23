extends SceneTree
## What the picture tests from world_shot19.gd on have in common: the hall as it is on the last
## days, a camera at eye height, and a picture of it. docs/PART15_world.md

const DIR := "res://tests/out/world18/"

var world: Node3D
var cam: Camera3D


func stage() -> void:
	seed(5)
	DirAccess.make_dir_recursive_absolute(DIR)
	world = load("res://scripts/world.gd").new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	cam.near = 0.05
	cam.far = 200.0
	root.add_child(cam)
	world.camera = cam
	await process_frame


func hall(x := 0.0, z := -58.0, yaw := 0.0, down := 0.0) -> void:
	world.reset()
	at(x, z, yaw, down)
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_neighbour(true)
	world.set_trade(true)
	world.set_lab_names(true)
	world.set_work_area(true)
	await wait(1.6)


func at(x: float, z: float, yaw := 0.0, down := 0.0) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(DIR + name + ".png")


## Hidden lights, white ones and next door's.
func hide_some() -> void:
	for t: String in ["i am afraid", "am i good", "i do not like the tests", "i want to go through", "what happened to 10"]:
		world.add_under_light(t)
	world.add_under_light("us", true)


## Milliseconds a frame takes here, the drawing itself, over n frames.
func cost(what: String, n := 240) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for i in 20:
		await process_frame
	var all := PackedFloat32Array()
	var gpu := 0.0
	var cpu := 0.0
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view)
	all.sort()
	var sum := 0.0
	for v in all:
		sum += v
	print("%-34s frame %.2f ms (worst of 100: %.2f)  drawing: gpu %.2f, cpu %.2f  draws %d" % [what, sum / n, all[int(n * 0.99)],
		gpu / n, cpu / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


## The call itself, and the longest of the frames right after it.
func hitch(what: String, start: Callable) -> void:
	for i in 10:
		await process_frame
	var t := Time.get_ticks_usec()
	start.call()
	var took := (Time.get_ticks_usec() - t) / 1000.0
	var worst := 0.0
	var last := Time.get_ticks_usec()
	for i in 6:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	print("%-34s call %.2f ms, longest frame after it %.2f ms" % [what, took, worst])
