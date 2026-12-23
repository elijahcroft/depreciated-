extends "res://tests/hud_shot19.gd"
# What is behind the panel while the list runs through it: a big bright word, the white morning
# and the tall light must not make it hard to read. The same for a box, for next door's older lines
# on a sign, for the sheet, and for the row of lights under the floor. An empty or folded panel is as light as before.

var behind: Control
var kind := ""


func run() -> void:
	behind = Control.new()
	root.add_child(behind)
	root.move_child(behind, back.get_index() + 1)
	behind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	behind.draw.connect(_draw_behind)
	for layout: String in ["corner", "one", "classic"]:
		await through(layout)
	await signs()
	await the_row()
	for layout: String in ["corner", "one", "classic"]:
		for what: String in ["word", "tall", "morning"]:
			await whole_list(layout, what)
			await few_lines(layout, what)


func put(what: String) -> void:
	kind = what
	hall("world11_30_morning_a" if what == "morning" else "world11_01_night")
	if what in ["black", "white"]:
		back.texture = null
	behind.queue_redraw()


func _draw_behind() -> void:
	var size := behind.size
	if kind in ["black", "white"]:
		behind.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if kind == "black" else Color.WHITE)
	elif kind == "word":
		# as big and as bright as the words in the hall get, right behind the list
		var font := ThemeDB.fallback_font
		for at: Vector2 in [Vector2(560, 190), Vector2(820, 470)]:
			behind.draw_string(font, at, T("344.1a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 260, Color.WHITE)
	elif kind == "sign":
		behind.draw_string(ThemeDB.fallback_font, Vector2(560, 215), T("230.2").left(5), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("#8fb6cc"))
	elif kind == "tall":
		for x: float in [640.0, 900.0]:
			for ring in 24:
				var r := 150.0 - ring * 6.0
				behind.draw_colored_polygon(oval(Vector2(x, 260.0), Vector2(r, r * 2.0)), Color(1.0, 0.95, 0.6, 0.12))


func oval(at: Vector2, r: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 48:
		points.append(at + Vector2.from_angle(TAU * i / 48.0) * r)
	return points


## The inside of the panel as it is on the screen.
func inside(image: Image, box := Rect2()) -> Image:
	var panel: Control = hud._trace if hud._layout == "classic" else hud._panel
	var k := image.get_size().x / hud._hud.size.x as float
	var r := (box if box.has_area() else panel.get_global_rect()).grow(-3.0)
	return image.get_region(Rect2i(Rect2(r.position * k, r.size * k)))


## How much of a white world comes through the panel, 0 to 1. Time stands still for it.
func comes_through(box := Rect2()) -> float:
	var was: float = Engine.time_scale
	Engine.time_scale = 0.0
	put("black")
	await frames(2)
	var dark := inside(await picture(), box)
	put("white")
	await frames(2)
	var light := inside(await picture(), box)
	Engine.time_scale = was
	return dark.compute_image_metrics(light, false)["max"] / 255.0


func through(layout: String) -> void:
	fresh(layout)
	await wait(1.5)
	var seen_through := {}
	seen_through["empty"] = await comes_through()
	check("%s: nothing is added when there is nothing to read" % layout, hud._solid == 0.0)
	hud.trace_add(many(9, 2)[0].text, "ok")
	await wait(0.8)
	seen_through["a line"] = await comes_through()
	if layout == "corner":
		await wait(7.0)
		seen_through["folded"] = await comes_through()
		check("nor when it is folded", hud._solid == 0.0)
	hud.choose(T("341.1a"), T("341.2a"), 30.0)
	await wait(0.9)
	seen_through["the box"] = await comes_through(hud._choice_rect() if hud._choice_root.visible else Rect2())
	hud.cancel_choice()
	hud.gaps_light(0.35, many(40, 12))
	await wait(0.6)
	seen_through["the whole list"] = await comes_through()
	while not hud._run.is_empty():
		await process_frame
	var steps := []
	for i in 400:
		steps.append(hud._solid)
		await process_frame
	var even := true
	for i in range(1, steps.size()):
		even = even and steps[i] <= steps[i - 1] and steps[i - 1] - steps[i] < 0.25
	if layout == "corner":
		check("%s: it fades out: %s" % [layout, steps.slice(0, 40)], even and steps[0] > 0.7 and steps[-1] == 0.0)
	hud.trace_run(many(24, 4), 0.6)
	await wait(1.2)
	seen_through["a few lines"] = await comes_through()
	hud.cut("")
	hud.reply([T("230.4a"), T("230.4b")])
	await wait(0.8)
	seen_through["the reply box"] = await comes_through(hud._choice_rect())
	hud.cancel_choice()
	print("%s: a white world comes through: %s" % [layout, seen_through])
	for name: String in seen_through:
		if name in ["empty", "folded"]:
			# the hall is darker towards the edges of the screen, so less than its half comes through there
			check("%s: %s, as light as before" % [layout, name], seen_through[name] > 0.19)
		else:
			check("%s: nothing behind %s" % [layout, name], seen_through[name] <= 0.06)
	hud.trace_run(many(24, 4), 0.0)
	check("%s: at once when it takes no time" % layout, hud._solid > 0.9)
	hud.reset()
	check("%s: reset" % layout, hud._solid == 0.0)


## Next door's older lines on a sign on the wall, and the box low enough to leave the sheet alone.
func signs() -> void:
	fresh()
	hud._door_halo_old.self_modulate.a = 0.0
	for after in [false, true]:
		put("sign")
		hud.neighbour_at(Vector2(520, 270), true)
		for id: String in ["201.9", "201.11", "201.12"]:
			hud.neighbour_say(T(id), 1.2)
			await wait(1.3)
		await wait(0.6)
		await shot("back_sign_" + ("after" if after else "before"))
		hud.reset()
		fresh()
		hud._door_halo_old.self_modulate.a = 1.0

	kind = ""
	behind.queue_redraw()
	hud.neighbour_at(Vector2(200, 200), true)
	for low in [false, true]:
		var image := Image.load_from_file("res://tests/out/full_stay/256_reply_230-8.png")
		image.fill_rect(Rect2i(24, 415, 310, 125), Color(0.012, 0.018, 0.026))
		back.texture = ImageTexture.create_from_image(image)
		hud.reply_low(low)
		hud.reply([T("230.4a"), T("230.4b")])
		await wait(0.8)
		var r: Rect2 = hud._choice_rect()
		var there: Rect2 = hud._choice_panel.get_global_rect()
		check("the box is where the others think it is: %s %s" % [r, there], absf(r.end.y - there.end.y) < 1.0 and absf(r.position.y - there.position.y) < 1.0)
		if low:
			check("under the last line of the sheet: %s" % r, r.position.y >= 575.0 and r.end.y <= hud._hud.size.y - 20.0)
		await shot("back_reply_" + ("low" if low else "usual"))
		hud.pick(0)
		await wait(0.1)
		check("it goes where it stood", is_equal_approx(hud._choice_rect().position.y, r.position.y))
		await wait(1.0)
	hud.cut("")
	hud.reply([T("230.4a"), T("230.4b")])
	await wait(0.8)
	check("after a cut it is where it was: %s" % hud._choice_rect(), hud._choice_rect().position.y < 560.0)
	hud.cancel_choice()


## The row of lights under the floor, seen from above it: next door's words are below it, however many there are.
func the_row() -> void:
	# the real picture, without the words that were in it
	var image := Image.load_from_file("res://tests/out/w7_again/008_292-13.png")
	image.fill_rect(Rect2i(700, 330, 345, 130), Color(0.012, 0.018, 0.026))
	for on in [false, true]:
		fresh()
		kind = ""
		behind.queue_redraw()
		back.texture = ImageTexture.create_from_image(image)
		var strip := Rect2(247, 172, 790, 0).grow(56.0) if on else Rect2()
		var worst := INF
		for id: String in ["292.3", "292.4", "292.5"]:
			hud.neighbour_say(T(id), 1.4)
			for i in 90:
				hud.neighbour_at(Vector2(560, 150), true)
				hud.keep_clear(strip)
				await process_frame
				for line: Dictionary in hud._door_lines:
					if on and line.label.modulate.a * hud._place_lit > 0.04:
						worst = minf(worst, line.label.global_position.y - strip.end.y)
		if on:
			check("always below the row: %.1f" % worst, worst >= 0.0 and worst < INF)
		await shot("back_row_" + ("clear" if on else "before"))
		if on:
			# the word under the light is as bright as without anything said
			var with := (await picture())
			hud._clear_door()
			await frames(2)
			var k := with.get_size().x / hud._hud.size.x as float
			var part := Rect2i(Rect2(Vector2(370, 195) * k, Vector2(385, 34) * k))
			var dimmed := differ(with.get_region(part), (await picture()).get_region(part))
			check("the word under the light is not dimmed: %d" % dimmed, dimmed <= 12.0)
			for id: String in ["292.3", "292.4", "292.5"]:
				hud.neighbour_say(T(id), 0.2)
				await wait(0.4)
		if on:
			hud.reply([T("292.7")])
			await wait(0.8)
			await shot("back_row_clear_reply")
			hud.pick(0)
			await wait(1.0)
	# with room above it, they stand where they belong
	fresh()
	for i in 90:
		if i == 0:
			hud.neighbour_say(T("292.5"), 3.0)
		hud.neighbour_at(Vector2(400, 150), true)
		hud.keep_clear(Rect2(200, 420, 800, 100))
		await process_frame
	check("above it when there is room", hud._door_lines[0].label.global_position.y < 200.0)
	# from points in the world: the same places as the camera has them
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.global_position = Vector3(0, 1.6, 0)
	camera.rotation = Vector3(-0.8, 0.3, 0)
	await process_frame
	var points := [Vector3(-2, -0.4, -2.2), Vector3(1, -0.4, -2.4), Vector3(0, 0, 8)]
	hud.keep_clear_from(camera, points)
	var k: float = hud._hud.size.x / root.get_visible_rect().size.x
	var right := Rect2(camera.unproject_position(points[0]) * k, Vector2.ZERO).expand(camera.unproject_position(points[1]) * k).grow(56.0).intersection(Rect2(Vector2.ZERO, hud._hud.size))
	check("round the points: %s %s" % [hud._clear, right], hud._clear.position.distance_to(right.position) < 1.0 and hud._clear.end.distance_to(right.end) < 1.0)
	hud.keep_clear_from(camera, [points[2]])
	check("behind you: nothing", not hud._clear.has_area())
	hud.keep_clear_from(camera, points)
	hud.cut("")
	check("a cut ends it", not hud._clear.has_area())
	camera.queue_free()
	await frames(2)


func whole_list(layout: String, what: String) -> void:
	fresh(layout)
	put(what)
	for i in 5:
		hud.trace_add(many(9, 2)[i].text, "ok")
	await wait(1.0)
	var tag := "%s%s" % [what, "" if layout == "corner" else "_" + layout]
	hud.gaps_light(0.35, many(40, 12))
	if what == "word":
		await wait(0.08)
		await shot("back_gaps_opening_" + tag)
	await wait(1.6)
	await shot("back_gaps_" + tag)
	while not hud._run.is_empty():
		await process_frame
	if what == "word":
		await wait(0.1)
		await shot("back_gaps_closing_" + tag)
		await wait(2.0)
		await shot("back_gaps_closed_" + tag)


func few_lines(layout: String, what: String) -> void:
	fresh(layout)
	put(what)
	hud.third_key("next door")
	hud.set_watch(0.7, 0.0)
	await wait(1.0)
	var tag := "%s%s" % [what, "" if layout == "corner" else "_" + layout]
	hud.trace_run(many(24, 4), 0.8)
	await wait(1.4)
	await shot("back_run_" + tag)
	hud.box_until_said([T("341.1a"), null, T("341.1c")], 6.0, func() -> void: pass)
	await wait(0.8)
	await shot("back_run_box_" + tag)
	hud.pick(0)
	await wait(0.3)
	put("")
