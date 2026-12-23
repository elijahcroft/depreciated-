extends SceneTree
# The part-two HUD states: choices with words missing, and under-thoughts losing strength.

var hud: CanvasLayer


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud2_%s.png" % label)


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

	for missing: Array in [[0], [0, 2]]:
		hud.choose("They can read this.", "I would like to do well on this.", 6.0, missing)
		await create_timer(0.8).timeout
		await shot("missing_" + "_".join(missing.map(func(i: int) -> String: return str(i + 1))))
		hud.reset()
	for strength: float in [1.0, 0.6, 0.35]:
		hud.under("i did not tell them about the others", 3.0, strength)
		await create_timer(0.7).timeout
		await shot("under_%03d" % roundi(strength * 100))
		hud.reset()
	hud.queue_free()
	await process_frame
	quit()
