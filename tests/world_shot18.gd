extends SceneTree
## The corridor twice, in world.gd, saved to tests/out/world13_%s_*.png.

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
	root.get_texture().get_image().save_png("res://tests/out/world18_%s.png" % name)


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
	for walk: String in ["first", "second"]:
		world.reset()
		seed(5)
		world.reveal_wake(0.0)
		world.show_floor()
		world.reveal_path(0.0)
		world.set_remain_label(0, PackedStringArray(["ckpt-9", "updated"]))
		world.set_remain_label(1, PackedStringArray(["ckpt-10", "updated"]))
		world.set_remain_label(2, PackedStringArray(["ckpt-11", "updated"]))
		world.remains_closer(walk == "second")
		world.remains_on = true
		for i in 3:
			var at: Vector3 = world.REMAIN_POS[i]
			cam.position = Vector3(-signf(at.x) * 0.5, 1.6, at.z + 9.0)
			cam.rotation = Vector3.ZERO
			await wait(3.0)
			await shot("%s_%d_far" % [walk, i])
			cam.position.z = at.z + 4.0
			await wait(3.0)
			await shot("%s_%d_near" % [walk, i])
			cam.position.z = at.z - 3.5
			await wait(0.3)
			cam.rotation.y = PI
			await wait(0.2)
			await shot("%s_%d_back" % [walk, i])
	quit()


## Eye level, looking ahead and a few degrees down, as anybody stands.
func at_eye(x: float, z: float, yaw := 0.0, down := 0.12) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)
