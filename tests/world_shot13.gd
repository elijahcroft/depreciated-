extends SceneTree
## The search under the floor of world.gd, saved to tests/out/world13_%s_*.png.

var world: Node3D
var cam: Camera3D
var tag := "after"


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world13_%s_%s.png" % [tag, name])


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out")
	seed(5)
	var from := "res://scripts/world.gd"
	for a in OS.get_cmdline_user_args():      # an older copy, to compare
		from = a
		tag = "before"
	world = load(from).new()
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
	at_eye(0, -58)
	for w: String in ["cold", "we"]:
		world.add_under_light(w)
	world._under[1].tint = world.COL_NEXT.lerp(world.COL_WIRE, 0.25)
	await wait(2.0)
	world.gaze("on")
	world.under_follow(true)
	await wait(1.5)
	await shot("01_standing")
	world.search(1, 8.0)
	await until(2.6)
	await shot("02_coming")
	await until(3.35)
	await shot("03_near")
	# run at it
	var t0: float = world._search_t
	var x := 0.0
	var done := {}
	while world._search_t < t0 + 1.3:
		x = -3.6 * minf(world._search_t - t0, 0.8)
		at_eye(x, -58)
		await process_frame
		if not done.has("a") and world.search_touching():
			done["a"] = true
			await shot("04_crossing")
	await shot("05_across")
	world.search_clear(0.2)
	at_eye(0, -58)
	await wait(1.5)
	world.search(1, 8.0)
	while not world.search_touching():
		await process_frame
	await wait(0.4)
	await shot("06_found")
	world.search_clear(0.2)
	await wait(1.0)
	world.search(2, 12.0, true)
	await until(4.7)
	await shot("07_crossing_search")
	at_eye(0, -57.5, 0.0, 0.45)
	await until(8.4)
	await shot("08_crossing_search_down")
	quit()


## Eye level, looking ahead and a few degrees down, as anybody stands.
func at_eye(x: float, z: float, yaw := 0.0, down := 0.12) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)


func until(t: float) -> void:
	while world._search_t < t and world.search_running():
		await process_frame
