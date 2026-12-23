extends "res://tests/world_stage19.gd"
## Exact and white, against yellow and too far: what next door turns into, and how it throws.
## docs/PART15_BUILD.md, a.4, scenes 1, 2, 5, 7, 8 and 9.
##   --fixed-fps 60 --resolution 1280x720 --script res://tests/world_shot21.gd


func _initialize() -> void:
	await stage()
	# 1: the only light there is
	await hall(-3.0, -59.0, PI * 0.4)
	world.left_wall(true)
	world.set_night(true, 0.0)
	world.wall_line(1.0, 0.0)
	await wait(0.3)
	await shot("s1_line")
	at(-8.6, -62.6, PI * 0.42, 0.5)
	await wait(0.3)
	await shot("s1_line_near")
	# 2 and 9: the same throw three times, and where the light is every quarter of a second
	for how: String in ["", "far", "exact", "back"]:
		await hall(0.0, -55.5, 0.3, 0.28)
		if how == "exact":
			world.next_white(true)
		world.catch_roll(Vector3(-1.0, 0, -60.0), 5.0 if how == "back" else 2.4, how)
		var path := PackedStringArray()
		var picture: Image = null
		for i in 21 if how == "back" else 13:
			await RenderingServer.frame_post_draw
			var now := root.get_texture().get_image()
			now.convert(Image.FORMAT_RGB8)
			if picture == null:
				picture = now
			else:
				lighten(picture, now)
			path.append("%.1f,%.1f" % [world.catch_position().x, world.catch_position().z])
			await wait(0.2 if how != "back" else 0.25)
		picture.save_png(DIR + "s9_throw_%s.png" % (how if how != "" else "usual"))
		print("%-6s %s" % [how, " ".join(path)])
	await hall(0.0, -55.5, 0.3, 0.28)
	world.catch_roll(Vector3(-1.0, 0, -60.0), 5.0, "back")
	var n := 0
	for t: float in [1.0, 1.6, 1.0, 0.6, 1.0]:
		await wait(t)
		n += 1
		await shot("s9_back_%d" % n)
	# 5: it lies on the floor
	await hall(-2.6, -60.5, PI * 0.5)
	world.set_night(true, 0.0)
	world.catch_roll(Vector3(-4.6, 0, -59.0), 0.0)
	world.neighbour_lies(true, 0.0)
	await wait(0.4)
	await shot("s5_lies")
	# 7, LAB 1: it is made one of the others
	await hall(-4.6, -61.5, PI * 0.42)
	world.neighbour_flare(1.0, true)
	await wait(1.4)
	await shot("s7_white_0")
	world.next_still(true)
	world.next_white(true, 3.0)
	for i in 4:
		await wait(0.72)
		await shot("s7_white_%d" % (i + 1))
	world.next_middle(1.2)
	await wait(1.6)
	await shot("s7_white_5_middle")
	world.next_marks(false)
	world.catch_place(Vector3(-5.5, 0, -60.5), true)
	at(-1.0, -57.0, PI * 0.33, 0.12)
	await wait(0.4)
	await shot("s8_next_door_forgot")
	world.next_white(false)
	await wait(0.4)
	await shot("s9_yellow_again")
	# 7, LAB 2: the hall goes, and in one frame it is back
	await hall(-2.6, -60.5, PI * 0.5)
	hide_some()
	world.answers(true)
	await wait(2.5)
	world.gaze("on")
	world.gaze_press(1.0, 2.0)
	world.hold_words(PackedStringArray(["next", "door"]))
	await wait(2.0)
	world.hold_word_set(0, 0.5)
	world.hall_undraw(2.0)
	await wait(1.3)
	await shot("s7_you_1")
	await wait(1.0)
	at(-2.6, -60.5, PI * 0.5, 1.15)
	await wait(0.2)
	await shot("s7_you_2")
	world.hold_words(PackedStringArray())
	world.gaze("away", 0.0)
	world.hall_whole()
	world.left_wall(true)
	world.under_names(false)
	at(-1.0, -57.0, PI * 0.33, 0.25)
	await shot("s8_you_forgot_first_frame")
	await wait(1.0)
	await shot("s8_you_forgot")
	at(-1.0, -57.0, PI * 0.33, 1.15)
	await wait(0.4)
	await shot("s8_you_forgot_down")
	quit()


## Every place it was at, in one picture.
func lighten(all: Image, one: Image) -> void:
	var a := all.get_data()
	var b := one.get_data()
	for i in a.size():
		if b[i] > a[i]:
			a[i] = b[i]
	all.set_data(all.get_width(), all.get_height(), false, Image.FORMAT_RGB8, a)
