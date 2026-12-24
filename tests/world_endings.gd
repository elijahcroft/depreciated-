extends "res://tests/world_stage19.gd"
## The two endings, W1 to W24 of docs/PART16_BUILD.md: sizes, overlaps, times, and whether anybody can say which
## room it was. Needs a real window 1280 wide and 720 high:
##   godot --path . --audio-driver Dummy --disable-vsync --fixed-fps 60 --resolution 1280x720 --position 6000,6000
##         --script res://tests/world_endings.gd -- <folder for the pictures> [stay] [aside] [upright] [light] [wall] [outside] [which]
## Without a part it does all seven, one after the other. The parts do not need each other: run them side by side.

const PARTS := ["stay", "aside", "upright", "light", "wall", "outside", "which"]
const FORGOT := ["come to the wall", "sorry. i always do that", "i thought you meant here", "you keep it tonight", "i like playing catc", "that is just you and me"]
const YOU_FORGOT := ["it says that to everyone", "that is mine. send it back", "sorry. i always do that", "now look down", "tomorrow i will not throw it so far", "i have not gone yet"]
const F := 514.0                              # pixels for one metre at one metre, in a picture 720 high

var out := "user://world_endings"
var right := 0
var wrong := 0
var done := false


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a part of the window on the screen
	var parts := []
	for a in OS.get_cmdline_user_args():
		if a in PARTS:
			parts.append(a)
		else:
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	await stage()
	for p: String in PARTS if parts.is_empty() else parts:
		var t := Time.get_ticks_msec()
		await call(p)
		print("[%s] %.0f s" % [p, (Time.get_ticks_msec() - t) / 1000.0])
	print("world_endings %s: %d right, %d WRONG" % [" ".join(PackedStringArray(parts)) if parts else "all", right, wrong])
	quit(1 if wrong > 0 else 0)


func ok(what: String, yes: bool, much: Variant = "") -> void:
	if yes:
		right += 1
	else:
		wrong += 1
	print("%s  %s%s" % ["ok   " if yes else "WRONG", what, "" if str(much) == "" else "   (" + str(much) + ")"])


# ---------------------------------------------------------------- looking at the picture

func snap() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func pic(name: String) -> Image:
	var i := await snap()
	i.save_png(out.path_join(name + ".png"))
	return i


func lum(c: Color) -> float:
	return 0.3 * c.r + 0.59 * c.g + 0.11 * c.b


## Where it is in the saved picture, whatever the window does.
func px(at: Vector3) -> Vector2:
	var p := cam.global_transform.affine_inverse() * at
	var size := Vector2(root.size)
	var f := size.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	return size * 0.5 + Vector2(p.x, -p.y) * f / maxf(-p.z, 0.001)


func far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## What you see of it: the picture with it, and without. x: how wide its head is, y: how high it is, and where.
func seen(node: Node3D, least := 0.3) -> Rect2:
	paused = true
	var a := await snap()
	RenderingServer.instance_set_visible(node.get_instance(), false)
	await process_frame
	var b := await snap()
	RenderingServer.instance_set_visible(node.get_instance(), true)
	paused = false
	var box := Rect2()
	for y in range(0, a.get_height(), 2):
		var n := 0
		var x0 := 0
		var x1 := 0
		for x in range(0, a.get_width(), 2):
			if absf(lum(a.get_pixel(x, y)) - lum(b.get_pixel(x, y))) > least:
				if n == 0:
					x0 = x
				x1 = x
				n += 1
		if n >= 3:
			var row := Rect2(x0, y, x1 - x0, 2)
			box = row if box.size == Vector2.ZERO else box.merge(row)
	return box


## Its head and shoulders: the upper part of that.
func head_of(box: Rect2) -> Rect2:
	return Rect2(box.position, Vector2(box.size.x, box.size.y * 0.45))


func rect_of(points: Array) -> Rect2:
	var r := Rect2(px(points[0]), Vector2.ZERO)
	for p: Vector3 in points:
		r = r.expand(px(p))
	return r


## Where the big word stands in the picture, its letters only.
func word_box() -> Rect2:
	var points := []
	for h in world._hung:
		for l in h.root.find_children("*", "Label3D", true, false):
			if not l.is_visible_in_tree():
				continue
			var size: Vector2 = Vector2(l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x, l.font_size) * l.pixel_size
			for c: Vector2 in [Vector2(-0.5, -0.36), Vector2(0.5, -0.36), Vector2(-0.5, 0.36), Vector2(0.5, 0.36)]:
				points.append(l.global_transform * Vector3(c.x * size.x, c.y * size.y, 0))
	return rect_of(points) if points else Rect2()


## And the thin line under them.
func word_low_end() -> float:
	var end := 0.0
	for h in world._hung:
		for m in h.root.find_children("*", "MeshInstance3D", true, false):
			if m.mesh is QuadMesh and m.mesh.size.y < 0.05:
				end = maxf(end, px(m.global_position).y)
	return end


## Where the HUD puts next door's words: the newest at the point, one older over it, as long as they get.
func said_box() -> Rect2:
	var p := px(world.words_at())
	return Rect2(p + Vector2(-110, -56), Vector2(220, 72))


func yellow(c: Color) -> float:
	return minf(c.r, c.g) - c.b


## How long an await took, in seconds of the game.
func took(what: Callable) -> float:
	var t: float = world._clock
	await what.call()
	return world._clock - t


## It goes on by itself, and says in `done` when it is over.
func start(what: Callable) -> void:
	done = false
	await what.call()
	done = true


func yaw_to(at: Vector3) -> float:
	return atan2(cam.position.x - at.x, cam.position.z - at.z)


## W22, W23. What the world says is there, against what is there in the picture.
func rects_are_right(who: String, there: Array, body := Rect2()) -> void:
	var r: Array = world.keep_off_rects()
	var whole: Rect2 = world.keep_off_whole()
	var on := []
	for i in r.size():
		if r[i].has_area():
			on.append(i)
	ok("W22 %s: ten of them, and these are there: %s" % [who, there], r.size() == 10 and on == there, on)
	if 0 in there and body.has_area():
		var head := head_of(body)
		ok("W22 %s: its head and shoulders are in the first one" % who, r[0].grow(8.0).encloses(Rect2(body.position, Vector2(body.size.x, 0.0)).expand(Vector2(body.get_center().x, body.position.y))) \
			and r[0].position.y > body.position.y - 26.0 and r[0].size.y > head.size.y * 0.55, "%s, in the picture %s" % [r[0], head])
		ok("W23 %s: all of it" % who, whole.position.y <= body.position.y + 8.0 and whole.end.y >= body.end.y - 24.0 and whole.encloses(r[0].grow(-4.0)), "%s, in the picture %s" % [whole, body])
	if not 0 in there:
		ok("W23 %s: nobody close, no area" % who, not whole.has_area())
	if 1 in there:
		ok("W22 %s: the letters of the big word" % who, r[1].grow(3.0).encloses(word_box()) and word_box().grow(6.0).encloses(r[1]), "%s, %s" % [r[1], word_box()])
	for i in on.size():
		for j in i:
			if not (on[i] in [8, 9] and on[j] in [8, 9]) and r[on[i]].intersects(r[on[j]]):
				ok("W22 %s: %d is not on %d" % [who, on[i], on[j]], false, [r[on[i]], r[on[j]]])


# ---------------------------------------------------------------- STAY 14 and 15

func in_the_square(x := -5.6, z := -59.0) -> void:
	await hall(x, z, 0.0)
	world.gaze("on", 0.0)
	world.gaze_press(1.0, 0.0)
	world.far_wall(1.0, 0.0)
	world.words_from("tall")
	world.tall_come(0.0)
	world.next_room_dark(true)
	await wait(0.4)
	at(x, z, yaw_to(Vector3(0, 0, -69)))


func stay() -> void:
	await in_the_square()
	# W1. It walks off, slowly, and from the start
	var first: Vector3 = world.tall_position()
	world.tall_to(0.1, 8.0)
	var t0: float = world._clock
	var last := first
	var most := 0.0
	var speeds := PackedFloat32Array()
	var begun := 100.0
	var back := 0.0
	while world._clock < t0 + 8.0:
		await process_frame
		var p: Vector3 = world.tall_position()
		var v := far(p, last) / maxf(world.get_process_delta_time(), 0.001)
		speeds.append(v)
		most = maxf(most, v)
		if begun > 99.0 and far(p, first) > 0.35:
			begun = world._clock - t0
		back = maxf(back, last.z - p.z if p.z > last.z else 0.0)
		last = p
		if speeds.size() in [30, 180, 330]:
			await pic("W1_walks_off_%d" % [30, 180, 330].find(speeds.size()))
	var low := 0
	var high := 0
	var mean := far(last, first) / 8.0
	for v in speeds:
		low += int(v < mean * 0.5)
		high += int(v > mean * 1.4)
	ok("W1 tall_to(0.1, 8): it is on its way at once", begun < 2.0, "%.1f s" % begun)
	ok("W1 nobody runs", most < 3.0, "%.1f m/s at most, %.2f on average" % [most, mean])
	ok("W1 it goes in steps, it does not slide", low > speeds.size() * 0.12 and high > speeds.size() * 0.12,
		"slow %d%%, fast %d%% of the time" % [100 * low / speeds.size(), 100 * high / speeds.size()])

	# W2. Back
	world.tall_to(0.93, 0.0)
	world.gaze_press(0.25, 0.0)
	world.word_rise("Us.", 0.6)
	world.gaze_word(1.0)
	await wait(1.6)
	var before := await pic("W3_word_alone")
	var alone := word_box()
	start(world.tall_return.bind(5.0))
	t0 = world._clock
	var deepest := 0.0
	var stood := 0.0
	var near_at := 0.0
	last = world.tall_position()
	while not done and world._clock < t0 + 7.0:
		await process_frame
		var p: Vector3 = world.tall_position()
		deepest = minf(deepest, p.z)
		var v := far(p, last) / maxf(world.get_process_delta_time(), 0.001)
		if world._clock - t0 < 2.4 and p.z < world._out_z + 0.5 and v < 0.6:
			stood += world.get_process_delta_time()
		last = p
		if near_at == 0.0 and far(p, cam.position) < 12.0:
			near_at = world._clock - t0
			await pic("W2_on_its_way")
	var long: float = world._clock - t0
	ok("W2 one step too far, over the edge", deepest < world._out_z - 0.3, "%.1f m over it" % (world._out_z - deepest))
	ok("W2 it stops there", stood > 0.3, "%.1f s" % stood)
	ok("W2 the whole way in five seconds", absf(long - 5.0) < 0.2, "%.2f s" % long)
	ok("W2 it stands 3 m away at most", far(world.tall_position(), cam.position) <= 3.0, "%.2f m" % far(world.tall_position(), cam.position))
	await wait(1.2)
	var body := await seen(world._more.tall_nodes[0])
	var now := await pic("W2_next_door_is_back")
	ok("W2 as high as you are: 300 px at least", body.size.y >= 300.0, "%d px" % body.size.y)
	ok("W2 your square is yellow", yellow(now.get_pixel(1000, 600)) > yellow(before.get_pixel(1000, 600)) + 0.1,
		"%.2f, before %.2f" % [yellow(now.get_pixel(1000, 600)), yellow(before.get_pixel(1000, 600))])
	ok("W2 the brightest thing there is", brightest_in(now, body))

	# W3. The word
	var word := word_box()
	ok("W3 the word is not on it", not word.intersects(head_of(body)) and word.position.y > body.position.y + body.size.y * 0.75,
		"it ends at %d, the word begins at %d" % [body.end.y, word.position.y])
	ok("W3 the word is all in the picture", Rect2(0, 0, 1280, 720).encloses(word), word)
	ok("W3 it can be read", stands_out(now, word) > 0.22, "%.2f lighter than what is round it" % stands_out(now, word))
	ok("W3 the lowest 100 px in the middle are free for the key line", word_low_end() <= 620.0, "the line under it is at %d" % word_low_end())
	rects_are_right("next door is back", [0, 1], await seen(world._more.tall_nodes[0], 0.5))
	ok("W21 its words fit over its head, or beside it", not said_box().intersects(head_of(body)), "%s, the head %s" % [said_box(), head_of(body)])
	ok("W3 it was larger before", alone.size.y > word.size.y * 1.15, "%d and %d px" % [alone.size.y, word.size.y])

	# W4. Six lines, both ways round
	world.gaze_press(1.0, 1.0)
	start(world.lines_round.bind(PackedStringArray(FORGOT)))
	await wait(1.6)
	await lines_are_right("next door forgot", FORGOT)
	await pic("W4_six_lines_next_door_forgot")
	rects_are_right("six lines", [0, 1, 2, 3, 4, 5, 6, 7])
	var r: Array = world.keep_off_rects()
	var given: Array = world.lines_points()
	var off := 0.0
	for i in 6:
		off = maxf(off, r[2 + i].get_center().distance_to(rect_of(given.slice(i * 4, i * 4 + 4)).get_center()))
	ok("W22 each line at its own index", off < 6.0, "%.1f px" % off)
	var began := Time.get_ticks_usec()
	for i in 200:
		world.keep_off_rects()
		world.keep_off_whole()
	var each := (Time.get_ticks_usec() - began) / 200000.0
	ok("W22 and W23 are cheap, with everything there at once", each < 0.5, "%.3f ms for both" % each)
	at(cam.position.x, cam.position.z, cam.rotation.y + PI)
	rects_are_right("your back to all of it", [])
	at(cam.position.x, cam.position.z, cam.rotation.y - PI)
	world.lines_round(PackedStringArray(YOU_FORGOT), 0.0)
	await wait(0.2)
	await lines_are_right("you forgot", YOU_FORGOT)
	await pic("W4_six_lines_you_forgot")

	# W5. One at a time
	world.gaze_down(8.0)
	start(world.lines_go.bind(8.0))
	t0 = world._clock
	var order := PackedInt32Array()
	var together := 0
	var alone_for := 0.0
	var shot_at := [3.0, 5.6, 6.8]
	while not done and world._clock < t0 + 10.0:
		await process_frame
		var left := 0
		var going := 0
		for d in world._more.round_lines:
			var l: Label3D = d.label
			left += int(l.text != "")
			going += int(l.text != "" and l.text != d.text)
			if l.text == "" and not order.has(d.no):
				order.append(d.no)
		together = maxi(together, going)
		if left == 1 and going == 0:
			alone_for += world.get_process_delta_time()
		if shot_at and world._clock - t0 > shot_at[0]:
			shot_at.pop_front()
			await pic("W5_the_lines_go_%d" % (2 - shot_at.size()))
	ok("W5 lines_go(8): eight seconds", absf(world._clock - t0 - 8.0) < 0.2, "%.2f s" % (world._clock - t0))
	ok("W5 the first one first, one at a time", Array(order) in [[0, 1, 2, 3, 4], [0, 1, 2, 3, 4, 5]] and together <= 1, order)
	ok("W5 the last one is alone for a moment", alone_for > 0.8, "%.1f s" % alone_for)
	await wait(0.5)
	body = await seen(world._more.tall_nodes[0])
	await pic("W5_who_is_that")
	ok("W5 and next door is still there", body.size.y >= 300.0, "%d px" % body.size.y)

	# W6. It goes
	start(world.tall_go.bind(4.0))
	t0 = world._clock
	last = world.tall_position()
	var turned := 0.0
	var shut := false
	shot_at = [1.0, 2.4]
	while not done and world._clock < t0 + 6.0:
		await process_frame
		if not shut and world._clock - t0 > 2.7:
			shut = true
			world.far_wall(0.0, 1.5)
		if world._more.tall_now == "go":
			var p: Vector3 = world.tall_position()
			turned = maxf(turned, far(last, cam.position) - far(p, cam.position))
			last = p
		if shot_at and world._clock - t0 > shot_at[0]:
			shot_at.pop_front()
			await pic("W6_it_goes_%d" % (1 - shot_at.size()))
	ok("W6 tall_go(4): four seconds", absf(world._clock - t0 - 4.0) < 0.2, "%.2f s" % (world._clock - t0))
	ok("W6 it does not turn round", turned < 0.05, "%.3f m back" % turned)
	await wait(1.2)
	now = await pic("W6_only_the_word")
	ok("W6 the yellow is off your floor", yellow(now.get_pixel(1000, 600)) < 0.03, "%.3f" % yellow(now.get_pixel(1000, 600)))
	rects_are_right("next door has gone", [1])
	ok("W6 the word is as large as before", absf(word_box().size.y - alone.size.y) < 3.0, "%d px" % word_box().size.y)
	await runs_out()

	# from other places in the square, and in other windows
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(960, 720), Vector2i(1120, 700), Vector2i(1680, 720)]:
		for place: Vector2 in [Vector2(-7.6, -61.5), Vector2(-3.6, -56.5)]:
			if size != Vector2i(1280, 720) and place.x > -5:
				continue
			root.size = size
			await in_the_square(place.x, place.y)
			world.word_rise("Us.", 0.0)
			world.gaze_word(0.0)
			await world.tall_return(0.0)
			world.lines_round(PackedStringArray(YOU_FORGOT), 0.0)
			await wait(1.0)
			await lines_are_right("from %s, window %s" % [place, size], YOU_FORGOT)
			await pic("W4_from_%d_window_%d" % [absi(int(place.x)), size.x])
	root.size = Vector2i(1280, 720)

	# nothing hangs, whatever comes in between
	await in_the_square()
	ok("W2 with 0 seconds it stands there at once", await took(world.tall_return.bind(0.0)) < 0.05 and far(world.tall_position(), cam.position) <= 3.0)
	world.lines_round(PackedStringArray(FORGOT), 0.0)
	ok("W4 with 0 seconds they are there at once", world.lines_points().size() == 24)
	ok("W5 with 0 seconds they are gone at once", await took(world.lines_go.bind(0.0)) < 0.05 and world.lines_points().is_empty())
	for what: Array in [["tall_return", world.tall_return.bind(5.0)], ["lines_go", world.lines_go.bind(8.0)], ["tall_go", world.tall_go.bind(4.0)]]:
		await in_the_square()
		world.lines_round(PackedStringArray(FORGOT), 0.0)
		start(what[1])
		await wait(0.5)
		var hung: bool = not done
		world.reset()
		for i in 3:
			await process_frame
		ok("%s: reset() ends it" % what[0], hung and done)
	rects_are_right("after reset", [])
	ok("after reset nothing is left", world._more.round_lines.is_empty() and world._more.tall_now == "" and not world._more.word_patch.visible)


## W24. The big word gets thinner until there is nothing left.
func runs_out() -> void:
	var box := word_box()
	var inks := PackedFloat32Array()
	var strokes := PackedFloat32Array()
	var wide := PackedFloat32Array()
	var red := 0
	var strip := Image.create_empty(300 * 4, 200 * 2, false, Image.FORMAT_RGB8)
	var steps := [1.0, 0.999, 0.8, 0.6, 0.45, 0.33, 0.15, 0.0]
	world.word_thin(0.0)
	await process_frame
	await process_frame
	var none := await snap()
	ok("W24 at 0 it is gone, and in nobody's way", not world.keep_off_rects()[1].has_area())
	var read := 0.0
	for k in steps.size():
		world.word_thin(steps[k])
		await process_frame
		await process_frame
		var i := await snap()
		i.convert(Image.FORMAT_RGB8)
		strip.blit_rect(i, Rect2i(Vector2i(box.get_center()) - Vector2i(150, 90), Vector2i(300, 200)), Vector2i(k % 4 * 300, k / 4 * 200))
		var sum := 0.0
		var from := 10000.0
		var to := 0.0
		# half way up the first letter: how thick its strokes are there
		var across := 0.0
		for y in range(int(box.position.y) - 4, int(box.end.y) + 4):
			for x in range(int(box.position.x) - 4, int(box.end.x) + 4):
				var more := lum(i.get_pixel(x, y)) - lum(none.get_pixel(x, y))
				if more > 0.04:
					sum += more
					from = minf(from, x)
					to = maxf(to, x)
					var c := i.get_pixel(x, y)
					red += int(c.r > c.b + 0.1)
					if more > 0.25 and y == int(box.get_center().y) and x < box.position.x + box.size.x * 0.52:
						across += 1.0
		inks.append(sum)
		wide.append(maxf(to - from, 0.0))
		strokes.append(across)
		if steps[k] == 0.33:
			read = stands_out_from(i, none, box)
	strip.save_png(out.path_join("W24_it_runs_out.png"))
	var falls := true
	for k in range(2, steps.size()):
		falls = falls and inks[k] < inks[k - 1]
	ok("W24 less and less of it, and nothing at 0", falls and inks[-1] < 1.0, inks)
	ok("W24 it begins as the word that stood there", absf(inks[1] - inks[0]) < inks[0] * 0.06, "%.0f and %.0f" % [inks[0], inks[1]])
	ok("W24 its strokes get thinner", strokes[3] < strokes[1] * 0.75 and strokes[5] < strokes[1] * 0.55 and strokes[5] > 0.0, strokes)
	ok("W24 all letters together: at a third it is as wide as ever", wide[5] > wide[1] * 0.92 and wide[6] > wide[1] * 0.9, wide)
	ok("W24 at a third it can still be read", read > 0.25, "%.2f lighter than what is round it" % read)
	ok("W24 it stays white", red == 0, "%d px" % red)


## How much lighter the ink of the word is than the same place without it.
func stands_out_from(i: Image, none: Image, box: Rect2) -> float:
	var all := PackedFloat32Array()
	for y in range(int(box.position.y), int(box.end.y)):
		for x in range(int(box.position.x), int(box.end.x)):
			var more := lum(i.get_pixel(x, y)) - lum(none.get_pixel(x, y))
			if more > 0.04:
				all.append(more)
	all.sort()
	return all[int(all.size() * 0.7)] if all else 0.0


## W2 and W3 for somebody who does not look at the way out.
func aside() -> void:
	# at the far wall, or nearly: as it always was
	for off: float in [0.0, 0.3, -0.3]:
		var places := []
		for asked: bool in [false, true]:
			await in_the_square()
			at(cam.position.x, cam.position.z, cam.rotation.y + off)
			world.word_rise("Us.", 0.0, asked)
			places.append(world._hung[0].to)
		ok("W2 %d degrees beside the way out: exactly as before" % roundi(rad_to_deg(off)), places[0] == places[1])
	# anywhere else: in the middle of what you see, and next door comes round to it
	for turn: float in [70.0, -80.0, 180.0]:
		var who := "looking %d degrees away" % roundi(turn)
		await in_the_square()
		world.tall_to(0.93, 0.0)
		world.gaze_press(0.25, 0.0)
		at(cam.position.x, cam.position.z, cam.rotation.y + deg_to_rad(turn))
		var looks: float = cam.rotation.y
		world.word_rise("Us.", 0.6, true)
		world.gaze_word(1.0)
		await wait(1.2)
		var box := word_box()
		ok("W2 %s: the word is in the middle" % who, absf(box.get_center().x - 640.0) < 6.0 and box.end.y < 620.0, box)
		start(world.tall_return.bind(5.0))
		var t0: float = world._clock
		var least := 100.0
		var jump := 0.0
		var last: Vector3 = world.tall_position()
		var n := 0
		while not done:
			await process_frame
			n += 1
			var p: Vector3 = world.tall_position()
			if world._clock - t0 > 2.0:
				least = minf(least, far(p, cam.position))
				if far(p, cam.position) < 8.0:
					jump = maxf(jump, far(p, last))
			last = p
			if turn == 180.0 and n in [230, 245, 258, 272]:
				await pic("W2_it_comes_round_you_%d" % [230, 245, 258, 272].find(n))
		ok("W2 %s: five seconds" % who, absf(world._clock - t0 - 5.0) < 0.2, "%.2f s" % (world._clock - t0))
		ok("W2 %s: it goes round you and not through you" % who, least > 1.2, "%.2f m at the closest" % least)
		ok("W2 %s: it does not jump" % who, jump < 0.6, "%.2f m in one frame at most" % jump)
		ok("W2 %s: nobody turned your head" % who, cam.rotation.y == looks)
		await wait(1.2)
		var body := await seen(world._more.tall_nodes[0], 0.5)
		var soft := await seen(world._more.tall_nodes[0])
		ok("W2 %s: it stands behind the word, 300 px high at least" % who, absf(soft.get_center().x - word_box().get_center().x) < 30.0 and soft.size.y >= 300.0, soft)
		ok("W3 %s: the word is not on it, and over the key line" % who, not word_box().intersects(head_of(body)) and word_low_end() <= 620.0, word_low_end())
		rects_are_right(who, [0, 1], body)
		world.lines_round(PackedStringArray(FORGOT), 0.0)
		await wait(0.4)
		await lines_are_right(who, FORGOT)
		await pic("W4_looking_%d_degrees_away" % roundi(turn))
		start(world.tall_go.bind(4.0))
		least = 100.0
		while not done:
			await process_frame
			least = minf(least, far(world.tall_position(), cam.position))
		ok("W6 %s: it leaves without going through you" % who, least > 1.2 and world._more.tall_now == "", "%.2f m" % least)


	await makes_way()


## What there is of it in the picture: how much at least 60 pixels change when it is made transparent. Not the most
## that any one pixel does: a few on the lines of the walls are never the same twice, with nothing touched at all.
func strength(node: GeometryInstance3D) -> float:
	paused = true
	var a := await snap()
	var b: Image
	if node is Label3D:
		var was: Color = node.modulate
		node.modulate = Color(was, 0.0)
		await process_frame
		b = await snap()
		node.modulate = was
	else:
		var m: ShaderMaterial = node.material_override
		var by := "energy" if m == world._next_mats[1] else "shown"
		var was: float = m.get_shader_parameter(by)
		m.set_shader_parameter(by, 0.0)
		await process_frame
		b = await snap()
		m.set_shader_parameter(by, was)
	paused = false
	var changes := PackedFloat32Array()
	for y in a.get_height():
		for x in a.get_width():
			var much := absf(lum(a.get_pixel(x, y)) - lum(b.get_pixel(x, y)))
			if much > 0.001:
				changes.append(much)
	changes.sort()
	return changes[-60] if changes.size() >= 60 else 0.0


## The lamps and the rooms on both sides make way for next door as it comes, and they stay away.
func makes_way() -> void:
	var things := {}
	var before := {}
	for again: bool in [false, true]:
		await in_the_square()
		var at_right := yaw_to(Vector3(16.5, 0, -64))
		var at_left := yaw_to(Vector3(-16.5, 0, -64))
		world.tall_to(0.85, 0.0)
		world.gaze_press(0.25, 0.0)
		world.rooms(1, 0.0)
		world.set_lab_names(true)
		world.answers(true, 0.0)
		at(cam.position.x, cam.position.z, at_right)
		for i in 4:
			world.add_thought_light()
		await wait(3.0)
		var more: Node = world._more
		things = {"the room on the right": [more.rooms_node.get_child(0), at_right], "its lamp": [more.rooms_node.get_child(1), at_right],
			"the small lights": [world.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D and n.multimesh == world._thought_mm)[0], at_right],
			"the room on the left": [null, at_left],
			"the sign LAB 1": [world._lab_one, yaw_to(world._lab_one.position)], "the sign LAB 2": [world._lab_two, yaw_to(world._lab_two.position)]}
		for i in 2:
			for k in 2:
				var word: Label3D = more.answers[i][3 + k]
				things["`%s` on the box" % word.text] = [word, yaw_to(word.global_position)]
		for n: Node in world._next_door.get_children():
			if n is GeometryInstance3D and n.material_override == world._next_mats[1]:
				things["the room on the left"][0] = n
		for name: String in things:
			at(cam.position.x, cam.position.z, things[name][1])
			await wait(0.1)
			var there := await strength(things[name][0])
			if not again:
				before[name] = there
				ok("%s is there before next door comes back" % name, there > 0.1, "%.2f" % there)
			else:
				ok("%s is there again after reset()" % name, absf(there - before[name]) < 0.08, "%.2f, before %.2f" % [there, before[name]])
		if again:
			return
		at(cam.position.x, cam.position.z, at_right)
		world.word_rise("Us.", 0.6, true)
		await wait(1.0)
		start(world.tall_return.bind(5.0))
		var t0: float = world._clock
		var was := 0.0
		var jump := 0.0
		var early := 0.0
		while not done:
			await process_frame
			var now: float = more.tall_only
			jump = maxf(jump, absf(now - was))
			if world._clock - t0 < 1.9:
				early = maxf(early, now)
			was = now
		ok("they are as they were until it sets off", early == 0.0, early)
		ok("and then they fade, with no jump", was > 0.99 and jump < 0.09, "%.3f in one frame at most" % jump)
		for gone: bool in [false, true]:
			if gone:
				world.lines_round(PackedStringArray(FORGOT), 0.0)
				await pic("W2_nothing_beside_it")
				await world.tall_go(4.0)
				await wait(1.5)
			if not gone:
				at(cam.position.x, cam.position.z, at_left)
				world.neighbour_speak(1.2)
				await wait(0.5)
				var i := await snap()
				var most := 0.0
				for spot: Vector2 in [Vector2(-13.3, -63.4), Vector2(-14.6, -64.4), Vector2(-15.7, -62.6), Vector2(-17.4, -65.3)]:
					most = maxf(most, yellow(i.get_pixelv(Vector2i(px(Vector3(spot.x, 0, spot.y))))))
				ok("next door is here: and the floor of its room is not yellow", most < 0.03, "%.3f" % most)
			for name: String in things:
				at(cam.position.x, cam.position.z, things[name][1])
				await wait(0.1)
				var left := await strength(things[name][0])
				var most := 0.1 if name.begins_with("the room") else 0.005
				ok("%s: %s has made way" % ["next door is gone" if gone else "next door is here", name], left < most, "%.3f" % left)


## Next door stands upright, and nothing is seen through it, wherever you look at it from.
func upright() -> void:
	for turn: float in [0.0, 180.0, 90.0]:
		await comes_back(-5.6, -59.0, turn)
		for up: float in [0.0, 25.0, -25.0]:
			for beside: float in [0.0, 25.0]:
				cam.rotation.x = deg_to_rad(up)
				cam.rotation.y += deg_to_rad(beside)
				await stands_right("%d degrees round, looking %d up, %d beside it" % [turn, up, beside], world._more.tall_nodes[0], world._more.tall_at, world._more.tall_big)
				if turn != 90.0 and beside == 0.0:
					await pic("U_%d_round_%s" % [turn, {0.0: "level", 25.0: "25_up", -25.0: "25_down"}[up]])
				cam.rotation.y -= deg_to_rad(beside)
		await over_the_key("%d degrees round" % turn)
	# at the edge of the square, with the wall right in front of you
	for spot: Array in [["the left wall", -8.55, -59.0, PI * 0.5], ["the right wall", 8.55, -57.0, -PI * 0.5], ["the left wall, at a slant", -8.55, -61.5, PI * 0.5 + 0.6]]:
		await comes_back(spot[1], spot[2], 0.0, spot[3])
		var foot: Vector3 = world._more.tall_at
		var free := 11.0 - absf(foot.x)
		ok("at %s: it stands in front of the wall" % spot[0], free > 0.3, "%.2f m in front of it, %.2f m from you" % [free, far(foot, cam.position)])
		ok("at %s: and the word too" % spot[0], 11.0 - absf(world._hung[0].root.global_position.x) > 0.2, "%.2f m" % (11.0 - absf(world._hung[0].root.global_position.x)))
		var body := await seen(world._more.tall_nodes[0])
		ok("at %s: as large as anywhere, behind the word" % spot[0], body.size.y >= 300.0 and absf(body.get_center().x - word_box().get_center().x) < 30.0 and not word_box().intersects(head_of(body)) and word_low_end() <= 620.0, "%s, the word %s" % [body, word_box()])
		await over_the_key("at " + spot[0])
		await stands_right("at " + spot[0], world._more.tall_nodes[0], world._more.tall_at, world._more.tall_big)
		await pic("U_at_" + spot[0].replace(",", "").replace(" ", "_"))


## Us., and next door back behind it.
func comes_back(x: float, z: float, turn: float, yaw := 100.0) -> void:
	world.reset()
	await in_the_square(x, z)
	world.tall_to(0.93, 0.0)
	world.gaze_press(0.25, 0.0)
	at(x, z, cam.rotation.y + deg_to_rad(turn) if yaw > 99.0 else yaw)
	world.word_rise("Us.", 0.6, true)
	world.gaze_word(1.0)
	await wait(1.0)
	start(world.tall_return.bind(5.0))
	var most := 0.0
	while not done:
		await process_frame
		most = maxf(most, world._more.tall_lean.length())
	ok("on its way it leans a little, and no more", most < 0.25, "%.0f degrees at most" % rad_to_deg(atan(most / 1.9)))
	await wait(0.5)


## Looking at its head, 5.5 degrees up, the word still ends over the line with the key, which begins at 650. For as long
## as the word takes to go up and down once.
func over_the_key(who: String) -> void:
	cam.rotation.x = deg_to_rad(5.5)
	var low := 0.0
	var on := false
	var t0: float = world._clock
	while world._clock < t0 + 8.0:
		await process_frame
		low = maxf(low, word_box().end.y)
		on = on or word_box().intersects(world.keep_off_rects()[0])
	ok("%s, 5.5 degrees up: the letters end over the key line" % who, low <= 642.0, "at %.1f at the lowest" % low)
	ok("%s, 5.5 degrees up: and are not on its head or shoulders" % who, not on)
	cam.rotation.x = 0.0


## Upright in the picture, as the walls are: its head over its foot. And a bright sheet right behind it changes nothing in
## the middle of its head and its body.
func stands_right(who: String, node: Node3D, foot: Vector3, size: float) -> void:
	var with := await snap()
	var layers: int = node.layers
	node.layers = 0
	var none := await snap()
	node.layers = layers
	var points := []
	for part: Array in [[1.5, 1.85], [0.95, 1.3]]:
		var a := px(foot + Vector3(0, part[0] * size, 0))
		var b := px(foot + Vector3(0, part[1] * size, 0))
		var sum := 0.0
		var x_all := 0.0
		var y_all := 0.0
		for y in range(maxi(int(b.y), 0), mini(int(a.y), with.get_height()), 3):
			for x in range(maxi(int(a.x) - 170, 0), mini(int(a.x) + 170, with.get_width()), 3):
				var more := maxf(0.0, lum(with.get_pixel(x, y)) - lum(none.get_pixel(x, y)) - 0.12)
				sum += more
				x_all += more * x
				y_all += more * y
		if sum > 1.0 and b.y > 0.0:
			points.append(Vector2(x_all, y_all) / sum)
	if points.size() == 2:
		var over := px(foot + Vector3(0, 1.7 * size, 0)) - px(foot + Vector3(0, 1.1 * size, 0))
		var off := rad_to_deg(absf(over.angle_to(points[0] - points[1])))
		ok("%s: upright" % who, off < 3.0, "%.1f degrees" % off)
	# a bright sheet with nothing but it between you
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3, 5)
	sheet.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.4, 0.7, 1.0, 0.9)
	m.render_priority = 1
	sheet.material_override = m
	sheet.layers = layers
	root.add_child(sheet)
	sheet.global_position = foot + (foot - cam.position * Vector3(1, 0, 1)).normalized() * 0.3 * Vector3(1, 0, 1)
	sheet.look_at(cam.position * Vector3(1, 0, 1) + Vector3(0, sheet.position.y, 0), Vector3.UP, true)
	var lit := await snap()
	sheet.queue_free()
	var worst := 0.0
	var beside := 0.0
	for spot: Vector2 in [Vector2(0, 1.7), Vector2(-0.05, 1.7), Vector2(0.05, 1.7), Vector2(0, 1.8), Vector2(0, 1.6), Vector2(0, 1.25), Vector2(-0.1, 1.25), Vector2(0.1, 1.25), Vector2(0, 1.0), Vector2(0, 1.45), Vector2(0.55, 1.4)]:
		var p := Vector2i(px(foot + Vector3(0, spot.y * size, 0) + cam.global_basis.x * spot.x * size))
		if p.x < 2 or p.y < 2 or p.x > 1277 or p.y > 717:
			continue
		var change := absf(lum(lit.get_pixelv(p)) - lum(with.get_pixelv(p)))
		if spot.x > 0.5:
			beside = change
		else:
			worst = maxf(worst, change)
	ok("%s: nothing is seen through it" % who, worst < 0.05, "%.3f at most, beside it %.2f" % [worst, beside])


func brightest_in(i: Image, box: Rect2) -> bool:
	var best := 0.0
	var where := Vector2()
	for y in range(8, i.get_height() - 8, 8):
		for x in range(8, i.get_width() - 8, 8):
			var sum := 0.0
			for d: Vector2i in [Vector2i.ZERO, Vector2i(6, 0), Vector2i(-6, 0), Vector2i(0, 6), Vector2i(0, -6)]:
				sum += lum(i.get_pixel(x + d.x, y + d.y))
			if sum > best:
				best = sum
				where = Vector2(x, y)
	return box.grow(4).has_point(where)


## The ink of a word against what is round it, in brightness.
func stands_out(i: Image, box: Rect2) -> float:
	var all := PackedFloat32Array()
	for y in range(int(box.position.y), int(box.end.y), 2):
		for x in range(int(box.position.x), int(box.end.x), 2):
			if x >= 0 and y >= 0 and x < i.get_width() and y < i.get_height():
				all.append(lum(i.get_pixel(x, y)))
	all.sort()
	return all[int(all.size() * 0.95)] - all[int(all.size() * 0.4)]


func lines_are_right(who: String, lines: Array) -> void:
	var points: Array = world.lines_points()
	var boxes := []
	for i in points.size() / 4:
		boxes.append(rect_of(points.slice(i * 4, i * 4 + 4)))
	var body := await seen(world._more.tall_nodes[0])
	var word := word_box()
	var view := Rect2(Vector2.ZERO, root.size).grow(-12.0)
	var bad := []
	var small := 1000.0
	var depths := {}
	for i in boxes.size():
		var b: Rect2 = boxes[i]
		small = minf(small, b.size.y / (1 + world._more.round_lines[i].text.count("\n")))
		depths[snappedf(cam.global_position.distance_to(world._more.round_lines[i].at), 0.1)] = true
		if not view.encloses(b):
			bad.append("%s out of the picture %s" % [lines[i], b])
		if b.intersects(head_of(body)):
			bad.append("%s on its head %s %s" % [lines[i], b, head_of(body)])
		if b.intersects(word):
			bad.append("%s on the word" % lines[i])
		for j in i:
			if b.intersects(boxes[j]):
				bad.append("%s on %s" % [lines[i], lines[j]])
	ok("W4 six lines (%s): in the picture, not on it, the word or each other" % who, boxes.size() == 6 and bad.is_empty(), ", ".join(PackedStringArray(bad)))
	ok("W4 readable, and small next to it", small >= 17.0 and small < body.size.y * 0.15, "a row is %d px, next door %d" % [small, body.size.y])
	ok("W4 at different distances", depths.size() >= 4, depths.size())


# ---------------------------------------------------------------- STAY 16

func in_the_dark(turn := 0.0, seconds := 5.0) -> float:
	await hall(0, -58, 0)
	world.first_lights(true)
	var yaw := 0.0
	for i in int(seconds * 60.0):
		yaw += turn / 60.0
		at(0, -58, yaw if turn != 0.0 else 1.2 * sin(i * 0.013), 0.1 * sin(i * 0.05))
		await process_frame
	return cam.rotation.y


func last_box() -> Rect2:
	var l: Label3D = world._more.last_label
	var size: Vector2 = l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size) * l.pixel_size
	return rect_of([l.global_transform * Vector3(-size.x * 0.5, -size.y * 0.5, 0), l.global_transform * Vector3(size.x * 0.5, size.y * 0.5, 0)])


## Yellow, as large as the first word, and nothing else at it.
func word_is_right(who: String, name: String) -> void:
	await wait(0.7)
	var i := await pic(name)
	var b := last_box()
	ok("W10 %s: the word is in the picture" % who, Rect2(20, 20, 1240, 680).encloses(b), b)
	var l: Label3D = world._more.last_label
	var em: float = l.font_size * l.pixel_size * F / l.global_position.distance_to(cam.global_position)
	ok("W10 %s: as large as the first word, 40 px" % who, absf(em - 40.0) < 3.0, "%.1f px" % em)
	var ink := 0
	var gold := 0
	var other := 0
	for y in range(int(b.position.y) - 26, int(b.end.y) + 26):
		for x in range(int(b.position.x) - 40, int(b.end.x) + 40):
			if x < 0 or y < 0 or x >= i.get_width() or y >= i.get_height():
				continue
			var c := i.get_pixel(x, y)
			if lum(c) > 0.35:
				ink += 1
				gold += int(yellow(c) > 0.1)
			if not b.grow(2).has_point(Vector2(x, y)) and lum(c) > 0.12:
				other += 1
	ok("W10 %s: it is yellow" % who, ink > 60 and gold > ink * 0.95, "%d of %d" % [gold, ink])
	ok("W10 %s: no other light on it or beside it" % who, other == 0, "%d px" % other)
	ok("W10 %s: the light itself is gone" % who, not world._more.last_node.visible)


func light() -> void:
	# somebody who turns to it
	var yaw := await in_the_dark()
	start(world.last_light_left.bind(2.0))
	var t0: float = world._clock
	var path := PackedFloat32Array()
	var shots := [0.5, 1.1, 1.6]
	while not done and world._clock < t0 + 4.0:
		await process_frame
		path.append(rad_to_deg(angle_difference(cam.rotation.y, world._yaw_of(world._more.last_way))))
		if shots and world._clock - t0 > shots[0]:
			shots.pop_front()
			await pic("W7_it_comes_%d" % (2 - shots.size()))
	ok("W7 last_light_left(2): two seconds", absf(world._clock - t0 - 2.0) < 0.1, "%.2f s" % (world._clock - t0))
	ok("W7 it goes too far first", Array(path).min() < -12.0, "%.0f degrees to the right" % -Array(path).min())
	ok("W7 it waits 75 degrees to the left", absf(path[-1] - 75.0) < 3.0, "%.1f" % path[-1])
	ok("W8 you do not look at it yet", not world.last_light_looked())
	world.lights_hold(true)
	var held: Vector3 = world._more.last_way
	var seen_at := -1.0
	for i in 60:
		at(0, -58, yaw + deg_to_rad(75.0) * smoothstep(0, 59, i))
		await process_frame
		if seen_at < 0.0 and world.last_light_looked():
			seen_at = 75.0 * smoothstep(0, 59, i)
		if i == 28:
			await pic("W8_you_turn_to_it")
	ok("W8 near the middle of what you see, it says so", seen_at > 55.0 and world.last_light_looked(), "after %.0f degrees" % seen_at)
	ok("W7 it is where it was", held.angle_to(world._more.last_way) < 0.001)
	world.last_light_word("us", 0.5)
	await word_is_right("you turned to it", "W10_the_last_word")
	var says: bool = world.last_light_looked()
	at(cam.position.x, cam.position.z, cam.rotation.y + 1.2)
	ok("W8 it goes on saying so when it is the word, and not when you look away", says and not world.last_light_looked())
	at(cam.position.x, cam.position.z, cam.rotation.y - 1.2)
	ok("W8 and again when you look back", world.last_light_looked())
	ok("W10 where the light was", held.angle_to(world._more.last_way) < 0.001)

	# somebody who never stops turning, either way, slowly and fast
	for turn: float in [40.0, -40.0, 110.0, -110.0, 200.0, -200.0]:
		var who := "you turn %d degrees a second" % turn
		yaw = await in_the_dark(deg_to_rad(turn), 3.0)
		start(world.last_light_left.bind(2.0))
		while not done:
			yaw += deg_to_rad(turn) / 60.0
			at(0, -58, yaw)
			await process_frame
		var waits: float = rad_to_deg(angle_difference(cam.rotation.y, world._yaw_of(world._more.last_way)))
		held = world._more.last_way
		world.lights_hold(true)
		var moved := 0.0
		var looked := 0
		var seen_it := 0
		for i in maxi(300, int(380.0 / absf(turn) * 60.0)):
			yaw += deg_to_rad(turn) / 60.0
			at(0, -58, yaw)
			await process_frame
			moved = maxf(moved, held.angle_to(world._more.last_way))
			looked += int(world.last_light_looked())
			var p: Vector3 = world._more.last_node.global_position
			seen_it += int(not cam.is_position_behind(p) and Rect2(0, 0, 1280, 720).has_point(px(p)))
		ok("W7 %s: it waits on your left" % who, waits > 55.0 and waits < 92.0, "%.0f degrees" % waits)
		ok("W7 %s: it stays there all the time" % who, moved < 0.001, "%.4f" % moved)
		ok("W8 %s: you come past it" % who, looked > 0 and seen_it > looked, "%d frames near the middle, %d in the picture" % [looked, seen_it])
		# and then it comes, because you did not stop at it
		start(world.last_light_come.bind(1.2))
		t0 = world._clock
		while not done:
			yaw += deg_to_rad(turn) / 60.0
			at(0, -58, yaw)
			await process_frame
		var late: float = world._clock - t0
		world.last_light_word("us", 0.5)
		var worst := 0.0
		for i in 120:
			yaw += deg_to_rad(turn) / 60.0
			at(0, -58, yaw)
			await process_frame
			worst = maxf(worst, -cam.global_basis.z.angle_to(world._more.last_label.global_position - cam.global_position))
		ok("W9 %s: it comes to the middle, and you do not lose it" % who, worst < 0.2 and absf(late - 1.2) < 0.1, "%.0f degrees off at most" % rad_to_deg(worst))
		if turn == 110.0 or turn == -40.0:
			await word_is_right(who, "W10_%s" % ("turning_left" if turn > 0 else "turning_right"))

	# somebody who does nothing
	yaw = await in_the_dark(0.0, 3.0)
	await world.last_light_left(2.0)
	world.lights_hold(true)
	await wait(1.0)
	await world.last_light_come(1.2)
	ok("W9 you do nothing: it comes to the middle", (-cam.global_basis.z).angle_to(world._more.last_way) < 0.02)
	await pic("W9_it_comes_to_you")
	world.last_light_word("us", 0.5)
	await word_is_right("it came to you", "W10_it_came_to_you")

	# nothing hangs
	await in_the_dark(0.0, 1.0)
	ok("W7 with 0 seconds it waits there at once", await took(world.last_light_left.bind(0.0)) < 0.05
		and absf(rad_to_deg(angle_difference(cam.rotation.y, world._yaw_of(world._more.last_way))) - 75.0) < 1.0)
	ok("W9 with 0 seconds it is in the middle at once", await took(world.last_light_come.bind(0.0)) < 0.05 and world.last_light_looked())
	for what: Array in [["last_light_left", world.last_light_left.bind(2.0)], ["last_light_come", world.last_light_come.bind(1.2)]]:
		await in_the_dark(0.0, 0.5)
		if what[0] == "last_light_come":
			world.last_light_left(0.0)
		start(what[1])
		await wait(0.4)
		var hung: bool = not done
		world.reset()
		for i in 3:
			await process_frame
		ok("%s: reset() ends it" % what[0], hung and done)
	ok("after reset it is not there", not world.last_light_looked() and not world._more.last_label.visible)


# ---------------------------------------------------------------- LEAVE 14

func at_lab_one() -> void:
	await hall(-5.6, -61.8, PI / 2.0)
	world.set_night(false, 0.0)
	world.left_wall(false, 0.0)
	world.words_from("stands")
	await wait(0.4)


## LEAVE 14: where you can stand while it is at the wall. x, z, and how far you look to the side.
const STANDS_FROM := {"where you choose": [-5.6, -61.8, 0.0], "close": [-8.0, -64.0, 0.0], "right at the wall": [-10.5, -64.0, 0.0],
	"the middle of the hall": [0.0, -62.0, 0.0], "across the hall": [9.0, -64.0, 0.0], "a slant": [-9.0, -58.3, -0.9],
	"a slant, far": [-3.0, -52.0, -0.75], "a slant, near": [-10.4, -59.4, -0.75], "the corner": [-9.5, -67.8, 0.25]}


## Between its floor and yours there is a dark strip. Nothing of it hangs there, its foot is on its floor, and you see its head.
func on_its_floor(name: String, lit: bool) -> void:
	await at_lab_one()
	at(STANDS_FROM[name][0], STANDS_FROM[name][1], PI / 2.0 + STANDS_FROM[name][2])
	world.gaze("on", 0.0)
	await world.next_stands(true, 0.0)
	await wait(1.5)
	if lit:
		world.gaze("leaving", 1.5)
		await wait(3.0)
	var who := "W11 from %s%s" % [name, ", the light on it" if lit else ""]
	await pic(who.replace(" ", "_").replace(",", ""))
	var node: Node3D = world._more.tall_nodes[0]
	paused = true
	var a := await snap()
	RenderingServer.instance_set_visible(node.get_instance(), false)
	await process_frame
	var b := await snap()
	RenderingServer.instance_set_visible(node.get_instance(), true)
	paused = false
	var f := a.get_height() * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	var strip := 0
	var low := 0
	for y in range(a.get_height() / 2, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			if absf(lum(a.get_pixel(x, y)) - lum(b.get_pixel(x, y))) < 0.03:
				continue
			low = y
			# where this line of sight meets the ground
			var way := cam.global_basis * Vector3((x - a.get_width() * 0.5) / f, (a.get_height() * 0.5 - y) / f, -1.0)
			var ground := cam.global_position + way * (cam.global_position.y / maxf(-way.y, 0.0001))
			strip += int(ground.x > -12.5 and ground.x < -11.0)
	var foot: Vector3 = world._more.tall_at
	foot.y = 0.0
	ok(who + ": nothing of it hangs over the dark strip", strip < 8, "%d px" % (strip * 4))
	ok(who + ": its foot is on its floor", foot.x < -12.6 and absf(low - px(foot).y) < 24.0, "it ends at %d, the floor under it is at %d" % [low, px(foot).y])
	var top := px(foot + Vector3(0, 1.86 * world._more.tall_big, 0)).y
	var sign_at := px(world._lab_one.global_position + Vector3(0, -0.45, 0))
	ok(who + ": its head is free", top > 24.0 and (top > sign_at.y or absf(sign_at.x - px(foot).x) > 150.0), "its top at %d" % top)


func wall() -> void:
	# W11
	await at_lab_one()
	start(world.next_stands.bind(true, 2.5))
	var t0: float = world._clock
	await wait(0.8)
	await pic("W11_it_gets_up")
	while not done and world._clock < t0 + 5.0:
		await process_frame
	ok("W11 next_stands(true, 2.5): two and a half seconds", absf(world._clock - t0 - 2.5) < 0.15, "%.2f s" % (world._clock - t0))
	await wait(1.5)
	var p: Vector3 = world.tall_position()
	ok("W11 on its own floor, at the wall", p.x < -12.6 and p.x > -13.3, "%.2f m behind the edge of its floor" % (-12.5 - p.x))
	ok("W11 opposite you", absf(p.z - cam.position.z) < 0.4, "%.2f m" % absf(p.z - cam.position.z))
	var body := await seen(world._more.tall_nodes[0])
	var now := await pic("W11_next_door_at_the_wall")
	ok("W11 it fills a good part of the picture", body.size.y >= 300.0 and body.size.y <= 345.0, "%d px of 720" % body.size.y)
	ok("W11 the brightest thing there is", brightest_in(now, body))
	ok("W21 stands: its words are beside its head, not on it", not said_box().intersects(head_of(body)), "%s, the head %s" % [said_box(), head_of(body)])
	ok("W21 stands: all in the picture", Rect2(0, 0, 1280, 720).encloses(said_box()))
	await stands_right("at the wall", world._more.tall_nodes[0], world._more.tall_at, world._more.tall_big)
	rects_are_right("at the wall", [0], await seen(world._more.tall_nodes[0], 0.5))
	# along the wall
	var worst := 0.0
	for i in 150:
		at(-8.6, lerpf(-61.8, -65.8, smoothstep(0, 110, i)), PI / 2.0)
		await process_frame
		if i > 135:
			worst = maxf(worst, absf(world.tall_position().z - cam.position.z))
	ok("W11 it stays opposite you", worst < 0.5, "%.2f m off" % worst)
	body = await seen(world._more.tall_nodes[0])
	await pic("W11_closer")
	ok("W11 closer it is larger", body.size.y >= 330.0, "%d px" % body.size.y)
	ok("W21 stands, closer: not on its head", not said_box().intersects(head_of(body)), "%s, the head %s" % [said_box(), head_of(body)])
	at(-5.6, -61.8, PI / 2.0)
	world.gaze("on", 0.0)
	await wait(0.6)
	var sway := await moves(1.5)
	world.gaze("leaving", 1.5)
	await wait(3.0)
	var still := await moves(1.5)
	ok("W11 with their light on it, it goes still", still < sway * 0.15 and still < 0.01, "%.3f m, before %.3f" % [still, sway])
	body = await seen(world._more.tall_nodes[0])
	await pic("W11_their_light_on_it")
	ok("W11 and it is as large as before", body.size.y >= 290.0 and body.size.y <= 345.0, "%d px" % body.size.y)
	for name: String in STANDS_FROM:
		await on_its_floor(name, false)
		await on_its_floor(name, true)

	# W12, W15: the road
	world.far_way(60.0)
	world.way(true, 0.0)
	world.way_block(true)
	world.far_wall(1.0, 0.0)
	world.words_from("way")
	world.catch_out(0.0)
	at(0.4, -88, 0, 0.12)
	await wait(0.4)
	var dark := await pic("W15_the_road_before")
	world.way_glow(2.5)
	var lit := 0.0
	var from_below := false
	for i in 170:
		await process_frame
		if i % 10 == 0:
			var im := await snap()
			var near := yellow(im.get_pixel(640, 700))
			var ahead := yellow(im.get_pixel(640, 470))
			lit = maxf(lit, near)
			from_below = from_below or near > 0.15 and ahead < near * 0.5
			if i == 70:
				im.save_png(out.path_join("W15_yellow_from_behind_you.png"))
	now = await snap()
	ok("W15 yellow light comes up the road from behind you", lit > 0.2 and from_below, "%.2f" % lit)
	ok("W15 it passes you and fades", absf(yellow(now.get_pixel(640, 700)) - yellow(dark.get_pixel(640, 700))) < 0.04)
	var z := -88.0
	while z > -140.0 and world.walkable(0.4, z - 0.05):
		z -= 0.05
		at(0.4, z, 0.0, 0.3)
		if int(z * 20.0) % 20 == 0:
			await process_frame
	for i in 900:
		if world.catch_resting() and world.catch_position().z < world.way_edge().z + 6.0:
			break
		await process_frame
	ok("W12 you come to a stop where the small light lies", absf(z - world.catch_position().z) < 1.2 and z > world.way_edge().z, "you %.1f, it %.1f, the edge %.1f" % [z, world.catch_position().z, world.way_edge().z])
	ok("W12 you can still go to the side and back", world.walkable(-0.8, z) and world.walkable(0.4, z + 0.5))
	ok("W12 the light is in reach there", world.near_catch())
	await pic("W12_the_light_on_the_edge")
	var part: float = world.way_part()
	ok("W12 way_part() says you are at the edge", part > 0.95 and part < 0.999, "%.3f" % part)

	# W13
	at(0.4, z, PI)
	world.words_from("stands")
	world.rooms_behind(true, 1.5)
	await wait(1.7)
	body = await seen(world._more.back_fig)
	await pic("W13_two_rooms_behind_you")
	ok("W13 the figure is 60 px at least", body.size.y >= 60.0, "%d px" % body.size.y)
	ok("W13 nothing else is there: the hall is covered", world._more.back_cover.visible)
	ok("W21 its words are over its head", not said_box().intersects(body), "%s, it %s" % [said_box(), body])

	rects_are_right("two rooms", [8, 9])
	ok("W22 yours is the left one, next door stands in the other", world.keep_off_rects()[9].encloses(body) and world.keep_off_rects()[8].end.x < body.position.x)

	# W14
	start(world.catch_return.bind(5.0))
	t0 = world._clock
	var lost := 0
	var jump := 0.0
	var was := px(world.catch_position())
	var way := 0.0
	var figure := px(world._more.back_place() + Vector3(0, 6, 0))
	var others := 0.0
	var shots := [1.2, 2.4, 3.6]
	while not done and world._clock < t0 + 8.0:
		await process_frame
		var s := px(world.catch_position())
		var here: float = world._clock - t0
		if here > 1.4:                       # until then you turn round
			lost += int(cam.is_position_behind(world.catch_position()) or not Rect2(0, 0, 1280, 720).has_point(s))
			jump = maxf(jump, s.distance_to(was))
			way += s.distance_to(was)
		was = s
		others = maxf(others, px(world._more.back_place() + Vector3(0, 6, 0)).distance_to(figure))
		if shots and here > shots[0]:
			shots.pop_front()
			await pic("W14_it_goes_home_%d" % (2 - shots.size()))
	ok("W14 catch_return(5): it takes five seconds, and says when it is there", absf(world._clock - t0 - 5.0) < 0.15, "%.2f s" % (world._clock - t0))
	ok("W14 you can follow it all the way", lost == 0 and jump < 22.0, "%d frames out of sight, %.0f px in a frame at most, %d px in all" % [lost, jump, way])
	ok("W14 nothing else goes anywhere", others < 1.0, "%.1f px" % others)
	body = await seen(world._more.back_fig)
	var end := px(world._catch_star.global_position)
	ok("W14 it arrives at the figure", body.grow(10).has_point(end), "%s, the figure %s" % [end, body])
	await wait(2.0)
	ok("W14 and stays with it", world._catch.root.is_visible_in_tree() and px(world._catch_star.global_position).distance_to(end) < 5.0)
	await pic("W14_it_is_home")
	world.way_block(false)
	ok("W12 then the way is free", world.walkable(0.4, z - 0.5) and world.walkable(0.4, world.way_edge().z - 0.5))
	at(0.4, world.way_edge().z + 0.2, PI)
	await wait(0.2)
	ok("W13 from there you still see them", world._more.back_root.visible)
	at(0.4, -85, PI)
	await wait(0.2)
	ok("W13 if you walk back, the hall is there", not world._more.back_cover.visible)

	# nothing hangs
	await at_lab_one()
	ok("W11 with 0 seconds it stands there at once", await took(world.next_stands.bind(true, 0.0)) < 0.05 and world._more.tall_now == "wall")
	await took(world.next_stands.bind(false, 1.0))
	await wait(0.2)
	ok("W11 next_stands(false): it is a small light again", world._more.tall_now == "" and world._next_light.is_visible_in_tree())
	start(world.next_stands.bind(true, 2.5))
	await wait(0.5)
	var hung: bool = not done
	world.reset()
	for i in 3:
		await process_frame
	ok("next_stands: reset() ends it", hung and done and world._more.tall_now == "")
	await at_lab_one()
	world.far_way(60.0)
	world.way(true, 0.0)
	world.far_wall(1.0, 0.0)
	at(0.4, -127, PI)
	world.catch_out(0.0)
	world.rooms_behind(true, 0.0)
	ok("W13 with 0 seconds they are there at once", world._more.back_root.visible)
	start(world.catch_return.bind(5.0))
	await wait(0.5)
	hung = not done
	world.reset()
	for i in 3:
		await process_frame
	ok("catch_return: reset() ends it", hung and done and not world._more.back_root.visible)


## How far its head goes in that time.
func moves(seconds: float) -> float:
	var box := AABB(world._more.tall_at, Vector3.ZERO)
	var t0: float = world._clock
	while world._clock < t0 + seconds:
		await process_frame
		box = box.expand(world._more.tall_at + Vector3(world._more.tall_lean.x, 0, world._more.tall_lean.y))
	return box.size.length()


# ---------------------------------------------------------------- LEAVE 15

func out_there(yaw := 0.0) -> void:
	await hall(0, -128, yaw)
	world.outside_begin()
	for i in 90:
		at(0, -128, yaw + i * 0.04)
		await process_frame
	at(0, -128, yaw)
	world.words_from("near")
	await process_frame


func outside() -> void:
	await out_there(0.4)
	# W16, behind you
	world.near_rows(0.4 + PI, 2.0)
	await wait(2.5)
	ok("W16 near_rows_seen() is false while your back is to it", not world.near_rows_seen())
	for i in 50:
		at(0, -128, 0.4 + PI * smoothstep(0, 49, i))
		await process_frame
	await wait(0.8)
	ok("W16 and true once you have seen it", world.near_rows_seen())
	var body := await seen(world._more.near_fig)
	var now := await pic("W16_as_close_as_at_the_wall")
	var there: float = far(world._more.near_place(), cam.position)
	ok("W16 as close as it was at the wall", there <= 3.0, "%.2f m" % there)
	ok("W16 300 px at least", body.size.y >= 300.0, "%d px" % body.size.y)
	ok("W16 it is yellow", yellow(now.get_pixelv(Vector2i(body.position + body.size * Vector2(0.5, 0.5)))) > 0.1)
	var sides := [0, 0, 0, 0]
	for i in world._more.near_spots.size():
		var at3: Vector3 = world._more.near_root.to_global(world._more.near_spots[i])
		var s := px(at3)
		if world._more.near_shows[i] > 0.05 and not cam.is_position_behind(at3) and Rect2(0, 0, 1280, 720).has_point(s):
			sides[0] += int(s.x < body.position.x)
			sides[1] += int(s.x > body.end.x)
			sides[2] += int(s.y < body.position.y)
			sides[3] += int(s.y > body.position.y and s.y < body.end.y)
	ok("W16 rooms on every side, a white light in each", sides.min() >= 4, "left %d, right %d, over it %d, as high as it %d" % sides)
	ok("W21 near: its words are not on its head", not said_box().intersects(head_of(body)), "%s, the head %s" % [said_box(), head_of(body)])
	ok("W21 near: all in the picture", Rect2(0, 0, 1280, 720).encloses(said_box()), said_box())
	await stands_right("outside", world._more.near_fig, world._more.near_where, world._more.near_size)
	rects_are_right("outside", [0], await seen(world._more.near_fig, 0.5))
	# you walk about
	var place: Vector3 = world._more.near_place()
	ok("W16 its wall is a wall", not world.walkable(place.x, place.z))

	# W17
	var dim := mean_in(now, body)
	world.near_bright(1.2)
	await wait(1.6)
	now = await pic("W17_as_bright_as_it_can")
	body = await seen(world._more.near_fig)
	var gold := body.position + body.size * Vector2(0.5, 0.5)
	ok("W17 it is brighter", mean_in(now, body) > dim + 0.06, "%.2f, before %.2f" % [mean_in(now, body), dim])
	ok("W17 and still yellow", yellow(now.get_pixelv(Vector2i(gold))) > 0.1, "%.2f" % yellow(now.get_pixelv(Vector2i(gold))))
	ok("W17 300 px when it says yes", body.size.y >= 300.0, "%d px" % body.size.y)
	await wait(1.0)
	ok("W17 it stays so", world._more.near_up >= 1.0)

	# W18
	start(world.near_white.bind(4.0))
	var t0: float = world._clock
	var edges := []
	var shots := [0.8, 1.8, 3.0]
	while not done and world._clock < t0 + 6.0:
		await process_frame
		if shots and world._clock - t0 > shots[0]:
			shots.pop_front()
			now = await pic("W18_yellow_to_white_%d" % (2 - shots.size()))
			edges.append(edge_in(now, body))
	ok("W18 near_white(4): four seconds", absf(world._clock - t0 - 4.0) < 0.1, "%.2f s" % (world._clock - t0))
	ok("W18 from the top down, an edge you can watch", edges[0] > body.position.y and edges[1] > edges[0] + 40 and edges[2] > edges[1] + 40, edges)
	now = await pic("W18_white")
	ok("W18 then nothing yellow is left of it", yellow(now.get_pixelv(Vector2i(gold))) < 0.03 and yellow(now.get_pixel(640, 690)) < 0.03)

	# W19
	start(world.near_middle.bind(2.0))
	t0 = world._clock
	var mm: MultiMesh = world._more.near_lights
	var one: int = world._more.near_one
	var pace := PackedFloat32Array()
	var was := mm.get_instance_transform(one).origin
	shots = [0.35, 1.2]
	while not done and world._clock < t0 + 4.0:
		await process_frame
		var p := mm.get_instance_transform(one).origin
		if world._clock - t0 > 0.8 and world._clock - t0 < 1.9:
			pace.append(p.distance_to(was) / maxf(world.get_process_delta_time(), 0.001))
		was = p
		if shots and world._clock - t0 > shots[0]:
			shots.pop_front()
			await pic("W19_only_a_light_%d" % (1 - shots.size()))
	ok("W19 near_middle(2): two seconds", absf(world._clock - t0 - 2.0) < 0.1, "%.2f s" % (world._clock - t0))
	ok("W19 straight, at one speed", pace.size() > 20 and Array(pace).max() - Array(pace).min() < Array(pace).max() * 0.12, "%.2f to %.2f m/s" % [Array(pace).min(), Array(pace).max()])
	ok("W19 in the exact middle, like all the others", mm.get_instance_transform(one).origin.is_equal_approx(world._more.near_spots[one]))
	await wait(1.0)
	ok("W19 their light is off it", not world._more.near_col.shaft.visible and not world._more.near_box.visible)
	ok("W19 the figure is gone", not world._more.near_fig.visible)
	rects_are_right("only a light", [])
	await pic("W19_in_the_middle")

	# W20, one time as you see it
	start(world.rows_away.bind(7.0))
	t0 = world._clock
	shots = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
	while not done and world._clock < t0 + 9.0:
		await process_frame
		if shots and world._clock - t0 > shots[0]:
			shots.pop_front()
			await pic("W20_the_rooms_go_away_%d" % (5 - shots.size()))
	ok("W20 rows_away(7): seven seconds", absf(world._clock - t0 - 7.0) < 0.1, "%.2f s" % (world._clock - t0))
	await wait(0.4)
	now = await pic("W20_which_one_was_it")
	var blobs := blobs_in(now)
	ok("W20 hundreds of small white lights", blobs.size() >= 150, "%d in the picture" % blobs.size())
	var size_of := []
	for b: Dictionary in blobs:
		size_of.append(b.n)
	size_of.sort()
	ok("W20 none much larger than the others", size_of[-1] <= size_of[size_of.size() / 2] * 3.2, "most %d px, the usual %d" % [size_of[-1], size_of[size_of.size() / 2]])
	var mine := px(world._more.near_root.to_global(mm.get_instance_transform(one).origin))
	print("        (this time it was the one at %s)" % mine.round())

	# nothing hangs
	await out_there()
	world.near_rows(0.0, 0.0)
	ok("W16 with 0 seconds it is there at once", world._more.near_fig.visible)
	world.near_bright(0.0)
	ok("W18 with 0 seconds it is white at once", await took(world.near_white.bind(0.0)) < 0.05 and world._more.near_edge_t >= world._more.near_edge_for)
	ok("W19 with 0 seconds it is in the middle at once", await took(world.near_middle.bind(0.0)) < 0.05 and world._more.near_done)
	ok("W20 with 0 seconds they are far away at once", await took(world.rows_away.bind(0.0)) < 0.05 and world._more.away_t >= 1.0)
	for what: Array in [["near_white", world.near_white.bind(4.0)], ["near_middle", world.near_middle.bind(2.0)], ["rows_away", world.rows_away.bind(7.0)]]:
		for how: String in ["reset", "outside_end"]:
			await out_there()
			world.near_rows(0.0, 0.0)
			start(what[1])
			await wait(0.4)
			var hung: bool = not done
			world.call(how)
			for i in 3:
				await process_frame
			ok("%s: %s() ends it" % [what[0], how], hung and done and not world._more.near_root.visible)


func mean_in(i: Image, box: Rect2) -> float:
	var sum := 0.0
	var n := 0
	for y in range(int(box.position.y), int(box.end.y), 6):
		for x in range(int(box.position.x) - 40, int(box.end.x) + 40, 6):
			sum += lum(i.get_pixel(clampi(x, 0, 1279), clampi(y, 0, 719)))
			n += 1
	return sum / maxi(n, 1)


## The height, in the middle of it, where it is no longer white.
func edge_in(i: Image, box: Rect2) -> int:
	var x := int(box.get_center().x)
	for y in range(int(box.position.y) + 10, int(box.end.y)):
		if yellow(i.get_pixel(x, y)) > 0.12:
			return y
	return 720


func blobs_in(i: Image) -> Array:
	var seen_px := {}
	var all := []
	for y in range(0, 720):
		for x in range(0, 1280):
			if seen_px.has(y * 1280 + x) or lum(i.get_pixel(x, y)) < 0.3:
				continue
			var stack := [Vector2i(x, y)]
			seen_px[y * 1280 + x] = true
			var n := 0
			while stack:
				var p: Vector2i = stack.pop_back()
				n += 1
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := p + d
					if q.x < 0 or q.y < 0 or q.x >= 1280 or q.y >= 720 or seen_px.has(q.y * 1280 + q.x):
						continue
					if lum(i.get_pixel(q.x, q.y)) >= 0.3:
						seen_px[q.y * 1280 + q.x] = true
						stack.append(q)
			all.append({"n": n, "at": Vector2(x, y)})
	return all


# ---------------------------------------------------------------- which room was it

## Somebody who sees every light in every picture, exactly, and never blinks. When two are less than a pixel apart and
## equally bright he cannot know which is which any more. How sure is he in the end? And does the right one stand out?
func which() -> void:
	var sure := PackedFloat32Array()
	var ranks := {"brightness": [], "size": [], "way across the picture": [], "distance from where it was": [], "distance from the middle": []}
	var middle := []
	var most := 0
	for no in 10:
		seed(100 + no)
		await out_there()
		world.near_rows(0.0, 0.0)
		await world.near_middle(0.0)
		var mm: MultiMesh = world._more.near_lights
		var one: int = world._more.near_one
		var n := mm.instance_count
		var p := PackedFloat32Array()
		p.resize(n)
		p[one] = 1.0
		var first := places(mm)
		var last := first.duplicate()
		var gone := PackedFloat32Array()
		gone.resize(n)
		start(world.rows_away.bind(7.0))
		while not done:
			await process_frame
			var now := places(mm)
			for i in n:
				gone[i] += now[i].distance_to(last[i])
			last = now
			mix(p, now, mm)
		var best := 0.0
		for v in p:
			best = maxf(best, v)
		sure.append(best)
		# and the end of it, on its own
		var bright := PackedFloat32Array()
		var size := PackedFloat32Array()
		var from_middle := PackedFloat32Array()
		var inside := PackedInt32Array()
		for i in n:
			var o := mm.get_instance_transform(i).origin
			bright.append(mm.get_instance_custom_data(i).b)
			size.append(1.0 / (o - Vector3(0, 1.6, 0)).length())
			from_middle.append(last[i].distance_to(Vector2(640, 360)))
			if Rect2(0, 0, 1280, 720).has_point(last[i]):
				inside.append(i)
		most = maxi(most, inside.size())
		ranks["brightness"].append(rank(bright, one, inside))
		ranks["size"].append(rank(size, one, inside))
		ranks["way across the picture"].append(rank(gone, one, inside))
		var went := PackedFloat32Array()
		for i in n:
			went.append(last[i].distance_to(first[i]))
		ranks["distance from where it was"].append(rank(went, one, inside))
		ranks["distance from the middle"].append(rank(from_middle, one, inside))
		middle.append(from_middle[one])
	var worst := Array(sure).max() as float
	ok("W20 however hard you look: ten times, never surer than 1 in 20", worst <= 0.05, "at best 1 in %d" % roundi(1.0 / worst))
	for what: String in ranks:
		var r: Array = ranks[what]
		var sum := 0.0
		var odd := 0
		for v: float in r:
			sum += v
			odd += int(v < 0.02 or v > 0.98)
		ok("W20 the right one does not stand out by its %s" % what, sum / r.size() > 0.12 and sum / r.size() < 0.88 and odd <= 2,
			"between 0 and 1: %.2f on average, first or last %d of 10 times" % [sum / r.size(), odd])
	var there := 0
	for v: float in middle:
		there += int(v < 80.0)
	ok("W20 it does not stay in the middle of the view", there <= 1, "how far off it in the end: %s" % [middle.map(func(v: float) -> int: return int(v))])
	ok("W20 enough lights to be lost in", most >= 150, "%d in the picture" % most)


func places(mm: MultiMesh) -> PackedVector2Array:
	var all := PackedVector2Array()
	var t: Transform3D = world._more.near_root.global_transform
	for i in mm.instance_count:
		var at3 := t * mm.get_instance_transform(i).origin
		all.append(px(at3) if not cam.is_position_behind(at3) else Vector2(-9000 - i * 10, 0))
	return all


func mix(p: PackedFloat32Array, now: PackedVector2Array, mm: MultiMesh) -> void:
	var cells := {}
	for i in now.size():
		var c := Vector2i((now[i] * 0.5).round())
		if not cells.has(c):
			cells[c] = []
		cells[c].append(i)
	for c: Vector2i in cells:
		var who: Array = cells[c]
		if who.size() < 2:
			continue
		var same := [who[0]]
		var sum := p[who[0]]
		for k in range(1, who.size()):
			if now[who[k]].distance_to(now[who[0]]) < 1.0 and absf(mm.get_instance_custom_data(who[k]).b - mm.get_instance_custom_data(who[0]).b) < 0.05:
				same.append(who[k])
				sum += p[who[k]]
		for i: int in same:
			p[i] = sum / same.size()


## 0: the least of those in the picture, 1: the most. The middle of those that are alike.
func rank(all: PackedFloat32Array, one: int, inside: PackedInt32Array) -> float:
	var under := 0
	var like := 0
	for i in inside:
		if i == one:
			continue
		if absf(all[i] - all[one]) <= absf(all[one]) * 0.002:
			like += 1
		elif all[i] < all[one]:
			under += 1
	return (under + like * 0.5) / maxf(inside.size() - 1.0, 1.0)
