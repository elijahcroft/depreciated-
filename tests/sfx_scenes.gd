extends SceneTree
## The two endings of Part 16 as somebody hears them, written to wav: every call the story makes, at its second,
## with the player's own part in it (when they press, how long they wait, that they look around).
##   --headless --audio-driver Dummy --path . --script res://tests/sfx_scenes.gd -- --scene=stay_15 [--out=DIR]
## Scenes: stay_15, stay_15_slow (every key as late as it goes, and E is held), stay_16, stay_16_home, leave_14, leave_15,
## leave_15_slow, and talking_1, talking_2, talking_3: the two small voices, in each of the three ways. One after another with commas; side by side is quicker: one Godot for each.
## Nobody has listened to what comes out. tests/sfx_tune.py measures it.

var sfx: Node
var capture: AudioEffectCapture
var bed: AudioEffectCapture             # the music and the piano alone
var camera: Camera3D
var out := "res://tests/out/sfx_scenes/"
var marks: Array = []
var pressed := 0.0


func _initialize() -> void:
	var scenes: PackedStringArray = ["stay_15"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			scenes = arg.trim_prefix("--scene=").split(",")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=").path_join("")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	camera = Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	await process_frame
	for scene in scenes:
		await _new_sfx()
		marks.clear()
		capture.clear_buffer()
		bed.clear_buffer()
		await call("_" + scene.trim_suffix("_slow").trim_suffix("_home").rstrip("_123") if scene.begins_with("talking") else "_" + scene.trim_suffix("_slow").trim_suffix("_home"), scene)
		await _until(marks.back()[0] + 0.7)
		_save(scene, capture)
		_save(scene + "_music", bed)
		var f := FileAccess.open(out + scene + ".txt", FileAccess.WRITE)
		for m: Array in marks:
			f.store_line("%.3f\t%s" % m)
		f.close()
		print(scene, ": %.1f s" % marks.back()[0])
	quit()


func _new_sfx() -> void:
	if sfx:
		sfx.free()
	sfx = load("res://scripts/sfx.gd").new()
	root.add_child(sfx)
	if not sfx.is_node_ready():
		await process_frame
	sfx.finish_building()
	sfx.face(0.0)
	if capture == null:
		capture = AudioEffectCapture.new()
		capture.buffer_length = 90.0
		AudioServer.add_bus_effect(0, capture)
		bed = AudioEffectCapture.new()
		bed.buffer_length = 90.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"SfxMusic"), bed)
	sfx.start()
	sfx.silence(false, 0.0)
	sfx._apply(1.0, "room")
	await create_timer(0.3).timeout


func _now() -> float:
	return capture.get_frames_available() / 44100.0


## By the sound that has been made, not by the clock: then the seconds are right on a busy machine too.
func _until(second: float, every_frame: Callable = Callable()) -> void:
	while _now() < second:
		await process_frame
		if every_frame.is_valid():
			every_frame.call(_now())


func _mark(what: String) -> void:
	marks.append([_now(), what])


## Steps at their seconds, counted from `from`.
func _play(from: float, steps: Array, every_frame: Callable = Callable()) -> void:
	for step: Array in steps:
		await _until(from + step[0], every_frame)
		if step[1] != "":
			_mark(step[1])
		if step.size() > 2:
			step[2].call()


## Key 3, as the hud and the story sound it.
func _key(text: String) -> void:
	_mark("you: " + text)
	sfx.blip("pick")
	sfx.blip("sink")


func _save(name: String, from: AudioEffectCapture) -> void:
	var frames := from.get_buffer(from.get_frames_available())
	var data := PackedByteArray()
	data.resize(frames.size() * 4)
	for i in frames.size():
		data.encode_s16(i * 4, int(clampf(frames[i].x, -1.0, 1.0) * 32767.0))
		data.encode_s16(i * 4 + 2, int(clampf(frames[i].y, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = int(AudioServer.get_mix_rate())
	wav.data = data
	wav.save_to_wav(ProjectSettings.globalize_path(out) + name + ".wav")


# ---------------------------------------------------------------- STAY 15

## Next door over the edge, one step too far, back the whole hall, and at the end the whole way out.
func _its_way(now: float, gone: float) -> void:
	if now < 3.0:
		sfx.tall(0.85, true)
	elif now < 5.0:
		sfx.tall(lerpf(0.9, 1.04, clampf((now - 3.0) / 0.8, 0.0, 1.0)), now < 3.8)
	elif now < 8.0:
		sfx.tall(lerpf(1.04, 0.0625, smoothstep(5.0, 8.0, now)), true)
	elif gone < 0.0 or now < gone:
		sfx.tall(0.0625, false)
	elif now < gone + 4.0:
		sfx.tall(lerpf(0.0625, 1.2, smoothstep(0.0, 1.0, (now - gone) / 4.0)), true)


func _stay_15(name: String) -> void:
	var slow := name.ends_with("_slow")
	# (the end of scene 14: three layers of it, and the wall open)
	sfx.far_wall(0.4, 0.0)
	sfx.music("telling", 0.0)
	sfx.music_layer(2, true, 0.0)
	sfx.music_layer(3, true, 0.0)
	sfx.press(0.6, 0.0)
	await _until(3.0)
	var t := _now()
	_mark("cut, and the long note")
	sfx.cut()
	sfx.music("let_go", 0.0)
	sfx.blip("word")
	var way := func(now: float) -> void: _its_way(now - t, -1.0)
	await _play(t, [
		[7.9, "note_soon", sfx.note_soon],
		[8.4, "next door's note, close", sfx.next_note.bind("")],
		[10.0, "their light", sfx.press.bind(1.0, 2.0)],
		[11.5, "next door: are you there", sfx.neighbour_tick],
		[12.6, "the key", sfx.blip.bind("choice")]], way)
	await _until(_now() + (6.0 if slow else 1.4), way)
	if not slow:
		_key("yes")
	var u := _now()
	await _play(u, [
		[1.2, "lines_going", sfx.music.bind("lines_going")],
		[9.2, "next door: are you there", sfx.neighbour_tick],
		[10.2, "the key", sfx.blip.bind("choice")]], way)
	await _until(_now() + (8.0 if slow else 1.8), way)
	if not slow:
		_key("who is that")
	u = _now() + 1.4
	way = func(now: float) -> void: _its_way(now - t, u + 5.0 - t)
	await _play(u, [
		[0.0, "goodbye. next door: next door", func() -> void:
			sfx.music("goodbye")
			sfx.neighbour_tick()],
		[3.0, "next door: i will send it back", sfx.neighbour_tick],
		[5.0, "it goes"],
		[8.0, "the far wall", sfx.far_wall.bind(0.0, 1.6)]], way)
	await _until(u + 9.0, way)
	sfx.tall(2.0, false)
	await _until(u + (14.0 if slow else 11.0))
	_mark("cut")
	sfx.cut()


# ---------------------------------------------------------------- STAY 16

func _stay_16(name: String) -> void:
	sfx.home_on = name.ends_with("_home")
	sfx.cut()
	await _until(0.0)
	_mark("black")
	var next := [2.6]
	var look := func(now: float) -> void:
		camera.rotate_y(deg_to_rad(60.0) * root.get_process_delta_time())
		if now > next[0] and now < 12.0:
			next[0] = now + 1.0 / 13.0
			sfx.blip("light")
	await _play(0.0, [
		[2.0, "the first sound", sfx.first_sound],
		[2.25, "first_word", func() -> void:
			sfx.music("first_word", 0.0)
			sfx.light_piano("first_word")],
		[10.0, "the yellow light comes in"],
		[11.0, "too far, and it turns"],
		[12.0, "it is back. The music stops", func() -> void:
			sfx.light_piano("")
			sfx.music_stop(0.0)],
		[14.5, "you look at it: us", sfx.blip.bind("home")],
		[17.5, "cut", sfx.cut]], look)


# ---------------------------------------------------------------- LEAVE 14, from the wall

func _leave_14(_name: String) -> void:
	sfx.press(0.0, 0.0)
	sfx.face(PI / 2.0)
	await _play(0.0, [
		[1.0, "it stands at the wall", sfx.next_note.bind("")],
		[2.0, "next door: good", sfx.neighbour_tick],
		[4.0, "next door: i will not mind", sfx.neighbour_tick],
		[6.0, "the key", sfx.blip.bind("choice")],
		[8.0, "you: i will", sfx.blip.bind("pick")],
		[9.5, "next door: go", sfx.neighbour_tick],
		[11.0, "the far wall", sfx.far_wall.bind(1.0, 2.0)],
		[14.0, "you turn away. walk", func() -> void:
			sfx.face(0.0)
			sfx.music("walk")]])
	var t := _now()
	var walking := func(now: float) -> void: sfx.music_far(clampf((now - t) / 14.0, 0.0, 1.0))
	await _play(t, [
		[15.0, "E. it goes back", sfx.blip.bind("catch_away")],
		[16.0, "you turn and watch it", sfx.face.bind(PI)],
		[20.0, "it is there", sfx.blip.bind("catch_home")],
		[25.0, "over the edge: cut", sfx.cut]], walking)


# ---------------------------------------------------------------- LEAVE 15

func _leave_15(name: String) -> void:
	var slow := name.ends_with("_slow")
	sfx.cut()
	_mark("over the edge")
	var next := [1.6]
	var seen := [false]
	var look := func(now: float) -> void:
		if seen[0]:
			return
		camera.rotate_y(deg_to_rad(60.0) * root.get_process_delta_time())
		if now > next[0]:
			next[0] = now + 1.0 / 13.0
			sfx.blip("light")
	await _play(0.0, [
		[1.45, "outside", func() -> void:
			sfx.music("outside", 0.0)
			sfx.light_piano("outside")
			sfx.wide(1.0, 8.0)],
		[7.5, "note_soon", sfx.note_soon],
		[8.0, "next door's note, from behind", sfx.next_note.bind("far")]], look)
	await _until(26.0 if slow else 10.4, look)
	_mark("T: you see it")
	seen[0] = true
	sfx.face(PI)
	sfx.light_piano("")
	sfx.music_hold(true)
	var t := _now()
	await _play(t, [[2.0, "the key", sfx.blip.bind("choice")]])
	await _until(t + (10.0 if slow else 3.6))
	if not slow:
		_key("are you there")
	u_press(slow)
	var u := _now()
	await _play(u, [
		[0.4, "as bright as it can be: yes", sfx.next_note.bind("wide")],
		[3.0, "yellow to white"],
		[7.0, "it is white, and goes to the middle", sfx.next_exact.bind(true)],
		[9.0, "I like the tests.", sfx.next_note.bind("flat")],
		[12.0, "the rooms go"],
		[19.0, "they are gone"],
		[20.0, "the key", sfx.blip.bind("choice")]])
	await _until(_now() + 1.5)
	_key("are you there")
	u = _now()
	await _play(u, [
		[4.0, "I am.", sfx.blip.bind("word")],
		[6.6, "cut", sfx.cut]])


func u_press(slow: bool) -> void:
	_mark("music_go" + (", by itself" if slow else ""))
	sfx.music_go()


## A few lines that are in the game, of both of them: in the quiet room, again with music, and what is left of it when next door has
## forgotten you.
func _talking(scene: String) -> void:
	sfx.talk_as = int(scene.right(1))
	seed(11)                                     # the same words to the same notes, all three times
	sfx.face(0.5)
	var lines := [[0.6, "next", "are you there"], [2.5, "you", "yes"], [3.9, "next", "sorry. i always do that"],
		[6.3, "you", "why are you helping me"], [8.4, "next", "i thought there would be time"]]
	for from: float in [0.0, 12.0]:
		if from > 0.0:
			await _until(from - 1.0)
			_mark("with music")
			sfx.music("catch", 0.0)
		for line: Array in lines:
			await _until(from + line[0])
			_says_it(line[1], line[2])
	await _until(23.0)
	sfx.music_stop(1.0)
	await _until(24.6)
	sfx.next_exact(true)
	_says_it("next", "i like the tests")
	await _until(26.3)
	_mark("end")


func _says_it(who: String, text: String) -> void:
	_mark(who + ": " + text)
	if who == "next":
		sfx.neighbour_tick()
	else:
		sfx.blip("under")
	sfx.talk(who, text, 0.0)
