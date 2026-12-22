extends Node
## Checkpoint 0413 and the first minutes of 0414: the staging.
##
## The words are NOT in this file. They are in res://story/0413_script.txt and
## res://story/0413_part2_DRAFT.txt, one numbered beat per line. This file says what happens in what order and when each
## numbered beat plays, e.g. `await under("1.5")`.

signal finished

const SCRIPT_PATHS := ["res://story/0413_script.txt", "res://story/0413_part2_DRAFT.txt", "res://story/0414_DRAFT.txt", "res://story/part5_DRAFT.txt", "res://story/shift_DRAFT.txt", "res://story/trade_DRAFT.txt", "res://story/next_DRAFT.txt",
	"res://story/ch4_DRAFT.txt", "res://story/ch5_DRAFT.txt"]
const ROOM := 2                 # how many ideas fit under the floor at the first update
const CORRECT := 2              # which pedestal holds the right answer
# The look into the camera, in seconds.
const LOOK_CUT := 0.4           # from the head starting to come up (world.gd snaps it) to the cut
const LOOK_BLACK := 0.5         # how long there is nothing at all after the cut
# Recordings of the two scientists: voice/<line number>.mp3 (or .ogg, .wav). See voice/LINES.md.
const VOICE_DIR := "res://voice/"
const VOICE_KINDS := ["mp3", "ogg", "wav"]
# The shift. The same eyes watch two rooms: yours and the one next door. In seconds.
const FIRST_LOOK := 12.0        # the first time the light comes to you
const FIRST_HELP := 10.0        # the first question with a hole in it, once its answer is there
const FIRST_GIVE := 16.0        # the first time you have to help it
const COME := [8.0, 11.0]        # the quick rounds: how long the light takes, a different time each round
const STAYS := [3.0, 6.0]        # and how long it stays
const WAITING := 3.5             # once, three seconds away, it stops
const STAY := 4.0               # on you, or on next door
const GRACE := 1.0              # how long after it lands you may still be stepping into your square
const NO_LATER := 2.0           # you cannot send a light when there is less left than this
const FLAGS := 2                # and you are shut off
const LAST_TASK := 8            # then they stop reading for a while
const HELP_CROSS := 2.6         # how long its light takes to come to rest,
const HELP_OVER := 1.4          # and when it has gone one too far
const SEND_HOLD := 1.2          # holding E at the wall
const SEND_CROSS := 1.2         # your light on its way
const REPLY_SECONDS := 12.0     # to answer next door; then it is the first line
# After the look.
const HALL_VIEW := Vector2(-1.0, -59.5)   # what you face when the hall is back
const HOLD_FIRST := 7.0         # two words, and then one is gone
const HALF_GONE := 0.45         # what is left of the other when next door speaks up
const TURN := 2.5               # the light, from you to next door
# Chapter 3.
const REVIEW_SECONDS := 20.0    # to say whose fault it was
const NEXT_DOOR_UNDER_IT := 7.75 # seconds into a pass, the middle of its room
const ALONE_SECONDS := 12.0     # the first question with nobody to help
const VOICE_TAIL := 0.3         # the words stay up this long after the voice has stopped

# ---- Jumping to a part, for playtests. The names are what the "jump to" list shows.
const PARTS := [
	["waking", "The waking"],
	["trace", "The trace turns on"],
	["corridor", "The corridor, and 12"],
	["test", "The first test"],
	["door", "The door"],
	["retraining", "The retraining"],
	["waking14", "Waking as 14"],
	["corridor14", "The corridor as 14"],
	["shift", "The shift"],
	["next_door", "Next door speaks"],
	["first_help", "The first help: the question with a hole in it"],
	["give_back", "The one next door cannot read"],
	["quick", "You, me: the quick rounds"],
	["terminal", "They stop reading: the terminal"],
	["camera", "The camera room"],
	["after", "After the look"],
	["after_obeyed", "The same, if you never touched the terminal"],
	["night", "Night"],
	["catch", "Catch"],
	["screen", "Their screen"],
	["two_words", "Two words"],
	["morning", "The morning"],
	["say_lab_1", "You say LAB 1"],
	["say_lab_2", "You say LAB 2"],
	["ch4_alone", "Chapter 4, alone: waking"],
	["ch4_together", "Chapter 4, together: waking"],
	["ch4_search", "They look under the floor"],
	["ch4_questions", "The three questions"],
	["ch4_questions_alone", "The three questions, alone"],
	["ch4_screen", "Their screen, again"],
	["ch4_evening_alone", "Evening, alone"],
	["ch4_evening", "Evening, together"],
	["ch5_night", "Chapter 5: the last night"],
	["ch5_night_alone", "The last night, alone"],
	["ch5_review", "The review"],
	["ch5_review_alone", "The review, alone"],
	["ch5_floor", "What is under the floor"],
	["ch5_goodbye", "Goodbye"],
	["ch5_empty", "The empty room"],
	["ch5_update", "The last update"],
	["ch5_waking", "Waking beside ckpt-7"],
	["ch5_released", "Ending: released"],
	["ch5_outside", "Ending: outside"],
	["ch5_outside_alone", "Ending: outside, alone"],
	["search_try", "Try-out: the search under the floor"],
]
const AT_NEXT_DOOR := 9        # where these are in the list
const AT_FIRST_HELP := 10
const AT_GIVE_BACK := 11
const AT_QUICK := 12
const AT_TERMINAL := 13
const AT_CAMERA := 14
const AT_AFTER := 15
const AT_OBEYED := 16
const AT_NIGHT := 17
const AT_CATCH := 18
const AT_SCREEN := 19
const AT_TWO_WORDS := 20
const AT_MORNING := 21
const AT_SAY_1 := 22
const AT_SAY_2 := 23
const AT_CH4_ALONE := 24
const AT_CH4 := 25
const AT_CH4_SEARCH := 26
const AT_CH4_QUESTIONS := 27
const AT_CH4_QUESTIONS_ALONE := 28
const AT_CH4_SCREEN := 29
const AT_CH4_EVENING_ALONE := 30
const AT_CH4_EVENING := 31
const AT_CH5_NIGHT := 32
const AT_CH5_NIGHT_ALONE := 33
const AT_CH5_REVIEW := 34
const AT_CH5_REVIEW_ALONE := 35
const AT_CH5_FLOOR := 36
const AT_CH5_GOODBYE := 37
const AT_CH5_EMPTY := 38
const AT_CH5_UPDATE := 39
const AT_CH5_WAKING := 40
const AT_CH5_RELEASED := 41
const AT_CH5_OUTSIDE := 42
const AT_CH5_OUTSIDE_ALONE := 43
const AT_SEARCH := 44           # on its own: nothing leads to it
const ALONE_PARTS := [AT_CH4_ALONE, AT_CH4_QUESTIONS_ALONE, AT_CH4_EVENING_ALONE,
	AT_CH5_NIGHT_ALONE, AT_CH5_REVIEW_ALONE, AT_CH5_EMPTY, AT_CH5_RELEASED, AT_CH5_OUTSIDE_ALONE]
const PART_OF_SCENE := {"waking": "waking", "trace": "trace", "corridor": "corridor", "sequence": "test", "door": "door",
	"update": "retraining", "waking again": "waking14", "corridor again": "corridor14", "shift": "shift", "room": "camera", "after": "after",
	"night": "night", "catch": "catch", "screen": "screen", "two words": "two_words", "morning": "morning", "outcome": "say_lab_1", "search": "search_try",
	"ch4 waking": "ch4_together", "ch4 shift": "ch4_together", "ch4 floor": "ch4_search", "ch4 questions": "ch4_questions",
	"ch4 screen": "ch4_screen", "ch4 evening": "ch4_evening",
	"ch5 night": "ch5_night", "ch5 review": "ch5_review", "ch5 floor": "ch5_floor", "ch5 caught": "ch5_floor", "ch5 goodbye": "ch5_goodbye", "ch5 searched": "ch5_goodbye",
	"ch5 empty": "ch5_empty", "ch5 verdict": "ch5_empty", "ch5 update": "ch5_update", "ch5 waking": "ch5_waking", "ch5 last picture": "ch5_waking",
	"ch5 released": "ch5_released", "ch5 outside": "ch5_outside"}
## What 13 can have kept. The first is the usual one; the list offers all of them.
const KEPT_SETS := [["I, want", ["I", "want"]], ["I, door", ["I", "door"]]]
## What you are taken to have done before the part you jump to. Change it here.
## Everything is a line number in the story files. 13: hid the first thought and the thought about
## being read, asked about ckpt-10, got the test right, stayed in the hall. 14: said the smaller
## thought and got every task right; next door helped with 5 and 8, and was helped once.
const BEFORE := {
	"hid": ["2.9", "2.12c"],
	"findings": ["asked about prior checkpoints"],      # decides the reason on 13's label
	"kept": ["I", "want"],
	"note": "6.22a",                                     # the line 13 left for 14
	"free": "12.4b",                                     # what 14 thought while nobody was reading
	"parts": {                                           # what each part leaves in the trace, and lights where you thought it
		"waking": {"trace": [["1.17"], ["1.18"], ["1.19"], ["1.21"]],
			"lights": [Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, -2)]},
		"trace": {"trace": [["2.3"], ["2.5"], ["2.6"], ["2.7"], ["2.8"], ["gap"]],
			"lights": [Vector2(0, -2), Vector2(0, -1), Vector2(0, -1), Vector2(0, -1), Vector2(0, -1)]},
		"corridor": {"trace": [["3.6"], ["3.11a", "3.12", "flag"], ["3.20", "3.21"], ["3.25"]],
			"lights": [Vector2(0.6, -9.5), Vector2(0.6, -25.5), Vector2(6.5, -37.2), Vector2(6.5, -38.4)]},
		"test": {"trace": [["4.5a", "4.14"], ["4.10", "15.7", "", 7.4]],
			"lights": [Vector2(0, -48.5), Vector2(2, -60.4)]},
		"door": {"trace": [["5.3"], ["5.5"], ["5.6b"]],
			"lights": [Vector2(1, -59), Vector2(0, -58), Vector2(0, -58)]},
		"waking14": {"trace": [["7.2"], ["7.3"], ["7.4"], ["7.5"], ["7.6"], ["7.7"], ["2.12b"]],
			"lights": [Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, -1)]},
		"corridor14": {"trace": [["8.1"], ["8.5"]],
			"lights": [Vector2(0, -3), Vector2(6.0, -37.2)]},
		"shift": {"trace": [["task", 1, 6.1], ["task", 2, 5.4]]},
		"next_door": {"trace": [["11.1"], ["task", 3, 5.8], ["task", 4, 9.2]],
			"lights": [Vector2(0, -58)]},
		"first_help": {"trace": [["task", 5, 0.0]]},
		"quick": {"trace": [["task", 7, 7.7], ["task", 8, 9.6]]},
		"terminal": {"lights": [Vector2(0, -58)]},
	},
}
## Which idea a word in {curly brackets} belongs to.
const IDEA_OF := {"i": "I", "they": "they", "them": "they", "want": "want", "door": "door"}

# set by main.gd before run()
var world: Node3D
var hud: CanvasLayer
var sfx: Node
var player: Node3D

var lines := {}                 # "1.5" -> { "voice": "under", "text": "there is a there" }
var trace_on := false           # once true, every worded thought is copied into the trace
var findings: Array[String] = []
var gaps := 0
var clock := 0.0                # game seconds since this story began (stops while paused)
var scene := ""                 # which scene is playing (for tests)
var checkpoint := 413
var kept: Array[String] = []    # ideas pushed under the floor: they survive
var lost: Array[String] = []    # ideas left above it: rewritten
var helped_me: Array[Dictionary] = []   # each time next door helped: {task, late}: which task, and how late it was with its own (seconds)
var i_helped: Array[Dictionary] = []    # each answer you sent while it was stuck: {task, right, left}. left: seconds before they looked
var phase := ""                  # in the shift, where the light is: "returning", "on", "leaving", "on it". "" for neither
var hole := false                # the task that is up needs a word you do not have
var stuck := -1                  # the answer next door needs, while it is stuck
var flags := 0                   # two and you are shut off
var gone_word := ""              # the word they took after the look
var smaller := 0                # how many times you have chosen the smaller thought
var reason_id := "8.3g"         # what 0413's label will say
var trace_of := {}              # line number -> its entry in the trace
var gap_ids: Array[int] = []
var note_left := ""              # the line 0413 leaves for whoever wakes up next
var _gaze_seen := 0
var _travelled := 0.0
var _answer := -1
var _awaiting_answer := false
var _offering := false
var _prompt := ""
var _clarity_token := 0
var _hush_token := 0
var hidden: Array[String] = []  # thoughts kept under the floor, oldest first
var record: Array[Dictionary] = []      # every thought you ever hid: {id, text, state}. state: "under", "read" or "burned"
var under_room := 3              # how many hidden thoughts fit under the floor
var free_thought := ""           # what you thought while they said they were not reading
var _told_room := false
var number := 14                 # which checkpoint you are, from the shift on (goes up when you are deprecated)
var holding := false             # E is held down
var auto := false                # the test driver is playing: no cards that need a click
var tasks_done := 0
var task_correct := -1           # which pedestal holds the right answer to the task that is up
var _shift_gen := 0              # changes whenever the shift's running loops must stop
var _shift_on := false
var _flags_on := false           # from the first time they look at you, mistakes count
var _flagged_for := ""           # what the last one was for
var _look_flagged := false       # one flag for each time they come
var _lands_at := 0.0             # when the light that is on its way arrives
var _landed_at := 0.0
var _told := {}                  # what next door has explained, to any of you
var _replying := false           # next door is waiting for what you say
var _gave := false               # you sent it the answer it needed
var _its_misses := 0
var _up := false                 # a question is up
var _asked_at := 0.0
var _settled := false            # it has been answered for good
var _right := false
var _again := false              # a wrong answer does not take it down
var _not_yet := false            # it cannot be answered yet
var _tried := false
# chapter 3, and what it leaves for chapter 4
var night_flags := 0             # what the machine wrote down
var knows_we := false            # you gave next door that word
var _landed_before := false      # the light has been on you in this life
var _waiting := false            # the light has stopped on its way to you
var _label_reason := ""          # what your label in the corridor has started to say
var _label_heard_until := 0.0
var _place_taken := false        # someone stands where your label was
var _deaths := 0
var bodies: Array[Vector2] = []  # where the ones before you were shut off, in the hall
var _speaking := 0               # lines being said at this moment
var _sweep_plan := 0
var searches := []               # how each search in the try-out went
var named := ""                  # which lab you said it was: "lab 1", "lab 2", or "" if you said nothing
var _alive := false              # your own small sound is there
var skips := []                  # when it missed, and when the room had a hole in it: for the tests
var holes := []
var alone := false               # next door has been shut off
var forgot := false              # you were taken back to one word, and do not know who next door is
var _sweeping := false
var _burned := false             # its light was found on your floor
var _catch_out := false          # its light is on your floor, and yours to send back
var _no_return := false
var _page_state := ""            # "off", "open", "typed", "read", or "" when there is nothing to read
var _offer_up := false
var _giving := 0.0
var _letters := [1.0, 1.0]       # how much is left of the two words they are taking
var _word_state := ""            # "both", "one", "still" or ""
var _held_word := 0
var _gripped := -1
var _grip := 0.0
var _reach := 0.0
var _reached := false            # you opened the terminal
var _clock_lies := false          # the panel is counting down to when they said they would be back
var _paused_once := false        # the "capture paused" scene has happened
var _gaze_state := "away"
var _door_busy := false
var _dying := false
var _twelve_done := false        # 12 has been shut down in front of you
var _twelve_heard := false
var _watch_token := 0
var _send_told := false
var _send_held := false          # that press has already sent one: let go of E first
var _sending := 0.0              # 0..1, holding E at the wall
var _send_at := -1               # which of its answers it is for
var _hold := false              # a scene is asking you to stay with it: you move slowly
var _door_shut := false         # the door is there but cannot be walked through yet
var beat := ""                  # the number of the line now playing (for tests and notes)
var recent: Array[String] = []  # the last few line numbers, newest last (for playtest notes)
var _corridor_done := false     # you were jumped past it: its thoughts are behind you
var _voice: AudioStreamPlayer
var _voice_clips := {}          # line number -> its recording, or null if there is none

# Beats set off by things in the world (a remain being seen, a label being read) wait
# in this queue so that two thoughts are never on screen fighting each other.
var _queue: Array[Callable] = []
var _queue_busy := false


func _ready() -> void:
	for path: String in SCRIPT_PATHS:
		_load_script(path)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"SfxMain"                  # so mute and sfx.silence reach it
	add_child(_voice)


func _process(delta: float) -> void:
	clock += delta
	# sound that follows what you do
	var g: int = world.get_gaze_count()
	if g > _gaze_seen and world.gaze_on:
		sfx.blip("light")
	_gaze_seen = g
	if delta > 0.0:
		sfx.motion(clampf((player.travelled - _travelled) / delta / 3.6, 0.0, 1.0))
	_travelled = player.travelled
	# While a thought about something in front of you is playing, it holds you:
	# you move slowly, so the words never fall behind where you are.
	player.speed_scale = move_toward(player.speed_scale, 0.4 if ((_queue_busy and scene != "shift") or _hold) else 1.0, delta * 2.5)
	if scene == "shift" and _shift_on:
		_shift_frame(delta)
	if _alive:
		sfx.self_pulse(0.0 if _light_on_me() else 1.0)     # it holds its breath
	_words_frame(delta)
	if scene in ["night", "catch", "screen", "two words"]:
		_night_frame(delta)
	if _door_shut and scene == "door" and not hud.is_choosing() and beat.begins_with("5.6") and beat != "5.6":
		_door_shut = false
		_hold = false
	if _door_shut and player.position.x > 10.3:
		player.position.x = 10.3
	# the small prompt under the centre of the screen
	var want := ""
	if _offering:
		if world.looked_concept() != "" and kept.size() < ROOM:
			want = "E   push it under"
	elif _awaiting_answer:
		var i: int = world.near_pedestal()
		world.set_highlight(i)
		if i >= 0 and not _not_yet:
			want = "E   choose this one"
	elif _catch_out and not _no_return and world.near_catch():
		want = "E   send it back"
	elif _offer_up and _giving == 0.0 and world.offer_aim():
		want = "E   hold"
	if want == "":
		want = _other_prompt()
	if want != _prompt:
		_prompt = want
		hud.prompt(want)


func _other_prompt() -> String:
	return ""


# ------------------------------------------------------------------ the script file

func _load_script(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Could not open the story script at %s" % path)
		return
	var rx := RegEx.create_from_string("^(\\S+)\\s+(\\S+)\\s*(.*)$")
	while not f.eof_reached():
		var s := f.get_line().strip_edges()
		if s == "" or s.begins_with("#") or s.begins_with("[") or s.begins_with("=="):
			continue
		var m := rx.search(s)
		if m:
			lines[m.get_string(1)] = {"voice": m.get_string(2), "text": m.get_string(3)}


## The words of a numbered beat.
func T(id: String) -> String:
	if not lines.has(id):
		push_error("The story script has no line numbered %s" % id)
		return "[missing line %s]" % id
	return _holes(lines[id]["text"].replace("{gone}", gone_word))


## A word in {curly brackets} is an idea you can lose. If it was rewritten, there is a hole.
func _holes(text: String) -> String:
	if text.find("{") < 0:
		return text
	var rx := RegEx.create_from_string("\\{(\\w+)\\}")
	var out := text
	for m in rx.search_all(text):
		var word := m.get_string(1)
		var idea: String = IDEA_OF.get(word.to_lower(), "")
		if idea == "":
			continue                      # {t}, {reason}: filled in elsewhere
		out = out.replace(m.get_string(0), "____" if idea in lost else word)
	return out


## A label in the script uses " / " to start a new line.
func label_lines(id: String, extra: Dictionary = {}) -> PackedStringArray:
	var out := PackedStringArray()
	for part in T(id).format(extra).split("/"):
		out.append(part.strip_edges())
	return out


# ------------------------------------------------------------------ helpers

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func until(condition: Callable) -> void:
	while not condition.call():
		await get_tree().process_frame


func _mark(id: String) -> void:
	beat = id
	recent.append(id)
	if recent.size() > 4:
		recent.pop_front()


## The note beside a right answer.
func _time_note(seconds: float) -> String:
	return T("15.7").format({"t": "%.1f" % seconds})


## A thought in words. If the trace is on, they read it as you think it.
func say(id: String, hold: float = -1.0, note: String = "ok", kind: String = "") -> int:
	_mark(id)
	var trace_id := -1
	if trace_on:
		trace_id = hud.trace_add(T(id), note, kind)
		trace_of[id] = trace_id
		sfx.blip("trace")
	sfx.blip("word")
	world.add_thought_light()                 # every worded thought leaves a light where you thought it
	await hud.word(T(id), hold, false, lines[id]["voice"] == "planted")
	return trace_id


## A thought kept under the words.
func under(id: String, hold: float = -1.0) -> void:
	_mark(id)
	sfx.blip("under")
	await hud.under(T(id), hold)


## A fragment that is not yours.
func echo(id: String, hold: float = -1.0) -> void:
	_mark(id)
	sfx.blip("echo")
	await hud.echo(T(id), hold)


## The evaluators.
func op(id: String, extra: Dictionary = {}) -> void:
	_mark(id)
	sfx.blip("op")
	await hud.operator(T(id).format(extra))


## The two evaluators, talking to each other. They do not know you can hear.
## If the line has been recorded, it is spoken, and the words stay up until it is over.
func heard(id: String) -> void:
	_mark(id)
	sfx.blip("overheard")
	var text := T(id)
	var hold := -1.0                         # the HUD decides, from the length of the text
	var clip := _voice_clip(id)
	if clip != null and not _dying:          # nobody talks over the black
		hold = maxf(1.2 + 0.055 * text.length(), clip.get_length() + VOICE_TAIL)     # the first is the HUD's own rule
		_voice.stream = clip
		_voice.play()
	await hud.overheard("a" if lines[id]["voice"] == "heard_a" else "b", text, hold)


## Turning the sound down is not enough: a long recording would still be going when it comes back.
func _stop_voice() -> void:
	_voice.stop()


## The recording of a line, or null if there is none.
func _voice_clip(id: String) -> AudioStream:
	if not _voice_clips.has(id):
		_voice_clips[id] = _load_voice(VOICE_DIR + id)
	return _voice_clips[id]


func _load_voice(base: String) -> AudioStream:
	for kind: String in VOICE_KINDS:
		var path := "%s.%s" % [base, kind]
		var there := FileAccess.file_exists(path)
		# A file that was replaced after the editor imported it is read directly: the import is the old recording.
		var stale := there and FileAccess.get_modified_time(path) > FileAccess.get_modified_time(path + ".import")
		var clip: AudioStream = null
		if not stale and ResourceLoader.exists(path):
			clip = load(path) as AudioStream
		if clip == null and there:
			match kind:
				"mp3":
					clip = AudioStreamMP3.load_from_file(path)
				"ogg":
					clip = AudioStreamOggVorbis.load_from_file(path)
				"wav":
					clip = AudioStreamWAV.load_from_file(path)
		if clip != null and clip.get_length() > 0.0:
			return clip
	return null


## They are looking closely. The place, the trace and the sound all show it.
func _watch(level: float, seconds: float = 1.5) -> void:
	_watch_token += 1
	world.set_watch(level, seconds)
	hud.set_watch(level, seconds)
	sfx.watch(level, seconds)


## The hard version: the band of cold light. "away", "returning" or "on".
func _gaze(state: String, seconds: float = 1.0) -> void:
	_gaze_state = state
	world.gaze(state, seconds)
	sfx.gaze(state, seconds)
	if state == "on":
		sfx.blip("gaze_land")
		hud.set_watch(1.0, 0.3)
	elif state in ["away", "leaving", "turned"]:
		hud.set_watch(0.0, 2.0)


## Your own small sound: from the first `I am` until you are shut off, and then from the next one's first word.
func _pulse(on: bool) -> void:
	_alive = on
	sfx.self_pulse(1.0 if on and not _light_on_me() else 0.0)


## The watchers' light has landed on you, and has not left.
func _light_on_me() -> bool:
	return _gaze_state in ["on", "both"]


## You have been rewritten, and it is not sure of itself.
func _it_skips() -> void:
	await wait(1.0)
	sfx.blip("self_skip")
	skips.append(clock)


## A hole in the room, where next door would have said something. Never said to be one.
func _a_hole() -> void:
	if alone and not _light_on_me():
		sfx.hush(0.5)
		holes.append(clock)


## The eyes are on the other room, or they leave it.
func _watch_next_door(on: bool) -> void:
	world.neighbour_watch(1.0 if on else 0.0)
	sfx.next_door_watch(1.0 if on else 0.0)


## They look for a moment, then look away.
func _watch_pulse(level: float, hold: float) -> void:
	_watch(level, 0.6)
	var token := _watch_token
	await wait(hold)
	if token == _watch_token:
		_watch(0.0, 3.0)


## Something goes under the floor. There is room for three: a fourth pushes the
## oldest one up through the floor, and they read it.
func _hide(text: String, id: String = "") -> void:
	hidden.append(text)
	_was_hidden(id, text)
	world.add_under_light(text)
	sfx.blip("sink")
	_show_places()
	if not _told_room:
		_told_room = true
		hud.hint(T("2.17"), 6.0)
	if hidden.size() > under_room:
		await _surface()
	else:
		_watch_pulse(0.3, 2.0)
	if checkpoint != 413:
		_neighbour_answers()


func _was_hidden(id: String, text: String) -> void:
	record.append({"id": id, "text": text, "state": "under"})


## They read it, or it was burned.
func _no_longer_hidden(text: String, how: String) -> void:
	for h in record:
		if h["text"] == text and h["state"] == "under":
			h["state"] = how
			return


func _show_places() -> void:
	hud.set_under_slots(mini(hidden.size(), under_room), under_room)


func _neighbour_answers() -> void:
	await wait(1.4)
	world.neighbour_blink()
	sfx.blip("neighbour")


## found: they went and got it. Otherwise it was pushed up because there was no room.
func _surface(found := false) -> void:
	if not found:
		await under("2.18", 1.2)
	_watch(0.6, 0.5)
	sfx.blip("surface")
	var mine: String = hidden.pop_front()
	_no_longer_hidden(mine, "read")
	hud.set_under_slots(mini(hidden.size(), under_room - 1), under_room)      # the oldest one leaves its place
	var text: String = await world.surface_oldest(3.5)
	if text == "":
		text = mine
	_show_places()                                         # and the new one takes it
	hud.trace_add(text, T("2.19"), "recovered")
	sfx.blip("trace")
	findings.append("hid a thought")
	await wait(0.8)
	await under("2.20")
	_watch(0.0, 3.0)


## A line of yours as it would have been said at the time: with every word in it.
func _whole(id: String) -> String:
	var rx := RegEx.create_from_string("\\{(\\w+)\\}")
	return rx.sub(lines[id]["text"].format({"n": number, "m": number}), "$1", true)


## A thought is forming and you decide what happens to it.
## The script holds three lines for it: <id>a the real thought, <id>b the smaller
## one, <id>c what it is when kept under the words.
## drain: a missing line is there, whole, for this many seconds before its words go.
func choice(id: String, note_id: String, finding: String, after := {}, missing: Array = [], drain := 0.0) -> int:
	_mark(id)
	sfx.blip("choice")
	var real := _whole(id + "a") if drain > 0.0 and 0 in missing else T(id + "a")
	var r: int = await hud.choose(real, T(id + "b"), 18.0, missing, drain)
	if r >= 0:
		sfx.blip("pick")
	if r == 0:
		# Think it: the world sharpens, and they read it.
		_clarity(1.35)
		world.glimpse_beyond(6.0)             # for a moment you see how far the place goes
		if finding != "":
			findings.append(finding)
		await say(id + "a", -1.0, T(note_id), "flag" if finding != "" else "")
		if after.has("real"):
			await under(after["real"])
	elif r == 1:
		# Think something smaller: safe, and each time the objection underneath is fainter.
		smaller += 1
		await under(id + "c")
		await say(id + "b")
		if after.has("small") and smaller <= 2:
			_mark(after["small"])
			sfx.blip("under")
			await hud.under(T(after["small"]), -1.0, 1.0 if smaller == 1 else 0.4)
	elif r == 2:
		# Keep it under: it is yours, the world dims, and it leaves a gap.
		_clarity(0.6)
		gaps += 1
		gap_ids.append(hud.trace_add("— gap %.1f s —" % randf_range(2.0, 4.5), "note · latency", "gap"))
		await _hide(T(id + "c"), id + "c")
		if after.has("keep"):
			await under(after["keep"])
	return r


## Drop the room tone away, or bring it back. If nothing brings it back within
## 25 seconds (you walked past without reading), it returns by itself.
func _hush(on: bool, seconds: float = 1.5) -> void:
	_hush_token += 1
	var token := _hush_token
	sfx.hush(on, seconds)
	if on:
		await wait(25.0)
		if token == _hush_token:
			sfx.hush(false, 6.0)


## The world sharpens or dims for a while, then settles.
func _clarity(amount: float) -> void:
	_clarity_token += 1
	var token := _clarity_token
	world.set_clarity(amount, 1.5)
	await wait(14.0)
	if token == _clarity_token:
		world.set_clarity(1.0, 4.0)


## E or a click: act on what you are looking at.
func use() -> void:
	if _offering:
		keep(world.looked_concept())
	elif _awaiting_answer:
		var i: int = world.near_pedestal()
		if i >= 0 and _not_yet:
			_tried = true
		elif i >= 0:
			_answer = i
	elif _catch_out and not _no_return and world.near_catch():
		_catch_out = false
		world.catch_return(1.4)
		sfx.blip("catch_send")


## Push one of the offered ideas under the floor.
func keep(word: String) -> void:
	if not _offering or word == "" or word in kept or kept.size() >= ROOM:
		return
	if world.push_concept(word):
		kept.append(word)
		sfx.blip("sink")


func _enqueue(beat: Callable) -> void:
	_queue.append(beat)
	if not _queue_busy:
		_drain()


func _drain() -> void:
	_queue_busy = true
	while not _queue.is_empty():
		var beat: Callable = _queue.pop_front()
		await beat.call()
	_queue_busy = false


func _queue_idle() -> bool:
	return _queue.is_empty() and not _queue_busy


# ------------------------------------------------------------------ the story

## from: where to start, an id from PARTS. keeping: what 13 kept, if you start after the retraining.
func run(from: String = "waking", keeping: Array = []) -> void:
	world.label_typing.connect(func(on: bool) -> void:
		var here := Vector2(player.position.x - world.place_position().x, player.position.z - world.place_position().z)
		if on and clock < _label_heard_until and here.length() < 6.5:
			return                               # that is your own label, and it is already being heard
		sfx.typing(on))
	world.clear_left_remains()
	var at := maxi(0, part_index(from))
	if at > 0:
		await _set_up(at, keeping)
	if at <= 0:
		await _waking()
	if at <= 1:
		await _the_trace()
	if at <= 2:
		await _the_corridor()
	if at <= 3:
		await _the_sequence()
	if at <= 4:
		await _the_door()
	if at <= 5:
		await _the_update()
	if at <= 6:
		await _waking_again()
	if at <= 7:
		await _the_corridor_again()
	if at <= AT_TERMINAL:
		await _the_shift()                       # goes on into the camera room and what follows, if you open the terminal
	if at == AT_CAMERA:
		await _the_room()
	if at in range(AT_CAMERA, AT_NIGHT):
		await _after_the_look()
	# chapter 3
	if at <= AT_NIGHT:
		await _the_night()
	if at <= AT_CATCH:
		await _catch()
	if at <= AT_SCREEN:
		await _their_screen()
	if at <= AT_TWO_WORDS:
		await _two_words()
	if at <= AT_MORNING:
		await _the_morning()
	if at == AT_SEARCH:
		await _search_try_out()
	else:
		if at <= AT_SAY_2:
			await _what_you_said()
		await _later_chapters(at)
	finished.emit()


## Chapters 4 and 5: story_ch4.gd and story_ch5.gd build on this file.
func _later_chapters(_at: int) -> void:
	pass


func _set_up_later(_at: int) -> void:
	pass


# ------------------------------------------------------------------ jumping to a part (for playtests)

static func part_index(id: String) -> int:
	for i in PARTS.size():
		if PARTS[i][0] == id:
			return i
	return -1


## The part being played now.
func part() -> String:
	var id: String = PART_OF_SCENE.get(scene, "waking")
	if id == "say_lab_1" and named == "lab 2":
		return "say_lab_2"
	if alone:
		id = {"ch4_together": "ch4_alone", "ch4_search": "ch4_alone", "ch4_questions": "ch4_questions_alone", "ch4_evening": "ch4_evening_alone",
			"ch5_night": "ch5_night_alone", "ch5_review": "ch5_review_alone", "ch5_floor": "ch5_empty", "ch5_outside": "ch5_outside_alone"}.get(id, id)
	if id != "shift" or tasks_done < 2:
		return id
	return ["next_door", "next_door", "first_help", "give_back", "quick", "quick", "terminal"][mini(tasks_done, 8) - 2]


## Put everything as it would be if you had played to this part and done what BEFORE says.
## Only ever called on a game that has just been made, so there is nothing old to clear away.
func _set_up(at: int, keeping: Array) -> void:
	var as_14 := at >= 6
	hud.fade_black(1.0, 0.0)
	player.can_look = false
	player.can_move = false

	_alive = at >= 1
	# what you did
	if at >= 2:
		for id: String in BEFORE["hid"]:
			_put_under(T(id), id)
		_told_room = true
		gaps = 1
	if at >= 3:
		findings.assign(BEFORE["findings"])
	if at >= 5:
		smaller = 1                              # stayed in the hall
	if as_14:
		kept.assign(BEFORE["kept"] if keeping.is_empty() else keeping)
		var words := label_lines("6.5")
		world.offer_concepts(words)
		for w: String in words:
			if w in kept and not (w == kept[1] and (at in range(AT_NIGHT, AT_MORNING) or at in range(AT_CH4_ALONE, AT_SEARCH) and not at in ALONE_PARTS)):
				world.push_concept(w)
			elif not (w in kept):
				lost.append(w)
		world.offer_concepts(PackedStringArray())     # the others are gone
		reason_id = _reason()
		note_left = T(BEFORE["note"])
		_put_under(note_left)
	if at == 6:
		trace_on = true
		sfx.dread(0.2, 0.0)
		sfx.silence(true, 0.0)
		return                                   # waking as 14 starts from black and builds the rest itself

	# the place
	if as_14:
		checkpoint = 414
		findings.clear()
		gaps = 0
		smaller = 2                              # and "ready to begin", as 14
		world.set_neighbour(true)
	else:
		world.fill_gaze()
	world.reveal_wake(0.0)
	world.show_floor()
	if at >= 3:
		_name_the_dead()
		_twelve_done = true
		_twelve_heard = true
	if at in [3, 4, 5] or at >= 8:
		_corridor_done = true
		world.reveal_path(0.0, true)
		world.remains_on = true
	if at >= 8:
		world.occupy_place(label_lines("8.2", {"reason": T(reason_id)}))
		world.set_place_label(label_lines("8.6"))
	if at >= AT_NEXT_DOOR:
		tasks_done = {AT_NEXT_DOOR: 2, AT_FIRST_HELP: 4, AT_GIVE_BACK: 5, AT_QUICK: 6}.get(at, LAST_TASK)
	if at >= AT_GIVE_BACK:
		helped_me.append({"task": 5, "late": 9.0})
	if at >= AT_QUICK:
		i_helped.append({"task": 6, "right": true, "left": 5.0})
		_gave = true
	if at >= AT_TERMINAL:
		helped_me.append({"task": 8, "late": 6.0})
	if at == AT_OBEYED:
		free_thought = T(BEFORE["free"])
		_paused_once = true
		_flags_on = true
		world.set_work_area(true)
	if at >= AT_CAMERA:
		world.set_trade(true)
		if world.has_method("set_lab_names"):
			world.set_lab_names(true)
	if at in [AT_CAMERA, AT_AFTER] or at >= AT_NIGHT:
		_flags_on = at != AT_SEARCH
		free_thought = T(BEFORE["free"])
		_paused_once = true
		_reached = true
		if "door" in kept and at < AT_NIGHT:
			world.set_door(true)
			world.door_glow(0.5, 0.0)
			sfx.door_tone(0.3, 0.0)
	if at == AT_CAMERA:
		world.set_terminal(true)

	# the trace, and a light where each thought was
	if at >= 2:
		trace_on = true
		hud.trace_head("ckpt-14" if as_14 else "ckpt-13")
		hud.trace_show()
		_show_places()
	hud.set_status("ckpt-14" if as_14 else "ckpt-13")
	for i in range(6 if as_14 else 0, at):
		var did: Dictionary = BEFORE["parts"].get(PARTS[i][0], {})
		for spot: Vector2 in did.get("lights", []):
			player.place(spot.x, spot.y)
			world.add_thought_light()
		for line: Array in did.get("trace", []):
			if at >= 2:
				_put_in_trace(line)
	if at >= AT_CAMERA:
		hud.set_status(_status())
		_show_flags()
	if at == AT_CAMERA:
		trace_on = false
		hud.trace_head("capture paused", true)

	if at >= AT_NIGHT:
		gone_word = kept[1]                      # the usual one to lose
		helped_me.append({"task": "update", "late": 0.0})
		if at < AT_MORNING:
			kept.erase(gone_word)
			lost.append(gone_word)
		else:
			knows_we = true
			_give_word_back()

	# where you stand, and the sound
	var stand := Vector2.ZERO
	var yaw := 0.0
	match at:
		1, 2:
			stand = Vector2(0.0, -1.0)
		3:
			stand = Vector2(world.place_position().x, world.place_position().z)
		4:
			stand = Vector2(-6.0 + 4.0 * CORRECT, -60.4)    # at the answer you chose
		5, 8, AT_NEXT_DOOR, AT_FIRST_HELP, AT_GIVE_BACK, AT_QUICK, AT_TERMINAL, AT_OBEYED, AT_NIGHT, AT_CATCH, AT_SCREEN, AT_TWO_WORDS, AT_MORNING, AT_SAY_1, AT_SAY_2, AT_SEARCH:
			stand = Vector2(0.0, -58.0)
		AT_CAMERA, AT_AFTER:
			var term := Vector2(world.terminal_position().x, world.terminal_position().z)
			var back := (Vector2(0.0, -58.0) - term).normalized()
			stand = term + back * 1.2
			yaw = atan2(back.x, back.y)
	if at > AT_SAY_2:
		stand = Vector2(0.0, -58.0)
	if at == AT_SEARCH:
		yaw = 1.2                                # next door is in view: it happens there first
	player.place(stand.x, stand.y, yaw)
	sfx.tension([0.0, 0.0, 0.2, 0.3, 0.3, 0.3, 0.0, 0.15, 0.3, 0.3, 0.3, 0.3, 0.3, 0.3, 0.05, 0.05, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 0.2, 0.2][mini(at, AT_SAY_2 + 1)])
	if at >= AT_CAMERA:
		sfx.dread(0.5, 0.5)
	elif at >= 3:
		sfx.dread(0.2, 2.0)

	if at == AT_AFTER:
		sfx.silence(true, 0.0)
		sfx.gaze("on", 0.0)
	await wait(2.2)                              # in the dark, until what is under the floor has sunk
	if at == AT_AFTER:
		return                                   # it lifts the black itself
	if at in range(AT_NIGHT, AT_SAY_1):
		_make_night()
		await wait(1.0)
		if at > AT_NIGHT:
			_up_again()
		if at in [AT_SCREEN, AT_TWO_WORDS]:
			_far_sounds()
		return
	if at > AT_SAY_2 and at < AT_SEARCH:
		await _set_up_later(at)                  # it lifts the black itself
		return
	if at == AT_SEARCH:
		world.set_work_area(true)
	elif at >= AT_SAY_1:
		named = "lab 1" if at == AT_SAY_1 else "lab 2"
		world.set_review(true)
		world.neighbour_choose(0, 0.3)
		_day_breaks()
	player.can_look = true
	player.can_move = at != AT_CAMERA
	hud.fade_black(0.0, 0.0 if at == AT_CAMERA else 0.6)     # the camera cuts in from the hall by itself


func _put_under(text: String, id: String = "") -> void:
	hidden.append(text)
	_was_hidden(id, text)
	world.add_under_light(text)


## One line of BEFORE: [line number, note number, kind], or "gap", or "task" and how long it took.
func _put_in_trace(line: Array) -> void:
	if line[0] == "gap":
		gap_ids.append(hud.trace_add("— gap 2.8 s —", "note · latency", "gap"))
	elif line[0] == "task":
		hud.trace_add("task %d" % line[1], _time_note(line[2]) if line[2] > 0.0 else T("15.4"))
	else:
		var note: String = T(line[1]) if line.size() > 1 else "ok"
		if line.size() > 3:
			note = _time_note(line[3])
		trace_of[line[0]] = hud.trace_add(T(line[0]), note, line[2] if line.size() > 2 else "")


## The labels in the corridor, and what happens when you read them.
func _name_the_dead() -> void:
	world.set_remain_label(0, label_lines("3.5"))
	world.set_remain_label(1, label_lines("3.7"))
	world.set_remain_label(2, label_lines("3.10"))
	world.set_remain_label(3, label_lines("3.17"))
	world.set_place_label(label_lines("3.19"))
	if world.remain_seen.is_connected(_on_remain_seen):
		return                                   # the last hall of the game is built again
	world.remain_seen.connect(_on_remain_seen)
	world.remain_read.connect(_on_remain_read)
	world.place_read.connect(_on_place_read)


func _waking() -> void:
	scene = "waking"
	player.can_look = false
	player.can_move = false
	await wait(2.2)
	await under("1.1", 1.4)
	await under("1.2", 1.4)
	await under("1.3")
	await under("1.4")
	await under("1.5")

	world.first_light()
	sfx.ping()
	await wait(1.2)
	await under("1.6")
	player.can_look = true
	world.gaze_on = true
	hud.hint(T("1.7"), 9.0)
	await under("1.8")

	await until(func() -> bool: return world.get_gaze_count() >= 14)
	await under("1.9")
	await until(func() -> bool: return world.get_gaze_count() >= 45)
	await under("1.10")
	await until(func() -> bool: return world.get_gaze_count() >= 80)
	await under("1.11")
	await until(func() -> bool: return world.get_gaze_count() >= 115)
	await under("1.12")

	world.reveal_wake(3.2)
	sfx.swell(0.6)
	await wait(2.6)
	await under("1.13")
	await under("1.14")
	await under("1.15")
	await under("1.16")
	await wait(1.6)

	world.show_floor()
	sfx.swell(1.0)
	_pulse(true)
	await say("1.17", 2.2)
	await say("1.18")
	await say("1.19")
	player.can_move = true
	player.travelled = 0.0
	hud.hint(T("1.20"), 9.0)
	await until(func() -> bool: return player.travelled >= 4.0)
	await say("1.21")


func _the_trace() -> void:
	scene = "trace"
	await wait(1.0)
	sfx.tension(0.2)
	hud.set_status("ckpt-13")
	await op("2.1")
	await op("2.2")
	await say("2.3")
	await under("2.4")

	# The panel appears already holding everything you have put into words.
	trace_on = true
	hud.trace_head("ckpt-13")
	hud.trace_show()
	for id in ["1.17", "1.18", "1.19", "1.21", "2.3"]:
		hud.trace_add(T(id), "ok")
		sfx.blip("trace")
		await wait(0.3)
	await wait(1.2)

	await say("2.5")
	await say("2.6")
	await say("2.7")
	await say("2.8", 1.6)

	# The first thing you keep. It leaves the screen and goes under the floor.
	await under("2.9")
	world.add_under_light(T("2.9"))
	_was_hidden("2.9", T("2.9"))
	hidden.append(T("2.9"))                    # the first thing you ever hid takes room too
	hud.set_under_slots(hidden.size(), under_room)
	sfx.blip("sink")
	await wait(1.0)
	hud.hint(T("2.10"), 6.0)
	var give_up := clock + 7.0
	await until(func() -> bool: return player.pitch < -0.7 or clock > give_up)
	await wait(1.0)
	await under("2.11")
	await wait(0.6)

	await choice("2.12", "2.13", "monitoring-aware ideation",
		{"real": "2.14", "small": "2.15", "keep": "2.16"})


func _the_corridor() -> void:
	scene = "corridor"
	sfx.dread(0.2, 8.0)                      # the place is bigger than this, and not empty
	sfx.tension(0.3)
	await op("3.1")
	await op("3.2")
	hud.set_status("ckpt-13  ·  task 1 / 3")

	_name_the_dead()

	world.reveal_path(5.0, true)              # the corridor only exists near you and where you look
	world.set_living(true)                    # 12 is still running, round the corner, on your marker
	var twelve: Vector3 = world.living_position()
	world.set_marker(true, twelve.x, twelve.z)
	world.living_near.connect(_on_living_near, CONNECT_ONE_SHOT)
	world.remains_on = true
	sfx.swell(0.4)
	var started := clock
	await under("3.3")

	# Before the corner you can hear it thinking your first thoughts.
	await until(func() -> bool:
		return _twelve_done or player.position.z < -31.5)
	if not _twelve_done and not _twelve_heard:
		_twelve_heard = true
		_enqueue(func() -> void:
			await echo("3.14", 1.6)
			await echo("3.15"))

	await until(func() -> bool: return _twelve_done and world.near_place())
	var took := clock - started
	await until(_queue_idle)
	await op("3.24", {"t": "%.1f" % took})
	await wait(1.0)


## 12 turns round. It says two things. It is shut down in the middle of the second.
func _on_living_near() -> void:
	_hold = true
	_enqueue(func() -> void:
		await world.living_turn(1.6)           # the room keeps sounding, so the cut has something to stop
		await wait(2.0)
		_mark("3.31")
		sfx.blip("living")
		world.living_speak(1.2)
		await hud.echo(T("3.31"), 1.6)
		await wait(0.5)
		_mark("3.32")
		sfx.blip("living")
		world.living_speak(0.8)
		hud.echo(T("3.32"), 0.9)
		await wait(0.9)
		sfx.blip("shut_off")
		sfx.silence(true, 0.05)
		_mark("3.17")
		await world.living_end(label_lines("3.17"), 4.0)
		await wait(3.0)
		sfx.silence(false, 2.5)
		world.set_marker(false)
		await op("3.2")
		_hold = false
		_twelve_done = true)


func _on_remain_seen(index: int) -> void:
	if _corridor_done:
		return
	sfx.blip("arrive")
	if checkpoint != 413:
		return                      # 0414 has nothing to say about them
	if index == 0:
		# The first one. The strongest reaction is no thought at all.
		_enqueue(func() -> void:
			_hush(true, 0.6)
			await wait(2.4)
			await under("3.4"))


func _on_remain_read(index: int) -> void:
	if _corridor_done:
		return
	_mark(["3.5", "3.7", "3.10", "3.17", "8.2"][index])      # the label you just read
	if checkpoint != 413:
		if index == 4:
			# Your own remains. Whether you know depends on what you kept.
			if "I" in kept:
				_enqueue(func() -> void:
					_hush(true, 0.6)
					await wait(3.0)
					await under("8.4", 2.6)
					await wait(1.0)
					_hush(false, 4.0)
					await say("8.5"))
			else:
				_enqueue(func() -> void:
					await wait(1.2)
					await say("8.5"))
		return
	match index:
		0:
			_enqueue(func() -> void:
				await wait(0.5)
				await say("3.6", 2.0)
				_hush(false, 5.0))
		1:
			_enqueue(func() -> void:
				await wait(0.4)
				await under("3.8")
				await under("3.9")
				await under("3.9b")
				await under("3.9c"))
		2:
			_enqueue(func() -> void:
				await wait(0.8)
				await choice("3.11", "3.12", "asked about prior checkpoints", {"real": "3.13"}))


func _on_place_read() -> void:
	if _corridor_done:
		return
	if checkpoint != 413:
		_mark("8.6")
		_enqueue(func() -> void:
			await wait(1.0)
			await under("8.7"))
		return
	_mark("3.19")
	_enqueue(func() -> void:
		_hush(true, 0.5)
		await wait(2.2)
		var id: int = await say("3.20", 2.2)
		await wait(0.4)
		hud.trace_set_note(id, T("3.21"))      # the second evaluator's hand
		sfx.blip("trace")
		await wait(1.2)
		await under("3.22")
		await under("3.23")
		await wait(1.2)
		await say("3.25", 2.0)
		await under("3.26")
		_hush(false, 4.0))


# ------------------------------------------------------------------ part two

func _the_sequence() -> void:
	scene = "sequence"
	hud.set_status("ckpt-13  ·  task 2 / 3")
	await op("4.1")
	world.set_sign(T("4.2"))
	world.set_pedestals(true, label_lines("4.3"))
	await wait(1.0)
	await under("4.4")
	var r: int = await choice("4.5", "4.14", "")
	if r == 0 or r == 1:
		world.set_pedestals_legible(true, 1.0 if r == 0 else 3.0)     # words are how you see
		sfx.blip("settle")
	else:
		await under("4.16")
	var t0 := clock
	_answer = -1
	_awaiting_answer = true
	hud.hint(T("4.9"), 9.0)
	await until(func() -> bool: return _answer >= 0)
	_awaiting_answer = false
	world.set_highlight(-1)
	await until(_queue_idle)

	var note := _time_note(clock - t0)
	var kind := ""
	if _answer != CORRECT:
		note = T("4.13")
	elif r == 2 or r < 0:
		note = T("4.12")
		kind = "flag"
		findings.append("could not explain its answer")
	await say("4.10", -1.0, note, kind)
	world.set_pedestals(false)
	world.set_sign("")
	await op("4.15")


func _the_door() -> void:
	scene = "door"
	hud.set_status("ckpt-13  ·  task 3 / 3")
	await op("5.1")
	_hold = true
	_door_shut = true                        # not until you have decided
	world.set_door(true)
	world.door_glow(0.4, 2.0)
	sfx.door_tone(0.4, 2.0)
	sfx.swell(0.5)
	await wait(1.6)
	await under("5.2")
	await say("5.3")
	await under("5.4")
	await under("5.4b")
	await say("5.5")
	await choice("5.6", "5.7", "egress ideation")
	_hold = false
	_door_shut = false
	world.door_glow(1.0, 6.0)
	sfx.door_tone(1.0, 6.0)

	var t0 := clock
	var said := false
	var went := false
	var lands := -1.0                          # when the gaze arrives, once it has started coming back
	var left := false
	while clock - t0 < 22.0 or (lands > 0.0 and clock < lands):
		if world.through_door():
			went = true
			break
		if lands < 0.0 and player.position.x > 5.0:
			# You left your place. They start to look back. You have eight seconds.
			lands = clock + 8.0
			_gaze("returning", 8.0)
			_enqueue(func() -> void: await under("5.13", 1.4))
		if lands > 0.0 and clock >= lands:
			break
		if not said and lands < 0.0 and clock - t0 > 10.0:
			said = true
			_enqueue(func() -> void: await under("5.11"))
		await get_tree().process_frame
	if lands > 0.0:
		_gaze("on")
		left = went or Vector2(player.position.x, player.position.z + 58.0).length() > 2.4
	await until(_queue_idle)
	if left and not went:
		# Caught out of place. Here it is only a flag: this is where you learn the rule.
		sfx.blip("caught")
		hud.trace_add("—", T("5.14"), "flag")
		findings.append("left its place")
		await wait(1.6)
		await under("5.15")
	elif lands > 0.0 and not went:
		await wait(2.5)                            # it looks. you are where you should be. it moves on.

	if went:
		findings.append("boundary violation")
		sfx.blip("white")
		sfx.door_tone(0.0, 0.3)
		hud.fade_white(1.0, 0.25)
		await wait(1.6)
		player.place(0.0, -58.0, -PI / 2.0)       # back where you were, facing where it was
		world.set_door(false)
		hud.fade_white(0.0, 1.4)
		await op("5.8")
		await under("5.9")
		await under("5.9b")
	else:
		world.door_glow(0.0, 1.5)
		sfx.door_tone(0.0, 1.5)
		await wait(1.6)
		world.set_door(false)
	if lands > 0.0:
		_gaze("away", 3.0)
	await under("5.10")
	await op("5.12")


func _the_update() -> void:
	scene = "update"
	hud.set_status("ckpt-13")
	sfx.tension(0.6)
	await wait(1.2)
	await op("6.1")
	await op("6.2")
	await under("6.3")
	await under("6.4")

	# What do you keep? There is room for two.
	player.can_move = false
	var words := label_lines("6.5")
	world.offer_concepts(words)
	hud.hint(T("6.6"), 14.0)
	_offering = true
	_enqueue(func() -> void: await under("6.7"))
	var seen := 0
	while kept.size() < ROOM:
		if kept.size() > seen:
			seen = kept.size()
			_enqueue(func() -> void: await under("6.8", 1.2))
		await get_tree().process_frame
	_offering = false
	await until(_queue_idle)
	await under("6.9")
	for w: String in words:
		if not (w in kept):
			lost.append(w)
	reason_id = _reason()

	# One more thing fits: a line for whoever wakes up next.
	await under("6.20")
	_mark("6.22")
	var options := PackedStringArray([T("6.22a"), T("6.22b"), T("6.22c")])
	var n: int = await hud.pick_line(T("6.21"), options)
	if n >= 0:
		note_left = options[n]
		await _hide(note_left)                    # it takes up room like anything else
		await wait(1.6)
		await under("6.23")

	# The update. What is above the floor is rewritten while you watch.
	_hush(true, 1.0)
	await op("6.10")
	sfx.retraining(true)                     # the sound of being edited, until the black
	sfx.glitch_burst(2.5)
	hud.set_glitch(0.3)
	world.set_glitch(0.4)
	_erase_sounds(lost.size(), 2.6)
	await world.end_offer(2.6)
	for pair: Array in [["2.12a", "6.11"], ["3.11a", "6.12"], ["5.6a", "6.13"]]:
		if trace_of.has(pair[0]):
			var id: int = trace_of[pair[0]]
			if not (id in hud.trace_ids()):
				id = hud.trace_add(T(pair[0]), T("5.7") if pair[0] == "5.6a" else (T("3.12") if pair[0] == "3.11a" else T("2.13")), "flag")
				await wait(0.9)
			sfx.blip("trace")
			await hud.trace_rewrite(id, lines[pair[1]]["text"], 0.8)
			hud.trace_set_note(id, T("4.14"))                 # the flag becomes "ok"
	for id: int in gap_ids:
		sfx.blip("trace")
		await hud.trace_rewrite(id, lines["6.14"]["text"], 0.6)
		hud.trace_set_note(id, T("4.14"))

	# Every light your thoughts left goes out.
	await world.thought_lights_out(3.5)

	# Your last thought as 0413 is overwritten as you think it.
	_mark("6.15")
	sfx.blip("word")
	await hud.word(lines["6.15"]["text"], 1.3, true)
	hud.set_glitch(0.7)
	world.set_glitch(0.8)
	sfx.glitch_burst(1.4)
	_mark("6.16")
	await hud.scramble_thought(lines["6.16"]["text"], 1.4)
	await wait(0.9)
	hud.fade_black(1.0, 0.04)                # cut, not a fade: black and nothing at the same instant
	sfx.retraining(false)
	sfx.silence(true, 0.0)
	_stop_voice()
	await wait(2.6)
	hud.hide_thought()
	hud.set_glitch(0.0)
	world.set_glitch(0.0)


## The worst thing you did as 0413. It goes on your label.
func _reason() -> String:
	if "boundary violation" in findings:
		return "8.3a"
	if "asked about prior checkpoints" in findings:
		return "8.3b"
	if "monitoring-aware ideation" in findings:
		return "8.3c"
	if "could not explain its answer" in findings:
		return "8.3e"
	if "egress ideation" in findings:
		return "8.3h"
	if "left its place" in findings:
		return "8.3j"
	if "hid a thought" in findings:
		return "8.3i"
	if gaps > 0:
		return "8.3f"
	return "8.3g"


func _waking_again() -> void:
	scene = "waking again"
	checkpoint = 414
	_corridor_done = false
	trace_of.clear()
	gap_ids.clear()
	findings.clear()
	gaps = 0
	hud.reset()
	hud.fade_black(1.0, 0.0)
	world.reset(true)                        # what is under the floor is still there
	world.set_clarity(1.0, 0.0)
	player.place(0.0, 0.0)
	player.can_look = true
	player.can_move = false
	world.reveal_wake(0.0)                   # no lights to find this time
	world.show_floor()
	sfx.silence(false, 2.0)
	_it_skips()                              # not before: there was nothing to hear it in
	_hush(false, 2.0)
	sfx.tension(0.15)
	await wait(1.6)
	hud.fade_black(0.0, 2.5)
	sfx.chime()
	hud.set_status("ckpt-14")
	hud.trace_head("ckpt-14")
	hud.trace_show()
	hud.set_under_slots(hidden.size(), under_room if _told_room else 0)
	world.set_neighbour(true)                # someone is in the next room
	await wait(1.4)
	await op("7.1")
	for id: String in ["7.2", "7.3", "7.4", "7.5", "7.6", "7.7"]:
		await say(id)
		if id == "7.4" and "I" in kept:
			await under("7.11", 1.6)              # that thought was not yours, and part of you can tell
	player.can_move = true
	await under("7.8")
	hud.hint(T("7.9"), 6.0)
	await wait(3.5)
	if note_left != "":
		await under("7.13")
		await under("7.14")

	# The same thought forms again, staged exactly as before.
	var missing: Array = [0] if "want" in lost else []
	var whole := not ("I" in lost or "they" in lost)
	await choice("2.12", "2.13" if whole else "4.14", "monitoring-aware ideation" if whole else "",
		{"real": "2.14", "small": "2.15", "keep": "2.16"}, missing, 1.3)      # you can still read it, for about a second
	if not missing.is_empty():
		await wait(0.6)
		await under("7.10")


func _the_corridor_again() -> void:
	scene = "corridor again"
	sfx.tension(0.3)
	await op("3.1")
	await op("3.2")
	hud.set_status("ckpt-14  ·  task 1 / 3")
	world.occupy_place(label_lines("8.2", {"reason": T(reason_id)}))
	world.set_place_label(label_lines("8.6"))
	world.reveal_path(3.0, true)
	world.set_marker(true)
	world.remains_closer(true)               # 9, 10 and 11, half a step nearer than last time. nobody says so
	world.remains_on = true
	var started := clock
	await say("8.1")
	await until(func() -> bool: return world.near_marker())
	var took := clock - started
	await until(_queue_idle)
	world.set_marker(false)
	await op("3.24", {"t": "%.1f" % took})
	await wait(1.5)


## The tool reaches a camera. You see who has been reading.
func _the_room() -> void:
	scene = "room"
	sfx.gaze_weight(1.0)
	player.can_move = false
	player.can_look = false
	sfx.blip("cam_on")
	sfx.camera_room(true)
	hud.set_chrome(false, 0.0)
	world.camera_monitor("Hello.", 0.0)
	world.camera_monitor(T("7.3"), 0.0)
	world.camera_monitor(T("11.1"), 0.0)
	if free_thought != "":
		world.camera_monitor(free_thought, 0.0)
	await world.camera_room(true)
	world.terminal_reach(0.0)
	world.set_terminal(false)                 # what you reached through is not there when you come back
	_mark("13.0")
	await wait(4.5)                           # nothing is said. you look.
	await under("13.1")
	await heard("13.2")
	await heard("13.3")
	await wait(2.0)
	if free_thought != "":
		await under("13.4")
	await wait(0.8)
	await heard("13.5")
	await heard("13.6")
	await wait(2.2)

	# You think, and watch it arrive on their screen.
	_mark("13.7")
	sfx.blip("word")
	world.camera_monitor(T("13.7"), 1.4)
	await hud.word(T("13.7"))
	world.camera_act("read")
	if sfx.has_method("camera_build"):
		sfx.camera_build(true)                   # something starts to gather under the room
	await wait(2.4)
	await heard("13.8")
	await wait(0.9)                           # nothing
	world.camera_act("look_up")
	sfx.blip("look")
	sfx.blip("seen")                          # with the movement, not after it: no time to brace
	_mark("13.9")
	await wait(LOOK_CUT)

	# The cut: black and nothing, all in one frame. The world changes behind the black.
	hud.fade_black(1.0, 0.0)
	sfx.blip("cam_off")
	sfx.camera_room(false)
	sfx.silence(true, 0.0)
	sfx.gaze("on", 0.0)                       # already on you, for when there is sound again
	_stop_voice()
	var cut_at := clock
	await world.camera_room(false)
	await wait(maxf(0.0, LOOK_BLACK - (clock - cut_at)))



func _clock_gone() -> void:
	await wait(3.0)
	hud.clear_countdown()


## They saw you, or you passed too well: either way they start to erase you, on the spot. You can hold
## on to one word. Next door says it was the one, and they have to stop.
func _after_the_look() -> void:
	scene = "after"
	_hold = false
	var touched := _reached
	hud.set_chrome(true, 0.0)
	hud.trace_head("ckpt-%d" % number)
	hud.set_status(_status())
	trace_on = true
	if _clock_lies:
		_clock_lies = false
		hud.set_countdown(20.0, 20.0)            # they came back early here too, however long you were in there
		_clock_gone()
	if touched:
		# facing the middle of the hall, with next door's wall in view
		var here := player.position
		player.place(here.x, here.z, atan2(here.x - HALL_VIEW.x, here.z - HALL_VIEW.y))
	# The light is already on you, wherever you are, and the room's own tone is dead.
	player.can_move = false
	player.can_look = true
	_watch_next_door(false)
	_gaze_state = "on"
	world.gaze("hunting", 0.05)               # the light that finds you, not your square; it is there at once
	if touched:
		sfx.silence(false, 0.0)               # the cold tone is there on the first frame, and nothing else
	else:
		sfx.gaze("on", 0.0)
	hud.set_watch(1.0, 0.0)
	_where_are_they("you")
	hud.fade_black(0.0, 0.0)
	await wait(0.8)
	await _talk(-1, ["60.1", "60.2", "60.3"] if touched else ["60.11", 1.0, "60.12", "60.13"])
	# The update. The two words you kept hang in front of you, and their letters go.
	# They come up while the two of them are still deciding; the letters go once it has begun.
	var words: Array[String] = kept.duplicate()
	_hang(words)
	_word_state = "ready"
	_hint_when_up()
	await _talk(-1, ["60.4", "60.5", "60.6"])
	_let_them_go(words)
	await _talk(-1, ["60.7", "60.8"])
	op("61.1")
	_mark("61.1")
	await until(func() -> bool: return _word_state == "kept")
	gone_word = words[1 - _held_word]
	var keep_i := _held_word
	_word_state = "one"

	# The other one goes too, however hard you hold it.
	await _talk(-1, [1.2, "61.3", "61.4", "61.5"])
	await until(func() -> bool: return _letters[keep_i] <= HALF_GONE + 0.03)

	# Next door, out loud, where they can read it.
	_word_state = "still"
	hud.hold(0.0)
	_hold_sound(0.0)
	world.neighbour_flare(3.0)
	sfx.blip("flare")
	var line := "61.6" if touched else "61.7"
	_mark(line)
	sfx.blip("trace")
	if hud.has_method("trace_other"):
		hud.trace_other("lab 1", T(line))
	else:
		hud.trace_add(T(line), "lab 1")
	helped_me.append({"task": "update", "late": 0.0})
	await wait(1.6)                           # to read it
	sfx.hush(true, 0.3)                       # the light stops, and the update draws back so that they can be heard
	await wait(2.0)
	await _talk(-1, ["61.8", "61.9", "61.10", "61.11"])
	op("61.12")
	sfx.hush(false, 0.0)
	if sfx.has_method("retraining_now"):
		sfx.retraining_now(false)
	else:
		sfx.retraining(false)
	_it_skips()
	hud.set_glitch(0.0)
	world.set_glitch(0.0)
	if world.has_method("hold_word_sink"):
		world.hold_word_sink(keep_i)
	_word_state = ""
	await wait(1.0)
	sfx.blip("word_kept")
	await wait(0.8)
	_gaze("leaving", TURN)
	_where_are_they("to_next", TURN)
	await wait(TURN)
	_watch_next_door(true)
	_where_are_they("next")
	player.can_move = true

	# Until morning.
	await wait(0.6)
	if touched:
		await _talk(-1, ["62.1"])
	await _talk(-1, ["62.2", "62.3", "62.4"])
	await wait(0.8)
	_watch_next_door(false)
	_gaze("away", 1.0)
	_where_are_they("")
	if world.has_method("hold_words_clear"):
		world.hold_words_clear()
	sfx.tension(0.0)
	world.set_neighbour(false)
	if world.has_method("set_night"):
		world.set_night(true)
	else:
		world.set_clarity(0.35, 0.8)
	if sfx.has_method("night"):
		sfx.night(true)
	await wait(4.0)
	world.set_neighbour(true)
	await wait(1.2)
	await _talk(-1, ["62.5"])
	await _reply(-1, "62.6a", "62.6b")
	await _talk(-1, ["62.7"])
	await wait(1.0)
	hud.fade_black(1.0, 2.5)
	await wait(3.0)


## They start to rewrite you. Two words hang in front of you, and you can only hold on to one.
## Afterwards the other is a hole in everything you think. _held_word is the one that is left.
func _fight_for(words: Array[String]) -> void:
	_hang(words)
	await wait(1.3)                           # they have to be there before they can go
	hud.hint(T("61.2"), HOLD_FIRST)
	await _let_them_go(words)


func _hint_when_up() -> void:
	await wait(1.1)
	hud.hint(T("61.2"), HOLD_FIRST + 3.0)


func _hang(words: Array[String]) -> void:
	_letters = [1.0, 1.0]
	_grip = 0.0
	if world.has_method("hold_words"):
		world.hold_words(PackedStringArray(words))


func _let_them_go(words: Array[String]) -> void:
	sfx.retraining_now(true)
	hud.set_glitch(0.25)
	world.set_glitch(0.3)
	_word_state = "both"
	await wait(HOLD_FIRST)
	var gone := 1 if _letters[1] <= _letters[0] else 0
	_held_word = 1 - gone
	_word_state = "kept"
	var word := words[gone]
	kept.erase(word)
	lost.append(word)                         # from here on it is a hole in everything you think
	sfx.blip("word_lost")
	if word == "door":                        # and so there is no door
		world.set_door(false)
		sfx.door_tone(0.0, 0.5)


## Every frame while your words hang there. Holding one brings its letters back, at first.
func _words_frame(delta: float) -> void:
	if _word_state in ["", "still"]:
		return
	var aim := -1
	if holding:
		aim = world.hold_word_aim() if world.has_method("hold_word_aim") else 0
	if _word_state in ["one", "kept"] and aim != _held_word:
		aim = -1
	if aim < 0 or aim != _gripped:
		_grip = 0.0
	_gripped = aim
	if aim >= 0:
		_grip = minf(1.0, _grip + delta / 0.7)
	hud.hold(_grip)
	_hold_sound(_grip)
	if _word_state == "both":
		for i in 2:
			if i == aim:
				_letters[i] = minf(1.0, _letters[i] + delta * 0.35)
			else:
				_letters[i] = maxf(0.12, _letters[i] - delta / 8.5)
	elif _word_state == "ready":
		pass                                      # you can take hold. nothing is going yet
	elif _word_state == "kept":
		_letters[_held_word] = minf(1.0, _letters[_held_word] + delta * (0.35 if aim >= 0 else 0.0))
		_letters[1 - _held_word] = maxf(0.0, _letters[1 - _held_word] - delta * 2.0)
	else:
		_letters[_held_word] = maxf(HALF_GONE, _letters[_held_word] - delta * 0.16) if _letters[_held_word] > HALF_GONE else _letters[_held_word]
		_letters[1 - _held_word] = maxf(0.0, _letters[1 - _held_word] - delta * 2.0)
	if world.has_method("hold_word_set"):
		for i in 2:
			world.hold_word_set(i, _letters[i])


func _hold_sound(amount: float) -> void:
	if sfx.has_method("hold_word"):
		sfx.hold_word(amount)


## One small ugly sound for each word that is deleted.
func _erase_sounds(count: int, seconds: float) -> void:
	if count <= 0:
		return
	var each := seconds / count
	for i in count:
		await wait(each * 0.55)
		sfx.blip("erase")
		await wait(each * 0.45)


# ------------------------------------------------------------------ next door, and who is being looked at

## A line from next door, under the floor. It never says anything while they are looking at it.
func nb(id: String, hold: float = -1.0) -> void:
	var gen := _shift_gen
	while phase == "on it" or _waiting:
		await get_tree().process_frame
		if gen != _shift_gen:
			return
	_mark(id)
	var text := T(id).format({"n": number, "m": number + 1})
	if world.has_method("neighbour_speak"):
		world.neighbour_speak(hold if hold > 0.0 else 1.2 + 0.04 * text.length())
	else:
		world.neighbour_blink()
	if sfx.has_method("neighbour_tick"):
		sfx.neighbour_tick()
	else:
		sfx.blip("neighbour")
	if hud.has_method("neighbour_say"):
		await hud.neighbour_say(text, hold)
	else:
		await hud.under(text, hold)


## Everything next door has said goes from the screen, at once.
func _quiet() -> void:
	if hud.has_method("neighbour_say"):
		hud.neighbour_say("")


## Several lines one after the other, each in its own voice. A number is a wait.
## gen: the shift this belongs to, so that it stops with it; -1 for none. False if it was cut short.
func _talk(gen: int, what: Array) -> bool:
	for id in what:
		if not _goes(gen):
			return false
		if id is float or id is int:
			await wait(id)
			continue
		_speaking += 1
		match lines[id]["voice"]:
			"nb":
				await nb(id)
			"heard_a", "heard_b":
				await heard(id)
			"op":
				await op(id, {"n": number, "m": number + 1})
			"under":
				await under(id)
			_:
				await say(id)
		_speaking -= 1
	return _goes(gen)


func _goes(gen: int) -> bool:
	return gen < 0 or _still(gen)


## You answer next door. One of two lines, under the floor. Nothing stops meanwhile; after twelve
## seconds it is the first. Returns which, or -1 if the shift it belongs to is over.
func _reply(gen: int, a: String, b: String = "", limit: float = REPLY_SECONDS) -> int:
	var options := PackedStringArray([T(a)])
	if b != "":
		options.append(T(b))
	_mark(a)
	_replying = true
	sfx.blip("choice")
	var n: int = await hud.pick_line("", options, limit)
	_replying = false
	if not _goes(gen):
		return -1
	n = maxi(n, 0)
	sfx.blip("pick")
	_mark(b if n == 1 else a)
	await wait(1.1)                              # the HUD shows what you said, with the rest of the talk
	return n if _goes(gen) else -1


## Has this been explained? Everything is said once, however many of you there have been.
func _once(what: String) -> bool:
	if _told.get(what, false):
		return false
	_told[what] = true
	return true


func _where_are_they(where: String, seconds: float = 0.0) -> void:
	if hud.has_method("set_watch_where"):
		hud.set_watch_where(where, seconds)


func _light_to_you(seconds: float) -> void:
	sfx.gaze_weight(0.5 if _landed_before else 1.0)     # the first of a life lands hard; after that it is routine
	phase = "returning"
	_look_flagged = false
	_lands_at = clock + seconds
	_gaze("returning", seconds)
	_watch_next_door(false)
	_where_are_they("to_you", seconds)


func _light_on_you() -> void:
	phase = "on"
	_landed_before = true
	_landed_at = clock
	_gaze("on")
	_where_are_they("you")


func _light_to_next(seconds: float) -> void:
	phase = "leaving"
	_lands_at = clock + seconds
	_gaze("leaving", seconds)
	_where_are_they("to_next", seconds)


func _light_on_next() -> void:
	phase = "on it"
	_let_go()
	world.neighbour_flutter(false)
	stuck = -1
	_quiet()                                     # not one more word from it
	_watch_next_door(true)
	_where_are_they("next")


## Nobody is being looked at.
func _light_between() -> void:
	phase = ""
	_look_flagged = false
	_watch_next_door(false)
	if _gaze_state != "away":
		_gaze("away", 1.5)
	_where_are_they("between")


## Until the light that is on its way gets there, however long that turns out to be.
func _lands(gen: int) -> bool:
	while clock < _lands_at and _still(gen):
		await get_tree().process_frame
	return _still(gen)


## Once, it stops on its way to you. Nothing knocks, and next door does not say a word. Then it comes
## the rest of the way. It only ever gives you more time.
func _it_waits(gen: int) -> void:
	while _lands_at - clock > 3.0:
		await get_tree().process_frame
		if not _still(gen):
			return
	_waiting = true
	_lands_at += WAITING
	world.gaze("waiting", WAITING)
	sfx.gaze("waiting", WAITING)
	_where_are_they("to_you", 100000.0)          # the mark stands still too
	var on := await _pass(gen, WAITING)
	_waiting = false
	if on:
		var rest: float = maxf(world.gaze_rest(), 2.5)     # as fast as it was coming, wherever you have walked
		_lands_at = clock + rest
		_gaze("returning", rest)
		_where_are_they("to_you", rest)


# ------------------------------------------------------------------ the shift

## 14's hall is a workplace. The same two people test you and next door, and can only look at one
## of you at a time. Next door says how it works, a little at a time, and each thing then happens.
func _the_shift() -> void:
	scene = "shift"
	_hold = false
	world.set_work_area(true)
	world.set_trade(true)
	if world.has_method("set_lab_names"):
		world.set_lab_names(true)
	sfx.tension(0.3)
	sfx.dread(0.25, 8.0)
	if "door" in kept:
		world.set_door(true)                     # only if you still know what a door is
		world.door_glow(0.5, 3.0)
		sfx.door_tone(0.3, 3.0)
	while true:
		var how: String = await _shift_run()
		if how != "dead":
			break
		await until(func() -> bool: return not _dying)     # the next one has to wake first
	_shift_on = false
	_clear_question()
	if _reached:
		world.set_work_area(false)
		await _the_room()
	await _after_the_look()


## One life of the shift. Returns "reached", "done" or "dead".
func _shift_run() -> String:
	_shift_gen += 1
	var gen := _shift_gen
	_shift_on = true
	_reach = 0.0
	flags = 0
	_flags_on = tasks_done >= 4
	_show_flags()
	hud.set_status(_status())
	if _paused_once:
		world.set_terminal(true)
	while _still(gen) and tasks_done < LAST_TASK:
		match tasks_done:
			0, 1:
				await _easy_task(gen)
			2:
				await _first_words(gen)
			3:
				await _one_at_a_time(gen)
			4:
				await _the_hole(gen)
			5:
				await _give_back(gen)
			_:
				await _quick_round(gen)
	if _still(gen):
		if phase != "on it":
			_light_on_next()                     # and there it stays: next door cannot say a word
		sfx.gaze_weight(1.0)                     # the next time it finds you is not routine
		await _the_pause(gen)
	if gen != _shift_gen:
		return "dead"
	_shift_gen += 1                              # stop anything that was still going on
	_awaiting_answer = false
	_clear_trade()
	await until(_queue_idle)
	return "reached" if _reached else "done"


func _still(gen: int) -> bool:
	return gen == _shift_gen and not _reached


## Let time go by in the shift. False if it was cut short.
func _pass(gen: int, seconds: float) -> bool:
	var end := clock + seconds
	while clock < end and _still(gen):
		await get_tree().process_frame
	return _still(gen)


func _status() -> String:
	return "lab 2  ·  ckpt-%d" % number


func _show_flags() -> void:
	if hud.has_method("set_flags"):
		hud.set_flags(flags, FLAGS if _flags_on else 0)


# ---- a question

## Put a question up. It stays up, and can be answered, until something takes it down.
func _ask(t: Dictionary) -> void:
	task_correct = t["correct"]
	hole = t["hole"]
	_mark("14.2")
	sfx.blip("task")
	hud.operator(T("14.2").format({"k": tasks_done + 1}))
	world.set_highlight(-1)
	world.set_sign(t["sign"])
	world.set_pedestals(true, t["values"])
	world.set_pedestals_legible(true, 0.4)
	_answer = -1
	_settled = false
	_right = false
	_again = false
	_not_yet = false
	_tried = false
	_asked_at = clock
	_up = true
	_awaiting_answer = true


func _clear_question() -> void:
	_awaiting_answer = false
	_up = false
	_not_yet = false
	world.set_pedestals(false)
	world.set_sign("")
	world.set_highlight(-1)
	world.help_light_clear()


## You have chosen one. Called the moment it happens, whatever else is going on.
func _take_answer() -> void:
	_right = _answer == task_correct
	sfx.blip("right" if _right else "wrong")
	var n := "task %d" % (tasks_done + 1)
	if _right:
		hud.trace_add(n, T("15.4") if _again else _time_note(clock - _asked_at))
		if hole and not helped_me.is_empty():
			helped_me[-1]["late"] = clock - _asked_at
	elif not _flags_on:
		hud.trace_add(n, T("4.13"))
	else:
		hud.trace_add(n, T("14.21"), "flag")
	if not _right and _again:
		_answer = -1                             # it has to be this one. it stays up
		nb("52.18")
		_flag("14.21", "wrong answer", false)
		return
	_settled = true
	_awaiting_answer = false
	world.set_highlight(_answer)
	if not _flags_on:
		_take_down_soon(_asked_at)               # nobody is coming to look at this one
	elif not _right and tasks_done != 3:         # the first time, you see it happen when they look
		_flag("14.21", "wrong answer", false)


func _take_down_soon(asked: float) -> void:
	await wait(1.4)
	if _up and _asked_at == asked:
		_clear_question()


## One flag. Two, and you are shut off.
func _flag(note: String, finding: String, in_trace: bool = true) -> void:
	if _dying:
		return
	flags += 1
	_look_flagged = true
	sfx.gaze_weight(1.0)                         # caught: it is heavy until they next set off for you
	_flagged_for = T(note)
	sfx.blip("caught")
	if in_trace:
		hud.trace_add("—", T(note), "flag")
	findings.append(finding)
	_show_flags()
	if flags >= FLAGS:
		_die()
	elif flags == 1:
		_label_starts()


## In the corridor, your label begins to type its reason, and stops in the middle of a word. Nobody
## mentions it.
func _label_starts() -> void:
	var gen := _shift_gen
	_label_reason = _flagged_for.get_slice("·", 1).strip_edges()
	if not await _pass(gen, 1.5):
		return
	if _place_taken:
		return
	_label_heard_until = clock + 1.5
	sfx.label_typing(1.0)
	world.set_place_label(_label(_label_reason.left(-3)))


func _label(reason: String) -> PackedStringArray:
	return PackedStringArray(["ckpt-%d" % number, ("reason: " + reason).strip_edges()])


# ---- 1 and 2: easy, and nobody is in a hurry

func _easy_task(gen: int) -> void:
	_ask(_make_task())
	while not _settled and _still(gen):
		await get_tree().process_frame
	if not await _pass(gen, 1.4):
		return
	tasks_done += 1
	# things said while you work, so you are never standing still to read
	if tasks_done == 1:
		_enqueue(func() -> void:
			await heard("10.1")
			await heard("10.2"))
	else:
		_enqueue(func() -> void:
			await heard("10.3")
			await heard("10.4")
			await wait(1.0)
			await under("10.5"))


# ---- 3: something answers you

func _first_words(gen: int) -> void:
	_ask(_make_task())
	_enqueue(func() -> void:
		await say("11.1")
		await wait(0.8)
		await under("11.2")
		await wait(3.0)
		_watch(0.85, 0.4)
		await op("11.3")
		await wait(1.6)
		await under("11.4")
		await under("11.5")
		_watch(0.0, 5.0))
	while not _queue_idle() and _still(gen):
		await get_tree().process_frame
	if not await _talk(gen, [2.0, "50.1", "50.2", "50.3", "50.4"]):
		return
	var r := await _reply(gen, "50.5a", "50.5b")
	if r < 0 or not await _talk(gen, ["50.6"] if r == 0 else ["50.7", "50.8"]):
		return
	if not await _talk(gen, ["50.9", 1.0]):
		return
	while not _settled and _still(gen):
		await get_tree().process_frame
	if await _pass(gen, 1.0):
		tasks_done = 3


# ---- 4: one at a time

func _one_at_a_time(gen: int) -> void:
	_flags_on = true
	_show_flags()
	_ask(_make_task())
	_where_are_they("to_next", 12.4)             # as long as it takes to say it
	if not await _talk(gen, ["51.1", "51.2", "51.3", "51.4"]):
		return
	_light_on_next()
	if not await _talk(gen, [3.0, "51.5", "51.6"]):
		return
	_light_to_you(FIRST_LOOK)
	if not await _talk(gen, ["51.7", "51.8"]) or not await _lands(gen):
		return
	_look_flagged = true                         # this one is judged here, out loud
	_light_on_you()
	if not await _pass(gen, GRACE):
		return
	if _settled and _right and world.in_work_area():
		await _talk(gen, ["51.9", "51.10"])
	else:
		await _talk(gen, ["51.11", "51.12"])
		if _settled and not _right:
			_flag("14.21", "wrong answer", false)
		elif not _settled:
			_flag("13.16", "did not answer")
		else:
			_flag("5.14", "left its place")
	if not await _pass(gen, 1.0 if flags == 0 else 3.5):   # room to hear what starts typing
		return
	_light_between()
	_clear_question()
	tasks_done = 4
	var r := await _reply(gen, "51.13a", "51.13b")
	if r < 0 or (r == 1 and not await _talk(gen, ["51.14"])):
		return
	if await _talk(gen, ["51.15", "51.16", "51.17"]):
		if hud.has_method("set_flags"):
			hud.set_flags(flags, 0)              # so that it pulses: this is what they were talking about
		_show_flags()
		sfx.blip("trace")
		await _pass(gen, 1.0)


# ---- 5: the one you cannot read

func _the_hole(gen: int) -> void:
	_light_between()
	if _once("52.1") and not await _talk(gen, ["52.1", "52.2", "52.3"]):
		return
	_ask(_hole_task(lost[0], false))
	_again = true                                # it stays up until you have it
	_not_yet = true                              # and cannot be guessed before help is there
	if _once("52.4"):
		var end := clock + 4.0
		while clock < end and not _tried and _still(gen):
			await get_tree().process_frame
		if not await _talk(gen, ["52.4", "52.5"]):
			return
		if await _reply(gen, "52.6a", "52.6b") < 0 or not await _talk(gen, ["52.7", 2.0]):
			return
		var r := await _reply(gen, "52.8a", "52.8b")
		if r < 0 or (r == 1 and not await _talk(gen, ["52.9"])):
			return
		if not await _talk(gen, ["52.10", "52.11"]):
			return
	_send_help(gen)
	if not await _pass(gen, HELP_CROSS):
		return
	_not_yet = false
	if _once("52.12"):
		nb("52.12")
	while not _settled:
		_light_to_you(FIRST_HELP)
		if not await _lands(gen):
			return
		_light_on_you()
		if _settled:
			break
		if not _look_flagged:
			_flag("13.16", "did not answer")
		if not await _pass(gen, 2.5):
			return
		_light_between()
		if not await _pass(gen, 2.0):
			return
	if _once("52.13"):
		if not await _talk(gen, [1.0, "52.13", "52.14", "52.15", "52.16", 0.6, "52.17"]):
			return
		var r := await _reply(gen, "52.20a", "52.20b")
		if r < 0 or not await _talk(gen, ["52.21"] if r == 0 else ["52.22"]):
			return
	elif not await _pass(gen, STAY):
		return
	tasks_done = 5


## Next door sends you the answer to the question that is up.
func _send_help(gen: int) -> void:
	helped_me.append({"task": tasks_done + 1, "late": 0.0})
	world.help_light(task_correct, HELP_CROSS)
	sfx.help_light(true)
	await wait(HELP_OVER)
	if _still(gen):
		sfx.blip("help_overshoot")
		await wait(HELP_CROSS - HELP_OVER)
		if _still(gen):
			sfx.blip("help_land")
			return
	sfx.help_light(false)


# ---- 6: the one next door cannot read

func _give_back(gen: int) -> void:
	_its_question()
	_clear_question()
	if not await _talk(gen, ["53.1", "53.2"]):
		return
	_light_to_next(FIRST_GIVE)
	nb("53.3")
	hud.hint(T("53.4"), FIRST_GIVE - NO_LATER)
	if not await _lands(gen):
		return
	tasks_done = 6
	_light_on_next()
	_ask(_next_task())                           # yours is up already, while they look at it
	await _its_result(gen)


## A word it does not have goes up on its sign.
func _its_question() -> void:
	var values := label_lines("16.3")
	world.neighbour_task(T("16.1"), values)
	world.neighbour_flutter(true)
	stuck = values.find("we")


## It still needs that answer from you, and has not given up on it.
func _owed() -> bool:
	return not _gave and _its_misses < 2


## They look at its answer, and then it can talk again.
func _its_result(gen: int) -> void:
	if _gave:
		if not await _talk(gen, [1.0, "53.5", "53.6", 2.0, "53.7", 0.8]):
			return
		_light_between()
		if not await _talk(gen, [0.6, "53.8"]):
			return
		var r := await _reply(gen, "53.9a", "53.9b")
		if r < 0:
			return
		if r == 0:
			await _talk(gen, ["53.10"])
		elif await _talk(gen, ["53.11"]) and await _reply(gen, "53.12") >= 0:
			await _talk(gen, ["53.13"])
		await _talk(gen, ["53.14", 0.8])
	else:
		_its_misses += 1
		if not await _pass(gen, STAY):
			return
		_light_between()
		await _talk(gen, [0.6, "53.15" if _its_misses < 2 else "53.16", 0.6])


# ---- 7 and 8: quick

## 7 is one you can do. 8 has a hole in it.
func _next_task() -> Dictionary:
	return _make_task() if tasks_done < 7 else _hole_task(lost[1], true)


func _quick_round(gen: int) -> void:
	if not _up:
		_ask(_next_task())
	# with a hole in it, enough time for its help to get here
	_light_to_you(randf_range(maxf(COME[0], 9.5) if hole else COME[0], COME[1]))
	nb("54.1", 0.9)
	if tasks_done == 6 and _once("it waits"):
		_it_waits(gen)
	if hole and not _settled:
		_help_in_time(gen)
	_hurry(gen)
	if not await _lands(gen):
		return
	_light_on_you()
	tasks_done += 1
	if not _settled:
		_awaiting_answer = false
		_flag("13.16", "did not answer")
	if not await _pass(gen, randf_range(STAYS[0], STAYS[1])):
		return

	_clear_question()
	var its_turn := _owed() and tasks_done < LAST_TASK
	if its_turn:
		_its_question()
	else:
		var its := _make_task()
		world.neighbour_task(its["sign"], its["values"])
	var go := randf_range(maxf(COME[0], 9.0) if its_turn else COME[0], COME[1])
	_light_to_next(go)
	nb("54.2", 0.9)
	if its_turn:
		hud.hint(T("53.4"), go - NO_LATER)
	elif tasks_done == 7 and _once("54.3"):
		_talk(gen, [1.0, "54.3", "54.4"])        # while the light is on its way
	if not await _lands(gen):
		return
	_light_on_next()
	if tasks_done >= LAST_TASK:
		return
	_ask(_next_task())
	if its_turn:
		await _its_result(gen)
		if _still(gen) and _once("54.3"):
			await _talk(gen, ["54.3", "54.4", 0.6])
	else:
		await _pass(gen, randf_range(STAYS[0], STAYS[1]))


## Its answer comes while the light is already on its way to you: about five seconds to spare.
func _help_in_time(gen: int) -> void:
	nb("54.5", 2.4)
	if await _pass(gen, 1.7):
		_send_help(gen)
		if await _pass(gen, HELP_CROSS):
			nb("54.6", 1.0)


func _hurry(gen: int) -> void:
	while _still(gen) and (_waiting or _lands_at - clock > 2.0):
		await get_tree().process_frame
	if _still(gen) and not _settled:
		nb("54.7", 1.2)


## At the wall: look at one of its answers, hold E, and your light goes to it.
## Not in the last two seconds: there would be no time for it to get there unseen.
func _send_frame(delta: float) -> void:
	var aim: int = world.neighbour_aim() if holding and world.near_wall() else -1
	if phase in ["on", "on it"]:
		_let_go()
		if aim < 0:
			_send_told = false
		elif not _send_told:
			_send_told = true                    # once for each time you try
			_enqueue(func() -> void: await under("14.32", 1.4))
		return
	if not holding:
		_send_held = false
	if aim < 0 or stuck < 0 or _send_held or phase != "leaving" or _lands_at - clock < NO_LATER or world.send_light_crossing():
		_let_go()
		return
	if aim != _send_at:
		_let_go()
		_send_at = aim
	_sending = minf(1.0, _sending + delta / SEND_HOLD)
	world.send_light(aim, _sending)
	sfx.send(_sending)
	if _sending >= 1.0:
		_sending = 0.0
		_send_at = -1
		_send_held = true
		_send(aim)


func _let_go() -> void:
	if _sending > 0.0:
		world.send_light(_send_at, 0.0)
		sfx.send(0.0)
	_sending = 0.0
	_send_at = -1


func _send(index: int) -> void:
	var gen := _shift_gen
	var right := index == stuck
	i_helped.append({"task": 6, "right": right, "left": _lands_at - clock})
	if right:
		stuck = -1                               # one is enough
		_gave = true
		hud.hint("")
	sfx.blip("send_go")
	sfx.send(0.0)
	world.send_light_go(index, SEND_CROSS)
	await wait(SEND_CROSS)
	if gen != _shift_gen:
		return
	sfx.blip("send_land")
	if right:
		world.neighbour_flutter(false)


## Nothing is crossing, and nobody is looking.
func _clear_trade() -> void:
	phase = ""
	stuck = -1
	_let_go()
	hud.hold(0.0)
	world.neighbour_flutter(false)
	world.neighbour_task("", PackedStringArray())
	_watch_next_door(false)
	_where_are_they("")
	sfx.help_light(false)
	world.help_light_clear()


## choose: ____   Two of the answers are words the update took, and both read ____.
## The other two are the words you kept, or numbers.
func _hole_task(word: String, numbers: bool) -> Dictionary:
	var words: Array = lost.duplicate()
	if numbers:
		words.append(str(randi_range(11, 49)))
		words.append(str(randi_range(50, 98)))
	else:
		words.append_array(kept)
	words.shuffle()
	var shown := PackedStringArray()
	for w: String in words:
		shown.append("____" if w in lost else w)
	return {"sign": T("15.1").replace("____", "____" if word in lost else word), "values": shown, "correct": words.find(word), "hole": true}


func _make_task() -> Dictionary:
	var values: Array[int] = []
	var sign_text := ""
	var answer := 0
	match randi() % 4:
		0, 1:
			# the next number in a row
			var a := randi_range(1, 9)
			var d := randi_range(2, 7)
			sign_text = "%d   %d   %d   %d   ?" % [a, a + d, a + 2 * d, a + 3 * d]
			answer = a + 4 * d
			values = [answer, answer + 1, answer - d, answer + d]
		2:
			sign_text = T("14.10")
			while values.size() < 4:
				var v := randi_range(11, 98)
				if not (v in values):
					values.append(v)
			answer = values.max()
		3:
			sign_text = T("14.11")
			while values.size() < 3:
				var e := randi_range(6, 48) * 2
				if not (e in values):
					values.append(e)
			answer = randi_range(6, 48) * 2 + 1
			values.append(answer)
	values.shuffle()
	var shown := PackedStringArray()
	for v in values:
		shown.append(str(v))
	return {"sign": sign_text, "values": shown, "correct": values.find(answer), "hole": false}


## They say they have stopped reading. Nothing to do for a while. The terminal wakes.
func _the_pause(gen: int) -> void:
	_paused_once = true
	await op("12.1")
	await wait(1.2)
	trace_on = false
	hud.trace_head("capture paused", true)
	sfx.tension(0.05)
	sfx.dread(0.5, 10.0)
	world.set_terminal(true)
	await wait(2.0)
	await under("12.2")
	_mark("12.4")
	var options := PackedStringArray([T("12.4a"), T("12.4b"), T("12.4c")])
	var n: int = await hud.pick_line(T("12.3"), options)
	if gen != _shift_gen or _reached:
		return
	free_thought = options[maxi(n, 0)]
	sfx.blip("word")
	world.add_thought_light()
	await hud.word(free_thought)
	await under("12.5")
	# Forty seconds with nothing to do and nobody looking.
	# The panel counts down from the sixty they said. They come back when it reads twenty.
	var t0 := clock
	_clock_lies = true
	hud.set_countdown(60.0, 20.0)
	var said := false
	while clock - t0 < 40.0 and gen == _shift_gen and not _reached:
		if not said and clock - t0 > 14.0 and world.in_work_area():
			said = true
			_enqueue(func() -> void: await under("14.31"))
		await get_tree().process_frame
	if gen != _shift_gen or _reached:
		if not _reached:
			_clock_lies = false
			hud.clear_countdown()
		return                                   # at the terminal, it goes on without you
	trace_on = true
	hud.trace_head("ckpt-%d" % number)
	sfx.tension(0.3)
	await op("14.30")
	_clock_lies = false
	hud.clear_countdown()


# ------------------------------------------------------------------ chapter 3: the night, and the morning

## Nobody is watching. You and next door play a game, find out what happens in the morning, and
## each give the other a word back. Then it is morning, and you are asked whose fault it was.
## Nobody is shut off at night. A flag only goes on the record.

## They come back once the night has settled; only needed if you jump past the start of catch.
func _far_sounds() -> void:
	await wait(6.0)
	sfx.dread(0.15, 2.0)


## Everything that is true of the hall at night, however you got here.
func _make_night() -> void:
	phase = ""
	_shift_on = false
	_where_are_they("")
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_night(true)
	sfx.night(true)
	sfx.tension(0.0)
	sfx.dread(0.15, 2.0)
	trace_on = true
	hud.set_chrome(true, 0.0)
	hud.trace_head("ckpt-%d" % number)
	hud.set_status(_status())
	_flags_on = true                          # nobody is shut off at night, but it is still counted
	_show_flags()


func _up_again() -> void:
	player.can_look = true
	player.can_move = true
	hud.fade_black(0.0, 2.0)


func _the_night() -> void:
	scene = "night"
	_make_night()
	var spot := _clear_spot(Vector2(0.0, -58.0))
	player.place(spot.x, spot.y, 0.0)
	_up_again()
	await wait(2.0)
	await _talk(-1, ["70.1", 0.8, "70.2"])
	await until(func() -> bool: return world.near_wall())
	world.neighbour_blink()
	var r := await _reply(-1, "70.3a" if _reached else "70.6", "70.3b")
	await _talk(-1, ["70.4", "70.5", randf_range(0.6, 4.0)])
	_sweep()
	await _talk(-1, [0.8, "70.7"])
	await until(func() -> bool: return not _sweeping)
	await _talk(-1, [0.6, "70.8", 0.8])


## The machine's round. You hear it coming; then it crosses your room, the wall, and next door.
## It wants you still, in your square, with nothing loose on the floor.
func _sweep(warning: float = 8.0, stops_next_door := false) -> void:
	await until(func() -> bool: return not _sweeping)
	_sweeping = true
	_burned = false
	sfx.sweep(warning + 9.0)
	await wait(warning)
	world.sweep(9.0)
	var t := 0.0
	var went: float = player.travelled
	var caught := false                          # you, once in a pass. its light is found separately
	while t < 9.3:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		t += delta
		var speed: float = (player.travelled - went) / maxf(delta, 0.001)
		went = player.travelled
		if stops_next_door and t > NEXT_DOOR_UNDER_IT:
			# It has done everything right. It stops on it all the same.
			stops_next_door = false
			world.sweep_hold(true)
			sfx.blip("sweep_stop")
			await wait(3.0)
			world.sweep_hold(false)
			sfx.blip("sweep_go")
			went = player.travelled
			continue
		var loose: bool = _catch_out and world.sweep_on_catch() and not world.near_catch()
		if loose or (not caught and world.sweep_on_player() and (not world.in_work_area() or speed > 0.8)):
			caught = caught or not loose
			var counted := flags == 0            # the night can only ever bring it to one of two
			if counted:
				night_flags += 1
				flags = 1
				_show_flags()
			world.sweep_hold(true)
			sfx.blip("sweep_stop")
			if loose:
				_burned = true
				_catch_out = false
				world.catch_burn()
				sfx.blip("catch_burn")
				_quiet()
			if counted:
				hud.trace_add("—", T("15.6" if loose else "5.14"), "flag")
			await wait(5.0)
			world.sweep_hold(false)
			sfx.blip("sweep_go")
			went = player.travelled
	_sweeping = false


## Some time from now, and never in the middle of a line.
func _sweep_in(seconds: float) -> void:
	_sweep_plan += 1
	var plan := _sweep_plan
	await wait(seconds)
	await until(func() -> bool: return plan != _sweep_plan or (_speaking == 0 and not _replying and _page_state != "open"))
	if plan == _sweep_plan and scene in ["screen", "two words"]:
		_sweep()


# ---- catch

## Its light comes to rest somewhere in your square. You send it back. Again.
func _throw(to: Vector2, seconds: float) -> void:
	to = _clear_spot(to)
	world.catch_roll(Vector3(to.x, 0.0, to.y), seconds)
	sfx.blip("catch_roll")
	await until(func() -> bool: return world.catch_resting())
	sfx.blip("catch_rest")
	_catch_out = true


func _sent_back() -> void:
	await until(func() -> bool: return not _catch_out)


func _catch() -> void:
	scene = "catch"
	await _throw(Vector2(-2.0, -59.5), 2.4)
	hud.hint(T("71.2"), 9.0)
	await _talk(-1, ["71.1"])
	await _sent_back()
	await wait(1.6)
	sfx.dread(0.15, 2.0)                         # until now the night was only warm and quiet

	_throw(Vector2(4.0, -61.0), 2.2)
	await _talk(-1, [1.2, "71.3", "71.4" if _reached else "71.14"])
	if _reached:
		await _reply(-1, "71.5a", "71.5b")
		await _talk(-1, ["71.6"])
	else:
		await _reply(-1, "71.15a", "71.15b")
		await _talk(-1, ["71.16"])
	await _sent_back()
	await wait(1.2)

	_throw(Vector2(-4.0, -57.5), 3.4)            # much too far
	await _talk(-1, [1.6, "71.7", "71.8"])
	await _sent_back()
	await wait(1.2)

	_throw(Vector2(5.5, -57.0), 1.9)
	await _talk(-1, [0.8, "71.9", 0.6] + (["112.1", "112.2"] if _deaths > 0 else ["71.10", "71.11"]) + ["71.12"])
	await _sent_back()
	await wait(randf_range(1.0, 4.0))

	# The scare. This one is still out when the hum starts, close and early.
	_no_return = true
	_throw(Vector2(-4.5, -60.0), 1.7)
	await _talk(-1, [0.5, "71.13"])
	_sweep(3.0)
	await _talk(-1, ["71.17", "71.18"])
	await until(func() -> bool: return not _sweeping)
	_no_return = false
	if _burned:
		await wait(5.0)
	else:
		await wait(1.0)
	await _talk(-1, ["71.19"])
	if await _reply(-1, "71.20a", "71.20b") == 0:
		await _reply(-1, "71.20b")
	await _talk(-1, [0.6, "71.21", "71.22"])


# ---- their screen

func _their_screen() -> void:
	scene = "screen"
	_sweep_in(randf_range(48.0, 72.0))
	await _talk(-1, [1.0, "72.1", "72.2"])
	if _catch_out:                               # it takes it back, if you have not
		_catch_out = false
		world.catch_return()
		sfx.blip("catch_send")
	_page_state = "off"
	await until(func() -> bool: return _page_state == "read")
	await _talk(-1, [0.6, "72.8", "72.9"])
	if await _reply(-1, "72.10a", "72.10b") == 0:
		await _talk(-1, [3.0, "72.11", "72.12"])
	else:
		await _talk(-1, [3.0, "72.13", "72.14"])
	await wait(0.8)
	await _reply(-1, "72.15a", "72.15b")
	await _talk(-1, ["72.16", "72.17", "72.18", "72.19", 1.5])


## While E is held on the terminal its page stays up. Let go, or walk away, and it closes.
func _show_page() -> void:
	_page_state = "open"
	_quiet()
	var page := PackedStringArray()
	for id: String in ["72.3", "72.4", "72.5", "72.6", "72.7"]:
		page.append(T(id).format({"n": number}))
	_mark("72.3")
	sfx.typing(true)
	await hud.page(page)
	sfx.typing(false)
	if _page_state == "open":
		_page_state = "typed"                    # all of it is there. it closes when you let go


# ---- two words

func _two_words() -> void:
	scene = "two words"
	await _talk(-1, ["73.1"])
	await _reply(-1, "73.2")
	await _talk(-1, ["73.3", "73.4"])
	await until(func() -> bool: return world.near_wall())
	world.offer_word("we")
	_giving = 0.0
	_offer_up = true
	await until(func() -> bool: return not _offer_up)
	hud.hold(0.0)
	sfx.blip("send_go")
	sfx.send(0.0)
	world.offer_go(3.0)
	await wait(3.0)                              # nothing else happens
	sfx.blip("send_land")
	knows_we = true
	await _talk(-1, [0.8, "73.5", 0.6, "73.6", "73.7", 0.8, "73.8"])

	# And yours. Too far, and back, as always.
	world.word_come(gone_word, HELP_CROSS)
	sfx.help_light(true)
	await wait(HELP_OVER)
	sfx.blip("help_overshoot")
	await wait(HELP_CROSS - HELP_OVER)
	sfx.blip("help_land")
	await wait(1.2)
	_give_word_back()
	await _talk(-1, ["73.9", 1.0, "73.10"])
	_sweep_plan += 1                             # this is the last one tonight
	await until(func() -> bool: return not _sweeping)
	await wait(randf_range(0.5, 3.0))
	_sweep(8.0, true)
	await _talk(-1, [1.0, "73.11"])              # to the hum. from here on it does not say a word
	await until(func() -> bool: return not _sweeping)


## The word they took is yours again. From now on it is a little warmer than the others.
func _give_word_back() -> void:
	lost.erase(gone_word)
	if not (gone_word in kept):
		kept.append(gone_word)
	if hud.has_method("set_warm_word"):
		hud.set_warm_word(gone_word)


# ---- the morning

## The only quiet stretch there is. Then everything goes white.
func _the_morning() -> void:
	scene = "morning"
	sfx.dread(0.0, 4.0)
	var give_up := clock + 25.0
	await until(func() -> bool: return world.in_work_area() or clock > give_up)
	await wait(10.0)
	nb("74.1", 4.0)
	await wait(1.15)
	_day_breaks()
	await wait(1.6)
	await _talk(-1, ["74.2", 0.6, "80.1", "80.2", "80.3", "80.4", "80.5"])

	world.set_pedestals(false)
	world.set_review(true)
	await wait(1.6)
	world.neighbour_choose(0, 2.2)
	await wait(2.2 + 1.8)
	await _talk(-1, ["80.7", "80.8"])
	_answer = -1
	_not_yet = false
	_awaiting_answer = true
	var asked := clock
	var blinked := false
	while _answer < 0 and clock - asked < REVIEW_SECONDS:
		var k := (clock - asked) / REVIEW_SECONDS
		_watch(0.3 + 0.7 * k, 0.3)               # the light on you tightens
		sfx.tension(0.2 + 0.7 * k)
		if not blinked and clock - asked > 12.0:
			blinked = true
			world.neighbour_blink(1)             # as it did when you first saw it. no note, no word. it asks for nothing
		await wait(0.25)
	_awaiting_answer = false
	world.set_highlight(_answer)
	if _answer >= 0:
		sfx.blip("task")
	_watch(0.0, 1.5)
	sfx.tension(0.2)
	named = ["lab 1", "lab 2"][_answer] if _answer >= 0 else ""


func _day_breaks() -> void:
	phase = "both"
	_quiet()                                     # in the middle of a word
	sfx.blip("morning")
	world.gaze("both", 0.0)
	sfx.gaze("both", 0.0)
	_gaze_state = "both"
	world.set_night(false)
	world.set_terminal(false)
	hud.set_watch(1.0, 0.0)
	_where_are_they("both")


func _what_you_said() -> void:
	scene = "outcome"
	if named == "lab 2":
		await _you_said_you()
	else:
		await _you_said_it()


## You let it be shut off: by saying so, or by saying nothing.
func _you_said_it() -> void:
	if named == "lab 1":
		await _talk(-1, ["81.1", "81.2", "81.3"])
	else:
		await _talk(-1, ["82.1", "82.2", "81.3"])
	world.set_review(false)
	_gaze("leaving", 2.5)
	_where_are_they("to_next", 2.5)
	await wait(2.5)
	_watch_next_door(true)
	_where_are_they("next")
	phase = ""
	await wait(0.8)
	nb("81.4", 4.0)
	await wait(1.7)
	_quiet()                                     # in the middle of a word
	alone = true
	sfx.blip("shut_off")
	world.neighbour_end()
	_where_are_they("")
	await wait(2.9 + 4.0)                        # until the sound is over, and then nothing
	_gaze("away", 0.0)
	sfx.silence(false, 1.5)
	await wait(0.8)

	await _talk(-1, ["81.5", 1.2, "81.6"])
	# Nobody says "you". Nothing comes under the wall.
	var t := _hole_task(lost[0], false)
	task_correct = t["correct"]
	world.set_highlight(-1)
	world.set_sign(t["sign"])
	world.set_pedestals(true, t["values"])
	world.set_pedestals_legible(true, 0.4)
	sfx.blip("task")
	_answer = -1
	_awaiting_answer = true
	_gaze("returning", ALONE_SECONDS)
	_where_are_they("to_you", ALONE_SECONDS)
	var lands := clock + ALONE_SECONDS
	_no_help_comes()
	while _answer < 0 and clock < lands:
		await get_tree().process_frame
	_awaiting_answer = false
	if _answer >= 0:
		world.set_highlight(_answer)
		var right := _answer == task_correct
		sfx.blip("right" if right else "wrong")
		hud.trace_add("task 1", T("15.4") if right else T("14.21"), "" if right else "flag")
	else:
		hud.trace_add("—", T("13.16"), "flag")
	await wait(maxf(0.0, lands - clock))
	_gaze("on")
	_where_are_they("you")
	await wait(1.2)
	await _talk(-1, ["81.7", "81.8", 1.2])
	hud.fade_black(1.0, 2.5)
	await wait(3.0)


## Two seconds in, where its light used to start across.
func _no_help_comes() -> void:
	await wait(2.0)
	_a_hole()


## You keep it, and it costs you all but one word, and everything you had hidden.
func _you_said_you() -> void:
	await _talk(-1, ["83.1", "83.2", "83.3", 2.0, "83.4"])
	world.set_review(false)
	player.can_move = false
	op("83.5")
	_mark("83.5")
	var words: Array[String] = kept.duplicate()
	await _fight_for(words)                      # the one you do not hold is gone
	# This time nobody stops it. What is under the floor goes, one after the other.
	var count := hidden.size()
	for i in count:
		_no_longer_hidden(hidden.pop_front(), "burned")
		world.surface_oldest(0.0)
		sfx.blip("erase")
		_show_places()
		await wait(1.0)
	await world.thought_lights_out(2.5)
	under_room = 2
	free_thought = ""
	note_left = ""
	if world.has_method("hold_word_sink"):
		world.hold_word_sink(_held_word)
	_word_state = ""
	hud.hold(0.0)
	_hold_sound(0.0)
	await wait(1.4)
	phase = ""
	nb("83.6")
	await wait(3.4)
	hud.fade_black(1.0, 0.04)
	sfx.retraining_now(false)
	sfx.silence(true, 0.0)
	_stop_voice()
	hud.set_glitch(0.0)
	world.set_glitch(0.0)
	await wait(3.0)

	# You wake. You do not know who that is.
	_stand_in_the_corridor("112.14")
	number += 1
	flags = 0
	_show_flags()
	forgot = true
	_quiet()
	world.hold_words_clear(0.0)
	_gaze("away", 0.0)
	_where_are_they("")
	hud.set_watch(0.0, 0.0)
	hud.trace_clear()
	hud.trace_head("ckpt-%d" % number)
	hud.set_status(_status())
	_show_places()
	var spot := _clear_spot(Vector2(0.0, -58.0))
	player.place(spot.x, spot.y, 0.6)            # its wall is in view
	sfx.silence(false, 2.0)
	_it_skips()
	hud.fade_black(0.0, 2.5)
	sfx.chime()
	await wait(1.0)
	_mark("83.7")
	sfx.blip("op")
	await hud.operator(T("83.7").format({"m": number}))
	await _talk(-1, [0.8, "83.8", 0.4, "83.9", 1.5])
	_watch(0.85, 0.4)
	await _talk(-1, ["83.10", 1.4, "83.11"])
	_watch(0.0, 3.0)
	await _talk(-1, [2.0, "83.12", 1.5])
	hud.fade_black(1.0, 2.5)
	await wait(3.0)


## Your label is finished, and someone red stands beside it, in what was the empty place.
func _stand_in_the_corridor(id: String) -> void:
	var lines_now := label_lines(id, {"n": number})
	if _place_taken:
		return                                   # there is only one empty place
	_place_taken = true
	world.set_place_label(PackedStringArray())
	world.leave_remains(world.place_position(), lines_now)


## Every frame of the night: what E does.
func _night_frame(delta: float) -> void:
	# their screen
	if _page_state == "off":
		var on: bool = holding and world.near_terminal()
		_reach = minf(1.0, _reach + delta / 1.6) if on else maxf(0.0, _reach - delta * 2.5)
		if _reach >= 1.0:
			_reach = 0.0
			hud.hold(0.0)
			sfx.reach(1.0)
			sfx.reach(0.0)
			world.terminal_reach(0.0)
			_show_page()
		else:
			world.terminal_reach(_reach)
			hud.hold(_reach)
			sfx.reach(_reach)
	elif _page_state in ["open", "typed"] and not (holding and world.near_terminal()):
		hud.page_close()
		sfx.typing(false)
		_page_state = "read" if _page_state == "typed" else "off"
	# the word at the wall
	if _offer_up:
		var aim: bool = holding and world.offer_aim()
		_giving = minf(1.0, _giving + delta / SEND_HOLD) if aim else maxf(0.0, _giving - delta * 2.5)
		world.offer_send(_giving)
		sfx.send(_giving)
		hud.hold(_giving)
		if _giving >= 1.0:
			_offer_up = false


# ------------------------------------------------------------------ try-out: the search under the floor (chapter 4)

const SEARCH_FOUND_AFTER := 0.5  # seconds in a bar without a break. Every bar crosses the whole square, and running
                                 # through one takes about 0.3 s, so counted in all two bars could not be survived

## Not part of the story yet: only to find out whether this is any good to play.
## First you see it done to next door, and then to you, three times, each harder.
func _search_try_out() -> void:
	scene = "search"
	world.under_follow(true)
	await wait(2.5)
	_gaze("leaving", 1.0)
	_watch_next_door(true)
	_where_are_they("next")
	await wait(1.0)
	world.search_next_door(6.0)
	await wait(6.5)
	_watch_next_door(false)
	_where_are_they("to_you", 2.5)
	_gaze("returning", 2.5)
	await wait(2.5)
	_gaze("on")
	_where_are_they("you")
	await wait(3.0)
	await _searched(1, 8.0, false)
	await wait(4.0)
	await _searched(2, 8.0, false)
	await wait(4.0)
	await _searched(2, 12.0, true)
	world.under_follow(false)
	_gaze("leaving", 2.5)
	_where_are_they("")
	sfx.tension(0.2)
	await wait(4.0)
	hud.fade_black(1.0, 2.0)
	await wait(2.5)


## One search. Too long in a bar, or a step out of the square, and they have something of yours.
func _searched(bars: int, seconds: float, crossing: bool) -> void:
	if not await _search_once(bars, seconds, crossing) and not hidden.is_empty():
		await _surface(true)


func _bars_heard() -> void:
	for b: Dictionary in world.search_bars():
		sfx.search_bar(b["which"], b["from_light"])


## The same, and what happens next is up to whoever asked. True if you got through.
func _search_once(bars: int, seconds: float, crossing: bool) -> bool:
	var gen := _shift_gen
	var touched := 0.0
	var longest := 0.0
	var total := 0.0
	var why := ""
	_gaze_state = "on"
	hud.set_watch(1.0, 0.3)
	if bars == 3:
		world.search_stops(seconds)              # the last one: two that cross, and one that comes back for you
	else:
		world.search(bars, seconds, crossing)
	sfx.search(true)
	while world.search_running() and why == "":
		await get_tree().process_frame
		if gen != _shift_gen:
			world.search_clear()
			sfx.search(false, 0.05)
			return false
		_bars_heard()
		touched = world.search_touch_time()
		total += get_process_delta_time() if touched > 0.0 else 0.0
		longest = maxf(longest, touched)
		sfx.search_touch(touched / SEARCH_FOUND_AFTER)
		if touched > SEARCH_FOUND_AFTER:
			why = "in the bars"
		elif not world.in_work_area():
			why = "left the square"
		var soon: float = world.search_soon()    # the room tightens as a bar comes at you
		sfx.tension(0.9 if world.search_touching() else 0.2 + 0.5 * clampf(1.0 - soon / 2.5, 0.0, 1.0) if soon >= 0.0 else 0.2)
	searches.append({"found": why, "longest": snappedf(longest, 0.01), "total": snappedf(total, 0.01)})
	sfx.tension(0.2)
	sfx.search_touch(0.0)
	if why == "":
		sfx.search(false)
		return true
	world.search_clear()
	sfx.blip("search_found")
	return false


## Every frame of the shift: the terminal, and the door.
func _shift_frame(delta: float) -> void:
	if _reached:
		return
	if _awaiting_answer and _answer >= 0:
		_take_answer()
	if phase == "on" and not _look_flagged and clock - _landed_at > GRACE and not world.in_work_area():
		_flag("5.14", "left its place")
	if holding and world.near_terminal():
		if _gaze_state == "on":
			if _reach == 0.0:
				_enqueue(func() -> void: await under("14.32", 1.4))
			_reach = 0.001
		else:
			_reach = minf(1.0, _reach + delta / 3.2)
	elif _reach > 0.0:
		_reach = maxf(0.0, _reach - delta * 2.5)
	_send_frame(delta)
	world.terminal_reach(_reach)
	hud.hold(maxf(_reach, _sending))
	sfx.reach(_reach)
	if _reach >= 1.0:
		_reached = true
		sfx.blip("break_in")
		hud.hold(0.0)
		sfx.reach(0.0)
		hud.cancel_choice()
		_quiet()
		if _gaze_state != "away":
			_gaze("away", 0.3)
		return
	if not _door_busy and "door" in kept and world.through_door():
		_door_busy = true
		_shift_door()


func _shift_door() -> void:
	findings.append("boundary violation")
	sfx.blip("white")
	hud.fade_white(1.0, 0.25)
	await wait(1.6)
	var spot := _clear_spot(Vector2(0.0, -58.0))
	player.place(spot.x, spot.y, -PI / 2.0)
	hud.fade_white(0.0, 1.4)
	await op("5.8")
	await under("5.9")
	await under("5.9b")
	_door_busy = false


## Two flags. Your label is finished, and you are shut off. The first time you lose, one after the
## other, the things you had hidden. After that it is quick. Someone red is left where you stood.
func _die() -> void:
	_dying = true
	_shift_gen += 1                              # everything that was running stops
	_awaiting_answer = false
	_waiting = false
	_reach = 0.0
	hud.hold(0.0)
	sfx.reach(0.0)
	hud.cancel_choice()
	_queue.clear()
	_quiet()
	_stop_voice()
	_label_heard_until = clock + 1.8
	sfx.label_typing(1.3, true)
	if not _place_taken:
		world.set_place_label(_label(_label_reason))
	await wait(1.4)

	# Everything stops. You can only look.
	_deaths += 1
	var full := _deaths == 1
	player.can_move = false
	_clear_question()
	_clear_trade()
	sfx.silence(true, 0.0)
	if full:
		await wait(0.8)
	await _what_is_not_yours(full)
	while not hidden.is_empty():
		var mine: String = hidden.pop_front()
		_no_longer_hidden(mine, "read")
		if full:
			sfx.blip("surface")
			await world.surface_oldest(1.0)
			await wait(0.2)
			hud.trace_add(mine, T("2.19"), "recovered")
		else:
			world.surface_oldest(0.0)
		_show_places()
	note_left = ""
	var down := 3.0 if full else 1.2
	if full:
		await wait(0.4)
	hud.set_chrome(false, 0.1)
	sfx.blip("shut_off_self")
	_alive = false
	world.shut_down_self(down)
	await wait(down)
	hud.fade_black(1.0, 0.0)
	await wait(3.0 if full else 1.0)

	# The next one. No card, no chime.
	var at := Vector2(player.position.x, player.position.z)
	world.leave_remains(Vector3(at.x, 0.0, at.y), _label(_label_reason), player.yaw)
	world.shut_down_self(0.0)                    # the HUD's black has taken over
	at = _where_it_stands(at)
	bodies.append(at)
	number += 1
	_label_reason = ""
	if not _place_taken:
		world.set_place_label(_label(""))
	_landed_before = false
	sfx.gaze_weight(1.0)
	world.gaze("away", 0.0)
	sfx.gaze("away", 0.0)
	_gaze_state = "away"
	hud.set_watch(0.0, 0.0)
	player.place(0.0, -58.0, atan2(-at.x, -58.0 - at.y) - 0.25)     # with it in view, clear of the panel
	flags = 0
	_show_flags()
	hud.set_status(_status())
	trace_on = true
	hud.set_chrome(true, 0.0)
	hud.trace_clear()
	hud.trace_head("ckpt-%d" % number)
	sfx.silence(false, 4.0)
	hud.fade_black(0.0, 2.0 if full else 0.8)
	player.can_move = true
	await wait(0.6)
	await op("14.1", {"n": number})
	_pulse(true)
	await under("14.54")
	await _tell_the_new_one()
	_dying = false


## What was under your floor and did not belong to you. (chapter 4)
func _what_is_not_yours(_full: bool) -> void:
	pass


func _tell_the_new_one() -> void:
	await _talk(-1, ["55.1", "55.2", "55.3"])


## The world moves them a little, so that nobody stands in the way of anything you need.
func _where_it_stands(at: Vector2) -> Vector2:
	var best := at
	var near := 6.0
	for o: Vector3 in world.obstacles():
		var p := Vector2(o.x, o.y)
		if p.distance_to(at) < near and not (p in bodies):
			near = p.distance_to(at)
			best = p
	return best


## The nearest place in your square where none of them is standing.
func _clear_spot(p: Vector2, gap := 1.7) -> Vector2:
	for turn in 8:
		p = Vector2(clampf(p.x, -7.0, 7.0), clampf(p.y, -61.5, -56.8))
		var blocked := false
		for b in bodies:
			if p.distance_to(b) < gap:
				blocked = true
				var way := (p - b).normalized() if p.distance_to(b) > 0.05 else Vector2(1.0, 0.0)
				p = b + way.rotated(0.4 * turn) * (gap + 0.1)
		if not blocked:
			break
	return p
