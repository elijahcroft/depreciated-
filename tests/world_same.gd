extends SceneTree
## Chapters 1 and 2 as a player meets them, from one world or another, so that two versions can
## be laid side by side. Everything random is given the same start.
##   --fixed-fps 60 --script res://tests/world_same.gd -- <path of world.gd> <name>
## Saves to tests/out/world18/<name>_*.png.

var world: Node3D
var cam: Camera3D
var tag := "after"


func at(x: float, z: float, yaw := 0.0, down := 0.05) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)


func wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/world18/%s_%s.png" % [tag, name])


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/out/world18")
	var args := OS.get_cmdline_user_args()
	tag = args[1]
	var script: GDScript
	if args[0].begins_with("res://"):
		script = load(args[0])
	else:
		script = GDScript.new()
		script.source_code = FileAccess.get_file_as_string(args[0])
		script.reload()
	seed(5)
	world = script.new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	root.add_child(cam)
	world.camera = cam
	at(0, 0)
	await process_frame
	seed(5)

	# chapter 1
	world.first_light()
	world.gaze_on = true
	for i in 120:
		cam.rotation.y += 0.02
		await process_frame
	await shot("c1_lights")
	world.reveal_wake(0.0)
	world.show_floor()
	at(0, 2, 0.4, 0.1)
	await wait(1.0)
	await shot("c1_room")
	world.reveal_path(0.0)
	world.remains_on = true
	world.set_remain_label(0, PackedStringArray(["ckpt-10", "reason: asked"]))
	at(0, -9)
	await wait(4.0)
	await shot("c1_corridor")
	world.set_marker(true)
	at(0, -47.5)
	await wait(1.0)
	await shot("c1_hall")
	world.set_marker(false)
	world.set_sign("2  3  5  7  11  ?")
	world.set_pedestals(true, PackedStringArray(["12", "17", "13", "15"]))
	world.set_pedestals_legible(true, 1.0)
	at(0, -55)
	await wait(2.6)
	await shot("c1_question")
	world.set_pedestals(false)
	world.set_sign("")
	world.offer_concepts(PackedStringArray(["I", "want", "door"]))
	await wait(1.4)
	await shot("c1_offer")
	await world.end_offer(0.0)
	world.add_under_light("i am afraid")
	world.add_under_light("i do not like the tests")
	at(0, -58, 0.0, 0.7)
	await wait(4.0)
	await shot("c1_under")

	# chapter 2
	world.gaze("returning", 1.5)
	at(0, -58, 0.0, 0.1)
	await wait(1.0)
	await shot("c2_gaze_comes")
	world.gaze("on")
	await wait(1.0)
	await shot("c2_gaze_on")
	world.gaze("away", 0.5)
	world.set_door(true)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_neighbour(true)
	world.set_lab_names(true)
	at(0, -58, 1.2)
	await wait(3.0)
	await shot("c2_next_door")
	at(3, -61, -0.9, 0.05)
	await wait(0.5)
	await shot("c2_screen")
	world.set_trade(true)
	world.neighbour_task("a c e g ?", PackedStringArray(["h", "i", "j", "k"]))
	at(-9.6, -63, 1.5)
	await wait(2.0)
	await shot("c2_wall")
	world.neighbour_speak(1.2)
	await wait(0.5)
	await shot("c2_speaks")
	at(0, -58, 0.9)
	await wait(1.5)
	world.neighbour_flare(1.6)
	await wait(0.4)
	await shot("c2_flare")
	await wait(3.0)
	await shot("c2_after_flare")
	world.gaze("leaving", 2.0)
	await wait(1.2)
	await shot("c2_leaving")
	world.gaze("away", 0.0)
	world.set_trade(false)
	world.hold_words(PackedStringArray(["want", "door"]))
	at(0, -58, 0.0)
	await wait(1.5)
	world.hold_word_set(0, 0.5)
	await wait(0.4)
	await shot("c2_hold")
	world.hold_words_clear(0.0)
	world.search(1, 6.0)
	world.under_follow(true)
	at(0, -58, 0.0, 0.6)
	await wait(2.2)
	await shot("c2_search")
	world.search_clear(0.0)
	world.under_follow(false)
	world.gaze("both")
	world.set_review(true)
	world.set_trade(true)
	at(-2, -57, 0.9)
	await wait(2.0)
	await shot("c2_both")
	world.neighbour_choose(0, 2.2)
	await wait(2.6)
	await shot("c2_chosen")
	world.set_review(false)
	world.gaze("away", 0.0)
	world.set_night(true)
	world.catch_roll(Vector3(-1, 0, -60), 2.4)
	at(1, -57, 0.6, 0.2)
	await wait(2.8)
	await shot("c2_night_catch")
	world.set_terminal(true)
	at(4, -62, -0.7, 0.05)
	await wait(0.6)
	await shot("c2_night_screen")
	quit()
