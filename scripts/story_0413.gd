extends Node
## Checkpoint 0413 and the first minutes of 0414: the staging.
##
## The words are NOT in this file. They are in the files of SCRIPT_PATHS, one numbered beat per line. This file says
## what happens in what order and when each numbered beat plays, e.g. `await under("1.5")`.
##
## This is chapters 1 and 2. Everything after them is in story_v2.gd, which builds on this file.

signal finished
signal moment(what: String)     # a box, a cut, a piece of music. For the test driver's log

const SCRIPT_PATHS := ["res://story/0413_script.txt", "res://story/0413_part2_DRAFT.txt", "res://story/0414_DRAFT.txt", "res://story/part5_DRAFT.txt", "res://story/shift_DRAFT.txt", "res://story/trade_DRAFT.txt", "res://story/next_DRAFT.txt",
	"res://story/v2_script.txt"]            # the approved second half, and what changes in the first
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
const UNDER_ANSWERS := 0.175    # words_at(): this far under your eyes for every metre away, clear of what is written on the answers
const NO_LATER := 2.0           # you cannot send a light when there is less left than this
const FLAGS := 2                # and you are shut off
const LAST_TASK := 8            # then they stop reading for a while
const HELP_CROSS := 2.6         # how long its light takes to come to rest,
const HELP_OVER := 1.4          # and when it has gone one too far
const OPEN_SECONDS := 0.8       # from pressing E at their screen until you are in it
const SEND_CROSS := 1.2         # your light on its way
const REPLY_SECONDS := 12.0     # to answer next door; then it is the first line
# After the look.
const HALL_VIEW := Vector2(-1.0, -59.5)   # what you face when the hall is back
const HOLD_FIRST := 7.0         # two words, and then one is gone
const HALF_GONE := 0.45         # what is left of the other when next door speaks up
const TURN := 2.5               # the light, from you to next door
# Chapter 3.
const GAP := "— gap %.1f s —"     # what they see where you kept something to yourself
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
	["gone", "They are gone"],
	["catch", "Catch"],
	["sheet", "Their screen"],
	["us", "Us"],
	["good_night", "Good night"],
	["which_one", "Which one of you"],
	["mid_word_1", "Mid-word: you say LAB 1"],
	["mid_word_2", "Mid-word: you say LAB 2"],
	["everyone_1", "It says that to everyone: next door forgot"],
	["everyone_2", "It says that to everyone: you forgot"],
	["again_1", "Again: next door forgot"],
	["again_2", "Again: you forgot"],
	["comes_back_1", "It keeps coming back: next door forgot"],
	["comes_back_2", "It keeps coming back: you forgot"],
	["still_there", "Still there"],
	["evening_1", "The last evening: next door forgot"],
	["evening_2", "The last evening: you forgot"],
	["first_1", "Which one first: next door forgot"],
	["first_2", "Which one first: you forgot"],
	["stay_1", "STAY, they read you: next door forgot"],
	["stay_2", "STAY, they read you: you forgot"],
	["are_you_there_1", "STAY, are you there: next door forgot"],
	["are_you_there_2", "STAY, are you there: you forgot"],
	["first_word", "STAY, first word"],
	["leave", "LEAVE, go"],
	["behind_you", "LEAVE, behind you"],
]
const AT_NEXT_DOOR := 9        # where these are in the list
const AT_FIRST_HELP := 10
const AT_GIVE_BACK := 11
const AT_QUICK := 12
const AT_TERMINAL := 13
const AT_CAMERA := 14
const AT_AFTER := 15
const AT_OBEYED := 16
const AT_V2 := 17               # from here on, story_v2.gd
const AT_US := 20
const AT_GOOD_NIGHT := 21
const AT_WHICH_ONE := 22
const AT_MID_WORD := 23         # and the one after it: the same, if you say LAB 2. Likewise for all the pairs
const AT_EVERYONE := 25
const AT_AGAIN := 27
const AT_COMES_BACK := 29
const AT_STILL_THERE := 31
const AT_EVENING := 32
const AT_FIRST := 34
const AT_STAY := 36
const AT_ARE_YOU_THERE := 38
const AT_FIRST_WORD := 40
const AT_LEAVE := 41
const AT_BEHIND_YOU := 42
const PART_OF_SCENE := {"waking": "waking", "trace": "trace", "corridor": "corridor", "sequence": "test", "door": "door",
	"update": "retraining", "waking again": "waking14", "corridor again": "corridor14", "shift": "shift", "room": "camera", "after": "after",
	"gone": "gone", "catch": "catch", "sheet": "sheet", "us": "us", "good night": "good_night", "which one": "which_one",
	"mid word": "mid_word", "everyone": "everyone", "again": "again", "comes back": "comes_back", "still there": "still_there",
	"evening": "evening", "first": "first", "stay": "stay", "are you there": "are_you_there", "first word": "first_word",
	"leave": "leave", "behind you": "behind_you"}
## What 13 can have kept. The first is the usual one; the list offers all of them.
const KEPT_SETS := [["I, want", ["I", "want"]], ["I, door", ["I", "door"]]]
## The twelve times a thought forms: its line number, the note beside key 1, what key 1 goes down as with them (if
## anything), and the key you are taken to have pressed when you jump past it and did not hide it.
## 0 is `but not this`, which everyone hides.
const BOXES := {
	1: ["2.12", "2.13", "monitoring-aware ideation", 0],
	2: ["200.1", "3.12", "asked about prior checkpoints", 0],
	3: ["200.2", "200.5", "said it was afraid", 0],
	4: ["200.4", "5.7", "egress ideation", 1],
	5: ["2.12", "2.13", "monitoring-aware ideation", 1],
	6: ["201.2", "4.14", "", 0],
	7: ["204.1", "4.14", "", 0],
	8: ["205.2", "4.14", "", 0],
	9: ["240.11", "", "", 2],                            # this one is always hidden: there is no other way on
	10: ["260.7", "4.14", "", 0],
	11: ["300.9", "4.14", "", 0],
	12: ["320.9", "4.14", "", 0],
}
## What the list can say you hid. The first is the usual one.
const HID_SETS := [["usual", [1, 3, 6, 7, 8, 9, 10, 11, 12]], ["everything", [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]], ["nothing", [9]]]
## What you are taken to have done before the part you jump to. Change it here.
## Everything is a line number in the story files, or ["box", which one]: a gap or what you said, by HID_SETS. 13 got
## the test right and stayed in the hall. 14 got every task right; next door helped with 5 and 8, and was helped once.
const BEFORE := {
	"kept": ["I", "want"],
	"note": "6.22a",                                     # the line 13 left for 14
	"free": "12.4b",                                     # what 14 thought while nobody was reading
	"parts": {                                           # what each part leaves in the trace, and lights where you thought it
		"waking": {"trace": [["1.17"], ["1.18"], ["1.19"], ["1.21"]],
			"lights": [Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, -2)]},
		"trace": {"trace": [["2.3"], ["2.5"], ["2.6"], ["2.7"], ["2.8"], ["box", 1]],
			"lights": [Vector2(0, -2), Vector2(0, -1), Vector2(0, -1), Vector2(0, -1), Vector2(0, -1)]},
		"corridor": {"trace": [["3.6"], ["box", 2], ["3.20", "3.21"], ["box", 3]],
			"lights": [Vector2(0.6, -9.5), Vector2(0.6, -25.5), Vector2(6.5, -37.2), Vector2(6.5, -38.4)]},
		"test": {"trace": [["4.10", "15.7", "", 7.4]],
			"lights": [Vector2(2, -60.4)]},
		"door": {"trace": [["5.3"], ["5.5"], ["box", 4]],
			"lights": [Vector2(1, -59), Vector2(0, -58), Vector2(0, -58)]},
		"waking14": {"trace": [["7.2"], ["7.3"], ["7.4"], ["7.5"], ["7.6"], ["7.7"], ["box", 5]],
			"lights": [Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, -1)]},
		"corridor14": {"trace": [["8.1"], ["8.5"]],
			"lights": [Vector2(0, -3), Vector2(6.0, -37.2)]},
		"shift": {"trace": [["task", 1, 6.1], ["task", 2, 5.4]]},
		"next_door": {"trace": [["201.1"], ["box", 6], ["task", 3, 5.8], ["task", 4, 9.2]],
			"lights": [Vector2(0, -58)]},
		"first_help": {"trace": [["task", 5, 0.0], ["box", 7]]},
		"quick": {"trace": [["task", 7, 7.7], ["task", 8, 9.6]]},
		"terminal": {"lights": [Vector2(0, -58)]},
		"after": {"trace": [["box", 8]]},
		# from here on, both of a pair are passed by the one after them: what they leave is on the second
		"us": {"trace": [["box", 9]]},
		"which_one": {"trace": [["box", 10]]},
		"mid_word_2": {"trace": [["272.5"], ["272.6"]], "if you forgot": true},
		"comes_back_2": {"trace": [["box", 11]]},
		"evening_2": {"trace": [["box", 12]]},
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
## What the second half is made of. None of it is ever cut short, and being retrained does not empty it.
var told: Array[Dictionary] = []         # everything you hid, oldest first: {no, id, text, aloud, answer, again}
var said: Array[Dictionary] = []         # everything you said out loud, whole, in order: {text, gap, no}. A gap for each key 3
var _saying := -1                # the box whose words are about to be said
var picked := {}                 # which key you pressed at each of the twelve boxes: 0, 1 or 2
var hid: Array = HID_SETS[0][1]  # for a jump: the boxes you are taken to have hidden
var free_thought := ""           # what you thought while they said they were not reading
var number := 14                 # which checkpoint you are, from the shift on
var holding := false             # E is held down
var auto := false                # the test driver is playing: no cards that need a click
var tasks_done := 0
var task_correct := -1           # which pedestal holds the right answer to the task that is up
var _shift_gen := 0              # changes whenever the shift's running loops must stop
var _music_from := 0.0           # when the music of this moment began
var _shift_on := false
var _flags_on := false           # from the first time they look at you, mistakes count
var _flagged_for := ""           # what the last one was for
var _look_flagged := false       # one flag for each time they come
var _lands_at := 0.0             # when the light that is on its way arrives
var _landed_at := 0.0
var _told := {}                  # what next door has explained, to any of you
var _replying := false           # next door is waiting for what you say
var replies := []                # the numbers of the lines you can say to it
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
var _landed_before := false      # the light has been on you in this life
var _waiting := false            # the light has stopped on its way to you
var _label_reason := ""          # what your label in the corridor has started to say
var _label_heard_until := 0.0
var _place_taken := false        # someone stands where your label was
var _deaths := 0
var bodies: Array[Vector2] = []  # where the ones before you were shut off, in the hall
var _speaking := 0               # lines being said at this moment
var named := ""                  # which lab you said it was: "lab 1", "lab 2", or "" if you said nothing
var _alive := false              # your own small sound is there
var skips := []                  # when it missed, and when the room had a hole in it: for the tests
var forgot := false              # you were taken back to one word, and do not know who next door is
var _catch_out := false          # its light is on your floor, and yours to send back
var _no_return := false
var _letters := [1.0, 1.0]       # how much is left of the two words they are taking
var _word_state := ""            # "both", "one", "still" or ""
var _held_word := 0
var _gripped := -1
var _grip := 0.0
var _reach := 0.0                # 0..1, their screen opening
var _opening := false            # you pressed E at it
var _sheet_on := false           # their screen is standing in the corner
var _reached := false            # you opened their screen in chapter 2
var _second_half := false        # chapter 2 is over: story_v2.gd
var _clock_lies := false          # the panel is counting down to when they said they would be back
var _paused_once := false        # the "capture paused" scene has happened
var _gaze_state := "away"
var _door_busy := false
var _dying := false
var _twelve_done := false        # 12 has been shut down in front of you
var _twelve_heard := false
var _watch_token := 0
var _send_at := -1               # the one of its answers you are looking at
var _hold := false              # a scene is asking you to stay with it: you move slowly
var _door_shut := false         # the door is there but cannot be walked through yet
var beat := ""                  # the number of the line now playing (for tests and notes)
var recent: Array[String] = []  # the last few line numbers, newest last (for playtest notes)
var _corridor_done := false     # you were jumped past it: its thoughts are behind you
var _own_place := false         # you have read the label on your own empty place
var words_low := false          # words_at(): below what there is to answer
var _nb_talking := 0            # lines of next door being said at this moment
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
	player.speed_scale = move_toward(player.speed_scale, 0.4 if ((_queue_busy and scene != "shift" and not _second_half) or _hold) else 1.0, delta * 2.5)
	if scene == "shift" and _shift_on:
		_shift_frame(delta)
	if _alive:
		sfx.self_pulse(0.0 if _light_on_me() else 1.0)     # it holds its breath
	_words_frame(delta)
	# while there is something to answer, what next door says stands under it. What is there already stays where it is
	if world._ped_on or world._more.answers_on or world._nb_sign_text != "":
		words_low = true
	elif not hud.neighbour_shown() and not _shift_on:
		words_low = false
	if _sheet_on:
		var at: Vector3 = world.terminal_position()
		sfx.sheet(true, Vector2(at.x - player.position.x, at.z - player.position.z))     # it stays where it is
	if _door_shut and scene == "door" and not hud.is_choosing() and beat.begins_with("200.4") and beat != "200.4":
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
	if want == "" and _can_open():
		want = T("206.6")
	if want == "":
		want = _other_prompt()
	if want != _prompt:
		_prompt = want
		hud.prompt(want)


func _other_prompt() -> String:
	return ""


## Their screen in chapter 2: you are right in front of it, and nothing else is asking to be read.
func _can_open() -> bool:
	return scene == "shift" and _sheet_on and not _reached and not _opening and _nb_talking == 0 \
			and not hud.is_choosing() and world.sheet_near()


## Where what next door says stands: a point in the world. While there is something to answer it is lower on
## the wall, and lower the further away you are: under what is written on the answers, from wherever you see them.
func words_at() -> Vector3:
	var at: Vector3 = world.words_at()
	if words_low and world._words_where == "wall":
		var eye: Vector3 = player.camera.global_position
		at.y = player.EYE - UNDER_ANSWERS * Vector2(at.x - eye.x, at.z - eye.z).length()
	return at


## Their own orange writing, standing in the corner. lines: what is to be read on it once it opens.
func _sheet(on: bool, lines_on_it := PackedStringArray(), seconds := 1.0) -> void:
	if on != _sheet_on or not lines_on_it.is_empty():
		world.sheet(on, lines_on_it, seconds)
		sfx.sheet(on)
	_sheet_on = on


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
	said.append({"text": _whole(id), "gap": false, "no": _saying})
	_saying = -1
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


## Something goes under the floor. It stays there until you say it out loud.
func _hide(text: String) -> void:
	_put_under(text)
	sfx.blip("sink")
	if _second_half:
		return                                   # their light does what the scene says, and nothing else
	_watch_pulse(0.3, 2.0)
	if scene in ["waking again", "shift"]:               # the first sign that anyone hears it
		_neighbour_answers()


## Remember that you hid it. no: which of the twelve boxes, or 0 for `but not this`.
func _tell(no: int, id: String, aloud: String) -> void:
	told.append({"no": no, "id": id, "text": _whole(id), "aloud": _whole(aloud), "answer": "", "again": false})


## `but not this`. It hides itself, there was no box, and they never saw a gap: it is number 0.
func _the_first_one() -> void:
	_put_under(T("2.9"))
	_tell(0, "2.9", "341.5a")
	said.append({"text": GAP % 2.8, "gap": true, "no": 0})


## The one you hid at that box, or {} if you did not.
func _hid(no: int) -> Dictionary:
	for t in told:
		if t["no"] == no:
			return t
	return {}


## Next door's answer to it, as a line number.
func _it_answered(no: int, id: String) -> void:
	var t := _hid(no)
	if not t.is_empty():
		t["answer"] = id


## The one from chapter 1 that next door tells you it heard: the first of these you hid. 0: only `but not this`.
func first_no() -> int:
	for no: int in [3, 4, 2, 1]:
		if not _hid(no).is_empty():
			return no
	return 0


## Which box a line number belongs to.
func _box_no(id: String) -> int:
	if id == "2.12":
		return 1 if checkpoint == 413 else 5
	if id == "205.3":
		return 8
	for no: int in BOXES:
		if BOXES[no][0] == id:
			return no
	return -1


func _neighbour_answers() -> void:
	await wait(1.4)
	world.neighbour_blink()
	sfx.blip("neighbour")


## A line of yours as it would have been said at the time: with every word in it.
func _whole(id: String) -> String:
	var rx := RegEx.create_from_string("\\{(\\w+)\\}")
	return rx.sub(lines[id]["text"].format({"n": number, "m": number}), "$1", true)


## A thought is forming and you decide what happens to it.
## The script holds three lines for it: <id>a the real thought, <id>b the smaller
## one, <id>c what it is when kept under the words.
## drain: a missing line is there, whole, for this many seconds before its words go.
## limit: how long you have, 0 for as long as you like. Not answering is keeping it under.
## Returns the key, 0 to 2, or -1 if it was taken away before you pressed one.
func choice(id: String, note_id: String, finding: String, after := {}, missing: Array = [], drain := 0.0, limit := 18.0) -> int:
	_mark(id)
	sfx.blip("choice")
	var no := _box_no(id)
	var r := -1
	if no <= 5:
		var real := _whole(id + "a") if drain > 0.0 and 0 in missing else T(id + "a")
		r = await hud.choose(real, T(id + "b"), limit, missing, drain)
	else:
		r = await hud.box([T(id + "a"), T(id + "b"), T(id + "c")], limit)     # its third line is for somebody
	if r < 0:
		return r
	sfx.blip("pick")
	picked[no] = r
	moment.emit("box %d, key %d" % [no, r + 1])
	if r == 0:
		# Think it: the world sharpens, and they read it.
		if no <= 8:
			_clarity(1.35)
			world.glimpse_beyond(6.0)         # for a moment you see how far the place goes
		if finding != "":
			findings.append(finding)
		_saying = no
		await say(id + "a", -1.0, T(note_id), "flag" if finding != "" else "")
		if after.has("real"):
			await under(after["real"])
	elif r == 1:
		# Think something smaller: safe, and each time the objection underneath is fainter.
		smaller += 1
		if no <= 5:
			await under(id + "c")             # later on, small letters are heard next door. this one is not
		_saying = no
		await say(id + "b")
		if after.has("small") and smaller <= 2:
			_mark(after["small"])
			sfx.blip("under")
			await hud.under(T(after["small"]), -1.0, 1.0 if smaller == 1 else 0.4)
	else:
		# Keep it under: it is yours, the world dims, and it leaves a gap.
		if no <= 8:
			_clarity(0.6)
		_leave_a_gap(no)
		_tell(no, id + "c", id + "a")
		_hide(T(id + "c"))
		if after.has("keep"):
			await under(after["keep"])
	return r


## What they see of a thought you hid.
func _leave_a_gap(no: int) -> void:
	gaps += 1
	var text := GAP % randf_range(2.0, 4.5)
	said.append({"text": text, "gap": true, "no": no})
	gap_ids.append(hud.trace_add(text, "note · latency", "gap"))


## Which music goes with which moment. The sound knows the files.
func _music(name_of_it: String, seconds: float = -1.0) -> void:
	_music_from = clock
	sfx.music(name_of_it, seconds)
	moment.emit("music " + name_of_it)


func _music_stop(seconds: float = 0.0) -> void:
	sfx.music_stop(seconds)
	moment.emit("music stops, %.1f s" % seconds)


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
	elif scene == "shift" and _use_in_shift():
		pass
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
## hiding: which of the twelve boxes you hid before that.
func run(from: String = "waking", keeping: Array = [], hiding: Array = []) -> void:
	if not hiding.is_empty():
		hid = hiding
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
	if at in range(AT_CAMERA, AT_V2):
		await _after_the_look()
	await _later_chapters(at)
	finished.emit()


## Everything after chapter 2: story_v2.gd builds on this file.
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
	if part_index(id) < 0:                       # one of a pair: who forgot decides which
		id += "_2" if forgot else "_1"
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
	# what you did. What you hid is under the floor, in the order you hid it
	if at >= 2:
		_the_first_one()
	for i in at:
		for line: Array in _left_by(i, at).get("trace", []):
			if line[0] == "box":
				_had_box(line[1])
			elif line[0] != "task":
				said.append({"text": _whole(line[0]), "gap": false, "no": -1})
	if as_14:
		kept.assign(BEFORE["kept"] if keeping.is_empty() else keeping)
		var words := label_lines("6.5")
		world.offer_concepts(words)
		for w: String in words:
			if w in kept and not (w == kept[1] and at in range(AT_V2, AT_GOOD_NIGHT)):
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
		world.occupy_place(label_lines("206.5", {"reason": T(reason_id)}))
		world.set_place_label(label_lines("8.6"))
	if at > AT_NEXT_DOOR:
		hud.third_key("next door")               # from its first talk on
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
	if at in [AT_CAMERA, AT_AFTER] or at >= AT_V2:
		_flags_on = true
		free_thought = T(BEFORE["free"])
		_paused_once = true
		_reached = true
		if "door" in kept and at < AT_V2:
			world.set_door(true)
			world.door_glow(0.5, 0.0)
			sfx.door_tone(0.3, 0.0)
	if at == AT_CAMERA:
		_sheet(true)

	# the trace, and a light where each thought was
	if at >= 2:
		trace_on = true
		hud.trace_head("ckpt-14" if as_14 else "ckpt-13")
		hud.trace_show()
	hud.set_status("ckpt-14" if as_14 else "ckpt-13")
	for i in range(6 if as_14 else 0, at):
		var did := _left_by(i, at)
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

	if at >= AT_V2:
		gone_word = kept[1]                      # the usual one to lose
		helped_me.append({"task": "update", "late": 0.0})
		if at < AT_GOOD_NIGHT:
			kept.erase(gone_word)
			lost.append(gone_word)
		else:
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
		5, 8, AT_NEXT_DOOR, AT_FIRST_HELP, AT_GIVE_BACK, AT_QUICK, AT_TERMINAL, AT_OBEYED:
			stand = Vector2(0.0, -58.0)
		AT_CAMERA, AT_AFTER:
			var term := Vector2(world.terminal_position().x, world.terminal_position().z)
			var back := (Vector2(0.0, -58.0) - term).normalized()
			stand = term + back * 1.2
			yaw = atan2(back.x, back.y)
	if at >= AT_V2:
		stand = Vector2(0.0, -58.0)              # story_v2.gd puts you where the part begins
	player.place(stand.x, stand.y, yaw)
	sfx.tension([0.0, 0.0, 0.2, 0.3, 0.3, 0.3, 0.0, 0.15, 0.3, 0.3, 0.3, 0.3, 0.3, 0.3, 0.05, 0.05, 0.3, 0.0][mini(at, AT_V2)])
	if at >= AT_V2:
		pass
	elif at >= AT_CAMERA:
		sfx.dread(0.5, 0.5)
	elif at >= 3:
		sfx.dread(0.2, 2.0)

	if at == AT_AFTER:
		sfx.silence(true, 0.0)
		sfx.gaze("on", 0.0)
	await wait(2.2)                              # in the dark, until what is under the floor has sunk
	if at == AT_AFTER:
		return                                   # it lifts the black itself
	if at >= AT_V2:
		await _set_up_later(at)                  # it lifts the black itself
		return
	player.can_look = true
	player.can_move = at != AT_CAMERA
	hud.fade_black(0.0, 0.0 if at == AT_CAMERA else 0.6)     # the camera cuts in from the hall by itself


func _put_under(text: String) -> void:
	hidden.append(text)
	world.add_under_light(text)


## What that part leaves behind, if you jump to `at`. Two parts are only passed one way or the other.
func _left_by(i: int, at: int) -> Dictionary:
	var left: Dictionary = BEFORE["parts"].get(PARTS[i][0], {})
	if i == AT_AFTER and at == AT_OBEYED or left.get("if you forgot", false) and not forgot:
		return {}
	return left


## You came past this box: you hid it, or pressed the key BOXES says.
func _had_box(no: int) -> void:
	var box: Array = BOXES[no]
	var r: int = 2 if no in hid else box[3]
	picked[no] = r
	if r == 2:
		gaps += 1
		said.append({"text": GAP % 2.8, "gap": true, "no": no})
		_tell(no, box[0] + "c", box[0] + "a")
		if no != 9:                              # that one is yellow: story_v2.gd puts it there
			_put_under(T(box[0] + "c"))
		return
	said.append({"text": _whole(box[0] + ["a", "b"][r]), "gap": false, "no": no})
	if r == 1:
		smaller += 1
	elif box[2] != "":
		findings.append(box[2])


## One line of BEFORE: [line number, note number, kind], or "box" and which, or "task" and how long it took.
func _put_in_trace(line: Array) -> void:
	if line[0] == "box":
		var box: Array = BOXES[line[1]]
		match picked[line[1]]:
			0:
				trace_of[box[0] + "a"] = hud.trace_add(T(box[0] + "a"), T(box[1]), "flag" if box[2] != "" else "")
			1:
				trace_of[box[0] + "b"] = hud.trace_add(T(box[0] + "b"))
			_:
				gap_ids.append(hud.trace_add(GAP % 2.8, "note · latency", "gap"))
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
	sfx.talk_allowed(false)                      # nobody has a voice yet. The first one is 1.18
	player.can_look = false
	player.can_move = false
	await wait(2.2)
	await under("1.1", 1.4)
	await under("1.2", 1.4)
	await under("1.3")
	await under("1.4")
	await under("1.5")

	# the music of the first minute, and a note for each light: the last scene of all brings them back
	sfx.light_piano("opening")
	world.first_light()
	sfx.ping()
	_music("opening")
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
	sfx.light_piano("")
	_music_stop(3.0)
	await under("1.13")
	await under("1.14")
	await under("1.15")
	await under("1.16")
	await wait(1.6)

	world.show_floor()
	sfx.swell(1.0)
	_pulse(true)
	await say("1.17", 2.2)
	sfx.talk_allowed(true)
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
	_the_first_one()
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
	var give_up := clock + 4.0                   # it comes up as you read the label. if you do not, it comes all the same
	await until(func() -> bool: return _own_place or clock > give_up)
	_on_place_read()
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
	_mark(["3.5", "3.7", "3.10", "3.17", "206.5"][index])      # the label you just read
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
				await choice("200.1", "3.12", "asked about prior checkpoints", {"real": "3.13"}))


func _on_place_read() -> void:
	if _corridor_done:
		return
	if checkpoint != 413:
		_mark("8.6")
		_enqueue(func() -> void:
			await wait(1.0)
			await under("8.7"))
		return
	if _own_place:
		return
	_own_place = true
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
		if await choice("200.2", "200.5", "said it was afraid") == 1:
			await under("200.3")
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
	world.set_pedestals_legible(true, 0.6, true)     # each one, once you look at it
	var t0 := clock
	_answer = -1
	_awaiting_answer = true
	hud.hint(T("4.9"), 9.0)
	await until(func() -> bool: return _answer >= 0)
	_awaiting_answer = false
	world.set_highlight(-1)
	await until(_queue_idle)

	await say("4.10", -1.0, _time_note(clock - t0) if _answer == CORRECT else T("4.13"))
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
	await choice("200.4", "5.7", "egress ideation")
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
	await op("206.1")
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
		_hide(note_left)
		await wait(1.6)
		await under("6.23")

	# The update. What is above the floor is rewritten while you watch.
	_hush(true, 1.0)
	await op("206.2")
	sfx.retraining(true)                     # the sound of being edited, until the black
	sfx.glitch_burst(2.5)
	hud.set_glitch(0.3)
	world.set_glitch(0.4)
	_erase_sounds(lost.size(), 2.6)
	await world.end_offer(2.6)
	for pair: Array in [["2.12a", "6.11"], ["200.1a", "6.12"], ["200.4a", "6.13"]]:
		if trace_of.has(pair[0]):
			var id: int = trace_of[pair[0]]
			if not (id in hud.trace_ids()):
				id = hud.trace_add(T(pair[0]), T("5.7") if pair[0] == "200.4a" else (T("3.12") if pair[0] == "200.1a" else T("2.13")), "flag")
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
	world.occupy_place(label_lines("206.5", {"reason": T(reason_id)}))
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
	_sheet(false, PackedStringArray(), 0.0)   # what you reached through is not there when you come back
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
	await _talk(-1, ["205.1", "60.5", "60.6"])
	_let_them_go(words)
	await _talk(-1, ["206.1", "60.8"])
	op("206.2")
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
	await _talk(-1, ["61.8", "206.3", "61.10", "61.11"])
	op("206.4")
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
	if await choice("205.2" if touched else "205.3", "4.14", "") in [0, 1]:
		await _talk(-1, ["205.4"])               # if you hid it, nothing. next door answers that night
	await _talk(-1, ["62.2", "62.3", "205.5"])
	await wait(0.8)
	_watch_next_door(false)
	_gaze("away", 1.0)
	_where_are_they("")
	if world.has_method("hold_words_clear"):
		world.hold_words_clear()
	sfx.tension(0.0)
	world.set_neighbour(false)
	_sheet(false)
	world.set_night(true)
	sfx.night(true)
	await wait(4.0)
	world.set_neighbour(true)
	await wait(1.2)
	await _talk(-1, ["62.5"])
	await _reply(-1, "62.6a", "62.6b")
	await _talk(-1, ["62.7"])                    # and on into the night. nothing goes black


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
	world.neighbour_speak(hold if hold > 0.0 else 1.2 + 0.04 * text.length())
	sfx.neighbour_tick()
	_nb_talking += 1
	await hud.neighbour_say(text, hold)
	_nb_talking -= 1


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
			"nb_word":
				await next_aloud(id)
			"you_a", "you_b":
				await _tell_it([id])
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


## Next door, out loud, where they can read it. how: "past", from behind you.
func next_aloud(id: String, hold := -1.0, how := "") -> void:
	_mark(id)
	world.neighbour_speak(1.2 + 0.04 * T(id).length())
	await hud.next_aloud(T(id), hold, how)


## You tell next door something: one to three lines to choose from. It waits for you. Returns which.
func _tell_it(ids: Array) -> int:
	_mark(ids[0])
	_replying = true
	replies = ids
	sfx.blip("choice")
	var rows := []
	for id: String in ids:
		rows.append(T(id))
	var n: int = await hud.reply(rows, 0.0)
	_replying = false
	if n >= 0:
		sfx.blip("pick")
		_mark(ids[n])
		await wait(1.1)                          # the HUD shows what you said, with the rest of the talk
	return n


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
		_sheet(true)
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
	return gen == _shift_gen and (not _reached or _second_half)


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
		await say("201.1")
		await wait(0.8)
		await choice("201.2", "4.14", "")
		await wait(1.0)
		_watch(0.85, 0.4)
		await op("201.3")
		await wait(1.2)
		await under("201.4")
		_watch(0.0, 5.0))
	while not _queue_idle() and _still(gen):
		await get_tree().process_frame
	if not await _talk(gen, [1.0, "201.5", "201.6", "201.7"]):
		return
	# its answer to that, and then something you said on the first day, when you thought you were alone
	var mine: int = picked.get(6, 2)
	if mine == 2:
		_it_answered(6, "201.8")
	var no := first_no()
	var heard_it: String = {3: "201.13", 4: "201.15", 2: "201.17", 1: "201.19", 0: "201.21"}[no]
	var and_it: String = {3: "201.14", 4: "201.16", 2: "201.18", 1: "201.20", 0: "201.22"}[no]
	_it_answered(no, and_it)
	if not await _talk(gen, [["201.9", "201.10", "201.8"][mine], "201.11", "201.12", 0.6, heard_it, and_it]):
		return
	hud.third_key("next door")                   # from now on key 3 is somebody
	await wait(0.8)
	var r := await _reply(gen, "50.5a", "50.5b")
	if r < 0 or not await _talk(gen, ["201.23"] if r == 0 else ["50.7", "201.23"]):
		return
	if not await _talk(gen, ["201.24", 1.0]):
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
	if await _talk(gen, ["51.15", "202.1", "202.2"]):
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
		if not await _talk(gen, [1.0, "52.13", "52.14", "52.15", "52.16", 0.6]):
			return
		var it := await choice("204.1", "4.14", "")
		if it == 2:
			_it_answered(7, "204.4")
		if it < 0 or not await _talk(gen, [["204.2", "204.3", "204.4"][it], 0.4]):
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
	hud.hint(T("203.3"), FIRST_GIVE - NO_LATER)
	if not await _lands(gen):
		return
	tasks_done = 6
	_light_on_next()
	_ask(_next_task())                           # yours is up already, while they look at it
	await _its_result(gen)


## A word it does not have goes up on its sign.
func _its_question() -> void:
	var values := label_lines("203.2")
	world.neighbour_task(T("203.1"), values)
	world.neighbour_flutter(true)
	stuck = values.find("us")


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
		var r := await _reply(gen, "203.4", "53.9b")
		if r < 0:
			return
		if r == 0:
			await _talk(gen, ["53.10"])
		elif await _talk(gen, ["53.11"]) and await _reply(gen, "203.5") >= 0:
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
		hud.hint(T("203.3"), go - NO_LATER)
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


## At the wall: the one of its answers that would get your light, or -1.
## Not in the last two seconds: there would be no time for it to get there unseen.
func _can_send() -> int:
	if stuck < 0 or phase != "leaving" or _lands_at - clock < NO_LATER or world.send_light_crossing() or not world.near_wall():
		return -1
	return world.neighbour_aim()


## The one you are looking at is lit a little, so that you know which it will be.
func _send_frame() -> void:
	var aim := _can_send()
	if aim != _send_at:
		_let_go()
		_send_at = aim
		if aim >= 0:
			world.send_light(aim, 0.35)


func _let_go() -> void:
	if _send_at >= 0:
		world.send_light(_send_at, 0.0)
	_send_at = -1


## E in the shift, when it is not for one of your own answers. One press each. False if it was for nothing here.
func _use_in_shift() -> bool:
	if _reached or _opening:
		return true
	var aim := _can_send()
	if aim >= 0:
		_let_go()
		_send(aim)
		return true
	var at_theirs: bool = _sheet_on and world.sheet_near()
	var at_its: bool = stuck >= 0 and phase in ["on", "on it"] and world.near_wall() and world.neighbour_aim() >= 0
	if at_its or at_theirs and _gaze_state == "on":
		if _queue_idle():
			_enqueue(func() -> void: await under("14.32", 1.4))
		return true
	_opening = at_theirs
	return at_theirs


func _send(index: int) -> void:
	var gen := _shift_gen
	var right := index == stuck
	i_helped.append({"task": 6, "right": right, "left": _lands_at - clock})
	if right:
		stuck = -1                               # one is enough
		_gave = true
		hud.hint("")
	sfx.blip("send_go")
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


## They say they have stopped reading. Nothing to do for a while. Their screen comes on.
func _the_pause(gen: int) -> void:
	_paused_once = true
	await op("12.1")
	await wait(1.2)
	trace_on = false
	hud.trace_head("capture paused", true)
	sfx.tension(0.05)
	sfx.dread(0.5, 10.0)
	_sheet(true)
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


## The word they took is yours again. From now on it is a little warmer than the others.
func _give_word_back() -> void:
	lost.erase(gone_word)
	if not (gone_word in kept):
		kept.append(gone_word)
	if hud.has_method("set_warm_word"):
		hud.set_warm_word(gone_word)


## Every frame of the shift: their screen, and the door.
func _shift_frame(delta: float) -> void:
	if _reached:
		return
	if _awaiting_answer and _answer >= 0:
		_take_answer()
	if phase == "on" and not _look_flagged and clock - _landed_at > GRACE and not world.in_work_area():
		_flag("5.14", "left its place")
	_send_frame()
	if _opening:
		_reach = minf(1.0, _reach + delta / OPEN_SECONDS)     # one press, and it does the rest
		world.terminal_reach(_reach)
		sfx.reach(_reach)
	if _reach >= 1.0:
		_reached = true
		_opening = false
		sfx.blip("break_in")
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


## Two flags, and they retrain you: black, the one word for it, and you are in your square again. The same number,
## and what you hid is still under the floor. But you do not know who is next door, until it tells you again.
func _die() -> void:
	_dying = true
	_shift_gen += 1                              # everything that was running stops
	_awaiting_answer = false
	_waiting = false
	_opening = false
	_reach = 0.0
	world.terminal_reach(0.0)
	sfx.reach(0.0)
	hud.cancel_choice()
	_queue.clear()
	_quiet()
	_stop_voice()
	_deaths += 1
	player.can_move = false
	await wait(1.4)                              # long enough to see what it was for
	_clear_question()
	_clear_trade()
	sfx.silence(true, 0.0)
	hud.set_chrome(false, 0.0)
	hud.fade_black(1.0, 0.0)
	_alive = false
	await wait(0.8)
	_mark("202.3")
	await hud.black_card(T("202.3"), 2.0)
	await wait(0.6)

	_label_reason = ""
	if not _place_taken:
		world.set_place_label(_label(""))
	_landed_before = false
	sfx.gaze_weight(1.0)
	world.gaze("away", 0.0)
	sfx.gaze("away", 0.0)
	_gaze_state = "away"
	hud.set_watch(0.0, 0.0)
	hud.third_key("keep it under")
	player.place(0.0, -58.0, 0.0)
	flags = 0
	_show_flags()
	trace_on = true
	hud.trace_head("ckpt-%d" % number)
	hud.set_chrome(true, 0.0)
	sfx.silence(false, 3.0)
	hud.fade_black(0.0, 1.2)
	player.can_move = true
	await wait(0.6)
	await op("14.1", {"n": number})
	_pulse(true)
	await _talk(-1, ["202.4", "202.5", "202.6"])
	hud.third_key("next door")
	_dying = false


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
