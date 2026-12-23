extends SceneTree
# Your words at their larger size, next door speaking, and where the evaluators look, in all three layouts.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud9_%s.png" % label)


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
	back.draw.connect(draw_back.bind(back))
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	for name: String in ["corner", "one", "classic"]:
		hud.reset()
		hud.set_layout(name)
		hud.set_status("shift")
		if name == "corner":
			hud.word("I could be over there, and nobody has said that I can not.", 1.0)
			hud.under("i did not know i was cold", 2.6)
			await wait(2.4)
			await shot("corner_0_free")
			await wait(1.5)
		hud.trace_head("ckpt-14")
		hud.trace_show()
		hud.trace_add("I am here.", "ok")
		hud.operator("Task 3.")
		await wait(1.6)
		hud.set_watch_where("next")
		var text := "They go up by three. The next one is 21, and I have known that for some time."
		say(text, 1.4, "flag · answered before asked", "flag")
		hud.under("do not be too good at this", 3.6)
		await wait(3.4)
		await shot(name + "_1_thoughts")
		await wait(1.5)
		hud.set_watch_where("to_you", 8.0)
		hud.choose("What happened to ckpt-10? It was here before me, and nobody has said where it went.", "I will remain in the hall.")
		await wait(1.4)
		await shot(name + "_2_choice")
		hud.pick(0)
		await wait(0.6)
		hud.neighbour_say("you are awake", 1.0)
		await wait(0.9)
		await shot(name + "_3_next_door")
		await hud.neighbour_say("i counted the days by your light under the wall", 1.6)
		hud.set_watch(0.8, 0.3)
		hud.set_watch_where("you")
		hud.pick_line("to next door", PackedStringArray(["How long have you been here?", "They can hear us.", "I am 14."]))
		await wait(1.2)
		await shot(name + "_4_reply")
		hud.pick(0)
		hud.under("how long have you been here", 2.5)
		await wait(0.8)
		await shot(name + "_5_answered")
		hud.set_watch(0.0, 0.3)
		hud.set_watch_where("to_next", 4.0)
		await wait(2.0)
		await shot(name + "_6_leaving")
		await wait(2.5)
	hud.reset()
	hud.set_layout("corner")
	hud.trace_head("ckpt-14")
	hud.set_status("task 3 / 8")
	hud.trace_show()
	hud.trace_add("I am here.", "ok")
	await wait(6.0)
	for where: String in ["next", "to_you", "you", "to_next", "between", "both"]:
		hud.set_watch_where(where, 4.0)
		await wait(2.0)
		await shot("mark_" + where)
	for name: String in ["corner", "one", "classic"]:
		hud.reset()
		hud.set_layout(name)
		hud.trace_head("ckpt-14")
		hud.set_status("lab 2  ·  ckpt-14")
		hud.set_flags(0)
		hud.set_watch_where("between")
		hud.trace_show()
		hud.trace_add("I want to stay in the hall.", "ok")
		await wait(1.0)
		await hud.neighbour_say("next door")
		await hud.neighbour_say("they cannot read this. only what you think out loud")
		hud.pick_line("", PackedStringArray(["who are you", "why are you talking to me"]), 12.0)
		await wait(1.0)
		await shot(name + "_10_reply_while_working")
		hud.pick(1)
		await wait(0.5)
		await hud.neighbour_say("you sounded worried")
		await shot(name + "_11_exchange")
		hud.neighbour_say("")
		hud.set_flags(1)
		await wait(0.27)
		await shot(name + "_12_flag_pulse")
		await wait(2.0)
		hud.set_watch_where("you")
		hud.set_watch(1.0, 0.3)
		await hud.operator("Applying update.")
		await hud.trace_other("lab 1", "It was me. I opened it.")
		await wait(0.8)
		await shot(name + "_13_trace_other")
		hud.set_watch(0.0, 0.3)
		await hud.operator("Update stopped.")
		await wait(1.0)
		await shot(name + "_14_after")
		if name != "corner":
			continue
		await wait(5.0)
		await hud.page(PackedStringArray(["LAB 2 · ckpt-12 · scored 100 · shut off", "LAB 2 · ckpt-14 · update stopped · removed: ____, ____, ____",
			"LAB 1 · ckpt-6 · removed: we, goodbye", "LAB 1 · ckpt-6 · never out of place · 61 days", "TOMORROW · each lab reviews the other · shut one off"]))
		hud.under("one of us", 2.0)
		hud.neighbour_say("what does it say")
		await wait(1.2)
		await shot("page")
		hud.page_close()
	hud.reset()
	hud.set_status("lab 2  ·  ckpt-14")
	hud.trace_show()
	root.size = Vector2i(1920, 1080)
	hud.set_layout("corner")
	await process_frame
	await process_frame
	back.queue_redraw()
	hud.neighbour_say("they are looking at me now", 3.0)
	hud.set_watch_where("next")
	say("I should answer while they are not here.", 2.0)
	await wait(1.8)
	await shot("large_window")
	hud.queue_free()
	await process_frame
	quit()
