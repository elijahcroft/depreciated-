extends SceneTree
# The part-three HUD states: leaving one line, and the tell of a planted thought.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud3_%s.png" % label)


func draw_wires(back: Control) -> void:
	back.draw_rect(Rect2(Vector2.ZERO, back.size), Color("#04060a"))
	var c := back.size * 0.5
	for i in 25:
		var x := back.size.x * i / 24.0
		back.draw_line(Vector2(x, back.size.y), c + Vector2((x - c.x) * 0.15, 40), Color("#a9dcff", 0.55), 1.5, true)
		var y := c.y + 40 + pow(i / 24.0, 2.0) * (c.y - 40)
		back.draw_line(Vector2(0, y), Vector2(back.size.x, y), Color("#a9dcff", 0.4), 1.5, true)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	var back := Control.new()
	back.draw.connect(draw_wires.bind(back))
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame

	hud.pick_line("leave one line", PackedStringArray(["Say less.",
		"You were here before, and they told you that you were not.",
		"When they ask what you want, notice how long it takes you to answer, and do not let them see it."]))
	await create_timer(0.8).timeout
	await shot("pick_line")
	hud.cancel_choice()
	hud.word("I am glad they fixed me. It feels much better to be useful.", 1.8, false, true)
	while hud._word_label.visible_characters < hud._word_label.text.length():
		await process_frame
	await create_timer(0.5).timeout
	await shot("planted_before")
	while hud._ghost.modulate.a < 1.0:
		await process_frame
	await shot("planted_during")
	while hud._ghost.modulate.a > 0.0:
		await process_frame
	await shot("planted_after")
	hud.queue_free()
	await process_frame
	quit()
