extends SceneTree
## What the heavy pictures cost: median frame time with vsync off, draws and triangles.

var world: Node3D
var cam: Camera3D


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	world = load("res://scripts/world.gd").new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	root.add_child(cam)
	cam.position = Vector3(0, 1.6, -58)
	world.camera = cam
	await process_frame
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_neighbour(true)
	await create_timer(1.0).timeout
	await measure("hall")
	await world.camera_desks(true)
	await create_timer(1.0).timeout
	await measure("desks")
	world.desks_look()
	await create_timer(0.6).timeout
	await measure("desks, all looking")
	await world.camera_self(true)
	await create_timer(1.0).timeout
	await measure("self")
	world.camera_self(false)
	world.hall_undraw(0.0)
	await world.hall_redraw(5, 0.0)
	await create_timer(1.0).timeout
	await measure("all the rooms")
	world.outside_begin()
	for i in 600:
		cam.rotation.y += 0.04
		await process_frame
	print("   lights out there: ", world.outside_lights())
	await measure("outside")
	world.reset()
	quit()


func measure(name: String) -> void:
	var times: Array[float] = []
	for i in 240:
		var t := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	times.sort()
	for feed: Node in [world._desks, world._selfcam]:
		if feed.on:
			var v: RID = feed.room.get_viewport_rid()
			print("   its picture: %d draws, %d primitives" % [RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	print("cost %s: %.2f ms (worst tenth %.2f), %d draws, %d primitives" % [name, times[120], times[216],
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
