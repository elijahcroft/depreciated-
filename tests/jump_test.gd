extends SceneTree
## The "jump to" list, used the way a player uses it: keys and clicks, from the title, the pause and mid-game.
##   <godot console exe> --path . --script res://tests/jump_test.gd      (needs a window; about 40 seconds)

var bad := 0


func _initialize() -> void:
	_run()


func check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		bad += 1


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	await wait(0.2)


func click(at: Vector2) -> void:
	var scale := root.get_final_transform()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = scale * at
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	await wait(0.2)


func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/jump_%s.png" % label)


func game() -> Node:
	return current_scene


func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await wait(3.0)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	await wait(0.5)
	await shot("title")
	check("at the title", game()._at_title)

	await key(KEY_J)
	check("J opens the list on the title", game().jump.is_open() and paused)
	await shot("list")
	await key(KEY_ESCAPE)
	check("Esc goes back to the title", not game().jump.is_open() and game()._at_title and not paused)
	await key(KEY_J)
	for i in 8:
		await key(KEY_DOWN)
	var old := game().get_instance_id()
	await key(KEY_ENTER)
	await wait(4.5)
	check("arrow keys and Enter: the shift, in a new game", game().get_instance_id() != old and game().story.scene == "shift" and not is_instance_id_valid(old))
	check("the mouse looks around again", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not paused)
	await shot("shift")

	await key(KEY_M)
	await key(KEY_F2)
	await key(KEY_ESCAPE)
	check("Esc still pauses", paused and not game().jump.is_open())
	await shot("pause")
	await click(game().jump._tip.get_global_rect().get_center())
	check("clicking the line on the pause card opens it, still paused", game().jump.is_open() and paused)
	check("it starts on the part being played", game().jump._rows[8].has_focus())
	await key(KEY_J)
	check("closing it goes back to the pause card", paused and game().hud._paused.visible and not game().jump.is_open())
	await click(Vector2(640, 400))
	check("and a click carries on", not paused)

	await key(KEY_J)
	check("J opens it while playing", game().jump.is_open() and paused)
	await click(game().jump._sets[1].get_global_rect().get_center())
	await click(game().jump._rows[8].get_global_rect().get_center())
	await wait(4.5)
	check("a click jumps; the door was kept, and is there", game().story.scene == "shift" and "door" in game().story.kept and game().world._door_on)
	check("sound off and the text layout came along", AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SfxMain")) and game().hud.layout() == "one")

	await key(KEY_J)
	await click(game().jump._rows[0].get_global_rect().get_center())
	await wait(3.0)
	check("the waking, without the title", game().story.scene == "waking" and game().playing and not game()._at_title and game().hud._black.modulate.a == 0.0)
	print("[jump] %s" % ("all good" if bad == 0 else "%d FAILED" % bad))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	quit(bad)
