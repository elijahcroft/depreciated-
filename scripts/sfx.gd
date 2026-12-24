extends Node
## All sound. Every sound is synthesised, once, at the start. The music is not: that is files, in
## audio/, and so are the piano notes some lights have. A file that is missing is silent.
## Every function is safe to call at any time, including before start().
##
## Buses:  SfxBed (hush) -> SfxGame (off in the camera room) -> SfxMain (silence, mute) -> Master
##         SfxCam (the camera's microphone) ------------------^
##         SfxMusic ------------------------------------------^
## The only bus effect is a limiter on SfxMain. It is a safety net for pile-ups, and a browser
## build may ignore it; nothing else depends on an effect.
##
## Loudness: the number after each sound's name in _build_shots() is its peak at the output,
## 0..1. To make one sound louder or softer, change that number and nothing else.

const RATE := 44100
const HALF_RATE := 22050      # for sounds with nothing much above 4 kHz: half the work at startup
const SLOW_RATE := 11025      # for the loops and the swell
const PEAK := 0.8             # every buffer is stored at this peak; its real loudness is a gain
const DECAY_FLOOR := 0.003    # where an exponential decay ends, relative to its start
const LOOP_PAD := 4           # spare samples either side of a loop, for the resampler

const ROOM_FADE := 7.0
const LOW_LEVEL := 0.135      # the weight: two saws under the low-pass, mostly below 150 Hz
const HUM_LEVEL := 0.075      # quiet partials well above it, which small speakers can play
const AIR_LEVEL := 0.12       # soft filtered noise
const CUTOFF_CALM := 130.0    # what the saws are filtered to; tension fades in the rest,
const CUTOFF_TENSE := 650.0   # up to here
const TENSION_LEVEL := 0.055  # each of the two sines
const TENSION_FADE := 2.0
const HUSHED := 0.012         # what is left of the bed when hushed
const DOOR_LEVEL := 0.2       # each of its two layers
const MOTION_LEVEL := 0.07
const TYPING_RATE := 28.0     # ticks per second

const WATCH_LOW := 0.24       # being looked at: a hollow low presence,
const WATCH_HIGH := 0.035     # a thin cold line, like ears ringing,
const WATCH_NEAR := 0.1       # and, past a third, something close
const WATCH_DUCK := 0.55      # how much of the room falls away under it

const GAZE_LEVEL := 0.27      # the hard light on you: a steady electric tone
const GAZE_THIN := 0.1        # what is left of the room just before it lands
## Knocks while it returns: the gap is always this share of the time left, within limits.
const GAZE_GAP := 0.17
const GAZE_GAP_MIN := 0.2
const GAZE_GAP_MAX := 1.7

## The retraining: a machine that does not hurry. Your voice (the note of your own word tick, and
## two others) is moved one notch per press towards the chord the next checkpoint wakes up to.
const RETRAIN_SECONDS := 12.0 # until it has finished with you; then it just keeps going
const RETRAIN_PRESS := 0.94   # seconds between presses: never faster, never slower
const RETRAIN_FEED := [0.52, 0.66, 0.8]     # where in that gap the feed clicks
const RETRAIN_FROM := [260.0, 275.5, 369.0]
const RETRAIN_TO := [261.6, 329.6, 392.0]
const RETRAIN_VOICE := 0.1    # each of the three
const NOW_SECONDS := 45.0     # retraining_now: how long until it would have finished with you
const NOW_HUSHED := 0.28      # how much of it is left while someone is talking over it
const STUN_WAIT := 1.4        # after it is stopped: nothing for this long,
const STUN_SECONDS := 5.0     # then the room comes back, this slowly
const STUN_RING := 0.045
const NIGHT_PARTS := [0.4, 0.4, 0.5, 0.5, 0.1, 0.1]      # what night leaves of each part of the room
const NIGHT_WARM := 0.05
const SWEEP_LEVEL := 0.3
const SWEEP_PASS := 9.0       # how long world.sweep() takes; the rest of sweep()'s time is the approach
const NEXT_DOOR_FROM := 0.56  # how far through the pass the sweep is over next door, not you
const WAIT_ROOM := 1.2        # waiting: the room comes up a little past where it was,
const WAIT_THREAD := 0.1      # and this much of the light is still there
# What the label says, as a rhythm. The first stops where a first flag's does
const LABEL_BEGUN := "ckpt-14/reason: left its pl"
const LABEL_DONE := "ckpt-14/reason: left its place."
const SELF_SECONDS := 3.0
const ALONE_SECONDS := 1.1
const SHUT_OFF_SECONDS := 2.9 # until the silence after shut_off is complete
const HOLD_LEVEL := 0.23
const HOLD_NOTE := 220.0
const VOICE_NOTE := 262.0     # the pitch the voice loops are made at

## What the dread layer can do, and the level it needs before it will.
const DREAD_EVENTS := {"far_shift": 0.0, "far_settle": 0.0, "far_steps": 0.15, "far_groan": 0.3,
	"far_voice": 0.4, "stop": 0.5, "breath": 0.75}
const NIGHT_DREAD := 0.8      # how loud they are at night, next to what they are by day
const NIGHT_FIRST := [15.0, 40.0]       # seconds until the first of them, once the story asks,
const NIGHT_GAP := [80.0, 160.0]        # and between them
const NIGHT_EVENTS := ["far_shift", "far_settle", "far_steps"]
const NIGHT_SETUP := 5.0      # dread() this soon after night(true) is part of the change of scene: not heard

# Where things are, as the yaw at which you would be facing them (0 looks down the hall, PI / 2 is
# left), from the square.
const NEXT_DOOR := 1.24
const SWEEP_SIDE := -PI / 2.0
const CORRIDOR := PI
const EARS := 8               # placed sounds at once
const BEHIND_QUIET := 0.12
const BEHIND_DULL := 0.65     # how much of a sound behind you is its muffled copy, if it has one
const HAS_DULL := ["its_note", "its_say0", "its_say1", "its_say2", "its_say3", "note_small", "note_flat", "flat_say",
	"seven_note", "seven_say0", "seven_say1", "seven_say2", "seven_say3"]
# made on the left, or leaving to it, or coming from it
const AT_NEXT_DOOR := ["flare", "send_go", "send_land", "outside_help", "catch_roll", "catch_send"]

const DREAD_AIR := 0.13
const DREAD_THIN := 0.5       # how much of the room it empties

const REACH_VOICE := 0.3
const REACH_THREAD := 0.09

## Next door has one note. Nothing else in the game uses this pitch, on purpose.
const HUNT_RUSH := 0.36        # the air it pushes ahead of it when it comes for you
const TURN_BEAT := 0.5        # it has stopped, and has not turned yet
const ITS_NOTE := 587.3
const WALL_LEVEL := 0.2       # the watchers' tone, heard through the wall
const WALL_DUCK := 0.25       # how much of the room it takes
const HELP_LONGEST := 6.0     # a crossing nobody ends stops by itself
const SEND_VOICE := 0.24

const CAM_AIR := 0.095        # air handling
const CAM_RACKS := 0.02       # the servers' fans: a higher, denser rush,
const CAM_HUM := 0.1          # and their hum
const CAM_HISS := 0.012
## The small sounds people make in there; one listed twice comes up twice as often.
const CAM_MOVES := ["cam_pen", "cam_pen", "cam_pen", "cam_step", "cam_step", "cam_step",
	"cam_shift", "cam_shift", "cam_beep", "cam_beep", "cam_chair"]
const CAM_SERVO := 0.05
## The build before someone looks up. For each part of the lab: when it starts to go, when it has
## gone, and what is left of it. Air, the microphone's hiss, the racks' fans, their hum. The hiss
## comes up instead, as a cheap microphone does when a room goes quiet.
const BUILD_PARTS := [[1.6, 3.4, 0.0], [2.0, 4.6, 1.7], [0.8, 2.2, 0.0], [2.6, 4.4, 0.1]]
const BUILD_LOW := 0.075      # the void's own room tone, arriving under the lab
const BUILD_SECONDS := 5.0
const SEEN_SECONDS := 2.0

## The search: something cold feeling about under the floor.
const SEARCH_TONE := 0.3      # a bar, when it is right at your light
const SEARCH_WIPE := 0.17     # what it does while it moves
const SEARCH_STILL := 0.08    # that it is down there at all
const SEARCH_STEP := 0.55     # metres between its taps
const SEARCH_DUCK := 0.8      # how much of the room it takes,
const SEARCH_LIGHT := 0.9    # and of the watchers' light, which has gone down there to look
const SEARCH_SECOND := 1.26   # the second bar is a third higher: you can always tell which is which
const SEARCH_HERE := 0.5      # metres: this near is as near as it gets
const TOUCH_LEVEL := 0.4
const SEARCH_WALL := 0.24
const CLEARING_LEVEL := 0.2
const OUTSIDE_LEVEL := 0.07

## The hall of desks. HALL_PARTS: how much of each part of the lab there is in the other pictures.
const DESKS_FAR := 0.36
const DESKS_NEAR := 0.36
const HALL_PARTS := {"desks": [0.4, 0.7, 0.15, 0.15], "self": [0.0, 1.3, 0.0, 0.0], "empty": [0.6, 1.0, 1.0, 1.0]}
const SELF_LOW := 0.45
const DESKS_LINE := "There are so many of them."

## Chapter 5. When each part of the room goes as thin() rises: the hiss with the first true thing, then
## the second saw, and with it the beating; the first; the second hum; and last of all one still note.
const THIN_PARTS := [[0.4, 0.6], [0.2, 0.4], [0.8, 1.0], [0.6, 0.8], [0.0, 0.2], [0.0, 0.2]]
const REVIEW_LEVEL := 0.06
const LIFT_LEVEL := 0.13
const SAID := [329.6, 293.7, 246.9, 220.0, 196.0]       # five true things, going down to where it rests
const SAID_BASE := 293.7
const WIDE_LEVEL := 0.12
const SEVEN_NOTE := 415.3     # ckpt-7. As far from next door's as a note can be
const SMALL_LEVEL := 0.2
## Seven lights: up a scale, one step at a time. The sixth is not played, and the seventh wants an eighth.
const COUNT_NOTES := [784.0, 880.0, 987.8, 1046.5, 1174.7, 0.0, 1480.0]

## The player's own light. Its note is one the room leaves free, or it would have to be louder.
const SELF_LEVEL := 0.042
const SELF_GAP := [1.3, 2.7]  # seconds from one to the next, never the same twice: nothing to tap along to
const SELF_HOLD := 0.25       # it holds its breath this fast,
const SELF_BREATHE := 1.6     # and lets it go this slowly

## The second half (docs/PART15_BUILD.md, b.5).
const UP_THE_HALL := 0.0      # the far wall, and the way out
const FAR_SLIDE := 0.3        # the far wall, while it moves at an ordinary speed,
const FAR_AIR := 0.085        # and what comes in while it stands open
const TALL_LEVEL := 0.26      # next door itself, walking, at the moment it passes you
const TALL_STILL := 0.45      # what is left of that when it stands
const TALL_WALL := Vector2(-10.0, -4.5)        # from you to the place it comes out of the wall,
const TALL_EDGE := Vector2(0.0, -48.0)         # and to the edge of the black
const PRESS_LEVEL := 0.17
const PRESS_ROUGH := 0.12     # the hard part of it, which comes late
const PRESS_DUCK := 0.75      # how much of the room it takes
const CREEP_LEVEL := 0.13
const CREEP_FROM := 11.0      # metres away at 0,
const CREEP_TO := 0.9         # and at 1: one step
const CREEP_STEP := 0.5
const SHEET_LEVEL := 0.17
const SHEET_AT := Vector2(8.4, -8.4)   # their screen, from the middle of your square, in metres
const SETTLE := 35            # milliseconds after a cut, and a mix: until nothing can still be on its way out
const AT_ONCE := 1000000.0

## Music. All of it was written and balanced together (music/scene/cues.md): one level for everything.
const MUSIC_AT := "res://audio/"
const MUSIC_LEVEL := 0.9       # (the loudest moment of STAY 16 stays under the limiter, with the lights on top)
const MUSIC_LAYERS := 5
const MUSIC_WRAP := 64        # samples a looping file has too many (tests/sfx_prepare.py)
const MUSIC_OUT := 0.5        # what was playing, when something else begins
const MUSIC_GO := 1.0         # what was playing, when you have seen it
const MUSIC_WAY := 0.35       # what is left of it while next door says something
const MUSIC_FAR_DB := -10.0
## The two endings: next door's note has to be noticed there by somebody who is not waiting for it.
const SINK_IN := 0.5          # the music sinks before the note, and not when it is there already
const SINK_BACK := 2.5
const SINK_WAIT := 1.2        # the note did not come: up again
const SINK_GLASS := 0.5       # lights that are found meanwhile
const SINK_WALL := 0.4       # the way out, closing
const SINK_TALL := 0.3       # and what next door hums when it stands beside you: that is the same note
const LONG_NOTE_IN := 1.0     # the long note, if something is laid over it and it was not there yet
const LONG_NOTE_BACK := 3.0   # and when it has the place to itself again
const HOLD_IN := 1.0          # the one note that waits in LEAVE 15
const ROOMS_GO := [12.0, 7.0] # after music_go(): when the rooms begin to go away, and how long it takes them
const LAST_THROW := 5.0       # seconds the small light is on its way home, the last time,
const LAST_AIR := 0.3         # and what is left of the room and the way out meanwhile, so that you can hear it go
const TUNED := 0.63           # the room's F and C, down to A and E
const TUNE_IN := 2.0
## The other one is "stay_16_first_word_25s". Only the one in use is in audio/.
const FIRST_WORD := "stay_16_first_word_10s"
## files: all of them start together, as layers of one sound. on: how many of them are heard from the start.
## in: how it comes up, in seconds. from: where the files are started. (The first note is 0.05 s in, and we
## are called when it should sound.) far: the layer music_far() turns down. way: what is left of it while
## next door speaks, if not MUSIC_WAY. hold: the one note music_hold() goes down to. go: what music_go() goes
## on to. sinks: it goes down slowly for next door's note, and comes back slowly: see note_soon().
## over: it is laid over the long note of that moment, which goes on under it and is there after it. low: how much
## of the long note there is meanwhile, and until which second. alone: their light and the wall keep still for it.
const MUSIC := {
	"opening": {"files": ["01_opening_loop"], "in": 4.0},
	"catch": {"files": ["02_catch_loop"]},
	"night": {"files": ["05_12_catch_slow_loop"]},
	"forgetting_next_door": {"files": ["07_forgetting_next_door"], "way": 0.07},
	"forgetting_you": {"files": ["07_forgetting_you"], "way": 0.07},
	"again": {"files": ["09_it_comes_back", "02_catch_loop"], "on": 2},
	"evening": {"files": ["05_12_catch_slow_loop"]},
	"telling": {"files": ["stay_14_layer1_floor", "stay_14_layer2_your_voice", "stay_14_layer3_strings",
		"stay_14_layer4_running", "stay_14_layer5_sky"], "in": 0.5},
	"let_go": {"files": ["stay_15_one_note_loop"], "way": 0.22, "sinks": true},
	"lines_going": {"files": ["stay_15_lines_going"], "over": "let_go", "from": 0.03, "way": 0.22, "sinks": true},
	"goodbye": {"files": ["stay_15_goodbye"], "over": "let_go", "from": 0.03, "way": 0.8, "low": [0.5, 8.5], "alone": true},
	"first_word": {"files": [FIRST_WORD, "next_door_yellow_1_too_far_E5", "next_door_yellow_2_back_Cs5"], "on": 3, "from": 0.03},
	"walk": {"files": ["leave_14_walk_1_next_door", "leave_14_walk_2_steps"], "on": 2, "far": 1, "way": 0.28},
	"outside": {"files": ["leave_15_behind_you_1_opening", "leave_15_behind_you_2_thinning"], "on": 2, "from": 0.03, "way": 0.09, "sinks": true,
		"hold": "leave_15_one_note_loop", "go": "leave_15_behind_you_3_yes"},
}
const MUSIC_ROUND := ["01_opening_loop", "02_catch_loop", "05_12_catch_slow_loop", "stay_14_layer1_floor", "stay_14_layer2_your_voice",
	"stay_14_layer3_strings", "stay_14_layer4_running", "stay_14_layer5_sky", "stay_15_one_note_loop", "leave_14_walk_1_next_door",
	"leave_14_walk_2_steps", "leave_15_one_note_loop"]      # those that go round
## What comes in later than the rest of its moment has this many seconds of silence in front of it, in the
## file itself. So nobody has to start it at the right time: it starts with the others, and falls where it
## should to the sample, in a browser too. (The two yellow ones are next door's light in STAY 16: too far,
## and back. In "stay_16_first_word_25s" they are at 23.08 and 24.03.)
const MUSIC_LATE := {
	"02_catch_loop": 7.6,
	"leave_15_behind_you_2_thinning": 8.89,
	"next_door_yellow_1_too_far_E5": 7.75,
	"next_door_yellow_2_back_Cs5": 8.7,
}
const STEP_BACK := "stay_14_step_back"
## The note that is missing at the end of STAY 16. blip("home") is silent until home_on is true: whether it is
## heard when the yellow light becomes the word, or nothing is, is for the owner to say.
const HOME := "stay_16_home"

## The two small voices, yours and next door's: a touch for each syllable. See talk().
## Which of the three ways they speak: 1 touched, 2 hummed, 3 whispered (music/render_talk.py makes them).
const TALK := 1
const TALK_YOU := 0.22        # how loud, each of them. The files are all the same to the ear
const TALK_NEXT := 0.26
const TALK_IN_MUSIC := 0.8    # and what is left of that while there is music
const TALK_WORN := 0.65       # or after many lines, one close upon the other. It is back after
const TALK_REST := 25.0       # so many seconds without any
const TALK_FRAMES := 3308     # one touch in the file
const TALK_TAKES := 4         # of every note: two for a syllable that is stressed, two softer ones
const TALK_FLAT := 16         # next door's, when it has forgotten you
const TALK_APART := 0.171     # seconds from one touch to the next, at least: less than six in a second
const TALK_LONGEST := 1.6     # for words that are there at once
const TALK_OVER := 0.5        # and when they are written faster than anybody speaks, it goes on for as long as this
const TALK_LEFT_OUT := 0.12
const TALK_OUT := 0.07        # talk_stop()
## Next door is a little slower. It begins after the scrap of its hum that is in front of every line.
const TALK_BEAT := {"you": 0.185, "next": 0.205}
const TALK_AFTER := {"you": 0.05, "next": 0.26}
const TALK_ASKS := ["are", "is", "do", "does", "did", "who", "what", "where", "when", "why", "how", "can", "could"]

## Lights that play the piano: your five notes, in two octaves. There is no D. D is home, and that is
## not yours to find.
const PIANO_KEYS := {"A4": 440.0, "B4": 493.9, "Cs5": 554.4, "E5": 659.3, "Fs5": 740.0,
	"A5": 880.0, "B5": 987.8, "Cs6": 1108.7, "E6": 1318.5, "Fs6": 1480.0}
## The tune, being found. | is a breath. . is the gap in the tune.
const PIANO_TRYING: Array[String] = ["Fs5", "|", "Fs5", "E5", "|", "Fs5", "E5", "A4", "|", "Fs5", "E5", "A4", "B4", "|"]
const PIANO_ROUND: Array[String] = ["E5", "Fs5", "E5", "B4", "|", "A4", "B4", "E5", "Cs5", "|", "Fs5", "E5", "A4", "B4", ".", "Cs5", "|",
	"E5", "Fs5", "A5", "Fs5", "|", "B5", "A5", "E5", "Fs5", "Cs5", "|", "E5", "B4", "A4", "Cs5", "B4", "|",
	"Fs6", "E6", "A5", "B5", ".", "Cs6", "|", "B5", "A5", "Fs5", "E5", "Cs5", "|"]
const PIANO_GAP := 0.5        # after a note, no other for this long,
const PIANO_LEFT_OUT := 1.0   # or this long where one is missing,
const PIANO_BREATH := 1.5     # or this long
const PIANO_FORGET := 4.0     # nobody looked round: the phrase begins again
const PIANO_LATE := 0.045
const PIANO_RINGING := 4
const PIANO_SOFT := -6.0      # in the endings, in decibels
const PIANO_GLASS := 0.45     # what is left of the glass
## Which notes go with the music. [until this second of the file, first letters, seconds between two]
const PIANO_WHEN := {
	"stay_16_first_word_10s": [[0.5, "", 0.0], [2.6, "FEA", 0.3], [4.2, "FEABC", 0.3], [6.4, "FEAB", 0.3], [8.6, "EB", 0.3]],
	"stay_16_first_word_25s": [[0.5, "", 0.0], [2.7, "FEA", 0.3], [7.0, "FEABC", 0.3], [9.5, "FEAB", 0.3], [12.5, "EA", 0.3],
		[14.2, "E", 0.3], [15.6, "EA", 0.3], [18.1, "EAB", 0.3], [21.7, "FEAB", 0.3], [23.9, "EB", 0.3]],
	"leave_15_behind_you_1_opening": [[3.2, "FEAB", 0.3], [8.9, "EA", 0.3], [60.0, "FEAB", 1.6]],
}

## Where next door used to speak. The room leans back, waits, and comes to again.
const HOLE_LEFT := 0.1
const HOLE_IN := 0.28
const HOLE_OUT := 1.1

const BUS_MAIN := &"SfxMain"
const BUS_BED := &"SfxBed"
const BUS_GAME := &"SfxGame"
const BUS_CAM := &"SfxCam"
const BUS_MUSIC := &"SfxMusic"

const VOICES := 16
const TYPE_VOICES := 6
const CAM_VOICES := 8
const OVER_VOICES := 4
const LIGHT_VOICES := 16
const LIGHTS_PER_FRAME := 3

const SHOTS := ["word", "under", "echo", "op", "choice", "pick", "trace",
	"arrive", "settle", "sink", "rise", "erase", "white", "surface",
	"living", "gaze_land", "caught",
	"task", "right", "wrong", "break_in",
	"help_overshoot", "help_land", "send_go", "send_land", "outside_help", "flare",
	"word_lost", "word_kept", "sweep_stop", "sweep_go", "catch_roll", "catch_rest", "catch_send",
	"catch_burn", "morning",
	"screen_line", "red_out", "search_knock", "goodbye", "word_burn", "gap", "told"]
## Heard in the camera room as well as in the game.
const OVER_SHOTS := ["cam_on", "cam_off", "overheard", "cam_switch", "lab_lamp"]

## The lights' notes: G A B D E over two octaves. Any order sounds deliberate, and the
## first light's ping (E and B) and the swell (A and E) belong to the same set.
const LIGHT_BASE := 1174.7
const LIGHT_NOTES := [784.0, 880.0, 987.8, 1174.7, 1318.5, 1568.0, 1760.0, 1975.5, 2349.3]

var streams := {}             # name -> AudioStreamWAV
var gains := {}               # name -> linear gain that plays it at its intended loudness
var home_on := false          # see HOME

var _unbuilt: Array[Callable] = []      # sounds not needed yet: made one group a frame after startup
var _rate := RATE             # the rate _build_shots() is working at just now
var _started := false
var _muted := false
var _built := false
var _room: Array[AudioStreamPlayer] = []
var _open: Array[AudioStreamPlayer] = []      # the saws' upper part, let in by tension
var _tense: Array[AudioStreamPlayer] = []
var _watch: Array[AudioStreamPlayer] = []
var _cam: Array[AudioStreamPlayer] = []
var _door: Array[AudioStreamPlayer] = []
var _gaze: AudioStreamPlayer
var _motion: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _type_voices: Array[AudioStreamPlayer] = []
var _light_voices: Array[AudioStreamPlayer] = []
var _cam_voices: Array[AudioStreamPlayer] = []
var _over_voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _next_type := 0
var _next_light := 0
var _next_cam := 0
var _next_over := 0
var _last_note := -1
var _light_frame := -1
var _lights_this_frame := 0
var _motion_target := 0.0
var _motion_now := 0.0
var _motion_age := 0.0
var _typing := false
var _typing_wait := 0.0
var _glitches: Array[Tween] = []
var _gaze_state := "away"
var _gaze_total := 1.0        # returning: how long it takes; away: how long the room takes to come back
var _gaze_left := 0.0         # returning: until it lands; on: until the silence breaks
var _gaze_knock := 0.0
var _gaze_from := 1.0         # how full the room was when it started coming
var _gaze_room := 1.0         # what the gaze leaves of the room,
var _gaze_rest := 1.0         # of the watch layer and the door,
var _gaze_tone := 0.0         # and how much of itself is heard
var _gaze_beat := 0.0         # turned: until it moves again
var _gaze_rush := 0.0
var _rush: AudioStreamPlayer
var _gaze_wall_from := 0.0    # leaving: how much of it was there already
var _gaze_wall := 0.0         # how much of it is over at the left wall, travelling
var _gaze_from_wall := false  # it is coming from next door
var _wall: AudioStreamPlayer
var _helping := false
var _help_time := 0.0
var _help_wait := 0.0
var _help_back := false       # it has gone too far and is hurrying back
var _send := 0.0
var _send_heard := 0.0
var _send_gone := false
var _send_wait := 0.0
var _send_voice: AudioStreamPlayer
var _voice_raw: Array[AudioStreamPlayer] = []
var _voice_clean: Array[AudioStreamPlayer] = []
var _sand: AudioStreamPlayer
var _retraining := false
var _retrain_time := 0.0
var _retrain_beat := 0.0      # seconds since the last press
var _retrain_fed := 0
var _retrain_done := 0.0      # 0..1: how much of you has been moved, in notches
var _retrain_hole := 0.0      # everything stops for this long when a word is taken
var _stutter_left := 0
var _stutter_wait := 0.0
var _stutter_pitch := 1.0
var _retrain_now := false      # no build: they have simply started
var _retrain_give := 0.0      # it draws back this much longer, so that next door can be heard
var _stun := 1.0              # what the retraining, and having been stopped, leave of everything else
var _stun_time := 0.0
var _ring: AudioStreamPlayer
var _hold := 0.0
var _hold_heard := 0.0
var _hold_age := 0.0
var _hold_wait := 0.0
var _hold_voice: AudioStreamPlayer
var _last_say := -1
var talk_as := TALK           # (the tests, and whoever wants to compare)
var _talkers := {}            # "you", "next" -> Talker
var _talk_may := true
var _talk_worn := 0.0
var _talk_low := 1.0          # what the music leaves of them
var _faced := false           # nobody has said which way you face: left is the left ear, always
var _yaw := 0.0
var _ears: Array[Array] = []  # each: left player, right player, behind player
var _ear_at: Array[Vector2] = []        # for each: bearing, volume
var _next_ear := 0
var _wall_right: AudioStreamPlayer
var _sweep_right: AudioStreamPlayer
var _sweep_near := 0.0        # what the pass sounds like on the side it is on,
var _sweep_bearing := 0.0     # and which side that is
var _weight := 1.0
var _gaze_near := 0.0         # how close it had come when it stopped
var _gaze_resumed := false
var _sweep_there := false     # it is next door that is being held
var _silenced := false
var _alone_next := ""          # out of silence it has to wait a moment: see _alone()
var _alone_wait := 0.0
var _alone_seconds := 0.0
var _self_sides: Array[PackedFloat32Array] = []
var _label := ""              # what is still to be typed on it
var _label_step := 0.0
var _label_wait := 0.0
var _night_age := 0.0
var _night_open := false      # the story has asked for far-off sounds at night
var _night_warm: AudioStreamPlayer
var _sweep: AudioStreamPlayer
var _sweep_wall: AudioStreamPlayer
var _sweeping := false
var _sweep_time := 0.0
var _sweep_total := 0.0
var _sweep_held := false
var _sweep_count := 0.0
var _ending := 0.0            # a model is being shut off: until there is nothing left at all
var _dread_air: AudioStreamPlayer
var _dread_wait := 0.0
var _dread_held := 0.0
var _dread_last := ""
var _dread_stop := 0.0        # the room has stopped, as if listening
var _dread_next := ""         # what is about to be heard,
var _dread_lead := 0.0        # in how long,
var _dread_open := 0.0        # and how long the room stays drawn back for it
var _dread_dip := 0.0
var _reach_layers: Array[AudioStreamPlayer] = []
var _reach := 0.0
var _reach_open := false
var _reach_room := 1.0
var _reach_wait := 0.0
var _cam_on := false
var _cam_build := false
var _cam_build_time := 0.0
var _cam_low: AudioStreamPlayer
var _cam_hit := false         # someone has looked: the next cut makes no sound of its own
var _servo: AudioStreamPlayer
var _servo_speed := 0.0
var _servo_age := 1.0
var _cam_quiet := 0.0         # seconds until anyone in the room makes a sound again
var _cam_key_wait := 0.0
var _cam_keys_left := 0
var _cam_move_wait := 0.0
var _cam_last_move := ""
var _search_on := false
var _search_there := 0.0      # how much of it there is
var _search_fade := 0.6
var _search_still: AudioStreamPlayer
var _bar_at: Array[Vector2] = [Vector2.INF, Vector2.INF]       # from your light, in metres
var _bar_was: Array[Vector2] = [Vector2.INF, Vector2.INF]
var _bar_age: Array[float] = [9.0, 9.0]        # seconds since anyone said where it is
var _bar_heard: Array[float] = [0.0, 0.0]
var _bar_speed: Array[float] = [0.0, 0.0]
var _bar_pitch: Array[float] = [1.0, 1.0]
var _bar_walked: Array[float] = [0.0, 0.0]
var _bar_side: Array[float] = [0.0, 0.0]
var _bar_layers: Array[Array] = []             # each: tone, its twin, wipe, its twin
var _touch := 0.0
var _touch_heard := 0.0
var _touch_layers: Array[AudioStreamPlayer] = []
var _nb_search: Array[AudioStreamPlayer] = []  # the same under next door
var _nb_search_time := 0.0
var _nb_search_total := 0.0
var _nb_search_tap := 0.0
var _nb_search_ran := 0                        # how often its light has had to run
var _nb_search_feet := 0
var _nb_search_foot := 0.0
var _clearing: Array[AudioStreamPlayer] = []
var _clearing_time := 0.0
var _clearing_total := 0.0
var _outside: Array[AudioStreamPlayer] = []
var _hall := ""               # which picture it is, if it is not the lab
var _desks: Array[AudioStreamPlayer] = []      # rows and rows, and the nearer ones
var _desk_text := ""          # what they are all typing
var _desk_step := 0.0
var _desk_wait := 0.0
var _desk_key_wait := 0.0
var _desk_back := 1.0         # 0..1: how many of them have gone back to work
var _desk_back_time := 0.0
var _review: AudioStreamPlayer
var _lift := 0.0
var _lift_heard := 0.0
var _lift_down := false
var _lift_voice: AudioStreamPlayer
var _cross_where := 0.0
var _cross_moving := false
var _cross_wait := 0.0
var _who := 6                 # who lives next door
var _last_update := false
var _dropped := false
var _wide: Array[AudioStreamPlayer] = []
var _wide_quiet := 0.0        # it holds its breath this much longer: there is something behind you
var _wide_room := 1.0
var _small: AudioStreamPlayer
var _job := false             # you are the one at the screen
var _leaving: Array[Array] = []                # who goes home: when, what, how loud, how high
var _leaving_time := 0.0
var _let_go_sides: Array[PackedFloat32Array] = []
var _self: Array[AudioStreamPlayer] = []       # two, because each is still going when the next begins
var _self_loud: Array[float] = [0.0, 0.0]
var _self_next := 0
var _self_to := 0.0
var _self_now := 0.0
var _self_wait := 0.0
var _self_caught := 0.0       # it has skipped: until it is there again
var _self_only := 0.0         # the sweep is here, and there is nothing else
var _hole := 0.0              # what is left of a hole's wait,
var _hole_on := false
var _hole_deep := 0.0         # and how far back the room is just now
var _room_off := false        # there has been a cut(): no room until somebody asks for it
var _note_wide_sides: Array[PackedFloat32Array] = []
var _note_open_sides: Array[PackedFloat32Array] = []
var _hushed := false          # and none of your own small sounds either
var _room_due := -1.0         # it was asked for before the old one was gone
var _settling := false        # the buses may not yet be as _level says they are,
var _bed_settling := false    # or only the room's
var _settling_since := 0
var _decks: Array[Deck] = []
var _piano: Array[Deck] = []
var _music_files := {}
var _music_now := ""
var _music_gone := false      # music_go() has been called
var _music_deck: Deck         # what is playing now. The others are on their way out,
var _music_long: Deck         # except the long note, if this is laid over it
var _music_held := false      # music_hold() has been called
var _music_low := 1.0         # the least there was of _music_way since it was last whole
var _press_still := false     # their light, pressing, keeps still
var _press_there := 1.0
var _wide_goes := false       # outside goes with the rooms
var _air_quiet := 0.0         # the room holds its breath this much longer, for the last throw
var _air_there := 1.0
var _music_layers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _music_layers_to: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _music_layers_speed: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
var _music_far := 0.0
var _music_far_to := 0.0
var _music_way := 1.0         # (squared, like every fade of the music)
var _music_way_left := 0.0
var _music_age := 0.0         # seconds since the moment began
var _in_tune: Array[AudioStreamPlayer] = []    # the parts of the room that have a note in them
var _tuned := 0.0
var _piano_mode := ""
var _piano_at := 0
var _piano_phrase := 0
var _piano_gap := 0.0
var _piano_age := 99.0        # since the last note,
var _piano_idle := 0.0        # and since anybody looked anywhere
var _piano_last := 4
var _piano_view: Variant = null
var _piano_due := -1.0
var _piano_due_note := ""
var _piano_glass_left := 0.0  # some of the glass that went with it may still ring
var _exact := false           # everything next door does is flat and exact
var _from := NAN              # where next door is, if it is not in its room
var _far_to := 0.0
var _far_now := 0.0
var _far_speed := 0.0         # how much of the opening in a second
var _far_slide: Array[AudioStreamPlayer] = []
var _far_body: AudioStreamPlayer
var _far_air: Array[AudioStreamPlayer] = []
var _far_heard := 0.0
var _far_under := 1.0         # less of it while next door's note is there
var _tall_under := 1.0        # and what next door hums
var _far_stale := false       # there has been a cut since it moved
var _tall: Array[AudioStreamPlayer] = []       # its hum and its twin, its air and its twin
var _tall_to := -1.0
var _tall_at := -1.0
var _tall_moving := false
var _tall_heard := 0.0
var _tall_walk := 0.0
var _tall_time := 0.0
var _press: Array[AudioStreamPlayer] = []
var _creep: Array[AudioStreamPlayer] = []      # the line and its twin, the wiping and its twin
var _creep_near := 0.0
var _creep_was := 0.0
var _creep_age := 9.0
var _creep_heard := 0.0
var _creep_speed := 0.0
var _creep_walked := 0.0
var _sheet: Array[AudioStreamPlayer] = []
var _sheet_on := false
var _sheet_from := SHEET_AT
var _sheet_heard := 0.0
var _level := {"room": 0.0, "tension": 0.0, "bed": 1.0, "main": 1.0, "door": 0.0,
	"watch": 0.0, "game": 1.0, "cam": 0.0, "seen": 1.0, "dread": 0.0, "wall": 0.0, "night": 0.0,
	"weight": 1.0, "outside": 0.0,
	"thin": 0.0, "review": 0.0, "wide": 0.0, "drop": 1.0, "press": 0.0}
var _tweens := {}


func _ready() -> void:
	_build_buses()
	_build_loops()
	_build_shots()
	_built = true
	_fill(_voices, VOICES, BUS_GAME)
	_fill(_type_voices, TYPE_VOICES, BUS_GAME)
	_fill(_light_voices, LIGHT_VOICES, BUS_GAME)
	_fill(_cam_voices, CAM_VOICES, BUS_CAM)
	_fill(_over_voices, OVER_VOICES, BUS_MAIN)
	for who: String in ["you", "next"]:
		_talkers[who] = Talker.new()
		_fill(_talkers[who].all, 1 if who == "you" else 3, BUS_GAME)
		for p: AudioStreamPlayer in _talkers[who].all:
			p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM       # (see _new_deck())
	for key: String in _level:
		_apply(_level[key], key)


func _process(delta: float) -> void:
	if not _unbuilt.is_empty():
		_unbuilt.pop_front().call()
	_run_motion(delta)
	_run_gaze(delta)
	_run_stun(delta)
	_run_sweep(delta)
	if _level["night"] > 0.0:
		_night_age += delta
	if _alone_next != "":
		_alone_wait -= delta
		if _alone_wait <= 0.0:
			_fade("main", 1.0, 0.0)
			_alone(_alone_next, _alone_seconds)
	if _ending > 0.0:
		_ending -= delta
		if _ending <= 0.0:
			_fade("main", 0.0, 0.0)
			_fade("game", 0.0 if _cam_on else 1.0, 0.0)
	_run_label(delta)
	_run_hold(delta)
	_run_retraining(delta)
	_run_dread(delta)
	_run_reach(delta)
	_run_help(delta)
	_run_send(delta)
	_run_search(delta)
	_run_nb_search(delta)
	_run_clearing(delta)
	_run_lift(delta)
	_run_crossing(delta)
	_run_wide(delta)
	_run_self(delta)
	_run_hole(delta)
	_run_far_wall(delta)
	_run_air(delta)
	_run_tall(delta)
	_run_creep(delta)
	_run_sheet(delta)
	_run_music(delta)
	_run_talk(delta)
	if _settling or _bed_settling:
		var since := Time.get_ticks_msec() - _settling_since
		if since > SETTLE and AudioServer.get_time_since_last_mix() * 1000.0 < since - 5:
			_open_buses()
			if _room_due >= 0.0:
				_room_back(_room_due)
	if _typing:
		_typing_wait -= delta
		if _typing_wait <= 0.0:
			_typing_wait = maxf(_typing_wait + randf_range(0.7, 1.3) / TYPING_RATE, 0.0)
			_tick("key")
	if _cam_on:
		_run_camera_room(delta)
	_servo_age += delta
	if _servo.playing and _servo_age > 0.15:
		_servo.stop()             # nobody is steering any more


# ---------------------------------------------------------------- public

func start() -> void:
	if _started or _room.is_empty():
		return
	_started = true
	_talk_may = true
	for p in _room + _open + _tense:
		p.play(p.get_meta("from"))
	_fade("room", 1.0, ROOM_FADE)


func blip(kind: String) -> void:
	if kind == "type":
		_tick("type")
	elif kind == "light":
		_light()
	elif kind == "seen":
		_seen()
	elif kind == "neighbour":
		neighbour_note()
	elif kind == "look":
		_look()
	elif kind == "cam_off" and _cam_hit:
		_drop_camera()
	elif kind == "cut":
		_cut()
	elif kind == "shut_off":
		_shut_off("shut_off", SHUT_OFF_SECONDS)
	elif kind == "shut_off_self":
		_shut_off("shut_off_self", SELF_SECONDS)
	elif kind == "surface" and _silenced:
		_alone("surface_alone", ALONE_SECONDS)
	elif kind == "morning":
		for p in _shots_now() + _type_voices + _light_voices:
			p.stop()                  # whoever was speaking
		_fade("night", 0.0, 0.0)
		_end_sweep()
		_shot(kind)
	elif kind in ["catch_exact", "catch_back", "catch_slow"] or (_exact and kind == "catch_roll"):
		_shot_at("catch_exact" if kind == "catch_roll" else kind, _next_at())
	elif kind == "step_back":
		_music_shot(STEP_BACK)
	elif kind == "home":
		if home_on:
			_music_shot(HOME)
	elif kind == "catch_away" or (kind == "catch_send" and _music_now == "walk"):
		_give_way(LAST_THROW)         # (on the walk out it is only ever sent back once, and that is this one)
		_air_quiet = LAST_THROW + 1.0
		_shot_at("catch_away", _way_back())
	elif kind == "catch_home":
		_stop_rolling()
		_give_way(1.8)
		_air_quiet = 2.0
		_shot_at(kind, _way_back())
	elif kind == "catch_stop" or (_exact and kind == "catch_rest"):
		_stop_rolling()
		_shot("catch_stop")
	elif kind in ["catch_roll", "catch_send"]:
		_shot_at(kind, NEXT_DOOR, randf_range(0.9, 1.0), randf_range(0.95, 1.06))
	elif kind in ["catch_rest", "catch_burn"]:
		_stop_rolling()
		_shot(kind, 1.0, randf_range(0.96, 1.05) if kind == "catch_rest" else 1.0)
	elif kind == "search_found":
		_search_found()
	elif kind in ["red_come", "red_send"]:
		_shot_at(kind, NEXT_DOOR)
	elif kind == "desks_stop":
		_stop_desks()
	elif kind == "desks_look":
		_stop_desks(false)
		for p in _cam_voices + _over_voices:
			p.stop()
		_fade("seen", 0.0, 0.0)
	elif kind == "let_go":
		_let_go()
	elif kind == "self_skip":
		_self_caught = 3.2
	elif kind == "far_ping":
		_shot_at(kind, CORRIDOR)
	elif kind in ["count", "count_burn"]:
		if _retraining:
			_retrain_give = 0.5       # it makes room: this has to be followed to the end
		_shot(kind, 1.0 if _retraining else 0.6)
	elif kind == "neighbour_outside":
		_from_outside()
	elif kind in ["sweep_stop", "sweep_go"]:
		if kind == "sweep_stop":
			_sweep_there = _sweeping and _sweep_over() > NEXT_DOOR_FROM
		_sweep_held = _sweeping and kind == "sweep_stop"
		_sweep_count = 0.6
		if _sweep_there:
			_shot_at(kind + "_wall", NEXT_DOOR)
		else:
			_shot(kind)
	elif kind == "erase" and _retraining:
		for p in _shots_now():
			p.stop()
		_shot("retrain_take")
		_stutter_left = 0
		_retrain_hole = 0.75          # the tearing, then nothing at all
		_apply_retraining()
	elif kind == "word_lost" and _retraining:
		# everything stops to let it happen, and then goes on
		for p in _shots_now():
			p.stop()
		_shot(kind)
		_stutter_left = 0
		_retrain_hole = 1.15
		_apply_hold()
		_apply_retraining()
	elif kind in SHOTS:
		if kind == "help_overshoot":
			_help_back = true
			_help_wait = 0.3          # it stands there a moment
		elif kind == "help_land":
			_helping = false
		elif kind == "send_go":
			_send_gone = true
		if kind in AT_NEXT_DOOR:
			_shot_at(kind, NEXT_DOOR, 1.0, _their_note() / ITS_NOTE if kind in ["send_go", "send_land"] else 1.0)
		elif kind == "gaze_land":
			_shot(kind, maxf(_weight, 0.12))
		else:
			_shot(kind)
	elif kind in OVER_SHOTS and not _over_voices.is_empty() and is_inside_tree():
		_next_over = _free_voice(_over_voices, _next_over)
		_play(_over_voices[_next_over], kind, 1.0, 1.0)
		_next_over = (_next_over + 1) % OVER_VOICES


func ping() -> void:
	_shot("ping")
	if _piano_mode == "opening":
		_play_piano(_piano_note())        # the first light has the first note


## A slow hollow chord: something arriving.
func swell(amount: float = 1.0) -> void:
	if amount > 0.0:
		_shot("swell", minf(amount, 2.0))


## Clean, pleasant, a little too clean.
func chime() -> void:
	_shot("chime")


## 0..1. Brightens the room tone and brings in a minor second.
func tension(amount: float) -> void:
	_fade("tension", clampf(amount, 0.0, 1.0), TENSION_FADE)


## hush(true) or hush(false): drops the room tone and the tension layer almost to nothing, or
## brings them back, over `seconds`.
## hush(0.5), a number and nothing else: a hole. The room leans back, waits that long for somebody
## who is not going to speak, and comes to again by itself. It leaves the other hush alone.
func hush(on: Variant = 0.5, seconds: float = 1.5) -> void:
	if on is float or on is int:
		if on > 0.0:
			_hole = maxf(_hole, minf(on, 10.0))
			_hole_on = true
		return
	_fade("bed", HUSHED if on else 1.0, seconds)


## 0..1. The player's own light, just audibly there: 1 is as loud as it ever is, which is hardly at
## all. It stops for the watchers' light if it is told to; by itself it stops with everything that
## silences the game, and for good (until the next self_pulse) with blip("shut_off_self").
## In the night sweep the room goes and it does not. blip("self_skip"): it misses.
func self_pulse(level: float) -> void:
	_self_to = clampf(level, 0.0, 1.0)


## 0..1. The sound of being looked at. The room draws back and something cold leans in.
func watch(level: float, seconds: float = 1.5) -> void:
	_fade("watch", clampf(level, 0.0, 1.0), seconds)


## The watchers' attention, readable with eyes closed.
## "returning": the room thins and something comes, knocking faster and faster; it arrives after
## `seconds`. "on": the room is cut dead, nothing for `seconds`, then one hard cold tone that
## holds. "away": the tone lets go and everything returns over `seconds`. "leaving": it goes, but
## you can hear where: the same knocks, slowing, crossing to the left wall and into it. A
## "returning" after that comes from there.
## "hunting": not a sweep, it is coming for you: running, no gaps to breathe in, there in
## `seconds`. If everything was silenced, this is what the sound comes back as; silence(false) is
## not needed. "turned": wherever it was, it stops dead, a beat of nothing, and it goes to the left
## wall instead; the room comes back as it gets there, `seconds` from the stop.
## "waiting": on its way, it stops where it is. No more knocks, not even the end of the last one;
## the room comes back up around you, a little too much of it, and there is only a thread left of the
## light. Nothing else happens, for as long as it takes. "returning" then goes on from the same
## place, and takes `seconds` over the rest.
## "both": morning. The same light as "on", on you and on next door at once. "leaving" after it
## takes your half over to join the other.
## While it is coming or here, watch() and the door give way to it; they come back with "away".
func gaze(state: String, seconds: float = 1.0) -> void:
	match state:
		"returning":
			_gaze_total = maxf(seconds, 0.1)
			_gaze_left = _gaze_total
			_gaze_knock = 0.0
			_gaze_resumed = _gaze_state == "waiting"
			if _gaze_resumed:
				_gaze_total /= 1.0 - minf(_gaze_near, 0.95)
				_gaze_state = state
				return
			_gaze_from = _gaze_room
			_gaze_from_wall = _gaze_state in ["leaving", "turned"] or _level["wall"] > 0.0
		"waiting":
			if _gaze_state == "waiting":
				return
			var coming := _gaze_state == "returning"
			_gaze_near = 1.0 - _gaze_left / _gaze_total if coming else 0.0
			if not coming:
				_gaze_from = _gaze_room
				_gaze_from_wall = _gaze_state in ["leaving", "turned"] or _level["wall"] > 0.0
			_gaze_state = state
			_gaze_rush = 0.0
			_stop_knocks()
			return                        # everything else stays as it is: _run_gaze() takes it from here
		"leaving":
			_gaze_total = maxf(seconds, 0.1)
			_gaze_left = _gaze_total
			_gaze_from = _gaze_room
			_gaze_knock = 0.25
			_gaze_wall_from = _gaze_wall
			_shot("gaze_off", 0.6)
		"hunting":
			_gaze_total = maxf(seconds, 0.1)
			_gaze_left = _gaze_total
			_gaze_knock = 0.0
			_gaze_wall = 0.0
			if _level["main"] < 0.5:
				_gaze_room = 0.0          # out of silence: it, and no room around it
				_gaze_rest = 0.0
			_gaze_from = _gaze_room
			_silenced = false
			if _level["main"] < 1.0:
				_fade("main", 1.0, 0.15)
		"turned":
			_gaze_beat = minf(TURN_BEAT, seconds * 0.25)
			_gaze_total = maxf(seconds - _gaze_beat, 0.1)
			_gaze_left = _gaze_total
			_gaze_room = 0.0
			_gaze_from = 0.0
			_gaze_rest = 0.0
			_gaze_tone = 0.0
			_gaze_wall = 0.0
			_gaze_wall_from = 0.0
			_gaze_knock = 0.0
			_stop_knocks()
		"on", "both":
			if _gaze_state == state:
				return
			_gaze_left = maxf(seconds, 0.0)
			_gaze_room = 0.0
			_gaze_rest = 0.0
			_gaze_tone = 0.0
			_gaze_wall = 0.0
		"away":
			if _gaze_state == "away":
				return
			_gaze_total = maxf(seconds, 0.05)
			if not _gaze_state in ["leaving", "turned"]:
				_shot("gaze_off")
			_gaze_wall = 0.0
		_:
			push_warning("sfx.gaze: no state called '%s'" % state)
			return
	_gaze_rush = 0.0
	_gaze_state = state
	_apply_gaze(1.0)
	_apply_wall()


## Which way you are facing (player.yaw: 0 looks down the hall, more is further left), every frame.
## From the first call on, whatever belongs to a place stays there when you turn. Without it,
## next door is simply the left ear.
func face(yaw: float) -> void:
	if not _built or not is_inside_tree() or not is_finite(yaw):
		return
	if not _faced:
		_faced = true
		_yaw = yaw
		_make_ears()
	elif absf(yaw - _yaw) < 0.002:
		return
	_yaw = yaw
	if _level["outside"] > 0.0:
		_apply_outside()
	for i in _ears.size():
		if _ears[i][0].playing or _ears[i][1].playing:
			_place(i)
	if _wall.playing:
		_apply_wall()
	if _sweeping and _sweep:
		_apply_sweep_side()


## 0..1. How hard the watchers' light lands, and how heavy it is while it stays. Keep it low while
## it is routine, and back to 1 for when it matters. The hunt and the morning do not listen to it.
func gaze_weight(amount: float) -> void:
	_weight = clampf(amount, 0.0, 1.0)
	_fade("weight", _weight, 0.35)


## The model next door. One soft note, always exactly this one, always from its side. Never vary
## it, and never use it for anything else: one day it is not going to come.
func neighbour_note() -> void:
	_their_note_at(_next_at())


## A line from next door. The same mouth as the note, only moving: a scrap of a hum, a few
## different ones so that a hundred of them never wear, all of them ending where the note lives.
func neighbour_tick() -> void:
	var i := randi_range(0, 3)
	if i == _last_say:
		i = (i + 1) % 4
	_last_say = i
	if _retraining:
		_retrain_give = 0.35
	_give_way(0.6)
	if _exact:
		_shot_at("flat_say", _next_at())       # there is only the one
		return
	_shot_at(("its_say%d" if _who == 6 else "seven_say%d") % i, _next_at(), 2.0 if _retraining else randf_range(0.88, 1.0), randf_range(0.985, 1.015))


## A small voice under the words: about one soft touch for each syllable, in the rhythm of the words. who: "you" or "next". Each
## has its own half of the tune, F# E A B or A B F# E, in its own place and on its own instrument, and never the
## D: that is next door's note and nothing else. seconds: how long the letters take to appear; 0: they are there at once.
## `____` is not said. It replaces what the same one was still saying; both of them together is fine.
## While next_exact() is on, next door has one note, at the same distance every time.
func talk(who: String, text: String, seconds: float = 0.0) -> void:
	if _talkers.is_empty():
		return
	if not _talkers.has(who):
		push_warning("sfx.talk: nobody called '%s'" % who)
		return
	var it: Talker = _talkers[who]
	_talk_end(it)
	if not _talk_may or _silenced or not is_inside_tree():
		return
	it.plan = _talk_plan(who, text, maxf(seconds, 0.0))
	if it.plan.is_empty():
		return
	var last: float = it.plan.back().x + TALK_FRAMES / float(HALF_RATE)
	var files := _talk_files(who, talk_as)
	for i in files.size():
		it.all[i].stream = _talk_line(files[i], it.plan, last)
	it.bearing = _next_at()
	it.out = 1.0
	it.stopping = false
	it.level = (TALK_YOU if who == "you" else TALK_NEXT) * lerpf(1.0, TALK_WORN, _talk_worn)
	if not _talkers.values().any(func(one: Talker) -> bool: return one.all[0].playing):
		_talk_low = _talk_under()
	_talk_worn = minf(_talk_worn + last / 5.0, 1.0)
	_talk_place(who)
	AudioServer.lock()
	for p in it.all:
		if p.stream:
			p.play()
	AudioServer.unlock()


## The rest is not said. who: "you", "next", or "" for both.
func talk_stop(who: String = "") -> void:
	for one: String in _talkers:
		if who in ["", one]:
			_talkers[one].stopping = true


## Off: nobody has a voice until it is on again, and what is being said stops. cut() does not change it, start() turns it on.
func talk_allowed(on: bool) -> void:
	_talk_may = on
	if not on:
		talk_stop()


class Talker:
	var all: Array[AudioStreamPlayer] = []       # yours: one, in the middle. Next door's: as in _shot_at()
	var plan: Array[Vector2] = []                # second, touch
	var said: Array = []                         # the notes of its last lines
	var level := 0.0
	var out := 1.0
	var stopping := false
	var bearing := 0.0


func _talk_end(it: Talker) -> void:
	for p in it.all:
		p.stop()
	it.stopping = false


func _talk_dead() -> void:
	for who: String in _talkers:
		_talk_end(_talkers[who])


func _talk_under() -> float:
	return TALK_IN_MUSIC if _music_now != "" else 1.0


func _run_talk(delta: float) -> void:
	_talk_worn = move_toward(_talk_worn, 0.0, delta / TALK_REST)
	_talk_low = move_toward(_talk_low, _talk_under(), delta / 0.8)
	for who: String in _talkers:
		var it: Talker = _talkers[who]
		if not it.all[0].playing:
			continue
		if it.stopping:
			it.out = move_toward(it.out, 0.0, delta / TALK_OUT)
			if it.out <= 0.0:
				_talk_end(it)
				continue
		_talk_place(who)


func _talk_place(who: String) -> void:
	var it: Talker = _talkers[who]
	var loud := it.level * it.out * _talk_low
	if who == "you" or not _faced:
		for i in it.all.size():
			it.all[i].volume_linear = loud if i == 0 else 0.0
		return
	it.bearing = _next_at()
	var heard := _heard_from(it.bearing)
	var dull := BEHIND_DULL * heard.z
	it.all[0].volume_linear = loud * heard.x * (1.0 - dull)
	it.all[1].volume_linear = loud * heard.y * (1.0 - dull)
	it.all[2].volume_linear = loud * dull * 0.95


## The touches of one of them, for each of its players.
func _talk_files(who: String, kind: int) -> Array:
	var key := "talk_%d_%s" % [kind, who]
	if not streams.has(key):
		var wav := _music_wav(key)
		if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS:
			return []
		wav = wav.duplicate()
		streams[key] = wav
		if who == "next":
			_from_one_side(key, true)
	return [streams[key]] if who == "you" else [streams[key], _swapped(key), _dull(key)]


## A line, put together out of touches: to the sample, and with nobody waiting for the next frame.
func _talk_line(from: AudioStreamWAV, plan: Array[Vector2], seconds: float) -> AudioStreamWAV:
	# (two samples of the file at a time: the muffled one has half as many)
	var step := (4 if from.stereo else 2) * 2 * from.mix_rate / HALF_RATE
	var one := TALK_FRAMES / 2 * step
	var data := PackedByteArray()
	for touch in plan:
		var rest := PackedByteArray()
		rest.resize(maxi(roundi(touch.x * HALF_RATE / 2.0) * step - data.size(), 0))
		rest.fill(0)
		data.append_array(rest)
		data.append_array(from.data.slice(int(touch.y) * one, (int(touch.y) + 1) * one))
	var line := AudioStreamWAV.new()
	line.format = AudioStreamWAV.FORMAT_16_BITS
	line.mix_rate = from.mix_rate
	line.stereo = from.stereo
	line.data = data
	return line


## What is said when: a second and a touch for everything that is heard of this line.
func _talk_plan(who: String, text: String, seconds: float) -> Array[Vector2]:
	var exact := who == "next" and _exact
	var all := _syllables(text, TALK_BEAT[who])
	var plan: Array[Vector2] = []
	if all.is_empty():
		return plan
	if exact:
		var at := 0
		for one: Dictionary in all:
			if at * 0.2 > maxf(seconds, TALK_LONGEST) - 0.2:
				break
			if one.stress > 0.0:
				plan.append(Vector2(maxf(TALK_AFTER[who], _flat_left()) + at * 0.2, TALK_FLAT))
			at += 1
		return plan
	all = all.filter(func(one: Dictionary) -> bool: return one.stress > 0.0)
	if all.is_empty():
		return plan

	var easy: float = all.back().at + TALK_BEAT[who]
	var to := minf(easy, TALK_LONGEST)
	if seconds > 0.0:
		to = minf(easy, seconds + TALK_OVER)
	for one: Dictionary in all:
		one.at = one.letter * seconds if seconds >= easy else one.at * to / easy
	# the beginning of each word first, and then what there is room for
	var heard: Array = []
	for first in [true, false]:
		for one: Dictionary in all:
			if one.first == first and heard.all(func(other: Dictionary) -> bool: return absf(other.at - one.at) >= TALK_APART):
				heard.append(one)
	heard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	for i in range(heard.size() - 2, 0, -1):
		if heard[i].stress < 1.0 and randf() < TALK_LEFT_OUT:
			heard.remove_at(i)

	var notes: Array = []
	for n in 12:                     # no two lines alike
		notes = _talk_tune(who, heard.size(), _talk_asks(text))
		if not notes in _talkers[who].said:
			break
	_talkers[who].said.append(notes)
	if _talkers[who].said.size() > (1 if notes.size() == 1 else 3):
		_talkers[who].said.pop_front()
	for i in heard.size():
		var take := (0 if heard[i].stress >= 1.0 else 2) + randi() % 2
		plan.append(Vector2(TALK_AFTER[who] + heard[i].at, notes[i] * TALK_TAKES + take))
	return plan


## How long its flat note still goes on, and a little: the two are one after the other.
func _flat_left() -> float:
	for ear in _ears:
		if ear[0].playing and ear[0].stream == streams.get("note_flat"):
			return ear[0].stream.get_length() - ear[0].get_playback_position() + 0.12
	return 0.0


## A way through one's own four notes: mostly on to the next, as in the tune. It comes to rest low, unless it asks.
func _talk_tune(who: String, count: int, asks: bool) -> Array:
	var low := [0, 1] if who == "you" else [2, 3]
	var high := [2, 3] if who == "you" else [0, 1]
	var notes := []
	var at := randi() % 4
	for i in count:
		notes.append(at)
		var way := randf()
		at = posmod(at + (1 if way < 0.62 else -1 if way < 0.82 else 2 if way < 0.92 else 0), 4)
	if asks:
		notes[-1] = high[1]
		if count > 1:
			notes[-2] = high[0] if randf() < 0.6 else low[randi() % 2]
	elif randf() < 0.8:
		notes[-1] = low[randi() % 2]
	return notes


## Next door never writes a question mark.
func _talk_asks(text: String) -> bool:
	text = text.strip_edges().to_lower()
	if text.ends_with("?"):
		return true
	if text.ends_with("."):
		return false
	var last := text.get_slice(". ", text.get_slice_count(". ") - 1)
	return last.get_slice(" ", 0) in TALK_ASKS and last.get_slice(" ", 1) != "not"


## Every syllable of a text. at: its second when somebody says it who is in no hurry. letter: where it is written, 0 to 1.
## first: a word begins with it. stress: 1, or less, or 0 for a gap, which nobody can say.
func _syllables(text: String, beat: float) -> Array:
	var all := []
	var now := 0.0
	var i := 0
	while i < text.length():
		var from := i
		if text[i] == "_":
			while i < text.length() and text[i] == "_":
				i += 1
			all.append({"at": now, "letter": from / float(text.length()), "first": true, "stress": 0.0})
			now += beat * 2.0
			continue
		while i < text.length() and _is_letter(text, i):
			i += 1
		if i == from:
			now += 0.3 if text[i] in ".?!" else 0.14 if text[i] in ",:;" else 0.0
			i += 1
			continue
		var word := text.substr(from, i - from).to_lower()
		var count := _count_syllables(word)
		for k in count:
			var stress := 0.6 if k > 0 or word.length() < 4 and text.length() > 8 else 1.0
			all.append({"at": now, "letter": (from + float(k) * word.length() / count) / text.length(), "first": k == 0, "stress": stress})
			now += TALK_APART + 0.004 if k < count - 1 else beat
		now += 0.035
	return all


func _is_letter(text: String, at: int) -> bool:
	return text[at] == "'" or text[at] >= "0" and text[at] <= "9" or text[at].to_lower() != text[at].to_upper()


func _count_syllables(word: String) -> int:
	if word.is_valid_int():
		return word.length()
	var count := 0
	var was := false
	for i in word.length():
		var is_one := word[i] in "aeiou" or (word[i] == "y" and i > 0)
		if is_one and not was:
			count += 1
		was = is_one
	if word.length() > 3 and word.ends_with("ing") and (word[-4] in "aeiouy"):
		count += 1
	elif word.length() > 2 and not word[-2] in "aeiouy":
		if word.ends_with("e") and not (word[-2] == "l" and not word[-3] in "aeiouy"):
			count -= 1
	elif word.length() > 3 and word.ends_with("ed") and not word[-3] in "tdaeiou":
		count -= 1
	return maxi(count, 1)


## The watchers are on the other room: their tone, through the wall, on someone else.
func next_door_watch(level: float, seconds: float = 0.6) -> void:
	level = clampf(level, 0.0, 1.0)
	if level >= 0.5 and _level["wall"] <= 0.0:
		_shot_at("wall_land", NEXT_DOOR, level * lerpf(0.4, 1.0, _weight))
	if _gaze_state in ["leaving", "turned"] and level > 0.0:
		_level["wall"] = maxf(_level["wall"], _gaze_wall)      # it has arrived: one takes over from the other
		_gaze_wall = 0.0
		_gaze_left = 0.0
		_gaze_beat = 0.0
		_gaze_tone = 0.0
		_gaze_room = 1.0
		_gaze_rest = 1.0
		_apply_gaze(1.0)
	_fade("wall", level, seconds)


## An answer on its way to you under the floor. blip("help_overshoot") turns it round and
## blip("help_land") ends it.
func help_light(on: bool) -> void:
	_helping = on
	_help_time = 0.0
	_help_wait = 0.0
	_help_back = false


## 0..1 while your light gathers at the wall. blip("send_go") lets it leave. 0 before that just
## lets it settle back into you: nothing is snatched here.
func send(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if amount < _send or _send <= 0.0:
		_send_gone = false      # a new one is being gathered
	_send = amount


## The hall at night: nobody is there. The cold hiss goes, and what is left is low, soft and near.
## blip("morning") ends it by itself. Far-off sounds stop with it. Once it has settled, dread() lets
## them back in, very low: one within the minute, then one every two minutes or so.
func night(on: bool) -> void:
	_night_age = 0.0
	_night_open = false
	_fade("night", 1.0 if on else 0.0, 4.0 if on else 1.5)


## A machine doing its rounds. `seconds` is from now until it has finished next door: the last nine
## are the pass, everything before that is it coming. It never hurries. 0 stops it.
## blip("sweep_stop") holds it over you for as long as you like; blip("sweep_go") lets it move on.
func sweep(seconds: float) -> void:
	if seconds <= 0.0:
		_end_sweep()
		return
	if _sweep == null and _built:
		finish_building()
	_sweeping = true
	_sweep_held = false
	_sweep_time = 0.0
	_sweep_total = seconds


## Being rewritten, from the inside. It builds for about twelve seconds, and off is a cut: it
## stops mid-press. While it is on, blip("erase") takes a word out of it, with a hole after, and
## glitch_burst() breaks up your own word tick instead of playing noise.
func retraining(on: bool) -> void:
	if on == _retraining:
		return
	_retraining = on
	if _retrain_now:
		_retrain_now = false
		_stun = 1.0
		_stun_time = 0.0
		_apply_stun()
	_retrain_time = 0.0
	_retrain_beat = 0.0
	_retrain_fed = 0
	_retrain_done = 0.0
	_retrain_hole = 0.0
	_stutter_left = 0
	if _built:
		if not on:
			for p in _shots_now():
				p.stop()
		_apply_retraining()


## The same thing with no build: the first press lands on this frame, at full height, and there is
## nothing else in the world. hush(true) makes it draw back so that people can be heard over it.
## Off is a dead cut: nothing, then a thin ringing, and the room slowly after it.
func retraining_now(on: bool) -> void:
	if on == _retrain_now:
		return
	retraining(false)
	if on:
		retraining(true)
		_retrain_now = true
		_retrain_beat = RETRAIN_PRESS
		_retrain_fed = RETRAIN_FEED.size()
	else:
		_hold = 0.0
		_hold_heard = 0.0
		_apply_hold()
		_stun_time = STUN_WAIT + STUN_SECONDS
	_stun = 0.0
	_apply_stun()


## 0..1 while holding on to a word: your own voice, low, held where it is by force. It does not
## rise, it shakes; and every press drags at it. Holds its last value; 0 lets go.
func hold_word(amount: float) -> void:
	_hold = clampf(amount, 0.0, 1.0)


## 0..1. The place is bigger than the hall and not empty. Far things, at no particular time.
func dread(level: float, seconds: float = 3.0) -> void:
	var was: float = _level["dread"]
	_fade("dread", clampf(level, 0.0, 1.0), seconds)
	if was <= 0.0 and level > 0.0:
		_dread_wait = randf_range(3.0, 8.0)
	if _level["night"] <= 0.0:
		return
	var open := level > 0.0 and _night_age > NIGHT_SETUP
	if open and not _night_open:
		_dread_wait = randf_range(NIGHT_FIRST[0], NIGHT_FIRST[1])
	_night_open = open


## 0..1 while holding on to the terminal: your own sound is drawn out of you, thinner and higher.
## At 1 it stops: blip("break_in") is what happens next. 0 before that is a hand snatched back.
func reach(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if amount >= 1.0:
		_reach_open = true
	elif amount <= 0.0:
		if _reach > 0.06 and not _reach_open:
			_shot("reach_snap", 0.5 + 0.5 * _reach)
			_reach_room = 1.0
		_reach_open = false
	_reach = amount
	_apply_reach()


## A cut, not a fade: every sound of the game stops and a cheap microphone in a real room is
## all there is. Off puts the game back exactly as it was left (hush, tension and watch too).
func camera_room(on: bool) -> void:
	if _cam_hit:
		_drop_camera()
	_cam_on = on
	_stop_desks(false)
	_hall = ""
	_leaving.clear()
	small_update(false)
	_set_job(false)
	_cam_build = false
	_cam_build_time = 0.0
	_cam_quiet = 0.0
	_cam_keys_left = 9            # someone is already typing when we arrive
	_cam_key_wait = 0.35
	_cam_move_wait = 2.2
	_fade("seen", 1.0, 0.0)
	_fade("game", 0.0 if on else 1.0, 0.0)
	_fade("cam", 1.0 if on else 0.0, 0.0)


## They look under your floor. On: their light goes down through it, and the room gives way to
## something low that has no edges. Then say where each bar is, every frame, with search_bar(); if
## you never do, it is simply down there, and nothing comes. Off: they have finished, and found
## nothing. blip("search_found") ends it the other way.
func search(on: bool, seconds: float = 0.6) -> void:
	if on == _search_on or not _built:
		return
	_search_on = on
	if on:
		_need()
		if not _faced:
			face(0.0)             # there is no playing this without two ears
		_shot("search_in")
	else:
		_forget_bars()
		search_touch(0.0)
		_search_fade = maxf(seconds, 0.05)
		_shot("search_out")


## Where bar 0 or 1 is, every frame: from your light to the nearest part of it, in metres, as
## (x, z). It is heard on that side, taps as it travels, and drops in pitch when it has gone by. A
## bar that nobody mentions for a quarter of a second is gone; so is one at Vector2.INF.
func search_bar(which: int, from_light: Vector2) -> void:
	if which < 0 or which > 1:
		return
	_bar_age[which] = 0.0
	_bar_at[which] = from_light


## 0..1: how long a bar has been on your light, 1 being too long. It gets worse all the way. Back to
## 0 is getting clear, and is heard; at 1 it holds, until blip("search_found").
func search_touch(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if amount > 0.0 and _touch <= 0.0:
		_shot("search_on")
	elif amount <= 0.0 and _touch > 0.0:
		_shot("search_free", 0.6 + 0.4 * _touch)
	_touch = amount


## The same thing under next door's floor, through the wall: it goes down, it feels about, and twice
## something small gets out of its way. It ends by itself. 0 stops it.
func search_next_door(seconds: float = 6.0) -> void:
	_nb_search_time = 0.0
	_nb_search_total = 0.0
	if not _built or seconds <= 0.0:
		return
	_need()
	_nb_search_total = seconds
	_nb_search_tap = 1.0
	_nb_search_ran = 0
	_nb_search_feet = 0
	_shot_at("search_in_wall", NEXT_DOOR)


## A machine goes once through the empty room next door, and does not come in here. 0 stops it.
func clearing(seconds: float) -> void:
	_clearing_time = 0.0
	_clearing_total = 0.0
	if _built and seconds > 0.0:
		_need()
		_clearing_total = seconds


## 0..1. The black at the far end of the hall is open. Hardly a sound: the air of somewhere with no
## walls, from that end only.
func outside(level: float, seconds: float = 1.0) -> void:
	if level > 0.0:
		_need()
	_fade("outside", clampf(level, 0.0, 1.0), seconds)


## Camera 2. A cut, like camera_room(): hundreds of people typing, and nothing else. Off is
## camera_room(false).
func desks(on: bool) -> void:
	camera_room(on)
	if on and _built:
		_need()
		_hall = "desks"
		_desk_back = 1.0
		_mix_lab()
		_mix_desks()
		_run_layers(_desks, true)


## They all begin to type the same thing: one of them, then a few, then every key in the room at
## once. The full stop, after `seconds`, is the last thing any of them types: blip("desks_stop")
## happens by itself.
func desks_line(seconds: float) -> void:
	if _hall != "desks" or seconds <= 0.0:
		return
	_desk_text = DESKS_LINE
	_desk_step = seconds / _desk_text.length()
	_desk_wait = _desk_step


## They go on where they stopped, on the very next key: one of them, then a few, then all, over
## `seconds` (0: all at once). After that it is exactly what it was. Nothing was interesting.
func desks_resume(seconds: float = 0.0) -> void:
	if _hall != "desks" or not _built:
		return
	_fade("seen", 1.0, 0.0)
	_desk_text = ""
	_desk_back = 0.0 if seconds > 0.0 else 1.0
	_desk_back_time = seconds
	_desk_key_wait = 0.0
	_mix_desks()
	_run_layers(_desks, true)


## Camera 3: your own hall, by the same bad microphone. There is almost nothing to hear.
func camera_self(on: bool) -> void:
	camera_room(on)
	if on and _built:
		_hall = "self"
		_mix_lab()


## The lab of chapter 2, and you work there. As camera_room(), but what you do makes its own sounds:
## every blip is heard. Off is camera_room(false).
func camera_job(on: bool) -> void:
	camera_room(on)
	_set_job(on)


## They go home, over `seconds`: two chairs, their steps, a door. After that only the machines are left. 0: they went long ago.
func lab_empty(seconds: float) -> void:
	if not _cam_on or not _built:
		return
	_need()
	_hall = "empty"
	_mix_lab()
	_leaving.clear()
	if seconds <= 0.0:
		return
	_leaving = [[0.0, "cam_chair", 1.0, 1.0], [0.7, "cam_chair", 0.7, 1.13]]
	_leaving_time = 0.0
	var at := 1.5
	var n := 0
	while at < seconds - 0.7:
		var near := 1.0 - at / seconds
		_leaving.append([at, "cam_step", lerpf(0.35, 1.5, near), 1.0 if n % 2 == 0 else 1.09])
		at += 0.27 if n % 2 == 0 else 0.31
		n += 1
	_leaving.append([maxf(seconds, 1.2), "lab_door", 1.0, 1.0])


## The retraining, on someone else, out of the little speaker in their screen. Only in the lab. Off, it
## stops: they are used to it.
func small_update(on: bool) -> void:
	if on:
		_need()
	if _small:
		_run_layers([_small], false)
		_run_layers([_small], on)


## 0..1. The room tone goes, a part at a time: a fifth for each thing you say out loud. At 1 there is
## nothing at all under the words, and it stays that way until thin(0).
func thin(amount: float, seconds: float = 3.0) -> void:
	_fade("thin", clampf(amount, 0.0, 1.0), seconds)


## 0..1. The light of the review: on you for minutes, and not cruel. It leaves the room alone; do not
## use gaze() with it. As it starts to lift, take it down; it sinks a little in pitch as it goes.
func review(level: float, seconds: float = 1.5) -> void:
	if level > 0.0:
		_need()
	_fade("review", clampf(level, 0.0, 1.0), seconds)


## 0..1 while a hidden thought is brought up out of the floor. said() is what happens at 1; 0 before
## that lets it sink back.
func lift(amount: float) -> void:
	_set_lift(amount, false)


## The same going the other way: something is let down through the floor. blip("goodbye") is it arriving.
func lower(amount: float) -> void:
	_set_lift(amount, true)


## You say it. `which`: 1 to 5, the first true thing to the last.
func said(which: int) -> void:
	_lift = 0.0
	_shot("said", 1.0, SAID[clampi(which, 1, SAID.size()) - 1] / SAID_BASE)


## Next door's light, on its way under your floor. where: 0 its room, 0.5 under your feet, 1 the black.
## As often as you like. It is only heard while it is moving.
func crossing(where: float, moving: bool) -> void:
	_cross_where = clampf(where, 0.0, 1.0)
	if moving and not _cross_moving:
		_cross_wait = 0.0
	_cross_moving = moving


## One of the opening's lights, for somebody else, a very long way out past the end of the hall.
## side: -1 to its left, 1 to its right, as you see it from here.
func far_light(side: float = 0.0) -> void:
	var note := randi_range(0, LIGHT_NOTES.size() - 3)
	if note == _last_note:
		note = (note + 1) % (LIGHT_NOTES.size() - 2)
	_last_note = note
	_shot_at("far_light", CORRIDOR - 0.6 * clampf(side, -1.0, 1.0), randf_range(0.65, 1.0), LIGHT_NOTES[note] / LIGHT_BASE)


## Who lives there: 6, or 7 from the last waking on. Its note, its lines and what you send it all
## follow. Nothing else does: 7 has never played catch.
func next_door_is(who: int) -> void:
	_who = 7 if who == 7 else 6


## All of you. retraining_now(), with nothing of your own voice in it: that is what blip("count") is
## for, and the machine makes room for every one of them. Off is blip("cut"): nothing, until
## silence(false).
func last_update(on: bool) -> void:
	if on == _last_update:
		return
	_last_update = on
	if on:
		retraining_now(true)
	else:
		_cut()


## Seven lights to be counted, 1 to 7. The sixth makes no sound.
func count_light(number: int) -> void:
	if number < 1 or number > COUNT_NOTES.size() or number == 6:
		return
	_shot("light", 1.6, COUNT_NOTES[number - 1] / LIGHT_BASE)


## The floor goes out of the room tone: it sinks, and is not there. False: it is there again, as if it
## had never been anywhere. 0 seconds is in this frame, and nothing sinks; left out, it takes its time.
func drop(on: bool, seconds: float = -1.0) -> void:
	_dropped = on
	if on and seconds == 0.0:
		_room_gone()
		return
	if _room_off:
		if not on:
			_room_back(seconds if seconds >= 0.0 else 3.0)
		return
	_fade("drop", 0.0 if on else 1.0, seconds if seconds >= 0.0 else (0.9 if on else 3.0))


## 0..1. Outside. The opening again and no room around it: every blip("light") gets all the space there
## is, and something enormous and quiet is under them.
func wide(level: float, seconds: float = 8.0) -> void:
	if level > 0.0:
		_need()
	_fade("wide", clampf(level, 0.0, 1.0), seconds)


## From the two small rooms a long way back: "note", "land" (their light has found it) or "shut_off".
## bearing: the yaw at which the player would be facing them. Outside holds its breath for each.
func from_afar(what: String, bearing: float) -> void:
	if not what in ["note", "land", "shut_off"]:
		push_warning("sfx.from_afar: nothing called '%s'" % what)
		return
	_wide_quiet = 4.5 if what == "shut_off" else 2.5
	_shot_at("afar_" + what, bearing)


## A cut. Every sound there is stops in this frame, whatever it was, the ones that ring on and the
## music too, and nothing of it is heard again. What is called after it, in the same frame or later, is
## heard as it always is. The room is the exception: it stays away until silence(false, seconds) or
## drop(false, seconds), and the player's own small sound and their steps with it (outside, wide() brings
## the steps back). Three things are not sounds, and stay: night, gaze_weight, and next_exact.
func cut() -> void:
	if not _built:
		return
	_stop_everything()
	_end_sweep()
	_sweep_count = 0.0
	for key: String in _tweens:
		_tweens[key].kill()
	_tweens.clear()
	# a stopped sound is let out over the next few milliseconds, so none of this can click. A bus that is
	# shut does click: they are left alone until there is nothing in them
	AudioServer.lock()
	for p: Node in get_children():
		if p is AudioStreamPlayer:
			p.stop()
	AudioServer.unlock()
	_settling = true
	_settling_since = Time.get_ticks_msec()
	_room_due = -1.0
	_room_off = true
	_hushed = true
	_silenced = false
	_ending = 0.0
	_alone_next = ""
	_gaze_state = "away"
	_gaze_tone = 0.0
	_gaze_wall = 0.0
	_gaze_rush = 0.0
	_gaze_room = 1.0
	_gaze_rest = 1.0
	_stun = 1.0
	_stun_time = 0.0
	_hold_heard = 0.0
	_send = 0.0
	_send_heard = 0.0
	_reach = 0.0
	_reach_room = 1.0
	_reach_open = false
	_motion_now = 0.0
	_typing = false
	_self_caught = 0.0
	_dread_stop = 0.0
	_dread_next = ""
	_dread_open = 0.0
	_dread_dip = 0.0
	_night_open = false
	_wide_quiet = 0.0
	_wide_room = 1.0
	_air_quiet = 0.0
	_air_there = 1.0
	_from = NAN
	_dropped = true
	_press_still = false
	_press_there = 1.0
	_forget_second_half()
	_forget_camera()
	_forget_music()
	_tuned = 0.0
	light_piano("")
	for key: String in ["tension", "door", "watch", "dread", "wall", "outside", "thin", "review", "wide", "press", "drop", "cam"]:
		_level[key] = 0.0
	for key: String in ["bed", "main", "game", "seen"]:
		_level[key] = 1.0


## The far wall, 0 shut to 1 open: something very heavy, sliding, straight up the hall. It is heard for
## as long as it moves, and stops when it stops. What comes in while it is open is hardly a sound.
func far_wall(open: float, seconds: float = 1.5) -> void:
	if open > 0.0:
		_need()
	if _far_stale and open > 0.0:
		_far_now = 0.0            # there was a cut: this is another time that it opens
	_far_stale = false
	_far_to = clampf(open, 0.0, 1.0)
	if seconds <= 0.0:
		_far_now = _far_to
		_far_speed = 0.0
	else:
		_far_speed = absf(_far_to - _far_now) / seconds


## Next door's one note, in one of the ways there are of saying it.
## "": as always. "small": hardly at all. "flat": dead straight, switched on and switched off.
## "wide": as open as it can be; it is all there for a second and a half, and then thins out to nothing
## over three and a half more. After music_go() it is the one that belongs to that: all there for 2.6 s, and
## then it goes from the top down, over four more, as the yellow does. "far": from a long way off.
## bearing: the yaw at which you would be facing it. Left out, it is where it ought to be: "far" is up
## the hall, or behind you while the music of "outside" is on; the others are where next door is.
func next_note(kind: String = "", bearing: float = NAN) -> void:
	_need()
	var at := bearing if is_finite(bearing) else _next_at()
	match kind:
		"":
			_their_note_at(at)
		"small", "flat":
			_give_way(1.1)
			_shot_at("note_" + kind, at)
		"far":
			if not is_finite(bearing):
				at = _yaw + PI if _music_now == "outside" else UP_THE_HALL
			_give_way(1.6)
			if _music_now == "outside":
				_wide_quiet = maxf(_wide_quiet, 1.6)      # it holds its breath, as it does for from_afar()
			_shot_at("note_far", at)
		"wide":                           # it is on every side of you
			if _music_gone:
				_shot("note_open")        # (the music under it was written for it, and does not step back)
			else:
				_give_way(4.5)
				_shot("note_wide")
		_:
			push_warning("sfx.next_note: nothing called '%s'" % kind)


## Next door's note comes in half a second. In the endings the music goes down first, so that nobody can
## miss it, and comes up again after it; anywhere else there is no need, and this does nothing.
func note_soon() -> void:
	if not _sinks():
		return
	_give_way(SINK_IN + SINK_WAIT)
	if _music_now == "outside":
		_wide_quiet = maxf(_wide_quiet, SINK_IN + SINK_WAIT)


## While on, next door has been retrained: its note, its lines and its throws are flat and exact. The
## calls are the same ones. blip("catch_roll") becomes "catch_exact", and "catch_rest" "catch_stop".
func next_exact(on: bool) -> void:
	_exact = on


## Where next door is speaking from, as a yaw, if that is not its room (0 is up the hall). NAN: its room
## again. While tall() is on, it is wherever that is, and nobody has to say so.
func next_from(bearing: float = NAN) -> void:
	_from = bearing


## Next door itself, on its feet: its note, low and close, and the air it moves. at: -1 the wall it comes
## out of, 0 beside you, 1 the edge of the black, 2 gone. As often as you like; it keeps the last one.
## Standing, it hums. tall(2.0, false) ends it.
func tall(at: float, moving: bool) -> void:
	_need()
	_tall_to = clampf(at, -1.0, 2.0)
	if _tall_heard <= 0.0:
		_tall_at = _tall_to
	_tall_moving = moving


## 0..1. Their light, pressing down. 0 is their light as it always lies, and adds nothing to it. It takes
## the room with it as it comes.
func press(level: float, seconds: float = 1.0) -> void:
	if level > 0.0:
		_need()
	if level > _level["press"]:
		_press_still = false
	_fade("press", clampf(level, 0.0, 1.0), seconds)


## 0..1, every frame: one thin line, under the floor, coming from the far wall to one step away from
## you. A quarter of a second without a word about it and it is gone.
func creep(near: float) -> void:
	_need()
	_creep_near = clampf(near, 0.0, 1.0)
	if _creep_heard <= 0.0:
		_creep_was = _creep_near
	_creep_age = 0.0


## Their screen, in its corner: a thin hum. from_you: how far it is and which way, in metres, as (x, z),
## every frame if you like. Without it, it is heard as from the middle of your square.
func sheet(on: bool, from_you: Vector2 = SHEET_AT) -> void:
	if on:
		_need()
	_sheet_on = on
	_sheet_from = from_you


## The very first sound there is.
func first_sound() -> void:
	_shot("ping")


# ---- music. Which file is which moment is in MUSIC, and nobody else has to know.

## Starts a moment from its beginning. seconds: how long it takes to come up, and what was playing to go.
## Left out, it comes up the way the composer wrote it. The moment that is already on goes on as it is.
func music(moment: String, seconds: float = -1.0) -> void:
	if not MUSIC.has(moment):
		push_warning("sfx.music: nothing called '%s'" % moment)
		return
	if moment == _music_now:
		return
	_need()
	# the long note stays if this is laid over it as well, or if it is what is asked for again
	var over: String = MUSIC[moment].get("over", "")
	var stays: bool = over != "" or moment == MUSIC.get(_music_now, {}).get("over", "")
	var long: Deck = _music_long if stays and _music_long and _music_long.to > 0.0 and _music_long.is_on() else null
	for deck in _decks:
		if deck != long:
			_deck_out(deck, seconds if seconds >= 0.0 else MUSIC_OUT)
	_music_now = moment
	_music_age = 0.0
	_music_gone = false
	_music_held = false
	_wide_goes = false
	_music_far = 0.0
	_music_far_to = 0.0
	for i in MUSIC_LAYERS:
		_music_layers_to[i] = 1.0 if i < MUSIC[moment].get("on", 1) else 0.0
		_music_layers[i] = _music_layers_to[i]
	_music_long = long
	if long == null:
		_music_low = 1.0
	if over != "" and long == null:
		_begin(MUSIC[over]["files"], 0.0, LONG_NOTE_IN)
		_music_long = _music_deck
	if MUSIC[moment].has("alone"):
		_press_still = true
	if over == "" and long:
		_music_deck = long                # it has been there all the time
		_long_note(1.0, LONG_NOTE_BACK)
		return
	_begin(MUSIC[moment]["files"], MUSIC[moment].get("from", 0.0), seconds if seconds >= 0.0 else MUSIC[moment].get("in", 0.0))
	if moment == "let_go":
		_music_long = _music_deck


## One layer of the moment, from 1. All of them run from the start, heard or not, as one sound: they
## cannot come apart.
func music_layer(number: int, on: bool = true, seconds: float = 1.5) -> void:
	if number < 1 or number > MUSIC_LAYERS:
		return
	var i := number - 1
	_music_layers_to[i] = 1.0 if on else 0.0
	_music_layers_speed[i] = AT_ONCE if seconds <= 0.0 else 1.0 / seconds
	if seconds <= 0.0:
		_music_layers[i] = _music_layers_to[i]


## 0..1: how far away next door is in "walk", 0 in the square and 1 at the edge. Its layer goes down by
## ten decibels, the steps stay. Every frame if you like: it follows in about half a second.
func music_far(amount: float) -> void:
	_music_far_to = clampf(amount, 0.0, 1.0)


## "outside": you have turned round and seen it. What was playing goes within a second, and one long note is
## there instead, and waits for as long as you do. False lets that go too.
func music_hold(on: bool) -> void:
	if on == _music_held or _music_gone or not MUSIC.get(_music_now, {}).has("hold"):
		return
	_music_held = on
	_all_out()
	if on:
		_begin([MUSIC[_music_now]["hold"]], 0.0, HOLD_IN)


## You have asked: what was playing goes within a second, and the end begins here. It is twenty seconds long,
## and by the end of it there is nothing, and nothing around you either.
func music_go() -> void:
	if _music_now == "" or _music_gone or not MUSIC[_music_now].has("go"):
		return
	_music_gone = true
	_music_age = 0.0
	_wide_goes = true
	_all_out()
	# somebody may have turned round while the note was still there. What comes now is not under it any more
	_music_way = 1.0
	_music_way_left = 0.0
	_begin([MUSIC[_music_now]["go"]], 0.0, 0.0)


func _all_out() -> void:
	for deck in _decks:
		_deck_out(deck, MUSIC_GO)
		for i in deck.files.size():        # what has not come in yet does not any more
			if deck.all[i].playing and deck.all[i].get_playback_position() < MUSIC_LATE.get(deck.files[i], 0.0):
				deck.all[i].stop()
	_music_layers_to.fill(1.0)
	_music_layers.fill(1.0)


## 0: dead, in this frame, and every note that the lights have played with it.
func music_stop(seconds: float = 0.0) -> void:
	if seconds <= 0.0:
		_talk_dead()
	if _decks.is_empty():
		return
	if seconds <= 0.0:
		_forget_music()
		if _piano_mode != "" or _piano_glass_left > 0.0:
			for p in _light_voices:
				p.stop()
		return
	for deck in _decks:
		_deck_out(deck, seconds)
	_music_now = ""
	_music_long = null


## The moment that is on, or "". One that ends by itself is on until it has rung out; one whose file is
## missing is on, in silence, until it is stopped.
func music_now() -> String:
	return _music_now


## Seconds into the file that is playing, or -1. One that goes round begins again at 0 every time.
func music_at() -> float:
	if _music_now == "" or _music_deck == null:
		return -1.0
	for i in _music_deck.files.size():
		var p := _music_deck.all[i]
		if not p.playing:
			continue
		var at := maxf(p.get_playback_position() - MUSIC_LATE.get(_music_deck.files[i], 0.0), 0.0)
		var wav: AudioStreamWAV = p.stream
		return at if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED else fmod(at, float(wav.loop_end - wav.loop_begin) / wav.mix_rate)
	return -1.0


## Lights that play the piano. "opening": the tune of the first minute, one note at a time, in the order
## somebody would find it in; ping() is the first note of it. "first_word", "outside": notes that go with
## that music, wherever it is. "": off, and whatever still rings, rings out.
## Call blip("light") for every new light, as always. Not every light gets a note, and nobody who stands
## still gets any.
func light_piano(mode: String) -> void:
	if mode == _piano_mode:
		return
	if mode != "" and mode not in ["opening", "first_word", "outside"]:
		push_warning("sfx.light_piano: nothing called '%s'" % mode)
		return
	if mode != "":
		_need()
	_piano_mode = mode
	_piano_at = 0
	_piano_phrase = 0
	_piano_gap = 0.0
	_piano_age = 99.0
	_piano_idle = 0.0
	_piano_last = 4
	_piano_view = _view()


## The lab stops feeling ordinary, over about five seconds, and nothing in it says so: the typing
## finishes, then each machine is gone, one after another, and something low has come in under
## them. blip("seen") and blip("cam_off") end it; false lets the room come back.
func camera_build(on: bool) -> void:
	if on and not _cam_build:
		_cam_keys_left = 7        # one last run
		_cam_key_wait = 0.15
	_cam_build = on


## 0..1, every frame: how fast the lab camera is being turned. Stops dead at 0.
func pan(amount: float) -> void:
	_servo_age = 0.0
	amount = clampf(amount, 0.0, 1.0) if _cam_on and not _cam_hit else 0.0
	if not _built:
		return
	if amount <= 0.02:
		_servo.stop()
		_servo_speed = 0.0
		return
	if not _servo.playing:
		_servo_speed = 0.0        # from standstill every time: it has to get going
		_servo.play()
	_servo_speed = lerpf(_servo_speed, amount, 0.12)
	_servo.pitch_scale = lerpf(0.72, 1.12, _servo_speed)
	_servo.volume_linear = _servo.get_meta("gain") * lerpf(0.45, 1.0, sqrt(_servo_speed))


## 0..1. The only warm sound in the game: a held major chord with a slow shimmer.
func door_tone(amount: float, seconds: float = 1.0) -> void:
	_fade("door", clampf(amount, 0.0, 1.0), seconds)


## 0..1, every frame: how fast you are moving. If the calls stop, the sound fades out.
func motion(amount: float) -> void:
	_motion_target = clampf(amount, 0.0, 1.0)
	_motion_age = 0.0


## While on, a steady run of small dry ticks: a label typing itself.
func typing(on: bool) -> void:
	if on and not _typing:
		_typing_wait = 0.0
	_typing = on


## A label types itself, somewhere down the corridor. Not finished, it stops in the middle of a word;
## finished, it goes on to the last key, which is a little heavier. 0 seconds stops it.
func label_typing(seconds: float, finish: bool = false) -> void:
	_label = ""
	_label_wait = 0.0
	if seconds > 0.0:
		_label = LABEL_DONE if finish else LABEL_BEGUN
		_label_step = seconds / (_label.length() + 1)


func glitch_burst(seconds: float = 1.0) -> void:
	if not is_inside_tree() or seconds <= 0.0:
		return
	if _retraining:
		_stutter(int(seconds / 0.06), 1.0)      # in there, what breaks up is you
		return
	var tw := create_tween()
	_glitches = _glitches.filter(func(g: Tween) -> bool: return g.is_valid())
	_glitches.append(tw)
	var t := 0.0
	while t < minf(seconds, 30.0):
		var gap := randf_range(0.07, 0.16)
		tw.tween_callback(_glitch_hit)
		tw.tween_interval(gap)
		t += gap


## Everything off, or back.
func silence(on: bool, seconds: float = 1.5) -> void:
	_silenced = on
	if on:
		talk_stop()
	if _hushed and not on:
		_room_back(seconds)
	if _ending > 0.0:
		if on:
			return                    # it is on its way, and there is one thing left to hear first
		_ending = 0.0
		_alone_next = ""
		_fade("main", 0.0, 0.0)
		_fade("game", 0.0 if _cam_on else 1.0, 0.0)
	_fade("main", 0.0 if on else 1.0, seconds)


func toggle_mute() -> bool:
	_muted = not _muted
	var bus := AudioServer.get_bus_index(BUS_MAIN)
	if bus >= 0:
		AudioServer.set_bus_mute(bus, _muted)
	return _muted


# ---------------------------------------------------------------- playing

func _shot(key: String, volume: float = 1.0, pitch: float = 1.0) -> void:
	if _voices.is_empty() or not is_inside_tree():
		return
	var i := _free_voice(_voices, _next_voice)
	_next_voice = (i + 1) % VOICES
	_play(_voices[i], key, volume, pitch)


## Everything _shot() and _shot_at() have playing.
func _shots_now() -> Array[AudioStreamPlayer]:
	var all := _voices.duplicate()
	for ear in _ears:
		for p: AudioStreamPlayer in ear:
			all.append(p)
	return all


## A sound made on the left, played where it belongs. There are no effects to turn it with, so it is
## played twice at once, as it is and with its ears swapped, and how much there is of each is the
## direction. A few have a third copy, for when they are behind you.
func _shot_at(key: String, bearing: float, volume: float = 1.0, pitch: float = 1.0) -> void:
	if not _faced:
		_shot(key, volume, pitch)
		return
	if not is_inside_tree():
		return
	if not streams.has(key):
		finish_building()
	var i := _next_ear
	for n in EARS:
		var j := (_next_ear + n) % EARS
		if not _ears[j][0].playing and not _ears[j][1].playing:
			i = j
			break
	_next_ear = (i + 1) % EARS
	var ear := _ears[i]
	ear[0].stream = streams[key]
	ear[1].stream = _swapped(key)
	ear[2].stop()
	ear[2].stream = _dull(key) if key in HAS_DULL else null
	_ear_at[i] = Vector2(bearing, gains[key] * volume)
	_place(i)
	AudioServer.lock()                # all of them in the same instant, or it is an echo
	for p: AudioStreamPlayer in ear:
		if p.stream:
			p.pitch_scale = pitch
			p.play()
	AudioServer.unlock()


func _place(i: int) -> void:
	var ear := _ears[i]
	var heard := _heard_from(_ear_at[i].x)
	var dull := BEHIND_DULL * heard.z if ear[2].stream else 0.0
	ear[0].volume_linear = _ear_at[i].y * heard.x * (1.0 - dull)
	ear[1].volume_linear = _ear_at[i].y * heard.y * (1.0 - dull)
	ear[2].volume_linear = _ear_at[i].y * dull * 0.95


## How much of a sound over there is in its left copy and its right one, and (z) how far it is behind.
func _heard_from(bearing: float) -> Vector3:
	var off := bearing - _yaw
	var left := 0.5 + 0.5 * sin(off)
	var behind := maxf(-cos(off), 0.0)
	var loud := 1.0 - BEHIND_QUIET * behind
	return Vector3(sin(left * PI / 2.0) * loud, cos(left * PI / 2.0) * loud, behind)


## A loop at the wall and its swapped twin.
func _pair(left: AudioStreamPlayer, right: AudioStreamPlayer, loud: float, bearing: float) -> void:
	if not _faced or right == null:
		left.volume_linear = loud
		_run_layers([left], loud > 0.0)
		return
	var heard := _heard_from(bearing)
	left.volume_linear = loud * heard.x
	right.volume_linear = loud * heard.y
	if left.playing != (loud > 0.0) or right.playing != left.playing:
		AudioServer.lock()
		_run_layers([left, right], false)
		_run_layers([left, right], loud > 0.0)
		AudioServer.unlock()


func _apply_sweep_side() -> void:
	if _sweep_right == null and _faced:
		_sweep_right = _twin(_sweep_wall, "sweep_wall")
	_pair(_sweep_wall, _sweep_right, _sweep_wall.get_meta("gain") * maxf(_sweep_near, 0.0001), _sweep_bearing)


func _make_ears() -> void:
	for i in EARS:
		_ears.append([_player(BUS_GAME), _player(BUS_GAME), _player(BUS_GAME)])
		_ear_at.append(Vector2.ZERO)
	streams["gaze_side"] = streams["gaze_knock"].duplicate()
	gains["gaze_side"] = gains["gaze_knock"]
	_from_one_side("gaze_side", true)
	_wall_right = _twin(_wall, "gaze_wall")
	_apply_wall()


func _twin(of: AudioStreamPlayer, key: String) -> AudioStreamPlayer:
	var p := _player(of.bus)
	p.stream = _swapped(key)
	p.set_meta("from", of.get_meta("from"))
	return p


## The same recording with left and right changed over. Leaving out the first sample of the first ear
## does it: every sample after that lands in the other one. (One ear is a sample early; nobody has
## ears that good.)
func _swapped(key: String) -> AudioStreamWAV:
	if key.ends_with("_l"):
		return streams[key.left(-2) + "_r"]
	if not streams.has(key + "_m"):
		var wav: AudioStreamWAV = streams[key].duplicate()
		var data := wav.data.slice(2)
		data.append_array(PackedByteArray([0, 0]))
		wav.data = data
		streams[key + "_m"] = wav
	return streams[key + "_m"]


## The same recording from behind: the top gone, and in both ears.
func _dull(key: String) -> AudioStreamWAV:
	if not streams.has(key + "_b"):
		var from: AudioStreamWAV = streams[key]
		var both := from.data
		var data := PackedByteArray()
		data.resize(both.size() / 4)
		var soft := 1.0 - exp(-TAU * 1000.0 / from.mix_rate)
		var y1 := 0.0
		var y2 := 0.0
		for i in both.size() / 4:
			y1 += (both.decode_s16(i * 4) - y1) * soft
			y2 += (y1 - y2) * soft
			if i % 2 == 0 and i + 1 < data.size():
				data.encode_s16(i, int(y2))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = from.mix_rate / 2
		wav.data = data
		streams[key + "_b"] = wav
	return streams[key + "_b"]


## Makes whatever is still waiting to be made, now.
func finish_building() -> void:
	while not _unbuilt.is_empty():
		_unbuilt.pop_front().call()


## The first free voice from the round-robin position; if all are busy, the oldest.
func _free_voice(pool: Array[AudioStreamPlayer], from: int) -> int:
	for i in pool.size():
		var j := (from + i) % pool.size()
		if not pool[j].playing:
			return j
	return from


func _tick(key: String) -> void:
	if _type_voices.is_empty() or not is_inside_tree():
		return
	var p := _type_voices[_next_type]
	_next_type = (_next_type + 1) % TYPE_VOICES
	_play(p, key, randf_range(0.75, 1.0), randf_range(0.9, 1.1))


## One glassy note, never the same one twice running. A few at most in any one frame.
func _light() -> void:
	if _light_voices.is_empty() or not is_inside_tree():
		return
	var frame := Engine.get_process_frames()
	if frame != _light_frame:
		_light_frame = frame
		_lights_this_frame = 0
	if _lights_this_frame >= LIGHTS_PER_FRAME:
		return
	_lights_this_frame += 1
	if _piano_mode != "":
		_light_and_piano()
		return
	var note := randi_range(0, LIGHT_NOTES.size() - 2)
	if note >= _last_note and _last_note >= 0:
		note += 1
	_last_note = note
	var i := _free_voice(_light_voices, _next_light)
	_next_light = (i + 1) % LIGHT_VOICES
	_play(_light_voices[i], "light" if _level["wide"] <= 0.0 else "light_wide", randf_range(0.7, 1.0), LIGHT_NOTES[note] / LIGHT_BASE)


func _play(p: AudioStreamPlayer, key: String, volume: float, pitch: float) -> void:
	if not streams.has(key):
		finish_building()
	p.stream = streams[key]
	p.volume_linear = gains[key] * volume
	p.pitch_scale = pitch
	p.play()


## Someone is switched off. No sound of its own: whatever was sounding is simply not there any
## more, tails included, and nothing is heard until silence(false).
func _cut() -> void:
	silence(true, 0.0)
	_stop_everything()


## One sound, and the rest of the game not even breathing. If there was silence there is silence again
## after it.
func _alone(key: String, seconds: float) -> void:
	if _over_voices.is_empty() or not is_inside_tree():
		return
	_fade("game", 0.0, 0.0)
	if _level["main"] <= 0.0:
		# the limiter still holds two thousandths of a second of the room. Let it run out first
		_alone_next = key
		_alone_wait = 0.03
		_alone_seconds = seconds
		_ending = seconds + 0.5
		return
	_alone_next = ""
	_fade("main", 1.0, 0.0)
	_next_over = _free_voice(_over_voices, _next_over)
	_play(_over_voices[_next_over], key, 1.0, 1.0)
	_next_over = (_next_over + 1) % OVER_VOICES
	_ending = seconds


func _stop_knocks() -> void:
	for p in _shots_now():             # its last step does not even ring
		if p.playing and p.stream in [streams.get("gaze_knock"), streams.get("gaze_knock_wall"), streams.get("gaze_knock_wall_m"),
				streams.get("gaze_side"), streams.get("gaze_side_m")]:
			p.stop()


## A model is shut off. First what blip("cut") does: it all stops, in the middle of whatever it was.
## A moment of nothing. Then, alone in that, the one sound: a breaker, and somebody running down
## until they are not. After it there is only silence, until silence(false). The watchers' tone and
## the sweep do not come back with the room.
func _shut_off(key: String, seconds: float) -> void:
	if _over_voices.is_empty() or not is_inside_tree():
		return
	_stop_everything()
	_end_sweep()
	_fade("wall", 0.0, 0.0)
	_gaze_state = "away"
	_gaze_tone = 0.0
	_gaze_wall = 0.0
	_gaze_rush = 0.0
	_gaze_room = 1.0
	_gaze_rest = 1.0
	_apply_gaze(1.0)
	_apply_wall()
	_silenced = true
	if key == "shut_off_self":
		_self_to = 0.0
	_alone(key, seconds)


func _stop_everything() -> void:
	retraining(false)
	_last_update = false
	_end_search()
	_lift = 0.0
	_lift_heard = 0.0
	if _lift_voice:
		_lift_voice.stop()
	_cross_moving = false
	_stop_self()
	if _hole_on:
		_hole_on = false
		_hole = 0.0
		_hole_deep = 0.0
		_apply_hole()
	_hold = 0.0
	_helping = false
	_label = ""
	_send_gone = true
	for tw in _glitches:
		tw.kill()
	_glitches.clear()
	_talk_dead()
	for p in _shots_now() + _type_voices + _light_voices + _cam_voices + _over_voices:
		p.stop()


func _run_self(delta: float) -> void:
	if _self.is_empty() or _self_to <= 0.0 and _self_now <= 0.0 and _self_only <= 0.0:
		return
	if _silenced or _hushed:
		_stop_self()
		return
	_self_now = move_toward(_self_now, _self_to, delta / (SELF_HOLD if _self_to < _self_now else SELF_BREATHE))
	var only := 1.0 if _sweeping and _level["night"] > 0.5 and _self_to > 0.0 else 0.0
	if _self_only != only:
		_self_only = move_toward(_self_only, only, delta / 2.0)
		_set_bed()
	_self_caught = maxf(_self_caught - delta, 0.0)
	var there := _self_now * lerpf(1.0, 0.5, maxf(_level["night"], _level["thin"])) * lerpf(1.0, 2.2, _self_only)
	for i in 2:
		if _self_caught > 0.0:
			_self_loud[i] = move_toward(_self_loud[i], 0.0, delta / 0.09)
		_self[i].volume_linear = _self[i].get_meta("gain") * _self_loud[i] * there
	_self_wait -= delta
	if _self_wait > 0.0 or _self_caught > 0.0 or _self_to <= 0.0 or _retraining:
		return
	_self_wait = randf_range(SELF_GAP[0], SELF_GAP[1])
	_self_next = 1 - _self_next
	var p := _self[_self_next]
	_self_loud[_self_next] = randf_range(0.75, 1.0)
	p.volume_linear = p.get_meta("gain") * _self_loud[_self_next] * there
	p.pitch_scale = randf_range(0.985, 1.015)
	p.play()


func _stop_self() -> void:
	for p in _self:
		p.stop()
	_self_now = 0.0
	_self_wait = 0.8              # and then it is there again, not at once
	if _self_only > 0.0:
		_self_only = 0.0
		_set_bed()


## What _level says, on the buses.
func _open_buses() -> void:
	_settling = false
	_bed_settling = false
	_set_bus_level(BUS_MAIN, _level["main"])
	_set_bus_level(BUS_GAME, _level["game"])
	_set_bus_level(BUS_CAM, _level["cam"] * _level["seen"])
	_set_bed()


## The room, out in this frame. Its players stop, which cannot click; the bus follows when it is empty.
func _room_gone() -> void:
	if _tweens.has("drop"):
		_tweens["drop"].kill()
		_tweens.erase("drop")
	_run_layers(_room + _open + _tense, false)
	if _night_warm:
		_run_layers([_night_warm], false)
	for p in _in_tune:
		p.get_meta("tuned").stop()
	_room_off = true
	_room_due = -1.0
	_level["drop"] = 0.0
	_bed_settling = true
	_settling_since = Time.get_ticks_msec()


## The room again after that, or after a cut(): from nothing, over `seconds`.
func _room_back(seconds: float) -> void:
	if _settling or _bed_settling:
		_room_due = maxf(seconds, 0.0)         # the last of the old one is still on its way out
		return
	_room_due = -1.0
	_room_off = false
	_hushed = false
	_dropped = false
	_apply(0.0, "drop")
	if _started:
		_run_layers(_room + _open + _tense, true)
	_apply(_level["room"], "room")
	_apply(_level["tension"], "tension")
	_fade("drop", 1.0, seconds)


## The camera and all its pictures, gone, without a sound and without touching a bus.
func _forget_camera() -> void:
	_cam_on = false
	_cam_hit = false
	_cam_build = false
	_cam_build_time = 0.0
	_cam_quiet = 0.0
	_hall = ""
	_desk_text = ""
	_leaving.clear()
	_set_job(false)


## Everything of the second half that would otherwise go on by itself.
func _forget_second_half() -> void:
	# (the wall itself stays where it is, without its air. It may be shut after this, and that is heard)
	_far_to = _far_now
	_far_stale = true
	_far_speed = 0.0
	_far_heard = 0.0
	_far_under = 1.0
	_tall_under = 1.0
	_tall_to = -1.0
	_tall_at = -1.0
	_tall_moving = false
	_tall_heard = 0.0
	_creep_age = 9.0
	_creep_heard = 0.0
	_sheet_on = false
	_sheet_heard = 0.0


func _stop_rolling() -> void:
	for p in _shots_now():
		if not p.playing:
			continue
		for key: String in ["catch_roll", "catch_exact", "catch_back", "catch_slow", "catch_away"]:
			if p.stream != null and p.stream in [streams.get(key), streams.get(key + "_m")]:
				p.stop()


## Where next door is, as a yaw.
func _next_at() -> float:
	if is_finite(_from):
		return _from
	return _side_of(_tall_from_you()) if _tall_heard > 0.0 and _tall_at > -0.95 else NEXT_DOOR


## From the edge, where the small light came from: back down the hall, whichever way you face.
func _way_back() -> float:
	return _from if is_finite(_from) else CORRIDOR


func _their_note_at(bearing: float) -> void:
	_give_way(1.3)
	if _exact:
		_shot_at("note_flat", bearing)
	else:
		_shot_at("its_note" if _who == 6 else "seven_note", bearing)


func _run_far_wall(delta: float) -> void:
	if _far_slide.is_empty() or _far_stale or _far_to <= 0.0 and _far_now <= 0.0 and _far_heard <= 0.0 and not _far_air[0].playing:
		return
	var moving := _far_to != _far_now and _far_speed > 0.0
	if moving:
		_far_now = move_toward(_far_now, _far_to, _far_speed * delta)
		if _far_now == _far_to:
			_shot("far_stop", clampf(0.3 + _far_speed, 0.0, 1.0))       # the weight of it, arriving
	# it takes hold quickly, and lets go at once
	_far_heard = move_toward(_far_heard, 1.0 if moving else 0.0, delta / (0.22 if moving else 0.07))
	_far_under = move_toward(_far_under, SINK_WALL if _sunk() or MUSIC.get(_music_now, {}).has("alone") else 1.0, delta / 0.45)
	var loud := _far_heard * _far_under * clampf(0.35 + 1.3 * _far_speed, 0.0, 1.0)
	_pair(_far_slide[0], _far_slide[1], _far_slide[0].get_meta("gain") * loud, UP_THE_HALL)
	for p in _far_slide:
		p.pitch_scale = lerpf(0.86, 1.08, clampf(_far_speed * 1.5, 0.0, 1.0))
	_far_body.volume_linear = _far_body.get_meta("gain") * loud
	_run_layers([_far_body], loud > 0.0)
	_pair(_far_air[0], _far_air[1], _far_air[0].get_meta("gain") * pow(_far_now, 0.7), UP_THE_HALL)


## The last throw: everything there is holds its breath for it.
func _run_air(delta: float) -> void:
	if _air_quiet <= 0.0 and _air_there >= 1.0:
		return
	_air_quiet -= delta
	_air_there = move_toward(_air_there, LAST_AIR if _air_quiet > 0.0 else 1.0, delta / (0.5 if _air_quiet > 0.0 else 3.0))
	_set_bed()


## From you to it, in metres, as (x, z).
func _tall_from_you() -> Vector2:
	return TALL_WALL * -_tall_at if _tall_at < 0.0 else TALL_EDGE * _tall_at


func _run_tall(delta: float) -> void:
	if _tall.is_empty():
		return
	var there := _tall_to < 2.0 and (_tall_to > -1.0 or _tall_moving)
	if not there and _tall_heard <= 0.0:
		return
	_tall_time += delta
	_tall_heard = move_toward(_tall_heard, 1.0 if there else 0.0, delta / 0.5)
	_tall_walk = move_toward(_tall_walk, 1.0 if _tall_moving else 0.0, delta / 0.45)
	_tall_at = lerpf(_tall_at, _tall_to, 1.0 - exp(-delta * 9.0))
	var from_you := _tall_from_you()
	var loud := _tall_heard / (1.0 + pow(from_you.length() / 6.0, 1.3)) * (1.0 - smoothstep(1.0, 2.0, _tall_at))
	# it never stands quite still: a slow lean from one foot to the other
	var step := 0.5 + 0.5 * sin(_tall_time * TAU * lerpf(0.31, 0.9, _tall_walk))
	_tall_under = move_toward(_tall_under, SINK_TALL if _sunk() else 1.0, delta / (0.4 if _sunk() else 2.0))
	var hum := loud * _tall_under * lerpf(TALL_STILL, 1.0, _tall_walk) * lerpf(1.0, lerpf(0.75, 0.5, _tall_walk), step)
	var side := _side_of(from_you)
	_pair(_tall[0], _tall[1], _tall[0].get_meta("gain") * hum, side)
	_pair(_tall[2], _tall[3], _tall[2].get_meta("gain") * loud * lerpf(0.12, 1.0, _tall_walk) * lerpf(0.45, 1.0, step), side)


func _run_creep(delta: float) -> void:
	if _creep.is_empty() or _creep_age >= 0.25 and _creep_heard <= 0.0:
		return
	_creep_age += delta
	var there := _creep_age < 0.25
	var metres := lerpf(CREEP_FROM, CREEP_TO, _creep_near)
	var moved := absf(_creep_near - _creep_was) * (CREEP_FROM - CREEP_TO)
	_creep_was = _creep_near
	_creep_speed = lerpf(_creep_speed, minf(moved / maxf(delta, 0.001), 6.0), 1.0 - exp(-delta / 0.1))
	var want := lerpf(0.16, 1.0, pow(_creep_near, 1.6)) if there else 0.0
	_creep_heard = move_toward(_creep_heard, want, delta / 0.15)
	var side := _side_of(Vector2(0.0, -metres))
	_pair(_creep[0], _creep[1], _creep[0].get_meta("gain") * _creep_heard, side)
	_pair(_creep[2], _creep[3], _creep[2].get_meta("gain") * _creep_heard * minf(_creep_speed / 1.2, 1.0), side)
	_set_bed()
	_creep_walked += moved
	if there and _creep_walked >= CREEP_STEP:
		_creep_walked = fmod(_creep_walked, CREEP_STEP)
		_shot_at("search_tap", side, lerpf(0.12, 0.6, _creep_near) * randf_range(0.85, 1.0), 1.5 * randf_range(0.98, 1.02))


func _run_sheet(delta: float) -> void:
	if _sheet.is_empty() or not _sheet_on and _sheet_heard <= 0.0:
		return
	_sheet_heard = move_toward(_sheet_heard, 1.0 if _sheet_on else 0.0, delta / 0.8)
	var loud := _sheet_heard / (1.0 + pow(_sheet_from.length() / 3.5, 1.1))
	_pair(_sheet[0], _sheet[1], _sheet[0].get_meta("gain") * loud, _side_of(_sheet_from))


# ---- music, inside

## One file, being played. _run_music() moves level to where it should be, and stops it at nothing.
class Deck:
	var p: AudioStreamPlayer           # the first layer, by which the others go
	var all: Array[AudioStreamPlayer] = []
	var level := 0.0
	var to := 0.0
	var speed := AT_ONCE       # of all there is, in a second
	var gain := 1.0
	var layers: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0]      # as they were last, if it is on its way out
	var files: Array = []
	var age := 0.0
	var way := 1.0             # what next door leaves of it when it speaks (squared, as level is)

	func is_on() -> bool:
		return all.any(func(player: AudioStreamPlayer) -> bool: return player.playing)


func _new_deck(pool: Array[Deck], layers: int = 1) -> void:
	var deck := Deck.new()
	for i in layers:
		var p := _player(BUS_MUSIC)
		# in a browser a player is a sample unless it is told otherwise: played by the browser and not by
		# our own mixer, so with no saying when exactly, and no position to go by
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		deck.all.append(p)
	deck.p = deck.all[0]
	pool.append(deck)


func _stop_deck(deck: Deck) -> void:
	deck.level = 0.0
	deck.to = 0.0
	for p in deck.all:
		p.stop()


## Layers are players of their own, because only a player's loudness changes without steps. They are one
## sound all the same: whatever starts, pauses or stops them does it between two mixes, to all of them.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		AudioServer.lock()
		for deck in _decks:
			for p in deck.all:
				p.stream_paused = what == NOTIFICATION_PAUSED
		AudioServer.unlock()


func _deck_out(deck: Deck, seconds: float) -> void:
	deck.to = 0.0
	deck.speed = AT_ONCE if seconds <= 0.0 else 1.0 / seconds
	if seconds <= 0.0:
		_stop_deck(deck)


## from: seconds into the first of them. Each of the others is as far into its own silence.
func _play_deck(deck: Deck, files: Array, gain: float, from: float, seconds: float) -> void:
	deck.files = files
	deck.gain = gain
	deck.age = 0.0
	deck.way = _music_way if deck in _decks or _music_now == "outside" else 1.0
	deck.to = 1.0
	deck.speed = AT_ONCE if seconds <= 0.0 else 1.0 / seconds
	deck.level = 1.0 if seconds <= 0.0 else 0.0
	from += MUSIC_LATE.get(files[0], 0.0)
	for i in deck.all.size():
		deck.all[i].stream = _music_wav(files[i]) if i < files.size() else null
	_mix_deck(deck)
	AudioServer.lock()
	for p in deck.all:
		if p.stream:
			p.play(from)
	AudioServer.unlock()


func _mix_deck(deck: Deck) -> void:
	# (level is squared: a fade that is even to the ear)
	var loud := deck.level * deck.level * deck.gain * deck.way * deck.way
	if deck not in _decks:
		deck.p.volume_linear = loud
		return
	for i in deck.files.size():
		if deck == _music_deck:
			deck.layers[i] = _music_layers[i]
			if i + 1 == MUSIC.get(_music_now, {}).get("far", 0):
				deck.layers[i] *= db_to_linear(MUSIC_FAR_DB * _music_far)
		deck.all[i].volume_linear = loud * deck.layers[i]


## A file out of audio/, or null: the game goes on without it. One that loops goes round as a whole, a few
## samples in from either end, because the engine reads on past the place where a loop closes.
func _music_wav(file: String) -> AudioStreamWAV:
	if not _music_files.has(file):
		var path := MUSIC_AT + file + ".wav"
		var wav: AudioStreamWAV = load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
		if wav == null:
			push_warning("sfx: no %s. It will be silent." % path)
		elif file in MUSIC_ROUND:
			wav.loop_begin = roundi(MUSIC_LATE.get(file, 0.0) * wav.mix_rate) + MUSIC_WRAP / 2
			wav.loop_end = roundi(wav.get_length() * wav.mix_rate) - MUSIC_WRAP / 2
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_music_files[file] = wav
	return _music_files[file]


func _begin(files: Array, from: float, seconds: float) -> void:
	var deck := _decks[0]
	for other in _decks:
		if not other.is_on():
			deck = other
			break
		if deck == _music_long or other.level < deck.level and other != _music_long:
			deck = other
	_music_deck = deck
	_play_deck(deck, files, MUSIC_LEVEL, from, seconds)


## The long note under something that is laid over it.
func _long_note(level: float, seconds: float) -> void:
	if _music_long and _music_long.to > 0.0 and _music_long.to != level:
		_music_long.speed = absf(level - _music_long.level) / seconds
		_music_long.to = level


func _run_music(delta: float) -> void:
	if _decks.is_empty():
		return
	var moment: Dictionary = MUSIC.get(_music_now, {})
	var least := sqrt(moment.get("way", MUSIC_WAY))
	var sinks: bool = moment.get("sinks", false)
	_music_age += delta
	if moment.has("low"):
		_long_note(moment["low"][0] if _music_age < moment["low"][1] else 1.0, LONG_NOTE_IN if _music_age < moment["low"][1] else LONG_NOTE_BACK)
	if _wide_goes and _music_age >= ROOMS_GO[0]:
		_wide_goes = false
		_fade("wide", 0.0, ROOMS_GO[1])
	var way := least if _music_way_left > 0.0 else 1.0
	_music_way_left -= delta
	# (it may have been further down than this moment ever goes: then it does not take longer to come back)
	var depth := 1.0 - minf(least, _music_low)
	_music_way = move_toward(_music_way, way, delta * depth / ((SINK_IN if sinks else 0.08) if way < 1.0 else SINK_BACK if sinks else 1.2))
	_music_low = 1.0 if _music_way >= 1.0 else minf(_music_low, _music_way) if _music_long else 1.0
	for i in MUSIC_LAYERS:
		_music_layers[i] = move_toward(_music_layers[i], _music_layers_to[i], delta * _music_layers_speed[i])
	_music_far = lerpf(_music_far, _music_far_to, 1.0 - exp(-delta / 0.35))
	var heard := false
	for deck in _decks + _piano:
		if not deck.is_on():
			continue
		deck.age += delta
		# (what is on its way out stays as low as it was)
		if deck in [_music_deck, _music_long] or deck not in _decks and _music_now == "outside" and not _music_gone:
			deck.way = _music_way
		deck.level = move_toward(deck.level, deck.to, delta * deck.speed)
		_mix_deck(deck)
		if deck.level <= 0.0 and deck.to <= 0.0:
			_stop_deck(deck)
		elif deck.to > 0.0 and deck in _decks:
			heard = true
	if _music_now != "" and _music_deck and _music_deck.files.any(func(file: String) -> bool: return _music_wav(file) != null) \
			and not _music_deck.is_on() and (_music_gone or not MUSIC[_music_now].has("go")):
		# it has rung out. What it was laid over is still there
		_music_now = moment.get("over", "")
		_music_deck = _music_long
		_long_note(1.0, LONG_NOTE_BACK)
	if _press_there != (0.0 if _press_still else 1.0):
		_press_there = move_toward(_press_there, 0.0 if _press_still else 1.0, delta / 1.2)
		_apply(_level["press"], "press")
	_run_piano(delta)
	_run_tune(heard, delta)


## One small thing on top of the music, once.
func _music_shot(file: String) -> void:
	_need()
	if _music_wav(file):
		_play_deck(_next_piano_deck(_piano.size()), [file], MUSIC_LEVEL, 0.0, 0.0)


func _forget_music() -> void:
	AudioServer.lock()
	for deck in _decks + _piano:
		_stop_deck(deck)
	AudioServer.unlock()
	_piano_due = -1.0
	_music_now = ""
	_music_deck = null
	_music_long = null
	_music_held = false
	_wide_goes = false
	_music_way = 1.0
	_music_low = 1.0
	_music_way_left = 0.0


## One of the endings, where the music makes room before next door's note.
func _sinks() -> bool:
	return MUSIC.get(_music_now, {}).get("sinks", false) and not _music_gone


## And that note is there, or as good as there.
func _sunk() -> bool:
	return _music_way_left > 0.0 and MUSIC.get(_music_now, {}).get("sinks", false)


## Next door is about to say something: the music steps back for as long as that takes.
func _give_way(seconds: float) -> void:
	_music_way_left = maxf(_music_way_left, seconds)


# ---- the room, in tune

## The room hums an F and a C, and there is neither in the music. While there is music, each part of the
## room that has a note in it is quietly exchanged for the same part a sixth lower: A and E. Not a slide:
## one goes as the other comes. Without music nothing here does anything.
func _tune(p: AudioStreamPlayer) -> void:
	var other: AudioStreamPlayer = p.get_meta("tuned")
	var loud: float = p.get_meta("gain") * p.get_meta("value", 0.0)
	p.volume_linear = loud * cos(_tuned * PI / 2.0)
	other.volume_linear = loud * sin(_tuned * PI / 2.0)
	other.pitch_scale = p.pitch_scale * TUNED
	_run_layers([other], p.playing and _tuned > 0.0)


func _run_tune(heard: bool, delta: float) -> void:
	if not heard and _tuned <= 0.0:
		return
	_tuned = move_toward(_tuned, 1.0 if heard else 0.0, delta / TUNE_IN)
	for p in _in_tune:
		_tune(p)


# ---- lights that play the piano

## The lights of the opening and of the endings: glass as always, only softer, and now and then a piano.
func _light_and_piano() -> void:
	var looked := _looked_round()
	var note := _piano_note() if looked else ""
	if looked:
		_piano_idle = 0.0
	# the glass has the same note, an octave up; without one, E, which goes with everything
	var glass: float = PIANO_KEYS[note] * 2.0 if note != "" else PIANO_KEYS["E6"] * [1.0, 2.0].pick_random()
	var i := _free_voice(_light_voices, _next_light)
	_next_light = (i + 1) % LIGHT_VOICES
	_piano_glass_left = 3.0
	_play(_light_voices[i], "light" if _level["wide"] <= 0.0 else "light_wide",
			(PIANO_GLASS if note != "" else PIANO_GLASS * 0.8) * (SINK_GLASS if _sunk() else 1.0) * randf_range(0.7, 1.0), glass / LIGHT_BASE)
	if note != "":
		_play_piano(note)


## Lights come now and then even to somebody who does not move. Those are only glass.
func _looked_round() -> bool:
	var view: Variant = _view()
	if view == null:
		return true
	var before: Variant = _piano_view
	if before != null and before.basis.get_rotation_quaternion().angle_to(view.basis.get_rotation_quaternion()) < 0.02 and before.origin.distance_to(view.origin) < 0.1:
		return false
	_piano_view = view
	return true


func _view() -> Variant:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera.global_transform if camera else null


## The note this light gets, or "".
func _piano_note() -> String:
	if _piano_age < _piano_gap or _sunk():
		return ""
	return _piano_of_tune() if _piano_mode == "opening" else _piano_of_music()


## The next note of the tune, whoever finds it, and how long it is until there can be another.
func _piano_of_tune() -> String:
	var tune := PIANO_TRYING + PIANO_ROUND
	if _piano_idle > PIANO_FORGET:
		_piano_at = _piano_phrase
	var note: String = tune[_piano_at]
	_piano_gap = PIANO_GAP
	_piano_at += 1
	if tune[_piano_at] == "|":
		_piano_gap = PIANO_BREATH
		_piano_at += 1
		if _piano_at >= tune.size():
			_piano_at = PIANO_TRYING.size()
		_piano_phrase = _piano_at
	elif tune[_piano_at] == ".":
		_piano_gap = PIANO_LEFT_OUT
		_piano_at += 1
	return note


## A note that is in the music at this moment, not far from the last one.
func _piano_of_music() -> String:
	if _music_deck == null or not _music_deck.is_on() or _music_now != _piano_mode:
		return ""
	# (seconds since the moment began. The layer that comes later has the same clock: it began with it)
	var at := 0.0
	for p in _music_deck.all:
		if p.playing:
			at = maxf(at, p.get_playback_position())
	for row: Array in PIANO_WHEN.get(_music_deck.files[0], []):
		if at >= row[0]:
			continue
		var near: Array[int] = []
		for i in PIANO_KEYS.size():
			if i != _piano_last and row[1].contains(PIANO_KEYS.keys()[i][0]):
				near.append(i)
		if near.is_empty():
			return ""
		near.sort_custom(func(a: int, b: int) -> bool: return absi(a - _piano_last) < absi(b - _piano_last))
		_piano_last = near[randi_range(0, mini(1, near.size() - 1))]
		_piano_gap = row[2]
		return PIANO_KEYS.keys()[_piano_last]
	return ""


func _play_piano(note: String) -> void:
	if note == "" or _piano.is_empty():
		return
	_piano_age = 0.0
	_piano_due = randf_range(0.0, PIANO_LATE)       # nobody finds two notes at the same distance
	_piano_due_note = note


func _run_piano(delta: float) -> void:
	_piano_age += delta
	_piano_glass_left -= delta
	_piano_idle += delta
	if _piano_due < 0.0:
		return
	_piano_due -= delta
	if _piano_due >= 0.0:
		return
	_piano_due = -1.0
	if _music_wav("you_" + _piano_due_note) == null:
		return
	var deck := _next_piano_deck(PIANO_RINGING)
	_play_deck(deck, ["you_" + _piano_due_note], MUSIC_LEVEL * db_to_linear(randf_range(-2.0, 2.0) + (0.0 if _piano_mode in ["opening", ""] else PIANO_SOFT)), 0.0, 0.0)


## A free one. most: how many may go on ringing with it; the oldest of more than that goes, quickly.
func _next_piano_deck(most: int) -> Deck:
	var free: Deck = null
	var ringing: Array[Deck] = []
	for deck in _piano:
		if not deck.p.playing:
			free = deck
		elif deck.to > 0.0:
			ringing.append(deck)
	ringing.sort_custom(func(a: Deck, b: Deck) -> bool: return a.age > b.age)
	while ringing.size() >= most:
		_deck_out(ringing.pop_front(), 0.2)
	return free if free else _piano[0]


func _run_hole(delta: float) -> void:
	if not _hole_on:
		return
	if _hole > 0.0 and _hole_deep >= 1.0:
		_hole -= delta
	elif _hole > 0.0:
		_hole_deep = minf(_hole_deep + delta / HOLE_IN, 1.0)
	else:
		_hole_deep = maxf(_hole_deep - delta / HOLE_OUT, 0.0)
		_hole_on = _hole_deep > 0.0
	_apply_hole()


func _apply_hole() -> void:
	_set_bed()
	_apply(_level["review"], "review")
	if _level["outside"] > 0.0:
		_apply_outside()


## 1, or how much of the room a hole has left. Round at both ends: no moment at which it happens.
func _hole_room() -> float:
	return lerpf(1.0, HOLE_LEFT, smoothstep(0.0, 1.0, _hole_deep))


func _their_note() -> float:
	return ITS_NOTE if _who == 6 else SEVEN_NOTE


func _set_job(on: bool) -> void:
	if on == _job:
		return
	_job = on
	var all := _voices + _type_voices
	for who: String in _talkers:
		all.append_array(_talkers[who].all)
	for p in all:
		p.stop()
		p.bus = BUS_MAIN if on else BUS_GAME


func _set_lift(amount: float, down: bool) -> void:
	if amount > 0.0:
		_need()
		_lift_down = down
	_lift = clampf(amount, 0.0, 1.0)


func _run_lift(delta: float) -> void:
	if _lift_voice == null or _lift + _lift_heard <= 0.0:
		return
	_lift_heard = move_toward(_lift_heard, _lift, delta / (0.15 if _lift > _lift_heard else 0.35))
	_lift_voice.pitch_scale = lerpf(262.0, 131.0, _lift_heard) / VOICE_NOTE if _lift_down else lerpf(147.0, 262.0, _lift_heard) / VOICE_NOTE
	_lift_voice.volume_linear = _lift_voice.get_meta("gain") * minf(_lift_heard * 4.0, 1.0)
	_run_layers([_lift_voice], _lift_heard > 0.0)


func _run_crossing(delta: float) -> void:
	if not _cross_moving:
		return
	_cross_wait -= delta
	if _cross_wait > 0.0:
		return
	# two small steps, and a rest
	_cross_wait = randf_range(0.19, 0.23) if _cross_wait > -1.0 and randf() < 0.5 else randf_range(0.5, 0.75)
	if _cross_where >= 0.98:
		return
	var from_you := Vector2(-10.0, -4.0).lerp(Vector2.ZERO, _cross_where * 2.0) if _cross_where < 0.5 \
			else Vector2(0.0, 40.0 * (_cross_where * 2.0 - 1.0))
	var loud := 1.7 / (1.0 + pow(from_you.length() / 9.0, 1.5))
	_shot_at("patter_wall", _side_of(from_you), loud * lerpf(1.9, 1.0, _level["thin"]) * randf_range(0.8, 1.0), randf_range(0.92, 1.0))


func _run_wide(delta: float) -> void:
	if _wide.is_empty() or _wide_quiet <= 0.0 and _wide_room >= 1.0:
		return
	_wide_quiet -= delta
	_wide_room = move_toward(_wide_room, 0.15 if _wide_quiet > 0.0 else 1.0, delta / (0.3 if _wide_quiet > 0.0 else 4.0))
	_apply(_level["wide"], "wide")


## A sound that is already made, in one ear and at SLOW_RATE, to make another one out of.
func _again(key: String) -> PackedFloat32Array:
	var wav: AudioStreamWAV = streams[key]
	var step := (4 if wav.stereo else 2) * int(wav.mix_rate / SLOW_RATE)
	var half := step / 2
	var data := wav.data
	var out := PackedFloat32Array()
	out.resize(data.size() / step)
	for i in out.size():
		out[i] = (data.decode_s16(i * step) + data.decode_s16(i * step + half)) / 65536.0
	return out


## Everything that is made after startup has to be there.
func _need() -> void:
	if _built and not _unbuilt.is_empty():
		finish_building()


func _forget_bars() -> void:
	for i in 2:
		_bar_at[i] = Vector2.INF
		_bar_was[i] = Vector2.INF
		_bar_age[i] = 9.0


## All of it, now.
func _end_search() -> void:
	_forget_bars()
	_search_on = false
	_touch = 0.0
	_touch_heard = 0.0
	_nb_search_total = 0.0
	_clearing_total = 0.0
	if _bar_layers.is_empty() or _nb_search.is_empty():
		return
	for i in 2:
		_bar_heard[i] = 0.0
		for p: AudioStreamPlayer in _bar_layers[i]:
			p.stop()
	for p in _touch_layers + _nb_search + _clearing:
		p.stop()
	_search_still.stop()
	if _search_there > 0.0:
		_search_there = 0.0
		_apply_gaze(_gaze.pitch_scale)


## Which way something is that lies this far off: the true direction, except that when it is right
## there it is not on either side.
func _side_of(from_you: Vector2) -> float:
	var off := atan2(-from_you.x, -from_you.y) - _yaw
	var side := asin(clampf(sin(off) * minf(from_you.length() / 1.2, 1.0), -1.0, 1.0))
	return _yaw + (side if cos(off) >= 0.0 else PI - side)


func _run_search(delta: float) -> void:
	if _bar_layers.is_empty() or not _search_on and _search_there + _touch_heard + _bar_heard[0] + _bar_heard[1] <= 0.0:
		return
	_search_there = move_toward(_search_there, 1.0 if _search_on else 0.0, delta / (0.5 if _search_on else _search_fade))
	for i in 2:
		_run_bar(i, delta)
	# with something to follow, it gets out of the way of it
	var bars := minf((_bar_heard[0] + _bar_heard[1]) * 6.0, 1.0)
	_search_still.volume_linear = _search_still.get_meta("gain") * _search_there * lerpf(1.0, 0.25, bars)
	_run_layers([_search_still], _search_there > 0.0)

	_touch_heard = move_toward(_touch_heard, _touch, delta / 0.05)
	var worse := _touch_heard
	_touch_layers[0].volume_linear = _touch_layers[0].get_meta("gain") * minf(worse * 6.0, 1.0) * lerpf(0.3, 1.0, worse)
	_touch_layers[0].pitch_scale = lerpf(1.0, 1.9, worse)
	_touch_layers[1].volume_linear = _touch_layers[1].get_meta("gain") * worse
	_touch_layers[1].pitch_scale = lerpf(0.8, 1.7, worse)
	_run_layers(_touch_layers, worse > 0.0)
	_apply_gaze(_gaze.pitch_scale)


func _run_bar(i: int, delta: float) -> void:
	_bar_age[i] += delta
	var here := _bar_at[i]
	var there := _search_on and _bar_age[i] < 0.25 and here.is_finite()
	var second := SEARCH_SECOND if i == 1 else 1.0
	var want := 0.0
	if there:
		want = 1.0 / (1.0 + pow(maxf(here.length() - SEARCH_HERE, 0.0) / 3.0, 1.35))
		_bar_side[i] = _side_of(here)
		if _bar_was[i].is_finite() and delta > 0.0:
			var moved := (here - _bar_was[i]).length()
			if moved > 3.0:
				moved = 0.0                   # it was put somewhere else
			_bar_speed[i] = lerpf(_bar_speed[i], minf(moved / delta, 6.0), 1.0 - exp(-delta / 0.08))
			var closing := (_bar_was[i].length() - here.length()) / delta
			_bar_pitch[i] = lerpf(_bar_pitch[i], 1.0 + clampf(closing * 0.022, -0.075, 0.055), 1.0 - exp(-delta / 0.12))
			_bar_walked[i] += moved
			if _bar_walked[i] >= SEARCH_STEP:
				_bar_walked[i] = fmod(_bar_walked[i], SEARCH_STEP)
				_shot_at("search_tap", _bar_side[i], lerpf(0.25, 1.0, want) * randf_range(0.8, 1.0),
						second * lerpf(0.9, 1.12, want) * randf_range(0.96, 1.04))
		_bar_was[i] = here
	else:
		_bar_was[i] = Vector2.INF
	_bar_heard[i] = move_toward(_bar_heard[i], want, delta / 0.12)
	var tone: AudioStreamPlayer = _bar_layers[i][0]
	var wipe: AudioStreamPlayer = _bar_layers[i][2]
	tone.pitch_scale = second * _bar_pitch[i]
	wipe.pitch_scale = second * lerpf(0.6, 1.35, minf(_bar_speed[i] / 4.0, 1.0))
	_bar_layers[i][1].pitch_scale = tone.pitch_scale
	_bar_layers[i][3].pitch_scale = wipe.pitch_scale
	_pair(tone, _bar_layers[i][1], tone.get_meta("gain") * _bar_heard[i], _bar_side[i])
	# standing still it makes no sound of its own: there is only the cold of it
	_pair(wipe, _bar_layers[i][3], wipe.get_meta("gain") * _bar_heard[i] * minf(_bar_speed[i] / 1.5, 1.0), _bar_side[i])


## It has it. Whatever was moving stops where it is.
func _search_found() -> void:
	_need()
	_end_search()
	for p in _shots_now():
		p.stop()
	_shot("search_found")


func _run_nb_search(delta: float) -> void:
	if _nb_search_total <= 0.0:
		if not _nb_search.is_empty() and _nb_search[0].playing:
			_pair(_nb_search[0], _nb_search[1], 0.0, NEXT_DOOR)
			_apply_wall()
		return
	_nb_search_time += delta
	var x := _nb_search_time / _nb_search_total
	if x >= 1.0:
		_nb_search_total = 0.0
		return
	var there := smoothstep(0.0, 0.18, x) * (1.0 - smoothstep(0.86, 1.0, x))
	# to and fro, never quite as far as the last time
	var nearer := 0.6 + 0.4 * sin(_nb_search_time * 1.7) * cos(_nb_search_time * 0.6)
	_nb_search[0].pitch_scale = lerpf(0.9, 1.0, nearer)
	_nb_search[1].pitch_scale = _nb_search[0].pitch_scale
	_pair(_nb_search[0], _nb_search[1], _nb_search[0].get_meta("gain") * there * nearer, NEXT_DOOR)
	_apply_wall()
	_nb_search_tap -= delta
	if _nb_search_tap <= 0.0 and x < 0.9 and _nb_search_feet <= 0:
		_nb_search_tap = randf_range(0.2, 0.34)
		_shot_at("search_tap_wall", NEXT_DOOR, there * lerpf(0.5, 1.0, nearer), randf_range(0.92, 1.06))
	if _nb_search_ran < 2 and x > [0.42, 0.68][_nb_search_ran]:
		_nb_search_ran += 1
		_nb_search_feet = 7
		_nb_search_foot = 0.0
	if _nb_search_feet > 0:
		_nb_search_foot -= delta
		if _nb_search_foot <= 0.0:
			_nb_search_foot = randf_range(0.06, 0.09)
			_nb_search_feet -= 1
			_shot_at("patter_wall", NEXT_DOOR, randf_range(1.0, 1.4), randf_range(1.1, 1.25))
			if _nb_search_feet == 0:
				_nb_search_tap = 0.7           # both of them listen


func _run_clearing(delta: float) -> void:
	if _clearing.is_empty() or _clearing_total <= 0.0 and not _clearing[0].playing:
		return
	_clearing_time += delta
	var x := _clearing_time / maxf(_clearing_total, 0.01)
	var there := smoothstep(0.0, 0.35, x) * (1.0 - smoothstep(0.7, 1.0, x)) if _clearing_total > 0.0 else 0.0
	if x >= 1.0:
		_clearing_total = 0.0
	_pair(_clearing[0], _clearing[1], _clearing[0].get_meta("gain") * there, NEXT_DOOR)


func _apply_outside() -> void:
	if not _outside.is_empty():
		var there: float = _level["outside"] * _hole_room() * (1.0 - smoothstep(0.6, 1.0, _level["thin"]))
		_pair(_outside[0], _outside[1], _outside[0].get_meta("gain") * there, CORRIDOR)


func _desks_typed() -> float:
	return 1.0 - (_desk_text.length() - 1.0) / DESKS_LINE.length() if _desk_text != "" else 0.0


func _mix_desks() -> void:
	if _desks.size() < 2:
		return
	var crowd := 1.0 - smoothstep(0.08, 0.6, _desks_typed())
	_set_level([_desks[0]], crowd * smoothstep(0.45, 1.0, _desk_back))
	_set_level([_desks[1]], crowd * smoothstep(0.2, 0.8, _desk_back))


## Every one of them, between one key and the next. The hall says it once more, and has nothing to add.
func _stop_desks(heard: bool = true) -> void:
	_desk_text = ""
	if _desks.is_empty() or not _desks[0].playing:
		return
	for p in _desks:
		p.set_meta("from", p.get_playback_position())       # and they will know where they were
	_run_layers(_desks, false)
	if heard:
		for p in _cam_voices:
			p.stop()
		_cam_shot("desk_tail", 1.0, 1.0)


func _run_hall(delta: float) -> void:
	if _hall == "empty":
		_leaving_time += delta
		while not _leaving.is_empty() and _leaving[0][0] <= _leaving_time:
			var it: Array = _leaving.pop_front()
			_cam_shot(it[1], it[2], it[3])
		return
	if _hall != "desks" or _desks.is_empty() or not _desks[0].playing:
		return
	if _desk_back < 1.0:
		_desk_back = minf(_desk_back + delta / _desk_back_time, 1.0)
		_mix_desks()
	if _desk_text == "":
		_desk_key_wait -= delta
		if _desk_key_wait <= 0.0:         # whoever sits nearest
			_desk_key_wait = randf_range(0.09, 0.2) if randf() < 0.9 else randf_range(0.5, 1.1)
			_cam_shot("cam_key%d" % randi_range(0, 2), randf_range(0.5, 0.9), randf_range(0.94, 1.06))
		return
	_desk_wait -= delta
	if _desk_wait > 0.0:
		return
	_desk_wait += _desk_step
	var typed := _desks_typed()
	var last := _desk_text.length() == 1
	var c := _desk_text[0]
	if c != " ":
		_cam_shot("cam_key%d" % randi_range(0, 2), 0.9, randf_range(0.97, 1.03))
	if typed > 0.15 and (c != " " or typed > 0.4):
		_cam_shot("desk_all", lerpf(0.15, 1.0, pow(typed, 1.3)), 0.82 if last else (0.9 if c == " " else randf_range(0.97, 1.03)))
	if last:
		_stop_desks(false)
		_cam_shot("desk_tail", 1.0, 1.0)
	else:
		_desk_text = _desk_text.substr(1)
		_mix_desks()


## You let go. The picture is gone and everything it was keeping from you is here at once.
func _let_go() -> void:
	if _over_voices.is_empty() or not is_inside_tree():
		return
	_need()
	camera_room(false)
	for p in _cam_voices + _over_voices + _shots_now():
		p.stop()
	_silenced = false
	_ending = 0.0
	_alone_next = ""
	_fade("main", 1.0, 0.0)
	_gaze_room = 0.0
	_gaze_rest = 0.0
	if _gaze_state == "away":
		_gaze_total = 5.0             # if nothing comes after it, the room does, slowly
	_apply_gaze(_gaze.pitch_scale)
	_play(_over_voices[0], "let_go", 1.0, 1.0)
	_next_over = 1


## Someone next door says something while you are looking at a picture: it does not come from in there.
func _from_outside() -> void:
	if _over_voices.is_empty() or not is_inside_tree():
		return
	_need()
	var i := 1 if _last_say != 1 else 3
	_last_say = i
	_next_over = _free_voice(_over_voices, _next_over)
	var p := _over_voices[_next_over]
	p.stream = _dull("its_say%d" % i)
	p.volume_linear = gains["its_say%d" % i] * 0.9
	p.pitch_scale = 0.99
	p.play()
	_next_over = (_next_over + 1) % OVER_VOICES


func _run_retraining(delta: float) -> void:
	if _stutter_left > 0:
		_stutter_wait -= delta
		if _stutter_wait <= 0.0:
			_stutter_wait = maxf(_stutter_wait + 0.058, 0.0)
			_stutter_left -= 1
			# under a press it all but disappears
			var under := 0.3 if _retraining and _retrain_beat < 0.2 else 1.0
			_shot("word_cut", randf_range(0.7, 1.0) * under, _stutter_pitch)
			_stutter_pitch *= 0.985
	if not _retraining:
		return
	_retrain_time += delta
	_retrain_hole -= delta
	_retrain_beat += delta
	_retrain_give -= delta
	var built := 1.0 if _retrain_now else clampf(_retrain_time / RETRAIN_SECONDS, 0.0, 1.0)
	var there := _retrain_there()
	if _retrain_fed < RETRAIN_FEED.size() and _retrain_beat >= RETRAIN_FEED[_retrain_fed] * RETRAIN_PRESS:
		_retrain_fed += 1
		if _retrain_hole <= 0.0:
			_shot("retrain_feed", lerpf(0.5, 1.0, built) * there, 1.0 + 0.04 * _retrain_fed)
	if _retrain_beat >= RETRAIN_PRESS:
		_retrain_beat -= RETRAIN_PRESS
		_retrain_fed = 0
		_retrain_done = smoothstep(0.05, 0.86, built)
		if _retrain_now:
			_retrain_done = lerpf(0.1, 1.0, minf(_retrain_time / NOW_SECONDS, 1.0))
		if _retrain_hole > 0.0:
			return                    # it does not wait for you, but this one is not heard
		# the first one of retraining_now is the blow; the rest are the machine
		var first := _retrain_now and _retrain_time < 0.5
		_shot("retrain_press", 1.35 if first else lerpf(0.45, 1.0, built) * there)
		if _last_update:
			pass                      # what is left of your voice is busy counting
		elif _retrain_now:
			_stutter(6 if there >= 1.0 else 0, lerpf(1.0, 0.6, _retrain_done))
		elif built < 0.78:
			# your word, caught and tried again, lower and lower
			_stutter(3 + int(6.0 * sin(PI * built)), lerpf(1.0, 0.55, built / 0.78))
		else:
			_stutter(1, RETRAIN_TO[0] / RETRAIN_FROM[0])      # right first time, every time
	_apply_retraining()


func _stutter(times: int, pitch: float) -> void:
	_stutter_left = times
	_stutter_wait = 0.05
	_stutter_pitch = pitch


## How much of retraining_now there is: it draws back for speech, and a little for next door and
## for you holding on.
func _retrain_there() -> float:
	if not _retrain_now:
		return 1.0
	var there := lerpf(NOW_HUSHED, 1.0, _level["bed"])
	if _retrain_give > 0.0:
		there *= 0.3 if _last_update else 0.45
	return there * (1.0 - 0.2 * _hold_heard)


func _apply_stun() -> void:
	if not _built:
		return
	_apply_gaze(_gaze.pitch_scale)
	_apply_wall()
	var ringing := (1.0 - _stun) * clampf((STUN_WAIT + STUN_SECONDS - _stun_time - 0.3) / 0.8, 0.0, 1.0)
	if _stun_time <= 0.0:
		ringing = 0.0
	_ring.volume_linear = _ring.get_meta("gain") * ringing
	_run_layers([_ring], ringing > 0.0)


func _run_stun(delta: float) -> void:
	if _retrain_now or _stun_time <= 0.0:
		return
	_stun_time = maxf(_stun_time - delta, 0.0)
	_stun = pow(1.0 - minf(_stun_time / STUN_SECONDS, 1.0), 1.5)
	_apply_stun()


func _end_sweep() -> void:
	_sweeping = false
	_sweep_held = false
	if _sweep:
		_run_layers([_sweep, _sweep_wall], false)
		if _sweep_right:
			_sweep_right.stop()


func _sweep_lead() -> float:
	return maxf(_sweep_total - SWEEP_PASS, _sweep_total * 0.45)


## How far through the pass it is.
func _sweep_over() -> float:
	var lead := _sweep_lead()
	return (_sweep_time - lead) / maxf(_sweep_total - lead, 0.01)


func _run_label(delta: float) -> void:
	if _label == "":
		return
	_label_wait -= delta
	while _label_wait <= 0.0 and _label != "":
		var c := _label[0]
		_label = _label.substr(1)
		_label_wait += _label_step * (2.0 if c == "/" else 1.0)
		if c == " ":
			continue
		var heavy := c in ["/", "."]
		if _faced:
			_shot_at("label_key", CORRIDOR, randf_range(0.75, 1.0) * (1.3 if heavy else 1.0), randf_range(0.93, 1.07) * (0.8 if heavy else 1.0))
		else:
			_shot("key", 0.7, randf_range(0.9, 1.1))


func _run_sweep(delta: float) -> void:
	if not _sweeping or _sweep == null:
		return
	if _sweep_held:
		_sweep_count -= delta
		if _sweep_count <= 0.0:       # it counts. It would count anything
			_sweep_count += 0.5
			if _sweep_there:
				_shot_at("trace_wall", NEXT_DOOR)
			else:
				_shot("trace", 1.0, 0.6)
	else:
		_sweep_time += delta
	if _sweep_time >= _sweep_total:
		_end_sweep()
		return
	var lead := _sweep_lead()
	var here := 0.0
	var there := 0.0
	if _sweep_time < lead:
		here = minf(_sweep_time / 0.8, 1.0) * lerpf(0.3, 0.7, pow(_sweep_time / lead, 1.5))
	else:
		var over := (_sweep_time - lead) / (_sweep_total - lead)
		here = lerpf(0.7, 1.0, smoothstep(0.0, 0.25, over)) * (1.0 - smoothstep(0.4, 0.72, over))
		there = smoothstep(0.4, 0.7, over) * (1.0 - smoothstep(0.8, 1.0, over))
	if _sweep_held:
		here = 0.0 if _sweep_there else 1.0
		there = 1.0 - here
	_sweep_near = there
	_sweep_bearing = NEXT_DOOR
	if _faced and there <= 0.0 and not _sweep_held:
		# it comes in from the right-hand end of the hall
		var far := 1.0 - smoothstep(0.0, 0.3, (_sweep_time - lead) / (_sweep_total - lead))
		_sweep_near = here * far
		_sweep_bearing = SWEEP_SIDE
		here *= 1.0 - 0.65 * far
	_sweep.volume_linear = move_toward(_sweep.volume_linear, _sweep.get_meta("gain") * here, _sweep.get_meta("gain") * delta * 4.0)
	_run_layers([_sweep], true)
	_apply_sweep_side()


func _apply_hold() -> void:
	if not _built:
		return
	# the shaking gets faster and deeper the harder it is held
	var shake := 0.5 + 0.5 * sin(_hold_age * TAU * lerpf(6.0, 10.0, _hold_heard) + 1.7 * sin(_hold_age * 5.3))
	var drag := exp(-_retrain_beat * 5.0) if _retraining else 0.0
	var there := 1.0
	if _retrain_now:
		there = lerpf(0.4, 1.0, _level["bed"]) if _retrain_hole < 0.55 else 0.0      # you stop for it too
	_hold_voice.volume_linear = _hold_voice.get_meta("gain") * there * sqrt(_hold_heard) * (1.0 - lerpf(0.15, 0.55, _hold_heard) * shake)
	_hold_voice.pitch_scale = HOLD_NOTE / VOICE_NOTE * (1.0 + 0.012 * shake * _hold_heard - 0.09 * drag)
	_run_layers([_hold_voice], _hold_heard > 0.0)


func _run_hold(delta: float) -> void:
	if _hold == 0.0 and _hold_heard == 0.0:
		return
	_hold_heard = move_toward(_hold_heard, _hold, delta / 0.12)
	_hold_age += delta
	_apply_hold()
	if _hold <= 0.0:
		_hold_wait = 0.1
		return
	_hold_wait -= delta
	if _hold_wait <= 0.0 and not (_retrain_now and _retrain_hole >= 0.55):
		_hold_wait = lerpf(0.42, 0.13, _hold) * randf_range(0.6, 1.4)
		_shot("creak", lerpf(0.45, 1.0, _hold) * randf_range(0.7, 1.0), randf_range(0.85, 1.12) * lerpf(1.0, 1.12, _hold))


func _apply_retraining() -> void:
	if not _built:
		return
	var built := 1.0 if _retrain_now else clampf(_retrain_time / RETRAIN_SECONDS, 0.0, 1.0)
	var loud := 0.0
	if _retraining and _retrain_hole <= 0.0:
		loud = lerpf(0.25, 1.0, sqrt(built))
		if _retrain_now or _retrain_time > RETRAIN_PRESS:
			loud *= lerpf(0.12, 1.0, smoothstep(0.08, 0.4, _retrain_beat))    # flattened by every press
	loud *= _retrain_there()
	var sand := 0.8 if _retrain_now else sin(PI * clampf(built * 1.1, 0.0, 1.0))
	for i in _voice_raw.size():
		var pitch: float = lerpf(RETRAIN_FROM[i], RETRAIN_TO[i], _retrain_done) / VOICE_NOTE
		_voice_raw[i].pitch_scale = pitch
		_voice_clean[i].pitch_scale = pitch
		_voice_raw[i].volume_linear = _voice_raw[i].get_meta("gain") * loud * (1.0 - _retrain_done)
		_voice_clean[i].volume_linear = _voice_clean[i].get_meta("gain") * loud * _retrain_done
	_sand.volume_linear = _sand.get_meta("gain") * loud * sand
	_run_layers(_voice_raw + _voice_clean, _retraining)
	_run_layers([_sand], _retraining)


func _run_dread(delta: float) -> void:
	if _dread_stop > 0.0:
		_dread_stop -= delta
		if _dread_stop <= 0.0:
			_set_bed()
	var level: float = _level["dread"]
	_dread_open -= delta
	var dip := lerpf(0.6, 0.9, level) if _dread_open > 0.0 else 0.0
	if _dread_dip != dip:
		_dread_dip = move_toward(_dread_dip, dip, delta / (0.5 if dip > 0.0 else 2.5))
		_set_bed()
		_set_level([_dread_air], level * (1.0 - _dread_dip))
	if _dread_next != "":
		_dread_lead -= delta
		if _dread_lead <= 0.0:
			if _gaze_state == "away" and not _retraining:
				var loud := lerpf(0.75, 1.5, level) * randf_range(0.75, 1.0) * lerpf(1.0, NIGHT_DREAD, _level["night"])
				if _faced and _dread_next.begins_with("far_"):
					# most of what is out there is down the corridor, which is mostly behind you
					var at := CORRIDOR + randf_range(-0.9, 0.9) if randf() < 0.65 else randf_range(-PI, PI)
					_shot_at(_dread_next.left(-2) + "_l", at, loud, randf_range(0.86, 1.1))
				else:
					_shot(_dread_next, loud, randf_range(0.86, 1.1))
			_dread_next = ""
	var at_night: bool = _level["night"] > 0.5
	if level <= 0.0 or (at_night and (not _night_open or _sweeping)) or _gaze_state != "away" or _retraining or _cam_on or _reach > 0.0:
		return
	_dread_wait -= delta
	if _dread_wait > 0.0:
		return
	# It would rather wait until you stop walking. Then it takes a moment longer to stop too.
	if _motion_now > 0.25 and _dread_held < 6.0:
		_dread_held += delta
		_dread_wait = 0.0 if _dread_held < 5.9 else 0.3
		return
	_dread_held = 0.0
	# squared, so most gaps are near the short end and a few are very long
	_dread_wait = lerpf(11.0, 3.0, level) + lerpf(26.0, 10.0, level) * pow(randf(), 2.0)
	var able := DREAD_EVENTS.keys().filter(func(k: String) -> bool:
		return DREAD_EVENTS[k] <= level and k != _dread_last)
	if at_night:
		_dread_wait = randf_range(NIGHT_GAP[0], NIGHT_GAP[1])
		able = NIGHT_EVENTS.filter(func(k: String) -> bool: return k != _dread_last)
	var what: String = able.pick_random()
	_dread_last = what
	if what == "stop":
		_dread_stop = randf_range(1.1, 2.4)
		_set_bed()
	else:
		# The room draws back first. You listen harder, and then there is something to hear.
		_dread_next = what + ("_l" if randf() < 0.5 else "_r")
		_dread_lead = randf_range(0.6, 1.1)
		_dread_open = _dread_lead + 1.9


func _run_reach(delta: float) -> void:
	if _reach <= 0.0 or _reach_open:
		if _reach_room < 1.0:
			_reach_room = move_toward(_reach_room, 1.0, delta / 4.0)
			_set_bed()
		return
	_reach_room = minf(_reach_room, lerpf(1.0, 0.04, sqrt(_reach)))
	_set_bed()
	_reach_wait -= delta
	if _reach_wait <= 0.0:
		_reach_wait = lerpf(0.34, 0.06, _reach)
		_shot("word_out", lerpf(0.35, 1.0, _reach), lerpf(1.0, 2.1, _reach))


func _apply_reach() -> void:
	if not _built:
		return
	var heard := 0.0 if _reach_open else _reach
	_reach_layers[0].volume_linear = _reach_layers[0].get_meta("gain") * pow(heard, 1.4)
	_reach_layers[0].pitch_scale = lerpf(0.99, 1.75, heard * heard)
	_reach_layers[1].volume_linear = _reach_layers[1].get_meta("gain") * heard
	_reach_layers[1].pitch_scale = lerpf(0.75, 1.3, heard)
	_run_layers(_reach_layers, heard > 0.0)


func _run_gaze(delta: float) -> void:
	match _gaze_state:
		"returning":
			if _gaze_left <= 0.0:
				return                # here, and waiting to be told so
			_gaze_left = maxf(_gaze_left - delta, 0.0)
			var near := 1.0 - _gaze_left / _gaze_total
			var room := lerpf(_gaze_from, minf(GAZE_THIN, _gaze_from), smoothstep(0.0, 1.0, near))
			_gaze_room = move_toward(_gaze_room, room, delta * 6.0) if _gaze_resumed else room
			_gaze_rest = minf(_gaze_rest, 1.0 - 0.7 * near)
			_gaze_tone = lerpf(0.06, 0.75, near * near)
			_apply_gaze(lerpf(0.55, 1.0, near))
			if _gaze_from_wall:
				_gaze_wall = 0.6 * (1.0 - smoothstep(0.0, 0.6, near))
				_apply_wall()
			_gaze_knock -= delta
			if _gaze_knock <= 0.0 and _gaze_left > GAZE_GAP_MIN:
				var far := near < 0.4 and _gaze_from_wall
				if _faced and _gaze_from_wall:
					# it comes from there, wherever that is from here, and closes in from all round
					var close_in := smoothstep(0.4, 1.0, near)
					_shot_at("gaze_knock_wall" if far else "gaze_side", NEXT_DOOR, lerpf(0.4, 1.0, near) * (1.0 - close_in), lerpf(0.88, 1.12, near))
					if close_in > 0.05:
						_shot("gaze_knock", lerpf(0.4, 1.0, near) * close_in, lerpf(0.88, 1.12, near))
				else:
					_shot("gaze_knock" + ("_wall" if far else ""), lerpf(0.4, 1.0, near), lerpf(0.88, 1.12, near))
				_gaze_knock = clampf(_gaze_left * GAZE_GAP, GAZE_GAP_MIN, GAZE_GAP_MAX)
		"waiting":
			_gaze_room = move_toward(_gaze_room, WAIT_ROOM, delta / 1.1)
			_gaze_tone = move_toward(_gaze_tone, WAIT_THREAD, delta / 0.25)
			_apply_gaze(_gaze.pitch_scale)
		"hunting":
			if _gaze_left <= 0.0:
				return                # on you, at full height, until told what happens
			_gaze_left = maxf(_gaze_left - delta, 0.0)
			var close := 1.0 - _gaze_left / _gaze_total
			_gaze_room = _gaze_from * (1.0 - smoothstep(0.0, 0.3, close))
			_gaze_rest = minf(_gaze_rest, 1.0 - smoothstep(0.0, 0.3, close))
			_gaze_tone = lerpf(0.12, 1.0, pow(close, 1.5))
			_gaze_rush = lerpf(0.1, 1.0, close * close)
			_rush.pitch_scale = lerpf(0.6, 1.5, close)
			_apply_gaze(lerpf(0.6, 1.26, close * close))
			_gaze_knock -= delta
			if _gaze_knock <= 0.0:
				_shot("gaze_knock", lerpf(0.55, 1.0, close), lerpf(0.8, 1.15, close))
				_gaze_knock += lerpf(0.4, 0.1, sqrt(close))
		"turned" when _gaze_beat > 0.0:
			_gaze_beat -= delta
		"leaving", "turned":
			if _gaze_left <= 0.0:
				return
			_gaze_left = maxf(_gaze_left - delta, 0.0)
			var gone := 1.0 - _gaze_left / _gaze_total
			var hunted := _gaze_state == "turned"
			# after a hunt you are let breathe only once it is nearly there
			var back := smoothstep(0.35, 1.0, gone) if hunted else smoothstep(0.0, 0.5, gone)
			_gaze_room = lerpf(_gaze_from, 1.0, back)
			_gaze_rest = maxf(_gaze_rest, back)
			_gaze_tone = (0.4 if hunted else 0.7) * pow(1.0 - smoothstep(0.0, 0.55, gone), 2.0)
			_gaze_wall = maxf(_gaze_wall_from, 0.6 * smoothstep(0.15, 1.0, gone))
			_apply_gaze(lerpf(1.0, 0.7, gone))
			_apply_wall()
			_gaze_knock -= delta
			if _gaze_knock <= 0.0:
				# the returning knocks, played the other way round
				if gone > 0.25:
					_shot_at("gaze_knock_wall", NEXT_DOOR, lerpf(0.7, 0.4, gone), lerpf(1.05, 0.88, gone))
				else:
					_shot("gaze_knock", lerpf(0.7, 0.4, gone), lerpf(1.05, 0.88, gone))
				_gaze_knock = clampf((_gaze_total - _gaze_left) * GAZE_GAP / (1.0 - GAZE_GAP), GAZE_GAP_MIN, GAZE_GAP_MAX)
		"on", "both":
			if _gaze_tone >= 1.0:
				return
			_gaze_left -= delta
			if _gaze_left <= 0.0:
				if _gaze_state == "both":     # it comes up from under the blow, and stays
					_gaze_tone = move_toward(_gaze_tone, 1.0, delta / 1.4)
					_gaze_wall = _gaze_tone
					_apply_wall()
				else:
					_gaze_tone = 1.0
				_apply_gaze(1.0)
		"away":
			if _gaze_tone <= 0.0 and _gaze_room >= 1.0 and _gaze_rest >= 1.0:
				return
			_gaze_tone = move_toward(_gaze_tone, 0.0, delta / 0.12)
			_gaze_room = move_toward(_gaze_room, 1.0, delta / _gaze_total)
			_gaze_rest = move_toward(_gaze_rest, 1.0, delta / _gaze_total)
			_apply_gaze(_gaze.pitch_scale if _gaze else 1.0)


func _apply_gaze(pitch: float) -> void:
	if not _built:
		return
	_gaze.volume_linear = _gaze.get_meta("gain") * _gaze_tone * (_stun if _gaze_state in ["on", "both"] else 1.0)
	if not _gaze_state in ["both", "hunting", "turned", "waiting"]:
		_gaze.volume_linear *= pow(maxf(_level["weight"], 0.1), 1.3)
	_gaze.volume_linear *= 1.0 - SEARCH_LIGHT * _search_there
	_gaze.pitch_scale = pitch
	_run_layers([_gaze], _gaze_tone > 0.0)
	_rush.volume_linear = _rush.get_meta("gain") * _gaze_rush
	_run_layers([_rush], _gaze_rush > 0.0)
	_apply(_level["dread"], "dread")
	_set_bed()
	_apply(_level["watch"], "watch")
	_apply(_level["door"], "door")


func _apply_wall() -> void:
	if not _built:
		return
	var level := maxf(_gaze_wall * (_stun if _gaze_state == "both" else 1.0), _level["wall"])
	var loud: float = _wall.get_meta("gain") * level
	if _gaze_state != "both":
		loud *= lerpf(0.5, 1.0, _level["weight"])
	if _nb_search_total > 0.0:
		loud *= 1.0 - 0.6 * smoothstep(0.0, 0.18, _nb_search_time / _nb_search_total)
	_pair(_wall, _wall_right, loud, NEXT_DOOR)
	_set_bed()


## Small quick feet under the floor, from the left wall to you; then, once it has gone too far,
## quicker, coming back.
func _run_help(delta: float) -> void:
	if not _helping:
		return
	_help_time += delta
	if _help_time > HELP_LONGEST:
		_helping = false
		return
	_help_wait -= delta
	if _help_wait > 0.0:
		return
	var near := clampf(_help_time / 1.6, 0.0, 1.0)
	if _help_back:
		_shot("patter", randf_range(0.8, 1.0), randf_range(1.16, 1.24))
		_help_wait = randf_range(0.055, 0.07)
		return
	var pitch := lerpf(0.9, 1.1, near) * randf_range(0.97, 1.03)
	_shot_at("patter_wall", NEXT_DOOR, (1.0 - near) * randf_range(0.7, 1.0) + 0.05, pitch)
	_shot("patter", near * randf_range(0.7, 1.0) + 0.05, pitch)
	_help_wait = lerpf(0.13, 0.085, near) * randf_range(0.75, 1.2)      # never quite in step


func _run_send(delta: float) -> void:
	var to := 0.0 if _send_gone else _send
	if to == 0.0 and _send_heard == 0.0:
		return
	_send_heard = move_toward(_send_heard, to, delta / 0.15)
	# your own voice, whole this time, rising until it is in tune with the one next door
	_send_voice.volume_linear = _send_voice.get_meta("gain") * _send_heard
	_send_voice.pitch_scale = lerpf(0.94, 1.0, smoothstep(0.0, 1.0, _send_heard)) * _their_note() / 2.0 / VOICE_NOTE
	_run_layers([_send_voice], _send_heard > 0.0)
	_set_bed()
	if to <= 0.0:
		return
	_send_wait -= delta
	if _send_wait <= 0.0:
		_send_wait = lerpf(0.3, 0.15, _send)
		_shot("word", lerpf(0.25, 0.6, _send), lerpf(0.94, 1.0, _send) * _their_note() / 520.0)


func _glitch_hit() -> void:
	_shot("noise%d" % randi_range(0, 5), randf_range(0.6, 1.0), randf_range(0.8, 1.25))
	if randf() < 0.5:
		_shot("square%d" % randi_range(0, 4), 1.0, randf_range(0.8, 1.25))


## The head starts to move. Deliberately silent: any small sound just ahead of a loud one takes
## the edge off it. This only makes sure nobody in the room makes one.
func _look() -> void:
	for p in _cam_voices:
		p.stop()
	_cam_quiet = SEEN_SECONDS


## It looks at you. The lab is gone and there is only this, from its first sample.
func _seen() -> void:
	if not _cam_on or _over_voices.is_empty() or not is_inside_tree():
		return
	_cam_hit = true
	_cam_build = false
	_fade("seen", 0.0, 0.0)
	for p in _cam_voices + _over_voices:
		p.stop()
	_servo.stop()
	_play(_over_voices[0], "seen_hit", 1.0, 1.0)
	_next_over = 1
	_cam_quiet = SEEN_SECONDS + 1.2
	_cam_keys_left = 0
	_cam_key_wait = 5.0
	# only heard if nobody cuts away: the room comes back by itself
	var tw := create_tween()
	tw.tween_interval(SEEN_SECONDS)
	tw.tween_callback(func() -> void:
		_cam_hit = false
		_cam_build_time = 0.0)
	tw.tween_method(_apply.bind("seen"), 0.0, 1.0, 1.6)
	_tweens["seen"] = tw


## The cut after being seen: whatever is sounding stops where it is, and that is all.
func _drop_camera() -> void:
	_cam_hit = false
	_fade("seen", 0.0, 0.0)
	for p in _cam_voices + _over_voices:
		p.stop()
	_servo.stop()


## How much of each part of the lab there is right now.
func _mix_lab() -> void:
	for i in _cam.size():
		var part: Array = BUILD_PARTS[i]
		var gone := smoothstep(part[0], part[1], _cam_build_time)
		_cam[i].volume_linear = _cam[i].get_meta("gain") * lerpf(1.0, part[2], gone)
		if _hall != "":
			_cam[i].volume_linear *= HALL_PARTS[_hall][i]
	_cam_low.volume_linear = _cam_low.get_meta("gain") * (SELF_LOW if _hall == "self" else smoothstep(1.5, BUILD_SECONDS, _cam_build_time))


## Two people at work: long even runs of typing, and now and then a pen, a step, a machine.
func _run_camera_room(delta: float) -> void:
	if _hall != "":
		_run_hall(delta)
		return
	if _cam_build or _cam_build_time > 0.0:
		var to := BUILD_SECONDS if _cam_build else 0.0
		_cam_build_time = move_toward(_cam_build_time, to, delta * (1.0 if _cam_build else 3.0))
		_mix_lab()
	if _cam_quiet > 0.0:
		_cam_quiet -= delta
		return
	_cam_key_wait -= delta
	if _cam_key_wait <= 0.0:
		_cam_shot("cam_key%d" % randi_range(0, 2), randf_range(0.6, 1.0), randf_range(0.94, 1.06))
		_cam_keys_left -= 1
		_cam_key_wait = randf_range(0.11, 0.2)
		if _cam_keys_left <= 0 and _cam_build:
			_cam_key_wait = 1000.0    # that was the last of it
		elif _cam_keys_left <= 0:
			_cam_keys_left = randi_range(7, 20)
			_cam_key_wait = randf_range(1.2, 3.2)
	if _cam_build:
		_cam_move_wait = maxf(_cam_move_wait, 2.0)
		return
	_cam_key_wait = minf(_cam_key_wait, 5.0)
	_cam_move_wait -= delta
	if _cam_move_wait <= 0.0:
		_cam_move_wait = randf_range(3.0, 7.0)
		var move: String = CAM_MOVES.pick_random()
		while move == _cam_last_move:
			move = CAM_MOVES.pick_random()
		_cam_last_move = move
		# a machine always beeps the same; people never move quite the same way twice
		var pitch := 1.0 if move == "cam_beep" else randf_range(0.94, 1.06)
		_cam_shot(move, randf_range(0.75, 1.0), pitch)


func _cam_shot(key: String, volume: float, pitch: float) -> void:
	_next_cam = _free_voice(_cam_voices, _next_cam)
	_play(_cam_voices[_next_cam], key, volume, pitch)
	_next_cam = (_next_cam + 1) % CAM_VOICES


func _run_motion(delta: float) -> void:
	_motion_age += delta
	var target := _motion_target if _motion_age < 0.25 and (not _hushed or _level["wide"] > 0.0) else 0.0
	_motion_now = lerpf(_motion_now, target, 1.0 - exp(-delta * 5.0))
	if _motion_now > 0.002:
		_motion.volume_linear = _motion_now * _motion.get_meta("gain")
		if not _motion.playing:
			_motion.play()
	elif _motion.playing:
		_motion.stop()


# ---------------------------------------------------------------- fades

func _fade(key: String, to: float, seconds: float) -> void:
	if _tweens.has(key):
		_tweens[key].kill()
		_tweens.erase(key)
	if seconds <= 0.0 or not is_inside_tree():
		_apply(to, key)
		return
	var tw := create_tween()
	tw.tween_method(_apply.bind(key), float(_level[key]), to, seconds)
	_tweens[key] = tw


func _apply(value: float, key: String) -> void:
	_level[key] = value
	if not _built:
		return   # not built yet; _ready() applies whatever was asked for
	match key:
		"night":
			_apply(_level["room"], "room")
			_apply(_level["dread"], "dread")
		"room":
			for i in _room.size():
				_set_level([_room[i]], value * lerpf(1.0, NIGHT_PARTS[i], _level["night"]) * (1.0 - smoothstep(THIN_PARTS[i][0], THIN_PARTS[i][1], _level["thin"])))
			if _night_warm:
				_set_level([_night_warm], value * _level["night"] * (1.0 - _level["thin"]))
				_run_layers([_night_warm], _started and _level["night"] > 0.0)
			_set_level(_open, value * _level["tension"] * (1.0 - _level["thin"]))
		"tension":
			_set_level(_open, value * _level["room"] * (1.0 - _level["thin"]))
			_set_level(_tense, value)
		"door":
			_set_level(_door, value * _gaze_rest * _stun)
			_run_layers(_door, value > 0.0)
		"watch":
			# each part has its own curve: the first two are there early, the last comes late
			var heard := value * _gaze_rest * _stun
			_set_level([_watch[0]], pow(heard, 0.45))
			_set_level([_watch[1]], pow(heard, 0.5))
			_set_level([_watch[2]], smoothstep(0.25, 1.0, heard))
			_watch[0].pitch_scale = lerpf(0.94, 1.0, value)      # it leans in
			_run_layers(_watch, value > 0.0)
			_set_bed()
		"dread":
			var held := _gaze_rest if _gaze_state in ["hunting", "turned"] else 1.0
			_set_level([_dread_air], value * (1.0 - _dread_dip) * held * _stun * (1.0 - _level["night"]))
			_run_layers([_dread_air], value > 0.0)
			_set_bed()
		"wall":
			_apply_wall()
		"weight":
			_apply_gaze(_gaze.pitch_scale)
			_apply_wall()
		"bed":
			_set_bed()
		"main":
			_set_bus_level(BUS_MAIN, value)
		"game":
			_set_bus_level(BUS_GAME, value)
		"outside":
			_apply_outside()
		"thin":
			_apply(_level["room"], "room")
			_apply(_level["review"], "review")
			_apply_outside()
		"review":
			if _review:
				_set_level([_review], value * _hole_room() * (1.0 - smoothstep(0.6, 1.0, _level["thin"])))
				_review.pitch_scale = lerpf(0.93, 1.0, value)
				_run_layers([_review], value > 0.0)
		"drop":
			for i in _room.size():
				if not _room[i].has_meta("pitch"):
					_room[i].set_meta("pitch", _room[i].pitch_scale)
				# it sinks on the way out; on the way back it is simply right again
				_room[i].pitch_scale = _room[i].get_meta("pitch") * (lerpf(0.72, 1.0, value) if _dropped else 1.0)
			_set_bed()
		"press":
			if not _press.is_empty():
				# what it always is, only more of it; and past half way it stops being kind
				_set_level([_press[0]], pow(value, 0.7) * _press_there)
				_set_level([_press[1]], smoothstep(0.35, 1.0, value) * _press_there)
				_press[0].pitch_scale = lerpf(0.94, 1.0, value)
				_press[1].pitch_scale = lerpf(0.94, 1.0, value)
				_run_layers(_press, value > 0.0)
			_set_bed()
		"wide":
			if not _wide.is_empty():
				_set_level(_wide, value * _wide_room)
				_run_layers(_wide, value > 0.0)
		"cam":
			_mix_lab()
			_run_layers(_cam, value > 0.0)
			_run_layers([_cam_low], value > 0.0)
			_set_bus_level(BUS_CAM, value * _level["seen"])
		"seen":
			_set_bus_level(BUS_CAM, value * _level["cam"])


func _set_bed() -> void:
	if _bed_settling:
		return
	if _dread_stop > 0.0:
		_set_bus_level(BUS_BED, 0.0)
		return
	var over_there := maxf(_gaze_wall, _level["wall"]) * WALL_DUCK + _send_heard * 0.3
	_set_bus_level(BUS_BED, _level["bed"] * _hole_room() * (1.0 - 0.92 * _self_only) * _level["drop"] * _gaze_room * _stun * _reach_room * _air_there * (1.0 - SEARCH_DUCK * _search_there) * (1.0 - PRESS_DUCK * _level["press"]) * (1.0 - SEARCH_DUCK * minf(_creep_heard * 3.0, 1.0)) * (1.0 - over_there) * (1.0 - DREAD_THIN * _level["dread"]) * (1.0 - _dread_dip) * (1.0 - WATCH_DUCK * pow(_level["watch"], 0.6)))


func _run_layers(players: Array[AudioStreamPlayer], on: bool) -> void:
	for p in players:
		if on and not p.playing:
			p.play(p.get_meta("from"))
		elif not on and p.playing:
			p.stop()


func _set_level(players: Array[AudioStreamPlayer], value: float) -> void:
	for p in players:
		p.volume_linear = p.get_meta("gain") * value
		if p.has_meta("tuned"):
			p.set_meta("value", value)
			_tune(p)


func _set_bus_level(bus_name: StringName, value: float) -> void:
	if _settling:
		return               # _open_buses() will do it
	var bus := AudioServer.get_bus_index(bus_name)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value, 0.00001)))


# ---------------------------------------------------------------- building

func _build_buses() -> void:
	var main := _bus(BUS_MAIN, &"Master")
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.5
	AudioServer.add_bus_effect(main, limiter)
	# a bus can only feed one that was made before it
	_bus(BUS_GAME, BUS_MAIN)
	_bus(BUS_BED, BUS_GAME)
	_bus(BUS_CAM, BUS_MAIN)
	_bus(BUS_MUSIC, BUS_MAIN)


func _bus(bus_name: StringName, send: StringName) -> int:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, bus_name)
	while AudioServer.get_bus_effect_count(bus) > 0:
		AudioServer.remove_bus_effect(bus, 0)
	AudioServer.set_bus_send(bus, send)
	AudioServer.set_bus_mute(bus, bus_name == BUS_MAIN and _muted)
	return bus


func _player(bus_name: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p


func _fill(pool: Array[AudioStreamPlayer], count: int, bus_name: StringName) -> void:
	for i in count:
		pool.append(_player(bus_name))


func _layer(bus_name: StringName, key: String, level: float, pitch: float = 1.0,
		from: float = 0.0) -> AudioStreamPlayer:
	var p := _player(bus_name)
	p.stream = streams[key]
	p.pitch_scale = pitch
	p.volume_linear = 0.0
	p.set_meta("gain", gains[key] * level)
	p.set_meta("from", from)
	return p


## Layers that share a loop run at slightly different speeds, so they drift against each
## other: that is the slow breathing in the hum, the shimmer in the door, and the reason
## the room never quite repeats.
func _build_loops() -> void:
	_saw_loop("room_a", 43.65, 1.0)
	_saw_loop("room_b", 43.95, 0.0)
	_loop("hum", 87.3, 40, {2: 1.0, 3: 0.7, 4: 0.45, 6: 0.2}, SLOW_RATE)
	_loop("tense_a", 311.1, 100, {1: 1.0})
	_loop("tense_b", 329.6, 100, {1: 1.0})
	# F major, low and close: F3 A3 C4 F4 A4 C5, a breath of A5; in half-hertz steps so it loops
	_loop("door", 0.5, 1, {349: 0.35, 440: 0.9, 523: 1.0, 698: 0.8, 880: 0.5, 1047: 0.22, 1760: 0.06},
		SLOW_RATE)
	_noise_loop("air", 420.0, 1300.0, 4.0)
	_noise_loop("motion", 900.0, 2600.0, 2.5)

	# E flat and A with nothing between them, swelling and sinking once every four seconds,
	# like something in no hurry
	_loop("watch_low", 0.25, 1, {311: 0.4, 622: 1.0, 881: 0.85, 1865: 0.3}, SLOW_RATE, 0.3)
	# a floodlight: one flat electrical note with every overtone, that never moves.
	# The last four sit 37 Hz either side of two of them: the roughness that makes a scream a scream
	_loop("gaze", 1.0, 1, {155: 0.8, 310: 1.0, 465: 0.75, 620: 0.6, 775: 0.45, 930: 0.4, 1085: 0.3,
		1240: 0.25, 1550: 0.2, 1860: 0.15, 3101: 0.12,
		273: 0.4, 347: 0.4, 583: 0.25, 657: 0.25}, SLOW_RATE)
	# the same light with a wall in the way
	_loop("gaze_wall", 1.0, 1, {155: 1.0, 192: 0.45, 273: 0.35, 310: 0.7, 347: 0.35, 465: 0.2, 620: 0.08}, SLOW_RATE)
	_from_one_side("gaze_wall", true)
	_loop("watch_high", 1.0, 1, {2793: 1.0, 2794: 0.5}, SLOW_RATE)
	# the camera's room: the hiss of the microphone, the racks' hum
	# ("air" and "motion" serve again as the air handling and the racks' fans)
	_noise_loop("cam_hiss", 2300.0, 3400.0, 2.3)
	# (kept below and above where speech lives: people talk in this room)
	_loop("cam_hum", 1.0, 1, {120: 0.8, 187: 0.55, 240: 0.75, 311: 0.3, 414: 0.18, 622: 0.12, 829: 0.08,
		1661: 0.05, 3740: 0.09}, SLOW_RATE)
	# a small geared motor that would rather not
	_loop("servo", 1.0, 1, {163: 0.5, 196: 0.35, 229: 0.6, 262: 0.35, 458: 0.18, 491: 0.12, 3916: 0.2, 3949: 0.3,
		3982: 0.2}, SLOW_RATE)

	_voice_loop("voice_raw", 0.8)
	_voice_loop("voice_clean", 0.0)
	_noise_loop("sand", 1500.0, 3200.0, 1.0, 23)

	for key: String in ["room_a", "room_b"]:
		_room.append(_layer(BUS_BED, key, LOW_LEVEL))
		_open.append(_layer(BUS_BED, key + "_open", LOW_LEVEL))
	_room.append(_layer(BUS_BED, "hum", HUM_LEVEL))
	_room.append(_layer(BUS_BED, "hum", HUM_LEVEL * 0.6, 1.0011, 0.13))
	_room.append(_layer(BUS_BED, "air", AIR_LEVEL))
	_room.append(_layer(BUS_BED, "air", AIR_LEVEL * 0.8, 0.83, 1.7))
	_tense.append(_layer(BUS_BED, "tense_a", TENSION_LEVEL))
	_tense.append(_layer(BUS_BED, "tense_b", TENSION_LEVEL))
	_door.append(_layer(BUS_GAME, "door", DOOR_LEVEL))
	_door.append(_layer(BUS_GAME, "door", DOOR_LEVEL * 0.7, 1.0014, 0.6))
	_motion = _layer(BUS_GAME, "motion", MOTION_LEVEL)
	_watch.append(_layer(BUS_GAME, "watch_low", WATCH_LOW, 1.0, 0.8))
	_watch.append(_layer(BUS_GAME, "watch_high", WATCH_HIGH))
	_watch.append(_layer(BUS_GAME, "air", WATCH_NEAR, 0.62, 0.9))
	_gaze = _layer(BUS_GAME, "gaze", GAZE_LEVEL)
	_rush = _layer(BUS_GAME, "motion", HUNT_RUSH, 1.0, 0.4)
	_wall = _layer(BUS_GAME, "gaze_wall", WALL_LEVEL)
	_send_voice = _layer(BUS_GAME, "voice_clean", SEND_VOICE)
	for i in 3:
		_voice_raw.append(_layer(BUS_GAME, "voice_raw", RETRAIN_VOICE, 1.0, 0.21 * i))
		_voice_clean.append(_layer(BUS_GAME, "voice_clean", RETRAIN_VOICE, 1.0, 0.21 * i))
	_sand = _layer(BUS_GAME, "sand", 0.1)
	_ring = _layer(BUS_GAME, "watch_high", STUN_RING, 0.83)
	_hold_voice = _layer(BUS_GAME, "voice_clean", HOLD_LEVEL, 1.0, 0.4)
	_dread_air = _layer(BUS_GAME, "air", DREAD_AIR, 0.47, 1.1)
	_reach_layers.append(_layer(BUS_GAME, "voice_raw", REACH_VOICE))
	_reach_layers.append(_layer(BUS_GAME, "watch_high", REACH_THREAD, 0.75))
	_cam.append(_layer(BUS_CAM, "air", CAM_AIR, 0.76, 2.3))
	_cam.append(_layer(BUS_CAM, "cam_hiss", CAM_HISS))
	_cam.append(_layer(BUS_CAM, "motion", CAM_RACKS, 1.15, 0.7))
	_cam.append(_layer(BUS_CAM, "cam_hum", CAM_HUM))
	_cam_low = _layer(BUS_CAM, "room_a", BUILD_LOW)
	_servo = _layer(BUS_CAM, "servo", CAM_SERVO)


## A whole number of cycles of freq, so there is no seam. partials: harmonic -> level.
## sway: how far the loudness rises and falls, once per loop, quietest at the start.
func _loop(key: String, freq: float, cycles: int, partials: Dictionary, rate: int = RATE,
		sway: float = 0.0) -> void:
	var length := roundi(cycles * rate / freq)
	var step := float(cycles) / length
	var buf := PackedFloat32Array()
	buf.resize(length + LOOP_PAD * 2)
	var offset := 0.0
	for harmonic: int in partials:
		var level: float = partials[harmonic]
		var turn := TAU * step * harmonic
		var phase := offset - LOOP_PAD * turn
		for i in buf.size():
			buf[i] += level * sin(phase)
			phase += turn
		offset = offset * 1.7 + 1.3      # scattered, so the peaks never line up into a pulse
	if sway > 0.0:
		for i in buf.size():
			buf[i] *= 1.0 - sway * cos((i - LOOP_PAD) * TAU / length)
	_store_loop(key, buf, rate)


## A saw (and a sine an octave up) already low-passed, as two loops: what the calm room lets
## through, and as key + "_open" everything between that and the tense cutoff.
func _saw_loop(key: String, freq: float, sine: float) -> void:
	var length := roundi(40 * SLOW_RATE / freq)
	var step := 40.0 / length
	var raw := PackedFloat32Array()
	raw.resize(length)
	for i in length:
		var phase := i * step
		raw[i] = 2.0 * fposmod(phase + 0.5, 1.0) - 1.0 + sine * sin(phase * TAU * 2.0)
	var calm := _low_passed(raw, CUTOFF_CALM)
	var tense := _low_passed(raw, CUTOFF_TENSE)
	for i in tense.size():
		tense[i] -= calm[i]
	_store_loop(key, calm, SLOW_RATE, true)
	_store_loop(key + "_open", tense, SLOW_RATE, true)


## One loop through a low-pass biquad, run in over its own end so it still has no seam.
func _low_passed(raw: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var length := raw.size()
	var buf := PackedFloat32Array()
	buf.resize(length + LOOP_PAD * 2)
	var w := TAU * cutoff / SLOW_RATE
	var alpha := sin(w) / 1.8                             # Q = 0.9
	var b0 := (1.0 - cos(w)) * 0.5 / (1.0 + alpha)
	var a1 := -2.0 * cos(w) / (1.0 + alpha)
	var a2 := (1.0 - alpha) / (1.0 + alpha)
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in range(-2000, buf.size()):
		var x := raw[posmod(i - LOOP_PAD, length)]
		var y := b0 * (x + 2.0 * x1 + x2) - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		if i >= 0:
			buf[i] = y
	return buf


## Band-passed noise that loops: the filter is run in over the end of the same noise, so
## it reaches the start already in the state it will be in when it comes round again.
## strokes: cuts it into that many rising strokes, like sanding.
func _noise_loop(key: String, centre: float, top: float, seconds: float, strokes: int = 0) -> void:
	var length := int(seconds * SLOW_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 414
	var white := PackedFloat32Array()
	white.resize(length)
	for i in length:
		white[i] = rng.randf() * 2.0 - 1.0
	var buf := PackedFloat32Array()
	buf.resize(length + LOOP_PAD * 2)
	var alpha := sin(TAU * centre / SLOW_RATE)            # Q = 0.5
	var b0 := alpha / (1.0 + alpha)
	var a1 := -2.0 * cos(TAU * centre / SLOW_RATE) / (1.0 + alpha)
	var a2 := (1.0 - alpha) / (1.0 + alpha)
	var soft := 1.0 - exp(-TAU * top / SLOW_RATE)
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var out := 0.0
	for i in range(-1000, length + LOOP_PAD * 2):
		var x := white[posmod(i - LOOP_PAD, length)]
		var y := b0 * (x - x2) - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		out += (y - out) * soft
		if i >= 0:
			buf[i] = out
	if strokes > 0:
		for i in buf.size():
			buf[i] *= pow(fposmod(float(i - LOOP_PAD) * strokes / length, 1.0), 2.0)
	_store_loop(key, buf, SLOW_RATE)


## One cycle of an open, wordless "ah": harmonics weighted by where a throat would ring.
func _throat() -> PackedFloat32Array:
	var one := PackedFloat32Array()
	one.resize(256)
	for h in range(1, 13):
		var f := h * VOICE_NOTE
		var ring := 0.12 + exp(-pow((f - 640.0) / 240.0, 2.0)) + 0.6 * exp(-pow((f - 1120.0) / 260.0, 2.0)) \
			+ 0.25 * exp(-pow((f - 2650.0) / 400.0, 2.0))
		for i in 256:
			one[i] += sin(TAU * h * i / 256.0 + h * h * 0.9) * ring / sqrt(h)
	return one


## A held voice, one second, with a slow waver. rough: how deeply it is torn, 37 times a second.
func _voice_loop(key: String, rough: float) -> void:
	var one := _throat()
	var buf := PackedFloat32Array()
	buf.resize(SLOW_RATE + LOOP_PAD * 2)
	for i in buf.size():
		var t := float(i - LOOP_PAD) / SLOW_RATE
		var phase := VOICE_NOTE * t + 0.35 * sin(TAU * 5.0 * t) + rough * 0.5 * sin(TAU * 11.0 * t)
		buf[i] = one[int(phase * 256.0) & 255] * (1.0 - rough * (0.5 + 0.5 * cos(TAU * 37.0 * t)))
	_store_loop(key, buf, SLOW_RATE)


## A loop's gain plays it at a peak of 1, or as it was made if `as_is`; its layer sets the level.
func _store_loop(key: String, buf: PackedFloat32Array, rate: int, as_is: bool = false) -> void:
	_store(key, 0.0 if as_is else 1.0, buf, rate)
	var wav: AudioStreamWAV = streams[key]
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = LOOP_PAD
	wav.loop_end = buf.size() - LOOP_PAD


func _build_shots() -> void:
	_rate = RATE
	var b := _tone(_blank(0.17), 520.0, 0.16, 1.0)
	_store("word", 0.14, b)

	_rate = HALF_RATE
	# the low ones carry overtones, because small speakers cannot play 196 Hz or 140 Hz
	b = _tone(_blank(0.51), 196.0, 0.5, 1.0, 0.0, 0.12)
	b = _tone(b, 392.0, 0.45, 0.7, 0.0, 0.12)
	b = _tone(b, 588.0, 0.4, 0.15, 0.0, 0.12)
	_store("under", 0.15, b)

	b = _tone(_blank(1.4), 138.6, 1.35, 1.0, 0.0, 0.2)
	b = _tone(b, 141.3, 1.3, 0.85, 0.05, 0.25)
	b = _tone(b, 277.2, 1.3, 0.7, 0.0, 0.2)
	b = _tone(b, 282.6, 1.25, 0.6, 0.05, 0.25)
	b = _tone(b, 419.0, 1.0, 0.3, 0.05, 0.3)
	_store("echo", 0.17, b)

	_rate = RATE
	b = _square(_blank(0.16), 990.0, 0.06, 1.0, 0.0, 0.004)
	b = _square(b, 990.0, 0.06, 1.0, 0.09, 0.004)
	_store("op", 0.12, b)

	_rate = HALF_RATE
	b = _tone(_blank(0.56), 330.0, 0.5, 0.6, 0.0, 0.01, 300.0)
	b = _tone(b, 415.0, 0.5, 0.4, 0.05)
	_store("choice", 0.17, b)

	_rate = RATE
	b = _tone(_blank(0.11), 660.0, 0.1, 1.0, 0.0, 0.005)
	_store("pick", 0.16, b)

	b = _square(_blank(0.032), 1480.0, 0.03, 1.0, 0.0, 0.002)
	_store("trace", 0.07, b)

	b = _tone(_blank(0.016), 1900.0, 0.014, 1.0, 0.0, 0.001)
	_store("type", 0.075, b)

	_rate = HALF_RATE
	b = _tone(_blank(1.8), 1320.0, 1.4, 1.0)
	b = _tone(b, 1980.0, 1.75, 0.36, 0.02)
	_store("ping", 0.3, b)

	b = _tone(_blank(1.5), 523.2, 1.2, 1.0)
	b = _tone(b, 659.3, 1.2, 1.0, 0.14)
	b = _tone(b, 784.0, 1.2, 1.0, 0.28)
	_store("chime", 0.3, b)

	_rate = SLOW_RATE
	b = _tone(_blank(4.75), 110.0, 4.5, 0.8, 0.0, 1.6)
	b = _tone(b, 164.8, 4.3, 1.0, 0.3, 1.6)
	b = _tone(b, 220.0, 4.0, 1.0, 0.6, 1.6)
	b = _tone(b, 329.6, 3.7, 1.0, 1.0, 1.6)
	_store("swell", 0.32, b, _rate)
	_rate = RATE
	# a struck glass bead: the note, a hair-off twin that makes it waver, and the strike
	b = _tone(_blank(1.0), LIGHT_BASE, 0.98, 1.0, 0.0, 0.003)
	b = _tone(b, LIGHT_BASE * 1.0025, 0.8, 0.35, 0.0, 0.003)
	b = _tone(b, LIGHT_BASE * 2.76, 0.12, 0.3, 0.0, 0.001)
	_store("light", 0.09, b)

	var rng := RandomNumberGenerator.new()
	rng.seed = 413

	_rate = HALF_RATE
	# a dry knock that drops, and in the short dark tail, somebody running down
	b = _tone(_blank(1.1), 420.0, 0.34, 1.0, 0.0, 0.002, 150.0, 0.2)
	b = _tone(b, 640.0, 0.15, 0.5, 0.0, 0.002, 260.0)
	b = _noise(b, rng, 750.0, 0.06, 1.0)
	b = _noise(b, rng, 300.0, 1.05, 0.4, 0.02, 0.03)
	b = _voice(b, _throat(), 196.0, 1.05, 0.3, 0.03, 0.06, 139.0, 0.7)
	_store("arrive", 0.36, b)

	_rate = RATE
	b = _blank(0.95)
	var at := 0.0
	for f: float in [784.0, 987.8, 1174.7, 1568.0, 1760.0, 1975.5]:
		b = _tone(b, f, 0.035, 0.6, at, 0.001)
		at += 0.042
	b = _tone(b, 1318.5, 0.65, 1.0, at + 0.02, 0.003)
	b = _tone(b, 2637.0, 0.3, 0.15, at + 0.02, 0.003)
	_store("settle", 0.16, b)

	_rate = HALF_RATE
	b = _tone(_blank(1.5), 680.0, 1.0, 0.8, 0.0, 0.05, 215.0, 0.6)
	b = _tone(b, 680.0, 1.45, 1.0, 0.0, 0.55, 215.0, 0.6)
	b = _noise(b, rng, 300.0, 0.95, 0.6, 0.5, 0.15)
	_store("sink", 0.22, b)

	b = _tone(_blank(1.5), 215.0, 0.8, 0.9, 0.0, 0.15)
	b = _noise(b, rng, 300.0, 1.2, 0.5, 0.0, 0.2, 2200.0)
	b = _tone(b, 215.0, 1.35, 1.0, 0.12, 0.55, 784.0, 0.6)
	b = _tone(b, 430.0, 1.3, 0.35, 0.12, 0.6, 1568.0, 0.6)
	_store("rise", 0.22, b)

	_rate = RATE
	b = _noise(_blank(0.3), rng, 3400.0, 0.25, 0.7, 0.0, 0.16, 700.0, 95.0)
	b = _noise(b, rng, 2400.0, 0.014, 2.2, 0.25)
	b = _tone(b, 1250.0, 0.012, 0.6, 0.25, 0.001)
	_store("erase", 0.24, b)

	b = _noise(_blank(1.05), rng, 2800.0, 1.0, 1.0, 0.0, 0.008, 300.0)
	_store("white", 0.42, b)

	b = _noise(_blank(0.014), rng, 2600.0, 0.012, 1.0)
	b = _tone(b, 1150.0, 0.01, 0.35, 0.0, 0.001)
	_store("key", 0.07, b)

	_rate = HALF_RATE
	# a hidden thought comes up and is read: it rises and opens; then, 1.1 s in, two flat notes
	# going down, the second cut short by a click. Read, filed.
	b = _tone(_blank(2.1), 215.0, 1.5, 0.8, 0.0, 0.75, 784.0, 0.95)
	b = _tone(b, 430.0, 1.3, 0.3, 0.0, 0.8, 1568.0, 0.95)
	b = _noise(b, rng, 350.0, 1.3, 0.35, 0.0, 0.7, 2000.0)
	b = _tone(b, 659.3, 0.2, 1.0, 1.1, 0.004, 0.0, 0.0, 0.4)
	b = _tone(b, 493.9, 0.62, 1.1, 1.32, 0.004, 0.0, 0.0, 0.12)
	b = _noise(b, rng, 1900.0, 0.02, 1.4, 1.94)
	_store("surface", 0.28, b)

	# 12 thinks a word: your word tick, a little flat and not quite steady, and under it the sound
	# of someone still running. It hangs on after the word, so there is something to cut off.
	_rate = SLOW_RATE
	b = _tone(_blank(3.2), 494.0, 0.2, 1.0, 0.0, 0.016)
	b = _tone(b, 503.0, 0.18, 0.45, 0.0, 0.016)
	b = _tone(b, 247.0, 3.15, 0.3, 0.02, 0.3, 0.0, 0.0, 0.05)
	b = _tone(b, 494.0, 3.1, 0.2, 0.02, 0.35, 0.0, 0.0, 0.05)
	b = _tone(b, 496.7, 3.1, 0.14, 0.02, 0.35, 0.0, 0.0, 0.05)
	_store("living", 0.15, b)
	_rate = HALF_RATE

	# something heavy set down, closer each time
	b = _tone(_blank(0.3), 330.0, 0.24, 1.0, 0.0, 0.002, 205.0, 0.05)
	b = _tone(b, 517.0, 0.09, 0.4, 0.0, 0.002)
	b = _noise(b, rng, 900.0, 0.025, 0.7)
	_store("gaze_knock", 0.24, b)
	_store("gaze_knock_wall", 0.17, _muffled(b, 420.0))
	_from_one_side("gaze_knock_wall", true)

	# the light striking: a contactor, one gulp of the tone, gone
	b = _noise(_blank(0.55), rng, 1600.0, 0.016, 1.6)
	b = _tone(b, 300.0, 0.5, 1.3, 0.0, 0.002, 62.0, 0.07)
	b = _tone(b, 610.0, 0.16, 0.8, 0.0, 0.002, 190.0, 0.06)
	b = _noise(b, rng, 420.0, 0.2, 0.9)
	for h in range(2, 9):
		b = _tone(b, 155.0 * h, 0.3, 0.7 / h, 0.004, 0.002, 0.0, 0.0, 0.2)
	_store("gaze_land", 0.58, _driven(b, 1.6))

	# it lets go: a breath out
	b = _noise(_blank(1.3), rng, 1000.0, 1.25, 1.0, 0.0, 0.12, 280.0)
	b = _tone(b, 261.6, 1.2, 0.35, 0.0, 0.18)
	b = _tone(b, 392.0, 1.0, 0.2, 0.0, 0.2)
	_store("gaze_off", 0.2, b)

	# a flag: a stamp, and one flat low note that is simply switched off
	b = _noise(_blank(0.34), rng, 1500.0, 0.012, 1.2)
	b = _tone(b, 311.1, 0.26, 1.0, 0.02, 0.003, 0.0, 0.0, 0.5)
	b = _tone(b, 933.3, 0.26, 0.3, 0.02, 0.003, 0.0, 0.0, 0.5)
	b = _noise(b, rng, 1500.0, 0.012, 0.8, 0.28)
	_store("caught", 0.24, b)

	# a channel left open: a tick, and the breath of static behind it
	b = _noise(_blank(0.09), rng, 2400.0, 0.008, 1.0)
	b = _noise(b, rng, 1700.0, 0.08, 0.35, 0.004, 0.01)
	_store("overheard", 0.09, b)

	# the picture cutting over: contact, a gulp of mains, contact
	b = _noise(_blank(0.16), rng, 1500.0, 0.01, 1.6)
	b = _square(b, 240.0, 0.11, 0.35, 0.008, 0.002)
	b = _square(b, 1010.0, 0.05, 0.25, 0.008, 0.002)
	b = _noise(b, rng, 2600.0, 0.012, 1.3, 0.1)
	_store("cam_on", 0.3, b)
	b = _noise(_blank(0.26), rng, 2200.0, 0.01, 1.5)
	b = _square(b, 120.0, 0.05, 0.35, 0.004, 0.002)
	b = _tone(b, 360.0, 0.12, 0.8, 0.045, 0.002, 170.0)
	b = _tone(b, 3400.0, 0.2, 0.14, 0.045, 0.002, 1500.0)
	_store("cam_off", 0.28, b)

	_rate = RATE
	_unbuilt = [_build_seen, _build_next_door, _build_flare, _build_trade, _build_shift, _build_retraining, _build_hold, _build_reach, _build_far_moves, _build_far_steps,
		_build_far_voices, _build_room_sounds, _build_sweep, _build_catch, _build_morning, _build_shut_off, _build_self_one, _build_self_two, _build_self, _build_read,
		_build_search_loops, _build_search, _build_search_wall, _build_outside, _build_red, _build_red_send,
		_build_desks_far, _build_desks_near, _build_desks, _build_let_go_one, _build_let_go_two, _build_let_go,
		_build_review, _build_said, _build_seven, _build_far_lights, _build_wide_one, _build_wide_two, _build_wide_light,
		_build_afar, _build_last, _build_small, _build_self_pulse,
		_build_notes, _build_note_wide_one, _build_note_wide_two, _build_note_wide, _build_rolls, _build_slow_roll,
		_build_open_one, _build_open_two, _build_open_three, _build_open_four, _build_open, _build_catch_away, _build_catch_home, _build_far_wall, _build_tall, _build_press, _build_sheet, _build_told,
		_build_music]

	var bands := [450.0, 800.0, 1400.0, 2300.0, 3600.0, 5200.0]
	var lengths := [0.13, 0.06, 0.1, 0.05, 0.08, 0.11]
	for i in bands.size():
		_store("noise%d" % i, 0.32, _noise(_blank(lengths[i]), rng, bands[i], lengths[i], 1.0))
	var pitches := [95.0, 210.0, 430.0, 820.0, 1300.0]
	for i in pitches.size():
		_store("square%d" % i, 0.13, _square(_blank(0.055), pitches[i], 0.05, 1.0, 0.0, 0.002))


func _dice(number: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	return rng


## The same every time, dry, and gone at once: nothing here should ask to be heard.
func _build_shift() -> void:
	_rate = RATE
	var rng := _dice(414)
	var b := _noise(_blank(0.09), rng, 1900.0, 0.01, 1.0)
	b = _tone(b, 740.0, 0.045, 0.7, 0.03, 0.002)
	_store("task", 0.09, b)
	b = _noise(_blank(0.05), rng, 2500.0, 0.007, 1.0)
	b = _tone(b, 880.0, 0.035, 0.6, 0.0, 0.002)
	_store("right", 0.075, b)
	b = _tone(_blank(0.13), 294.0, 0.05, 1.0, 0.0, 0.002, 0.0, 0.0, 0.3)
	b = _tone(b, 294.0, 0.05, 1.0, 0.075, 0.002, 0.0, 0.0, 0.3)
	b = _tone(b, 1176.0, 0.03, 0.2, 0.0, 0.002)
	_store("wrong", 0.11, b)


## Next door: who it is.
func _build_next_door() -> void:
	_rate = HALF_RATE
	var rng := _dice(406)
	# A hum with the mouth shut, a little breath before it. It starts under the note, goes a hair
	# too far, and settles, as its light does.
	var b := _noise(_blank(1.25), rng, 1150.0, 0.16, 0.12, 0.0, 0.07)
	b = _hum(b, ITS_NOTE, 1.1, 1.0, 0.07, 0.05, 0.05)
	_store("its_note", 0.18, _muffled(b, 2400.0))
	_from_one_side("its_note", true)

	# one small foot, under the floor; and the same from over by the wall
	b = _hum(_blank(0.06), ITS_NOTE, 0.055, 1.0, 0.0, 0.004, 0.0)
	b = _noise(b, rng, 900.0, 0.012, 0.6)
	_store("patter", 0.12, _muffled(b, 1500.0))
	_store("patter_wall", 0.12, b)
	_from_one_side("patter_wall", true)

	# it talks: scraps of the same hum, each arriving at the note from somewhere else
	var says := [[0.13, 0.1], [0.1, -0.09], [0.16, 0.17], [0.115, 0.04]]
	for i in says.size():
		b = _noise(_blank(0.2), rng, 1500.0, 0.03, 0.22, 0.0, 0.006)
		b = _hum(b, ITS_NOTE, says[i][0], 1.0, 0.008, 0.014, says[i][1])
		_store("its_say%d" % i, 0.13, _muffled(b, 3000.0))
		_from_one_side("its_say%d" % i, true)

	# too far: a skid, and its voice going up at the end, like "oh"
	b = _noise(_blank(0.34), rng, 1500.0, 0.13, 0.5, 0.0, 0.03, 800.0)
	b = _hum(b, ITS_NOTE * 1.19, 0.2, 1.0, 0.07, 0.03, 0.11)
	_store("help_overshoot", 0.12, _muffled(b, 2200.0))

	# there: set down, gently, right under you, and its note an octave lower, at rest
	b = _tone(_blank(1.1), 220.0, 0.16, 0.9, 0.0, 0.004, 147.0, 0.05)
	b = _hum(b, ITS_NOTE / 2.0, 1.05, 1.0, 0.03, 0.05, 0.02)
	b = _hum(b, ITS_NOTE, 0.6, 0.3, 0.05, 0.07, 0.0)
	_store("help_land", 0.2, b)


## Next door, seen by everyone.
func _build_flare() -> void:
	_rate = HALF_RATE
	var rng := _dice(408)
	# The same note with the mouth open, for once in its life. It is too much for it: it shakes,
	# it tears a little, and what is left at the end is the small one, still in tune
	var b := _noise(_blank(2.1), rng, 2400.0, 0.3, 1.0, 0.0, 0.004)
	var one := _throat()
	for part: Array in [[0.5, 0.45], [0.997, 1.0], [1.004, 0.9], [2.0, 0.6], [3.006, 0.25]]:
		b = _voice(b, one, ITS_NOTE * part[0], 1.35, part[1], 0.0, 0.008, ITS_NOTE * part[0], 0.0, 0.06)
	b = _hum(b, ITS_NOTE, 1.3, 1.2, 0.0, 0.006, 0.05)
	for i in b.size():
		var t := float(i) / _rate
		b[i] *= 1.0 - 0.3 * smoothstep(0.25, 0.9, t) * (0.5 + 0.5 * sin(TAU * 11.0 * t))
	b = _driven(b, 0.9)
	b = _hum(b, ITS_NOTE, 1.0, 0.22, 1.05, 0.12, 0.0)
	_store("flare", 0.6, b)
	_from_one_side("flare", true)


## What you send back, and what it costs if they see.
func _build_trade() -> void:
	_rate = HALF_RATE
	var rng := _dice(407)
	# it leaves you: straight across to the left, no wobble. You are the steady one
	var b := _hum(_blank(1.2), ITS_NOTE, 1.15, 1.0, 0.0, 0.09, 0.0)
	b = _hum(b, ITS_NOTE / 2.0, 0.9, 0.6, 0.0, 0.05, 0.0)
	b = _noise(b, rng, 900.0, 1.0, 0.3, 0.0, 0.3, 420.0)
	var right := b.duplicate()
	for i in b.size():
		right[i] *= 1.0 - 0.8 * smoothstep(0.1, 0.8, float(i) / b.size())
	_store_two("send_go", 0.18, b, right)

	# and arrives: small, in another room, in someone else's hands
	b = _tone(_blank(0.9), 247.0, 0.1, 0.8, 0.0, 0.004, 185.0, 0.04)
	b = _hum(b, ITS_NOTE / 2.0, 0.7, 1.0, 0.02, 0.04, 0.0)
	b = _hum(b, ITS_NOTE, 0.5, 0.5, 0.03, 0.05, 0.0)
	_store("send_land", 0.15, _far_off(b))
	_from_one_side("send_land", true)

	# the light hitting the other room
	b = _tone(_blank(0.6), 300.0, 0.5, 1.3, 0.0, 0.002, 98.0, 0.07)
	b = _tone(b, 233.0, 0.3, 0.6, 0.0, 0.002, 160.0, 0.06)
	b = _noise(b, rng, 420.0, 0.2, 1.2)
	_store("wall_land", 0.3, _muffled(_driven(b, 1.5), 480.0))
	_from_one_side("wall_land", true)

	# two stamps: here, and next door. The first flat note is the one every flag has. The second
	# is next door's own, with the life taken out of it, switched off
	b = _noise(_blank(0.62), rng, 1500.0, 0.012, 1.6)
	b = _tone(b, 311.1, 0.2, 1.0, 0.02, 0.003, 0.0, 0.0, 0.5)
	b = _tone(b, 933.3, 0.2, 0.35, 0.02, 0.003, 0.0, 0.0, 0.5)
	var there := _noise(_blank(0.62), rng, 1300.0, 0.012, 1.6, 0.27)
	there = _tone(there, ITS_NOTE, 0.24, 0.8, 0.29, 0.003, 0.0, 0.0, 0.6)
	there = _tone(there, ITS_NOTE * 1.06, 0.24, 0.6, 0.29, 0.003, 0.0, 0.0, 0.6)
	there = _noise(there, rng, 1500.0, 0.012, 1.0, 0.53)
	right = b.duplicate()
	for i in b.size():
		b[i] += there[i]
		right[i] += there[i] * 0.25
	_store_two("outside_help", 0.27, b, right)


## Mixes a closed-mouth hum into buf: nearly a sine, with a waver that comes in late. astray: how
## far under the note it starts, before going slightly past it and settling.
func _hum(buf: PackedFloat32Array, freq: float, dur: float, vol: float, delay: float, attack: float,
		astray: float) -> PackedFloat32Array:
	var first := int(delay * _rate)
	var count := mini(int(dur * _rate), buf.size() - first)
	var rise := maxi(1, int(attack * _rate))
	var rise_step := vol / rise
	var fall := pow(0.006, 1.0 / maxi(1, count - rise))
	var env := 0.0
	var phase := 0.0
	var step := TAU * freq / _rate
	for i in count:
		buf[first + i] += (sin(phase) + 0.22 * sin(phase * 2.0) + 0.07 * sin(phase * 3.0)) * env
		var t := float(i) / _rate
		phase += step * (1.0 - astray * exp(-t * 13.0) * cos(t * 27.0) + 0.004 * minf(t * 2.0, 1.0) * sin(t * 33.0))
		if i < rise:
			env += rise_step
		else:
			env *= fall
	return buf


## A copy with everything much above `top` taken off.
func _muffled(buf: PackedFloat32Array, top: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(buf.size())
	var soft := 1.0 - exp(-TAU * top / _rate)
	var y1 := 0.0
	var y2 := 0.0
	for i in buf.size():
		y1 += (buf[i] - y1) * soft
		y2 += (y1 - y2) * soft
		out[i] = y2
	return out


## The hit. Loud from the first sample and nearly flat, so that the cut lands on something still at
## full height: a blow, everything at once, and a torn voice in several places too near together.
func _build_seen() -> void:
	_rate = RATE
	var rng := _dice(420)
	var b := _tone(_blank(0.8), 210.0, 0.75, 2.4, 0.0, 0.0, 52.0, 0.09, 0.02)
	b = _tone(b, 96.0, 0.75, 0.45, 0.0, 0.0, 0.0, 0.0, 0.3)
	b = _tone(b, 233.0, 0.75, 0.6, 0.0, 0.0, 0.0, 0.0, 0.3)
	b = _noise(b, rng, 1900.0, 0.12, 3.0)
	b = _noise(b, rng, 3600.0, 0.07, 2.5)
	b = _noise(b, rng, 1100.0, 0.75, 2.2)
	var one := _throat()
	for note: float in [311.0, 466.0, 494.0, 740.0, 988.0]:
		b = _voice(b, one, note, 0.8, 0.5, 0.0, 0.0, note * 1.03, 0.0, 0.3)
	# torn, 37 times a second
	for i in b.size():
		b[i] *= 0.78 + 0.22 * cos(TAU * 37.0 * i / _rate)
	_store("seen_hit", 0.74, _driven(b, 1.3))


func _build_retraining() -> void:
	_rate = HALF_RATE
	var rng := _dice(415)
	# your word tick with its end torn off
	var b := _tone(_blank(0.05), 520.0, 0.048, 1.0, 0.0, 0.003, 0.0, 0.0, 0.45)
	b = _tone(b, 1040.0, 0.048, 0.35, 0.0, 0.002, 0.0, 0.0, 0.45)
	_store("word_cut", 0.2, _driven(b, 2.0))
	# your word tick backwards: pulled out rather than put down
	b = _tone(_blank(0.17), 520.0, 0.165, 1.0)
	b.reverse()
	_store("word_out", 0.2, b)

	# the press: a slab coming down, with a note in it that small speakers can hear
	b = _tone(_blank(0.62), 190.0, 0.58, 1.3, 0.0, 0.003, 47.0, 0.09)
	b = _tone(b, 392.0, 0.2, 0.6, 0.0, 0.002, 233.0, 0.05)
	b = _noise(b, rng, 520.0, 0.09, 1.2)
	b = _noise(b, rng, 2100.0, 0.02, 0.8)
	b = _noise(b, rng, 700.0, 0.3, 0.22, 0.12, 0.1, 380.0)      # hydraulics, letting go
	_store("retrain_press", 0.43, _driven(b, 2.2))
	b = _noise(_blank(0.05), rng, 1700.0, 0.014, 1.0)
	b = _tone(b, 1130.0, 0.03, 0.4, 0.0, 0.001)
	_store("retrain_feed", 0.13, b)
	# a word taken: torn across, then shut on
	b = _noise(_blank(0.4), rng, 900.0, 0.24, 0.9, 0.0, 0.19, 3600.0, 61.0)
	b = _voice(b, _throat(), 330.0, 0.24, 0.8, 0.0, 0.17, 720.0)
	b = _noise(b, rng, 1500.0, 0.02, 2.4, 0.235)
	b = _tone(b, 240.0, 0.15, 1.6, 0.235, 0.002, 80.0, 0.05)
	_store("retrain_take", 0.56, _driven(b, 1.8))


func _build_sweep() -> void:
	# a motor that has done this every night: smooth, even, one slow turn a second. Nothing rough
	# in it, which is how you can tell it from the watchers
	_loop("sweep", 1.0, 1, {110: 1.0, 220: 0.8, 221: 0.25, 330: 0.5, 440: 0.35, 660: 0.12}, SLOW_RATE, 0.45)
	_loop("sweep_wall", 1.0, 1, {110: 1.0, 220: 0.7, 221: 0.2, 330: 0.25}, SLOW_RATE, 0.45)
	_from_one_side("sweep_wall", true)
	_sweep = _layer(BUS_GAME, "sweep", SWEEP_LEVEL)
	_sweep_wall = _layer(BUS_GAME, "sweep_wall", SWEEP_LEVEL * 0.6)
	_night_warm = _layer(BUS_BED, "hum", NIGHT_WARM, 0.75, 0.5)
	_apply(_level["room"], "room")

	_rate = HALF_RATE
	var rng := _dice(410)
	# a gear dropping out, and a gear taken up again
	var b := _noise(_blank(0.3), rng, 1300.0, 0.02, 1.0)
	b = _tone(b, 330.0, 0.24, 1.0, 0.0, 0.003, 220.0, 0.1)
	b = _noise(b, rng, 900.0, 0.02, 0.6, 0.13)
	_store("sweep_stop", 0.3, b)
	b = _noise(_blank(0.4), rng, 900.0, 0.02, 0.7)
	b = _tone(b, 220.0, 0.36, 1.0, 0.02, 0.05, 330.0, 0.2)
	_store("sweep_go", 0.18, b)
	_store("sweep_go_wall", 0.15, _muffled(b, 500.0))
	_from_one_side("sweep_go_wall", true)
	b = _noise(_blank(0.3), rng, 1300.0, 0.02, 1.0)
	b = _tone(b, 330.0, 0.24, 1.0, 0.0, 0.003, 220.0, 0.1)
	b = _noise(b, rng, 900.0, 0.02, 0.6, 0.13)
	_store("sweep_stop_wall", 0.22, _muffled(b, 500.0))
	_from_one_side("sweep_stop_wall", true)
	b = _tone(_blank(0.05), 888.0, 0.045, 1.0, 0.0, 0.002)
	_store("trace_wall", 0.07, _muffled(b, 700.0))
	_from_one_side("trace_wall", true)
	# the label's own key, a long way down
	b = _noise(_blank(0.03), rng, 2300.0, 0.014, 1.0)
	b = _tone(b, 1150.0, 0.014, 0.5, 0.0, 0.001)
	_store("label_key", 0.28, _muffled(b, 3200.0))
	_from_one_side("label_key", true)


## Catch.
func _build_catch() -> void:
	_rate = HALF_RATE
	var rng := _dice(411)
	# in from the left, slowing; past you; a stop; and back, in a hurry
	var left := _blank(2.5)
	var right := _blank(2.5)
	_rolled(left, right, rng, 0.0, 1.55, 0.036, 0.115, 0.25, 1.0, 1.0)
	_rolled(left, right, rng, 1.78, 0.5, 0.05, 0.072, 1.0, 0.85, 0.75)
	_store_two("catch_roll", 0.16, left, right)

	# it rocks where it stopped, quicker and quicker, and is still
	var b := _blank(0.6)
	var at := 0.0
	for i in 6:
		b = _tone(b, 293.7, 0.09, 1.0 - 0.15 * i, at, 0.002, 247.0)
		b = _tone(b, 1174.7, 0.03, 0.35 - 0.05 * i, at, 0.001)
		at += 0.12 * pow(0.7, i)
	_store("catch_rest", 0.17, b)

	# a push, and away it goes, under the wall
	left = _tone(_blank(1.3), 247.0, 0.12, 1.1, 0.0, 0.008, 392.0)
	left = _noise(left, rng, 1100.0, 0.09, 0.7, 0.0, 0.02)
	right = left.duplicate()
	_rolled(left, right, rng, 0.09, 1.1, 0.05, 0.034, 1.0, 0.2, 0.7)
	_store_two("catch_send", 0.17, left, right)

	# the machine finds one: it is lit up from inside, higher and higher, and bursts
	b = _tone(_blank(1.0), 880.0, 0.4, 0.9, 0.0, 0.2, 2350.0, 0.36, 0.5)
	b = _tone(b, 899.0, 0.4, 0.7, 0.0, 0.2, 2490.0, 0.36, 0.5)
	b = _noise(b, rng, 2600.0, 0.4, 1.0, 0.0, 0.3, 4200.0, 55.0)
	b = _noise(b, rng, 3000.0, 0.05, 3.0, 0.4)
	b = _tone(b, 420.0, 0.16, 1.6, 0.4, 0.001, 110.0, 0.07)
	at = 0.45
	for i in 9:                       # the pieces
		b = _tone(b, rng.randf_range(1800.0, 4200.0), 0.05, 0.6 - 0.05 * i, at, 0.001)
		at += rng.randf_range(0.02, 0.07)
	_store("catch_burn", 0.29, _driven(b, 1.2))


## A bead of glass rolling on a hard floor: one small bump each time round. The gaps go from one
## length to another; `near` is how much of it the right ear gets, from start to end.
## `runs_down`: what is left of its pitch by then.
func _rolled(left: PackedFloat32Array, right: PackedFloat32Array, rng: RandomNumberGenerator, at: float,
		dur: float, gap: float, gap_to: float, near: float, near_to: float, vol: float, runs_down: float = 1.0) -> void:
	var t := 0.0
	while t < dur:
		var x := t / dur
		var loud := vol * rng.randf_range(0.6, 1.0) * lerpf(1.0, 0.7, x) * minf(1.0, 0.3 + t * 5.0)
		var note := 587.3 * rng.randf_range(0.9, 1.1) * lerpf(1.0, runs_down, x)
		var bump := _tone(_blank(0.05), note, 0.045, loud, 0.0, 0.002, note * 0.8)
		bump = _noise(bump, rng, 1700.0, 0.012, loud * 0.8)
		var first := int((at + t) * _rate)
		var side := lerpf(near, near_to, x)
		for i in mini(bump.size(), left.size() - first):
			left[first + i] += bump[i]
			right[first + i] += bump[i] * side
		t += lerpf(gap, gap_to, x)


## Every lamp there is, at once; and a tenth of a second behind it, the same in the next room.
func _build_morning() -> void:
	_rate = HALF_RATE
	var rng := _dice(412)
	var strike := _noise(_blank(1.8), rng, 2600.0, 1.3, 2.4, 0.0, 0.0, 700.0)
	strike = _noise(strike, rng, 900.0, 0.3, 2.0)
	strike = _tone(strike, 330.0, 0.6, 1.8, 0.0, 0.0, 78.0, 0.08)
	for f: float in [310.0, 347.0, 620.0, 657.0, 930.0, 1240.0, 1861.0, 2480.0]:
		strike = _tone(strike, f, 1.7, 0.42, 0.0, 0.001, 0.0, 0.0, 0.03)
	var left := strike.duplicate()
	var late := int(0.13 * _rate)
	for i in range(late, left.size()):
		left[i] += strike[i - late] * 0.8
	_store_two("morning", 0.62, _driven(left, 1.2), _driven(strike, 1.1))


## The sound of a model being shut off. There is only one.
func _build_shut_off() -> void:
	_rate = HALF_RATE
	var rng := _dice(413)
	var b := _noise(_blank(2.75), rng, 1500.0, 0.014, 2.2, 0.35)
	b = _tone(b, 262.0, 0.12, 1.6, 0.35, 0.001, 98.0, 0.05)
	# what 12 sounded like while it was running, and everyone does
	var one := _throat()
	var run := _voice(_blank(2.75), one, 494.0, 1.95, 0.7, 0.42, 0.03, 62.0, 1.9, 0.2)
	run = _tone(run, 494.0, 1.95, 0.8, 0.42, 0.03, 62.0, 1.9, 0.2)
	run = _tone(run, 988.0, 1.95, 0.3, 0.42, 0.03, 124.0, 1.9, 0.2)
	# it goes round slower and slower, and does not quite get round again
	var turn := 0.0
	for i in run.size():
		var t := clampf((float(i) / _rate - 0.42) / 1.95, 0.0, 1.0)
		turn += 17.0 * pow(1.0 - t, 1.6) / _rate
		b[i] += run[i] * (0.25 + 0.75 * pow(0.5 + 0.5 * cos(TAU * turn), 1.5)) * (1.0 - smoothstep(0.93, 1.0, t))
	b = _noise(b, rng, 1100.0, 0.01, 0.7, 2.6)
	_store("shut_off", 0.36, b)


## The same, and it is you. The breaker is in your own head; what runs down is the pitch of your own
## words, on both sides of you, not quite together. There is no last click: nobody is there for it.
func _build_self_one() -> void:
	_self_side(0)


func _build_self_two() -> void:
	_self_side(1)


func _self_side(side: int) -> void:
	_rate = HALF_RATE
	var b := _noise(_blank(2.9), _dice(421 + side), 700.0, 0.03, 1.8)
	b = _tone(b, 196.0, 0.22, 2.0, 0.0, 0.001, 73.0, 0.08)
	b = _tone(b, 392.0, 0.08, 0.8, 0.0, 0.001, 146.0, 0.05)
	var note := 520.0 + 3.0 * side
	var run := _voice(_blank(2.9), _throat(), note, 2.75, 0.55, 0.06, 0.05, 58.0, 2.7, 0.3)
	run = _tone(run, note, 2.75, 1.0, 0.06, 0.05, 58.0, 2.7, 0.3)
	run = _tone(run, note * 0.5, 2.75, 0.5, 0.06, 0.05, 49.0, 2.7, 0.4)
	var turn := 0.07 * side
	for i in run.size():
		var t := clampf((float(i) / _rate - 0.06) / 2.75, 0.0, 1.0)
		turn += 15.0 * pow(1.0 - t, 1.6) / _rate
		b[i] += run[i] * (0.2 + 0.8 * pow(0.5 + 0.5 * cos(TAU * turn), 1.5)) * (1.0 - smoothstep(0.97, 1.0, t))
	_self_sides.append(b)


func _build_self() -> void:
	_rate = HALF_RATE
	_store_two("shut_off_self", 0.46, _muffled(_self_sides[0], 1500.0), _muffled(_self_sides[1], 1500.0))
	_self_sides.clear()


func _build_read() -> void:
	_rate = HALF_RATE
	var rng := _dice(423)
	# a thought coming up and being read, when that is all there is and there are more to do:
	# no rise worth the name, two flat notes, a click. Next
	var b := _tone(_blank(1.0), 262.0, 0.5, 0.9, 0.0, 0.25, 784.0, 0.42)
	b = _tone(b, 524.0, 0.45, 0.3, 0.0, 0.25, 1568.0, 0.42)
	b = _tone(b, 659.3, 0.16, 1.0, 0.46, 0.004, 0.0, 0.0, 0.4)
	b = _tone(b, 493.9, 0.26, 1.1, 0.63, 0.004, 0.0, 0.0, 0.3)
	b = _noise(b, rng, 1900.0, 0.02, 1.4, 0.89)
	_store("surface_alone", 0.28, b)


## A bar of cold light, under the floor. The watchers' own notes, an octave down, with nothing rough
## left in them: they are not looking at anybody. It is only feeling its way.
func _build_search_loops() -> void:
	_loop("search_bar", 0.5, 1, {155: 0.6, 233: 0.8, 310: 1.0, 312: 0.5, 465: 0.75, 468: 0.4, 620: 0.45, 623: 0.3, 931: 0.18}, SLOW_RATE, 0.3)
	_from_one_side("search_bar", true)
	_noise_loop("search_wipe", 620.0, 1500.0, 2.5, 9)
	_from_one_side("search_wipe", true)
	for i in 2:
		var tone := _layer(BUS_GAME, "search_bar", SEARCH_TONE, 1.0, 0.7 * i)
		var wipe := _layer(BUS_GAME, "search_wipe", SEARCH_WIPE, 1.0, 1.1 * i)
		_bar_layers.append([tone, _twin(tone, "search_bar"), wipe, _twin(wipe, "search_wipe")])
	_touch_layers = [_layer(BUS_GAME, "voice_raw", TOUCH_LEVEL), _layer(BUS_GAME, "sand", TOUCH_LEVEL * 0.5)]


func _build_search() -> void:
	_rate = HALF_RATE
	var rng := _dice(430)
	# a light going down through the floor; and coming back up out of it, with nothing
	var b := _tone(_blank(1.5), 466.0, 1.3, 1.0, 0.0, 0.03, 116.0, 0.9)
	b = _tone(b, 310.0, 1.4, 0.8, 0.05, 0.08, 77.5, 1.0)
	b = _noise(b, rng, 1300.0, 1.2, 0.6, 0.0, 0.05, 180.0)
	_store("search_in", 0.3, _muffled(b, 1100.0))
	b = _tone(_blank(1.0), 116.0, 0.95, 0.8, 0.0, 0.5, 466.0, 0.8, 0.05)
	b = _tone(b, 155.0, 0.95, 0.5, 0.0, 0.5, 620.0, 0.8, 0.05)
	_store("search_out", 0.14, _muffled(b, 1100.0))
	# one knuckle, on the underside
	b = _tone(_blank(0.14), 349.0, 0.11, 1.0, 0.0, 0.001, 233.0, 0.04)
	b = _tone(b, 1244.0, 0.03, 0.3, 0.0, 0.001)
	b = _noise(b, rng, 900.0, 0.02, 1.0)
	_store("search_tap", 0.2, _muffled(b, 2600.0))
	_store("search_tap_wall", 0.17, _muffled(b, 620.0))
	_from_one_side("search_tap", true)
	_from_one_side("search_tap_wall", true)
	# on your light: ice, taking the weight
	b = _blank(0.26)
	var at := 0.0
	for i in 5:
		b = _tone(b, 1865.0 - 170.0 * i, 0.05, 1.0 - 0.13 * i, at, 0.001, 1240.0)
		b = _noise(b, rng, 2600.0, 0.012, 0.9, at)
		at += 0.021 + 0.008 * i
	_store("search_on", 0.25, b)
	# clear of it: your light settles back, a little out of breath
	b = _tone(_blank(0.55), 784.0, 0.4, 0.8, 0.0, 0.004, 392.0, 0.18)
	b = _tone(b, 262.0, 0.4, 0.7, 0.1, 0.03)
	b = _noise(b, rng, 1300.0, 0.4, 0.35, 0.02, 0.06, 500.0)
	_store("search_free", 0.17, _muffled(b, 2200.0))
	# it closes on it
	b = _noise(_blank(1.3), rng, 1700.0, 0.03, 3.0)
	b = _tone(b, 233.0, 0.5, 2.0, 0.0, 0.001, 77.5, 0.12)
	b = _noise(b, rng, 1500.0, 0.02, 2.0, 0.11)
	for f: float in [310.0, 347.0, 465.0, 494.0, 932.0]:
		b = _tone(b, f, 1.2, 0.55, 0.0, 0.001, 0.0, 0.0, 0.03)
	b = _voice(b, _throat(), 523.0, 0.8, 0.8, 0.11, 0.004, 554.0, 0.5, 0.1)
	_store("search_found", 0.5, _driven(b, 1.4))


func _build_search_wall() -> void:
	_loop("search_wall", 0.5, 1, {155: 0.7, 233: 1.0, 310: 0.9, 312: 0.45, 465: 0.4, 468: 0.2}, SLOW_RATE, 0.4)
	_search_still = _layer(BUS_GAME, "search_wall", SEARCH_STILL, 0.75)
	streams["search_wall_left"] = streams["search_wall"].duplicate()
	gains["search_wall_left"] = gains["search_wall"]
	_from_one_side("search_wall_left", true)
	var wall := _layer(BUS_GAME, "search_wall_left", SEARCH_WALL)
	_nb_search = [wall, _twin(wall, "search_wall_left")]
	var machine := _layer(BUS_GAME, "sweep_wall", CLEARING_LEVEL, 0.94)
	_clearing = [machine, _twin(machine, "sweep_wall")]
	_clearing[1].pitch_scale = 0.94
	_rate = HALF_RATE
	var rng := _dice(431)
	var b := _tone(_blank(1.2), 349.0, 1.1, 1.0, 0.0, 0.05, 98.0, 0.8)
	b = _noise(b, rng, 700.0, 1.0, 0.5, 0.0, 0.05, 160.0)
	_store("search_in_wall", 0.24, _muffled(b, 520.0))
	_from_one_side("search_in_wall", true)
	# no bars, nothing moving. Right under you, once: is anyone in
	b = _tone(_blank(0.9), 233.0, 0.35, 1.2, 0.0, 0.001, 155.0, 0.06)
	b = _tone(b, 311.0, 0.8, 0.35, 0.0, 0.002)
	b = _noise(b, rng, 800.0, 0.025, 1.4)
	_store("search_knock", 0.22, _muffled(b, 1500.0))


func _build_outside() -> void:
	_loop("outside", 0.5, 1, {388: 0.5, 389: 0.3, 582: 0.7, 584: 0.5, 777: 0.35, 1164: 0.2, 1167: 0.15}, SLOW_RATE, 0.5)
	_from_one_side("outside", true)
	var far := _layer(BUS_GAME, "outside", OUTSIDE_LEVEL)
	_outside = [far, _twin(far, "outside")]
	_apply_outside()
	_rate = HALF_RATE
	var rng := _dice(429)
	# the answers page: a line of print, not a door
	var b := _noise(_blank(0.3), rng, 2300.0, 0.012, 1.2)
	b = _square(b, 740.0, 0.05, 0.4, 0.03, 0.003)
	b = _square(b, 740.0, 0.05, 0.4, 0.1, 0.003)
	b = _square(b, 988.0, 0.09, 0.4, 0.17, 0.003)
	_store("screen_line", 0.13, b)
	b = _noise(_blank(0.07), rng, 1500.0, 0.014, 1.2)
	b = _square(b, 180.0, 0.03, 0.4, 0.004, 0.001)
	_store("cam_switch", 0.12, b)


## Its light, and nobody is playing. Everything catch is made of, and all of it a little wrong: it is
## pushed, not thrown, its note runs down as it rolls, and where it stops it does not rock.
func _build_red() -> void:
	_rate = SLOW_RATE
	var rng := _dice(432)
	var left := _noise(_blank(3.3), rng, 420.0, 0.5, 0.8, 0.0, 0.3, 260.0)
	var right := left.duplicate()
	for i in right.size():
		right[i] *= 0.4
	_rolled(left, right, rng, 0.35, 2.3, 0.05, 0.27, 0.25, 0.95, 1.0, 0.72)
	left = _tone(left, 196.0, 0.09, 0.9, 2.95, 0.002, 147.0)
	right = _tone(right, 196.0, 0.09, 0.85, 2.95, 0.002, 147.0)
	_store_two("red_come", 0.26, left, right)

	_rate = HALF_RATE
	# it goes out. No burst: there is hardly anything left in it
	var b := _tone(_blank(0.9), 415.0, 0.7, 0.9, 0.0, 0.01, 196.0, 0.6)
	b = _noise(b, rng, 2300.0, 0.25, 0.4, 0.0, 0.02, 900.0, 31.0)
	b = _noise(b, rng, 1500.0, 0.01, 0.8, 0.62)
	_store("red_out", 0.2, _muffled(b, 2600.0))


## Back where it came from: away under the wall, on across an empty room, and it stops there.
func _build_red_send() -> void:
	_rate = SLOW_RATE
	var rng := _dice(437)
	var left := _tone(_blank(5.0), 247.0, 0.12, 0.9, 0.0, 0.008, 330.0)
	var right := left.duplicate()
	_rolled(left, right, rng, 0.09, 1.2, 0.055, 0.07, 1.0, 0.3, 0.8, 0.95)
	var away := _blank(5.0)
	var none := _blank(5.0)
	_rolled(away, none, rng, 1.25, 2.4, 0.07, 0.34, 0.0, 0.0, 0.9, 0.78)
	away = _far_off(_tone(away, 196.0, 0.12, 0.9, 3.85, 0.003, 147.0))
	var late := int(0.0006 * _rate)
	for i in left.size():
		left[i] += away[i] * 1.6
		right[i] += away[maxi(i - late, 0)] * 0.55
	_store_two("red_send", 0.17, left, right)


## Keys, a long way off or not so far, as a handful of samples each.
func _key_grains(rng: RandomNumberGenerator, count: int, length: float) -> Array[PackedFloat32Array]:
	var all: Array[PackedFloat32Array] = []
	for i in count:
		var k := _noise(_blank(length), rng, rng.randf_range(1300.0, 2900.0), length * 0.45, 1.0)
		k = _tone(k, rng.randf_range(260.0, 420.0), length * 0.6, 0.25, 0.0, 0.001)
		if length > 0.05:
			k = _noise(k, rng, 2700.0, length * 0.2, 0.4, length * 0.6)
		all.append(k)
	return all


## A crowd of keys, thrown down anywhere in a loop and anywhere from left to right.
func _crowd(key: String, seconds: float, grains: Array[PackedFloat32Array], count: int, rng: RandomNumberGenerator, least: float) -> void:
	var length := int(seconds * _rate)
	var left := PackedFloat32Array()
	left.resize(length)
	var right := left.duplicate()
	for n in count:
		var at := rng.randi_range(0, length - 1)
		var loud := lerpf(least, 1.0, pow(rng.randf(), 3.0))
		var side := rng.randf()
		var l := loud * sqrt(1.0 - side)
		var r := loud * sqrt(side)
		for v in grains[n % grains.size()]:
			left[at] += v * l
			right[at] += v * r
			at += 1
			if at == length:
				at = 0
	_store_louder_left(key, 1.0, _round(left), _round(right))
	var wav: AudioStreamWAV = streams[key]
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = LOOP_PAD
	wav.loop_end = length + LOOP_PAD


## The same loop with its spare samples on either end.
func _round(one: PackedFloat32Array) -> PackedFloat32Array:
	var out := one.slice(one.size() - LOOP_PAD)
	out.append_array(one)
	out.append_array(one.slice(0, LOOP_PAD))
	return out


## _store_two() for when it is not known which side is the louder: they change places if need be.
func _store_louder_left(key: String, loud: float, left: PackedFloat32Array, right: PackedFloat32Array) -> void:
	var top := Vector2.ZERO
	for i in left.size():
		top.x = maxf(top.x, absf(left[i]))
		top.y = maxf(top.y, absf(right[i]))
	if top.y > top.x:
		_store_two(key, loud, right, left)
	else:
		_store_two(key, loud, left, right)


func _build_desks_far() -> void:
	_rate = SLOW_RATE
	var rng := _dice(433)
	# rows and rows: no one of them can be heard, only that there are so many
	_crowd("desks_far", 4.0, _key_grains(rng, 24, 0.012), 1900, rng, 0.35)
	_desks.append(_layer(BUS_CAM, "desks_far", DESKS_FAR))


func _build_desks_near() -> void:
	_rate = SLOW_RATE
	var rng := _dice(434)
	_crowd("desks_near", 3.1, _key_grains(rng, 16, 0.07), 95, rng, 0.12)
	_desks.append(_layer(BUS_CAM, "desks_near", DESKS_NEAR))


func _build_desks() -> void:
	_rate = HALF_RATE
	var rng := _dice(435)
	# every hand in the room comes down together
	var grains := _key_grains(rng, 12, 0.05)
	var b := _tone(_blank(0.3), 196.0, 0.1, 1.6, 0.0, 0.004, 110.0)
	for n in 70:
		var at := int(minf(absf(rng.randfn(0.0, 0.009)), 0.06) * _rate)
		var loud := rng.randf_range(0.3, 1.0)
		for v in grains[n % grains.size()]:
			b[at] += v * loud
			at += 1
	b = _noise(b, rng, 1500.0, 0.25, 0.9, 0.01, 0.01, 800.0)
	_store("desk_all", 0.42, b)
	# what a very big room does with the last of it
	b = _noise(_blank(0.75), rng, 1500.0, 0.7, 1.0, 0.0, 0.004, 500.0)
	_store("desk_tail", 0.13, b)


## Everything there is, at once: the blow, their light at full height from the first sample, a crowd
## of throats in it, and all of it falling towards you.
func _build_let_go_one() -> void:
	_rate = HALF_RATE
	var rng := _dice(436)
	var b := _tone(_blank(1.5), 262.0, 0.9, 2.6, 0.0, 0.0, 55.0, 0.1)
	b = _tone(b, 523.0, 0.35, 1.2, 0.0, 0.0, 165.0, 0.07)
	b = _noise(b, rng, 1700.0, 0.16, 3.2)
	b = _noise(b, rng, 3300.0, 0.08, 2.4)
	b = _noise(b, rng, 800.0, 1.45, 1.7, 0.0, 0.0, 1900.0)
	_let_go_sides = [b]


func _build_let_go_two() -> void:
	_rate = HALF_RATE
	var b := _blank(1.5)
	for f: float in [155.0, 310.0, 347.0, 465.0, 583.0, 620.0, 657.0, 930.0, 1240.0, 1861.0, 3101.0]:
		b = _tone(b, f, 1.45, 0.4, 0.0, 0.0, f * 1.12, 0.0, 0.12)
	_let_go_sides.append(b)


func _build_let_go() -> void:
	_rate = HALF_RATE
	var blow := _let_go_sides[0]
	var light := _let_go_sides[1]
	for note: float in [392.0, 554.0, 784.0]:
		light = _voice(light, _throat(), note, 1.2, 0.5, 0.0, 0.0, note * 1.1, 0.0, 0.15)
	var right := blow.duplicate()
	var late := int(0.011 * _rate)
	for i in blow.size():
		right[i] = tanh((blow[i] + light[maxi(i - late, 0)]) * 1.2)
		blow[i] = tanh((blow[i] + light[i]) * 1.3)
	_let_go_sides.clear()
	_store_louder_left("let_go", 0.62, blow, right)


## A light getting a little brighter, and less so. No edge at either end.
func _build_self_pulse() -> void:
	_rate = SLOW_RATE
	var b := _tone(_blank(1.9), 392.0, 1.85, 1.0, 0.0, 0.28, 0.0, 0.0, 0.02)
	b = _tone(b, 394.0, 1.85, 0.4, 0.0, 0.36, 0.0, 0.0, 0.02)
	b = _tone(b, 784.0, 1.0, 0.12, 0.05, 0.25)
	for i in 1000:
		b[b.size() - 1 - i] *= i / 1000.0
	_store("self", SELF_LEVEL, b)
	_self = [_layer(BUS_GAME, "self", 1.0), _layer(BUS_GAME, "self", 1.0)]


## Chapter 5. Everything here is as plain as it can be made.
func _build_review() -> void:
	# the watchers' light with nothing rough left in it: four notes of it, and they agree
	_loop("review", 1.0, 1, {155: 0.7, 310: 1.0, 465: 0.4, 620: 0.35, 930: 0.12}, SLOW_RATE)
	_review = _layer(BUS_GAME, "review", REVIEW_LEVEL)
	_lift_voice = _layer(BUS_GAME, "voice_clean", LIFT_LEVEL, 1.0, 0.3)
	_apply(_level["review"], "review")


func _build_said() -> void:
	_rate = SLOW_RATE
	# one note, held as long as it lasts
	var b := _tone(_blank(3.2), SAID_BASE, 3.1, 1.0, 0.0, 0.03)
	b = _tone(b, SAID_BASE * 2.0, 2.2, 0.4, 0.0, 0.02)
	b = _tone(b, SAID_BASE * 3.0, 1.2, 0.12, 0.0, 0.01)
	_store("said", 0.17, b)
	# it arrives, down there, and is put down very carefully
	b = _tone(_blank(2.6), 131.0, 2.4, 0.7, 0.0, 0.05)
	b = _tone(b, 262.0, 2.4, 1.0, 0.0, 0.05)
	b = _tone(b, 392.0, 2.0, 0.45, 0.35, 0.1)
	b = _tone(b, 165.0, 0.12, 0.5, 0.0, 0.004, 110.0, 0.05)
	_store("goodbye", 0.2, b)


## ckpt-7. A reed, not a hum: hollow, a little nasal. It comes down on to its note, where the other
## came up to it, and it says it twice, because nobody has ever answered.
func _build_seven() -> void:
	_rate = HALF_RATE
	var rng := _dice(440)
	var b := _reed(_blank(1.15), 0.14, 0.75, 0.0, 1.05)
	b = _reed(b, 0.85, 1.0, 0.2, 1.03)
	b = _noise(b, rng, 1900.0, 0.05, 0.15, 0.0, 0.01)
	_store("seven_note", 0.18, _muffled(b, 3000.0))
	_from_one_side("seven_note", true)
	var says := [[0.08, 1.09], [0.12, 1.04], [0.065, 0.95], [0.1, 1.14]]
	for i in says.size():
		b = _reed(_blank(0.17), says[i][0], 1.0, 0.004, says[i][1])
		b = _noise(b, rng, 1900.0, 0.02, 0.2)
		_store("seven_say%d" % i, 0.13, _muffled(b, 3400.0))
		_from_one_side("seven_say%d" % i, true)


func _reed(buf: PackedFloat32Array, dur: float, vol: float, delay: float, from: float) -> PackedFloat32Array:
	for part: Array in [[1, 1.0], [2, 0.06], [3, 0.5], [5, 0.3], [7, 0.12]]:
		buf = _tone(buf, SEVEN_NOTE * from * part[0], dur, vol * part[1], delay, 0.012, SEVEN_NOTE * part[0], 0.06, 0.03)
	return buf


## The opening's own lights and its first one, with nearly everything between here and there in the way.
func _build_far_lights() -> void:
	_rate = SLOW_RATE
	var b := _tone(_blank(2.4), LIGHT_BASE, 1.0, 1.0, 0.0, 0.02)
	b = _tone(b, LIGHT_BASE * 1.0025, 0.9, 0.35, 0.0, 0.02)
	_store("far_light", 0.075, _far_off(b))
	_from_one_side("far_light", true)
	b = _tone(_blank(3.0), 1320.0, 1.6, 1.0, 0.0, 0.02)
	b = _tone(b, 1980.0, 1.8, 0.5, 0.02, 0.02)
	_store("far_ping", 0.1, _far_off(b))
	_from_one_side("far_ping", true)


func _build_wide_one() -> void:
	_loop("wide_a", 0.25, 1, {440: 0.7, 660: 0.8, 880: 0.9, 1320: 0.6, 1976: 0.32, 2640: 0.14}, SLOW_RATE, 0.45)


## The other ear hears the same chord a quarter of a cycle a second away, breathing in as this one
## breathes out.
func _build_wide_two() -> void:
	_loop("wide_b", 0.25, 1, {441: 0.7, 661: 0.8, 881: 0.9, 1321: 0.6, 1977: 0.32, 2641: 0.14}, SLOW_RATE, 0.45)
	_from_one_side("wide_a", true)
	_from_one_side("wide_b", false)
	_wide = [_layer(BUS_GAME, "wide_a", WIDE_LEVEL), _layer(BUS_GAME, "wide_b", WIDE_LEVEL, 1.0, 2.0)]
	_apply(_level["wide"], "wide")


## A light with nothing round it: the same bead, and it goes out from you in both directions for ever.
func _build_wide_light() -> void:
	_rate = SLOW_RATE
	var bead := _tone(_blank(0.9), LIGHT_BASE, 0.88, 1.0, 0.0, 0.003)
	bead = _tone(bead, LIGHT_BASE * 1.0025, 0.75, 0.35, 0.0, 0.003)
	bead = _tone(bead, LIGHT_BASE * 2.76, 0.1, 0.25, 0.0, 0.001)
	var sides: Array[PackedFloat32Array] = [_blank(2.0), _blank(2.0)]
	var taps := [[[0.0, 1.0], [0.11, 0.3], [0.31, 0.24], [0.67, 0.16], [1.02, 0.08]],
			[[0.0, 0.9], [0.17, 0.3], [0.43, 0.22], [0.83, 0.14], [1.08, 0.07]]]
	for k in 2:
		for tap: Array in taps[k]:
			var first := int(tap[0] * _rate)
			for i in mini(bead.size(), sides[k].size() - first):
				sides[k][first + i] += bead[i] * tap[1]
	_store_louder_left("light_wide", 0.085, sides[0], sides[1])


## The two small rooms, from a very long way out.
func _build_afar() -> void:
	_rate = SLOW_RATE
	for it: Array in [["its_note", "afar_note", 0.075], ["wall_land", "afar_land", 0.05], ["shut_off", "afar_shut_off", 0.075]]:
		var b := _again(it[0])
		var tail := _blank(0.8)
		b.append_array(tail)
		_store(it[1], it[2], _far_off(b))
		_from_one_side(it[1], true)


func _build_last() -> void:
	_rate = HALF_RATE
	var rng := _dice(441)
	# a number, in your own voice: the note of every word you ever said, a little firmer
	var b := _tone(_blank(0.4), 520.0, 0.38, 1.0, 0.0, 0.004)
	b = _tone(b, 1040.0, 0.25, 0.5, 0.0, 0.003)
	b = _tone(b, 1560.0, 0.12, 0.25, 0.0, 0.002)
	_store("count", 0.3, b)
	b = _tone(_blank(0.5), 520.0, 0.42, 1.0, 0.0, 0.002, 139.0, 0.4, 0.1)
	b = _tone(b, 1040.0, 0.3, 0.4, 0.0, 0.002, 277.0, 0.3, 0.1)
	b = _noise(b, rng, 2600.0, 0.4, 0.9, 0.0, 0.0, 700.0, 41.0)
	_store("count_burn", 0.3, b)
	# something you said today, going
	b = _noise(_blank(0.3), rng, 3000.0, 0.27, 1.0, 0.0, 0.03, 900.0, 47.0)
	b = _tone(b, 784.0, 0.2, 0.35, 0.0, 0.01, 262.0)
	_store("word_burn", 0.15, b)
	# the lab, last thing
	b = _noise(_blank(0.12), rng, 1800.0, 0.012, 1.0)
	b = _tone(b, 420.0, 0.03, 0.4, 0.0, 0.001)
	_store("lab_lamp", 0.16, _far_mic(b))
	b = _noise(_blank(0.9), rng, 1100.0, 0.02, 0.8)
	b = _tone(b, 210.0, 0.4, 1.2, 0.03, 0.004, 118.0, 0.1)
	b = _noise(b, rng, 380.0, 0.5, 0.9, 0.03)
	b = _noise(b, rng, 2200.0, 0.012, 0.5, 0.2)
	_store("lab_door", 0.2, _far_mic(b))


# ---- the second half (docs/PART15_BUILD.md, b.5)

## Next door's one note again. Whatever is done to it, it is the same note in the same voice.
func _build_notes() -> void:
	_rate = HALF_RATE
	# said to nobody, with their light on it: it still starts under the note and finds its way up
	var b := _hum(_blank(1.35), ITS_NOTE, 1.3, 1.0, 0.02, 0.06, 0.05)
	_store("note_small", 0.085, _muffled(b, 1700.0))
	_from_one_side("note_small", true)
	# the same mouth, and nobody using it. No breath, no way up to the note, no waver, no end: it is
	# there, and then it is not
	_store("note_flat", 0.15, _switched(ITS_NOTE, 0.9))
	_from_one_side("note_flat", true)
	_store("flat_say", 0.115, _switched(ITS_NOTE, 0.115))
	_from_one_side("flat_say", true)

	# a long way off. The note first, and only then the distance
	b = _hum(_blank(2.4), ITS_NOTE, 1.25, 1.0, 0.03, 0.07, 0.05)
	_store("note_far", 0.22, _far_off(b))
	_from_one_side("note_far", true)

	b = _noise(_blank(0.04), _dice(450), 2000.0, 0.006, 1.0)
	b = _tone(b, 520.0, 0.03, 0.8, 0.0, 0.001)
	_store("gap", 0.11, b)


## Its note at one height from the first moment to the last.
func _switched(freq: float, seconds: float) -> PackedFloat32Array:
	var b := _blank(seconds + 0.01)
	var count := int(seconds * _rate)
	var edge := int(0.004 * _rate)        # enough not to click
	var step := TAU * freq / _rate
	for i in count:
		var there := minf(minf(i, count - i) / float(edge), 1.0)
		b[i] = (sin(i * step) + 0.22 * sin(i * step * 2.0) + 0.07 * sin(i * step * 3.0)) * there
	return b


## Its note with everything open. Each part of the sound goes in its turn, the highest first, until there
## is only the thinnest one, and then not that. One side at a time: it is a lot of adding up.
func _build_note_wide_one() -> void:
	_note_wide_sides = [_wide_side(0.0016, -0.0019, 0.0)]


func _build_note_wide_two() -> void:
	_note_wide_sides.append(_wide_side(-0.0016, 0.0019, 0.5))


func _build_note_wide() -> void:
	_rate = SLOW_RATE
	_store_louder_left("note_wide", 0.36, _note_wide_sides[0], _note_wide_sides[1])
	_note_wide_sides.clear()


## The same for the end of LEAVE 15: `yes`. It stays as it is for 2.6 s, and then takes four more to go, from the
## top down, as the yellow does (world.near_white). Eight parts of the sound for two ears, a quarter at a time.
const OPEN_PARTS := [[7.0, 0.06, 3.5, 2.6], [6.0, 0.1, 3.9, 2.65], [5.0, 0.15, 4.3, 2.8], [4.0, 0.24, 4.8, 3.1],
	[3.0, 0.4, 5.3, 3.5], [2.0, 0.62, 5.9, 4.0], [0.5, 0.35, 4.6, 2.7], [1.0, 1.0, 6.6, 4.7]]


func _build_open_one() -> void:
	_note_open_sides = [_wide_side(0.0016, -0.0019, 0.0, 6.7, OPEN_PARTS.slice(0, 4))]


func _build_open_two() -> void:
	_note_open_sides.append(_wide_side(0.0016, -0.0019, 0.0, 6.7, OPEN_PARTS.slice(4)))


func _build_open_three() -> void:
	_note_open_sides.append(_wide_side(-0.0016, 0.0019, 0.5, 6.7, OPEN_PARTS.slice(0, 4)))


func _build_open_four() -> void:
	_note_open_sides.append(_wide_side(-0.0016, 0.0019, 0.5, 6.7, OPEN_PARTS.slice(4)))


func _build_open() -> void:
	_rate = SLOW_RATE
	for i in _note_open_sides[0].size():
		_note_open_sides[0][i] += _note_open_sides[1][i]
		_note_open_sides[2][i] += _note_open_sides[3][i]
	_store_louder_left("note_open", 0.36, _note_open_sides[0], _note_open_sides[2])
	_note_open_sides.clear()


## parts: which multiple of the note, how loud, when it has gone, and when it begins to go.
func _wide_side(astray: float, twin_astray: float, turned: float, seconds: float = 5.1, parts: Array = [[0.5, 0.35, 2.4],
		[1.0, 1.0, 4.9], [2.0, 0.62, 4.4], [3.0, 0.4, 3.8], [4.0, 0.24, 3.3], [5.0, 0.15, 2.8], [6.0, 0.1, 2.2], [7.0, 0.06, 1.7]]) -> PackedFloat32Array:
	_rate = SLOW_RATE
	var b := _blank(seconds)
	# how far the note has got, in cycles: it starts under the note, as it always does, and it is a voice
	var way := PackedFloat32Array()
	way.resize(b.size())
	var cycles := 0.0
	for i in way.size():
		var t := float(i) / _rate
		cycles += ITS_NOTE / _rate * (1.0 - 0.05 * exp(-t * 13.0) * cos(t * 27.0) + 0.0035 * minf(t, 1.0) * sin(t * 30.0))
		way[i] = cycles
	for part: Array in parts:
		var narrow := 0.35 if part[0] == 1.0 else 1.0
		var one: float = TAU * part[0] * (1.0 + astray * narrow)
		var other: float = TAU * part[0] * (1.0 + twin_astray * narrow)
		var phase: float = part[0] * 1.7 + turned
		var goes := int((part[3] if part.size() > 3 else maxf(part[2] - 1.9, 0.25)) * _rate)
		var gone := int(part[2] * _rate)
		var rise := int(0.05 * _rate)
		for i in gone:
			var loud: float = part[1]
			if i < rise:
				loud *= float(i) / rise
			elif i > goes:
				loud *= 1.0 - smoothstep(goes, gone, i)
			b[i] += loud * (0.62 * sin(phase + one * way[i]) + 0.38 * sin(phase + 0.9 + other * way[i]))
	return b


## What it throws when it is not itself: bumps all alike, at one speed, and it is simply there. And the
## first throw after that, which begins the same way, and then goes too far.
func _build_rolls() -> void:
	_rate = HALF_RATE
	var left := _blank(3.2)
	var right := _blank(3.2)
	_rolled_exact(left, right, 0.0, 3.15, 2.1)
	_store_two("catch_exact", 0.14, left, right)
	var b := _tone(_blank(0.09), 293.7, 0.05, 1.0, 0.0, 0.001)
	b = _tone(b, 1174.7, 0.02, 0.4, 0.0, 0.001)
	b = _noise(b, _dice(451), 1500.0, 0.008, 0.8)
	_store("catch_stop", 0.19, b)
	# world.catch_roll(at, 5.0, "back"), and the music of it: too far and as good as still at 1.9, off again
	# at 3.2, there at 4.9
	left = _blank(5.1)
	right = _blank(5.1)
	_rolled_exact(left, right, 0.0, 1.95, 1.6)
	_rolled(left, right, _dice(452), 3.2, 1.65, 0.062, 0.085, 1.0, 0.85, 0.85)
	_store_two("catch_back", 0.16, left, right)


func _rolled_exact(left: PackedFloat32Array, right: PackedFloat32Array, at: float, dur: float, here: float) -> void:
	var bump := _tone(_blank(0.05), ITS_NOTE, 0.045, 1.0, 0.0, 0.002, ITS_NOTE * 0.8)
	bump = _noise(bump, _dice(453), 1700.0, 0.012, 0.7)
	for n in int(dur / 0.075):
		var first := int((at + n * 0.075) * _rate)
		var side := lerpf(0.25, 1.0, minf(n * 0.075 / here, 1.0))
		for i in mini(bump.size(), left.size() - first):
			left[first + i] += bump[i]
			right[first + i] += bump[i] * side


## The last evening: the usual throw, taking three seconds over it.
func _build_slow_roll() -> void:
	_rate = HALF_RATE
	var rng := _dice(454)
	var left := _blank(3.1)
	var right := _blank(3.1)
	_rolled(left, right, rng, 0.0, 1.94, 0.045, 0.144, 0.25, 1.0, 1.0)
	_rolled(left, right, rng, 2.22, 0.63, 0.062, 0.09, 1.0, 0.85, 0.75)
	_store_two("catch_slow", 0.16, left, right)


## The small light on its way home, the last time: all the way back down the hall, and further off with every
## turn, until there is mostly the hall in it. (world.catch_return(5.0): three quarters of that is the hall and the
## rest is through the wall. It rolls on, hardly there, if it takes longer.)
func _build_catch_away() -> void:
	_rate = SLOW_RATE
	var rng := _dice(457)
	var b := _tone(_blank(7.6), 247.0, 0.12, 1.1, 0.0, 0.008, 392.0)
	b = _noise(b, rng, 1100.0, 0.09, 0.7, 0.0, 0.02)
	var t := 0.09
	while t < 7.4:
		var k := minf(t / (LAST_THROW * 0.75), 1.0)
		var metres := 1.0 + 56.0 * (0.45 * k + 0.55 * k * k)
		var loud := rng.randf_range(0.65, 1.0) / (1.0 + metres / 14.0) * minf(1.0, 0.3 + t * 5.0) * (1.0 - smoothstep(5.2, 7.4, t))
		var note := ITS_NOTE * rng.randf_range(0.92, 1.08)
		var bump := _tone(_blank(0.05), note, 0.045, loud, 0.0, 0.002, note * 0.8)
		bump = _noise(bump, rng, 1700.0, 0.012, loud * 0.8 * (1.0 - 0.9 * k))       # the hard edge of it goes first
		for echo: Array in [[0.0, 1.0], [0.083, 0.4 * k], [0.137, 0.35 * k], [0.211, 0.3 * k]]:
			var first := int((t + echo[0]) * _rate)
			for i in mini(bump.size(), b.size() - first):
				b[first + i] += bump[i] * echo[1]
		t += lerpf(0.062, 0.05, k)
	_store("catch_away", 0.3, b)
	_from_one_side("catch_away", true)


## And it is there, and stays there: it is set down, twice, and something closes round it that is next door.
func _build_catch_home() -> void:
	_rate = HALF_RATE
	var b := _tone(_blank(2.2), 293.7, 0.09, 1.0, 0.0, 0.002, 247.0)
	b = _tone(b, 1174.7, 0.03, 0.3, 0.0, 0.001)
	b = _tone(b, 293.7, 0.08, 0.5, 0.16, 0.002, 247.0)
	b = _hum(b, ITS_NOTE / 2.0, 1.6, 0.9, 0.22, 0.16, 0.02)
	b = _hum(b, ITS_NOTE, 1.4, 0.7, 0.26, 0.2, 0.03)
	_store("catch_home", 0.26, _far_off(b))
	_from_one_side("catch_home", true)


## A wall that has not been moved in a long time. Stone on a rail: a low grind that catches as it goes,
## and under it the weight. (A and E: there may be music.)
func _build_far_wall() -> void:
	_noise_loop("far_slide", 230.0, 620.0, 2.9, 31)
	_from_one_side("far_slide", true)
	var slide := _layer(BUS_GAME, "far_slide", FAR_SLIDE)
	_far_slide = [slide, _twin(slide, "far_slide")]
	_loop("far_body", 0.5, 1, {110: 0.9, 165: 0.6, 220: 1.0, 223: 0.5, 331: 0.6, 441: 0.35, 444: 0.25, 661: 0.15}, SLOW_RATE, 0.25)
	_far_body = _layer(BUS_GAME, "far_body", FAR_SLIDE * 0.75)
	# (the air of the hall itself, much lower, from one end only)
	streams["far_air"] = streams["air"].duplicate()
	gains["far_air"] = gains["air"]
	_from_one_side("far_air", true)
	var air := _layer(BUS_GAME, "far_air", FAR_AIR, 0.42, 0.6)
	_far_air = [air, _twin(air, "far_air")]
	_far_air[1].pitch_scale = 0.42
	_rate = HALF_RATE
	var b := _tone(_blank(0.9), 110.0, 0.8, 1.2, 0.0, 0.004, 55.0, 0.2)
	b = _tone(b, 220.0, 0.35, 0.8, 0.0, 0.003, 138.6, 0.1)
	b = _noise(b, _dice(455), 420.0, 0.3, 0.8, 0.0, 0.003, 200.0)
	_store("far_stop", 0.24, _muffled(b, 900.0))


## Its own note an octave down, and itself above that. As close as somebody walking next to you.
func _build_tall() -> void:
	_loop("tall_hum", 0.5, 1, {294: 0.3, 587: 1.0, 589: 0.3, 1175: 0.55, 1177: 0.15, 1762: 0.12, 2350: 0.04}, SLOW_RATE, 0.12)
	_from_one_side("tall_hum", true)
	_noise_loop("tall_air", 820.0, 1900.0, 2.7)
	_from_one_side("tall_air", true)
	var hum := _layer(BUS_GAME, "tall_hum", TALL_LEVEL)
	var air := _layer(BUS_GAME, "tall_air", TALL_LEVEL * 0.55)
	_tall = [hum, _twin(hum, "tall_hum"), air, _twin(air, "tall_air")]


## Their light when it leans on you, and a thinner one of the kind that looks under floors.
func _build_press() -> void:
	_loop("press_low", 0.5, 1, {155: 0.5, 233: 0.5, 310: 1.0, 311: 0.4, 465: 0.6, 620: 0.5, 621: 0.25, 930: 0.2, 1240: 0.1}, SLOW_RATE, 0.12)
	_press = [_layer(BUS_GAME, "press_low", PRESS_LEVEL), _layer(BUS_GAME, "gaze", PRESS_ROUGH, 1.0, 0.3)]
	_apply(_level["press"], "press")
	var line := _layer(BUS_GAME, "search_bar", CREEP_LEVEL, 1.5, 0.3)
	var wipe := _layer(BUS_GAME, "search_wipe", CREEP_LEVEL * 0.7, 1.35, 0.9)
	_creep = [line, _twin(line, "search_bar"), wipe, _twin(wipe, "search_wipe")]
	_creep[1].pitch_scale = 1.5
	_creep[3].pitch_scale = 1.35


func _build_sheet() -> void:
	_loop("sheet", 1.0, 1, {240: 0.35, 480: 0.8, 481: 0.3, 720: 0.5, 1201: 0.35, 1680: 0.15, 2793: 0.3, 2795: 0.2}, SLOW_RATE)
	_from_one_side("sheet", true)
	var hum := _layer(BUS_GAME, "sheet", SHEET_LEVEL)
	_sheet = [hum, _twin(hum, "sheet")]


## One of the small lights, let go: up out of the floor, past your face on one side, and away over you.
func _build_told() -> void:
	_rate = HALF_RATE
	var near := _tone(_blank(2.4), 196.0, 2.35, 1.0, 0.0, 1.0, 880.0, 2.2, 0.004)
	near = _tone(near, 392.0, 2.2, 0.35, 0.0, 1.0, 1760.0, 2.2, 0.002)
	near = _noise(near, _dice(456), 420.0, 2.1, 0.5, 0.05, 1.0, 2100.0)
	near = _tone(near, 1318.5, 0.9, 0.22, 1.05, 0.02, 0.0, 0.0, 0.004)      # as it goes by
	var far := near.duplicate()
	for i in far.size():
		# one side of you, except at the start and the end, when it is under you and over you
		far[i] *= lerpf(0.95, 0.4, sin(PI * clampf(float(i) / far.size() * 1.1, 0.0, 1.0)))
	_store_two("told", 0.2, near, far)


## Players for the music, and the room's other self. The files are fetched after this, one a frame.
func _build_music() -> void:
	for i in 3:
		_new_deck(_decks, MUSIC_LAYERS)
	for i in PIANO_RINGING + 3:
		_new_deck(_piano)
	for p in _room.slice(0, 4) + _open + [_night_warm]:
		var other := _player(BUS_BED)
		other.stream = p.stream
		other.set_meta("from", p.get_meta("from"))
		p.set_meta("tuned", other)
		p.set_meta("value", p.volume_linear / p.get_meta("gain"))
		_in_tune.append(p)
	for moment: String in MUSIC:
		for file: String in MUSIC[moment]["files"]:
			_unbuilt.append(_music_wav.bind(file))
		for after: String in ["hold", "go"]:
			if MUSIC[moment].has(after):
				_unbuilt.append(_music_wav.bind(MUSIC[moment][after]))
	_unbuilt.append(_music_wav.bind(STEP_BACK))
	_unbuilt.append(_music_wav.bind(HOME))
	for who: String in ["you", "next"]:
		_unbuilt.append(_talk_files.bind(who, TALK))
	for key: String in PIANO_KEYS:
		_unbuilt.append(_music_wav.bind("you_" + key))


## The machine that took you apart, twice round, through a loudspeaker the size of a coin.
func _build_small() -> void:
	_rate = SLOW_RATE
	var length := int(RETRAIN_PRESS * 2.0 * _rate)
	var b := PackedFloat32Array()
	b.resize(length)
	var press := _again("retrain_press")
	var feed := _again("retrain_feed")
	var bit := _again("word_cut")
	for turn in 2:
		var all := [[press, 0.0, 1.0]]
		for at: float in RETRAIN_FEED:
			all.append([feed, at * RETRAIN_PRESS, 0.45])
		for n in 5:
			all.append([bit, 0.06 + 0.058 * n, 0.5])
		for it: Array in all:
			var at := int((turn * RETRAIN_PRESS + it[1] + 0.5) * _rate)       # the seam is not under a press
			for v: float in it[0]:
				b[at % length] += v * it[2]
				at += 1
	var one := _throat()
	for i in length:
		var t := float(i) / _rate
		var beat := fposmod((t - 0.5) / RETRAIN_PRESS, 1.0)
		b[i] += one[int(roundf(277.0 * length / _rate) * i / length * 256.0) & 255] * 0.09 * smoothstep(0.08, 0.4, beat) * (0.6 + 0.4 * cos(TAU * 37.0 * t))
	# nothing below 600, not much above 3000, and turned up too far
	var low := 0.0
	var low2 := 0.0
	var soft := 1.0 - exp(-TAU * 600.0 / _rate)
	for pass_ in 2:
		for i in length:
			low += (b[i] - low) * soft
			low2 += (b[i] - low - low2) * soft
			if pass_ == 1:
				b[i] = tanh((b[i] - low - low2) * 3.0)
	_store_loop("small_update", _round(b), _rate)
	_small = _layer(BUS_CAM, "small_update", SMALL_LEVEL)
	_set_level([_small], 1.0)


func _build_hold() -> void:
	_rate = HALF_RATE
	var rng := _dice(409)
	# a rope with too much on it: it sticks, and slips, and sticks
	var b := _blank(0.12)
	var at := 0.0
	for i in 6:
		b = _tone(b, 640.0 - 45.0 * i, 0.016, 1.0 - 0.12 * i, at, 0.001)
		b = _noise(b, rng, 1500.0, 0.009, 0.8, at)
		at += 0.011 + 0.0025 * i
	_store("creak", 0.13, b)

	# gone. Your voice, very small, running out of itself; and something closes
	b = _voice(_blank(0.75), _throat(), 523.0, 0.42, 1.0, 0.0, 0.004, 185.0, 0.4, 0.12)
	b = _noise(b, rng, 2100.0, 0.4, 0.25, 0.0, 0.02, 500.0, 43.0)
	b = _noise(b, rng, 1400.0, 0.012, 2.0, 0.47)
	b = _tone(b, 208.0, 0.1, 0.7, 0.47, 0.002, 110.0, 0.04)
	_store("word_lost", 0.3, b)

	# still yours. It goes down slowly, whole, and is put away under the floor
	b = _voice(_blank(1.5), _throat(), 392.0, 0.95, 0.55, 0.0, 0.05, 262.0, 0.7, 0.1)
	b = _tone(b, 523.0, 0.7, 0.35, 0.0, 0.04, 262.0, 0.6)
	b = _tone(b, 262.0, 0.7, 0.9, 0.66, 0.02)
	b = _tone(b, 165.0, 0.14, 0.7, 0.66, 0.004, 110.0, 0.05)
	_store("word_kept", 0.22, _muffled(b, 1500.0))


func _build_reach() -> void:
	_rate = HALF_RATE
	var rng := _dice(416)
	# snatching a hand back
	var b := _tone(_blank(0.2), 1150.0, 0.13, 1.0, 0.0, 0.002, 300.0)
	b = _noise(b, rng, 2600.0, 0.09, 0.8, 0.0, 0.002, 600.0)
	b = _tone(b, 260.0, 0.07, 0.8, 0.09, 0.002, 150.0)
	_store("reach_snap", 0.26, b)
	# it gives: a tenth of a second where nothing happens, then a door too heavy to be there,
	# and the size of what is behind it
	b = _noise(_blank(2.2), rng, 2400.0, 0.006, 0.5)
	b = _tone(b, 260.0, 0.9, 1.5, 0.11, 0.002, 49.0, 0.12)
	b = _tone(b, 523.0, 0.3, 0.7, 0.11, 0.002, 207.0, 0.08)
	b = _noise(b, rng, 1300.0, 0.05, 1.8, 0.11)
	b = _noise(b, rng, 480.0, 0.35, 1.0, 0.11)
	b = _noise(b, rng, 2600.0, 1.9, 0.4, 0.16, 0.05, 260.0)
	b = _voice(b, _throat(), 262.0, 1.7, 0.22, 0.2, 0.3, 131.0, 1.5)
	_store("break_in", 0.57, _driven(b, 1.5))

	# close behind you, very quietly
	b = _noise(_blank(0.9), rng, 620.0, 0.85, 1.0, 0.0, 0.3, 430.0)
	b = _noise(b, rng, 1650.0, 0.75, 0.5, 0.05, 0.25, 1200.0)
	_store_sided("breath", 0.17, b)


## Past the walls. All of it through several rooms: no edges, and a long way to die away.
func _build_far_moves() -> void:
	_rate = SLOW_RATE
	var rng := _dice(417)
	var b := _noise(_blank(3.2), rng, 330.0, 1.7, 1.0, 0.0, 0.7, 240.0, 6.0)
	b = _tone(b, 212.0, 1.4, 0.18, 0.2, 0.6, 181.0)
	b = _tone(b, 190.0, 0.3, 0.9, 1.72, 0.01, 110.0)
	_store_sided("far_shift", 0.2, _far_off(b))
	b = _blank(2.8)
	for hit: Array in [[0.0, 1.0], [0.37, 0.35]]:
		for mode: Array in [[163.0, 0.6], [231.0, 1.0], [389.0, 0.4], [517.0, 0.2]]:
			b = _tone(b, mode[0], 0.9, mode[1] * hit[1], hit[0], 0.004, mode[0] * 0.97)
	_store_sided("far_settle", 0.22, _far_off(b))

func _build_far_steps() -> void:
	_rate = SLOW_RATE
	var rng := _dice(419)
	# someone walking, unevenly. One step fewer than you expect
	var b := _blank(3.4)
	for step: Array in [[0.0, 0.7], [0.71, 1.0], [1.36, 0.8]]:
		b = _tone(b, 230.0, 0.12, step[1], step[0], 0.004, 135.0)
		b = _noise(b, rng, 520.0, 0.07, step[1] * 0.8, step[0])
	_store_sided("far_steps", 0.21, _far_off(b))
	b = _tone(_blank(3.6), 236.0, 2.6, 1.0, 0.0, 0.9, 187.0, 2.2)
	b = _tone(b, 251.0, 2.5, 0.8, 0.05, 1.0, 191.0, 2.2)
	b = _tone(b, 487.0, 2.2, 0.35, 0.1, 1.1, 402.0, 2.0)
	_store_sided("far_groan", 0.17, _far_off(b))

func _build_far_voices() -> void:
	_rate = SLOW_RATE
	# it might have been a voice
	var b := _voice(_blank(2.8), _throat(), 233.0, 0.75, 1.0, 0.0, 0.16, 262.0, 0.25)
	b = _voice(b, _throat(), 255.0, 0.9, 0.7, 0.62, 0.1, 208.0, 0.7)
	_store_sided("far_voice", 0.18, _far_off(b))


## Mixes one gliding note in the voice's own shape into buf. Like _tone(), with a slight waver.
func _voice(buf: PackedFloat32Array, one: PackedFloat32Array, freq: float, dur: float, vol: float, delay: float,
		attack: float, to: float, slide: float = 0.0, end: float = 0.01) -> PackedFloat32Array:
	var first := int(delay * _rate)
	var count := mini(int(dur * _rate), buf.size() - first)
	var rise := maxi(1, int(attack * _rate))
	var rise_step := vol / rise
	var fall := pow(end, 1.0 / maxi(1, count - rise))
	var sliding := int(slide * _rate) if slide > 0.0 else count
	var step := freq * 256.0 / _rate
	var glide := pow(to / freq, 1.0 / sliding)
	var env := 0.0
	var phase := 0.0
	for i in count:
		buf[first + i] += one[int(phase) & 255] * env
		phase += step * (1.0 + 0.012 * sin(i * 34.0 / _rate))
		if i < sliding:
			step *= glide
		if i < rise:
			env += rise_step
		else:
			env *= fall
	return buf


## Pushes a sound into itself: louder for the same peak, and low notes grow overtones that small
## speakers can play.
func _driven(buf: PackedFloat32Array, drive: float) -> PackedFloat32Array:
	for i in buf.size():
		buf[i] = tanh(buf[i] * drive)
	return buf


## Several rooms away: the top taken off, and echoes that feed each other until they are gone.
func _far_off(buf: PackedFloat32Array) -> PackedFloat32Array:
	var a := int(0.083 * _rate)
	var b := int(0.127 * _rate)
	var c := int(0.211 * _rate)
	var soft := 1.0 - exp(-TAU * 620.0 / _rate)
	var y1 := 0.0
	var y2 := 0.0
	for i in buf.size():
		var x := buf[i]
		if i >= c:
			x += buf[i - a] * 0.3 + buf[i - b] * 0.27 + buf[i - c] * 0.25
		y1 += (x - y1) * soft
		y2 += (y1 - y2) * soft
		buf[i] = y2
	var fade := mini(int(0.4 * _rate), buf.size())
	for i in fade:
		buf[buf.size() - 1 - i] *= float(i) / fade
	return buf


## Small real things, heard by a bad microphone on the far side of the room.
func _build_room_sounds() -> void:
	_rate = HALF_RATE
	var rng := _dice(418)
	for i in 3:
		var k := _noise(_blank(0.16), rng, 2100.0 + 300.0 * i, 0.016, 1.0)
		k = _tone(k, 310.0 + 45.0 * i, 0.03, 0.2, 0.0, 0.001)
		k = _noise(k, rng, 2600.0, 0.012, 0.45, 0.062 + 0.012 * i)      # the key coming back up
		_store("cam_key%d" % i, 0.22, _far_mic(k))

	# a pen: the button going down, and coming back up lighter
	var b := _noise(_blank(0.3), rng, 2900.0, 0.009, 1.0)
	b = _tone(b, 2150.0, 0.014, 0.4, 0.0, 0.001)
	b = _noise(b, rng, 3400.0, 0.007, 0.7, 0.135)
	b = _tone(b, 2600.0, 0.012, 0.3, 0.135, 0.001)
	_store("cam_pen", 0.2, _far_mic(b))

	# one step on a hard floor: heel, then sole
	b = _footstep(_blank(0.4), rng, 0.0, 1.0)
	_store("cam_step", 0.24, _far_mic(b))

	# shifting weight: a coat moving, and two feet settling, neither really lifted
	b = _noise(_blank(0.9), rng, 1500.0, 0.6, 0.3, 0.0, 0.22, 900.0)
	b = _footstep(b, rng, 0.2, 0.55)
	b = _footstep(b, rng, 0.55, 0.4)
	_store("cam_shift", 0.18, _far_mic(b))

	# some instrument, satisfied
	b = _tone(_blank(0.3), 1865.0, 0.13, 1.0, 0.0, 0.006, 0.0, 0.0, 0.35)
	b = _tone(b, 1865.0, 0.03, 0.35, 0.13, 0.001)
	_store("cam_beep", 0.1, _far_mic(b))

	# a chair: a creak is a joint slipping and catching, faster then slower, then the weight lands
	b = _blank(0.95)
	var t := 0.0
	while t < 0.5:
		var bend := sin(t / 0.5 * PI)
		var loud := 0.25 + 0.5 * bend
		b = _tone(b, 520.0 + 160.0 * bend, 0.03, loud, t, 0.001)
		b = _tone(b, 1240.0 + 300.0 * bend, 0.015, loud * 0.5, t, 0.001)
		t += lerpf(0.021, 0.0095, bend) * rng.randf_range(0.9, 1.1)
	b = _noise(b, rng, 260.0, 0.22, 1.6, 0.58, 0.006)
	_store("cam_chair", 0.2, _far_mic(b))


func _footstep(buf: PackedFloat32Array, rng: RandomNumberGenerator, at: float, vol: float) -> PackedFloat32Array:
	buf = _tone(buf, 210.0, 0.07, vol, at, 0.002, 120.0)
	buf = _noise(buf, rng, 700.0, 0.03, vol * 1.1, at)
	buf = _noise(buf, rng, 1700.0, 0.045, vol * 0.4, at + 0.085, 0.008)
	return buf


## A few early reflections off close walls, then a top end that gives up at about 3 kHz.
func _far_mic(buf: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(buf.size())
	var far := int(0.0341 * _rate)
	var dry := PackedFloat32Array()
	dry.resize(far)
	dry.append_array(buf)                                 # silence before it, so every wall can look back
	var a := far - int(0.0083 * _rate)
	var b := far - int(0.0137 * _rate)
	var c := far - int(0.0219 * _rate)
	var soft := 1.0 - exp(-TAU * 3000.0 / _rate)
	var y1 := 0.0
	var y2 := 0.0
	for i in out.size():
		y1 += (dry[i + far] + dry[i + a] * 0.5 + dry[i + b] * 0.38 + dry[i + c] * 0.3 + dry[i] * 0.2 - y1) * soft
		y2 += (y1 - y2) * soft
		out[i] = y2
	return out


func _blank(seconds: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(seconds * _rate))
	return buf


## Mixes one enveloped sine into buf: linear attack, exponential decay. With `to`, the pitch
## glides there over `slide` seconds (0 = the whole note) and then holds. `end` is how far it
## has decayed when it stops: near 1 is a flat tone cut off.
func _tone(buf: PackedFloat32Array, freq: float, dur: float, vol: float, delay: float = 0.0,
		attack: float = 0.01, to: float = 0.0, slide: float = 0.0,
		end: float = DECAY_FLOOR) -> PackedFloat32Array:
	var first := int(delay * _rate)
	var count := mini(int(dur * _rate), buf.size() - first)
	var rise := maxi(1, int(attack * _rate))
	var rise_step := vol / rise
	var fall := pow(end, 1.0 / maxi(1, count - rise))
	var step := TAU * freq / _rate
	var sliding := int(slide * _rate) if slide > 0.0 else count
	var glide := pow(to / freq, 1.0 / sliding) if to > 0.0 else 1.0
	var env := 0.0
	var phase := 0.0
	for i in range(first, first + count):
		buf[i] += sin(phase) * env
		phase += step
		if sliding > 0:
			step *= glide
			sliding -= 1
		if rise > 0:
			env += rise_step
			rise -= 1
		else:
			env *= fall
	return buf


## A band-limited square: odd harmonics only, up to where hearing gives out.
func _square(buf: PackedFloat32Array, freq: float, dur: float, vol: float, delay: float,
		attack: float) -> PackedFloat32Array:
	var h := 1
	while h <= 15 and freq * h < 16000.0:
		buf = _tone(buf, freq * h, dur, vol * 4.0 / (PI * h), delay, attack)
		h += 2
	return buf


## Mixes a burst of band-passed noise (Q = 1) into buf. With `to`, the band sweeps there.
## `grit` chops it that many times a second, which turns a hiss into a scrape.
func _noise(buf: PackedFloat32Array, rng: RandomNumberGenerator, freq: float, dur: float, vol: float,
		delay: float = 0.0, attack: float = 0.0, to: float = 0.0, grit: float = 0.0) -> PackedFloat32Array:
	var first := int(delay * _rate)
	var count := mini(int(dur * _rate), buf.size() - first)
	var rise := int(attack * _rate)
	var rise_step := vol / maxi(1, rise)
	var env := 0.0 if rise > 0 else vol
	var fall := pow(DECAY_FLOOR, 1.0 / maxi(1, count - rise))
	var chop := int(_rate / grit) if grit > 0.0 else 0
	var b0 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in count:
		if i % 64 == 0 and (i == 0 or to > 0.0):
			var f := freq * pow(to / freq, float(i) / count) if to > 0.0 else freq
			var w := TAU * f / _rate
			var alpha := sin(w) / 2.0
			b0 = alpha / (1.0 + alpha)
			a1 = -2.0 * cos(w) / (1.0 + alpha)
			a2 = (1.0 - alpha) / (1.0 + alpha)
		var x := rng.randf() * 2.0 - 1.0
		var y := b0 * (x - x2) - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		if chop == 0 or i % chop < chop / 2:
			buf[first + i] += y * env
		else:
			buf[first + i] += y * env * 0.25
		if rise > 0:
			env += rise_step
			rise -= 1
		else:
			env *= fall
	return buf


## Stores a sound twice, as key_l and key_r, coming from either side.
func _store_sided(key: String, loud: float, buf: PackedFloat32Array) -> void:
	_store(key + "_l", loud, buf)
	streams[key + "_r"] = streams[key + "_l"].duplicate()
	gains[key + "_r"] = gains[key + "_l"]
	_from_one_side(key + "_l", true)
	_from_one_side(key + "_r", false)


## Stores a stereo sound from two equally long buffers. The left must be the louder.
func _store_two(key: String, loud: float, left: PackedFloat32Array, right: PackedFloat32Array) -> void:
	_store(key, loud, left)
	var wav: AudioStreamWAV = streams[key]
	var top := 0.000001
	for v in left:
		top = maxf(top, absf(v))
	var scale := PEAK * 32767.0 / top
	var mono := wav.data
	var data := PackedByteArray()
	data.resize(mono.size() * 2)
	for i in right.size():
		data.encode_s16(i * 4, mono.decode_s16(i * 2))
		data.encode_s16(i * 4 + 2, int(clampf(right[i] * scale, -32767.0, 32767.0)))
	wav.stereo = true
	wav.data = data


## Turns a stored mono sound into a stereo one: the ear on the far side hears it later and
## softer. Part of the recording, so no panning is needed when it plays.
func _from_one_side(key: String, left: bool) -> void:
	var wav: AudioStreamWAV = streams[key]
	var mono := wav.data
	var late := int(0.0006 * wav.mix_rate) * 2
	var near := 0 if left else 2
	# in a loop, what comes before the start is the end
	var round := (wav.loop_end - wav.loop_begin) * 2 if wav.loop_mode != AudioStreamWAV.LOOP_DISABLED else 0
	var data := PackedByteArray()
	data.resize(mono.size() * 2)
	for at in range(0, mono.size(), 2):
		if at >= late or round > 0:
			var from := at - late if at >= late else at - late + round
			data.encode_s16(at * 2 + 2 - near, int(mono.decode_s16(from) * 0.35))
		data.encode_s16(at * 2 + near, mono.decode_s16(at))
	wav.stereo = true
	wav.data = data


## Stores buf as 16-bit PCM, scaled to PEAK, with the gain that plays it at a peak of `loud`
## (0 = at the level it came in).
func _store(key: String, loud: float, buf: PackedFloat32Array, rate: int = _rate) -> void:
	var top := 0.000001
	for v in buf:
		if v > top:
			top = v
		elif -v > top:
			top = -v
	var scale := PEAK * 32767.0 / top
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	var at := 0
	for v in buf:
		data.encode_s16(at, int(v * scale))
		at += 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	streams[key] = wav
	gains[key] = (loud if loud > 0.0 else top) / PEAK
