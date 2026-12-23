extends "res://tests/world_stage19.gd"
## Eight things that were wrong in the first full runs, each from where the player really stands.
## docs/PART15_world.md, "After the first full runs"
##   --fixed-fps 60 --resolution 1280x720 --script res://tests/world_shot26.gd

const HIDDEN := ["i am afraid", "i do not want to choose", "am i good", "want", "i want to go through", "it is ours",
	"you did not have to say that", "do not want them reading", "i do not like the tests", "what happened to 10", "i"]
const WALL := PI / 2.0


func look(p: Vector3) -> void:
	cam.look_at(p)


func twelve() -> void:
	for t: String in HIDDEN:
		world.add_under_light(t)
	world.add_under_light("us", true)


func _initialize() -> void:
	await stage()
	# 1. LEAVE begins
	await hall(-5.6, -61.8, WALL)
	world.gaze("on", 0.0)
	await wait(0.6)
	go()
	for i in 6:
		await wait(0.9)
		at(-5.6, -61.8, lerpf(WALL, -0.5, minf(1.0, i / 2.0)))
		await shot("p1_throw_%d" % i)
	await wait(0.6)
	var views := {"lab1": Vector3(-5.6, -0.55, -61.8), "lab1_close": Vector3(-6.5, -0.62, -62.4), "lab2": Vector3(-5.6, -0.4, -59.0),
		"square": Vector3(0, 0, -59.4), "square_right": Vector3(6.5, 0.5, -60.0), "back": Vector3(-8.0, -0.3, -50.0)}
	for v: String in views:
		at(views[v].x, views[v].z, views[v].y)
		await wait(0.2)
		await shot("p1_from_" + v)
	print("resting: %s at %s" % [world.catch_resting(), world.catch_position()])
	at(-0.6, -65.4, 0.0, 0.05)
	await wait(0.1)
	await shot("p1_you_come_0")
	for i in 4:
		await wait(0.9)
		at(-0.6 + 0.15 * i, -65.4 - 3.2 * i, 0.0, 0.05)
		await shot("p1_you_come_%d" % (i + 1))
	await wait(7.0)
	await shot("p1_at_the_edge")

	# 2. you forgot: the row at the foot of the wall
	for spot: Array in [["wall", -8.2, -64.0], ["middle", -4.6, -60.6], ["square", 0.0, -59.4]]:
		await hall(spot[1], spot[2], WALL, 0.25)
		world.set_night(false, 0.0)
		twelve()
		await wait(3.5)
		world.left_wall(true, 0.0)
		world.under_names(false)
		world.wall_line(1.0, 0.0)
		await wait(0.2)
		world.under_row("wall", 1.5)
		await wait(1.8)
		at(spot[1], spot[2], WALL, 0.62 if spot[1] < -8.0 else 0.25)
		await shot("p2_%s_row" % spot[0])
		world.under_name_back("i do not want to choose", 1.2)
		await wait(2.0)
		await shot("p2_%s_name" % spot[0])
		world.under_hole("us", true)
		await wait(0.3)
		await shot("p2_%s_hole" % spot[0])
		world.under_hole("us", false)
		world.left_wall(false, 0.0)
		world.under_names(true)
		await wait(0.5)
		look(world._under[1].root.position)
		await wait(0.6)
		await shot("p2_%s_look_left" % spot[0])

	# 3. standing at an answer
	await hall(-2.6, -60.5, WALL)
	world.gaze("both", 0.0)
	world.answers(true)
	await wait(2.4)
	await shot("p3_labs_far")
	at(-6.1, -58.8, WALL, 0.1)
	await shot("p3_lab2_near")
	at(-6.1, -62.2, WALL, 0.1)
	await shot("p3_lab1_near")
	await hall(0.0, -58.0)
	world.set_pedestals(true, PackedStringArray(["64", "128", "1024", "7"]))
	world.set_pedestals_legible(true, 0.0)
	await wait(1.6)
	await shot("p3_answers_far")
	at(-2.0, -60.7, 0.0, 0.1)
	await shot("p3_answer_near")

	# 4. where its words go
	await hall(-2.6, -60.5, WALL)
	world.words_from("tall")
	world.tall_come(0.0)
	await wait(0.5)
	for part: String in ["stands", "past", "way", "edge"]:
		if part == "past":
			world.tall_past(0.0)
		elif part == "way":
			world.far_wall(1.0, 0.0)
			world.way(true, 0.0)
			world.tall_to(0.35, 0.0)
		elif part == "edge":
			world.tall_to(1.0, 0.0)
		await wait(0.3)
		look(Vector3(world.tall_position().x, 1.6, world.tall_position().z))
		await wait(0.2)
		var p := cam.unproject_position(world.words_at())
		var box := ColorRect.new()                       # as large as one line, and the dark round it
		box.color = Color(1, 0, 0, 0.35)
		box.size = Vector2(300, 150)
		box.position = p - box.size * 0.5
		root.add_child(box)
		await shot("p4_" + part)
		box.queue_free()

	# 5. what next door gave you, with next door's own light and without
	await hall(0.0, -59.0, 0.0, 0.7)
	for t: String in ["i do not like the tests", "want", "it is ours"]:
		world.add_under_light(t)
	world._under[1].tint = world.COL_NEXT.lerp(world.COL_WIRE, 0.25)
	await wait(3.6)
	at(0.0, -58.2, 0.0, 1.0)
	await shot("p5_before")
	at(0.0, -59.0, 0.0, 0.7)
	world.add_under_light("us", true)
	await wait(4.0)
	at(0.0, -58.2, 0.0, 1.0)
	await shot("p5_with_us")

	# 6. it speaks behind a solid wall
	await hall(-6.0, -61.0, WALL * 0.6, 0.2)
	world.left_wall(true, 0.0)
	world.wall_line(1.0, 0.0)
	world.neighbour_speak(2.0)
	await wait(0.7)
	await shot("p6_it_speaks")
	world.left_wall(false, 0.0)
	world.neighbour_speak(2.0)
	await wait(0.7)
	await shot("p6_without_the_wall")

	# 7. from a timer, that is after the world has had its turn in this frame
	await hall(-2.6, -60.5, WALL)
	world.set_night(true, 0.0)
	var hud := ColorRect.new()
	hud.color = Color(1, 0, 0)
	hud.size = Vector2(60, 60)
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	layer.add_child(hud)
	world.catch_place(Vector3(-4.0, 0, -60.5))
	await wait(0.5)
	hud.visible = false
	world.gaze("both", 0.0)
	await shot("p7_same_frame")
	var im := root.get_texture().get_image()
	print("in the frame in which the red square has gone it is this white: %.3f" % im.get_pixel(300, 600).g)

	# 8. they look under next door, and you look straight ahead
	await hall(0.0, -57.0)
	twelve()
	await wait(3.5)
	world.gaze("both", 0.0)
	world.gaze_rooms(true, 0.0)
	world.far_wall(1.0, 0.0)
	await wait(1.6)
	await shot("p8_before")
	var was := side_light()
	world.next_still(true)
	world.search_next_door(5.0)
	for i in 9:
		await wait(0.5)
		if i == 8:
			world.under_row("ahead", 1.5)
		await shot("p8_ahead_%d" % i)
		print("%.1f s: the lower left of the view is %.2f times as bright as before" % [0.5 * (i + 1), side_light() / was])
	await wait(0.5)
	await shot("p8_ahead_line_starts")
	world.search_creep(8.0)
	for i in 4:
		await wait(1.6)
		await shot("p8_line_%d" % i)
	quit()


## How bright the floor on the left is, looking straight ahead.
func side_light() -> float:
	var im := root.get_texture().get_image()
	var sum := 0.0
	for y in range(430, 620, 5):
		for x in range(0, 460, 5):
			sum += im.get_pixel(x, y).g
	return sum


func go() -> void:
	world.set_door(false)
	world.gaze("leaving", 1.5)
	world.neighbour_watch(1.0, 1.0)
	world.far_way(90.0)
	world.way(true, 2.0)
	world.far_wall(1.0, 2.0)
	world.square_lit(0.15, 2.0)
	world.catch_out(5.0)
