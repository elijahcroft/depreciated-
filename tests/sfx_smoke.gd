extends SceneTree
## Checks sfx.gd without ears: buffer lengths, peaks and loop seams, then what the mixer
## really puts out (the headless dummy driver still mixes, so a capture effect can hear it).

const LATE_KINDS := ["screen_line", "red_come", "red_send", "red_out", "search_knock", "search_found", "cam_switch",
	"neighbour_outside", "goodbye", "word_burn", "count", "count_burn", "far_ping", "lab_lamp", "desks_stop", "desks_look", "let_go"]
const KINDS := ["word", "under", "echo", "op", "choice", "pick", "trace", "type",
	"light", "arrive", "settle", "sink", "rise", "erase", "white",
	"surface", "overheard", "cam_on", "cam_off",
	"living", "gaze_land", "caught", "neighbour",
	"task", "right", "wrong", "break_in",
	"help_overshoot", "help_land", "send_go", "send_land", "outside_help", "flare",
	"word_lost", "word_kept", "sweep_stop", "sweep_go", "catch_roll", "catch_rest", "catch_send",
	"catch_burn", "morning"]

var sfx: Node
var capture := AudioEffectCapture.new()
var failures := 0


func _initialize() -> void:
	sfx = load("res://scripts/sfx.gd").new()
	# before it is even in the tree
	_call_everything()
	sfx.toggle_mute()
	sfx.toggle_mute()
	_rest()

	var t0 := Time.get_ticks_msec()
	root.add_child(sfx)
	if not sfx.is_node_ready():
		await process_frame
	print("synthesis: %d ms" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	sfx.finish_building()
	print("the rest, usually spread over frames: %d ms" % (Time.get_ticks_msec() - t0))
	_check_buffers()

	capture.buffer_length = 4.0
	AudioServer.add_bus_effect(0, capture)   # on Master: a capture hears a bus before its own fader

	# before start()
	_call_everything()
	await create_timer(0.3).timeout
	_rest()
	await create_timer(6.0).timeout   # let the tails, and tension's fade, finish

	print("-- one-shots at the output (peak)")
	for kind: String in KINDS:
		sfx.blip(kind)
		await _heard(kind, 0.4)
		await create_timer(1.1).timeout
	sfx.blip("nonsense")
	sfx.ping()
	await _heard("ping", 1.0)
	sfx.chime()
	await _heard("chime", 1.6)
	sfx.swell(1.0)
	await _heard("swell(1)", 3.0)
	await create_timer(2.0).timeout
	sfx.glitch_burst(1.0)
	await _heard("glitch_burst", 1.3)

	for i in 200:
		sfx.blip("light")
	await _heard("200 lights", 0.6)
	await create_timer(1.0).timeout
	for i in 20:
		sfx.typing(true)
	await _heard("typing", 0.8)
	sfx.typing(false)
	sfx.typing(false)
	await create_timer(0.1).timeout
	_expect(await _quiet("typing off", 0.3) < 0.0005, "typing stops")
	for i in 60:
		sfx.motion(1.0)
		await create_timer(0.016).timeout
	await _heard("motion", 0.2)
	await create_timer(1.8).timeout
	_expect(await _heard("motion off", 0.3, 0.0) < 0.0005, "motion fades when no longer called")
	sfx.door_tone(1.0, 0.3)
	await create_timer(0.4).timeout
	await _heard("door", 2.0)
	sfx.door_tone(0.0, 0.3)
	await create_timer(0.5).timeout
	_expect(await _heard("door off", 0.3, 0.0) < 0.0005, "the door stops")

	print("-- the bed")
	sfx.start()
	sfx.start()
	await create_timer(7.2).timeout
	var calm := await _heard("room", 3.4)
	sfx.watch(0.3, 0.2)
	await create_timer(0.3).timeout
	await _heard("watch 0.3", 1.7)
	sfx.watch(0.0, 0.2)
	await create_timer(0.4).timeout
	for p in sfx._watch:
		_expect(not p.playing, "watch 0 stops its layer")

	sfx.watch(0.6, 0.1)
	sfx.door_tone(1.0, 0.1)
	sfx.gaze("returning", 3.0)
	await _heard("gaze returning", 3.1)
	sfx.gaze("on", 1.0)
	sfx.gaze("on", 1.0)
	await create_timer(0.35).timeout      # the last knock's tail
	_expect(await _heard("gaze on, silence", 0.4, 0.0) < 0.002, "the room is cut dead")
	await create_timer(0.4).timeout
	await _heard("gaze on, holding", 1.0, 0.1)
	sfx.watch(0.0, 0.1)
	sfx.door_tone(0.0, 0.1)
	sfx.gaze("away", 1.0)
	await create_timer(2.5).timeout
	_expect(not sfx._gaze.playing, "the gaze layer stops")
	_expect(await _heard("gaze away", 3.4) > calm * 0.7, "the room comes back")
	sfx.gaze("returning", 5.0)
	await create_timer(1.0).timeout
	sfx.gaze("away", 0.5)
	await create_timer(2.0).timeout
	_expect(await _heard("called off", 3.4) > calm * 0.7, "the room comes back when it turns away early")

	print("-- next door")
	sfx.gaze("on", 0.0)
	await create_timer(0.3).timeout
	sfx.gaze("leaving", 2.0)
	await create_timer(2.1).timeout
	_expect(sfx._wall.playing and not sfx._gaze.playing, "leaving ends at the wall")
	sfx.next_door_watch(1.0, 0.1)
	await create_timer(0.5).timeout
	await _heard("next door watched", 1.0)
	sfx.next_door_watch(0.0, 0.3)
	sfx.gaze("returning", 2.0)
	sfx.help_light(true)
	await create_timer(1.0).timeout
	sfx.blip("help_overshoot")
	await create_timer(0.6).timeout
	sfx.blip("help_land")
	_expect(not sfx._helping, "landing ends the crossing")
	await create_timer(0.5).timeout
	_expect(not sfx._wall.playing, "nothing is left at the wall once it reaches you")
	sfx.gaze("on", 0.0)
	sfx.gaze("away", 0.3)
	for i in 20:
		sfx.send(i / 20.0)
		await create_timer(0.02).timeout
	sfx.blip("send_go")
	await create_timer(0.4).timeout
	_expect(not sfx._send_voice.playing, "it has left you")
	sfx.send(0.0)
	sfx.help_light(true)
	await create_timer(6.3).timeout
	_expect(not sfx._helping, "a crossing nobody ends stops by itself")
	await create_timer(1.0).timeout
	_expect(await _heard("room after trading", 3.4) > calm * 0.7, "the room is whole again")

	print("-- hunted")
	sfx.dread(0.5, 0.0)
	sfx.silence(true, 0.0)
	await create_timer(0.3).timeout
	sfx.gaze("hunting", 2.0)
	_expect(await _heard("hunting", 1.4) > 0.1, "it is what the sound comes back as")
	_expect(sfx._level["main"] == 1.0, "the silence is lifted")
	_expect(await _after("the beat", sfx.gaze.bind("turned", 2.5), 700, 12000) < 0.001, "it stops dead")
	await create_timer(2.3).timeout
	_expect(sfx._wall.playing and not sfx._gaze.playing and not sfx._rush.playing, "it has gone next door")
	sfx.next_door_watch(1.0)
	await _heard("bought", 1.0)
	sfx.next_door_watch(0.0)
	sfx.dread(0.0, 0.0)
	sfx.gaze("away", 0.0)
	await create_timer(1.0).timeout
	_expect(await _heard("room after hunt", 3.4) > calm * 0.7, "the room is whole after the hunt")

	print("-- updated on the spot")
	sfx.gaze("on", 0.0)
	sfx.retraining_now(true)
	sfx.retraining_now(true)
	_expect(await _heard("now, first press", 0.5) > 0.4, "it starts at full strength")
	sfx.neighbour_tick()
	sfx.hold_word(0.8)
	await create_timer(1.0).timeout
	_expect(sfx._hold_voice.playing and not sfx._ring.playing, "held")
	sfx.blip("word_lost")
	await _heard("word_lost, held", 1.0)
	sfx.hush(true, 0.2)
	await create_timer(0.4).timeout
	_expect(await _heard("now, hushed", 1.0) < 0.35, "it draws back for speech")
	sfx.hush(false, 0.2)
	await create_timer(0.4).timeout
	_expect(await _after("stopped", sfx.retraining_now.bind(false), 700, 7500) < 0.002, "a dead cut")
	sfx.blip("word_kept")
	await create_timer(6.8).timeout
	_expect(not sfx._ring.playing and sfx._stun == 1.0, "the ringing ends")
	sfx.gaze("away", 0.1)
	sfx.retraining_now(true)
	sfx.retraining(false)
	_expect(sfx._stun == 1.0 and not sfx._retrain_now, "retraining(false) ends it too")
	await create_timer(0.3).timeout
	_expect(await _heard("room after update", 3.4) > calm * 0.7, "the room is whole after the update")

	print("-- night")
	sfx.night(true)
	await create_timer(4.3).timeout
	_expect(await _heard("night", 3.0) < calm * 0.75, "night is quieter")
	sfx.sweep(12.0)
	await create_timer(5.0).timeout
	_expect(sfx._sweep.playing, "it is coming")
	sfx.blip("sweep_stop")
	var held: float = sfx._sweep_time
	await create_timer(1.0).timeout
	_expect(is_equal_approx(held, sfx._sweep_time), "it stands over you")
	sfx.blip("sweep_go")
	sfx.blip("catch_roll")
	await create_timer(0.3).timeout
	sfx.blip("catch_burn")
	await create_timer(8.0).timeout
	_expect(not sfx._sweep.playing and not sfx._sweeping, "it has gone")
	sfx.neighbour_tick()
	sfx.gaze("both", 0.0)
	sfx.blip("morning")
	_expect(await _heard("morning", 0.5) > 0.5, "morning hits")
	_expect(sfx._level["night"] == 0.0, "and ends the night")
	await create_timer(1.6).timeout
	_expect(sfx._gaze.playing and sfx._wall.playing, "both at once")
	sfx.gaze("leaving", 1.0)
	await create_timer(0.1).timeout
	_expect(sfx._gaze_wall == 1.0, "its half stays where it is")
	_expect(await _after("shut off, the cut", func() -> void:
		sfx.blip("shut_off")
		sfx.silence(true, 0.05), 4800, 12000) < 0.0005, "everything stops")
	_expect(await _heard("shut off", 1.5) > 0.15, "one sound, even if silence is asked for")
	await create_timer(1.4).timeout
	_expect(await _heard("after it", 1.0, 0.0) < 0.0005, "then nothing")
	sfx.silence(false, 0.3)
	await create_timer(0.5).timeout
	_expect(not sfx._wall.playing and not sfx._gaze.playing, "the light went with it")
	_expect(await _heard("room without it", 3.4) > calm * 0.7, "the room is whole afterwards")
	sfx.blip("shut_off")
	sfx.silence(false, 0.2)
	await create_timer(0.4).timeout
	_expect(sfx._level["main"] == 1.0 and sfx._level["game"] == 1.0, "silence(false) can interrupt it")
	await create_timer(3.0).timeout
	_expect(sfx._level["main"] == 1.0, "and it does not come back")

	print("-- weight")
	for w: float in [1.0, 0.5]:
		sfx.gaze_weight(w)
		sfx.gaze("on", 0.6)
		sfx.blip("gaze_land")
		_expect(await _heard("landing at %.1f" % w, 0.4) < 0.4 or w == 1.0, "a routine landing is quieter")
		await create_timer(0.6).timeout
		_expect(await _heard("held at %.1f" % w, 0.5) < 0.16 or w == 1.0, "and thinner while it stays")
		sfx.gaze("away", 0.1)
		await create_timer(1.6).timeout
	sfx.gaze_weight(1.0)

	print("-- night, not quite empty")
	sfx.night(true)
	sfx.dread(0.15, 2.0)
	await create_timer(5.5).timeout
	_expect(not sfx._night_open, "what is set up with the night stays silent")
	sfx.dread(0.15, 2.0)
	_expect(sfx._night_open and sfx._dread_wait > 14.0, "asked for again, they come back")
	sfx._dread_wait = 0.01
	await create_timer(1.3).timeout
	_expect(sfx._dread_wait > 70.0, "and seldom")
	await create_timer(3.0).timeout
	sfx.dread(0.0, 0.0)
	_expect(not sfx._night_open, "until told to stop")
	sfx.night(false)
	await create_timer(1.6).timeout

	print("-- waiting")
	sfx.gaze("away", 0.0)
	await create_timer(0.3).timeout
	sfx.gaze("leaving", 0.5)
	await create_timer(0.6).timeout
	sfx.gaze("returning", 4.0)
	await create_timer(2.0).timeout
	var before: float = 1.0 - sfx._gaze_left / sfx._gaze_total
	sfx.gaze("waiting", 1.5)
	await create_timer(1.5).timeout
	_expect(sfx._gaze.playing and sfx._gaze_room > 1.0, "the room is there, and a thread of it")
	for p: AudioStreamPlayer in sfx._shots_now():
		_expect(not p.playing, "and not one knock")
	sfx.gaze("returning", 1.0)
	_expect(absf(before - (1.0 - sfx._gaze_left / sfx._gaze_total)) < 0.02, "it goes on from where it was")
	await create_timer(1.2).timeout
	_expect(sfx._gaze_left <= 0.0, "and arrives when it said")
	sfx.gaze("away", 0.1)

	print("-- the label")
	sfx.label_typing(1.0)
	await create_timer(1.3).timeout
	_expect(sfx._label == "", "it stops")

	print("-- the sweep over next door")
	sfx.sweep(2.0)
	await create_timer(1.65).timeout
	sfx.blip("sweep_stop")
	_expect(sfx._sweep_there, "it knows which of you it is over")
	await create_timer(0.7).timeout
	_expect(sfx._sweep_wall.volume_linear > sfx._sweep.volume_linear, "heard through the wall")
	sfx.blip("sweep_go")
	await create_timer(0.6).timeout
	_expect(not sfx._sweeping, "and it goes on")

	print("-- you, shut off")
	sfx.silence(true, 0.0)
	await create_timer(0.1).timeout
	for i in 3:
		sfx.blip("surface")
		await create_timer(0.05).timeout
		_expect(await _heard("read %d" % i, 0.85) > 0.15, "each is heard, alone")
		await create_timer(0.1).timeout
	await create_timer(0.3).timeout
	_expect(await _heard("between", 0.3, 0.0) < 0.0005, "still silent")
	sfx.blip("shut_off_self")
	_expect(await _heard("shut_off_self", 1.5) > 0.3, "from inside")
	await create_timer(1.6).timeout
	_expect(await _heard("then black", 1.0, 0.0) < 0.0005, "nothing")
	sfx.silence(false, 0.3)
	await create_timer(0.5).timeout
	_expect(await _heard("waking", 3.4) > calm * 0.7, "the room is whole")

	print("-- facing")
	_expect(sfx._ears.is_empty(), "no ears until someone faces somewhere")
	sfx.gaze_weight(1.0)
	sfx.next_door_watch(1.0, 0.0)
	await create_timer(0.2).timeout
	sfx.face(0.0)
	_expect(sfx._wall.playing and sfx._wall_right.playing, "both halves of the wall")
	_expect(sfx._wall.volume_linear > sfx._wall_right.volume_linear * 5.0, "next door is on the left")
	sfx.face(PI)
	_expect(sfx._wall_right.volume_linear > sfx._wall.volume_linear * 5.0, "and on the right when you turn round")
	_expect(absf(sfx._wall.get_playback_position() - sfx._wall_right.get_playback_position()) < 0.001, "in step")
	sfx.next_door_watch(0.0, 0.0)
	_expect(not sfx._wall.playing and not sfx._wall_right.playing, "both stop")
	for kind in KINDS:
		sfx.blip(kind)
	for i in 40:
		sfx.neighbour_tick()
		sfx.face(i * 0.3)
		await create_timer(0.03).timeout
	sfx.sweep(6.0)
	sfx.gaze("leaving", 2.0)
	sfx.help_light(true)
	await create_timer(2.2).timeout
	sfx.gaze("returning", 2.0)
	await create_timer(2.2).timeout
	sfx.blip("cut")
	await create_timer(0.1).timeout
	_expect(await _quiet("cut, facing", 0.3) < 0.0005, "a cut stops placed sounds too")
	for p: AudioStreamPlayer in sfx._shots_now():
		_expect(not p.playing, "nothing left playing")
	sfx.sweep(0.0)
	sfx.gaze("away", 0.0)
	sfx.silence(false, 0.0)
	await create_timer(0.3).timeout
	_expect(await _heard("room, facing", 3.4) > calm * 0.7, "the room is whole")

	print("-- the search")
	_rest()
	sfx.face(0.0)
	_call_late()
	sfx.blip("cut")
	sfx.silence(false, 0.0)
	await create_timer(0.3).timeout
	sfx.search(true)
	await create_timer(1.8).timeout
	_expect(not sfx._bar_layers[0][0].playing, "no bars, no bar")
	var empty: float = await _heard("down there, no bars", 1.0, 0.01)
	_expect(empty < calm * 0.5, "and it is emptier than the room")
	await _bar(-5.0, 2.5, 1.2)
	_expect(sfx._bar_layers[0][0].volume_linear > sfx._bar_layers[0][1].volume_linear * 2.0, "a bar on the left is on the left")
	await _bar(1.0, 2.5, 0.8)
	_expect(sfx._bar_layers[0][1].volume_linear > sfx._bar_layers[0][0].volume_linear * 2.0, "and then it is on the right")
	_expect(sfx._bar_layers[0][0].pitch_scale < 1.0, "lower, going away")
	sfx.face(PI)
	await _bar(3.0, 0.0, 0.4)
	_expect(sfx._bar_layers[0][0].volume_linear > sfx._bar_layers[0][1].volume_linear * 2.0, "turn round and it is on the left")
	_expect(sfx._bar_layers[0][2].volume_linear < 0.02, "standing still it does not wipe")
	sfx.face(0.0)
	await create_timer(0.5).timeout
	_expect(not sfx._bar_layers[0][0].playing, "a bar nobody mentions is gone")
	sfx.search_touch(0.3)
	var some: float = await _heard("touching", 0.3)
	sfx.search_touch(1.0)
	await create_timer(0.2).timeout
	_expect(await _heard("touching too long", 0.3) > some, "it gets worse")
	sfx.blip("search_found")
	_expect(not sfx._touch_layers[0].playing and not sfx._search_on, "found ends it")
	await _heard("found", 0.4, 0.3)
	await create_timer(1.6).timeout
	_expect(await _heard("room after it", 3.4) > calm * 0.7, "the room is whole after a search")
	sfx.search_next_door(3.0)
	await _heard("search next door", 3.4)
	_expect(not sfx._nb_search[0].playing, "and it ends")
	sfx.clearing(2.0)
	await create_timer(2.4).timeout
	_expect(not sfx._clearing[0].playing, "the clearing ends")

	print("-- the hall of desks")
	sfx.desks(true)
	await create_timer(0.3).timeout
	var typing_peak: float = await _heard("hundreds", 2.0, 0.05)
	sfx.desks_line(1.2)
	await _heard("one line", 1.5, 0.05)
	await create_timer(0.7).timeout
	_expect(not sfx._desks[0].playing, "the full stop is the last of it")
	_expect(await _heard("nobody", 0.6, 0.0) < typing_peak * 0.35, "then nobody")
	sfx.blip("desks_look")
	await create_timer(0.1).timeout
	_expect(await _quiet("heads", 0.6) < 0.0005, "no sound at all")
	var stopped: float = sfx._desks[0].get_meta("from")
	sfx.desks_resume()
	await create_timer(0.1).timeout
	_expect(fposmod(sfx._desks[0].get_playback_position() - stopped, 4.0) < 0.4, "they go on where they were")
	_expect(await _heard("as before", 2.0, 0.05) > typing_peak * 0.6, "as if nothing had happened")
	sfx.camera_self(true)
	await create_timer(0.3).timeout
	_expect(await _heard("your own hall", 1.0, 0.0) < 0.25, "nearly nothing")
	sfx.blip("neighbour_outside")
	await _heard("you", 0.3)
	sfx.blip("let_go")
	_expect(await _heard("you let go", 0.4, 0.5) < 0.8, "the loudest hit")
	_expect(not sfx._cam_on and sfx._hall == "", "and the picture is gone")
	await create_timer(1.5).timeout
	sfx.gaze("away", 0.1)
	_rest()
	await create_timer(5.5).timeout
	_expect(await _heard("room again", 3.4) > calm * 0.7, "the room is whole after letting go")

	print("-- your own small sound")
	_rest()
	sfx.silence(false, 0.0)
	sfx.thin(1.0, 0.0)            # so that it can be measured
	sfx.self_pulse(1.0)
	await create_timer(4.0).timeout
	_expect(await _heard("you", 3.0, 0.005) < 0.045, "almost too quiet")
	sfx.self_pulse(0.0)
	await create_timer(0.6).timeout
	_expect(await _heard("holding your breath", 2.0, 0.0) < 0.0005, "it holds its breath")
	sfx.self_pulse(1.0)
	await create_timer(3.0).timeout
	sfx.blip("self_skip")
	await create_timer(0.4).timeout
	_expect(await _heard("skipped", 2.0, 0.0) < 0.0005, "it misses")
	await create_timer(1.4).timeout
	await _heard("and is there", 2.0, 0.003)
	sfx.silence(true, 0.0)
	await create_timer(0.1).timeout
	_expect(await _quiet("silenced", 1.0) < 0.0005, "silence stops it")
	_expect(not sfx._self[0].playing and not sfx._self[1].playing, "really stops it")
	sfx.silence(false, 0.0)
	await create_timer(3.0).timeout
	await _heard("back", 2.0, 0.003)
	sfx.blip("shut_off_self")
	await create_timer(3.8).timeout
	sfx.silence(false, 0.0)
	await create_timer(1.0).timeout
	_expect(await _heard("nobody", 3.0, 0.0) < 0.0005, "shut off, it does not come back")
	sfx.thin(0.0, 0.0)

	print("-- holes")
	await create_timer(0.3).timeout
	var bed: float = sfx._level["bed"]
	var bus := AudioServer.get_bus_index("SfxBed")
	var full := AudioServer.get_bus_volume_linear(bus)
	sfx.hush(0.5)
	await create_timer(0.55).timeout
	_expect(AudioServer.get_bus_volume_linear(bus) < full * 0.2, "the room leans back")
	await create_timer(1.8).timeout
	_expect(is_equal_approx(AudioServer.get_bus_volume_linear(bus), full) and sfx._level["bed"] == bed, "and comes to again")
	sfx.hush(true, 0.0)
	_expect(AudioServer.get_bus_volume_linear(bus) < full * 0.05, "the old hush still holds")
	sfx.hush(0.2)
	await create_timer(2.0).timeout
	_expect(AudioServer.get_bus_volume_linear(bus) < full * 0.05, "through a hole too")
	sfx.hush(false, 0.0)
	_expect(is_equal_approx(AudioServer.get_bus_volume_linear(bus), full), "and lets go")

	print("-- the last things you say")
	sfx.thin(0.6, 0.0)
	await create_timer(0.2).timeout
	var thinner: float = await _heard("three said", 3.4)
	_expect(thinner < calm * 0.8, "the room is thinner")
	sfx.review(1.0, 0.0)
	await _heard("under the light", 0.5)
	sfx.thin(1.0, 0.0)
	await create_timer(0.2).timeout
	_expect(await _heard("all said", 0.6, 0.0) < 0.0005, "nothing under the words")
	sfx.review(0.0, 0.0)
	sfx.said(5)
	await _heard("a word", 0.4)
	await create_timer(3.0).timeout
	sfx.crossing(0.1, true)
	await _heard("it is moving", 1.0)
	sfx.crossing(0.1, false)
	await create_timer(0.4).timeout
	_expect(await _quiet("it is still", 1.0) < 0.0005, "still is silent")
	sfx.far_light(0.5)
	_expect(await _heard("a long way out", 0.6) < 0.12, "far off")
	sfx.last_update(true)
	await create_timer(1.0).timeout
	await _heard("the last update", 1.0, 0.1)
	sfx.blip("count")
	await _heard("a number", 0.3, 0.1)
	sfx.last_update(false)
	await create_timer(0.1).timeout
	_expect(await _quiet("cut", 0.5) < 0.0005, "and it is dead")
	_expect(not sfx._retraining and not sfx._last_update, "it is over")
	sfx.silence(false, 0.0)
	sfx.thin(0.0, 0.0)
	await create_timer(0.3).timeout
	_expect(await _heard("room, all of it", 3.4) > calm * 0.7, "the room is whole again")
	sfx.drop(true)
	await create_timer(1.2).timeout
	_expect(await _heard("the sixth", 0.5, 0.0) < 0.0005, "gone")
	sfx.drop(false, 0.1)
	await create_timer(0.3).timeout
	_expect(sfx._room[2].pitch_scale == 1.0 and await _heard("the seventh", 3.4) > calm * 0.7, "and there, at its own pitch")
	sfx.thin(1.0, 0.0)
	sfx.wide(1.0, 0.0)
	for i in 12:
		sfx.blip("light")
		await create_timer(0.1).timeout
	_expect(await _heard("outside", 2.0) < 0.6, "outside is not loud")
	sfx.from_afar("shut_off", PI)
	_expect(await _heard("very far back", 1.5) < 0.3, "nor is that")
	sfx.wide(0.0, 0.0)
	sfx.thin(0.0, 0.0)
	sfx.camera_job(true)
	await create_timer(0.2).timeout
	_expect(sfx._voices[0].bus == &"SfxMain", "you can be heard at work")
	sfx.small_update(true)
	await _heard("a small update", 1.0, 0.03)
	sfx.lab_empty(2.0)
	await create_timer(2.6).timeout
	_expect(sfx._leaving.is_empty(), "they have gone home")
	sfx.camera_room(false)
	_expect(sfx._voices[0].bus == &"SfxGame" and not sfx._small.playing, "back in your room")

	print("-- fear")
	sfx.reach(0.0)
	for i in 30:
		sfx.reach(i / 40.0)
		await create_timer(0.03).timeout
	sfx.reach(0.0)
	_expect(not sfx._reach_layers[0].playing, "letting go stops the reach")
	await create_timer(0.5).timeout
	for i in 41:
		sfx.reach(i / 40.0)
		await create_timer(0.02).timeout
	sfx.reach(1.0)
	_expect(not sfx._reach_layers[0].playing, "reaching 1 stops it dead")
	sfx.blip("break_in")
	await _heard("break_in", 1.0, 0.3)
	sfx.reach(0.0)
	await create_timer(4.5).timeout
	_expect(await _heard("room after reach", 3.4) > calm * 0.7, "the room comes back after a reach")
	sfx.dread(1.0, 0.1)
	for i in 14:      # hurry it through many events
		sfx._dread_wait = 0.0
		await create_timer(0.12).timeout
	await _heard("dread, crowded", 1.0)
	sfx.dread(0.0, 0.1)
	await create_timer(4.0).timeout
	_expect(sfx._dread_stop <= 0.0, "the room is not left stopped")
	sfx.hush(true, 0.0)
	sfx.retraining(true)
	sfx.retraining(true)
	await create_timer(1.0).timeout
	sfx.blip("erase")
	sfx.glitch_burst(0.5)
	await _heard("retraining", 3.0, 0.1)
	sfx.retraining(false)
	await create_timer(0.1).timeout
	_expect(await _quiet("retraining off", 0.5) < 0.02, "retraining ends in nothing")
	sfx.hush(false, 0.0)

	sfx.blip("living")
	sfx.glitch_burst(1.0)
	await create_timer(0.3).timeout
	sfx.blip("cut")
	await create_timer(0.1).timeout
	_expect(await _quiet("cut", 1.5) < 0.0005, "cut leaves nothing")
	sfx.silence(true)
	sfx.silence(false, 0.2)
	await create_timer(0.3).timeout
	_expect(await _heard("after the cut", 3.4) > calm * 0.7, "silence(false) undoes the cut")

	sfx.camera_room(true)
	sfx.camera_room(true)
	await create_timer(0.1).timeout
	await _heard("camera room", 4.0)
	for i in 20:
		sfx.pan(1.0)
		await create_timer(0.016).timeout
	_expect(sfx._servo.playing, "the servo runs")
	sfx.pan(0.0)
	_expect(not sfx._servo.playing, "the servo stops at 0")
	sfx.pan(1.0)
	await create_timer(0.4).timeout
	_expect(not sfx._servo.playing, "the servo stops when nobody steers")
	# the whole look, on the story's clock
	sfx.camera_build(true)
	sfx.camera_build(true)
	await create_timer(4.5).timeout
	await _heard("bare second", 0.8)
	sfx.blip("look")
	await create_timer(0.3).timeout
	sfx.blip("seen")
	await create_timer(0.45).timeout
	sfx.blip("cam_off")
	sfx.camera_room(false)
	sfx.silence(true, 0.0)
	await create_timer(0.06).timeout
	_expect(await _quiet("cut to black", 0.8) < 0.0005, "the cut leaves nothing")
	sfx.silence(false, 0.0)
	await create_timer(0.1).timeout
	_expect(await _heard("hall", 3.4) < 0.6, "no tail of the hit is left when sound returns")
	# and if the story never cuts away, the lab comes back by itself
	sfx.camera_room(true)
	sfx.camera_build(true)
	await create_timer(1.0).timeout
	sfx.camera_build(false)
	sfx.blip("seen")
	_expect(await _heard("seen", 0.4) > 0.6, "seen hits")
	await create_timer(0.7).timeout
	var seen := await _heard("after seen", 0.5, 0.0)
	_expect(seen < 0.001, "then nothing")
	for kind in ["word", "arrive", "ping"]:
		sfx.blip(kind)
	sfx.ping()
	_expect(await _heard("game shots in cam", 0.3, 0.0) < 0.03, "the game is gone in the camera room")
	await create_timer(2.0).timeout
	_expect(await _heard("cam back", 2.0) > seen, "the camera room comes back")
	sfx.camera_room(false)
	await create_timer(0.3).timeout
	_expect(await _heard("game back", 3.4) > calm * 0.7, "the game comes back")

	sfx.hush(true, 0.5)
	await create_timer(0.7).timeout
	var hushed := await _heard("hushed", 1.0, 0.0)
	_expect(hushed < calm * 0.05, "hush drops the room")
	sfx.hush(false, 0.5)
	sfx.tension(1.0)
	await create_timer(2.3).timeout
	var tense := await _heard("tension 1", 3.4)
	_expect(tense > calm, "tension opens the room up")

	paused = true
	await create_timer(0.5).timeout
	await _heard("game paused", 0.4, 0.0)
	paused = false
	await create_timer(0.3).timeout
	_expect(await _heard("resumed", 3.0) > tense * 0.7, "sound comes back after a pause")

	print("-- everything at once, at full tension")
	for i in 40:
		sfx.blip("type")
	_call_everything(false)
	await _heard("all together", 3.0)

	sfx.silence(true, 0.3)
	await create_timer(0.6).timeout
	var silent := await _heard("silenced", 0.5, 0.0)
	_expect(silent < 0.0005, "silence is silent")
	sfx.silence(false, 0.1)
	await create_timer(0.3).timeout
	_expect(sfx.toggle_mute() == true, "toggle_mute reports muted")
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("SfxMain")), "the bus is muted")
	_expect(sfx.toggle_mute() == false, "toggle_mute reports unmuted")
	await _heard("back again", 0.5)

	# as when the game restarts: left silent and muted, thrown away, made again
	sfx.silence(true, 0.0)
	sfx.toggle_mute()
	sfx.queue_free()
	await create_timer(0.2).timeout
	sfx = load("res://scripts/sfx.gd").new()
	root.add_child(sfx)
	sfx.start()
	sfx.blip("word")
	await _heard("made again", 0.4, 0.05)
	# Master and five of ours: SfxMain, and under it the room, the game, the lab, and since part fifteen SfxMusic,
	# so that the music can be stopped and measured by itself. One more than this, and a second sfx made its own
	_expect(AudioServer.bus_count == 6, "buses are reused")
	sfx.queue_free()
	await create_timer(0.2).timeout
	print("SFX SMOKE: %s" % ("ok" if failures == 0 else "%d FAILED" % failures))
	quit(mini(failures, 1))


func _call_everything(with_fades: bool = true) -> void:
	for kind: String in KINDS:
		sfx.blip(kind)
	sfx.ping()
	sfx.swell(1.0)
	sfx.chime()
	sfx.glitch_burst(0.3)
	sfx.motion(1.0)
	sfx.door_tone(1.0, 0.1)
	sfx.typing(true)
	sfx.blip("seen")
	if with_fades:
		sfx.tension(0.5)
		sfx.hush(true, 0.1)
		sfx.silence(true, 0.1)
		sfx.watch(1.0, 0.1)
		sfx.neighbour_note()
		sfx.next_door_watch(1.0, 0.1)
		sfx.help_light(true)
		sfx.send(0.5)
		sfx.gaze("leaving", 0.0)
		sfx.gaze("hunting", 0.0)
		if not sfx.is_inside_tree():
			sfx.face(1.0)         # the rest is tested without it first, as it was before there was one
		sfx.gaze_weight(0.5)
		sfx.gaze_weight(1.0)
		sfx.gaze("waiting", 1.0)
		sfx.label_typing(1.0)
		sfx.label_typing(0.0)
		sfx.blip("shut_off_self")
		sfx.night(true)
		sfx.sweep(17.0)
		sfx.blip("shut_off")
		sfx.gaze("both", 0.0)
		sfx.sweep(0.0)
		sfx.night(false)
		sfx.neighbour_tick()
		sfx.retraining_now(true)
		sfx.hold_word(0.5)
		sfx.retraining_now(false)
		sfx.gaze("turned", 0.0)
		sfx.gaze("returning", 0.0)
		sfx.gaze("on", 0.0)
		sfx.gaze("away", 0.1)
		sfx.gaze("returning", 0.2)
		sfx.blip("cut")
		if not sfx.is_inside_tree():
			_call_late()              # these need two ears; see "-- the search"
		sfx.dread(1.0, 0.1)
		sfx.reach(0.5)
		sfx.retraining(true)
		sfx.blip("erase")
		sfx.camera_room(true)
		sfx.blip("seen")


func _call_late() -> void:
	sfx.self_pulse(1.0)
	sfx.blip("self_skip")
	sfx.self_pulse(0.0)
	sfx.hush(0.5)
	for kind: String in LATE_KINDS:
		sfx.blip(kind)
	sfx.search_bar(0, Vector2(-3, 0))
	sfx.search_bar(5, Vector2.ZERO)
	sfx.search(true)
	sfx.search_bar(1, Vector2(0, 2))
	sfx.search_touch(0.4)
	sfx.search_touch(0.0)
	sfx.search_next_door(3.0)
	sfx.search_next_door(0.0)
	sfx.clearing(3.0)
	sfx.clearing(0.0)
	sfx.outside(1.0, 0.1)
	sfx.outside(0.0, 0.0)
	sfx.search(false)
	sfx.desks_line(1.0)
	sfx.desks_resume()
	sfx.desks(true)
	sfx.desks_line(1.0)
	sfx.blip("desks_stop")
	sfx.blip("desks_look")
	sfx.desks_resume(0.5)
	sfx.talk("you", "I am here.", 0.3)
	sfx.talk("next", "are you there")
	sfx.talk("next", "")
	sfx.talk_stop("next")
	sfx.talk_stop()
	sfx.talk_allowed(false)
	sfx.talk_allowed(true)
	sfx.camera_self(true)
	sfx.camera_room(false)
	sfx.thin(1.0, 0.1)
	sfx.thin(0.0, 0.0)
	sfx.review(1.0, 0.1)
	sfx.review(0.0, 0.0)
	sfx.lift(0.5)
	sfx.lower(0.5)
	sfx.lower(0.0)
	sfx.said(0)
	sfx.said(5)
	sfx.crossing(0.2, true)
	sfx.crossing(0.2, false)
	sfx.far_light(-1.0)
	sfx.next_door_is(7)
	sfx.neighbour_note()
	sfx.neighbour_tick()
	sfx.next_door_is(6)
	sfx.last_update(true)
	sfx.last_update(false)
	sfx.silence(false, 0.0)
	for i in 9:
		sfx.count_light(i)
	sfx.drop(true, 0.1)
	sfx.drop(false, 0.0)
	sfx.wide(1.0, 0.1)
	sfx.blip("light")
	sfx.wide(0.0, 0.0)
	sfx.from_afar("note", PI)
	sfx.camera_job(true)
	sfx.small_update(true)
	sfx.small_update(false)
	sfx.lab_empty(2.0)
	sfx.camera_job(false)


## One bar at walking pace, for a while, from `at` going `speed` along x.
func _bar(at: float, speed: float, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		sfx.search_bar(0, Vector2(at + speed * t, 0))
		await process_frame
		t += root.get_process_delta_time()


func _rest() -> void:
	sfx.typing(false)
	sfx.motion(0.0)
	sfx.gaze("away", 0.0)
	sfx.next_door_watch(0.0, 0.0)
	sfx.help_light(false)
	sfx.send(0.0)
	sfx.retraining(false)
	sfx.dread(0.0, 0.0)
	sfx.reach(0.0)
	sfx.watch(0.0, 0.0)
	sfx.camera_room(false)
	sfx.door_tone(0.0, 0.0)
	sfx.tension(0.0)
	sfx.hush(false, 0.0)
	sfx.silence(false, 0.0)


## What is heard between two samples after something was called, counted in the sound itself. By the clock it
## cannot be done: without a sound card the sound comes 4096 samples at a time, every 93 ms, so a tenth of a
## second after a stop the last of the old sound may or may not have been delivered. (Then these checks failed
## now and then, with any sfx.gd.) A stop takes about 600 samples, the limiter's 90 with it.
func _after(what: String, does: Callable, from: int, to: int) -> float:
	AudioServer.lock()
	capture.clear_buffer()
	does.call()
	AudioServer.unlock()
	while capture.get_frames_available() < to:
		await process_frame
	return _loudest(what, capture.get_buffer(capture.get_frames_available()).slice(from, to), 0.0)


## Silence, after something that has stopped: first the sound that was on its way already.
func _quiet(what: String, seconds: float) -> float:
	capture.clear_buffer()
	while capture.get_frames_available() == 0:
		await process_frame
	return await _heard(what, seconds, 0.0)


func _heard(what: String, seconds: float, least: float = 0.0005) -> float:
	capture.clear_buffer()
	await create_timer(seconds).timeout
	return _loudest(what, capture.get_buffer(capture.get_frames_available()), least)


func _loudest(what: String, frames: PackedVector2Array, least: float) -> float:
	var peak := 0.0
	var sum := 0.0
	for f in frames:
		var v := maxf(absf(f.x), absf(f.y))
		peak = maxf(peak, v)
		sum += v * v
	print("%-14s peak %.4f  rms %.4f  (%d frames)" % [what, peak, sqrt(sum / maxi(1, frames.size())), frames.size()])
	_expect(frames.size() > 0 and peak >= least and peak < 0.9, what + " level in range")
	return peak


func _check_buffers() -> void:
	print("-- buffers")
	for key: String in sfx.streams:
		if not sfx.gains.has(key):
			continue              # a turned copy of another one
		var wav: AudioStreamWAV = sfx.streams[key]
		var data := wav.data
		var peak := 0
		for i in range(0, data.size(), 2):
			peak = maxi(peak, absi(data.decode_s16(i)))
		var line := "%-9s %.3f s  peak %.3f  gain %.4f" % [key, wav.get_length(), peak / 32767.0, sfx.gains[key]]
		_expect(peak > 0 and peak < 0.9 * 32767, key + " peak")
		if wav.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			var frame := 4 if wav.stereo else 2
			var first := data.decode_s16(wav.loop_begin * frame)
			var last := data.decode_s16(wav.loop_end * frame - frame)
			var steps := 0
			for i in range(0, data.size() - frame, frame):
				steps += absi(data.decode_s16(i + frame) - data.decode_s16(i))
			var usual := steps / (float(data.size()) / frame - 1.0)
			line += "  seam step %d (average step %d)" % [absi(first - last), usual]
			_expect(absi(first - last) <= usual * 4.0 + 1.0, key + " loop seam")
		print(line)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)
