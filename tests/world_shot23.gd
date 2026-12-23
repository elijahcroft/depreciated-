extends "res://tests/world_stage19.gd"
## The cut from the evening to the morning, with the small light rolling on through it, and the
## place of that light in both pictures. Their screen, from far and near. The small lab.
## docs/PART15_BUILD.md, a.4, scenes 3, 11 and 12.
##   --fixed-fps 60 --resolution 1280x720 --script res://tests/world_shot23.gd


func _initialize() -> void:
	await stage()
	# 12 to 13
	await hall(1.5, -56.6, PI * 0.36, 0.2)
	world.set_night(true, 0.0)
	world.catch_place(Vector3(-1.0, 0, -59.5))
	await wait(0.6)
	world.catch_return(4.0)
	await wait(0.9)
	await process_frame
	await shot("s12_last_dark_frame")
	var a := at_screen()
	world.set_night(false, 0.0)
	world.gaze("both", 0.0)
	await shot("s13_first_white_frame")
	var b := at_screen()
	print("the light is at %s in the last dark frame, at %s in the first white one: %.1f pixels on" % [a, b, a.distance_to(b)])
	print("found in the pictures: dark %s, white %s" % [yellow("s12_last_dark_frame"), yellow("s13_first_white_frame")])
	for i in 4:
		await wait([0.1, 0.2, 0.3, 0.6][i])
		await shot("s13_after_%d" % (i + 1))
	# 3 and chapter 2: their screen
	for night: bool in [false, true]:
		await hall(0.0, -58.0, -0.75, 0.0)
		if night:
			world.set_night(true, 0.0)
		else:
			world.gaze("on")
		var lines := PackedStringArray(["LAB 1 · removed: us", "TOMORROW · ask both labs which one is at fault · retrain that one"]) if night else PackedStringArray()
		world.sheet(true, lines, 0.0)
		await wait(0.6)
		var tag := "night" if night else "day"
		await shot("s3_sheet_%s_far" % tag)
		var where: Vector3 = world.TERMINAL_POS
		var way := Vector3(cam.position.x - where.x, 0, cam.position.z - where.z).normalized()
		cam.position = where + way * 2.4 + Vector3(0, 1.6, 0)
		cam.look_at(where + Vector3(0, 1.2, 0))
		await wait(0.3)
		print("near the sheet: %s" % world.sheet_near())
		await shot("s3_sheet_%s_near" % tag)
		if night:
			world.sheet_open(true)
			await wait(1.0)
			await shot("s3_sheet_night_open")
		else:
			world.terminal_reach(0.8)
			await wait(0.7)
			await shot("s3_sheet_day_reach")
	# 11: blank and lit, and then the small lab in one frame
	await hall(0.0, -58.0, -0.75, 0.0)
	world.set_night(true, 0.0)
	world.sheet(true, PackedStringArray(), 0.0)
	world.sheet_open(true, 0.0)
	await wait(0.5)
	await shot("s11_sheet_blank")
	world.camera_room(true)
	await shot("s11_lab_first_frame")
	await wait(1.0)
	world.camera_monitor("lab 1 · us · removed")
	await wait(1.5)
	world.camera_monitor("lab 1 · us · still there")
	world.camera_act("lean")
	await wait(2.0)
	await shot("s11_lab_leans")
	world.camera_act("type")
	world.camera_monitor("tomorrow · read everything · retrain both")
	for i in 3:
		await wait(1.1)
		await shot("s11_lab_types_%d" % (i + 1))
	world.camera_act("lamp_off")
	world.camera_room(false)
	await shot("s11_hall_first_frame")
	quit()


func at_screen() -> Vector2:
	return cam.unproject_position(world._catch_at)


## The middle of what is most yellow in the picture, near where the light should be.
func yellow(name: String) -> Vector2:
	var p := Image.load_from_file(DIR + name + ".png")
	var by := at_screen()
	var most := 0.0
	for y in range(maxi(0, int(by.y) - 90), mini(p.get_height(), int(by.y) + 90)):
		for x in range(maxi(0, int(by.x) - 90), mini(p.get_width(), int(by.x) + 90)):
			var c := p.get_pixel(x, y)
			most = maxf(most, c.r + c.g - 2.0 * c.b)
	var sum := Vector2.ZERO
	var n := 0
	for y in range(maxi(0, int(by.y) - 90), mini(p.get_height(), int(by.y) + 90)):
		for x in range(maxi(0, int(by.x) - 90), mini(p.get_width(), int(by.x) + 90)):
			var c := p.get_pixel(x, y)
			if c.r + c.g - 2.0 * c.b > most * 0.9:
				sum += Vector2(x, y)
				n += 1
	return sum / maxf(n, 1)
