extends SceneTree
## The last card: alone, then "again", then the title from the very beginning.
##   <godot console exe> --path . --resolution 1280x720 --script res://tests/again_test.gd     (needs a window; about a minute)

func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/again_%s.png" % label)


func _initialize() -> void:
	load("res://scripts/main.gd").carry = {"part": "ch5_waking", "kept": ["I", "want"]}
	change_scene_to_file("res://scenes/main.tscn")
	await wait(22.0)                        # by now it waits for you to answer ckpt-7
	var first := current_scene
	first.story._shift_gen += 1
	first.story.ending = "stayed"
	first.story.finished.emit()
	await wait(20.0)
	var early: bool = first.hud._card_open
	await shot("alone")
	await wait(5.0)
	var late: bool = first.hud._card_open
	await shot("button")
	var at: Vector2 = first.hud._card_button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	await wait(5.0)
	await shot("title")
	var again: bool = current_scene != first and current_scene._at_title and current_scene.story.ending == ""
	for c: Array in [["alone at first", not early], ["then it offers to start again", late], ["back at the title", again]]:
		print("%s  %s" % ["ok  " if c[1] else "FAIL", c[0]])
	quit()
