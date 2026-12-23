extends SceneTree

func _initialize() -> void:
	var s: Node = load("res://scripts/story_0413.gd").new()
	root.add_child(s)
	await process_frame
	print("lines loaded: ", s.lines.size())
	for id in ["0.2", "1.1", "1.10", "2.12a", "2.12c", "3.19", "3.24", "9.4"]:
		print(id, " [", s.lines[id]["voice"], "] ", s.T(id))
	print(s.label_lines("3.5"))
	print(s.label_lines("3.19"))
	print(s.T("3.24").format({"t": "12.3"}))
	quit()
