extends SceneTree
# The pause card in the real game, with real keys and a real mouse: what it says, what it sets, and how you leave it.
#   --fixed-fps 60 --script res://tests/hud_pause.gd -- --autoplay --no-pictures --speed=3 --start=first_help
#   --pics=<folder>
#   --also                     only the pictures, for another screen
# Nothing is written to your settings: with --autoplay main.gd keeps none.

var main: Node
var hud: Node
var wrong := 0
var sets := []
var quits := 0
var ons := 0


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a third of the window on the screen
	go()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + name:
			return "1"
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
	return other


func check(what: String, ok: bool) -> void:
	print(("ok     " if ok else "WRONG: ") + what)
	wrong += int(not ok)


func frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func key(code: Key, times := 1) -> void:
	for i in times:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = down
			root.push_input(e, true)
			await frames(1)


func mouse(at: Vector2, by := Vector2.ONE, held := false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = by
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(e, true)
	await frames(1)


func button(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.pressed = down
	root.push_input(e, true)
	await frames(1)


func click(at: Vector2) -> void:
	await mouse(at)
	await button(at, true)
	await button(at, false)


func pic(name: String) -> void:
	await frames(2)
	if arg("pics", "") != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [arg("pics", ""), name])


## Where a row is on the screen: on its words, or so far along its line.
func on(row: int, along := -1.0) -> Vector2:
	var r: Control = hud._pause_rows[row].root
	return r.global_position + Vector2(20.0 if along < 0.0 else hud.PAUSE_LINE.x + hud.PAUSE_LINE.y * along, hud.PAUSE_ROW * 0.5)


func chosen() -> int:
	for i in 4:
		if hud._pause_rows[i].root.has_focus():
			return i
	return -1


func up() -> bool:
	return paused and hud._paused.visible


func go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	hud = main.hud
	for i in 60 * 200:
		await process_frame
		if main.playing and not hud._door_lines.is_empty() and hud._place_on and main.world._ped_rise >= 1.0:
			break
	for c in main.game.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
			c.set_process(false)
	Engine.time_scale = 1.0
	main.player.auto_on = true
	main.player.auto_move = Vector2.ZERO
	await frames(60)
	hud.pause_set.connect(func(what: String, value: float) -> void: sets.append([what, value]))
	hud.pause_continue.connect(func() -> void: ons += 1)
	hud.pause_quit.connect(func() -> void: quits += 1)

	await key(KEY_ESCAPE)
	await frames(20)
	check("Esc opens it, and it stays open", up())
	check("nobody was told to go on", ons == 0)
	check("Continue is chosen", chosen() == 0)
	await pic("pause")
	fits()
	if arg("also", "") != "":
		done()
		quit()
		return

	# the keyboard
	await key(KEY_UP)
	check("up from the first stays there", chosen() == 0)
	await key(KEY_DOWN)
	check("down: Sound", chosen() == 1)
	await key(KEY_LEFT, 4)
	check("left four times: sound 0.8", sets.size() == 4 and is_equal_approx(sets[-1][1], 0.8) and sets[-1][0] == "sound")
	check("it is quieter", is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.8))
	await key(KEY_RIGHT, 6)
	check("right six times: sound 1, and no more than that", is_equal_approx(sets[-1][1], 1.0) and sets.size() == 8)
	await key(KEY_ENTER)
	check("Enter on a slider does nothing", up() and quits == 0)
	await key(KEY_DOWN)
	check("down: Mouse speed", chosen() == 2)
	await key(KEY_RIGHT, 10)
	check("right ten times: mouse 3, %s" % [sets[-1]], sets[-1][0] == "mouse" and is_equal_approx(sets[-1][1], 3.0))
	await key(KEY_LEFT, 10)
	check("left ten times: mouse 1 again, %s" % [sets[-1]], is_equal_approx(sets[-1][1], 1.0))
	await key(KEY_LEFT, 12)
	check("left twelve times: mouse 0.25, %s" % [sets[-1]], is_equal_approx(sets[-1][1], 0.25))
	check("you turn as fast as that", is_equal_approx(main.player.look_scale, 0.25))
	await pic("pause_slow")
	await key(KEY_DOWN)
	check("down: Quit", chosen() == 3)
	await key(KEY_DOWN)
	check("down from the last stays there", chosen() == 3 and quits == 0)
	await key(KEY_UP, 3)
	await key(KEY_ENTER)
	check("Enter on Continue goes on", not paused and not hud._paused.visible and ons == 1)
	await key(KEY_ESCAPE)
	check("Esc opens it again", up() and chosen() == 0)
	await key(KEY_ESCAPE)
	await frames(10)
	check("Esc closes it, once", not paused and not hud._paused.visible)

	# the mouse
	await key(KEY_ESCAPE)
	check("the sliders are where they were left", is_equal_approx(hud._pause_rows[2].at, 0.0) and is_equal_approx(hud._pause_rows[1].at, 1.0))
	await mouse(on(3), Vector2.ZERO)
	check("a mouse that does not move chooses nothing", chosen() == 0)
	await mouse(on(1))
	check("the mouse on Sound chooses it", chosen() == 1)
	sets.clear()
	await click(on(1, 0.5))
	check("a click in the middle: sound 0.5, %s" % [sets], sets.size() == 1 and is_equal_approx(sets[0][1], 0.5) and up())
	await button(on(1, 0.5), true)
	for i in 10:
		await mouse(on(1, 0.5 - 0.07 * i) + Vector2(0, 30.0 * i), Vector2(-18, 30), true)
	check("held and pulled out past its beginning: sound 0, %s" % [sets[-1]], is_equal_approx(sets[-1][1], 0.0) and sets.size() > 6)
	check("there is no sound", AudioServer.is_bus_mute(0))
	check("still the same slider", chosen() == 1)
	await button(on(3), false)
	check("let go on Quit: that is not a click on it", up() and quits == 0)
	await click(on(2, 0.51))
	check("near the middle it is 1: %s" % [sets[-1]], sets[-1] == ["mouse", 1.0])
	await click(on(2, 0.75))
	check("three quarters: %s" % [sets[-1]], is_equal_approx(sets[-1][1], 1.73))
	await pic("pause_mouse")
	await click(on(1, 0.7))
	await button(on(1, 0.7), true)
	sets.clear()
	await mouse(on(1, 0.3))
	check("let go in another window: the slider does not stick to the mouse, %s" % [sets], sets.is_empty() and is_equal_approx(hud._pause_rows[1].at, 0.7))
	await button(on(1, 0.7), false)
	for at: Vector2 in [Vector2(900, 300), Vector2(640, 360), on(0) + Vector2(300, 0), on(3) + Vector2(200, 0), Vector2(150, 200)]:
		await click(at)
		check("a click beside it at %s does nothing" % at.round(), up() and quits == 0)
	await button(on(3), true)
	await button(Vector2(900, 300), false)
	check("pressed on Quit and let go beside it: nothing", up() and quits == 0)
	await key(KEY_J)
	check("the list opens over it", main.jump.is_open())
	await key(KEY_DOWN)
	await key(KEY_ESCAPE)
	await frames(3)
	check("and gives the keys back", up() and chosen() >= 0 and not main.jump.is_open())
	await click(on(0))
	check("a click on Continue goes on", not paused and not hud._paused.visible and quits == 0)
	await frames(5)
	check("the game was not used by that click", not main.story.holding)
	await key(KEY_ESCAPE)
	await mouse(on(3))
	await pic("pause_quit")
	await button(on(3), true)
	check("Quit waits until you let go", quits == 0)
	hud.pause_quit.connect(func() -> void:
		check("a click on Quit is out", quits == 1)
		done())
	await button(on(3), false)


## All of it is on the screen, and no line is on another.
func fits() -> void:
	var size: Vector2 = hud._hud.size
	var last := 0.0
	var all := true
	for n in hud._paused.find_children("*", "Label", true, false):
		var l: Label = n
		var r := l.get_global_rect()
		all = all and Rect2(Vector2.ZERO, size).grow(-20.0).encloses(r) and r.position.y >= last - 0.5
		last = r.end.y
	check("all of it is on the screen, %s" % size, all)
	var words: Array = hud._paused.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check("no other words: %s" % [words], words == ["Paused", "Continue", "Sound", "Mouse speed", "Quit"])


func done() -> void:
	print("hud_pause.gd: %s" % ["ok" if wrong == 0 else "%d WRONG" % wrong])
