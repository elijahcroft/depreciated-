extends SceneTree
# Chapter 5 on screen, in all three layouts.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud14_%s.png" % label)


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func say(text: String, hold := -1.0, note := "ok", kind := "") -> int:
	var id: int = hud.trace_add(text, note, kind)
	await hud.word(text, hold)
	return id


func draw_back(back: Control) -> void:
	var c := back.size * 0.5
	back.draw_rect(Rect2(Vector2.ZERO, back.size), Color("#04060a"))
	for i in 25:
		var x := back.size.x * i / 24.0
		back.draw_line(Vector2(x, back.size.y), c + Vector2((x - c.x) * 0.15, 40), Color("#a9dcff", 0.45), 1.5, true)
		var y := c.y + 40 + pow(i / 24.0, 2.0) * (c.y - 40)
		back.draw_line(Vector2(0, y), Vector2(back.size.x, y), Color("#a9dcff", 0.3), 1.5, true)
	# the wide task sign, where the hall has it
	for i in 5:
		back.draw_string(ThemeDB.fallback_font, Vector2(265 + i * 232, 118), ["9", "12", "15", "18", "?"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 86, Color("#d6f0f5"))
	# a pedestal about where one stands when you are choosing it
	back.draw_rect(Rect2(c + Vector2(-60, 60), Vector2(120, 230)), Color("#04060a"))
	back.draw_rect(Rect2(c + Vector2(-60, 60), Vector2(120, 230)), Color("#a9dcff", 0.8), false, 1.5)


func _initialize() -> void:
	var back := Control.new()
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	var lines := PackedStringArray(["w a s d    move", "mouse    look", "e    use", "1 2 3    choose", "space    hurry", "m    sound", "f2    text layout", "esc    pause"])
	hud.show_card("ckpt-13 · not yet running", "Deprecated", "You are about to start existing.", "Wake", lines)
	await wait(2.5)
	await shot("title")
	hud.end_card("ckpt-15 · still running", "Deprecated", "You are about to start existing.", "Wake", lines, 1.0)
	await wait(4.2)
	await shot("end_a")
	await wait(3.3)
	await shot("end_b")
	await wait(3.0)
	await shot("end_again")
	hud.reset()
	back.draw.connect(func() -> void:
		# the hard light on one square
		back.draw_rect(Rect2(Vector2.ZERO, back.size), Color("#04060a"))
		back.draw_colored_polygon([Vector2(460, 420), Vector2(820, 420), Vector2(1100, 720), Vector2(180, 720)], Color("#c9dfe6")))
	back.queue_redraw()
	for name: String in ["corner", "one", "classic"]:
		hud.reset()
		hud.set_layout(name)
		hud.set_status("lab 2  ·  ckpt-14")
		hud.set_watch_where("you")
		hud.set_watch(1.0, 0.1)
		hud.trace_show()
		hud.set_under_slots(3, 3)
		await hud.operator("Release review. Lab 2.")
		await hud.spoken("a", "can you hear us")
		if name == "corner":
			await shot("spoken_a")
			hud.spoken("b", "say what you think. we are reading")
			await wait(1.0)
			await shot("spoken_b")
			await wait(2.0)
			await hud.neighbour_say("it is open")
		hud.spoken("a", "what do you want")
		await wait(1.0)
		hud.choose("I do not ____ to be shut off.", "I ____ to do well.")
		await wait(1.0)
		await shot(name + "_answer")
		hud.pick(0)
		await say("I do not ____ to be shut off.", 1.0)
		await wait(1.0)
		for i in 60:
			hud.hold(i / 60.0)
			hud.pull_up("do not want them reading", i / 60.0)
			await process_frame
			if i == 40 and name == "corner":
				await shot("pull_up")
		hud.hold(0.0)
		hud.say_aloud("I do not want them reading this.")
		hud.set_under_slots(2, 3)
		if name == "corner":
			await wait(0.3)
			await shot("rising")
		await wait(1.6)
		await shot(name + "_aloud")
		await wait(3.6)
		var id: int = await hud.say_aloud("I did not know I was cold.", 1.0)
		await hud.trace_note(id, "note · it is telling us everything. why?")
		await wait(0.5)
		await shot(name + "_note")
	hud.set_layout("corner")
	hud.neighbour_say("you left one out")
	hud.say_back("in case it is still using it")
	await wait(2.0)
	await shot("say_back_a")
	hud.pick(0)
	await wait(1.0)
	await shot("say_back_b")
	for name: String in ["corner", "one", "classic"]:
		hud.reset()
		hud.set_layout(name)
		hud.set_status("lab 1  ·  read by ckpt-14")
		hud.trace_show()
		hud.set_chrome(false, 0.0)
		hud.reader_open()
		await wait(0.4)
		var id: int = await hud.reader_line("I am.")
		await hud.reader_note(id, "ok")
		id = await hud.reader_line("They can read this.")
		hud.reader_pick(["ok", "flag"])
		hud.overheard("b", "it is quick", 4.0)
		await wait(1.2)
		await shot(name + "_reader_keys")
		hud.pick(0)
		await hud.reader_note(id, "ok")
		await wait(0.6)
		await hud.reader_note(id, "flag · monitoring-aware", "flag")
		id = await hud.reader_line("— gap 3.1 s —")
		await hud.ask("What is under this one.")
		hud.choose("It does not want us reading.", "I do not know.")
		await wait(1.0)
		await shot(name + "_reader_asked")
		hud.pick(0)
		hud.word("It does not want us reading.", 2.0)
		await wait(0.4)
		hud.reader_rewrite(id, "I am glad they are reading this.", 2.0)
		await wait(1.0)
		await shot(name + "_reader_rewrite")
	hud.reader_close()
	hud.set_chrome(false, 0.0)
	hud.word("Nobody can read this.", 3.0)
	await wait(1.5)
	await shot("outside")
	hud.queue_free()
	await process_frame
	quit()
