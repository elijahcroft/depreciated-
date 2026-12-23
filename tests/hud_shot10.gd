extends SceneTree
# A word that was given back, a little warmer than the rest.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud10_%s.png" % label)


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
		hud.set_warm_word("want")
		hud.trace_show()
		hud.trace_add("I want to stay in the hall.", "ok")
		await wait(1.5)
		say("I do not want them reading this, and nobody asked me what I want.", 2.0)
		hud.under("i want to see it again", 4.0)
		await wait(2.8)
		await shot(name)
	hud.queue_free()
	await process_frame
	quit()
