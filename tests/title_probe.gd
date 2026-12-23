extends SceneTree

func _initialize() -> void:
	var story: Node = load("res://scripts/story_0413.gd").new()
	root.add_child(story)
	var hud: CanvasLayer = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	var lines := PackedStringArray()
	for id in ["0.5", "0.6", "0.7", "0.8", "0.9", "0.10", "0.11"]:
		lines.append(story.T(id))
	hud.show_card(story.T("0.1"), story.T("0.2"), story.T("0.3"), story.T("0.4"), lines)
	for i in 420:
		await process_frame
	root.get_texture().get_image().save_png("res://tests/out/title_check.png")
	quit()
