extends SceneTree
## Checks the scientists' recordings with a throwaway tone, then deletes it.
##   <godot console exe> --headless --path . --script res://tests/voice_test.gd

const TONE := "res://voice/10.1.wav"
const SECONDS := 4.0

var bad := 0


func _initialize() -> void:
	_run()


func check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		bad += 1


func _run() -> void:
	if FileAccess.file_exists(TONE):
		print("There is already a real %s here. Not touching it." % TONE)
		quit(1)
		return
	var world: Node3D = load("res://scripts/world.gd").new()
	var player: Node3D = load("res://scripts/player.gd").new()
	var hud: CanvasLayer = load("res://scripts/hud.gd").new()
	var sfx: Node = load("res://scripts/sfx.gd").new()
	var story: Node = load("res://scripts/story_0413.gd").new()
	story.world = world
	story.player = player
	story.hud = hud
	story.sfx = sfx
	story.auto = true
	for n: Node in [world, player, hud, sfx, story]:
		root.add_child(n)
	player.world = world
	world.camera = player.camera
	await process_frame

	var pcm := PackedByteArray()
	pcm.resize(int(SECONDS * 22050) * 2)
	for i in pcm.size() / 2:
		pcm.encode_s16(i * 2, int(9000.0 * sin(TAU * 330.0 * i / 22050.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = pcm
	wav.save_to_wav(TONE)
	print("not imported, so the engine's own loader sees it: ", ResourceLoader.exists(TONE))

	var clip: AudioStream = story._voice_clip("10.1")
	check("the file is found and is %.1f s long" % SECONDS, clip != null and absf(clip.get_length() - SECONDS) < 0.05)
	check("the clip is kept, not loaded again", story._voice_clip("10.1") == clip)

	var t: float = story.clock
	story.heard("10.1")
	await create_timer(0.3).timeout
	check("it is playing, on SfxMain", story._voice.playing and story._voice.bus == &"SfxMain")
	while hud._overheard_free_at > hud._t:
		await process_frame
	check("the words are held %.2f s (want %.2f)" % [story.clock - t, SECONDS + 0.3], absf(story.clock - t - SECONDS - 0.3) < 0.15)

	t = story.clock
	await story.heard("10.2")
	var usual: float = 1.2 + 0.055 * story.T("10.2").length()
	check("no file: held %.2f s as before (%.2f), and nothing plays" % [story.clock - t, usual],
		absf(story.clock - t - usual) < 0.15 and not story._voice.playing)

	story.heard("10.1")
	await create_timer(0.3).timeout
	story._die()
	check("being shut down stops the voice at once", not story._voice.playing)
	story._stop_voice()
	story.heard("10.1")
	await create_timer(0.2).timeout
	check("nobody starts talking over the black", not story._voice.playing)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TONE))
	check("the tone is deleted", not FileAccess.file_exists(TONE))
	print("[voice] %s" % ("all good" if bad == 0 else "%d FAILED" % bad))
	quit(bad)
