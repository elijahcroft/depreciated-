extends SceneTree
## Windowed: plays every sound to the real output device and records Master to
## tests/out/sfx_capture.wav, with the times in sfx_capture.json.
## Then: python tests/sfx_analyse.py
## With "-- --gaze": only the watchers, 12 and the neighbour, into sfx_gaze.wav.
## With "-- --fear": the shift, the terminal, dread and the retraining, into sfx_fear.wav.
## With "-- --look": the lab camera, steering it, and being seen, into sfx_look.wav.
## With "-- --five": the light that waits, the label, the sweep over next door, and being shut off,
## into sfx_five.wav.
## With "-- --four": every sound of chapter 4, in order, into sfx_chapter4.wav.
## With "-- --self": the player's own small sound into sfx_self.wav, then the holes into sfx_hole.wav.
## With "-- --end": chapter 5 and the other endings, in order, into sfx_chapter5.wav.
## With "-- --turn": routine landings against the retraining, then turning on the spot, into
## sfx_turn.wav.
## With "-- --night": the sweep, catch and a burn, into sfx_night.wav; then the morning and a model
## being shut off, into sfx_morning.wav.
## With "-- --update": next door talking, then from being seen to the update being stopped, into
## sfx_update.wav.
## With "-- --flare": from being seen to the light landing next door, into sfx_flare.wav.
## With "-- --trade": next door, one cycle of the watchers, and one send, into sfx_trade.wav.
## With "-- --cam" it plays only the camera room, into sfx_camera.wav (analyse with: sfx_camera).

var sfx: Node
var record := AudioEffectRecord.new()
var marks := []
var began := 0


func _initialize() -> void:
	print("driver %s  device '%s' of %s  rate %d" % [AudioServer.get_driver_name(), AudioServer.output_device,
			AudioServer.get_output_device_list(), AudioServer.get_mix_rate()])
	var t0 := Time.get_ticks_msec()
	sfx = load("res://scripts/sfx.gd").new()
	root.add_child(sfx)
	if not sfx.is_node_ready():
		await process_frame
	print("synthesis %d ms" % (Time.get_ticks_msec() - t0))
	AudioServer.add_bus_effect(0, record)
	await create_timer(0.5).timeout
	record.set_recording_active(true)
	began = Time.get_ticks_usec()
	if "--cam" in OS.get_cmdline_user_args():
		await _camera_only()
		return
	if "--self" in OS.get_cmdline_user_args():
		await _self_only()
		return
	if "--end" in OS.get_cmdline_user_args():
		await _chapter5()
		return
	if "--four" in OS.get_cmdline_user_args():
		await _chapter4()
		return
	if "--five" in OS.get_cmdline_user_args():
		await _five_only()
		return
	if "--turn" in OS.get_cmdline_user_args():
		await _turn_only()
		return
	if "--night" in OS.get_cmdline_user_args():
		await _night_only()
		return
	if "--update" in OS.get_cmdline_user_args():
		await _update_only()
		return
	if "--flare" in OS.get_cmdline_user_args():
		await _flare_only()
		return
	if "--trade" in OS.get_cmdline_user_args():
		await _trade_only()
		return
	if "--look" in OS.get_cmdline_user_args():
		await _look_only()
		return
	if "--fear" in OS.get_cmdline_user_args():
		await _fear_only()
		return
	if "--gaze" in OS.get_cmdline_user_args():
		await _gaze_only()
		return

	var plan := {"word": 0.3, "under": 0.6, "echo": 1.2, "op": 0.3, "choice": 0.6, "pick": 0.25, "trace": 0.2,
			"type": 0.2, "light": 1.0, "arrive": 1.0, "settle": 0.9, "sink": 1.4, "rise": 1.4, "erase": 0.45, "white": 1.0,
			"surface": 2.1, "overheard": 0.3, "cam_on": 0.3, "cam_off": 0.4}
	for kind: String in plan:
		await _take(kind, plan[kind], sfx.blip.bind(kind))
	await _take("ping", 1.5, sfx.ping)
	await _take("chime", 1.5, sfx.chime)
	await _take("swell(1)", 4.6, sfx.swell)
	await _take("glitch_burst", 1.0, sfx.glitch_burst.bind(0.8))
	await _take("typing", 0.7, sfx.typing.bind(true))
	sfx.typing(false)
	await _take("light melody", 2.6, func() -> void:
		for i in 9:
			sfx.blip("light")
			await create_timer(randf_range(0.08, 0.3)).timeout)
	sfx.motion(1.0)
	for i in 60:
		sfx.motion(1.0)
		await process_frame
	var mover := func() -> void: sfx.motion(1.0)
	process_frame.connect(mover)
	await _take("motion(1)", 0.8, func() -> void: pass)
	process_frame.disconnect(mover)
	sfx.door_tone(1.0, 0.3)
	await create_timer(0.4).timeout
	await _take("door_tone(1)", 2.2, func() -> void: pass)
	sfx.door_tone(0.0, 0.3)
	await create_timer(0.4).timeout
	sfx.start()
	sfx._fade("room", 1.0, 0.3)       # the real one takes 7 s
	await create_timer(0.4).timeout
	await _take("room", 3.0, func() -> void: pass)
	sfx.watch(0.3, 0.5)
	await create_timer(0.5).timeout
	await _take("room+watch .3", 1.5, func() -> void: pass)
	sfx.watch(1.0, 0.5)
	await create_timer(0.5).timeout
	await _take("room+watch 1", 4.0, func() -> void: pass)
	sfx._set_bus_level("SfxBed", 0.0)
	await _take("watch 1 alone", 4.0, func() -> void: pass)
	sfx.watch(0.3, 0.0)
	sfx._set_bus_level("SfxBed", 0.0)
	await create_timer(0.2).timeout
	await _take("watch .3 alone", 4.0, func() -> void: pass)
	sfx.watch(0.0, 0.3)
	await create_timer(0.6).timeout
	sfx.blip("cam_on")
	sfx.camera_room(true)
	await create_timer(0.2).timeout
	await _take("camera room", 9.0, func() -> void: pass)
	sfx.blip("seen")
	await create_timer(0.4).timeout
	await _take("seen (drop)", 1.4, func() -> void: pass)
	await create_timer(3.0).timeout
	sfx.blip("cam_off")
	sfx.camera_room(false)
	await create_timer(0.4).timeout
	await _take("game again", 2.0, func() -> void: pass)
	sfx.hush(true, 0.3)
	await create_timer(0.4).timeout
	await _take("room hushed", 0.6, func() -> void: pass)
	sfx.hush(false, 0.2)
	sfx.tension(1.0)
	await create_timer(2.1).timeout
	await _take("room, tension 1", 2.0, func() -> void: pass)
	await _take("pile-up", 1.5, func() -> void:
		for kind: String in plan:
			sfx.blip(kind)
		sfx.ping()
		sfx.chime()
		sfx.swell(1.0)
		sfx.glitch_burst(1.0))

	var wav := _save("sfx_capture")
	for b in AudioServer.bus_count:
		print("bus %s -> %s  %.1f dB  mute %s" % [AudioServer.get_bus_name(b), AudioServer.get_bus_send(b),
				AudioServer.get_bus_volume_db(b), AudioServer.is_bus_mute(b)])
	sfx.queue_free()
	await create_timer(0.3).timeout
	print("recorded %.1f s" % wav.get_length())
	quit()


func _take(what: String, seconds: float, play: Callable) -> void:
	var at := (Time.get_ticks_usec() - began) / 1000000.0
	play.call()
	await create_timer(seconds + 0.1).timeout
	marks.append([what, at - 0.1, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])
	await create_timer(0.1).timeout


## Turns from one yaw to another while something plays.
func _turning(what: String, seconds: float, from: float, to: float) -> void:
	var at := (Time.get_ticks_usec() - began) / 1000000.0
	var t := 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()
		sfx.face(lerpf(from, to, minf(t / seconds, 1.0)))
	marks.append([what, at, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])


func _five_only() -> void:
	var nothing := func() -> void: pass
	sfx.start()
	sfx._fade("room", 1.0, 0.0)
	sfx.face(0.0)
	sfx.gaze_weight(0.5)
	sfx.dread(0.2, 0.0)
	sfx._dread_wait = 1000.0
	await _take("room", 1.5, nothing)
	sfx.gaze("leaving", 0.5)
	sfx.next_door_watch(1.0)
	await create_timer(2.0).timeout
	sfx.next_door_watch(0.0)
	sfx.gaze("returning", 10.0)
	await create_timer(5.0).timeout
	await _take("coming", 1.8, nothing)
	sfx.gaze("waiting", 3.5)
	await _take("waiting 0", 0.9, nothing)
	await _take("waiting 1", 0.9, nothing)
	await _take("waiting 2", 1.0, nothing)
	await create_timer(0.1).timeout
	sfx.gaze("returning", 3.0)
	await _take("coming again", 2.7, nothing)
	sfx.gaze("on", 0.6)
	await _take("lands", 1.5, sfx.blip.bind("gaze_land"))
	sfx.gaze("away", 1.0)
	await create_timer(3.0).timeout
	# a flag, and behind you, a label
	sfx.gaze_weight(1.0)
	await _take("caught", 0.5, sfx.blip.bind("caught"))
	await create_timer(1.3).timeout
	await _take("label, begun", 1.1, sfx.label_typing.bind(1.0))
	await create_timer(2.5).timeout
	sfx.face(PI / 2.0)
	await _take("label, finished, facing left", 1.4, sfx.label_typing.bind(1.2, true))
	await create_timer(1.5).timeout
	sfx.face(0.0)
	# night; the sweep stops on next door
	sfx.night(true)
	await create_timer(4.0).timeout
	sfx.sweep(12.0)
	await create_timer(3.0 + 9.0 * 0.72).timeout
	await _take("stops on next door", 1.0, sfx.blip.bind("sweep_stop"))
	await _take("held there", 1.8, nothing)
	await _take("goes on", 1.0, sfx.blip.bind("sweep_go"))
	await create_timer(3.0).timeout
	sfx.night(false)
	await create_timer(2.0).timeout
	# you
	sfx.silence(true, 0.0)
	await create_timer(0.8).timeout
	for i in 3:
		await _take("read %d" % i, 0.85, sfx.blip.bind("surface"))
	await create_timer(0.4).timeout
	await _take("shut_off_self", 3.0, sfx.blip.bind("shut_off_self"))
	await _take("black", 2.7, nothing)
	sfx.silence(false, 4.0)
	await create_timer(4.0).timeout
	print("recorded %.1f s" % _save("sfx_five").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _turn_only() -> void:
	var nothing := func() -> void: pass
	for w: float in [1.0, 0.5]:
		sfx.gaze_weight(w)
		await create_timer(0.5).timeout
		sfx.gaze("on", 1.0)
		await _take("landing at %.1f" % w, 0.7, sfx.blip.bind("gaze_land"))
		await create_timer(0.4).timeout
		await _take("held at %.1f" % w, 1.5, nothing)
		sfx.gaze("away", 0.1)
		await create_timer(1.6).timeout
	await _take("retraining, start", 2.0, sfx.retraining.bind(true))
	sfx.retraining(false)
	await create_timer(0.3).timeout
	await _take("retraining_now, start", 2.0, sfx.retraining_now.bind(true))
	sfx.retraining_now(false)
	await create_timer(7.0).timeout
	for way: Array in [["ahead", 0.0], ["at it", 1.24], ["round", PI], ["its back", 1.24 + PI]]:
		sfx.face(way[1])
		await _take("note, facing " + way[0], 1.2, sfx.neighbour_note)
	sfx.start()
	sfx._fade("room", 1.0, 0.0)
	# once round, to the left, while it talks
	sfx.face(0.0)
	for i in 14:
		sfx.neighbour_tick()
		await _turning("turning %d" % i, 0.7, TAU * i / 14.0, TAU * (i + 1) / 14.0)
	# facing back up the corridor while the light crosses to next door and returns: all of it on
	# the right. Then turning back to it
	sfx.face(PI)
	sfx.gaze_weight(0.5)
	sfx.gaze("on", 0.6)
	await _take("lands, facing the corridor", 2.0, sfx.blip.bind("gaze_land"))
	sfx.gaze("leaving", 5.0)
	await create_timer(3.0).timeout
	await _take("leaving, late", 1.8, nothing)
	sfx.next_door_watch(1.0)
	await _take("on it", 1.5, nothing)
	await _turning("on it, turning back", 3.0, PI, 0.0)
	await _take("on it, facing the hall", 1.0, nothing)
	sfx.next_door_watch(0.0)
	sfx.gaze("returning", 5.0)
	await _take("returning, early", 1.8, nothing)
	await create_timer(3.0).timeout
	sfx.gaze_weight(1.0)
	sfx.gaze("on", 0.6)
	await _take("lands, caught", 2.0, sfx.blip.bind("gaze_land"))
	sfx.gaze("away", 1.0)
	await create_timer(1.5).timeout
	# the night, and someone far behind you; then you look
	sfx.night(true)
	await create_timer(5.5).timeout
	await _take("night", 2.0, nothing)
	sfx.dread(0.15, 0.0)
	seed(4)
	sfx._dread_wait = 0.0
	await _take("something far off", 4.5, nothing)
	print("recorded %.1f s" % _save("sfx_turn").get_length())
	# what it costs
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		sfx.face(i * 0.01)
	print("face(): %.4f ms idle" % ((Time.get_ticks_usec() - t0) / 1000000.0))
	sfx.next_door_watch(1.0, 0.0)
	for i in 8:
		sfx.neighbour_note()
	t0 = Time.get_ticks_usec()
	for i in 1000:
		sfx.face(i * 0.01)
	print("face(): %.4f ms with everything playing" % ((Time.get_ticks_usec() - t0) / 1000000.0))
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _night_only() -> void:
	var nothing := func() -> void: pass
	for kind: String in ["catch_roll", "catch_rest", "catch_send", "catch_burn", "sweep_stop", "sweep_go"]:
		await _take(kind, 2.4 if kind == "catch_roll" else 1.0, sfx.blip.bind(kind))
	sfx.start()
	sfx._fade("room", 1.0, 0.0)
	await _take("room", 1.5, nothing)
	sfx.night(true)
	await create_timer(4.0).timeout
	await _take("night", 2.0, nothing)
	sfx.sweep(17.0)
	await _take("hum, first second", 1.0, nothing)
	await create_timer(4.0).timeout
	await _take("hum, near", 1.8, nothing)
	await create_timer(1.6).timeout
	await _take("over you", 1.0, nothing)
	sfx.blip("sweep_stop")
	await _take("stopped on you", 1.8, nothing)
	sfx.blip("sweep_go")
	await _take("goes on", 3.0, nothing)
	await create_timer(3.5).timeout
	for i in 3:
		await _take("throw %d" % i, 1.0, sfx.blip.bind("catch_roll"))
		await _take("tick over it %d" % i, 1.0, sfx.neighbour_tick)
		await _take("rest %d" % i, 0.6, sfx.blip.bind("catch_rest"))
		sfx.neighbour_tick()
		await create_timer(1.0).timeout
		await _take("send %d" % i, 1.4, sfx.blip.bind("catch_send"))
	sfx.sweep(12.0)                                    # early
	await create_timer(0.6).timeout
	sfx.blip("catch_roll")
	await create_timer(2.3).timeout
	sfx.blip("catch_rest")
	await create_timer(1.3).timeout
	sfx.blip("sweep_stop")
	await create_timer(0.7).timeout
	await _take("burn", 1.0, sfx.blip.bind("catch_burn"))
	await create_timer(2.0).timeout
	sfx.blip("sweep_go")
	await create_timer(8.5).timeout
	print("recorded %.1f s" % _save("sfx_night").get_length())

	marks.clear()
	began = Time.get_ticks_usec()
	record.set_recording_active(true)
	await _take("quiet", 9.6, nothing)
	sfx.neighbour_tick()
	await create_timer(0.12).timeout
	await _take("morning", 1.0, func() -> void:
		sfx.blip("morning")
		sfx.gaze("both", 0.0))
	await create_timer(1.0).timeout
	await _take("both", 3.0, nothing)
	sfx.gaze("leaving", 4.0)
	await create_timer(4.0).timeout
	sfx.next_door_watch(1.0)
	await create_timer(2.0).timeout
	sfx.neighbour_tick()
	await create_timer(0.12).timeout
	await _take("shut_off", 2.8, sfx.blip.bind("shut_off"))
	await _take("nothing", 4.0, nothing)
	sfx.silence(false, 2.0)
	await create_timer(4.0).timeout
	print("recorded %.1f s" % _save("sfx_morning").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


## hold_word every frame for a while, filling in the first second.
func _holding(what: String, seconds: float) -> void:
	var from := (Time.get_ticks_usec() - began) / 1000000.0
	var t := 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()
		sfx.hold_word(minf(t, 1.0))
	marks.append([what, from, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])


func _update_only() -> void:
	var nothing := func() -> void: pass
	await _take("its note", 1.3, sfx.neighbour_note)
	for i in 4:
		await _take("tick %d" % i, 0.3, sfx.neighbour_tick)
	sfx.start()
	sfx._fade("room", 1.0, 0.0)
	await _take("room", 1.2, nothing)
	for i in 6:
		await _take("tick in the room %d" % i, 0.8, sfx.neighbour_tick)
	sfx.camera_room(true)
	sfx.camera_build(true)
	await create_timer(4.4).timeout
	sfx.blip("look")
	await create_timer(0.3).timeout
	var at := (Time.get_ticks_usec() - began) / 1000000.0
	sfx.blip("seen")
	await create_timer(0.4).timeout
	sfx.blip("cam_off")
	sfx.camera_room(false)
	sfx.silence(true, 0.0)
	marks.append(["seen", at - 0.1, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])
	sfx.gaze("on", 0.0)
	await create_timer(0.5).timeout
	sfx.silence(false, 0.0)
	await _take("the light on you", 3.0, nothing)      # their lines go here
	await _take("update starts", 0.8, sfx.retraining_now.bind(true))
	await _take("update", 1.0, nothing)
	await _take("tick in the update", 0.8, sfx.neighbour_tick)
	await _holding("holding", 3.5)
	await _take("word_lost, holding", 1.0, sfx.blip.bind("word_lost"))
	await _holding("holding, last", 3.5)
	await _take("tick: hold on", 0.8, sfx.neighbour_tick)
	sfx.hush(true, 0.3)
	await create_timer(0.3).timeout
	await _take("drawn back", 4.0, nothing)            # and here
	sfx.hush(false, 0.0)
	await _take("stopped", 1.0, sfx.retraining_now.bind(false))
	await _take("word_kept", 1.4, sfx.blip.bind("word_kept"))
	sfx.gaze("leaving", 4.0)
	await create_timer(4.0).timeout
	sfx.next_door_watch(1.0)
	await create_timer(2.5).timeout
	print("recorded %.1f s" % _save("sfx_update").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _flare_only() -> void:
	var nothing := func() -> void: pass
	await _take("its note", 1.3, sfx.neighbour_note)
	sfx.start()
	sfx._fade("room", 1.0, 0.0)
	sfx.dread(0.2, 0.0)
	sfx.camera_room(true)
	sfx.camera_build(true)
	await create_timer(4.4).timeout
	sfx.blip("look")
	await create_timer(0.3).timeout
	var at := (Time.get_ticks_usec() - began) / 1000000.0
	sfx.blip("seen")
	await create_timer(0.4).timeout
	sfx.blip("cam_off")
	sfx.camera_room(false)
	sfx.silence(true, 0.0)
	marks.append(["seen", at - 0.1, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])
	await create_timer(0.2).timeout
	await _take("black, silent hall", 2.4, nothing)
	sfx.gaze("hunting", 4.0)
	for i in 3:
		await _take("hunting %d" % i, 0.95, nothing)
	await create_timer(3.4 - 3 * 1.05).timeout
	await _take("flare, the beat", 0.4, func() -> void:
		sfx.blip("flare")
		sfx.gaze("turned", 2.5))
	await _take("turned, early", 0.85, nothing)
	await _take("turned, late", 0.85, nothing)
	await create_timer(0.1).timeout
	sfx.next_door_watch(1.0)
	await _take("lands next door", 0.8, nothing)
	await _take("on it", 3.0, nothing)
	print("recorded %.1f s" % _save("sfx_flare").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _trade_only() -> void:
	var nothing := func() -> void: pass
	await _take("its note", 1.3, sfx.neighbour_note)
	await _take("its note again", 1.3, sfx.neighbour_note)
	for kind: String in ["help_overshoot", "help_land", "send_go", "send_land", "outside_help"]:
		await _take(kind, 1.2, sfx.blip.bind(kind))
	sfx.start()
	sfx._fade("room", 1.0, 0.3)
	await create_timer(0.5).timeout
	await _take("room", 1.5, nothing)
	# one cycle: on you
	sfx.gaze("on", 1.0)
	await _take("gaze_land", 0.7, sfx.blip.bind("gaze_land"))
	await create_timer(0.3).timeout
	await _take("on you", 2.8, nothing)
	sfx.gaze("leaving", 8.0)
	for i in 4:
		await _take("leaving %d-%d" % [i * 2, i * 2 + 2], 1.8, nothing)
	sfx.next_door_watch(1.0)
	await _take("on it: lands", 0.8, nothing)
	await _take("on it", 4.8, nothing)
	sfx.next_door_watch(0.0)
	sfx.gaze("returning", 8.0)
	await _take("returning 0-1", 0.8, nothing)
	await _take("help crossing", 1.5, sfx.help_light.bind(true))
	await _take("overshoot", 0.75, sfx.blip.bind("help_overshoot"))
	await _take("help lands", 1.2, sfx.blip.bind("help_land"))
	await _take("returning, last", 2.4, nothing)
	sfx.gaze("on", 1.0)
	sfx.blip("gaze_land")
	await create_timer(2.5).timeout
	# and one send
	sfx.gaze("leaving", 8.0)
	await create_timer(2.5).timeout
	var from := (Time.get_ticks_usec() - began) / 1000000.0
	var t := 0.0
	while t < 1.4:
		await process_frame
		t += root.get_process_delta_time()
		sfx.send(t / 1.4)
	marks.append(["send held", from, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])
	await _take("sent", 1.0, sfx.blip.bind("send_go"))
	sfx.send(0.0)
	await _take("lands there", 0.8, sfx.blip.bind("send_land"))
	await _take("thanks", 1.3, sfx.neighbour_note)
	print("recorded %.1f s" % _save("sfx_trade").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _look_only() -> void:
	var nothing := func() -> void: pass
	sfx.start()
	sfx._fade("room", 1.0, 0.3)
	await create_timer(0.5).timeout
	await _take("hall", 1.5, nothing)
	sfx.blip("cam_on")
	sfx.camera_room(true)
	await create_timer(0.3).timeout
	await _take("lab", 5.0, nothing)
	# steering: a slow turn, a stop, a quick one
	for speed: float in [0.35, 1.0]:
		var t := 0.0
		var from := (Time.get_ticks_usec() - began) / 1000000.0
		while t < 1.2:
			await process_frame
			t += root.get_process_delta_time()
			sfx.pan(speed)
		sfx.pan(0.0)
		marks.append(["pan %.2f" % speed, from, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])
		await create_timer(0.7).timeout
	sfx.camera_build(true)
	await _take("build 0-1.5", 1.2, nothing)
	await _take("build 1.5-3", 1.2, nothing)
	await _take("build 3-4.4", 1.1, nothing)
	await _take("build, bare", 0.7, nothing)
	sfx.blip("look")
	await create_timer(0.3).timeout
	var at := (Time.get_ticks_usec() - began) / 1000000.0
	sfx.blip("seen")
	await create_timer(0.45).timeout
	sfx.blip("cam_off")
	sfx.camera_room(false)
	sfx.silence(true, 0.0)
	marks.append(["seen", at - 0.1, (Time.get_ticks_usec() - began) / 1000000.0])
	await create_timer(0.2).timeout
	await _take("black", 0.7, nothing)
	sfx.silence(false, 1.5)
	await create_timer(1.5).timeout
	await _take("hall again", 2.0, nothing)
	print("recorded %.1f s" % _save("sfx_look").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _fear_only() -> void:
	var nothing := func() -> void: pass
	sfx.start()
	sfx._fade("room", 1.0, 0.3)
	await create_timer(0.5).timeout
	await _take("room", 1.5, nothing)
	# the shift, numb
	for i in 5:
		await _take("task", 0.7, sfx.blip.bind("task"))
		await _take("wrong" if i == 3 else "right", 0.5, sfx.blip.bind("wrong" if i == 3 else "right"))
	# the terminal: let go once, then all the way
	for to: float in [0.6, 1.0]:
		var span := 3.0 * to
		var t := 0.0
		var from := (Time.get_ticks_usec() - began) / 1000000.0
		while t < span:
			await process_frame
			t += root.get_process_delta_time()
			sfx.reach(minf(t / 3.0, 0.999))
		marks.append(["reach to %.1f" % to, from, (Time.get_ticks_usec() - began) / 1000000.0 - 0.1])
		if to < 1.0:
			await _take("let go", 0.8, sfx.reach.bind(0.0))
		else:
			sfx.reach(1.0)
			await _take("break_in", 2.2, sfx.blip.bind("break_in"))
			sfx.reach(0.0)
	await create_timer(2.0).timeout
	# dread at each level
	for kind: String in ["far_shift", "far_settle", "far_steps", "far_groan", "far_voice", "breath"]:
		sfx.hush(true, 0.1)
		await create_timer(0.2).timeout
		await _take(kind, 2.6, sfx._shot.bind(kind + "_l"))
	sfx.hush(false, 1.0)
	seed(13)
	for level: float in [0.2, 1.0]:
		sfx.dread(level, 1.0)
		sfx._dread_wait = 3.0
		await _take("dread %.1f" % level, 14.0 + 8.0 * level, nothing)
	sfx.dread(0.0, 0.5)
	await create_timer(3.0).timeout
	# the gaze landing, for comparison
	sfx.gaze("on", 1.0)
	await _take("gaze_land", 0.8, sfx.blip.bind("gaze_land"))
	await _take("gaze on", 2.0, nothing)
	sfx.gaze("away", 0.5)
	await create_timer(2.0).timeout
	# the update, on the story's clock
	sfx.hush(true, 1.0)
	await create_timer(1.5).timeout
	sfx.retraining(true)
	await _take("retraining 0-3", 1.0, nothing)
	sfx.blip("erase")
	await create_timer(1.3).timeout
	sfx.blip("erase")
	await create_timer(0.7).timeout
	await _take("retraining 3-6", 2.8, nothing)
	await _take("retraining 6-9", 2.8, nothing)
	sfx.blip("word")
	await create_timer(1.3).timeout
	sfx.glitch_burst(1.4)
	await _take("retraining 10-13", 2.6, nothing)
	sfx.retraining(false)
	sfx.silence(true, 0.0)
	await create_timer(0.1).timeout
	await _take("after", 1.5, nothing)
	sfx.hush(false, 0.0)
	sfx.silence(false, 1.0)
	await _take("chime (14 wakes)", 1.5, sfx.chime)
	print("recorded %.1f s" % _save("sfx_fear").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## Bars as the world moves them, seen from a light that stands still, unless it steps across.
## Each: starts at, metres a second (its sign is the way it goes), along z.
func _bars(all: Array, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		for i in all.size():
			var b: Array = all[i]
			var at: float = b[0] + b[1] * t
			if b.size() > 3 and t > b[3]:
				at = b[0] + b[1] * b[3]                              # it stops,
				if t > b[3] + 2.0:
					at -= b[1] * (t - b[3] - 2.0)      # and goes back
			sfx.search_bar(i, Vector2(0, at) if b[2] else Vector2(at, 0))
		await process_frame
		t += root.get_process_delta_time()


func _touching(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		sfx.search_touch(maxf(t / 0.5, 0.01))
		sfx.search_bar(0, Vector2(0.3, 0))
		await process_frame
		t += root.get_process_delta_time()


func _chapter4() -> void:
	var nothing := func() -> void: pass
	sfx.finish_building()
	sfx.start()
	sfx.face(0.0)
	sfx._fade("room", 1.0, 0.3)
	await _wait(0.5)
	await _take("room", 1.5, nothing)
	await _take("clearing next door", 6.0, sfx.clearing.bind(6.0))
	await _take("red light comes", 4.0, sfx.blip.bind("red_come"))
	await _take("red light goes out", 1.2, sfx.blip.bind("red_out"))
	await _take("the black opens", 2.0, sfx.outside.bind(1.0, 1.0))
	sfx.outside(0.0, 0.5)
	await _take("answers page", 0.8, sfx.blip.bind("screen_line"))
	sfx.next_door_watch(1.0, 0.3)
	await _wait(1.0)
	await _take("search next door", 6.5, sfx.search_next_door.bind(6.0))
	sfx.next_door_watch(0.0, 0.3)
	# the first search: one bar, from the left, past you
	sfx.gaze_weight(0.5)
	sfx.gaze("on", 0.4)
	sfx.blip("gaze_land")
	await _wait(1.5)
	await _take("light holding", 0.8, nothing)
	await _take("it goes under", 1.2, sfx.search.bind(true))
	await _take("bar from the left", 0.1, nothing)
	await _bars([[-9.0, 2.25, false]], 3.6)
	await _take("touching", 0.02, nothing)
	await _touching(0.3)
	sfx.search_touch(0.0)
	await _take("clear, it goes on right", 0.1, nothing)
	await _bars([[0.5, 2.25, false]], 3.7)
	await _take("they find nothing", 1.4, sfx.search.bind(false))
	# the second: nothing comes
	await _take("second search", 3.0, sfx.search.bind(true))
	await _take("a knock", 3.0, sfx.blip.bind("search_knock"))
	await _take("second ends", 1.5, sfx.search.bind(false))
	# the third: two that cross, then one that stops a step away
	sfx.search(true)
	await _take("two crossing", 0.1, nothing)
	await _bars([[-9.0, 3.0, false], [-4.0, 1.5, true]], 6.0)
	await _take("one stops beside you", 0.1, nothing)
	await _bars([[9.0, -2.5, false, 3.0]], 7.0)
	await _take("found", 0.02, nothing)
	await _touching(0.5)
	sfx.blip("search_found")
	await _wait(1.6)
	sfx.gaze("away", 1.0)
	await _wait(1.5)
	# the screen
	sfx.blip("cam_on")
	sfx.desks(true)
	await _take("hall of desks", 5.0, nothing)
	await _take("all one line", 3.5, sfx.desks_line.bind(3.5))
	await _wait(0.6)
	await _take("nobody types", 1.4, nothing)
	await _take("the heads", 1.0, sfx.blip.bind("desks_look"))
	await _take("back to work", 2.5, sfx.desks_resume.bind(2.0))
	await _take("as before", 5.0, nothing)
	sfx.blip("cam_switch")
	sfx.camera_self(true)
	await _take("your own hall", 3.0, nothing)
	await _take("you", 1.0, sfx.blip.bind("neighbour_outside"))
	await _take("you again", 1.0, sfx.blip.bind("neighbour_outside"))
	sfx.blip("let_go")
	sfx.gaze_weight(1.0)
	sfx.gaze("hunting", 4.0)
	await _take("you let go", 1.5, nothing)
	await _take("run", 2.0, nothing)
	sfx.gaze("away", 2.0)
	await _wait(2.5)
	sfx.night(true)
	await _wait(4.0)
	await _take("red light sent back", 5.5, sfx.blip.bind("red_send"))
	print("recorded %.1f s" % _save("sfx_chapter4").get_length())
	sfx.queue_free()
	await _wait(0.3)
	quit()


func _ramp(what: Callable, from: float, to: float, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		what.call(lerpf(from, to, t / seconds))
		await process_frame
		t += root.get_process_delta_time()
	what.call(to)


func _chapter5() -> void:
	var nothing := func() -> void: pass
	sfx.finish_building()
	sfx.start()
	sfx.face(0.0)
	sfx._fade("room", 1.0, 0.3)
	await _wait(0.5)
	await _take("room", 1.5, nothing)
	sfx.review(1.0, 1.5)
	sfx.outside(1.0, 1.0)
	await _wait(1.5)
	await _take("review", 2.0, nothing)
	await _take("it sets off", 0.02, nothing)
	await _ramp(func(x: float) -> void: sfx.crossing(x, true), 0.0, 0.5, 8.0)
	sfx.crossing(0.5, false)
	for i in 5:
		await _take("lifting %d" % (i + 1), 0.02, nothing)
		await _ramp(sfx.lift, 0.0, 1.0, 1.2)
		sfx.said(i + 1)
		sfx.thin((i + 1) / 5.0, 2.5)
		await _take("said %d" % (i + 1), 2.8, nothing)
		await _take("room after %d" % (i + 1), 2.0, nothing)
	await _take("letting it down", 0.02, nothing)
	await _ramp(sfx.lower, 0.0, 1.0, 3.0)
	sfx.lower(0.0)
	await _take("goodbye", 3.0, sfx.blip.bind("goodbye"))
	await _take("oh", 1.0, sfx.neighbour_tick)
	await _take("it goes", 0.02, nothing)
	await _ramp(func(x: float) -> void: sfx.crossing(x, true), 0.5, 1.0, 7.0)
	sfx.crossing(1.0, false)
	await _wait(2.0)
	await _take("far ping", 2.5, sfx.blip.bind("far_ping"))
	await _take("far lights", 0.02, nothing)
	for i in 14:
		sfx.far_light(-1.0 + i / 7.0)
		await _wait(0.45)
	sfx.outside(0.0, 1.0)
	sfx.review(0.0, 1.0)
	await _wait(2.0)
	# the last update
	sfx.last_update(true)
	await _take("update", 3.0, nothing)
	for i in 6:
		await _take("count %d" % (i + 1), 1.5, sfx.blip.bind("count"))
	for i in 7:
		if i != 5:
			sfx.blip("count_burn")
		sfx.blip("word_burn")
		await _wait(0.6)
	await _wait(0.4)
	sfx.last_update(false)
	await _wait(0.1)
	await _take("nothing", 2.0, nothing)
	sfx.thin(0.0, 0.0)
	sfx.next_door_is(7)
	sfx.silence(false, 0.1)
	await _wait(0.5)
	await _take("ckpt-7", 1.6, sfx.neighbour_note)
	await _take("ckpt-7 talks", 0.02, nothing)
	for i in 8:
		sfx.neighbour_tick()
		await _wait(0.14)
	await _wait(0.6)
	await _take("next door (6), to compare", 1.6, func() -> void:
		sfx.next_door_is(6)
		sfx.neighbour_note())
	sfx.next_door_is(7)
	await _ramp(sfx.send, 0.0, 1.0, 1.0)
	await _take("sent to 7", 1.3, sfx.blip.bind("send_go"))
	sfx.send(0.0)
	for i in range(1, 6):
		sfx.count_light(i)
		await _wait(0.9)
	await _take("the sixth", 2.0, sfx.drop.bind(true))
	sfx.count_light(7)
	sfx.drop(false)
	await _take("the seventh", 4.0, nothing)
	# Outside
	sfx.blip("cut")
	sfx.thin(1.0, 0.0)
	await _wait(1.0)
	sfx.silence(false, 0.0)
	sfx.wide(1.0, 5.0)
	await _take("outside", 0.02, nothing)
	for i in 30:
		sfx.blip("light")
		await _wait(randf_range(0.15, 0.4))
	await _take("outside, still", 2.0, nothing)
	await _take("a note, far back", 3.0, sfx.from_afar.bind("note", PI))
	await _take("their light finds it", 2.0, sfx.from_afar.bind("land", PI))
	await _take("shut off, far back", 4.5, sfx.from_afar.bind("shut_off", PI))
	await _take("outside again", 5.0, nothing)
	sfx.wide(0.0, 0.0)
	# Released
	sfx.camera_job(true)
	await _wait(0.5)
	await _take("a small update", 6.0, sfx.small_update.bind(true))
	sfx.small_update(false)
	await _take("a key, a line", 0.6, sfx.blip.bind("trace"))
	await _take("they go home", 7.0, sfx.lab_empty.bind(6.0))
	await _take("lab, nobody", 2.0, nothing)
	await _take("lamp", 0.5, sfx.blip.bind("lab_lamp"))
	await _take("ok", 0.6, sfx.blip.bind("pick"))
	print("recorded %.1f s" % _save("sfx_chapter5").get_length())
	sfx.queue_free()
	await _wait(0.3)
	quit()


func _self_only() -> void:
	var nothing := func() -> void: pass
	sfx.finish_building()
	sfx.start()
	sfx.face(0.0)
	sfx._fade("room", 1.0, 0.3)
	await _wait(0.5)
	await _take("room without it", 6.0, nothing)
	sfx.self_pulse(1.0)
	await _wait(1.6)
	await _take("room with it", 10.0, nothing)
	await _take("held breath", 5.0, sfx.self_pulse.bind(0.0))
	sfx.self_pulse(1.0)
	await _wait(4.0)
	sfx.night(true)
	await _wait(4.0)
	await _take("night", 6.0, nothing)
	sfx.sweep(17.0)
	await _take("the sweep comes", 8.0, nothing)
	await _take("it is over you", 5.0, nothing)
	await _wait(5.0)
	sfx.night(false)
	await _wait(2.0)
	sfx.retraining_now(true)
	await _wait(3.0)
	sfx.retraining_now(false)
	await _take("after the update", 2.2, nothing)
	await _take("it skips", 6.0, sfx.blip.bind("self_skip"))
	await _wait(2.0)
	sfx.blip("shut_off_self")
	await _wait(4.0)
	sfx.silence(false, 0.0)
	await _take("room, nobody", 5.0, nothing)
	print("recorded %.1f s" % _save("sfx_self").get_length())

	marks.clear()
	record.set_recording_active(true)
	began = Time.get_ticks_usec()
	sfx.neighbour_note()
	await _wait(3.0)
	await _take("a hole by day", 4.0, sfx.hush.bind(0.5))
	sfx.self_pulse(1.0)
	await _wait(2.0)
	await _take("with your own light", 4.0, sfx.hush.bind(0.5))
	sfx.night(true)
	await _wait(5.0)
	await _take("a hole at night", 4.0, sfx.hush.bind(0.5))
	sfx.night(false)
	sfx.review(1.0, 1.0)
	sfx.outside(1.0, 1.0)
	sfx.thin(0.4, 1.0)
	await _wait(2.5)
	await _take("a hole in the review", 4.0, sfx.hush.bind(0.5))
	print("recorded %.1f s" % _save("sfx_hole").get_length())
	sfx.queue_free()
	await _wait(0.3)
	quit()


func _gaze_only() -> void:
	var nothing := func() -> void: pass
	for kind: String in {"word": 0.4, "living": 3.2, "gaze_land": 0.5, "caught": 0.5, "neighbour": 1.6}:
		await _take(kind, {"word": 0.4, "living": 3.2, "gaze_land": 0.5, "caught": 0.5, "neighbour": 1.6}[kind], sfx.blip.bind(kind))
	sfx.start()
	sfx._fade("room", 1.0, 0.3)
	await create_timer(0.4).timeout
	await _take("room", 2.0, nothing)
	# 12
	sfx.hush(true, 0.6)
	await create_timer(1.5).timeout
	await _take("12: line 1", 2.4, sfx.blip.bind("living"))
	await _take("12: line 2", 1.0, sfx.blip.bind("living"))
	sfx.blip("cut")
	await create_timer(0.15).timeout
	await _take("12: cut", 2.7, nothing)
	sfx.silence(false, 0.0)
	await _take("log line", 0.6, sfx.blip.bind("op"))
	sfx.hush(false, 1.0)
	await create_timer(1.5).timeout
	# the gaze: eight seconds' warning
	sfx.gaze("returning", 8.0)
	for i in 4:
		await _take("returning %d-%d s" % [i * 2, i * 2 + 2], 1.8, nothing)
	sfx.gaze("on", 1.0)
	sfx.blip("gaze_land")
	await create_timer(0.45).timeout
	await _take("on: silence", 0.2, nothing)
	await create_timer(0.3).timeout
	await _take("on: holding", 3.0, nothing)
	sfx.gaze("away", 1.5)
	await _take("away", 1.6, nothing)
	await _take("room again", 2.5, nothing)
	await _take("neighbour in room", 1.6, sfx.blip.bind("neighbour"))
	print("recorded %.1f s" % _save("sfx_gaze").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _camera_only() -> void:
	sfx.start()
	sfx._fade("room", 1.0, 0.3)
	await create_timer(0.4).timeout
	await _take("room", 2.0, func() -> void: pass)
	sfx.blip("cam_on")
	sfx.camera_room(true)
	await create_timer(0.2).timeout
	await _take("camera room", 16.0, func() -> void: pass)
	sfx.blip("seen")
	await create_timer(0.4).timeout
	await _take("seen (drop)", 1.4, func() -> void: pass)
	await create_timer(2.5).timeout
	for kind in ["cam_key0", "cam_key1", "cam_key2", "cam_pen", "cam_step", "cam_shift", "cam_beep", "cam_chair"]:
		sfx._cam_quiet = 5.0
		await _take(kind, 1.0, sfx._cam_shot.bind(kind, 1.0, 1.0))
	sfx._cam_quiet = 5.0
	await _take("machines only", 2.0, func() -> void: pass)
	sfx.blip("cam_off")
	sfx.camera_room(false)
	await create_timer(0.4).timeout
	await _take("game again", 2.0, func() -> void: pass)
	print("recorded %.1f s" % _save("sfx_camera").get_length())
	sfx.queue_free()
	await create_timer(0.3).timeout
	quit()


func _save(file: String) -> AudioStreamWAV:
	var wav := record.get_recording()
	record.set_recording_active(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	wav.save_to_wav("res://tests/out/%s.wav" % file)
	var f := FileAccess.open("res://tests/out/%s.json" % file, FileAccess.WRITE)
	f.store_string(JSON.stringify(marks))
	f.close()
	return wav
