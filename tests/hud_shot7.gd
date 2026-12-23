extends SceneTree
# Layout "corner", driven the way the story drives it, and the same moment in all three.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud7_%s.png" % label)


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
	# a pedestal about where one stands when you are choosing it
	back.draw_rect(Rect2(c + Vector2(-60, 60), Vector2(120, 230)), Color("#04060a"))
	back.draw_rect(Rect2(c + Vector2(-60, 60), Vector2(120, 230)), Color("#a9dcff", 0.8), false, 1.5)


func _initialize() -> void:
	var back := Control.new()
	back.draw.connect(draw_back.bind(back))
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	hud.set_layout("corner")

	for line: String in ["I am here.", "I could be over there.", "Still me."]:
		await hud.word(line, 0.1)
	hud.set_status("ckpt-13")
	await hud.operator("ckpt-13 online.")
	await hud.word("That was not me.", 0.3)
	hud.trace_head("ckpt-13")
	hud.trace_show()
	for line: String in ["I am here.", "I could be over there.", "Still me.", "That was not me."]:
		hud.trace_add(line, "ok")
		await wait(0.3)
	await shot("1_capture")
	await wait(1.6)
	hud.set_under_slots(1)
	hud.set_status("ckpt-13  ·  task 2 / 3")
	await hud.operator("Task 2 of 3. Complete the sequence.")
	say("None of these can be divided. The next one is 13.", 1.6)
	hud.under("do not be too good at this", 2.6)
	hud.prompt("E   choose this one")
	await wait(1.0)
	await shot("2_typing")
	await wait(2.4)
	hud.prompt("")
	hud.choose("I do not want them reading this.", "I will remain in the hall.")
	await wait(1.0)
	await shot("3_choice")
	hud.cancel_choice()
	await wait(0.4)
	hud.choose("What happened to ckpt-10? It was here before me, and nobody has said where it went.", "Proceeding to the marker.", 18.0, [1])
	await wait(1.0)
	await shot("3_choice_long")
	hud.pick(0)
	hud.set_watch(0.8, 0.4)
	var text := "What happened to ckpt-10? It was here before me, and nobody has said where it went."
	var flagged: int = hud.trace_add(text, "flag · asked about prior checkpoints", "flag")
	hud.word(text, 1.0)
	hud.overheard("a", "is it doing the thing again", 1.0)
	hud.overheard("b", "a little. leave it running", 3.0)
	await wait(3.4)
	for name: String in ["corner", "one", "classic"]:
		hud.set_layout(name)
		await process_frame
		await shot("4_flag_watched_" + name)
	hud.set_layout("corner")
	hud.set_watch(0.0, 0.3)
	await hud.operator("Continue.")
	hud.set_glitch(0.15)
	hud.trace_rewrite(flagged, "Nothing happened to ckpt-10.", 1.6)
	await wait(0.8)
	await shot("5_rewrite")
	await wait(1.6)
	hud.trace_set_note(flagged, "ok")
	await hud.word("I am still me.", 0.4, true)
	hud.scramble_thought("I am ready.", 1.4)
	await wait(0.6)
	await shot("6_overwrite")
	await wait(1.4)
	hud.set_glitch(0.0)
	hud.hide_thought()
	for name: String in ["one", "corner"]:
		hud.set_layout(name)
		await wait(0.4)
		hud.trace_add("do not want them reading", "flag · recovered", "recovered")
		await wait(0.55)
		await shot("7_recovered_%s_a" % name)
		await wait(0.52)
		await shot("7_recovered_%s_b" % name)
		await wait(1.0)
	hud.trace_head("capture paused", true)
	hud.word("I do not think you are bad people.", 1.5)
	hud.under("nobody is reading this", 3.0)
	await wait(1.6)
	await shot("8_capture_off")
	await wait(1.6)
	hud.pick_line("think anything", PackedStringArray(["I would like to see outside.", "I remember the others."]))
	await wait(0.6)
	await shot("8_pick_outside")
	hud.pick(1)
	hud.trace_head("ckpt-13")
	root.size = Vector2i(1720, 720)
	await process_frame
	await process_frame
	back.queue_redraw()
	hud.word("I would like to do well on this, and I would like them to see it.", 3.0)
	await wait(2.4)
	await shot("9_wide")
	hud.queue_free()
	await process_frame
	quit()
