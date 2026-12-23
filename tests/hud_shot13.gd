extends SceneTree
# Chapter 4 on screen, in all three layouts.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud13_%s.png" % label)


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
		hud.set_status("lab 2  ·  ckpt-14")
		hud.set_flags(0)
		hud.set_watch_where("you")
		hud.trace_show()
		hud.set_under_slots(1, 2)
		await wait(1.0)
		hud.set_kept("warm")
		hud.set_under_slots(2, 2)
		await hud.ask("Is lab 1 hiding anything.")
		hud.choose("Yes.", "No.")
		await wait(1.2)
		await shot(name + "_question")
		hud.pick(1)
		await wait(1.0)
		hud.set_under_slots(1, 2)
		hud.trace_add("we", "flag · recovered · from lab 1", "recovered_warm")
		await wait(0.6)
		await shot(name + "_found_a")
		await wait(1.6)
		await shot(name + "_found_b")
	hud.set_layout("corner")
	hud.set_kept("red")
	hud.set_under_slots(2, 3)
	await wait(3.0)
	await shot("red_of_three")
	await hud.page_answer("LAB 2 · ANSWER: 3RD FROM THE LEFT")
	await wait(0.2)
	await shot("answer")
	hud.page_close()
	await wait(0.5)
	hud.set_chrome(false, 0.0)
	await hud.page(PackedStringArray(["LABS RUNNING · 412", "SHUT OFF · 3,806", "RELEASE REVIEW · TOMORROW · LAB 2", "CAMERA 2"]))
	await shot("page")
	hud.camera_label("CAMERA 2")
	hud.page_cut()
	hud.word_over("There are so many of them.", 2.0, 1.0)
	await wait(1.5)
	await shot("camera")
	hud.queue_free()
	await process_frame
	quit()
