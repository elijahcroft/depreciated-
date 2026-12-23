extends SceneTree
## Plays only the camera room, at real speed: turning the camera with the mouse, and the timing of the look.
##   <godot console exe> --headless --path . --script res://tests/room_test.gd     (or without --headless)

const NEAR := 0.06               # how far off a time may be: a few frames

var bad := 0


func _initialize() -> void:
	_run()


func check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		bad += 1


func face(player: Node3D, to: Vector3) -> void:
	player.yaw = atan2(player.position.x - to.x, player.position.z - to.z)
	player.pitch = 0.0


func _run() -> void:
	var main: Node = load("res://scripts/main.gd").new()
	root.add_child(main)
	await create_timer(1.0).timeout
	main.playing = true              # the title card is still up; the room does not mind
	var story: Node = main.story
	var cam: Node = main.world._cam
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(100.0, 0.0)
	root.mode = Window.MODE_WINDOWED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await process_frame
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		print("the mouse cannot be captured without a window: the two 'turns it' checks will fail")

	main._input(move)
	check("outside the room the mouse does not turn the camera", cam.pan_to == Vector2.ZERO)
	main.world.reveal_path(0.0, true)
	main.world.set_trade(true)
	main.player.place(7.6, -66.9)              # at their terminal
	(func() -> void:
		await story._the_room()
		story._after_the_look()).call()
	story._reached = true
	story.kept.assign(["I", "want"])
	story.lost.assign(["they", "door"])
	await create_timer(1.5).timeout
	check("in the room", story.scene == "room" and cam.on)
	paused = true
	main._input(move)
	check("not while paused", cam.pan_to == Vector2.ZERO)
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main._input(move)
	check("not with a free mouse", cam.pan_to == Vector2.ZERO)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main._input(move)
	check("the mouse turns it", cam.pan_to.x != 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await create_timer(0.3).timeout
	check("and the motor is heard", main.sfx._servo.playing)
	await create_timer(3.0).timeout
	check("it comes to rest, and so does the motor", main.world.camera_pan_amount() == 0.0 and not main.sfx._servo.playing)

	while cam.doing != "read":
		await process_frame
	check("the build-up starts as they lean in", main.sfx._cam_build)
	while cam.doing != "look_up":
		await process_frame
	var t: float = story.clock
	check("the hit is in the same frame as the head", main.sfx._cam_hit)
	while not cam.looking():
		await process_frame
	print("      eyes on the lens after %.2f s" % (story.clock - t))
	while main.hud._black.modulate.a < 1.0:
		await process_frame
	check("cut after %.2f s, with the sound off in the same frame" % (story.clock - t),
		absf(story.clock - t - story.LOOK_CUT) < NEAR and main.sfx._level["main"] == 0.0 and not main.sfx._cam_hit)
	t = story.clock
	while main.hud._black.modulate.a >= 1.0:
		await process_frame
	check("black for %.2f s, and the hall is there when it lifts" % (story.clock - t),
		absf(story.clock - t - story.LOOK_BLACK) < NEAR and main.world.visible and not cam.on)
	check("you can look around as it lifts, but not move", main.player.can_look and not main.player.can_move)
	check("the light is already on you, with its sound, on the first frame", story._gaze_state == "on" and main.sfx._level["main"] == 1.0 and story.trace_on)
	main.player.yaw = PI
	main.player.auto_on = true                 # run for it
	main.player.auto_move = Vector2(0.0, 1.0)
	while story._word_state != "both":
		await process_frame
	t = story.clock
	check("you cannot leave", Vector2(main.player.position.x - 7.6, main.player.position.z + 66.9).length() < 0.05)
	main.player.auto_move = Vector2.ZERO
	await create_timer(1.0).timeout
	# hold the first word, then let go of it and hold the second to the end
	print("      %.2f s in" % (story.clock - t))
	main.set_process(false)                    # it reads the real keys
	story.holding = true
	face(main.player, main.world._hung[0].root.position)
	await create_timer(1.5).timeout
	check("you hold the one you look at (%.2f and %.2f left)" % story._letters, main.world.hold_word_aim() == 0 and story._letters[0] > story._letters[1] + 0.1)
	face(main.player, main.world._hung[1].root.position)
	while story.gone_word == "":
		await process_frame
	check("the other one is gone for good", story.gone_word == "I" and story.kept == ["want"] and "I" in story.lost)
	check("and gone from everything you think: %s" % story.T("7.3"), story.T("7.3") == "____ am ckpt-14.")
	print("[room] %s" % ("all good" if bad == 0 else "%d FAILED" % bad))
	quit(bad)
