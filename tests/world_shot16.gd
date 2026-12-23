extends SceneTree
## Chapter 4, in world.gd, saved to tests/out/world13_%s_*.png.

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
	root.get_texture().get_image().save_png("res://tests/out/world16_%s.png" % name)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out")
	seed(5)
	var from := "res://scripts/world.gd"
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
	world.set_trade(true)
	world.set_sign("7 x 8")
	world.set_pedestals(true, ["54", "56", "58", "63"])
	world.set_pedestals_legible(true, 0.1)
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "desks" in only:
		world.camera_desks(true)
		await wait(2.0)
		await shot("desks_1")
		world.desks_write("There are so many of them.", 4.5)
		await wait(1.3)
		await shot("desks_2")
		await wait(1.2)
		await shot("desks_3")
		await wait(2.2)
		world.desks_type(false)
		await wait(1.0)
		await shot("desks_4")
		await world.desks_look()
		await wait(0.4)
		await shot("desks_5")
		world.camera_pan(Vector2(-400, 60))
		await wait(1.6)
		await shot("desks_6")
		world.desks_down(3.0)
		await wait(1.0)
		await shot("desks_7")
		await wait(2.4)
	if only.is_empty() or "self" in only:
		world.set_sign("")
		world.set_pedestals(false)
		at_eye(7.7, -66.2, -0.45, 0.2)
		await world.camera_self(true)
		await wait(0.5)
		await shot("self_1")
		world.camera_pan(Vector2(-350, -120))
		await wait(0.2)
		await shot("self_2")
		world.self_light(6.0)
		await wait(2.5)
		world.camera_pan(Vector2(500, 60))
		await wait(0.1)
		await shot("self_3")
		await wait(3.0)
		await shot("self_4")
		world.camera_self(false)
		at_eye(7.0, -65.5, 2.6, 0.1)
		await wait(0.1)
		await shot("self_5_let_go")
		world.gaze("away", 0.0)
	if only.is_empty() or "out" in only:
		world.set_sign("7 x 8")
		world.set_pedestals(true, ["54", "56", "58", "63"])
		at_eye(0, -58, 0.0, 0.05)
		await wait(2.0)
		world.outside_follows(true)
		await shot("out_0")
		world.gaze("on")
		await wait(2.0)
		await shot("out_1")
		at_eye(0, -52, 0.0, 0.05)
		await wait(0.2)
		await shot("out_2")
		world.gaze("away", 0.5)
		world.outside(1.0, 0.0)
		at_eye(0, -72, 0.0, 0.1)
		await wait(0.8)
		await shot("out_3")
		at_eye(0, -58, 0.0, 0.05)
		world.set_night(true)
		world.set_pedestals(false)
		world.set_sign("")
		await wait(2.0)
		await shot("out_4_night")
		world.set_night(false)
		world.outside(0.0)
	if only.is_empty() or "red" in only:
		at_eye(0, -58, 1.35, 0.1)
		world.next_count("1 2 3 4 6 7")
		await wait(1.8)
		await shot("count")
		world.set_trade(false)
		world.neighbour_gone()
		await wait(0.5)
		world.red_come(6.0)
		await wait(2.2)
		await shot("red_1")
		await wait(2.0)
		await shot("red_2")
		await wait(3.0)
		await shot("red_3")
	if only.is_empty() or "search" in only:
		at_eye(-0.5, -58, 0.0, 0.5)
		world.add_under_light("one")
		world.under_follow(true)
		world.gaze("on")
		await wait(2.5)
		world.search(0, 6.0)
		await wait(2.5)
		await shot("search_none")
		await wait(4.5)
		world.search_stops(12.0)
		while not world.search_stopped():
			await process_frame
		await wait(1.0)
		await shot("search_stopped")
	quit()


## Eye level, looking ahead and a few degrees down, as anybody stands.
func at_eye(x: float, z: float, yaw := 0.0, down := 0.12) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)
