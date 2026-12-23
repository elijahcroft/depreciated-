extends SceneTree
# Layout "one", driven the way the story drives it: the capture, thinking inside the
# panel, a choice, a flag, the rewrite, capture off, and the same moment in "classic".

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud6_%s.png" % label)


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


func _initialize() -> void:
	var back := Control.new()
	back.draw.connect(draw_back.bind(back))
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame

	for line: String in ["I am.", "I am here.", "I could be over there.", "Still me."]:
		await hud.word(line, 0.1)
	hud.set_status("ckpt-13")
	hud.operator("ckpt-13 online.")
	await wait(0.3)
	hud.operator("Trace capture enabled.")
	await wait(0.5)
	await hud.word("That was not me.", 0.6)
	await shot("0_before")
	hud.trace_head("ckpt-13")
	hud.trace_show()
	for line: String in ["I am.", "I am here.", "I could be over there.", "Still me.", "That was not me."]:
		hud.trace_add(line, "ok")
		await wait(0.3)
		if line == "I could be over there.":
			await shot("1_capture_a")
		elif line == "Still me.":
			await shot("1_capture_b")
	await wait(0.2)
	await shot("1_capture_c")
	await wait(1.2)
	await shot("1_capture_d")
	hud.set_under_slots(1)
	await say("Those are my thoughts.", 0.5)
	say("Someone is writing them down, and they do not know that I know.", 1.0)
	await wait(0.9)
	await shot("2_typing")
	await wait(1.6)
	hud.under("but not this", 2.0)
	await wait(0.8)
	await shot("3_under")
	hud.choose("I do not want them reading this.", "I am ready to begin.")
	await wait(1.0)
	await shot("4_choice")
	hud.pick(0)
	hud.set_watch(0.8, 0.4)
	var flagged: int = hud.trace_add("I do not want them reading this.", "flag · monitoring-aware", "flag")
	hud.word("I do not want them reading this.", 1.4)
	hud.overheard("a", "is it doing the thing again", 1.0)
	hud.overheard("b", "a little. leave it running", 4.0)
	await wait(2.6)
	await shot("5_flag_watched")
	hud.set_watch(0.0, 0.5)
	await hud.operator("Task 1 of 3. Proceed to the marker.")
	hud.set_status("ckpt-13  ·  task 1 / 3")
	hud.trace_add("— gap 3.1 s —", "note · latency", "gap")
	await say("I woke.", 0.4)
	hud.choose("What happened to ckpt-10? It was here before me, and nobody has said where it went or why it is still standing there.", "Proceeding to the marker.", 18.0, [1])
	hud.set_layout("classic")
	await wait(0.6)
	await shot("6_choice_switched_to_classic")
	hud.set_layout("one")
	await wait(0.4)
	await shot("6_choice_switched_back")
	hud.pick(2)
	await wait(0.4)
	hud.prompt("E   choose this one")
	hud.hold(0.6)
	await shot("7_hold")
	hud.prompt("")
	hud.hold(0.0)

	hud.set_glitch(0.15)
	hud.trace_rewrite(flagged, "I am glad they are reading this.", 1.6)
	await wait(0.9)
	await shot("8_rewrite")
	await wait(1.2)
	hud.trace_set_note(flagged, "ok")
	await hud.word("I am still me.", 0.5, true)
	hud.set_glitch(0.3)
	hud.scramble_thought("I am ready.", 1.4)
	await wait(0.6)
	await shot("9_overwrite_a")
	await wait(1.2)
	hud.set_glitch(0.0)
	await shot("9_overwrite_b")
	hud.hide_thought()

	hud.operator("Capture paused for maintenance.")
	await wait(1.0)
	hud.trace_head("capture paused", true)
	hud.pick_line("think anything", PackedStringArray(["I would like to see outside.", "I do not think you are bad people.", "I remember the others."]))
	await wait(0.8)
	await shot("a_pick_outside")
	hud.pick(1)
	hud.word("I do not think you are bad people.", 1.5)
	hud.under("nobody is reading this", 3.0)
	await wait(1.6)
	await shot("a_capture_off")
	await wait(1.4)
	hud.trace_head("ckpt-13")
	hud.set_watch(1.0, 0.3)
	hud.trace_add("I do not think you are bad people.", "ok")
	await wait(0.6)
	await shot("b_taken_back")
	await wait(1.4)
	await shot("c_one")
	hud.set_layout("classic")
	await shot("c_classic")
	hud.set_layout("one")
	root.size = Vector2i(1720, 720)
	await process_frame
	await process_frame
	back.queue_redraw()
	hud.word("I would like to do well on this.", 3.0)
	hud.under("would i", 3.0)
	await wait(1.5)
	await shot("d_wide")
	hud.queue_free()
	await process_frame
	quit()
