extends "res://scripts/story_0413.gd"
## DEPRECATED: from the first night to the two endings. Chapters 1 and 2 are in story_0413.gd.
##
## The script is story/SCRIPT_V2_DRAFT.md, and it was here first: a scene does what it says there. Its words are in
## story/v2_script.txt, by number, and none of them are in this file. Seconds are from the script, or from
## music/scene/cues.md where the music was written to a moment.
##
## One function per scene. They run into each other; where there is a cut, the scene it lands in makes it.

const LEFT_AT := Vector2(-1.5, -59.5)       # in your square: where next door leaves its light on the first night
const MIDDLE := Vector2(0.0, -59.4)         # the exact middle of your square
const AT_THE_WALL := Vector2(-8.2, -64.0)
const FACING_WALL := PI / 2.0
const BY_THEIR_SCREEN := Vector2(7.2, -65.6)
const EDGE_Z := -107.0                      # where the black begins, until far_way() says otherwise
const LONG_WAY := 60.0                      # from the far wall to the black, on the last morning
const NOBODY_CAME := 60.0                   # waiting for you to walk or look somewhere: then it goes on without you
const FORGETTING_MUSIC := true              # music in scene 7. The owner wants it. Off, to compare: the scene is whole without it
const NIGHT_MUSIC := 20.0                   # the cut to the first morning falls this far into it
## In the walk out, when next door's half of the tune is not playing: seconds into the round.
const TUNE_RESTS := [[5.3, 10.5], [15.8, 21.1], [26.3, 31.6], [36.9, 42.1]]
const TUNE_WAIT := 1.5                      # a line waits for one of those this long at most

## What you can tell next door again in scene 9: which box, what you say, what it says.
const TELL_AGAIN := [[3, "291.4", "291.5"], [6, "291.6", "291.7"], [10, "291.8", "291.9"]]
## And what it can read to you, in this order: which box, what it reads, what you say.
const READ_FIRST := [[3, "292.5", "292.7"], [4, "292.6", "292.7"], [6, "292.8", "292.10"], [1, "292.9", "292.10"]]
## STAY. The first thing you say out loud, by box: out loud, and small.
const OUT_FIRST := {3: ["341.1a", "341.1c"], 4: ["341.2a", "341.2c"], 2: ["341.3a", "341.3c"], 1: ["341.4a", "341.4c"], 0: ["341.5a", "341.5c"]}
## And the six things it once said to you that come up round it, in the order they go. If it forgot, and if you did:
## then only what it has said since you woke up.
const ROUND_IT := {false: ["210.2", "220.9", "220.12", "250.1", "271.3", "240.7"],
	true: ["282.3", "292.1", "292.3", "292.4", "320.13", "343.5"]}
# The endings, in seconds.
const FIRST_YES := 6.0                      # STAY: you do not say yes. Then it goes on
const WHO_IS_THAT := 8.0                    # nor ask who it is. Then it tells you
const LAST_HELD := 5.0                      # "Us." while you hold E,
const LAST_NOT := 2.0                       # and if you do not
const IT_COMES := 5.0                       # the yellow light waits for you to turn this long, and then it comes to you
const THE_WORD := 3.0                       # and you see the word this long,
const SPINNING := 4.0                       # which can take this much longer if you keep turning
const HOME_NOTE := false                    # the missing note, as the light becomes the word. Ready, and off: the owner has to choose it
const LIGHT_WAITS := 25.0                   # LEAVE: at the edge, for you to send it back. Then it goes by itself
const UNDER_GOES := 2.0                     # LEAVE: the lights under the floor, once you are through the opening
const STOPS_AT := 1.75                      # this far from the edge you come to a stop, as in way_open() in world_more.gd
const LIGHT_HOME := 5.0                     # how long it takes, the whole way back
const CALL := 8.0                           # each time you ask if it is there

static var seen := {}            # the locked scenes you have seen to the end since the game was opened

var ending := ""                 # "stay" or "leave"
var locked := ""                 # the scene that is going on by itself, or ""
var locked_no := 0               # goes up with each one, so that a key held since before it does not count
var refusals := 0                # how often next door came back to you
var _skip := false
var _rolling := false            # its light is on its way to you
var _sent_at := 0.0
var _return_for := 1.4
var _offer_up := false           # a word is on the wall, and yours to give
var _way_light := false          # on the way out: its light lies at the edge, and E sends it back
var _way_out := false            # you are on your way to it,
var _way_shut := false           # you come to a stop where its light lies,
var _was_z := 0.0
var _is_home := false            # and it is back with next door
var _sent_early := false         # and you pressed E there before next door had said everything: it counts
var _rooms_there := false        # you see the two rooms behind you
var rooms_yaw := 0.0             # outside: which way its room is
var _hanging := 0.0              # how much is left of the words they are taking
var _hang_n := 0                 # how many there are, 0 for none
var _hang_for := 8.0             # how long all their letters take
var _hang_held := 0.0            # and while you hold on. 0: then they stay
var _key3_is := -1               # the one line with only key 3: 0 it is up, 1 you pressed it, -1 it is gone
var _who := 0                    # what you asked the wall when you did not know it: `who are you`, or `i think i know you`
var _you_said_hello := false     # last night, when next door asked if it minded
var _scene_from := 0.0
var _creep_from := -1.0
var _tall := false               # next door itself is in your hall
var _tall_was := Vector3.ZERO
var _tall_speed := 0.0
var _wall_open := 0.0
var _read_to := 0                # how far they have got in `said`
var _read_end := 0
var _light_notes := false        # each new light is a note of the piano
var _lights := 0
var _walked := 0                 # how many of next door's lines on the way out have begun


# ------------------------------------------------------------------ the order of things

func _later_chapters(at: int) -> void:
	_second_half = true
	if at <= AT_V2:
		await _s1_gone()
	if at <= AT_V2 + 1:
		await _s2_catch()
	if at <= AT_V2 + 2:
		await _s3_screen()
	if at <= AT_US:
		await _s4_us()
	if at <= AT_GOOD_NIGHT:
		await _s5_night()
	if at <= AT_WHICH_ONE:
		await _s6_which()
	if at <= AT_MID_WORD + 1:
		await _s7_mid_word()
	if at <= AT_EVERYONE + 1:
		await _s8_everyone()
	if at <= AT_AGAIN + 1:
		if forgot:
			await _s9_you_forgot()
		else:
			await _s9_it_forgot()
	if at <= AT_COMES_BACK + 1:
		await _s10_comes_back()
	if at <= AT_STILL_THERE:
		await _s11_still_there()
	if at <= AT_EVENING + 1:
		await _s12_evening()
	if at <= AT_FIRST + 1:
		await _s13_first()
	if ending == "stay":
		if at <= AT_STAY + 1:
			await _stay_read()
		if at <= AT_ARE_YOU_THERE + 1:
			await _stay_are_you_there()
		await _stay_first_word()
	else:
		if at <= AT_LEAVE:
			await _leave_go()
		await _leave_behind()


# ------------------------------------------------------------------ what the scenes are made of

func _process(delta: float) -> void:
	super(delta)
	if not _second_half:
		return
	_hanging_frame(delta)
	_tall_frame(delta)
	_soft_stop()
	if _creep_from >= 0.0:
		sfx.creep(clampf((clock - _creep_from) / 8.0, 0.0, 1.0))
	if _light_notes:
		var n: int = world.outside_lights() if scene == "behind you" else world.get_gaze_count()
		if n > _lights and not (world.gaze_on and scene != "behind you"):     # those are counted already
			sfx.blip("light")
		_lights = n


func use() -> void:
	if not _second_half:
		super()
		return
	if locked != "":
		return
	if _awaiting_answer and world.near_pedestal() >= 0:
		_answer = world.near_pedestal()
	elif _can_give():
		_offer_up = false
	elif _way_light and _at_the_edge():
		_way_light = false
	elif _way_out and _at_the_edge():
		if not _sent_early:
			_sent_early = true
			hud.hint("")
			_now("you press E, and it waits for the end of the line")
	elif not _no_return and world.near_catch() and _catch_out:
		_send_it_back()


## You are at the wall, and turned to it: the word is right there.
func _can_give() -> bool:
	return _offer_up and (world.offer_aim() or _by_the_wall() and absf(angle_difference(player.yaw, FACING_WALL)) < 0.5)


## The small lab in scene 11: the mouse turns their camera.
func in_picture() -> bool:
	return locked == "still there"


## One frame. Everything that was going on is over, and what comes after starts from nothing. What the world shows
## then is up to whoever cuts, in this same frame. to: "black", or "" for the picture itself.
func _cut(to: String = "") -> void:
	moment.emit("cut" if to == "" else "cut to " + to)     # first: the picture that is up is still the last one before it
	_shift_gen += 1
	_queue.clear()
	_replying = false
	_awaiting_answer = false
	_offer_up = false
	_rolling = false
	_creep_from = -1.0
	_hang_n = 0
	_hang_held = 0.0
	_key3_is = -1
	_way_light = false
	_way_out = false
	_light_notes = false
	_word_state = ""
	_stop_voice()
	sfx.cut()
	hud.cut(to)


## A scene that goes on by itself.
func _lock(what: String) -> void:
	locked = what
	locked_no += 1
	_skip = false
	_awaiting_answer = false
	_queue.clear()
	hud.hint("")


func _unlock() -> void:
	seen[locked] = true
	locked = ""
	_skip = false


func can_skip() -> bool:
	return locked != "" and seen.get(locked, false)


## Space was held for a second. Only for something you have seen before.
func skip() -> void:
	if can_skip() and not _skip:
		_skip = true
		moment.emit("skipped " + locked)


## steps: [[second, what happens then], ...]. Nothing waits for anything else: each one starts on time.
## False if you skipped it. The cut after it puts everything right either way.
func _play(steps: Array, seconds: float) -> bool:
	var t0 := clock
	for step: Array in steps:
		while clock - t0 < step[0] and not _skip:
			await get_tree().process_frame
		if _skip:
			return false
		step[1].call()
	while clock - t0 < seconds and not _skip:
		await get_tree().process_frame
	return not _skip


func _till(at: float) -> void:
	while clock < at:
		await get_tree().process_frame


## For the log: what happens now, and how far into its scene that is.
func _now(what: String) -> void:
	moment.emit("%s, %.1f s" % [what, clock - _scene_from])


func _begin(what: String) -> void:
	scene = what
	_scene_from = clock


## In the two endings the music sinks just before next door's note: note_soon(), half a second earlier.
func _note_in_music(kind: String) -> void:
	sfx.next_note(kind)
	_now("next door's note, %.2f s after the music" % (clock - _music_from))


## One line, low on the screen, and only key 3 does anything. False: you did not press it in that time.
func _key3(id: String, limit: float) -> bool:
	_mark(id)
	sfx.blip("choice")
	_key3_is = 0
	_key3_up(_whole(id), limit)
	_now("the line `%s`" % _whole(id))
	while _key3_is == 0 and not _skip:
		await get_tree().process_frame
	if _skip:
		_key3_is = -1
		hud.cancel_choice()
		return false
	if _key3_is > 0:
		sfx.blip("pick")
		sfx.blip("sink")
	_now("you press 3: `%s`" % _whole(id) if _key3_is > 0 else "you press nothing")
	return _key3_is > 0


func _key3_up(text: String, limit: float) -> void:
	var gen := _shift_gen
	var pressed: bool = await hud.one_key(text, limit)
	if gen == _shift_gen:
		_key3_is = 1 if pressed else -1


## Until something is so, or you have not done it for that long. True if it is so.
func _until_or(condition: Callable, seconds: float = NOBODY_CAME) -> bool:
	var give_up := clock + seconds
	while not condition.call():
		if clock > give_up:
			return false
		await get_tree().process_frame
	return true


func _by_the_wall() -> bool:
	return player.position.x < -8.0 and absf(player.position.z + 64.0) < 4.5


## Where what next door says is read, and heard: "wall", "tall", "stands", "way" or "near". On the way out it is behind you.
func _it_speaks_from(where: String) -> void:
	world.words_from(where)
	sfx.next_from({"way": PI, "near": rooms_yaw}.get(where, NAN))


func _free() -> void:
	player.can_look = true
	player.can_move = true


func _at3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


# ---- the small light

## It comes out from under the wall and rolls to there. how: "" too far and back, "far" much too far, "exact" like a
## machine, "back" white, and yellow by the time it gets to you.
func _throw(to: Vector2, seconds: float = 2.4, how: String = "") -> void:
	var gen := _shift_gen
	to = _clear_spot(to)
	_rolling = true
	_no_return = false
	_return_for = 1.4
	sfx.blip({"exact": "catch_exact", "back": "catch_back"}.get(how, "catch_slow" if seconds > 2.9 and how == "" else "catch_roll"))
	await world.catch_roll(_at3(to), seconds, how)
	if gen != _shift_gen:
		return
	sfx.blip("catch_stop" if how == "exact" else "catch_rest")
	_rolling = false
	_catch_out = true


func _send_it_back() -> void:
	_catch_out = false
	_sent_at = clock
	world.catch_return(_return_for)
	sfx.blip("catch_send" if _return_for < 2.9 else "catch_slow")
	hud.hint("")


## Until you have sent it back. If you do not, the hint comes again, and in the end it goes by itself.
func _sent_back(hint_id: String = "220.2") -> void:
	var from := clock
	var told_you := false
	while _rolling or _catch_out:
		if not _rolling and clock - from > 15.0 and not told_you:
			told_you = true
			hud.hint(T(hint_id), 12.0)
		if not _rolling and clock - from > NOBODY_CAME:
			_send_it_back()
		await get_tree().process_frame


## A word is on the wall. It stays there until you have given it; after two minutes it goes by itself.
func _given(hint_after: float) -> void:
	_offer_up = true
	var from := clock
	var told_you := false
	while _offer_up and clock - from < 120.0:
		if not told_you and clock - from >= hint_after:
			told_you = true
			hud.hint(T("240.5"), 120.0)
		await get_tree().process_frame
	_offer_up = false
	hud.hint("")
	sfx.blip("send_go")
	world.offer_go(3.0)
	await wait(3.0)                              # and nothing else moves
	sfx.blip("send_land")


# ---- words they are taking

func _hang_up(words: PackedStringArray, letters_take: float) -> void:
	world.hold_words(words)
	_hang_n = words.size()
	_hang_for = letters_take
	_hanging = 1.0


## While you hold E, the letters stay. The very last ones only go more slowly.
func _hanging_frame(delta: float) -> void:
	if _hang_n == 0:
		return
	var held := holding and _hanging > 0.0
	_grip = minf(1.0, _grip + delta / 0.7) if held else 0.0
	hud.hold(_grip)
	_hold_sound(_grip)
	if not held:
		_hanging = maxf(0.0, _hanging - delta / _hang_for)
	elif _hang_held > 0.0:
		_hanging = maxf(0.0, _hanging - delta / _hang_held)
	if _hang_held > 0.0:
		world.word_thin(_hanging)
		return
	for i in _hang_n:
		world.hold_word_set(i, _hanging)


# ---- next door itself

## Its sound goes with it: -1 at the wall it comes out of, 0 beside you, 1 at the edge, 2 gone.
func _tall_frame(delta: float) -> void:
	if not _tall or delta <= 0.0:
		return
	var p: Vector3 = world.tall_position()
	_tall_speed = lerpf(_tall_speed, Vector2(p.x - _tall_was.x, p.z - _tall_was.z).length() / delta, 0.2)
	_tall_was = p
	var here := player.position.z
	var at := clampf((here - p.z) / (here - EDGE_Z), 0.0, 1.0)
	if p.x < -5.0:
		at = -clampf((-5.0 - p.x) / 6.0, 0.0, 1.0)
	elif p.z < EDGE_Z:
		at = 1.0 + clampf((EDGE_Z - p.z) / 60.0, 0.0, 1.0)
	sfx.tall(at, _tall_speed > 0.8)


# ------------------------------------------------------------------ how the hall is

## At night. The only light is next door's, along the foot of its wall.
func _night_hall(seconds: float = 1.6) -> void:
	phase = ""
	_shift_on = false
	_flags_on = false                            # nobody counts any more
	flags = 0
	_show_flags()
	_nobody_looks(seconds)
	world.answers(false)
	world.square_only(false)
	world.set_pedestals(false)
	world.set_sign("")
	world.set_door(false)
	sfx.door_tone(0.0, 1.0)
	world.set_work_area(true)
	world.set_trade(true)
	world.set_neighbour(true)
	world.set_night(true, seconds)
	sfx.night(true)
	sfx.tension(0.0)
	sfx.dread(0.0, 2.0)
	world.wall_line(1.0, 2.0 if seconds > 0.0 else 0.0)
	_it_speaks_from("wall")
	_my_screen()


func _my_screen() -> void:
	trace_on = true
	hud.set_chrome(true, 0.0)
	hud.trace_head("ckpt-%d" % number)
	hud.set_status(_status())


func _nobody_looks(seconds: float) -> void:
	world.gaze_press(0.0, seconds)
	world.gaze_rooms(false, seconds)
	sfx.press(0.0, seconds)
	if _gaze_state != "away" or seconds <= 0.0:
		_gaze_state = "away"
		world.gaze("away", seconds)
		sfx.gaze("away", seconds)
	hud.set_watch(0.0, seconds)
	world.neighbour_watch(0.0, seconds)
	sfx.next_door_watch(0.0, seconds)
	_where_are_they("")


## By day, with nobody looking. All of it in this frame.
func _day_hall() -> void:
	phase = ""
	_flags_on = false
	_show_flags()
	world.hall_whole()
	world.hold_words_clear(0.0)
	world.set_glitch(0.0)
	hud.set_glitch(0.0)
	_nobody_looks(0.0)
	world.answers(false)
	world.square_only(false)
	world.set_door(false)
	world.set_work_area(true)
	world.set_trade(true)
	world.set_neighbour(true)
	world.neighbour_lies(false, 0.0)
	world.set_night(false, 0.0)
	sfx.night(false)
	world.wall_line(0.0, 0.0)
	_sheet(false, PackedStringArray(), 0.0)
	_it_speaks_from("wall")
	hud.hold(0.0)


## White, all at once, and their light is on both of you. The two mornings begin like this.
func _white_hall() -> void:
	_day_hall()
	world.gaze("both", 0.0)
	sfx.blip("morning")
	sfx.silence(false, 0.6)
	sfx.gaze("both", 0.0)
	_gaze_state = "both"
	hud.set_watch(1.0, 0.0)
	_where_are_they("both")
	_my_screen()


# ------------------------------------------------------------------ 1. They are gone

func _s1_gone() -> void:
	scene = "gone"
	_night_hall()
	_free()
	await wait(1.5)
	await _talk(-1, ["210.1", 0.6, "210.2"])
	await _until_or(_by_the_wall)
	# what you did with the last one in chapter 2
	var to_it := "210.3"
	match picked.get(8, 2):
		0:
			to_it = "210.4" if _reached else "210.5"
		1:
			to_it = "210.6"
	_it_answered(8, "210.3")
	await _talk(-1, [0.4, to_it, "210.7", 0.6, "210.8", 0.6])


# ------------------------------------------------------------------ 2. Catch

func _s2_catch() -> void:
	scene = "catch"
	_music("catch")
	await _throw(Vector2(-2.0, -59.5))
	await nb("220.1")
	hud.hint(T("220.2"), 12.0)
	await _sent_back()
	await wait(1.6)

	_throw(Vector2(4.0, -61.0), 2.2)
	if _reached:
		await _talk(-1, [1.2, "220.3"])
		await _tell_it(["220.4a", "220.4b"])
		await nb("220.5")
	else:
		await _talk(-1, [1.2, "220.6"])
		await _tell_it(["220.7a", "220.7b"])
		await nb("220.8")
	await _sent_back()
	await wait(1.2)

	_throw(Vector2(-4.0, -57.5), 3.4, "far")
	await _talk(-1, [2.0, "220.9"])
	await _sent_back()
	await wait(1.2)

	_throw(Vector2(5.5, -57.0), 1.9)
	await _talk(-1, [0.8, "220.10", 0.4, "220.11", "220.12"])
	await _sent_back()
	await wait(1.2)

	# This one is still out when the hum starts.
	await _throw(Vector2(-4.5, -60.0), 1.7)
	_no_return = true
	await _slow_bar()
	_no_return = false
	await _talk(-1, [0.8, "220.14"])
	await _tell_it(["220.15"])
	await wait(0.6)


## The machine's round. If you do not hide the small light, it stops on it for three seconds, and goes on. That is all.
func _slow_bar() -> void:
	_music_stop(1.5)
	sfx.sweep(4.0 + 9.0)
	await wait(1.0)
	nb("220.13", 3.0)
	await wait(3.0)
	world.sweep(9.0)
	var stopped := false
	var t := 0.0
	while t < 9.3:
		await get_tree().process_frame
		t += get_process_delta_time()
		if not stopped and world.sweep_on_catch() and not world.near_catch():
			stopped = true
			moment.emit("the bar stops on the light")
			world.sweep_hold(true)
			sfx.blip("sweep_stop")
			await wait(3.0)
			world.sweep_hold(false)
			sfx.blip("sweep_go")


# ------------------------------------------------------------------ 3. Their screen

func _s3_screen() -> void:
	scene = "sheet"
	_sheet(true, PackedStringArray([T("230.2"), T("230.3")]))
	await wait(0.8)
	await nb("230.1")
	await _until_or(func() -> bool: return world.sheet_near())
	world.sheet_open(true)
	_mark("230.2")
	await wait(1.8)
	_mark("230.3")
	await wait(3.4)                              # to read it
	hud.reply_low(true)                          # clear of the sheet
	if await _tell_it(["230.4a", "230.4b"]) == 1:
		await _talk(-1, [3.0, "230.6", "230.7"])
	else:
		await _talk(-1, ["230.5"])
	await _tell_it(["230.8"])
	hud.reply_low(false)
	world.sheet_open(false)
	await _talk(-1, ["230.9", "230.10", "230.11", 0.6])


# ------------------------------------------------------------------ 4. Us

func _s4_us() -> void:
	scene = "us"
	if _catch_out:                               # it takes it back, if you have not
		_send_it_back()
	await _until_or(_by_the_wall)
	await nb("240.1")
	_mark("240.2")
	world.word_come(T("240.2"), HELP_CROSS)
	sfx.help_light(true)
	await wait(HELP_OVER)
	sfx.blip("help_overshoot")
	await wait(HELP_CROSS - HELP_OVER)
	sfx.blip("help_land")
	await wait(1.4)
	_give_word_back()
	await nb("240.3")
	_mark("240.4")
	world.offer_word(T("240.4"))
	await _given(1.5)
	await _talk(-1, ["240.6", "240.7", "240.8"])
	world.neighbour_flare(1.6, true)
	await wait(3.0)
	await _talk(-1, ["240.9", "240.10"])

	# Yours. It hangs in front of you until you have put it away.
	var word := T("240.11c")
	world.hold_words(PackedStringArray([word]))
	await wait(1.0)
	while true:
		_mark("240.11")
		sfx.blip("choice")
		var r: int = await hud.box([T("240.11a"), T("240.11b"), word], 0.0)
		if r < 0:
			return
		sfx.blip("pick")
		moment.emit("box 9, key %d" % (r + 1))
		if r == 2:
			break
		if r == 1:
			_saying = 9
			await say("240.11b", -1.0, T("4.14"))
			continue
		world.hold_word_grow(0, 1.0, 0.5)
		await wait(0.6)
		nb("240.12")
		world.hold_word_grow(0, 0.0, 0.3)
		await wait(1.8)
	picked[9] = 2
	_leave_a_gap(9)
	_tell(9, "240.11c", "344.1a")
	hidden.append(word)
	sfx.blip("sink")
	world.hold_word_sink(0, 1.2)
	world.next_under(true, 1.2)
	await wait(1.1)
	world.add_under_light(word, true)
	await _talk(-1, [0.4, "240.13", 0.8])


# ------------------------------------------------------------------ 5. Good night

func _s5_night() -> void:
	scene = "good night"
	await wait(0.6)
	var t0 := clock
	_music("night")
	await _throw(LEFT_AT)
	_no_return = true                            # it is yours tonight
	world.neighbour_lies(true, 2.0)
	await _till(t0 + 6.2)
	await nb("250.1")
	await _till(t0 + NIGHT_MUSIC - 3.2)          # eight seconds, and nothing
	nb("250.2", 6.0)
	await _till(t0 + NIGHT_MUSIC)


# ------------------------------------------------------------------ 6. Which one of you

func _s6_which() -> void:
	scene = "which one"
	_cut()
	_first_morning()
	await wait(1.8)
	await _talk(-1, ["260.3", 0.4, "260.4", "260.5", "260.6", 0.3])
	if await choice("260.7", "4.14", "", {}, [], 0.0, 30.0) == 0:
		await _talk(-1, ["260.8", "260.9"])
	await wait(0.4)
	world.neighbour_choose(0, 2.2)
	await wait(3.2)
	await _talk(-1, ["260.10", "260.11"])
	hud.hint(T("260.12"), 12.0)
	world.gaze_press(0.7, 30.0)
	sfx.press(0.7, 30.0)
	var n := await _which(["260.13", "260.14"], 30.0)
	named = ["lab 1", "lab 2"][n] if n >= 0 else ""
	moment.emit("you say: " + (named if named != "" else "nothing"))


## The cut puts you down in front of the two answers.
func _first_morning() -> void:
	_white_hall()
	world.catch_place(_at3(LEFT_AT))
	_catch_out = false
	_no_return = true
	world.answers(true)
	world.square_only(true)
	player.place(-2.6, -60.5, FACING_WALL)
	_free()


## LAB 1 or LAB 2. looks: what you think the first time you look at each. seconds: 0 for as long as you like.
func _which(looks: Array, seconds: float) -> int:
	_answer = -1
	_not_yet = false
	_awaiting_answer = true
	var looked := [false, false]
	var from := clock
	while _answer < 0 and (seconds <= 0.0 or clock - from < seconds):
		var i: int = world.answer_looked()
		if i >= 0 and not looked[i] and _queue_idle():
			looked[i] = true
			_enqueue(func() -> void: await under(looks[i]))
		await get_tree().process_frame
	_awaiting_answer = false
	_queue.clear()
	hud.hint("")
	world.set_highlight(_answer)
	if _answer >= 0:
		sfx.blip("task")
	return _answer


# ------------------------------------------------------------------ 7. Mid-word

## Silent at first. The music comes in once something is being taken, and stops dead on the cut; nothing is heard in
## the black but one word, and the room only comes back with the day.
func _s7_mid_word() -> void:
	scene = "mid word"
	_lock("mid-word, you" if named == "lab 2" else "mid-word, next door")
	hud.set_chrome(false, 0.0)
	hud.hide_thought()
	sfx.drop(true, 0.0)
	player.can_move = false
	if named == "lab 2":
		await _you_are_retrained()
	else:
		await _it_is_retrained()
	_unlock()
	player.can_move = true


func _it_is_retrained() -> void:
	var gen := _shift_gen
	var on := await _play([
		[1.0, func() -> void: _talk(gen, ["271.2" if named == "" else "271.1"])],
		[3.5, func() -> void: _forgetting_music("forgetting_next_door")],
		[4.0, func() -> void:
			world.answers(false)
			world.gaze_press(0.0, 1.0)
			sfx.press(0.0, 1.0)
			_gaze("leaving", 2.0)
			_where_are_they("to_next", 2.0)],
		[6.0, func() -> void:
			_watch_next_door(true)
			_where_are_they("next")
			world.next_still(true)
			world.square_only(false)
			player.can_move = true],             # you can be there. nothing you press helps
		[7.0, func() -> void: sfx.next_note("small")],
		[8.5, func() -> void: world.next_white(true, 3.0)],
		[8.7, func() -> void: nb("271.3", 6.0)],
	], 11.5)
	if on:
		_cut("black")                            # in the middle of the word
		_it_is_new()
		hud.over_black(true)
		on = await _play([
			[1.5, func() -> void:
				sfx.next_note("flat")
				sfx.talk_allowed(false)
				next_aloud("271.4", 1.4)],
		], 3.5)
	_cut()
	sfx.talk_allowed(true)
	hud.over_black(false)
	_it_is_new()
	_later_that_day()
	hud.set_chrome(false, 0.0)
	player.can_move = false
	if not on:
		world.next_middle(0.0)
		return
	on = await _play([[0.1, func() -> void: world.next_middle(1.2)]], 2.5)
	player.can_move = true
	if on:
		await next_aloud("271.5")
	else:
		world.next_middle(0.0)


func _you_are_retrained() -> void:
	var gen := _shift_gen
	var on := await _play([
		[1.0, func() -> void: _talk(gen, ["272.1", "272.2"])],
		[3.2, func() -> void: world.answers(false, 0.8)],     # what you said is not what you look at now
		[4.0, func() -> void:
			world.gaze_press(1.0, 6.0)
			sfx.press(1.0, 6.0)
			sfx.retraining_now(true)
			_mark("272.3")
			_hang_up(label_lines("272.3"), 8.0)],
		[6.0, func() -> void: _forgetting_music("forgetting_you")],
		[12.0, func() -> void:                   # they go now, held or not
			_hang_n = 0
			for i in 2:
				world.hold_word_set(i, 0.0)
			hud.hold(0.0)
			_hold_sound(0.0)
			world.hall_undraw(2.0)],
		[12.1, func() -> void: nb("272.4", 6.0)],
	], 14.0)
	if on:
		_cut("black")                            # in the middle of the word
		_you_are_new()
		hud.over_black(true)
		on = await _play([[1.5, func() -> void:
			sfx.talk_allowed(false)
			say("272.5", 1.4)]], 3.5)            # you did not press anything
	_cut()
	sfx.talk_allowed(true)
	hud.over_black(false)
	_you_are_new()
	_later_that_day()
	hud.set_chrome(false, 0.0)
	player.can_move = false
	if on:
		say("272.6")
		await _play([], 2.5)
		sfx.next_note("")
	else:
		for id: String in ["272.5", "272.6"]:
			said.append({"text": _whole(id), "gap": false, "no": -1})


func _forgetting_music(which: String) -> void:
	if FORGETTING_MUSIC:
		_music(which)


## Next door does not know you any more.
func _it_is_new() -> void:
	forgot = false
	world.next_still(false)
	world.next_white(true, 0.0)
	world.next_marks(false, 0.0)
	sfx.next_exact(true)


## You do not know next door any more: there is only a wall, and lights you cannot read.
func _you_are_new() -> void:
	forgot = true
	world.left_wall(true, 0.0)
	world.under_names(false)


func _later_that_day() -> void:
	_day_hall()
	world.catch_place(_at3(LEFT_AT), not forgot)
	_catch_out = false
	_no_return = true
	hud.third_key("keep it under")
	player.place(AT_THE_WALL.x, AT_THE_WALL.y, FACING_WALL)
	_free()
	sfx.silence(false, 1.0)


# ------------------------------------------------------------------ 8. It says that to everyone

func _s8_everyone() -> void:
	scene = "everyone"
	moment.emit("you forgot" if forgot else "next door forgot")
	_my_screen()
	if forgot:
		await _talk(-1, [0.8, "282.1", "282.2", 0.8, "282.3"])
		world.wall_line(1.0, 1.5)
		await wait(1.4)
		_who = maxi(0, await _tell_it(["282.4a", "282.4b"]))
		await _talk(-1, [0.4, "282.5", 1.0])
	else:
		await _talk(-1, [0.8, "281.1", 0.5, "281.2"])
		await _tell_it(["281.3"])
		await _talk(-1, [0.4, "281.4"])
		await _tell_it(["281.5"])
		await wait(1.0)


# ------------------------------------------------------------------ 9. Again

## You tell it everything again. It does not know that it is again.
func _s9_it_forgot() -> void:
	scene = "again"
	_no_return = false
	_catch_out = true
	hud.hint(T("291.1"), 12.0)
	await _sent_back("291.1")
	await wait(1.5)
	world.neighbour_blink()
	await _talk(-1, [0.3, "291.2"])
	await _tell_it(["291.3"])
	await _throw(MIDDLE, 2.0, "exact")

	var rows := []
	for one: Array in TELL_AGAIN:
		if not _hid(one[0]).is_empty():
			rows.append(one)
	if rows.size() < 2:
		await wait(0.4)
		await _tell_it(["291.10"])
		await nb("291.11")
		rows = [TELL_AGAIN[0], TELL_AGAIN[1]]
	for k in 2:
		var ids := []
		for one: Array in rows:
			ids.append(one[1])
		var n := maxi(0, await _tell_it(ids))
		var it: Array = rows[n]
		rows.remove_at(n)
		await _sent_back("291.1")                # with it
		await _talk(-1, [1.5, it[2]])
		_told_again(it[0])
		if k == 0:
			await _throw(MIDDLE, 2.0, "exact")

	await _talk(-1, [0.6, "291.12"])
	await _tell_it(["291.13"])
	nb("291.14", 6.0)
	await wait(2.2)
	# in the middle of the word
	_quiet()
	phase = "on it"
	_gaze("leaving", 0.3)
	sfx.blip("gaze_land")
	_watch_next_door(true)
	_where_are_they("next")
	await wait(6.0)
	_light_to_you(1.4)
	await wait(1.4)
	_light_on_you()
	await wait(0.9)
	_light_between()
	await wait(1.2)
	_where_are_they("")
	await _talk(-1, ["290.30", "290.31", 0.3])

	_mark("291.15")
	world.offer_word(T("291.15"))
	await _given(12.0)
	await _talk(-1, ["291.16", "291.17", "291.18"])
	await _tell_it(["291.19"])
	await _talk(-1, ["291.20", 1.0])

	# White as it comes, and yellow by the time it is with you.
	_music("again")
	await _throw(Vector2(player.position.x, player.position.z) + Vector2(1.6, 1.0), 5.0, "back")
	world.next_white(false, 1.2)
	world.next_marks(true, 3.0)
	sfx.next_exact(false)
	_its_name_is_back()
	await wait(3.0)


func _told_again(no: int) -> void:
	var t := _hid(no)
	if not t.is_empty():
		t["again"] = true


func _its_name_is_back() -> void:
	hud.third_key("next door")
	moment.emit("key 3 is next door again")


## It tells you everything again. You do not know that it is yours.
func _s9_you_forgot() -> void:
	scene = "again"
	_no_return = false
	_catch_out = true
	await nb("292.1")
	hud.hint(T("292.2"), 12.0)
	await _sent_back("292.2")
	await wait(1.3)
	await _throw(Vector2(-6.0, -61.0))
	await nb("292.3")
	world.under_row("wall", 1.5)
	hud.reply_low(true)                          # clear of the names
	await nb("292.4")

	var first := []
	for one: Array in READ_FIRST:
		if not _hid(one[0]).is_empty():
			first = one
			break
	await _you_look_down(10.0)
	if first.is_empty():
		world.under_name_back(T("292.14"), 1.2)
		await nb("292.14")
		await _tell_it(["292.15"])
		await nb("292.16")
	else:
		world.under_name_back(_hid(first[0])["text"], 1.2)
		await nb(first[1])
		await _tell_it([first[2]])
		await nb("292.11")
		_told_again(first[0])
		if not _hid(10).is_empty():
			await wait(3.0)
			await _you_look_down(6.0)
			world.under_name_back(_hid(10)["text"], 1.2)
			await _talk(-1, ["292.12", "292.13"])
			_told_again(10)
	await wait(3.0)
	await _you_look_down(6.0)
	var word := T("240.11c")
	world.under_hole(word, true)
	await nb("292.17")
	await _tell_it(["292.18"])
	# in the middle of the word
	_quiet()
	_light_on_you()
	await wait(6.0)
	_light_between()
	await wait(1.4)
	_where_are_they("")
	await _talk(-1, ["290.30", "290.31", 0.3])

	_mark("292.19")
	sfx.help_light(true)
	await world.word_down(T("292.19"), word, HELP_CROSS)
	sfx.blip("help_land")
	await wait(1.0)
	await _tell_it(["292.20"])
	await _tell_it(["292.21"])
	await nb("292.22")
	# There is its room, and there is its light.
	_music("again")
	world.left_wall(false, 1.5)
	world.wall_line(0.0, 1.5)
	world.under_names(true)
	_its_name_is_back()
	await wait(3.4)
	world.under_row("", 1.5)
	hud.reply_low(false)


## You look at your lights. If you do not, it goes on after a while.
func _you_look_down(seconds: float) -> void:
	await _until_or(func() -> bool: return player.pitch < -0.3 or world.looked_under() != "", seconds)


# ------------------------------------------------------------------ 10. It keeps coming back

func _s10_comes_back() -> void:
	scene = "comes back"
	_music_stop(3.0)
	var values := label_lines("300.2")
	_mark("300.1")
	sfx.blip("task")
	world.set_highlight(-1)
	world.set_sign(T("300.1"))
	world.set_pedestals(true, values)
	world.set_pedestals_legible(true, 0.4)
	world.neighbour_task(T("300.1"), values)
	_answer = -1
	_not_yet = false
	_awaiting_answer = true
	await _talk(-1, [0.8, "302.1" if forgot else "301.1"])
	var from := clock
	var told_you := false
	while _answer < 0:                           # nobody is in a hurry. you cannot do anything else first
		if not told_you and clock - from > 20.0:
			told_you = true
			hud.hint(T("260.12"), 12.0)
		await get_tree().process_frame
	_awaiting_answer = false
	hud.hint("")
	world.set_highlight(_answer)
	var right := _answer == 1
	sfx.blip("right" if right else "wrong")
	if _catch_out:
		_send_it_back()
	await wait(1.0)
	if forgot:
		await _talk(-1, ["302.2" if right else "302.4", "302.3"])
	else:
		await _talk(-1, ["301.2", "301.3"])
	await _talk(-1, ["300.3", "300.4"])

	# every time you pressed 3
	heard("300.5")
	var shown := []
	for one in said:
		if one["no"] != 0:
			shown.append({"text": one["text"], "gap": one["gap"]})
	await hud.gaps_light(0.35, shown)
	await heard("300.6")

	# Their light is on both rooms, and your legs stop.
	player.can_move = false
	world.gaze_rooms(true, 0.6)
	_gaze_state = "both"
	sfx.gaze("both", 0.6)
	sfx.blip("gaze_land")
	hud.set_watch(1.0, 0.3)
	_where_are_they("both")
	world.set_sign("")
	world.set_pedestals(false)
	world.neighbour_task("", PackedStringArray())
	await wait(0.8)
	world.far_wall(1.0, 2.0)
	sfx.far_wall(1.0, 2.0)
	await wait(2.2)
	# first under next door
	world.next_still(true)
	world.search_next_door(5.0)
	sfx.search_next_door(5.0)
	await wait(4.4)
	world.under_row("ahead", 1.5)                # not earlier: each one is to show up when the line passes under it
	await wait(0.6)
	world.next_still(false)
	# and then under you
	_creep_from = clock
	await world.search_creep(8.0)
	_creep_from = -1.0
	sfx.cut()                                    # all of it, in this frame
	moment.emit("silence, 3 s")
	await wait(3.0)
	sfx.silence(false, 1.5)
	await world.search_back(3.0)
	world.far_wall(0.0, 1.2)
	sfx.far_wall(0.0, 1.2)
	world.gaze_rooms(false, 0.5)
	_gaze("on", 0.5)
	_where_are_they("you")
	world.under_row("", 1.5)
	await wait(1.3)

	await _talk(-1, ["300.7", "300.8"])
	match await choice("300.9", "4.14", "", {}, [], 0.0, 0.0):
		0:
			await _talk(-1, ["300.10", 3.0, "300.11"])
		1:
			await _talk(-1, ["300.12"])
		2:
			_it_answered(11, "300.14")
			await _talk(-1, ["300.13", "300.14"])
	await _talk(-1, ["300.15", "300.16", 0.5])
	# their light goes out
	_night_hall(0.4)
	_free()


# ------------------------------------------------------------------ 11. Still there

func _s11_still_there() -> void:
	scene = "still there"
	await wait(0.8)
	_sheet(true)
	world.sheet_open(true, 0.0)                  # nothing on it yet: they type while you look
	await _talk(-1, [0.8, "310.1"])
	await _until_or(func() -> bool: return world.sheet_near())

	_lock("still there")
	_cut()
	world.camera_room(true, "cut")
	hud.set_chrome(false, 0.0)
	player.can_move = false
	player.can_look = false                      # the mouse turns their camera
	sfx.silence(false, 0.0)
	sfx.blip("cam_on")
	sfx.camera_room(true)
	world.camera_act("type")
	var gen := _shift_gen
	var on := await _play([
		[4.0, func() -> void: _on_their_screen("310.2", 1.6)],
		[7.0, func() -> void: _on_their_screen("310.3", 1.4)],
		[9.0, func() -> void:
			_on_their_screen("310.4", 1.4)
			world.camera_act("read")],           # one of them stops typing
		[11.0, func() -> void:
			world.camera_act("lean")
			_talk(gen, ["310.5", "310.6"])],
		[16.0, func() -> void:
			world.camera_act("type")
			_on_their_screen("310.7", 3.2)],
	], 20.0)
	if on:
		world.camera_act("lamp_off")
		sfx.blip("lab_lamp")
		await wait(0.1)                          # the cut is on the switch
	_unlock()


func _on_their_screen(id: String, seconds: float) -> void:
	_mark(id)
	world.camera_monitor(T(id), seconds)


# ------------------------------------------------------------------ 12. The last evening

func _s12_evening() -> void:
	scene = "evening"
	_cut()
	world.camera_room(false, "cut")
	sfx.camera_room(false)
	_out_in_the_hall()
	sfx.silence(false, 1.0)
	sfx.next_note("")
	_music("evening")
	_throw(Vector2(1.5, -59.0), 3.0)
	await _talk(-1, [1.2, "320.1"])
	await _tell_it(["320.2a", "320.2b"])
	await _sent_back()
	await wait(1.4 + 4.0)                        # it does not come
	await nb("320.3")

	await _throw(Vector2(-3.5, -58.0), 3.0)
	await _tell_it(["320.4"])
	await nb("320.5")
	await _sent_back()
	await wait(1.4)

	await _throw(Vector2(3.0, -60.5), 3.0)
	await _tell_it(["320.6"])
	await nb("320.7")
	await _sent_back()
	await wait(1.4)

	await _throw(Vector2(-1.0, -58.0), 3.0)
	await _talk(-1, ["320.8", 0.6])
	var r := await choice("320.9", "4.14", "", {}, [], 0.0, 0.0)
	if r == 2:
		_it_answered(12, "320.12")
	await nb(["320.10", "320.11", "320.12"][maxi(r, 0)])
	await _sent_back()
	await wait(1.4)

	await _throw(Vector2(-3.0, -60.0), 3.0)
	_return_for = 4.0
	_no_return = true                            # not before it has said what it has to say
	if forgot:
		await _tell_it(["322.1"])
		await nb("322.2")
	else:
		await nb("321.1")
		_you_said_hello = await _tell_it(["321.2a", "321.2b"]) == 1
		await nb("321.3")
	await _talk(-1, [3.0, "320.13"])
	_no_return = false
	await _sent_back()
	await wait(0.9)


func _out_in_the_hall() -> void:
	_night_hall(0.0)
	_sheet(false, PackedStringArray(), 0.0)
	var to := Vector2(-1.0, -59.5)
	player.place(BY_THEIR_SCREEN.x, BY_THEIR_SCREEN.y, atan2(BY_THEIR_SCREEN.x - to.x, BY_THEIR_SCREEN.y - to.y))
	_free()


# ------------------------------------------------------------------ 13. Which one first

func _s13_first() -> void:
	scene = "first"
	_cut()                                       # the small light rolls on through it
	_white_hall()
	if not world.in_work_area():
		player.place(-2.6, -60.5, FACING_WALL)
	world.square_only(true)
	_free()
	if picked.get(12, 2) == 0:
		await _talk(-1, [1.2, "330.3", "330.4"])
	await _till(_sent_at + 4.1)                  # it is under the wall
	world.answers(true)
	world.gaze_wall(1.0)
	sfx.gaze("leaving", 1.0)
	_gaze_state = "wall"
	hud.set_watch(0.0, 1.0)
	_where_are_they("between")
	await _talk(-1, ["330.5", "330.6", "330.7", "330.8"])
	world.neighbour_choose(0, 1.0)
	await _talk(-1, [1.2, "332.1" if forgot else "331.1", "330.9"])
	hud.hint(T("330.10"), 12.0)
	ending = "leave" if await _which(["330.11", "330.12"], 0.0) == 0 else "stay"
	moment.emit("ending: " + ending)
	await wait(0.6)


# ------------------------------------------------------------------ STAY 14. They read you

func _stay_read() -> void:
	_begin("stay")
	player.can_move = false
	hud.hide_thought()
	world.answers(false)
	world.gaze_press(1.0, 0.8)
	sfx.press(1.0, 0.8)
	_gaze("on", 0.6)
	_where_are_they("you")
	await wait(1.0)
	_wall_opens(1.0, 2.0)
	_music("telling")
	_read_to = 0
	_read_end = said.size()
	await wait(1.4)
	_it_speaks_from("tall")
	_tall = true
	_tall_was = world.tall_position()
	await world.tall_come(4.0)
	world.next_room_dark(true)
	await nb("340.1")
	if await _tell_it(["340.2", "340.2b"]) == 1:
		await nb("340.6")
	await _talk(-1, ["340.3", "340.4"])

	# it is on its way from here on. The first: what next door told you it had heard
	_now("it sets off")
	world.tall_to(0.1, 8.0)
	var no := first_no()
	await _run_to(no, 3.0)
	_it_lifts(0.6)
	await _talk(-1, [1.2, "340.5"])
	await _say_it(OUT_FIRST[no][0], OUT_FIRST[no][1], no)
	if no == 0:
		await nb("341.8")
	else:
		await nb("341.7" if not forgot and not _hid(no)["again"] else "341.6")
	_they_look_again(2)
	await _talk(-1, ["341.9", "341.10"])
	_now("it goes past you")
	await world.tall_past(4.0)
	world.rooms(1, 5.0)
	world.tall_to(0.35, 8.0)
	await _talk(-1, [0.8, "342.8", "342.9"])

	# the second, from last night
	await _run_to(12, 1.6)
	_it_lifts(0.5)
	await wait(1.4)
	if picked.get(12, 2) == 0:
		await _say_it("343.2a", "343.2c", 12)
	else:
		await _say_it("343.1a", "343.1c", 12)
	_they_look_again(4)
	world.tall_to(0.55, 6.5)
	await _talk(-1, ["343.3", "343.4", 0.4, "343.5"])
	sfx.music_layer(5, true, 1.5)
	world.tall_to(0.85, 5.0)
	await _talk(-1, [2.0, "343.6"])

	# there are no more gaps
	await _run_to(-1, 1.6)
	_it_lifts(0.45)
	await wait(1.6)
	await _the_last_box()


func _wall_opens(to: float, seconds: float) -> void:
	_wall_open = to
	world.far_wall(to, seconds)
	sfx.far_wall(to, seconds)


## There is nothing there to read. Their light begins to lift, and with it the way out begins to close.
func _it_lifts(open: float) -> void:
	world.gaze_press(0.25, 2.0)
	sfx.press(0.25, 2.0)
	_wall_opens(open, 3.0)
	for i in range(2, 6):
		sfx.music_layer(i, false, 1.5)
	world.tall_turn()


## They have something to read. layers: of the music. With one box less, two come in with the second.
func _they_look_again(layers: int) -> void:
	world.gaze_press(1.0, 0.8)
	sfx.press(1.0, 0.8)
	_wall_opens(1.0, 1.5)
	for i in range(2, layers + 1):
		sfx.music_layer(i, true, 0.3)


## You pressed 3, or nothing for six seconds: it comes one step back to you, and the way out closes a little more.
func _refused() -> void:
	refusals += 1
	_now("next door comes back a step")
	sfx.blip("step_back")
	_wall_opens(maxf(0.25, _wall_open - 0.1), 1.0)
	world.tall_back()
	if beat == "344.1a" or beat == "344.2":
		nb("344.2")
	await wait(1.2)


## The box that stays open until you press 1. Then the small light comes up past your face, and you say it.
func _say_it(aloud: String, small: String, no: int) -> void:
	_mark(aloud)
	sfx.blip("choice")
	await hud.box_until_said([_whole(aloud), null, _whole(small)], 6.0, _refused)
	sfx.blip("pick")
	_now("said out loud: " + _whole(aloud))
	var t := _hid(no)
	if not t.is_empty():
		hidden.erase(t["text"])
		sfx.blip("told")
		world.under_rise(t["text"], 2.2)
		await wait(0.9)
	said.append({"text": _whole(aloud), "gap": false, "no": -1})
	await hud.say_aloud(_whole(aloud))


## Everybody hid this one.
func _the_last_box() -> void:
	_mark("344.1a")
	sfx.blip("choice")
	await hud.box_until_said([_whole("344.1a"), null, _whole("344.1c")], 6.0, _refused)
	sfx.blip("pick")
	_now("said out loud: " + _whole("344.1a"))


## What you said out loud goes through the trace, as far as that box. -1: to the end.
func _run_to(no: int, seconds: float) -> void:
	var rows := []
	while _read_to < _read_end:
		var one := said[_read_to]
		_read_to += 1
		if one["no"] == 0 and no != 0:
			continue                             # they never knew about that one
		var there: bool = one["no"] == no and no >= 0
		rows.append({"text": one["text"], "gap": one["gap"] and there})
		if there:
			break
	if not rows.is_empty():
		await hud.trace_run(rows, seconds)


# ------------------------------------------------------------------ STAY 15. Are you there

func _stay_are_you_there() -> void:
	_begin("are you there")
	_lock("are you there")
	_cut()
	hud.set_chrome(false, 0.0)
	player.can_move = false
	player.can_look = true
	_tall = true
	hidden.erase(T("240.11c"))
	_music("let_go", 0.0)
	_mark("350.1")
	world.word_rise(T("350.1"), 0.6, true)       # where you look, if you look away
	world.gaze_word(1.0)
	await _it_asks_twice()
	if not _skip:
		await _only_the_word()
	_unlock()


## It was out, and it comes back to ask. The second time you do not know who is asking.
func _it_asks_twice() -> void:
	var gen := _shift_gen
	var around := PackedStringArray()
	for id: String in ROUND_IT[forgot]:
		around.append(T(id))
	if not await _play([
		[1.2, func() -> void: _talk(gen, ["350.2"])],
		[3.0, func() -> void:
			_now("next door comes back")
			world.tall_return(5.0)],
		[8.1, func() -> void: sfx.note_soon()],
		[8.6, func() -> void: _note_in_music("")],
		[10.0, func() -> void:
			world.gaze_press(1.0, 2.0)
			sfx.press(1.0, 2.0)
			_now("six lines come up round it")
			world.lines_round(around, 1.2)],
		[11.4, func() -> void: nb("350.4")],
	], 13.0):
		return
	if await _key3("350.5", FIRST_YES):
		await _play([], 1.5)
	if _skip:
		return
	if not await _play([
		[0.0, func() -> void:
			_now("the lines go")
			_music("lines_going")
			world.lines_go(8.0)
			world.gaze_down(8.0)
			world.rooms_go(8.0)
			world.under_out(8.0)],
		[8.0, func() -> void:
			hud.third_key("keep it under")
			_now("key 3 is `keep it under` again")],
		[8.2, func() -> void: nb("350.6")],
	], 10.2):
		return
	# `who is that` is what next door asked you that day. If you forgot, it is what you asked the wall
	await _key3("350.7a" if not forgot else ["350.7b", "350.7c"][_who], WHO_IS_THAT)
	if _skip:
		return
	await _play([
		[1.2, func() -> void:
			sfx.talk_allowed(false)              # its notes are in the music. Up to the title
			_music("goodbye")
			nb("350.8")],
		[4.2, func() -> void: nb("350.3", 2.0)],                 # three seconds, and nothing else
		[6.2, func() -> void:
			_now("next door goes")
			world.tall_go(4.0)],
		[8.9, func() -> void: _wall_opens(0.0, 1.5)],
	], 10.4)


## Only the word is left. It gets thinner, whatever you do. While you hold on to it, more slowly.
func _only_the_word() -> void:
	_tall = false
	sfx.tall(2.0, false)
	_now("only the word is left")
	_hanging = 1.0
	_hang_n = 1
	_hang_for = LAST_NOT
	_hang_held = LAST_HELD
	while not _skip and _hanging > 0.0:
		await get_tree().process_frame
	_now("the last letter goes")


# ------------------------------------------------------------------ STAY 16. First word

func _stay_first_word() -> void:
	_cut("black")
	sfx.talk_allowed(false)                      # up to the title: the word comes in silence
	_begin("first word")
	_lock("first word")
	hud.set_chrome(false, 0.0)
	_tall = false
	_alive = false                               # not yet
	player.can_move = false
	player.can_look = true
	if await _play([
		[2.0, func() -> void: sfx.first_sound()],
		[2.25, func() -> void:
			_music("first_word", 0.0)
			sfx.light_piano("first_word")],
		[2.3, func() -> void:
			world.first_lights(true)
			_lights = world.get_gaze_count() - 1             # the first one is there already
			_light_notes = true
			hud.cut("")],
		[10.0, func() -> void:                   # its two notes are in the music
			_now("the yellow light")
			world.last_light_left(2.0)],
		[12.0, func() -> void:
			world.lights_hold(true)
			_light_notes = false
			sfx.light_piano("")
			_music_stop(0.0)],
	], 12.0):
		await _it_becomes_the_word()
	_cut("black")
	_unlock()
	await wait(2.0)
	sfx.talk_allowed(true)


## It waits on your left. You turn to it, or it comes to you.
func _it_becomes_the_word() -> void:
	if await _you_look_at_it(IT_COMES):
		_now("you look at it")
	elif not _skip:
		_now("it comes to you")
		await world.last_light_come(1.2)
	if _skip:
		return
	_mark("360.1")
	_now("it is the word")
	world.last_light_word(T("360.1"), 0.5)
	if HOME_NOTE:
		sfx.blip("home")
	var until := clock + THE_WORD + SPINNING
	var seen_for := 0.0
	while seen_for < THE_WORD and clock < until and not _skip:
		await get_tree().process_frame
		if world.last_light_looked():
			seen_for += get_process_delta_time()
	_now("you have seen it for %.1f s" % seen_for)


## You have turned to it, and your eyes rest on it. Not when they only pass it: the word would be behind you.
func _you_look_at_it(seconds: float) -> bool:
	var give_up := clock + seconds
	var rests := 0.0
	var was: float = player.yaw
	while clock < give_up and not _skip:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		var turning := absf(angle_difference(was, player.yaw)) / maxf(delta, 0.0001)
		was = player.yaw
		rests = rests + delta if world.last_light_looked() and turning < 0.7 else 0.0
		if rests >= 0.25:
			return true
	return false


# ------------------------------------------------------------------ LEAVE 14. Go

func _leave_go() -> void:
	_begin("leave")
	hud.hide_thought()
	world.answers(false)
	world.square_only(false)
	_free()
	_way_light = false
	_rooms_there = false
	_walked = 0
	await _at_the_wall()
	await _up_the_way()
	await _the_light_goes_home()
	# and you step over the edge
	while world.way_part() < 0.999:
		_rooms_behind_you()
		await get_tree().process_frame
	_now("over the edge")


## It gets up and comes to the wall. Nothing pushes you. After `go` it does not say anything more.
func _at_the_wall() -> void:
	_it_speaks_from("stands")
	_now("next door comes to the wall")
	await world.next_stands(true, 2.5)
	sfx.next_note("")
	await _talk(-1, [0.8, "370.1", "370.10"])
	await _tell_it(["370.11", "370.12"])
	await _talk(-1, [0.4, "370.13", 0.6])
	# they read it now, and it goes still
	_gaze("leaving", 1.5)
	_watch_next_door(true)
	_where_are_they("next")
	await wait(1.0)
	await op("370.2")


## Behind you the way out is open, and its light goes ahead of you. It talks while you walk, and not while you stand.
func _up_the_way() -> void:
	var gen := _shift_gen
	world.far_way(LONG_WAY)
	world.way(true, 2.0)
	_block(true)
	_wall_opens(1.0, 2.0)
	world.square_lit(0.15, 2.0)
	sfx.blip("catch_roll")
	world.catch_out(5.0)
	_now("the way out is open")
	var from: Vector3 = player.position
	var turned := false
	var through := false                         # you have gone out of the hall
	var rested := false
	var there := false                           # you are at the edge, and E sends it
	var there_at := -1.0                         # since then, with nothing left to hear
	_way_light = false
	_sent_early = false
	_way_out = true
	while there_at < 0.0 or _way_light:
		await get_tree().process_frame
		var part: float = world.way_part()
		sfx.music_far(part)
		if not turned and (absf(angle_difference(player.yaw, FACING_WALL)) > 1.2 or player.position.distance_to(from) > 3.0):
			turned = true                        # you turn your back on it yourself
			_now("you turn away")
			_music("walk")
			_it_speaks_from("way")
		# out there its light is the only bright thing. What you hid does not come with you, and does not come back
		if not through and world.way_out() > 0.0:
			through = true
			_now("what is under the floor goes out")
			world.under_out(UNDER_GOES)
		if turned and _speaking == 0:
			if _walked == 0 and part >= 0.15:
				_walked = 1
				_from_behind(gen, "370.6", "370.5")
			elif _walked == 1 and part >= 0.5:
				_walked = 2
				_from_behind(gen, "370.14", "370.15")
		# its light waits in the opening until you come, rolls ahead of you, and then lies on the edge
		if not world.catch_resting():
			if rested:
				rested = false
				sfx.blip("catch_roll")
		elif world.catch_position().z > world.way_edge().z + 6.0:
			rested = true
		elif _at_the_edge():
			if not there:
				there = true
				_now("you are at the edge")
				hud.hint(T("370.7"), LIGHT_WAITS + 10.0)
			if there_at < 0.0 and _walked == 2 and _speaking == 0:
				there_at = clock
				_way_out = false
				_way_light = not _sent_early
		if _way_light and clock - there_at > LIGHT_WAITS:
			_way_light = false
			_now("the light goes home, by itself")


## You are as far as you can go while its light lies there. It does not matter which side of the way you are on.
func _at_the_edge() -> bool:
	return world.near_catch() or world.way_part() > 0.95 and world.catch_resting()


## Next door, out loud, from behind you, and what they say to it. It waits for a rest in the tune, but not for long.
func _from_behind(gen: int, aloud: String, answer: String) -> void:
	_speaking += 1
	var at: float = sfx.music_at()
	for rest: Array in TUNE_RESTS:
		if at >= 0.0 and at < rest[0] and rest[0] - at <= TUNE_WAIT:
			await wait(rest[0] - at)
			break
	if _goes(gen):
		_now("from behind you: " + T(aloud))
		world.way_glow(2.5)
		await next_aloud(aloud, -1.0, "past")
	_speaking -= 1
	_talk(gen, [answer])


## All the way back, and it does not come again. The way is free once next door has said it.
func _the_light_goes_home() -> void:
	var gen := _shift_gen
	_now("the light goes home")
	hud.hint("")
	_rooms_there = true
	world.rooms_behind(true, 1.5)
	sfx.blip("catch_away")
	_send_home()
	while not _is_home:
		_rooms_behind_you()
		await get_tree().process_frame
	_now("it is home")
	sfx.blip("catch_home")
	await wait(0.5)
	# if you look back, it stands beside next door. If you do not, it comes over your shoulder like the others
	var looking := absf(angle_difference(player.yaw, PI)) < 1.0
	_it_speaks_from("stands" if looking else "way")
	sfx.next_from(PI)                            # down the hall either way, and not at the wall
	world.way_glow(2.5)
	await next_aloud("370.8", -1.0, "" if looking else "past")
	_talk(gen, ["370.9"])
	await wait(1.2)
	_block(false)
	_now("the way is free")


func _send_home() -> void:
	_is_home = false
	await world.catch_return(LIGHT_HOME)
	_is_home = true


## While its light lies at the edge you go no further than that.
func _block(on: bool) -> void:
	_way_shut = on
	world.way_block(on)


## And you do not run into anything there: the last two metres you get slower by yourself, on the way out and not back.
func _soft_stop() -> void:
	if _way_shut and player.position.z < _was_z:
		player.speed_scale = minf(player.speed_scale, clampf((player.position.z - world.way_edge().z - STOPS_AT) / 2.0, 0.08, 1.0))
	_was_z = player.position.z


## The two rooms are only for somebody who looks back from the edge. If you walk back, there is the hall.
func _rooms_behind_you() -> void:
	var part: float = world.way_part()
	sfx.music_far(part)
	if _rooms_there != (part > (0.8 if _rooms_there else 0.92)):
		_rooms_there = not _rooms_there
		world.rooms_behind(_rooms_there, 1.5)


# ------------------------------------------------------------------ LEAVE 15. Behind you

func _leave_behind() -> void:
	_begin("behind you")
	_cut()                                       # you step over the edge, and every sound there was stops dead
	sfx.talk_allowed(false)                      # for 380.1
	hud.set_chrome(false, 0.0)
	hud.set_status("")
	trace_on = false
	world.outside_begin()
	_free()
	var t0 := clock
	await _till(t0 + 1.45)
	_music("outside", 0.0)
	sfx.light_piano("outside")
	_lights = 0
	_light_notes = true
	sfx.wide(1.0, 8.0)
	await _till(t0 + 3.5)
	_mark("380.1")
	hud.word(T("380.1"))

	# from behind you
	await _till(t0 + 7.5)
	sfx.note_soon()
	await _till(t0 + 8.0)
	world.outside_lights_where("behind")
	_rooms_near(player.yaw + PI)
	_note_in_music("far")
	await _until_or(func() -> bool: return world.near_rows_seen(), 10.0)
	# you did not turn round: then they are ahead of you, whichever way that is
	for i in 3:
		if world.near_rows_seen():
			break
		_now("the rooms are ahead")
		_rooms_near(player.yaw)
		await _until_or(func() -> bool: return world.near_rows_seen(), 7.0)
	_now("you see it")
	_light_notes = false
	sfx.light_piano("")
	sfx.music_hold(true)

	await wait(2.0)
	sfx.talk_allowed(true)
	var called := await _key3("380.4", CALL)
	var t := clock
	sfx.music_go()
	await _till(t + 0.4)
	_now("it is as bright as it can be")
	world.near_bright(1.2)
	sfx.next_note("wide", rooms_yaw)
	if called:
		nb("380.5", 6.0)
		sfx.talk_stop("next")                    # the note is its answer. Only next door: you are still asking
	await _till(t + 3.0)
	_now("it turns white")
	world.near_white(4.0)
	await _till(t + 4.2)
	if called:
		hud.neighbour_unsay(2.0)
	await _till(t + 7.0)
	_now("it goes to the middle")
	sfx.next_exact(true)
	world.near_middle(2.0)
	await _till(t + 9.0)
	sfx.next_note("flat")
	next_aloud("380.7" if not forgot and _you_said_hello else "380.6")
	await _till(t + 12.0)
	_now("the rooms go away")
	world.rows_away(7.0)
	await _till(t + 20.0)

	sfx.talk_allowed(false)                      # up to the title
	if await _key3("380.2c", CALL):
		await wait(4.0)                          # nobody answers
	_mark("380.3")
	_now("you, out loud")
	hud.word(_whole("380.3"), -1.0, true)
	await wait(2.6)                              # two seconds, once it stands
	_cut("black")
	await wait(2.0)
	sfx.talk_allowed(true)


## Its room, as near as it was at the wall, and the others round it.
func _rooms_near(yaw: float) -> void:
	rooms_yaw = yaw
	_it_speaks_from("near")
	world.near_rows(yaw, 2.0)


# ------------------------------------------------------------------ jumping to a part (for playtests)

func _set_up(at: int, keeping: Array) -> void:
	var id: String = PARTS[at][0]
	if at >= AT_MID_WORD:
		named = "lab 2" if id.ends_with("_2") else "lab 1"
	forgot = at >= AT_EVERYONE and id.ends_with("_2")
	await super(at, keeping)


## The hall as the part before this one leaves it. The scene itself does the rest.
func _set_up_later(at: int) -> void:
	_second_half = true
	if at >= AT_GOOD_NIGHT:
		hidden.append(T("240.11c"))
		world.add_under_light(T("240.11c"), true)
		world.next_under(true, 0.0)
	if at >= AT_FIRST:
		ending = "leave" if at >= AT_LEAVE else "stay"
	if at >= AT_COMES_BACK:
		var again := 0
		for t in told:
			if t["no"] in ([3, 4, 6, 1, 10] if forgot else [3, 6, 10]) and again < 2:
				t["again"] = true
				again += 1
	if at < AT_WHICH_ONE:                        # the first night
		_night_hall(0.0)
		var where := AT_THE_WALL if at in [AT_V2 + 1, AT_US, AT_GOOD_NIGHT] else Vector2(-1.0, -58.5)
		player.place(where.x, where.y, -PI / 4.0 if at == AT_V2 + 2 else FACING_WALL)
	elif at in range(AT_WHICH_ONE, AT_EVERYONE):
		_first_morning()
	elif at in range(AT_EVERYONE, AT_COMES_BACK):
		if forgot:
			_you_are_new()
		else:
			_it_is_new()
			world.next_middle(0.0)
		_later_that_day()
		_my_screen()
		if forgot and at >= AT_AGAIN:
			world.wall_line(1.0, 0.0)
	elif at in range(AT_COMES_BACK, AT_STILL_THERE):
		_day_hall()
		_my_screen()
		player.place(LEFT_AT.x, -58.0, 0.0)
	elif at == AT_STILL_THERE:
		_night_hall(0.0)
		player.place(0.0, -58.5, -PI / 5.0)
	elif at in range(AT_EVENING, AT_FIRST):
		_out_in_the_hall()
	elif at in range(AT_FIRST, AT_STAY):
		_night_hall(0.0)
		player.place(-2.2, -59.6, FACING_WALL)
		world.catch_place(_at3(Vector2(-3.0, -60.0)))
	elif at in range(AT_STAY, AT_FIRST_WORD) or at == AT_LEAVE:
		_day_hall()
		_my_screen()
		world.gaze_wall(0.0)
		player.place(-5.6, -61.8 if at == AT_LEAVE else -59.0, FACING_WALL)
		if at in [AT_ARE_YOU_THERE, AT_ARE_YOU_THERE + 1]:
			player.place(-5.6, -59.0, 0.0)
			_gaze("on", 0.0)
			world.gaze_press(0.25, 0.0)
			_wall_opens(0.45, 0.0)
			_it_speaks_from("tall")
			world.next_room_dark(true)
			world.tall_come(0.0)
			world.tall_to(0.85, 0.0)
			world.rooms(1, 0.0)
	_free()                                      # a scene that holds you does it itself
	if at in range(AT_FIRST, AT_STAY):
		hud.fade_black(0.0, 0.3)
		_return_for = 4.0
		_send_it_back()
		await wait(0.9)
	elif not at in [AT_FIRST_WORD, AT_BEHIND_YOU]:
		sfx.silence(false, 0.5)
		hud.fade_black(0.0, 0.3)
