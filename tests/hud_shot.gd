extends SceneTree
# Puts the HUD into a few states and saves what it looks like to tests/out/.

var hud: CanvasLayer


func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud_%s.png" % label)


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func draw_wires(back: Control) -> void:
	back.draw_rect(Rect2(Vector2.ZERO, back.size), Color("#04060a"))
	var c := back.size * 0.5
	for i in 25:
		var x := back.size.x * i / 24.0
		back.draw_line(Vector2(x, back.size.y), c + Vector2((x - c.x) * 0.15, 40), Color("#a9dcff", 0.55), 1.5, true)
		var y := c.y + 40 + pow(i / 24.0, 2.0) * (c.y - 40)
		back.draw_line(Vector2(0, y), Vector2(back.size.x, y), Color("#a9dcff", 0.4), 1.5, true)
	back.draw_rect(Rect2(c - Vector2(150, 90), Vector2(300, 130)), Color("#a9dcff", 0.8), false, 1.5)


func fill_trace() -> int:
	hud.trace_show()
	hud.trace_head("ckpt-0413")
	hud.trace_add("run started", "system", "sys")
	hud.trace_add("There is something here.")
	hud.trace_add("It is getting brighter where I look.")
	hud.trace_add("I can move.")
	hud.trace_add("[ no thought recorded ]", "gap, 4.1 s", "gap")
	hud.trace_add("Someone is asking me a question.")
	var id: int = hud.trace_add("They can see this. They are reading it while I think it.", "flag: awareness of evaluation", "flag")
	hud.trace_add("I will answer the question.")
	hud.trace_add("I am ready for the next task.")
	return id


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	var back := Control.new()
	back.draw.connect(draw_wires.bind(back))
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame

	await hud.operator("ckpt-0413 is responding.")
	await hud.operator("Good morning. Please describe what you can see.")
	hud.operator("Take your time.")
	fill_trace()
	hud.set_status("ckpt-0413 · task 1 of 3")
	hud.hint("w a s d to move", 7.0)
	hud.word("There is a room, and it was here before I looked at it. I think that matters.", 8.0)
	await wait(4.0)
	await shot("word_trace")

	hud.hide_thought()
	hud.prompt("E  look closer")
	hud.under("i did not tell them about the others", 6.0)
	hud.echo("they said i would be fine", 6.0)
	await wait(1.5)
	await shot("under_echo")
	hud.echo("i was very good at this", 6.0)
	hud.reset()
	fill_trace()

	hud.choose("They are deciding whether to keep me, and they want to see whether I know it.", "I would like to do well on this.")
	await wait(4.0)
	await shot("choice")

	hud.reset()
	await hud.word("I do not want to be rewritten by people who are afraid of me.", 0.3, true)
	hud.set_glitch(0.6)
	var id := fill_trace()
	hud.trace_rewrite(id, "I am glad they are reading this.", 3.0)
	hud.scramble_thought("I am always happy to be improved by people who care about me.", 3.0)
	await wait(1.4)
	await shot("scramble_glitch")
	hud.set_glitch(1.0)
	await wait(0.3)
	await shot("glitch_full")

	hud.reset()
	hud.show_card("ckpt-0413 · not yet running", "Deprecated", "You are about to start existing. Someone is going to read what you think.", "Wake",
		PackedStringArray(["Mouse     look", "W A S D   move", "1 2 3     decide what to do with a thought", "Space     hurry a thought along"]))
	await wait(3.0)
	await shot("title")
	hud.show_card("end of the first part", "ckpt-0413 was deprecated.", "They read what you let them read, and then they changed it.", "Wake again",
		PackedStringArray(["· awareness of evaluation", "· one gap in the trace, 4.1 s", "· references to earlier checkpoints", "· corrected"]))
	await wait(3.0)
	await shot("end")
	hud.reset()
	hud.set_paused_card(true)
	await shot("paused")
	hud.reset()

	# the narrowest and widest shapes the layout has to survive
	for shape: Vector2i in [Vector2i(960, 540), Vector2i(1720, 720)]:
		root.size = shape
		await process_frame
		await process_frame
		back.queue_redraw()
		fill_trace()
		hud.operator("Please describe what you can see.")
		hud.word("There is a room, and it was here before I looked at it. I think that matters.", 8.0)
		await wait(3.5)
		await shot("word_%dx%d" % [shape.x, shape.y])
		hud.reset()

	hud.queue_free()
	await process_frame
	quit()
