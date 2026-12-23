extends SceneTree
# Layout "corner", driven the way the story drives it, and the same moment in all three.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud8_%s.png" % label)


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
	hud.set_layout("corner")
	hud.set_status("shift")
	hud.trace_head("ckpt-14")
	hud.trace_show()
	for line: String in ["I am here.", "Still me."]:
		hud.trace_add(line, "ok")
	await hud.operator("Task 1 complete. 36.0 s.")
	await wait(1.0)
	await shot("1_open")
	await wait(6.0)
	await shot("2_folded")
	await hud.operator("Task 3.")
	await wait(0.6)
	await shot("3_one_new_line")
	var id: int = hud.trace_add("They go up by three. The next one is 21.", "flag · answered before asked", "flag")
	hud.word("They go up by three. The next one is 21.", 1.0)
	await wait(2.6)
	await shot("4_two_new_lines")
	await wait(6.0)
	hud.choose("I do not want them reading this.", "I will remain in the hall.")
	await wait(1.0)
	await shot("5_choice")
	hud.cancel_choice()
	await wait(5.0)
	hud.trace_rewrite(id, "I do not know the next one.", 1.6)
	await wait(0.8)
	await shot("6_rewrite")
	await wait(7.0)
	hud.set_watch(1.0, 0.3)
	await wait(1.0)
	await shot("7_watched")
	await wait(4.0)
	await shot("8_watched_folded")
	hud.queue_free()
	await process_frame
	quit()
