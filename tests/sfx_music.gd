extends SceneTree
## The second half's sound: the cut, the music and the lights that play the piano. Headless, about ten
## minutes in one go. Quicker: three Godots side by side, with a third of the parts each.
##   --headless --audio-driver Dummy --path . --script res://tests/sfx_music.gd
##   ... -- --only=cut,layers,parts,loops,hum,seven,piano,level,next,noticed,calls     some of it
##   ... -- --only=over,goodbye,hold,home,throw       the moments of Part 16, each less than a minute
##   ... -- --only=talk                     the two small voices, about a minute
##   ... -- --save                          what was heard goes to tests/out/sfx_music/*.wav
## Where it matters that something is exact, it is measured with tones made here, not with the music.

const NAMES := ["cut", "layers", "parts", "loops", "hum", "seven", "piano", "level", "next", "noticed", "calls",
	"over", "goodbye", "hold", "home", "throw", "talk"]
const OUT := "res://tests/out/sfx_music/"

var sfx: Node
var capture: AudioEffectCapture
var failures := 0
var save := false


func _initialize() -> void:
	var only: Array = NAMES
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = Array(arg.trim_prefix("--only=").split(","))
		elif arg == "--save":
			save = true
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	capture = AudioEffectCapture.new()
	capture.buffer_length = 60.0
	AudioServer.add_bus_effect(0, capture)
	await process_frame
	for what: String in only:
		print("-- ", what)
		await _fresh()
		await call("_test_" + what)
	print("SFX MUSIC: %s" % ("ok" if failures == 0 else "%d FAILED" % failures))
	quit(mini(failures, 1))


func _fresh() -> void:
	if sfx:
		sfx.free()
	sfx = load("res://scripts/sfx.gd").new()
	root.add_child(sfx)
	if not sfx.is_node_ready():
		await process_frame
	sfx.finish_building()
	sfx.face(0.0)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAILED: ", what)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## Until there is this much sound since the last clear_buffer(). Not by the clock: without a sound card, on a
## busy machine, a second of sound can take several.
func _recorded(seconds: float) -> void:
	while capture.get_frames_available() < seconds * 44100.0:
		await process_frame


## Does something between two mixes, and gives back what was heard before it and after it.
func _around(does: Callable, before: float, after: float, name: String = "") -> Array[PackedVector2Array]:
	capture.clear_buffer()
	await _recorded(before)
	AudioServer.lock()
	var at := capture.get_frames_available()
	does.call()
	AudioServer.unlock()
	await _recorded(at / 44100.0 + after)
	var all := capture.get_buffer(capture.get_frames_available())
	if save and name != "":
		_save(name, all)
	var out: Array[PackedVector2Array] = [all.slice(0, at), all.slice(at)]
	return out


func _save(name: String, frames: PackedVector2Array) -> void:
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
	wav.save_to_wav(ProjectSettings.globalize_path(OUT) + name + ".wav")


func _peak(frames: PackedVector2Array) -> float:
	var top := 0.0
	for f in frames:
		top = maxf(top, maxf(absf(f.x), absf(f.y)))
	return top


func _rms(frames: PackedVector2Array) -> float:
	var sum := 0.0
	for f in frames:
		sum += (f.x * f.x + f.y * f.y) * 0.5
	return sqrt(sum / maxi(1, frames.size()))


## Samples until there is nothing at all.
func _until_silent(frames: PackedVector2Array) -> int:
	for i in range(frames.size() - 1, -1, -1):
		if frames[i] != Vector2.ZERO:
			return i + 1
	return 0


## The biggest step from one sample to the next: a click is one that is bigger than the sound's own.
func _step(frames: PackedVector2Array) -> float:
	var top := 0.0
	for i in range(1, frames.size()):
		var d := frames[i] - frames[i - 1]
		top = maxf(top, maxf(absf(d.x), absf(d.y)))
	return top


func _db(value: float) -> String:
	return "%.1f dB" % linear_to_db(maxf(value, 0.0000001))


## How loud one frequency is (left and right together).
func _at(frames: PackedVector2Array, freq: float) -> float:
	var rate := AudioServer.get_mix_rate()
	var re := 0.0
	var im := 0.0
	var n := frames.size()
	if n == 0:
		return 0.0
	for i in n:
		var w := 0.5 - 0.5 * cos(TAU * i / n)
		var v := (frames[i].x + frames[i].y) * 0.5 * w
		re += v * cos(TAU * freq * i / rate)
		im += v * sin(TAU * freq * i / rate)
	return 4.0 * sqrt(re * re + im * im) / n


## A file made here, laid out as tests/sfx_prepare.py does it. wave: (seconds, sample) -> -1..1
func _put(file: String, seconds: float, wave: Callable) -> void:
	const HZ := 22050
	var loops: bool = file in sfx.MUSIC_ROUND
	var n := roundi(seconds * HZ)
	var spare: int = sfx.MUSIC_WRAP if loops else 0
	var lead := roundi(sfx.MUSIC_LATE.get(file, 0.0) * HZ)
	var data := PackedByteArray()
	data.resize((lead + n + spare) * 2)
	for i in n + spare:
		data.encode_s16((lead + i) * 2, int(clampf(wave.call(float(i % n) / HZ, i % n), -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = HZ
	wav.data = data
	if loops:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = lead + spare / 2
		wav.loop_end = lead + n + spare / 2
	sfx._music_files[file] = wav


func _nothing(_t: float, _i: int) -> float:
	return 0.0


# ---------------------------------------------------------------- the cut

func _everything() -> void:
	sfx.start()
	sfx.silence(false, 0.0)
	sfx.drop(false, 0.0)
	sfx._apply(1.0, "room")
	sfx.motion(1.0)
	sfx.light_piano("opening")
	sfx.ping()
	sfx.far_wall(1.0, 3.0)
	sfx.tall(0.05, true)
	sfx.press(0.8, 0.2)
	sfx.sheet(true)
	sfx.creep(0.4)
	sfx.watch(0.5, 0.2)
	sfx.outside(1.0, 0.2)
	sfx.review(0.7, 0.2)
	sfx.blip("told")
	sfx.blip("catch_roll")
	sfx.next_note("wide")
	sfx.next_note("far")
	sfx.talk("you", "I could be over there.")
	sfx.talk("next", "i thought you meant here")


func _test_cut() -> void:
	# everything there is at once, and then nothing
	for moment: String in ["telling", "first_word", "outside", "walk", "let_go", "lines_going", "goodbye"]:
		_everything()
		sfx.music(moment, 0.0)
		for i in range(2, 6):
			sfx.music_layer(i, true, 0.1)
		sfx.blip("step_back")
		await _wait(0.5)
		sfx.blip("light")
		var heard := await _around(sfx.cut, 0.6, 2.0, "cut_" + moment)
		var n := _until_silent(heard[1])
		var joint := heard[0].slice(heard[0].size() - 1) + heard[1]
		print("cut() in %-11s %s before; %d samples (%.1f ms) until exact silence, then %.1f s of it; biggest step %.4f, before it %.4f" % [moment,
			_db(_rms(heard[0])), n, n / 44.1, (heard[1].size() - n) / 44100.0, _step(joint), _step(heard[0])])
		_expect(_rms(heard[0]) > 0.02 and n < 800, "cut() leaves nothing (%s)" % moment)
		_expect(_step(joint) <= _step(heard[0]) * 1.05, "cut() does not click (%s)" % moment)
		_expect(sfx.music_now() == "", "no moment is on after a cut")
	# one low tone and nothing to hide behind: a click would be bigger than any step of its own
	for again in 6:
		_put("stay_15_one_note_loop", 1.0, func(t: float, _i: int) -> float: return 0.35 * sin(TAU * 110.0 * t))
		sfx.start()
		sfx.silence(false, 0.0)
		sfx.music("let_go", 0.0)
		await _wait(0.5 + again * 0.013)
		var heard := await _around(sfx.cut, 0.2, 0.5)
		var joint := heard[0].slice(heard[0].size() - 1) + heard[1]
		if again == 0:
			print("cut() in a low tone: biggest step %.4f, the tone's own %.4f, %d samples" % [_step(joint), _step(heard[0]), _until_silent(heard[1])])
		_expect(_step(joint) <= _step(heard[0]) * 1.02 and _until_silent(heard[1]) < 800, "no click in a low tone")
	sfx._music_files.erase("stay_15_one_note_loop")
	# music alone, stopped dead
	for moment: String in sfx.MUSIC:
		sfx.music(moment, 0.0)
		sfx.light_piano(moment if moment in ["opening", "first_word", "outside"] else "")
		for i in range(2, 6):
			sfx.music_layer(i, true, 0.0)
		await _wait(1.7 if moment == "forgetting_you" else 1.2)
		if sfx._piano_mode != "":
			sfx.blip("light")            # (the glass of any other light is not music, and rings on)
		var heard := await _around(sfx.music_stop.bind(0.0), 0.5, 1.0)
		var n := _until_silent(heard[1])
		print("music_stop(0) in %-11s %s before; %d samples" % [moment, _db(_rms(heard[0])), n])
		_expect(_rms(heard[0]) > 0.001 and n < 800, "music_stop(0) leaves nothing (%s)" % moment)
		_expect(_step(heard[0].slice(heard[0].size() - 1) + heard[1]) <= _step(heard[0]) * 1.05, "music_stop(0) does not click (%s)" % moment)
	# STAY 16 as the story has it: lights to the last moment, the piano off, and the music dead, in one frame
	sfx.first_sound()
	await _wait(0.25)
	sfx.music("first_word", 0.0)
	sfx.light_piano("first_word")
	while sfx.music_at() < 9.7:
		sfx.blip("light")
		await _wait(0.06)
	var end := await _around(func() -> void:
		sfx.light_piano("")
		sfx.music_stop(0.0), 0.0, 5.0, "first_word_end")
	print("STAY 16, second 12: %d samples, then %.1f s in which every sample is 0" % [_until_silent(end[1]), (end[1].size() - _until_silent(end[1])) / 44100.0])
	_expect(_until_silent(end[1]) < 800, "not one more note after the music has stopped")
	# what is called after it, in the same frame, is all there is
	_everything()
	await _wait(1.0)
	var after := await _around(func() -> void:
		sfx.cut()
		sfx.music("let_go", 0.0), 0.3, 1.5, "cut_and_let_go")
	print("cut() and let_go in one frame: ", _db(_rms(after[1].slice(0, 2205))), " in the first 50 ms, ", _db(_rms(after[1].slice(22050))), " later")
	_expect(_rms(after[1].slice(0, 2205)) > 0.005, "what is called after the cut is heard at once")
	sfx.cut()
	await _wait(0.2)
	_everything()
	await _wait(0.4)
	after = await _around(func() -> void:
		sfx.cut()
		sfx.silence(false, 1.0), 0.3, 1.6, "cut_and_room")
	print("cut() and the room again over a second: ", _db(_rms(after[1].slice(800, 2205))), " at first, ", _db(_rms(after[1].slice(50000))), " when it is there")
	_expect(_rms(after[1].slice(800, 2205)) < _rms(after[1].slice(50000)) * 0.12 and _rms(after[1].slice(50000)) > 0.02, "the room comes back from nothing")
	sfx.cut()
	await _wait(0.3)
	# the room alone, gone in this frame
	sfx.silence(false, 0.0)
	await _wait(0.6)
	after = await _around(sfx.drop.bind(true, 0.0), 0.4, 1.0)
	print("drop(true, 0): %s before, %d samples until exact silence" % [_db(_rms(after[0])), _until_silent(after[1])])
	_expect(_until_silent(after[1]) < 800, "drop(true, 0) is in this frame")
	_expect(_step(after[0].slice(after[0].size() - 1) + after[1]) <= _step(after[0]) * 1.05, "drop(true, 0) does not click")


# ---------------------------------------------------------------- layers and parts, with tones

func _test_layers() -> void:
	# five layers with one click each at the same moment: if they are together, it is one click
	var click := func(_t: float, i: int) -> float: return 0.15 if i % 11025 == 5000 else 0.0
	var files: Array = sfx.MUSIC["telling"]["files"]
	for file: String in files:
		_put(file, 2.0, click)
	sfx.music("telling", 0.0)
	await _wait(0.3)
	sfx.music_layer(2, true, 0.4)
	await _wait(0.7)
	sfx.music_layer(3)
	await _wait(1.0)
	sfx.music_layer(4, true, 0.0)
	sfx.music_layer(5, true, 1.0)
	await _wait(1.3)
	# paused and let go again, often: that is when they could come apart
	for i in 40:
		paused = true
		await _wait(0.03)
		paused = false
		await _wait(0.03)
	capture.clear_buffer()
	await _wait(9.0)
	var frames := capture.get_buffer(capture.get_frames_available())
	var clicks: Array[int] = []
	var widest := 0
	var i := 0
	while i < frames.size():
		if absf(frames[i].x) > 0.02:
			var first := i
			var last := i
			while i < mini(first + 4000, frames.size()):
				if absf(frames[i].x) > 0.02:
					last = i
				i += 1
			clicks.append(first)
			widest = maxi(widest, last - first)
		i += 1
	var gaps: Array[int] = []
	for k in range(1, clicks.size()):
		if clicks[k] - clicks[k - 1] not in gaps:
			gaps.append(clicks[k] - clicks[k - 1])
	print("five layers over %.1f s and %d rounds: %d clicks, each at most %d samples wide; distance between them %s (should be 22050)" % [frames.size() / 44100.0, int(frames.size() / 88200.0), clicks.size(), widest, gaps])
	_expect(clicks.size() > 14 and widest <= 6 and gaps.all(func(g: int) -> bool: return absi(g - 22050) <= 1), "the layers are one sound")
	sfx.music_stop()
	await _wait(0.1)
	# how smoothly a layer comes in: a steady tone, and no step bigger than it has at its loudest
	for file: String in files:
		_put(file, 1.0, func(t: float, _i: int) -> float: return 0.2 * sin(TAU * 220.0 * t))
	_put(files[0], 1.0, _nothing)
	sfx.music("telling", 0.0)
	await _wait(0.2)
	var fade := await _around(sfx.music_layer.bind(2, true, 0.3), 0.1, 0.8)
	print("a layer coming in over 0.3 s: biggest step %.4f, the tone's own %.4f" % [_step(fade[1].slice(0, 13000)), _step(fade[1].slice(20000))])
	_expect(_step(fade[1].slice(0, 13000)) < _step(fade[1].slice(20000)) * 1.35, "a layer comes in without steps")
	sfx.music_stop()


func _test_parts() -> void:
	# a mark in the first file where the later one's first note should fall, and that note is a mark too
	var mark := func(at: int) -> Callable: return func(_t: float, i: int) -> float: return 0.3 if i == at else 0.0
	for moment: Array in [["again", 0], ["first_word", 0], ["outside", 0]]:
		var files: Array = sfx.MUSIC[moment[0]]["files"]
		for file: String in files.slice(1):
			for other: String in files:
				_put(other, 1.0, _nothing)
			var at: float = sfx.MUSIC_LATE[file]
			_put(files[0], at + 2.0, mark.call(roundi(at * 22050) + 1100))
			_put(file, 3.0, mark.call(1100))
			sfx.music(moment[0], 0.0)
			while sfx.music_at() < at - 0.6:        # (without a sound card the music is a little slower than the clock)
				await process_frame
			capture.clear_buffer()
			await _wait(1.5)
			var frames := capture.get_buffer(capture.get_frames_available())
			var places: Array[int] = []
			for i in frames.size():
				if absf(frames[i].x) > 0.1:
					places.append(i)
			print("%s comes in %.2f s into '%s': both marks within %d samples, together %.2f (one alone is 0.30)" % [file, at, moment[0], places.back() - places.front() if places else -1, _peak(frames)])
			_expect(_peak(frames) > 0.42 and places.back() - places.front() <= 4, "it comes in to the sample (%s)" % file)
			if moment[0] != "outside":
				sfx.music_stop(0.0)
	_expect(sfx.music_now() == "outside", "it is still on")
	_put("leave_15_behind_you_3_yes", 1.0, mark.call(1100))
	var go := await _around(sfx.music_go, 0.2, 2.6)
	print("music_go() while it is still low: the first of the end at %.2f (0.30 less the music's own %.2f)" % [_peak(go[1]), sfx.MUSIC_LEVEL])
	_expect(_peak(go[1]) > 0.25, "music_go() starts the end, and all of it")
	_expect(sfx.music_now() == "", "a moment that has rung out is not on any more")


## The real files: the place where a loop closes against everything else in it.
func _test_loops() -> void:
	for file: String in ["01_opening_loop", "02_catch_loop", "05_12_catch_slow_loop", "stay_15_one_note_loop", "leave_15_one_note_loop", "stay_14_layer1_floor",
			"stay_14_layer2_your_voice", "stay_14_layer3_strings", "stay_14_layer4_running", "stay_14_layer5_sky", "leave_14_walk_1_next_door", "leave_14_walk_2_steps"]:
		var wav: AudioStreamWAV = sfx._music_wav(file)
		if wav == null:
			_expect(false, "no " + file)
			continue
		var playback := wav.instantiate_playback()
		playback.start(float(wav.loop_end) / wav.mix_rate - 1.0)
		var all := PackedVector2Array()
		while all.size() < 88200:
			all.append_array(playback.mix_audio(1.0, 1024))
		var join := _step(all.slice(44100 - 30, 44100 + 30))
		var around := _step(all.slice(44100 - 6000, 44100 - 100))
		var after := _step(all.slice(44100 + 100, 44100 + 6000))
		print("%-28s loops at %.3f s: step at the join %.5f, before it %.5f, after it %.5f" % [file, float(wav.loop_end) / wav.mix_rate, join, around, after])
		_expect(join <= maxf(around, after) * 1.1, file + " closes without a click")


# ---------------------------------------------------------------- the room, in tune

func _test_hum() -> void:
	const F_AND_C := [174.6, 261.9, 349.2, 523.8]
	sfx.start()
	sfx.silence(false, 0.0)
	await _wait(8.0)                        # it takes its time coming up
	for night in [0.0, 1.0]:
		sfx._apply(night, "night")
		await _wait(0.5)
		var was := await _around(func() -> void: pass, 3.0, 0.1)
		# the room only: the music itself is made of silence here
		_put("02_catch_loop", 1.0, _nothing)
		sfx.music("catch")
		var gliding := await _around(func() -> void: pass, 2.2, 0.1)
		await _wait(0.3)
		var during := await _around(func() -> void: pass, 3.0, 0.1)
		sfx.music_stop(0.0)
		await _wait(2.6)
		var again := await _around(func() -> void: pass, 3.0, 0.1)
		var line := "night %d: room %s; with music %s; after it %s. Peak while it changes %.3f." % [night, _db(_rms(was[0])), _db(_rms(during[0])), _db(_rms(again[0])), _peak(gliding[0])]
		for freq: float in F_AND_C:
			line += "  %d Hz: %s -> %s -> %s" % [freq, _db(_at(was[0], freq)), _db(_at(during[0], freq)), _db(_at(again[0], freq))]
			_expect(_at(during[0], freq) < _at(was[0], freq) * 0.25 or _at(was[0], freq) < 0.0003, "the room has no F and C under the music (%d Hz)" % freq)
		print(line)
	sfx.cut()


# ---------------------------------------------------------------- scene 7: forgetting

func _test_seven() -> void:
	for moment: String in ["forgetting_next_door", "forgetting_you"]:
		sfx.start()
		sfx.silence(false, 0.0)
		await _wait(0.3)
		sfx.drop(true, 0.0)
		var alone := PackedVector2Array()
		for note in 2:
			sfx.music(moment, 0.0)
			while sfx.music_at() < 5.0:
				await process_frame
			if note == 0:
				# the same place in the music, without the note
				alone = (await _around(func() -> void: pass, 0.0, 0.7))[1]
				sfx.music_stop(0.0)
				await _wait(0.2)
		var heard := (await _around(sfx.next_note.bind("small"), 0.0, 0.7, "seven_note_" + moment))[1]
		sfx.music_stop(0.0)
		await _wait(0.2)
		var note_only := (await _around(sfx.next_note.bind("small"), 0.0, 0.7))[1]
		await _wait(1.0)
		sfx.music(moment, 0.0)
		# from a twentieth of a second into it, for half a second
		var way: float = sfx.MUSIC[moment]["way"]
		var over := linear_to_db(_at(note_only.slice(2205, 24255), 587.3) / (_at(alone.slice(2205, 24255), 587.3) * way))
		var under := linear_to_db(_rms(note_only.slice(2205, 24255)) / (_rms(alone.slice(2205, 24255)) * way))
		print("%s, the small note at 8.5 s: at its own pitch %.1f dB over what the music has there; %.1f dB over all of the music while it sounds" % [moment, over, under])
		print("   its peak alone %.3f; the music before it %s, note and music together %s" % [_peak(note_only), _db(_rms(alone)), _db(_rms(heard.slice(2205, 24255)))])
		_expect(over > 12.0 and under > 9.0, "the small note is clearly heard (%s)" % moment)
		while sfx.music_at() < 7.7:
			await process_frame
		var hello := await _around(sfx.cut, 0.3, 6.0, "seven_cut_" + moment)
		print("   the cut: %s before, %d samples, then %.1f s in which every sample is 0" % [_db(_rms(hello[0])), _until_silent(hello[1]), (hello[1].size() - _until_silent(hello[1])) / 44100.0])
		_expect(_until_silent(hello[1]) < 800 and _rms(hello[0]) > 0.001, "nothing under Hello (%s)" % moment)
		var flat := await _around(sfx.next_note.bind("flat"), 0.05, 1.3)
		_expect(_peak(flat[1]) > 0.1 and _peak(flat[1].slice(50000)) == 0.0, "the flat note, and nothing after it")
		sfx.cut()
		await _wait(0.2)


# ---------------------------------------------------------------- lights and piano

## Looking round in the waking room, as world.gd does it: a light for every 0.05 radians, wherever there
## is none yet, and one now and then for somebody who stands still.
func _look(speed: float, seconds: float, camera: Camera3D) -> Array:
	var seen := {}
	var acc := 0.0
	var trickle := 0.0
	var dup := 0
	var lights := 0
	var notes: Array = []
	var last_due := -1.0
	var t := 0.0
	var most := 0
	while t < seconds:
		await process_frame
		var dt := root.get_process_delta_time()
		t += dt
		camera.rotation.y += speed * dt
		camera.rotation.x = 0.35 * sin(t * 0.4) if speed > 0.0 else 0.0
		acc += speed * dt
		trickle += dt
		if trickle > 0.7:
			trickle = 0.0
			acc += 0.06
		var found := false
		var guard := 0
		while acc >= 0.05 and guard < 6:
			guard += 1
			acc -= 0.05
			var spread := minf(PI, 0.3 + dup * 0.15)
			var y := camera.rotation.y + randf_range(-1.0, 1.0) * spread
			var p := clampf(camera.rotation.x + randf_range(-1.0, 1.0) * spread * 0.8, -1.5, 1.5)
			var d := Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))
			var lo := Vector3(-5, 0, -5)
			var hi := Vector3(5, 6, 5)
			var o := Vector3(0, 1.6, 0)
			var far := INF
			for a in 3:
				if absf(d[a]) > 1e-5:
					far = minf(far, ((hi[a] if d[a] > 0.0 else lo[a]) - o[a]) / d[a])
			var cell := Vector3i((o + d * far).round())
			if seen.has(cell):
				dup += 1
			else:
				dup = 0
				seen[cell] = true
				found = true
				lights += 1
		acc = minf(acc, 0.5)
		if found:
			sfx.blip("light")
		if sfx._piano_due >= 0.0 and last_due < 0.0:
			notes.append([snappedf(t, 0.01), sfx._piano_due_note, sfx._music_deck.p.get_playback_position()])
		last_due = sfx._piano_due
		var ringing := 0
		for deck in sfx._piano:
			if deck.p.playing:
				ringing += 1
		most = maxi(most, ringing)
	return [lights, notes, most]


func _test_piano() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	for mode: String in ["opening", "first_word", "outside"]:
		for look: Array in [["still", 0.0], ["very slow", deg_to_rad(3.0)], ["slow", deg_to_rad(12.0)], ["normal", deg_to_rad(60.0)], ["fast", deg_to_rad(240.0)]]:
			sfx.cut()
			camera.rotation = Vector3.ZERO
			await _wait(0.1)
			sfx.light_piano(mode)
			sfx.music(mode, 0.0)
			if mode == "opening":
				sfx.ping()
				await _wait(1.2)
			var seconds := 20.0 if mode == "opening" else 9.2
			capture.clear_buffer()
			var got: Array = await _look(look[1], seconds, camera)
			if save:
				_save("lights_%s_%s" % [mode, look[0]], capture.get_buffer(capture.get_frames_available()))
			var closest := 99.0
			var line := ""
			for i in got[1].size():
				line += got[1][i][1] + " "
				if i > 0:
					closest = minf(closest, got[1][i][0] - got[1][i - 1][0])
			var rate: float = got[1].size() / seconds
			print("%-10s %-9s %5.1f lights/s, %.2f piano notes/s, never closer than %.2f s, at most %d ringing: %s" % [mode, look[0], got[0] / seconds, rate, closest, got[2], line])
			_expect(rate <= 3.4 and closest > 0.15, "not too much piano (%s, %s)" % [mode, look[0]])
			_expect("D" not in line, "it never finds home")
			if look[0] == "still":
				_expect(got[1].is_empty(), "nobody who stands still gets a note (%s)" % mode)
			if mode == "first_word":
				for note: Array in got[1]:
					_expect(note[2] > 0.5 and note[2] < 8.65, "no note where the music has no room for one")
	camera.queue_free()
	sfx.cut()


# ---------------------------------------------------------------- music and next door

func _test_level() -> void:
	# next door's note over every moment: how far it stands above the music at its own frequency
	sfx.face(0.0)
	for kind: String in ["", "small", "flat", "far", "wide"]:
		var alone := await _around(sfx.next_note.bind(kind), 0.1, 1.2)
		await _wait(5.0 if kind == "wide" else 1.5)
		print("next door's note %-7s peak %.3f, %s at 587 Hz in its first half second" % ["'" + kind + "'", _peak(alone[1]), _db(_at(alone[1].slice(0, 22050), 587.3))])
	for moment: String in sfx.MUSIC:
		sfx.music(moment, 0.0)
		sfx.music_layer(2, true, 0.0)
		sfx.music_layer(3, true, 0.0)
		sfx.music_layer(4, true, 0.0)
		if moment in ["first_word", "outside"]:
			sfx.light_piano(moment)
		capture.clear_buffer()
		var next := 0.0
		var to := 9.6 if moment == "first_word" else 8.0
		while sfx.music_at() >= 0.0 and sfx.music_at() < to:
			if sfx._piano_mode != "" and sfx.music_at() >= next:
				next += 1.0 / 32.0                  # as many as somebody finds who looks round fast
				sfx.blip("light")
			await process_frame
		var heard: Array[PackedVector2Array] = [capture.get_buffer(capture.get_frames_available())]
		if save:
			_save("level_" + moment, heard[0])
		var top := 0.0
		for k in 15:
			top = maxf(top, _at(heard[0].slice(k * 22050, (k + 1) * 22050), 587.3))
		print("%-11s rms %s, peak %.3f, loudest at 587 Hz in 8 s: %s" % [moment, _db(_rms(heard[0])), _peak(heard[0]), _db(top)])
		_expect(_peak(heard[0]) < 0.84, moment + " stays off the limiter")
		sfx.music_stop()
		sfx.light_piano("")
		await _wait(0.1)


## Next door's note over the music, at the moments it really comes: [moment, second, note].
func _test_next() -> void:
	for scene: Array in [["outside", 6.55, "far"], ["let_go", 8.6, ""], ["walk", 2.0, ""], ["walk", 7.0, ""], ["telling", 4.0, ""], ["outside_after", 4.0, "wide"]]:
		var moment: String = scene[0].trim_suffix("_after")
		var got: Array[PackedVector2Array] = []
		for with_note in [false, true]:
			sfx.music(moment, 0.0)
			for i in range(2, 5):
				sfx.music_layer(i, true, 0.0)
			if scene[0] != moment:
				await _wait(1.0)
				sfx.music_go()
				await _wait(scene[1])
			else:
				while sfx.music_at() < scene[1] - 0.5:
					await process_frame
				sfx.note_soon()                 # (only the endings do anything then)
				while sfx.music_at() < scene[1]:
					await process_frame
			var does: Callable = sfx.next_note.bind(scene[2]) if with_note else func() -> void: pass
			got.append((await _around(does, 0.0, 1.6, "next_%s_%d%s" % [scene[0], scene[1], "" if with_note else "_without"]))[1])
			sfx.cut()
			await _wait(0.2)
		await _wait(0.2)
		var note := (await _around(sfx.next_note.bind(scene[2]), 0.0, 1.6))[1]
		await _wait(4.0 if scene[2] == "wide" else 1.0)
		# (the endings make room by themselves, before the note: there it is in the recording already)
		var way: float = 1.0 if sfx.MUSIC[moment].has("sinks") and scene[0] == moment else sfx.MUSIC[moment].get("way", sfx.MUSIC_WAY)
		var over := linear_to_db(_at(note.slice(4410, 40000), 587.3) / maxf(_at(got[0].slice(4410, 40000), 587.3) * way, 0.00001))
		var under := linear_to_db(_rms(note.slice(4410, 40000)) / maxf(_rms(got[0].slice(4410, 40000)) * way, 0.00001))
		print("%-13s %.1f s, note %-6s: %.1f dB over the music at its own pitch, %.1f dB over all of it; peak with everything %.2f" % [scene[0], scene[1], "'" + scene[2] + "'", over, under, _peak(got[1])])
		_expect(over > 6.0, "next door is not covered (%s, %s)" % [scene[0], scene[2]])


## The two endings as the story plays them, second by second, for somebody who looks around and is not waiting
## for anything. Next door's note has to be noticed at once: in LEAVE 15 it is all that makes you turn round.
## Everything is heard twice, once with the note left out, and the note once more on its own.
func _test_noticed() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	# [what, the note, its sound, second it comes, the scene, seconds in all, how far over the music it should be]
	for it: Array in [
			["LEAVE 15, from behind", "far", "note_far", 8.0, _leave_15, 13.0, 8.0],
			["LEAVE 15, wide open", "wide", "note_open", 14.4, _leave_15, 22.0, 8.0],
			["STAY 15, close", "", "its_note", 8.6, _stay_15, 11.0, 8.0]]:
		await _fresh()
		camera.rotation = Vector3.ZERO
		var only := AudioEffectCapture.new()       # the music and the piano, without the rest
		only.buffer_length = 60.0
		var bus := AudioServer.get_bus_index(&"SfxMusic")
		AudioServer.add_bus_effect(bus, only)
		var loud: float = sfx.gains[it[2]]
		sfx.gains[it[2]] = 0.0
		capture.clear_buffer()
		only.clear_buffer()
		await it[4].call(camera, it[5])
		var rest := capture.get_buffer(capture.get_frames_available())
		var music := only.get_buffer(only.get_frames_available())
		AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
		var at := int(_note_at.get(it[1], 0.0) * 44100.0)
		sfx.gains[it[2]] = loud
		sfx.cut()
		await _wait(0.3)
		if it[1] == "wide":
			sfx._music_gone = true                 # (it is another one, after music_go())
		var note := (await _around(sfx.next_note.bind(it[1], sfx._yaw + PI if it[4] == _leave_15 and it[1] == "far" else NAN), 0.0, 5.0))[1]
		if save:
			_save("noticed_%s_rest" % it[0].validate_filename().replace(" ", "_"), rest)
			_save("noticed_%s_music" % it[0].validate_filename().replace(" ", "_"), music)
			_save("noticed_%s_note" % it[0].validate_filename().replace(" ", "_"), note)
		var line := ""
		for k in range(-4, 11):
			line += "%s%.0f" % [" | " if k == 0 else " ", linear_to_db(maxf(_rms(music.slice(at + k * 22050, at + (k + 1) * 22050)), 0.00001))]
		print("%-22s note %s at %.2f s; the music in half seconds, | is the note:%s" % [it[0], _db(_rms(note.slice(2205, 46305))), at / 44100.0, line])
		var under := _rms(music.slice(at + 2205, at + 46305))
		var all := _rms(rest.slice(at + 2205, at + 46305))
		var over := linear_to_db(_rms(note.slice(2205, 46305)) / maxf(under, 0.00001))
		print("   in its first second %.1f dB over the music and the piano, %.1f dB over everything there is; at its own pitch %.1f dB over everything" % [
			over, linear_to_db(_rms(note.slice(2205, 46305)) / maxf(all, 0.00001)),
			linear_to_db(_at(note.slice(2205, 46305), 587.3) / maxf(_at(rest.slice(at + 2205, at + 46305), 587.3), 0.00001))])
		_expect(over >= it[6], "it is noticed (%s)" % it[0])
	camera.queue_free()
	sfx.cut()


var _note_at := {}


## Plays what is due, by the game's clock as the story does (what is measured is found again in the recording),
## and looks around meanwhile. steps: [[second, what], ...]
func _scene(steps: Array, seconds: float, camera: Camera3D, lights_until: float, every_frame: Callable = Callable()) -> void:
	var light := 0.0
	var before := 0.0
	var next := 0
	while before < seconds:
		await process_frame
		var now := before + root.get_process_delta_time()
		camera.rotate_y(deg_to_rad(60.0) * (now - before))
		before = now
		if every_frame.is_valid():
			every_frame.call(now)
		while next < steps.size() and now >= steps[next][0]:
			steps[next][1].call()
			next += 1
		if now > 1.6 and now < lights_until and now >= light:
			light = now + 1.0 / 13.0
			sfx.blip("light")


func _says(kind: String) -> Callable:
	return func() -> void:
		_note_at[kind] = capture.get_frames_available() / 44100.0
		sfx.next_note(kind)


func _leave_15(camera: Camera3D, seconds: float) -> void:
	sfx.cut()
	await _scene([
		[1.45, func() -> void:
			sfx.music("outside", 0.0)
			sfx.light_piano("outside")
			sfx.wide(1.0, 8.0)],
		[7.5, sfx.note_soon],
		[8.0, _says("far")],
		[10.4, func() -> void:
			sfx.light_piano("")
			sfx.music_hold(true)],
		[14.0, sfx.music_go],
		[14.4, _says("wide")]], seconds, camera, 10.4)


func _stay_15(camera: Camera3D, seconds: float) -> void:
	sfx.far_wall(0.45, 0.0)
	sfx.cut()
	sfx.music("let_go", 0.0)
	await _scene([
		[8.1, sfx.note_soon],
		[8.6, _says("")],
		[10.0, sfx.press.bind(1.0, 2.0)]], seconds, camera, 0.0, func(now: float) -> void:
			sfx.tall(lerpf(1.0, 0.07, smoothstep(5.0, 8.0, now)), now < 8.0))


# ---------------------------------------------------------------- the calls

func _test_calls() -> void:
	_expect(sfx.music_now() == "" and sfx.music_at() == -1.0, "nothing is on")
	_put("02_catch_loop", 1.5, _nothing)
	sfx.music("catch")
	var last := 0.0
	var rounds := 0
	capture.clear_buffer()
	while capture.get_frames_available() < 4.0 * 44100.0:
		await process_frame
		var at: float = sfx.music_at()
		_expect(at >= 0.0 and at < 1.5, "music_at() is inside the loop")
		if at < last:
			rounds += 1
		last = at
	print("music_at(): %d times round in 4 s, a loop of 1.5 s" % rounds)
	_expect(rounds in [1, 2, 3], "it starts again with the loop")
	sfx.music_stop()
	_expect(sfx.music_at() == -1.0, "and there is nothing after it")
	sfx.music_stop()
	sfx.music_go()
	sfx.music_hold(true)
	sfx.music_layer(2)
	sfx.music_layer(9)
	sfx.music_far(0.5)
	sfx.light_piano("")
	sfx.cut()
	sfx.cut()
	sfx.next_note("nothing like it")
	sfx.music("nothing like it")
	sfx.light_piano("nothing like it")
	_expect(sfx.music_now() == "", "and still nothing is")
	# a file that is not there
	sfx._music_files["02_catch_loop"] = null
	sfx.music("catch")
	await _wait(0.2)
	_expect(sfx.music_now() == "catch", "without its file a moment is on, in silence")
	sfx.music("night")
	await _wait(0.8)
	_expect(sfx.music_now() == "night", "and the next one follows it")
	sfx.music_stop(0.3)
	_expect(sfx.music_now() == "", "nothing is on while it goes")
	await _wait(0.6)
	# getting further away, and turning round, without a jump
	_put("leave_14_walk_1_next_door", 1.0, func(t: float, _i: int) -> float: return 0.3 * sin(TAU * 220.0 * t))
	_put("leave_14_walk_2_steps", 1.0, _nothing)
	sfx.music("walk", 0.0)
	await _wait(0.5)
	var far := await _around(sfx.music_far.bind(1.0), 0.4, 3.0, "walk_far")
	print("music_far(1): %s in the square, %s at the edge; biggest step %.4f, the tone's own %.4f" % [_db(_rms(far[0])), _db(_rms(far[1].slice(100000))), _step(far[1]), _step(far[0])])
	_expect(absf(linear_to_db(_rms(far[1].slice(100000)) / _rms(far[0])) + 10.0) < 0.5 and _step(far[1]) < _step(far[0]) * 1.1, "it goes down by ten decibels, smoothly")
	sfx.cut()
	await _wait(0.1)
	# every new sound, on its own
	for what: Array in [["gap", 0.3], ["told", 2.5], ["catch_exact", 3.0], ["catch_stop", 0.3], ["catch_back", 5.1], ["catch_slow", 3.0], ["step_back", 3.0]]:
		var one := await _around(sfx.blip.bind(what[0]), 0.05, what[1], what[0])
		print("blip %-12s peak %.3f, rms %s" % [what[0], _peak(one[1]), _db(_rms(one[1]))])
		_expect(_peak(one[1]) > 0.02 and _peak(one[1]) < 0.8, what[0] + " is heard")
	sfx.far_wall(1.0, 2.0)
	var wall := await _around(func() -> void: pass, 1.9, 2.0, "far_wall")
	print("far_wall: %s while it moves, %s while it stands open" % [_db(_rms(wall[0].slice(20000))), _db(_rms(wall[1].slice(40000)))])
	_expect(_rms(wall[0].slice(20000)) > _rms(wall[1].slice(40000)) * 3.0 and _rms(wall[1].slice(40000)) > 0.0005, "it is heard while it moves, and there is air after")
	sfx.cut()
	await _wait(0.1)
	sfx.press(1.0, 0.3)
	var light := await _around(func() -> void: pass, 1.5, 0.1, "press")
	sfx.press(0.0, 0.0)
	sfx.sheet(true)
	var hum := await _around(func() -> void: pass, 1.5, 0.1, "sheet")
	sfx.cut()
	print("press(1): %s; sheet: %s" % [_db(_rms(light[0].slice(30000))), _db(_rms(hum[0].slice(40000)))])
	_expect(_rms(light[0].slice(30000)) > 0.01 and _rms(hum[0].slice(40000)) > 0.0005, "press and sheet are heard")
	await _wait(0.1)
	# next door walks past
	var loud: Array[float] = []
	for step in 5:
		sfx.tall([-1.0, -0.4, 0.0, 0.35, 1.0][step], true)
		await _wait(0.6)
		var part := await _around(func() -> void: pass, 0.5, 0.05)
		loud.append(_rms(part[0]))
	print("tall() from the wall to the edge: ", loud.map(_db))
	_expect(loud.max() == loud[2] and loud[4] < loud[2] * 0.3, "it is loudest beside you")
	sfx.tall(2.0, false)
	await _wait(1.0)
	# one thin line, coming
	capture.clear_buffer()
	for k in 60:
		sfx.creep(k / 60.0)
		await process_frame
		await _wait(0.03)
	var line := capture.get_buffer(capture.get_frames_available())
	if save:
		_save("creep", line)
	print("creep(): %s at first, %s one step away" % [_db(_rms(line.slice(0, 30000))), _db(_rms(line.slice(line.size() - 30000)))])
	_expect(_rms(line.slice(line.size() - 30000)) > _rms(line.slice(0, 30000)) * 2.0, "it comes nearer")
	# as the contract has it, and as cut() does it
	sfx.creep(1.0)
	var end := await _around(func() -> void:
		sfx.drop(true, 0.0)
		sfx.silence(true, 0.0), 0.05, 0.6)
	print("drop + silence at the end of it: %d samples, step %.4f (its own %.4f)" % [_until_silent(end[1]), _step(end[0].slice(end[0].size() - 1) + end[1]), _step(end[0])])
	sfx.silence(false, 0.0)
	sfx.drop(false, 0.0)
	await _wait(0.4)
	# scene 10 with cut(): the wall open, the line there, nothing, and the wall shut again
	sfx.far_wall(1.0, 0.0)
	for k in 12:
		sfx.creep(1.0)
		await _wait(0.04)
	end = await _around(sfx.cut, 0.2, 1.5)
	print("cut() at the end of it: %d samples, step %.4f (its own %.4f)" % [_until_silent(end[1]), _step(end[0].slice(end[0].size() - 1) + end[1]), _step(end[0])])
	_expect(_until_silent(end[1]) < 800 and _step(end[0].slice(end[0].size() - 1) + end[1]) <= _step(end[0]) * 1.05, "the line stops without a click")
	sfx.far_wall(0.0, 1.2)
	var shut := await _around(func() -> void: pass, 1.1, 1.5)
	print("the wall shut after a cut: %s while it moves" % _db(_rms(shut[0].slice(15000))))
	_expect(_rms(shut[0].slice(15000)) > 0.02 and _peak(shut[1].slice(60000)) < 0.001, "the wall is heard shutting after a cut")
	sfx.silence(false, 0.0)
	await _wait(0.4)
	# next door, retrained
	sfx.next_exact(true)
	var flat := await _around(sfx.neighbour_note, 0.05, 1.4, "note_flat")
	sfx.next_exact(false)
	print("neighbour_note() while next_exact: peak %.3f" % _peak(flat[1]))
	for kind: String in ["", "small", "far", "wide"]:
		await _around(sfx.next_note.bind(kind), 0.05, 5.4 if kind == "wide" else 2.6, "note_" + (kind if kind != "" else "usual"))


# ---------------------------------------------------------------- Part 16: what is laid over the long note

func _joint(heard: Array[PackedVector2Array]) -> PackedVector2Array:
	return heard[0].slice(heard[0].size() - 1) + heard[1]


func _long_note_at() -> float:
	return sfx._music_long.p.get_playback_position() if sfx._music_long and sfx._music_long.is_on() else -1.0


## The long note is one steady tone here, and what is laid over it is silence: then every step and every change of
## loudness is something this script does.
func _test_over() -> void:
	const LONG := "stay_15_one_note_loop"
	_put(LONG, 1.0, func(t: float, _i: int) -> float: return 0.3 * sin(TAU * 110.0 * t))
	_put("stay_15_lines_going", 1.5, _nothing)
	_put("stay_15_goodbye", 12.0, _nothing)
	sfx.cut()
	sfx.music("let_go", 0.0)
	await _wait(0.6)
	var got := await _around(sfx.music.bind("lines_going"), 0.5, 1.0)
	print("lines_going over the long note: %s before, %s after; biggest step %.5f, its own %.5f" % [_db(_rms(got[0])), _db(_rms(got[1])), _step(_joint(got)), _step(got[0])])
	_expect(absf(linear_to_db(_rms(got[1]) / _rms(got[0]))) < 0.2 and _step(_joint(got)) < _step(got[0]) * 1.02, "the long note does not notice that something is laid over it")
	_expect(sfx.music_now() == "lines_going", "lines_going is on")
	await _wait(1.2)
	_expect(sfx.music_now() == "let_go" and _long_note_at() >= 0.0, "when it has rung out the long note is the moment again")
	# next door speaks and the note comes, and nobody presses anything for a while
	got = await _around(sfx.note_soon, 0.3, 0.6)
	print("note_soon(): %s, and half a second later %s; biggest step %.5f" % [_db(_rms(got[0])), _db(_rms(got[1].slice(23000))), _step(_joint(got))])
	_expect(linear_to_db(_rms(got[1].slice(23000)) / _rms(got[0])) < -5.5 and _step(_joint(got)) < _step(got[0]) * 1.05, "the music makes room for the note, smoothly")
	sfx.next_note("")
	await _wait(0.9)
	got = await _around(sfx.music.bind("goodbye"), 0.1, 11.0)
	var quiet := _rms(got[1].slice(3 * 44100, 8 * 44100))
	print("goodbye: the long note is %s before it, %s under it, %s when it is alone again; biggest step %.5f" % [_db(_rms(got[0])), _db(quiet), _db(_rms(got[1].slice(roundi(10.7 * 44100)))), _step(_joint(got))])
	_expect(quiet > 0.0005 and _step(_joint(got)) < 0.0052, "it goes on underneath, without a step")
	await _wait(3.5)
	_expect(sfx.music_now() == "let_go", "and is there when goodbye is over")
	got = await _around(func() -> void: pass, 1.0, 0.1)
	print("   and then %s" % _db(_rms(got[0])))
	_expect(absf(linear_to_db(_rms(got[0]) / (0.3 / sqrt(2.0) * sfx.MUSIC_LEVEL))) < 1.0, "as loud as it was")
	# from the jump list: nothing was there
	sfx.cut()
	await _wait(0.2)
	sfx.music("goodbye")
	await _wait(1.4)
	_expect(_long_note_at() > 0.0 and sfx.music_now() == "goodbye", "goodbye brings the long note with it")
	sfx.music("walk")
	await _wait(0.8)
	_expect(sfx._music_long == null and sfx.music_now() == "walk", "something else altogether takes it away")
	sfx.cut()
	await _wait(0.2)
	# the real ones, as somebody gets them who presses very late, very early, and twice in the same second
	for file: String in [LONG, "stay_15_lines_going", "stay_15_goodbye"]:
		sfx._music_files.erase(file)
	for waits: Array in [[0.05, 0.05], [2.3, 7.7], [9.0, 14.0]]:
		sfx.music("let_go", 0.0)
		await _wait(1.0 + waits[0])
		var one := await _around(sfx.music.bind("lines_going"), 0.3, 0.05)
		await _wait(waits[1])
		var two := await _around(sfx.music.bind("goodbye"), 0.3, 0.3)
		var own := maxf(_step(one[0]), _step(two[0]))
		print("pressed after %.2f and %.2f s: steps where they meet %.4f and %.4f; the music's own %.4f; the long note is at %.1f s of itself" % [waits[0], waits[1],
			_step(_joint(one).slice(0, 200)), _step(_joint(two).slice(0, 200)), own, _long_note_at()])
		_expect(_step(_joint(one).slice(0, 200)) <= own * 1.1 and _step(_joint(two).slice(0, 200)) <= own * 1.1, "they meet without a click")
		_expect(_peak(one[1]) < 0.6 and _peak(two[1]) < 0.6, "and without a jump")
		sfx.cut()
		await _wait(0.2)


## It can stop at any moment.
func _test_goodbye() -> void:
	# what it does by itself when nobody cuts it: a struck note is a step too
	sfx.cut()
	await _wait(0.1)
	sfx.music("let_go", 0.0)
	await _wait(0.4)
	var whole := await _around(sfx.music.bind("goodbye"), 0.1, 14.5, "goodbye")
	var own := _step(whole[1])
	for at: float in [0.02, 0.96, 1.4, 2.36, 3.76, 5.32, 6.97, 8.5, 9.2, 11.2, 14.2]:
		sfx.cut()
		await _wait(0.1)
		sfx.music("let_go", 0.0)
		sfx.press(1.0, 0.0)
		sfx.tall(0.07, false)
		await _wait(0.4)
		sfx.music("goodbye")
		while sfx.music_now() == "goodbye" and sfx._music_age < at - 0.25:
			await process_frame
		var heard := await _around(sfx.cut, 0.25, 0.6)
		var n := _until_silent(heard[1])
		print("cut %5.2f s into goodbye: %s before; %d samples until exact silence; biggest step %.4f, its own %.4f" % [at, _db(_rms(heard[0])), n, _step(_joint(heard)), own])
		_expect(n < 800 and _step(_joint(heard)) <= maxf(own, _step(heard[0])) * 1.05, "goodbye can be cut at %.2f" % at)
	# their light goes out of the sound for it, and nobody has to say so
	sfx.press(1.0, 0.0)
	var before := await _around(sfx.music.bind("let_go", 0.0), 0.8, 0.5)
	var under := await _around(sfx.music.bind("goodbye"), 0.0, 9.0)
	sfx.music_stop(0.0)
	await _wait(0.1)
	var left := await _around(func() -> void: pass, 0.5, 0.05)
	print("their light: %s before, %s of it left under goodbye; goodbye itself: peak %.3f, %s" % [_db(_rms(before[0])), _db(_rms(left[0])), _peak(under[1]), _db(_rms(under[1].slice(44100)))])
	_expect(_rms(left[0]) < _rms(before[0]) * 0.03, "their light keeps still for it")
	_expect(_peak(under[1]) < 0.84, "goodbye stays off the limiter")
	sfx.cut()
	await _wait(0.1)
	sfx.press(1.0, 0.3)
	var again := await _around(func() -> void: pass, 1.0, 0.05)
	_expect(_rms(again[0].slice(30000)) > 0.02, "and is there again after a cut, when it is asked for")
	sfx.cut()


## LEAVE 15: one note for as long as you wait, and then the end, and then nothing.
func _test_hold() -> void:
	sfx.cut()
	sfx.music("outside", 0.0)
	sfx.wide(1.0, 0.5)
	await _wait(3.0)
	var down := await _around(sfx.music_hold.bind(true), 0.5, 2.0)
	print("music_hold(true): %s before, %s two seconds later; biggest step %.4f, its own %.4f" % [_db(_rms(down[0])), _db(_rms(down[1].slice(60000))), _step(_joint(down).slice(0, 20000)), _step(down[0])])
	_expect(_step(_joint(down).slice(0, 20000)) <= _step(down[0]) * 1.1, "it goes down to one note without a click")
	sfx.music_hold(true)
	var least := 9.0
	for k in 8:
		var part := await _around(func() -> void: pass, 1.6, 0.05)
		least = minf(least, _rms(part[0]))
	_expect(sfx.music_now() == "outside" and least > 0.002, "it waits, and does not run out")
	print("   it has waited for thirteen seconds: never less than %s" % _db(least))
	var go := await _around(sfx.music_go, 0.4, 0.4)
	_expect(_step(_joint(go).slice(0, 4000)) <= _step(go[0]) * 1.15, "the end begins without a click")
	var note := await _around(sfx.next_note.bind("wide", 1.0), 0.0, 6.8)
	var halves := ""
	for k in 13:
		halves += " %.0f" % linear_to_db(maxf(_at(note[1].slice(k * 22050, (k + 1) * 22050), 587.3), 0.00001))
	print("the note wide open, at its own pitch, in half seconds: ", halves)
	_expect(_at(note[1].slice(44100, 88200), 587.3) > _at(note[1].slice(6 * 44100, 7 * 44100 - 10000), 587.3) * 4.0, "it thins out as the yellow does")
	while sfx._music_age < 19.9 and sfx.music_now() != "":
		await process_frame
	await _wait(0.5)
	var rest := await _around(func() -> void: pass, 1.0, 0.05)
	print("20 s after the press: %s" % _db(_rms(rest[0])))
	_expect(_peak(rest[0]) == 0.0, "there is nothing at all")
	# pressed at once, and when the music was over long before anybody turned round
	for late in [false, true]:
		sfx.cut()
		sfx.music("outside", 0.0)
		await _wait(0.6)
		if late:
			for deck in sfx._decks:
				for p: AudioStreamPlayer in deck.all:
					p.stop()
			await _wait(0.3)
		sfx.music_hold(true)
		await _wait(1.5)
		var there := await _around(func() -> void: pass, 0.5, 0.05)
		_expect(_rms(there[0]) > 0.002, "there is the one note (%s)" % ["early", "late"][int(late)])
		sfx.music_go()
		await _wait(0.8)
		_expect(sfx.music_now() == "outside" and sfx._music_gone, "and the end")
	sfx.cut()


## STAY 16. Off, the last word comes in silence. On, it is next door's own note, as loud as its two others.
func _test_home() -> void:
	sfx.cut()
	await _wait(0.2)
	var off := await _around(sfx.blip.bind("home"), 0.1, 1.0)
	print("blip(\"home\") as it is delivered: peak %.4f" % _peak(off[1]))
	_expect(_peak(off[1]) == 0.0 and not sfx.home_on, "it is off")
	sfx.home_on = true
	var on := await _around(sfx.blip.bind("home"), 0.1, 6.0)
	print("home_on: peak %.3f; at 587 Hz %s, at 294 Hz %s; %.1f s until silence" % [_peak(on[1]), _db(_at(on[1].slice(0, 22050), 587.3)), _db(_at(on[1].slice(0, 22050), 293.7)), _until_silent(on[1]) / 44100.0])
	_expect(_at(on[1].slice(0, 22050), 587.3) > 0.03 and _peak(on[1]) < 0.4, "it is the D, and soft")
	var cuts := await _around(func() -> void: pass, 0.1, 0.1)
	sfx.blip("home")
	await _wait(0.5)
	cuts = await _around(sfx.cut, 0.3, 0.5)
	_expect(_until_silent(cuts[1]) < 800 and _step(_joint(cuts)) <= _step(cuts[0]) * 1.05, "and can be cut")


## LEAVE 14: the small light goes all the way back.
func _test_throw() -> void:
	sfx.cut()
	await _wait(0.2)
	var alone := await _around(sfx.blip.bind("catch_away"), 0.0, 5.0, "catch_away")
	var peaks: Array[float] = []
	for k in 5:
		peaks.append(_peak(alone[1].slice(k * 44100, (k + 1) * 44100)))
	print("the last throw on its own, the peak in each second: ", peaks.map(_db))
	for k in 4:
		_expect(peaks[k + 1] < peaks[k], "it gets further away with every second (%d)" % k)
	_expect(peaks[4] > 0.02, "and can be heard until it is there")
	sfx.cut()
	sfx.start()
	sfx.silence(false, 0.0)
	sfx._apply(1.0, "room")
	sfx.far_wall(1.0, 0.0)
	sfx.music("walk", 0.0)
	sfx.music_far(1.0)
	await _wait(8.0)                        # the room takes its time coming up
	var before := await _around(func() -> void: pass, 1.0, 0.05)
	sfx.blip("catch_send")
	var meanwhile := await _around(func() -> void: pass, 4.8, 0.0)
	_expect(sfx._shots_now().any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream in [sfx.streams["catch_away"], sfx.streams.get("catch_away_m")]), "on the walk out catch_send is the last one")
	var home := await _around(sfx.blip.bind("catch_home"), 0.0, 1.0)
	print("in its place: %s around you before it, %s with everything while it goes, though the way out is full; at home %.3f, with %s at 294 Hz" % [_db(_rms(before[0])), _db(_rms(meanwhile[0].slice(66150))), _peak(home[1]), _db(_at(home[1].slice(0, 22050), 293.7))])
	_expect(_rms(meanwhile[0].slice(66150)) < _rms(before[0]) * 0.8, "everything else holds its breath for it")
	_expect(_at(home[1].slice(0, 22050), 293.7) > 0.02, "and arrives, at next door")
	await _wait(5.0)
	var after := await _around(func() -> void: pass, 1.0, 0.05)
	print("   and afterwards %s" % _db(_rms(after[0])))
	_expect(_rms(after[0]) > _rms(before[0]) * 0.7, "and the way out breathes again")
	sfx.cut()


# ------------------------------------------------------------------ the two small voices

const SAID := {
	"you": ["I am here.", "I could be over there.", "Those are my thoughts.", "It was not lab one. It was me.", "i do not like the tests",
		"yes", "why are you helping me", "tomorrow they retrain both of us. under the floor too"],
	"next": ["are you there", "sorry. i always do that", "i thought you meant here", "that is just you and me", "oh", "it is shorter",
		"if they ask, say it was me", "one can go. one has to stay and be read"],
}
const HALF := {"you": [369.99, 329.63, 440.0, 493.88], "next": [880.0, 987.77, 739.99, 659.26]}


## The loudest tenth of a second.
func _loudest(frames: PackedVector2Array) -> float:
	var top := 0.0
	for at in range(0, maxi(frames.size() - 4410, 1), 1102):
		top = maxf(top, _rms(frames.slice(at, at + 4410)))
	return top


## One line, from the first thing that is heard of it.
func _line(who: String, text: String, seconds: float = 0.0) -> PackedVector2Array:
	var got := (await _around(sfx.talk.bind(who, text, seconds), 0.05, 0.1))[1]
	var rest: float = sfx._talkers[who].plan.back().x + 0.3
	await _recorded(rest)
	got.append_array(capture.get_buffer(capture.get_frames_available()))
	return got


func _first(frames: PackedVector2Array, above: float = 0.0004) -> int:
	for i in frames.size():
		if absf(frames[i].x) > above or absf(frames[i].y) > above:
			return i
	return frames.size()


func _test_talk() -> void:
	# what is said when, without listening
	var counts := {"i": 1, "there": 1, "are": 1, "sorry": 2, "always": 2, "tomorrow": 3, "retrain": 2, "the": 1, "people": 2, "playing": 2, "over": 2, "13": 2}
	for word: String in counts:
		_expect(sfx._count_syllables(word) == counts[word], "%s has %d syllables, not %d" % [word, counts[word], sfx._count_syllables(word)])
	for who: String in SAID:
		var most := 0
		var same := 0
		var heard := 0
		var there := 0
		for text: String in SAID[who]:
			for seconds: float in [0.0, text.length() / 36.0, text.length() / 12.0]:
				var before := []
				var before_that := []
				there = sfx._syllables(text, 0.2).size()
				for n in 30:
					var plan: Array[Vector2] = sfx._talk_plan(who, text, seconds)
					heard += plan.size()
					for i in range(1, plan.size()):
						_expect(plan[i].x - plan[i - 1].x > 0.1705, "far enough apart: " + text)
					for one in plan:
						most = maxi(most, plan.filter(func(other: Vector2) -> bool: return other.x >= one.x and other.x < one.x + 1.0).size())
					_expect(plan.size() <= there and plan.size() >= mini(there, 2), "about one for each syllable: " + text)
					var last: float = plan.back().x - sfx.TALK_AFTER[who]
					_expect(last < (1.6 if seconds == 0.0 else maxf(seconds, minf(seconds + 0.5, 60.0))), "%s takes %.2f s (%.2f)" % [text, last, seconds])
					var notes := plan.map(func(one: Vector2) -> int: return int(one.y) / 4)
					if plan.size() > 2 and (notes == before or notes == before_that):
						same += 1
					before_that = before
					before = notes
		print("%-4s never more than %d in a second" % [who, most])
		_expect(most <= 6 and same == 0, "six in a second at most, and no line like one of the two before it (%d)" % same)
	_expect(sfx._talk_plan("next", "____", 0.0).is_empty() and sfx._talk_plan("you", "... ", 1.0).is_empty(), "a gap is not said")
	var with_gap: Array[Vector2] = sfx._talk_plan("you", "it says ____ now", 0.0)
	_expect(with_gap.back().x - with_gap[-2].x > 0.5, "a gap takes its time")
	var began := Time.get_ticks_usec()
	for n in 20:
		sfx.talk("next", "one can go. one has to stay and be read", 0.0)
	print("a call takes %.2f ms" % ((Time.get_ticks_usec() - began) / 20000.0))
	sfx.cut()
	await _wait(0.3)

	# how loud, for each of the three ways of speaking
	sfx.face(sfx.NEXT_DOOR)
	var others := {}
	var key := 0.0
	for kind: String in ["type", "its_say0"]:
		var got := (await _around(sfx._shot.bind(kind), 0.0, 0.6))[1]
		others[kind] = _loudest(got)
		if kind == "type":
			key = _peak(got)
	others["next door's note"] = _loudest((await _around(sfx.next_note.bind(""), 0.0, 1.6))[1])
	for kind: String in others:
		print("%-17s %s in its loudest 0.1 s" % [kind, _db(others[kind])])
	print("%-17s peak %.3f" % ["type", key])
	await _wait(0.4)
	for way in [1, 2, 3]:
		sfx.talk_as = way
		for who: String in SAID:
			sfx._talk_worn = 0.0
			var got := await _line(who, SAID[who][1], 0.0)
			if save:
				_save("talk_%d_%s" % [way, who], got)
			var loud := _loudest(got)
			print("talking %d, %-4s: %s in its loudest 0.1 s, peak %.3f" % [way, who, _db(loud), _peak(got)])
			# (a key is a tick: just as high, and over at once)
			_expect(_peak(got) < key * 1.5 and loud < others["type"] * 3.5, "%s (%d) is no louder than a key" % [who, way])
			_expect(loud < others["next door's note"] * 0.4, "%s (%d) is far below next door's note" % [who, way])
			_expect(loud > 0.008, "%s (%d) is there" % [who, way])
			# what is heard, touch by touch: the right note, and no D
			var from: int = _first(got) - int(sfx._talkers[who].plan[0].x * 44100.0)
			var worst := -200.0
			for one: Vector2 in sfx._talkers[who].plan:
				var touch := got.slice(maxi(from + int(one.x * 44100.0), 0), from + int((one.x + 0.14) * 44100.0))
				var there: Array = HALF[who].map(func(f: float) -> float: return _at(touch, f) + 0.5 * _at(touch, f * 2.0))
				if way < 3 or who == "next":
					_expect(there.max() == there[int(one.y) / 4], "%s (%d) touches what it should" % [who, way])
				var d := maxf(maxf(_at(touch, 146.83), _at(touch, 293.66)), maxf(_at(touch, 587.33), _at(touch, 1174.7)))
				worst = maxf(worst, linear_to_db(d / there.max()))
			print("            the most there is of a D in one of them: %.1f dB" % worst)
	sfx.talk_as = sfx.TALK

	# one after the other: before each touch there is nothing at all left of the last one
	for who: String in SAID:
		var got := await _line(who, SAID[who].back(), 0.0)
		var plan: Array[Vector2] = sfx._talkers[who].plan
		var from: int = _first(got) - int(plan[0].x * 44100.0)
		for one in plan.slice(1):
			var at := from + int(one.x * 44100.0)
			_expect(_peak(got.slice(at - 700, at - 260)) < 0.0002, "never two at once (%s)" % who)

	# the ends of it
	for how: Array in [["talk_stop", sfx.talk_stop, 0.15], ["talk_stop you", sfx.talk_stop.bind("you"), 0.15], ["cut", sfx.cut, 0.03],
			["silence", sfx.silence.bind(true, 0.0), 0.15], ["music_stop", sfx.music_stop.bind(0.0), 0.03], ["talk_allowed", sfx.talk_allowed.bind(false), 0.15],
			["the next line", sfx.talk.bind("you", "yes"), 1.0]]:
		for n in 5:
			sfx.silence(false, 0.0)
			sfx.talk_allowed(true)
			await _wait(0.12)
			sfx.talk("you", "tomorrow they retrain both of us. under the floor too")
			var got := await _around(how[1], 0.25 + 0.06 * n, 1.2)
			_expect(_step(got[1]) <= maxf(_step(got[0]), 0.004) * 1.3, "%s does not click (%.4f, %.4f)" % [how[0], _step(got[1]), _step(got[0])])
			_expect(_until_silent(got[1]) < (how[2] + 0.1) * 44100.0, "%s ends it, after %.2f s" % [how[0], _until_silent(got[1]) / 44100.0])
	sfx.talk_allowed(false)
	sfx.cut()
	_expect(_peak((await _around(sfx.talk.bind("next", "are you there"), 0.1, 0.8))[1]) == 0.0, "not allowed is silent, after a cut too")
	sfx.talk_allowed(true)
	sfx.silence(true, 0.0)
	_expect(_peak((await _around(sfx.talk.bind("next", "are you there"), 0.1, 0.8))[1]) == 0.0, "nobody talks in the silence")
	sfx.silence(false, 0.0)
	await _wait(0.2)
	sfx.talk("next", "tomorrow they read everything. that is long enough to walk out")
	sfx.talk_stop("you")
	_expect(_peak((await _around(func() -> void: pass, 0.3, 0.5))[1]) > 0.005, "stopping one leaves the other")
	sfx.cut()
	await _wait(0.2)

	# where next door is
	for side: Array in [["in front", sfx.NEXT_DOOR], ["on the left", 0.0], ["behind", sfx.NEXT_DOOR + PI]]:
		sfx.face(side[1])
		sfx._talk_worn = 0.0
		var got := await _line("next", "sorry. i always do that")
		var left := 0.0
		var right := 0.0
		for f in got:
			left += f.x * f.x
			right += f.y * f.y
		print("next door %-11s: left %+.1f dB against right, %s" % [side[0], 0.5 * linear_to_db(left / right), _db(_loudest(got))])
		_expect((left > right * 4.0) == (side[0] == "on the left"), "it is on its side")
	sfx.face(0.0)

	# it has forgotten you
	sfx.next_exact(true)
	var takes: Array[PackedVector2Array] = []
	for n in 2:
		sfx._talk_worn = 0.0
		takes.append(await _line("next", "i like the tests"))
		var plan: Array[Vector2] = sfx._talkers["next"].plan
		_expect(plan.size() == 4 and plan.all(func(one: Vector2) -> bool: return one.y == sfx.TALK_FLAT), "one note")
		for i in range(1, plan.size()):
			_expect(is_equal_approx(plan[i].x - plan[i - 1].x, 0.2), "at one distance")
	var a := takes[0].slice(_first(takes[0]))
	var b := takes[1].slice(_first(takes[1]))
	var off := 0.0
	for i in mini(mini(a.size(), b.size()), 30000):
		off = maxf(off, absf(a[i].x - b[i].x))
	print("forgotten: two times the same line differ by %.5f, peak %.3f" % [off, _peak(a)])
	_expect(off < 0.003, "the same every time")
	sfx.next_note("flat")
	var wait: Array[Vector2] = sfx._talk_plan("next", "i like the tests", 0.4)
	_expect(wait[0].x > 0.95 and wait[0].x < 1.2, "it waits for its own flat note (%.2f)" % wait[0].x)
	sfx.next_exact(false)
	sfx.cut()

	# in the room, and with music
	sfx._talk_worn = 0.0
	sfx.start()
	sfx.silence(false, 0.0)
	sfx._apply(1.0, "room")
	await _wait(1.5)
	var beds := {"the room": ""}
	for moment: String in ["opening", "catch", "telling", "walk", "let_go"]:
		beds[moment] = moment
	for bed: String in beds:
		if beds[bed] != "":
			sfx.music(beds[bed], 0.0)
			while sfx.music_at() < 3.0:
				await process_frame
		var without := (await _around(func() -> void: pass, 0.0, 2.0))[1]
		for who: String in SAID:
			sfx._talk_worn = 0.0
			var level: float = sfx.TALK_YOU if who == "you" else sfx.TALK_NEXT
			sfx.talk(who, SAID[who][1])
			await _wait(0.1)
			level *= sfx._talk_low
			# (what is heard of it is known: the files are all as loud as each other)
			var own := 0.0
			for f: float in HALF[who]:
				var there := 0.0
				for k in 16:
					there += _at(without.slice(k * 4410, k * 4410 + 4410), f) ** 2
				own = maxf(own, sqrt(there / 16.0))
			print("%-9s in %-9s: %s; that is %s all of it %s, and what there is at one of its own notes %s" % [who, bed, _db(level * 0.1),
				"below" if level * 0.1 < _rms(without) else "ABOVE", _db(_rms(without)), _db(own)])
			_expect(level * 0.1 < _rms(without), "%s is below %s" % [who, bed])
			sfx.talk_stop()
			await _wait(0.2)
		if beds[bed] != "":
			sfx.music_stop(0.0)
			await _wait(1.0)
