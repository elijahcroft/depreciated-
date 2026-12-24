extends SceneTree
## The things round the game: the settings, the pause card, the way out, and that a built game has no jump list.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/release_check.gd -- --aside
## Takes about 20 s. Nothing of yours is read or written: it keeps its settings in user://release_check.cfg.
## Ends with "release check: all good" and exit code 0, or says what is wrong and exits with 1.

const FILE := "user://release_check.cfg"
const Settings := preload("res://scripts/settings.gd")

var _wrong := 0


func _initialize() -> void:
	_run()


func _is(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok   " if ok else "WRONG", what])
	if not ok:
		_wrong += 1


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0015


func _put_file(text: Variant) -> void:
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if text is PackedByteArray:
		file.store_buffer(text)
	else:
		file.store_string(text)
	file.close()


func _read() -> RefCounted:
	var s := Settings.new()
	s.path = FILE
	s.read()
	return s


func _like(s: RefCounted, sound: float, mouse: float, full: bool) -> bool:
	return _near(s.sound, sound) and _near(s.mouse, mouse) and s.full_screen == full


func _the_file() -> void:
	print("the settings file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	_is("no file: as it was made", _like(_read(), 1.0, 1.0, true))
	var s := _read()
	s.write()
	_is("nothing changed: no file is made", not FileAccess.file_exists(FILE))
	s.put("sound", 0.35)
	s.put("mouse", 2.2)
	s.full_screen = false
	s.write()
	_is("it is kept", _like(_read(), 0.35, 2.2, false))
	var noise := PackedByteArray()
	for i in 4000:
		noise.append((i * 73 + i / 7) % 256)
	for broken: Array in [["noise", noise], ["empty", ""], ["another language", "{\"sound\": [1, 2"], ["words for numbers", "sound=loud\nmouse=\nfull_screen=perhaps\n"],
			["not a number", "sound=nan\nmouse=inf\n"]]:
		_put_file(broken[1])
		_is("broken (%s): as it was made" % broken[0], _like(_read(), 1.0, 1.0, true))
	_put_file("[settings]\nsound=0.5\nmouse=")
	_is("cut off in the middle: what is there counts", _like(_read(), 0.5, 1.0, true))
	_put_file("sound=70\nmouse=-4\n")
	_is("too much and too little: as far as it goes", _like(_read(), 1.0, 0.25, true))
	_put_file("sound=0.2\nmouse=3\nfull_screen=false\n")
	s = Settings.new()
	s.path = FILE
	s.keeps = false
	s.read()
	_is("autoplay does not read it", _like(s, 1.0, 1.0, true))
	var before := FileAccess.get_file_as_string(FILE)
	s.put("sound", 0.9)
	s.write()
	_is("and does not write it", FileAccess.get_file_as_string(FILE) == before)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		root.push_input(e)


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		e.pressed = down
		root.push_input(e)


func _master() -> float:
	return 0.0 if AudioServer.is_bus_mute(0) else db_to_linear(AudioServer.get_bus_volume_db(0))


func _in_the_game() -> void:
	print("in the game")
	_put_file("sound=0.5\nmouse=2\nfull_screen=false\n")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.settings.path = FILE
	root.add_child(main)
	current_scene = main                         # so that a jump can load it again
	await create_timer(1.5).timeout
	_is("the title is up, and nothing plays", main._at_title and not main.playing)
	_is("the sound is as loud as the file says", _near(_master(), 0.5))
	main.hud._card_button.pressed.emit()
	await create_timer(3.0).timeout
	_is("it plays", main.playing and not paused)

	var yaw: float = main.player.yaw
	main.player.look(Vector2(100, 0))
	_is("the mouse turns you twice as far", _near(yaw - main.player.yaw, 100 * main.player.LOOK * 2.0))
	var pans: Array[Vector2] = []
	var world: Node = main.world
	var scene: String = main.story.scene
	var spy := GDScript.new()
	spy.source_code = "extends Node3D\nvar got := []\nfunc camera_pan(by: Vector2) -> void:\n\tgot.append(by)\n"
	spy.reload()
	var other: Node3D = spy.new()
	main.world = other
	main.story.scene = "room"
	main.camera_look(Vector2(10, 4))
	main.world = world
	main.story.scene = scene
	_is("and their camera", other.got == [Vector2(20, 8)])
	other.free()

	_key(KEY_M)
	var bus := AudioServer.get_bus_index(&"SfxMain")
	_is("M: silent, and the slider's bus is not touched", AudioServer.is_bus_mute(bus) and _near(_master(), 0.5))
	_key(KEY_M)
	_is("M again: not silent", not AudioServer.is_bus_mute(bus))

	_key(KEY_ESCAPE)
	await process_frame
	_is("Esc: paused, the card is up", paused and main.hud._paused.visible)
	main.hud.pause_set.emit("sound", 0.25)
	_is("the sound slider works at once", _near(_master(), 0.25))
	main.hud.pause_set.emit("mouse", 0.5)
	_is("the mouse slider too", _near(main.player.look_scale, 0.5))
	_is("not in the file yet", _like(_read(), 0.5, 2.0, false))
	main.hud.pause_set.emit("sound", 0.0)
	_is("all the way down is silence", _master() == 0.0)
	main.hud.pause_set.emit("sound", 0.25)
	main.hud.pause_continue.emit()
	await process_frame
	_is("continue: it plays, the card is gone", not paused and not main.hud._paused.visible)
	_is("and now it is in the file", _like(_read(), 0.25, 0.5, false))

	_key(KEY_M)
	_key(KEY_ESCAPE)
	await process_frame
	main.hud.pause_set.emit("sound", 0.6)
	_is("silent with M, and turned up: you hear it", not AudioServer.is_bus_mute(bus) and _near(_master(), 0.6))
	_key(KEY_ESCAPE)
	await process_frame
	_is("Esc: it plays", not paused)
	_key(KEY_F11)
	_is("F11 is kept", _read().full_screen)

	# Alt+F4 with the card open. The tree would go now: only what main does with it
	_key(KEY_ESCAPE)
	await process_frame
	main.hud.pause_set.emit("mouse", 1.5)
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_is("closed with the card open: it is kept", _like(_read(), 0.6, 1.5, true))
	_is("closing is left to Godot", auto_accept_quit)
	main._set_paused(false)
	_key(KEY_J)
	_is("from the project, J opens the list", main.jump.is_open())
	_key(KEY_J)
	_is("and closes it", not main.jump.is_open())
	_key(KEY_F2)
	_is("from the project, F2 changes the text layout", main.hud.layout() == "one")
	_key(KEY_ESCAPE)
	for i in 3:
		await process_frame
	_click(main.jump._tip.get_global_rect().get_center())
	_is("from the project, the line on the pause card opens the list", main.jump.is_open() and paused)
	_key(KEY_J)

	# nothing may leave the voices off: the end of the game and a jump both begin a new one
	main.sfx.talk_allowed(false)
	var old := main.get_instance_id()
	main.jump_to("us", ["I", "want"], [])
	await create_timer(3.0).timeout
	main = current_scene
	_is("a jump while the voices are off: a new game", main != null and main.get_instance_id() != old and main.playing)
	_is("and they are on", main.sfx._talk_may)
	print("release check: %s" % ("all good" if _wrong == 0 else "%d WRONG" % _wrong))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	# and the last thing: quit, as the card asks for it
	if _wrong == 0:
		main.hud.pause_quit.emit()
		await create_timer(1.0).timeout
		print("release check: WRONG, quit did not quit")
	quit(1)


func _run() -> void:
	await process_frame
	_the_file()
	await _in_the_game()
