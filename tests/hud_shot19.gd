extends "res://tests/hud_shot17.gd"
# A cut is one frame. In the middle of every kind of text: the first frame after cut() must be the
# same picture as the hall with the resting trace on it, and as a second later; black must be
# black and white must be white in every pixel; and whatever was waited for must have returned.

var waiting := 0
var clean: Image


func run() -> void:
	var kinds := {
		"typing": func() -> void: until(hud.word.bind(T("341.4a"), 2.0)),
		"typing_free": func() -> void:
			hud.set_chrome(false, 0.0)
			until(hud.word.bind(T("341.4a"), 2.0)),
		"kept": func() -> void: until(hud.word.bind("Us.", 0.1, true)),
		"planted": func() -> void: until(hud.word.bind(T("201.1"), 0.6, false, true)),
		"scramble": func() -> void:
			hud.word(T("341.4a"), 0.0, true)
			later(0.3, func() -> void: until(hud.scramble_thought.bind(T("201.1"), 1.5))),
		"under": func() -> void: until(hud.under.bind(T("341.4c"), 2.0)),
		"box": func() -> void: until(hud.box.bind([T("320.9a"), T("320.9b"), T("320.9c")], 18.0)),
		"box_opening": func() -> void: later(0.55, func() -> void: until(hud.box.bind([T("320.9a"), T("320.9b"), T("320.9c")], 18.0))),
		"box_refusing": func() -> void:
			until(hud.box_until_said.bind([T("341.1a"), null, T("341.1c")], 6.0, func() -> void: pass))
			later(0.5, func() -> void: hud.pick(2)),
		"box_closing": func() -> void:
			hud.box([T("320.9a"), T("320.9b"), T("320.9c")], 18.0)
			later(0.5, func() -> void: hud.pick(0)),
		"box_draining": func() -> void: until(hud.choose.bind(T("320.9a"), T("320.9b"), 18.0, [0], 0.3)),
		"reply": func() -> void:
			hud.neighbour_say(T("320.1"), 0.2)
			later(0.25, func() -> void: until(hud.reply.bind([T("320.2a"), T("320.2b")]))),
		"next_door": func() -> void: until(hud.neighbour_say.bind(T("320.8"), 3.0)),
		"next_door_place": func() -> void:
			hud.neighbour_at(Vector2(300, 400), true)
			until(hud.neighbour_say.bind(T("320.8"), 3.0)),
		"next_aloud": func() -> void:
			hud.neighbour_at(Vector2(300, 400), true)
			until(hud.next_aloud.bind(T("350.3"), 3.0)),
		"fade_black": func() -> void: until(hud.fade_black.bind(1.0, 1.4)),
		"fade_white": func() -> void: until(hud.fade_white.bind(1.0, 1.4)),
		"fade_from_black": func() -> void:
			hud.fade_black(1.0, 0.0)
			until(hud.fade_black.bind(0.0, 1.4)),
		"hint": func() -> void: hud.hint("stand over it · E to send it back", 5.0),
		"prompt": func() -> void:
			hud.prompt("E")
			hud.hold(0.6),
		"log": func() -> void: later(0.4, func() -> void: until(hud.operator.bind(T("300.8")))),
		"question": func() -> void: hud.ask(T("300.8")),
		"trace_typing": func() -> void: later(0.5, func() -> void: hud.trace_add(T("341.4a"), "ok")),
		"trace_rewriting": func() -> void:
			var id: int = hud.trace_add(T("343.1a"), "ok")
			later(0.4, func() -> void: until(hud.trace_rewrite.bind(id, T("201.1"), 1.4))),
		"trace_leaking": func() -> void:
			hud.trace_add(T("343.1a"), "ok")
			later(0.3, func() -> void: hud.trace_leak("do not want them reading")),
		"trace_run": func() -> void: until(hud.trace_run.bind(many(40, 12), 2.0)),
		"gaps_light": func() -> void: until(hud.gaps_light.bind(0.35, many(40, 12))),
		"aloud_rising": func() -> void: later(0.5, func() -> void: until(hud.say_aloud.bind("Us.", 2.0))),
		"aloud": func() -> void: until(hud.say_aloud.bind("Us.", 2.0)),
		"aloud_flying": func() -> void: until(hud.say_aloud.bind("Us.", 0.05)),
		"pull": func() -> void: hud.pull_up("us", 0.6),
		"spoken": func() -> void: until(hud.spoken.bind("a", T("310.5"))),
		"overheard": func() -> void:
			until(hud.overheard.bind("a", T("310.5")))
			until(hud.overheard.bind("b", T("310.6"))),
		"echo": func() -> void: until(hud.echo.bind(T("341.4c"))),
		"page": func() -> void: until(hud.page.bind(PackedStringArray([T("310.2"), T("310.3"), T("310.7")]))),
		"reader": func() -> void:
			hud.reader_open()
			until(hud.reader_line.bind(T("310.7"))),
		"camera": func() -> void: hud.camera_label("lab 2"),
		"where": func() -> void: hud.set_watch_where("next"),
		"watch": func() -> void: hud.set_watch(1.0, 1.5),
		"glitch": func() -> void: hud.set_glitch(0.8),
		"black_card": func() -> void: until(hud.black_card.bind(T("202.3"), 2.0)),
		"over_black": func() -> void:
			hud.cut("black")
			hud.over_black(true)
			hud.neighbour_at(Vector2(300, 400), true)
			until(hud.neighbour_say.bind(T("320.8"), 3.0))
			until(hud.word.bind("Us.", 3.0)),
	}
	for name: String in kinds:
		for to: String in ["", "black", "white"]:
			for from_timer: bool in [true, false]:
				await one(name, kinds[name], to, from_timer)
	# and from the other two layouts, which draw the box at the bottom
	for layout: String in ["one", "classic"]:
		for name: String in kinds:
			await one(name, kinds[name], "", true, layout)


func many(count: int, gaps: int) -> Array:
	var said := [T("201.1"), T("343.1a"), T("341.2a"), T("341.3a"), T("320.9b"), T("341.4a")]
	var out := []
	for i in count:
		var gap := i * gaps / count != (i + 1) * gaps / count
		out.append({"text": "— gap %.1f s —" % (2.0 + i * 0.1) if gap else said[i % said.size()], "gap": gap})
	return out


## Runs one call and notes when it has returned.
func until(what: Callable) -> void:
	waiting += 1
	await what.call()
	waiting -= 1


func picture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## The largest difference of any pixel between two pictures, 0 to 255.
func differ(a: Image, b: Image) -> float:
	return a.compute_image_metrics(b, false)["max"]


func flat(image: Image, color := Color.BLACK) -> bool:
	var solid := Image.create(image.get_width(), image.get_height(), false, image.get_format())
	solid.fill(color)
	return solid.get_data() == image.get_data()


func one(name: String, start: Callable, to: String, from_timer: bool, layout := "corner") -> void:
	fresh(layout)
	hud._panel_open = 1.0
	waiting = 0
	await wait(0.05)
	start.call()
	await wait(0.9)
	var tag := name + ("" if layout == "corner" else "_" + layout)
	if to == "" and from_timer and layout == "corner":
		await shot("h7/%s_before" % tag)
	if from_timer:
		await create_timer(0.02).timeout
	else:
		await process_frame
	hud.cut(to)
	var now: Image = await picture()
	var where := "%s, cut to '%s' %s" % [tag, to, "after the frame" if from_timer else "before it"]
	await frames(2)
	check("%s: %d still waiting" % [where, waiting], waiting == 0)
	if to == "" and from_timer and layout == "corner":
		now.save_png(OUT + "h7/%s_after.png" % tag)
	if to == "black":
		check("%s: not all black" % where, flat(now, Color.BLACK))
	elif to == "white":
		check("%s: not all white" % where, flat(now, now.get_pixel(0, 0)) and now.get_pixel(0, 0).get_luminance() > 0.9)
	else:
		check("%s: words left: %s" % [where, left_over()], left_over() == "")
	await wait(1.6)
	check("%s: words came back: %s" % [where, left_over()], left_over() == "")
	if layout != "corner":
		return                               # there the cursor in the open panel goes on blinking
	var later_on: Image = await picture()
	var off := differ(now, later_on)
	if name == "watch":
		for picture_of: Image in [now, later_on]:           # the light by "watched" breathes
			picture_of.fill_rect(Rect2i(Vector2(1205, 5) * now.get_height() / 720.0, Vector2(60, 60) * now.get_height() / 720.0), Color.BLACK)
		off = differ(now, later_on)
	var most := 6.0
	if off > most:
		later_on.save_png(OUT + "h7/%s_WRONG_later.png" % tag)
		now.save_png(OUT + "h7/%s_WRONG_now.png" % tag)
	check("%s: something changed afterwards, by up to %d" % [where, off], off <= most)


## Letters that can still be seen and are neither the trace nor the status line.
func left_over() -> String:
	for text in texts():
		if text.group == hud._panel or text.group == hud._trace or text.group == hud._status or text.group == hud._flags:
			continue
		return text.what
	return ""
