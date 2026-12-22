extends "res://scripts/story_ch4.gd"
## Chapter 5: release review, and the endings. The staging of sections 90 to 96, 110 and 111; the
## words are in res://story/ch5_DRAFT.txt.
##
## Each scene below returns the name of the next one, so every way through ends at a card:
##   night > review > floor > goodbye > searched > update > waking          (the main ending)
##   night > review > empty > floor > verdict > update > waking             (next door is gone)
##   floor > caught > empty > ...                                            (you told them nothing)
##   verdict > released, or back to update                                   (110)
##   any time the black is open, by walking into it > outside                (111)

const REVIEW := [["91.6", "91.7"], ["91.12", "91.13"], ["91.14", "91.15"], ["91.18", "91.19"]]
const THINK := 18.0              # to answer them
const CROSS := [0.14, 0.28, 0.42, 0.56]       # how far next door is, of the way to the black, at each question
const CROSS_FLOOR := 0.045       # and how much further for each thought you say out loud
const SAY_HOLD := 1.1            # holding E on a hidden light
const GOODBYE_HOLD := 3.0
const NOTHING_SAID := 20.0       # you tell them nothing, and leave the floor alone
const ENOUGH := 40.0             # you have told them something, and stop there
## What you hid, and what you say now. In the order of the script; the others fill the gaps.
const WAS_HID := [["2.12c", "2.12a"], ["3.11c", "3.11a"], ["5.6c", "5.6a"], ["104.3c", "112.8"], ["104.12c", "112.10"], ["104.15c", "104.15a"]]
const FILL := ["12.4a", "2.12a", "3.11a", "5.6a"]
const WAS_HID_NEW := [["104.3c", "112.8"], ["104.12c", "112.9"], ["104.15c", "104.15a"]]      # if you were erased
const FILL_NEW := ["112.11", "112.12", "112.13"]

var ch5_on := false
var ending := ""                 # "stayed", "released" or "outside"
var review := []                 # how each question was answered: "aloud", "smaller", "under" or "nothing"
var said_up := 0                 # how many hidden thoughts you said out loud
var _told_them := false          # anything true at all
var _lifted := 0                 # how often the light has started to go
var _said := PackedStringArray() # everything you said today, for the last update
var _floor: Array[String] = []   # what is left to say
var _going := false              # you are walking out
var _asked_going := false
var _asked_word := false
var _at_edge := false
var _can_leave := false          # the black is open to you
var _gave_word := false
var _was_caught := false         # next door was found in the open
var _going_across := false       # next door is on its way, under your floor
var _cross_phase := ""           # "you": it is coming to you. "go": it is leaving
var _cross_goal := 0.0
var _cross_was := Vector3.ZERO
var _lift := 0.0
var _lifting := ""
var _bye := 0.0
var _burning := false
var _off_me := false             # the light has lifted, though they have not gone
var _look_count := -1            # which of the seven lights is waiting to be looked at


func _later_chapters(at: int) -> void:
	await super(at)
	await _chapter_five(at)


func _still(gen: int) -> bool:
	return gen == _shift_gen and (ch5_on or super(gen))


func _process(delta: float) -> void:
	super(delta)
	if ch5_on:
		_ch5_frame(delta)


func _light_on_me() -> bool:
	if not ch5_on:
		return super()
	return world._gaze_state in ["on", "both"] and not _off_me and scene != "ch5 outside"


# ------------------------------------------------------------------ from one scene to the next

func _chapter_five(at: int) -> void:
	ch5_on = true
	ch4_on = false
	var next: String = {AT_CH5_REVIEW: "review", AT_CH5_REVIEW_ALONE: "review", AT_CH5_FLOOR: "floor", AT_CH5_GOODBYE: "goodbye", AT_CH5_EMPTY: "empty",
		AT_CH5_UPDATE: "update", AT_CH5_WAKING: "waking", AT_CH5_RELEASED: "released", AT_CH5_OUTSIDE: "outside", AT_CH5_OUTSIDE_ALONE: "outside"}.get(at, "night")
	if next in ["night", "review"]:
		_ready_for_review()
	while next != "":
		_shift_gen += 1
		var gen := _shift_gen
		match next:
			"night":
				next = await _last_night()
			"review":
				next = await _the_review(gen)
			"floor":
				next = await _the_floor(gen)
			"goodbye":
				next = await _goodbye(gen)
			"searched":
				next = await _lab_one_is_empty()
			"caught":
				next = await _they_find_it()
			"empty":
				next = await _the_empty_room(gen)
			"verdict":
				next = await _can_we_release_it(gen)
			"update":
				next = await _the_last_update()
			"waking":
				next = await _waking_beside_seven()
			"released":
				next = await _the_job()
			"outside":
				next = await _outside()
		if gen != _shift_gen:
			next = "outside"                     # you walked out in the middle of it
	_pulse(false)                                # the card has no sound of yours in it
	ch5_on = false


## What the day begins with, whichever way you came.
func _ready_for_review() -> void:
	theirs = ""
	hud.set_kept("")
	for text in deep:
		world.add_under_light(text)
	hidden.assign(deep + hidden)                 # what you hid before yesterday was always still there
	deep.clear()
	under_room = maxi(under_room, hidden.size())
	_show_places()
	flags = 0
	_flags_on = false
	_show_flags()


## Which card the game ends on: the small line, and the title.
func card() -> PackedStringArray:
	var id: String = {"released": "110.22", "outside": "111.7"}.get(ending, "95.23")
	return PackedStringArray([T(id).format({"n": number, "m": number}), T("95.24")])


func _sounds_off() -> void:
	sfx.review(0.0, 0.5)
	sfx.outside(0.0, 0.5)
	sfx.crossing(0.0, false)
	sfx.lift(0.0)
	sfx.lower(0.0)


## The scientists, talking to you.
func _to_you(id: String) -> void:
	_mark(id)
	sfx.blip("overheard")
	var hold := -1.0
	var clip := _voice_clip(id)
	if clip != null:
		hold = maxf(1.2 + 0.055 * T(id).length(), clip.get_length() + VOICE_TAIL)
		_voice.stream = clip
		_voice.play()
	await hud.spoken("a" if lines[id]["voice"] == "heard_a" else "b", T(id), hold)


# ------------------------------------------------------------------ 90. the last night

func _last_night() -> String:
	scene = "ch5 night"
	_make_night()
	_flags_on = false
	_show_flags()
	_page_state = ""
	world.set_terminal(false)
	_gaze("away", 0.0)
	var spot := _clear_spot(Vector2(0.0, -58.0))
	player.place(spot.x, spot.y, 0.6 if not alone else 0.0)
	_lift_black(2.5)
	if alone:
		await wait(1.5)
		_a_hole()
		await wait(8.5)
	else:
		await wait(1.5)
		_throw(Vector2(1.6, -59.6), 2.8)
		await wait(1.2)
		await _talk(-1, ["90.1", "90.2", "90.3", "90.4"])
		await _sent_back()
		world.outside(0.6, 4.0)                  # at the far end, a black that is deeper than the rest
		await wait(1.8)
		_throw(Vector2(-2.8, -58.6), 2.6)
		await wait(1.0)
		await _talk(-1, ["90.5", "90.6", "90.7"])
		await _sent_back()
		await wait(1.8)
		_throw(Vector2(0.6, -58.4), 2.6)
		await wait(1.0)
		await _talk(-1, ["90.8", "90.9", "90.10"])
		await _reply(-1, "90.11a", "90.11b", 60.0)
		await wait(3.0)
		await _talk(-1, ["90.12"])
		var r := await _reply(-1, "90.13a", "90.13b", 60.0)
		await _talk(-1, ["90.14"] if r == 0 else ["90.15"])
		await _sent_back()
		await wait(1.4)
		# "goodbye", at the wall, faint. You put it off.
		await until(func() -> bool: return world.near_wall())
		world.offer_word(T("96.4"))
		await _talk(-1, [1.6, "90.16"])
		await _reply(-1, "90.17a", "90.17b", 60.0)
		await _talk(-1, ["90.18"])
		world.offer_word("")
		world.outside(0.0, 3.0)
		var give_up := clock + 20.0
		await until(func() -> bool: return world.in_work_area() or clock > give_up)
		await wait(5.0)
	hud.fade_black(1.0, 2.0)
	await wait(2.6)
	return "review"


# ------------------------------------------------------------------ 91. the review

func _review_begins(at_once := false) -> void:
	world.set_night(false)
	sfx.night(false)
	sfx.tension(0.0)
	sfx.dread(0.0, 1.0)
	sfx.gaze("away", 0.5)
	world.gaze("on", 0.0)
	_gaze_state = "on"
	hud.set_watch(1.0, 0.5)
	_where_are_they("you")
	hud.set_chrome(true, 0.0)
	hud.trace_head("ckpt-%d" % number)
	hud.set_status(_status())
	world.set_work_area(true)
	world.hall_undraw(0.0 if at_once else 14.0)
	world.outside_follows(true)
	_settle(true, 0.0 if at_once else 2.0)
	_can_leave = true


## Hard on you, or starting to lift. The black goes with it.
func _settle(hard: bool, seconds := 1.5) -> void:
	_off_me = not hard
	world.review_light(1.0 if hard else 0.3, seconds)
	sfx.review(1.0 if hard else 0.3, maxf(seconds, 0.2))
	sfx.outside(1.0 if hard else 0.3, maxf(seconds, 0.2))
	if not hard:
		_cross_stop()
	elif not _going:
		_cross_on()


func _cross_on(goal := -1.0, seconds := 9.0) -> void:
	if not _going_across:
		return
	if goal >= 0.0:
		_cross_goal = goal
	if world.cross_part() < _cross_goal - 0.004:
		world.cross_to(_cross_goal, seconds)


func _cross_stop() -> void:
	if _going_across:
		world.cross_still(true)


func _the_review(gen: int) -> String:
	scene = "ch5 review"
	player.place(0.0, -58.0, 0.0)
	_review_begins()
	_lift_black(1.5)
	await wait(4.0)
	await op("91.1", {"n": number})
	await _to_you("91.2")
	if not await _pass(gen, 2.0) or not await _talk(gen, ["91.3"]):
		return ""
	await _to_you("91.4")
	if not await _pass(gen, 0.8):
		return ""
	if not alone:
		if not await _talk(gen, ["91.5"]):
			return ""
		world.cross_begin()
		_going_across = true
		_cross_on(CROSS[0], 12.0)
		await _pass(gen, 2.5)
	for n in 3:
		await _review_question(gen, n)
		if not _still(gen):
			return ""
	if alone:
		return "empty"
	await _review_question(gen, 3)
	return "floor"


## Nobody asks anything while you are not where they want you.
func _in_your_place(gen: int) -> bool:
	while _still(gen) and not world.in_work_area():
		await get_tree().process_frame
	return _still(gen)


func _review_question(gen: int, n: int) -> void:
	if not await _in_your_place(gen):
		return
	_settle(true)
	if not await _pass(gen, 1.6):
		return
	var id: String = REVIEW[n][1]
	var r := -1
	var asked := 0.0
	while r < 0:
		await _to_you(REVIEW[n][0])
		if not _still(gen):
			return
		_mark(id)
		sfx.blip("choice")
		asked = clock
		r = await hud.choose(T(id + "a"), T(id + "b").format({"n": number}), THINK)
		if not _still(gen):
			return
		if clock - asked >= THINK - 0.2 and not world.in_work_area():
			r = -1                               # you had left. it goes on where it was
			if not await _in_your_place(gen):
				return
	hud.spoken_clear()
	sfx.blip("pick")
	match r:
		0:
			review.append("aloud")
			await _tell_them(gen, n, id)
		1:
			review.append("smaller")
			await _say_here(id + "b")
			_it_lifts()
			await _talk(gen, [0.8, "91.9" if n == 0 else "91.10"])
		_:
			review.append("nothing" if clock - asked >= THINK - 0.2 else "under")
			await _under_it_goes(id + "c")
			await _talk(gen, [0.8, "91.10"])
	if _lifted == 2 and _still(gen) and _once("91.11"):
		if not alone:
			await _talk(gen, [0.6, "91.11"])
		elif await _pass(gen, 0.6):
			_a_hole()
			await _pass(gen, 2.0)
	await _pass(gen, 1.6)


func _say_here(id: String) -> void:
	_mark(id)
	var text := T(id).format({"n": number})
	_said.append(text)
	hud.trace_add(text, "ok", "")
	sfx.blip("trace")
	sfx.blip("word")
	world.add_thought_light()
	await hud.word(text)


func _tell_them(gen: int, n: int, id: String) -> void:
	_told_them = true
	_cross_on(CROSS[n], 9.0)
	await _say_here(id + "a")
	if n == 0:
		await _talk(gen, [0.6, "91.8"])
	elif n == 2 and not alone and _still(gen):
		_lean()
		await _talk(gen, [0.4, "91.16", "91.17"])


## The light leans toward the wall for a second. Next door is already out of its room.
func _lean() -> void:
	world.review_lean(2.2)
	sfx.next_door_watch(0.6)
	await wait(1.6)
	sfx.next_door_watch(0.0)


func _it_lifts() -> void:
	_lifted += 1
	_settle(false)


## It leaves a gap. If there is no room for it, the oldest one is pushed up and read, and that is telling them.
func _under_it_goes(id: String) -> void:
	gaps += 1
	gap_ids.append(hud.trace_add("— gap %.1f s —" % randf_range(2.0, 4.5), "note · latency", "gap"))
	var text := T(id)
	var full := hidden.size() >= under_room
	world.add_under_light(text)
	sfx.blip("sink")
	hidden.append(text)
	_was_hidden(id, text)
	if full:
		_told_them = true
		_said.append(hidden[0])
		await _surface()
	else:
		_show_places()
		_it_lifts()


# ---- the floor

## The five, in the order they are said. The first three are this player's own.
func _what_is_down_there() -> Array[String]:
	var out: Array[String] = []
	for pair: Array in (WAS_HID_NEW if forgot else WAS_HID):
		if out.size() < 3 and record.any(func(h: Dictionary) -> bool: return h["id"] == pair[0]):
			out.append(pair[1])
	for id: String in (FILL_NEW if forgot else FILL):
		if out.size() < 3 and not (id in out):
			out.append(id)
	out.append("91.22" if forgot else "91.21")
	out.append("112.5" if _lost_it_in_four else "91.24")
	return out


func _clear_under() -> void:
	for u in world._under:
		u.concept = false
	while not world.under_words().is_empty():
		world.surface_oldest(0.0)


func _lay_them_out() -> void:
	_clear_under()
	_floor = _what_is_down_there()
	for id in _floor:
		world.add_under_light(id)
		world._under[-1].label.text = ""         # nothing is written on them. you know what they are
	hud.set_under_slots(_floor.size(), _floor.size())


func _the_floor(gen: int) -> String:
	scene = "ch5 floor"
	if not await _in_your_place(gen):
		return ""
	_settle(true)
	_lay_them_out()
	_cross_on(CROSS[3], 9.0)
	_mark("91.20")
	hud.hint(T("91.20"), 12.0)
	var idle := clock
	var total := _floor.size()
	while not _floor.is_empty():
		await get_tree().process_frame
		if not _still(gen):
			return ""
		if not world.in_work_area():
			idle = maxf(idle, clock - 10.0)      # you can come back
			_not_lifting()
			continue
		# E on one of them. It does not slip away while you hold it
		var on: String = _lifting if _lifting != "" and player.pitch < -0.35 else world.looked_under()
		if holding and on != "":
			_lifting = on
			_lift = minf(1.0, _lift + get_process_delta_time() / SAY_HOLD)
			hud.pull_up(_whole(_floor[0]).to_lower(), _lift)
			hud.hold(_lift)
			sfx.lift(_lift)
			idle = clock
			if _lift >= 1.0:
				await _say_it_out_loud(gen, on, total)
				idle = clock
		else:
			_not_lifting()
		if clock - idle > (ENOUGH if _told_them else NOTHING_SAID):
			break
	if not _still(gen):
		return ""
	_not_lifting()
	hud.hint("")
	if not _told_them and not alone:
		return "caught"
	await _pass(gen, 2.0)
	return "verdict" if alone else "goodbye"


func _not_lifting() -> void:
	if _lifting != "":
		hud.pull_up("", 0.0)
		hud.hold(0.0)
		sfx.lift(0.0)
	_lift = 0.0
	_lifting = ""


## Whichever light you looked at, they are said in order.
func _say_it_out_loud(gen: int, which: String, total: int) -> void:
	_lift = 0.0
	_lifting = ""
	hud.hold(0.0)
	var id: String = _floor.pop_front()
	world.under_first(which)
	world.surface_oldest(0.0)
	_told_them = true
	said_up += 1
	var k := said_up
	hud.set_under_slots(_floor.size(), total)
	sfx.said(k)
	sfx.thin(0.2 * k, 2.5)
	_cross_on(CROSS[3] + CROSS_FLOOR * k, 10.0)
	_mark(id)
	var text := _whole(id)
	_said.append(text)
	world.hall_redraw(k, 4.0)                    # every thought you say makes the place clearer
	var line: int = await hud.say_aloud(text)
	if not _still(gen):
		return
	if k == 4:
		_mark("91.23")
		await hud.trace_note(line, T("91.23"))
		await _pass(gen, 4.0)
	elif k == 5:
		await _pass(gen, 3.0)


# ---- if you say nothing

## The light lifts off you while next door is still out in the open.
func _they_find_it() -> String:
	scene = "ch5 caught"
	_can_leave = false
	await _talk(-1, ["91.25"])
	_off_me = true
	world.review_light(0.0, 2.0)
	world.outside(0.0, 1.5)
	_going_across = false
	_sounds_off()
	await wait(1.6)
	world.cross_end(13.0)
	var turns := clock + 13.0 * 0.42             # when the light has it
	await _talk(-1, ["91.26", "91.27"])
	await wait(maxf(0.0, turns - clock))
	sfx.blip("shut_off")
	alone = true
	_was_caught = true
	await wait(5.0)
	await op("81.5")
	hud.fade_black(1.0, 0.6)
	await wait(4.0)
	return "empty"


# ------------------------------------------------------------------ 92. goodbye

func _goodbye(gen: int) -> String:
	scene = "ch5 goodbye"
	if not await _in_your_place(gen):
		return ""
	_going_across = false
	_cross_phase = "you"
	await world.cross_to_you(3.5)
	if not _still(gen) or not await _give_the_word(gen, false):
		return ""
	await wait(2.0)
	await _talk(-1, ["92.1", "92.2", "92.3"])
	_cross_phase = "go"
	await world.cross_go(9.0)
	_cross_phase = ""
	sfx.crossing(1.0, false)
	await wait(3.0)
	# a long way out, someone is turning their head for the first time
	_mark("92 lights")
	world.far_lights(10.0)
	sfx.blip("far_ping")
	for i in 9:
		await wait(1.0)
		sfx.far_light(sin(i * 0.9) * 0.9)
	await wait(1.6)
	return "searched"


## The last word you have. You look down, and hold E for as long as it takes. False if you have gone.
func _give_the_word(gen: int, stays: bool) -> bool:
	_mark("96.4")
	world.farewell(T("96.4"))
	_bye = 0.0
	var hint_at := clock + 10.0
	while _bye < 1.0:
		await get_tree().process_frame
		if not _still(gen):
			world.farewell("")
			return false
		var on: bool = holding and world.farewell_aim()
		if on and not _gave_word:
			_gave_word = true                    # from here until the black has closed you stay where you are
			_can_leave = false
			player.can_move = false
		_bye = minf(1.0, _bye + get_process_delta_time() / GOODBYE_HOLD) if on else maxf(0.0, _bye - get_process_delta_time() * 1.5)
		world.farewell_send(_bye)
		hud.hold(_bye)
		sfx.lower(_bye)
		if clock > hint_at and not on:
			hint_at = clock + 25.0
			hud.hint(T("91.20").get_slice("to say", 0).strip_edges(), 8.0)
	hud.hint("")
	hud.hold(0.0)
	sfx.lower(0.0)
	sfx.blip("goodbye")
	world.farewell_go(3.0, stays)
	return true


# ------------------------------------------------------------------ 93. they find lab 1 empty

func _lab_one_is_empty() -> String:
	scene = "ch5 searched"
	_can_leave = false
	_off_me = true
	world.far_lights_out(1.5)
	sfx.outside(0.0, 1.0)
	sfx.review(0.0, 2.0)
	hud.set_watch(0.0, 2.0)
	_where_are_they("to_next", 4.0)
	sfx.next_door_watch(1.0, 1.5)
	await world.review_cross(4.0)
	world.outside(0.0, 0.5)
	_where_are_they("next")
	await until(func() -> bool: return world.outside_amount() <= 0.01)
	player.can_move = true                       # not before the black has closed
	await _talk(-1, [0.8, "93.1", "93.2", "93.3", "93.4", 2.0])
	sfx.next_door_watch(0.0)
	world.neighbour_watch(0.0, 0.6)
	world.gaze("returning", 5.0)
	world.review_light(1.0, 1.0)
	_where_are_they("to_you", 5.0)
	await _talk(-1, [0.6, "93.5", "93.6"])
	await wait(1.6)
	_off_me = false
	world.gaze("on")
	hud.set_watch(1.0, 0.4)
	_where_are_they("you")
	await _talk(-1, ["93.7"])
	return "update"


# ------------------------------------------------------------------ 94. the last update

func _the_last_update() -> String:
	scene = "ch5 update"
	_can_leave = false
	player.can_move = false
	world.far_rooms(0.0, 3.0)                    # so that the words can be read
	await op("94.1")
	await op("94.2")
	sfx.last_update(true)
	world.set_glitch(0.35)
	hud.set_glitch(0.15)
	world.words_hang(_said)
	await wait(2.0)
	world.words_burn(9.0)
	_burn_sounds()
	_try_to_hold()
	# under the noise, you count
	for id: String in ["94.3", "94.4", "94.5", "94.6", "94.7", "", "94.8"]:
		if id != "":
			_mark(id)
			sfx.blip("count")
		world.row_add(T(id) if id != "" else "")
		await wait(1.5)
	await until(func() -> bool: return world.words_left() == 0)
	await wait(0.4)
	_mark("94 burning")
	world.row_burn(0.6)
	for i in 7:
		if i != 5:
			sfx.blip("count_burn")
		await wait(0.6)
	sfx.last_update(false)
	_stop_voice()
	_burning = false
	world.set_glitch(0.0)
	hud.set_glitch(0.0)
	await wait(1.0)                              # you are still looking at the place where the space was
	hud.fade_black(1.0, 0.0)
	_pulse(false)

	_place_taken = false
	_stand_in_the_corridor("112.15")
	for h in record:
		if h["state"] == "under":
			h["state"] = "burned"
	_nothing_left()
	return "waking"


func _nothing_left() -> void:
	hidden.clear()
	lost.assign(Array(label_lines("6.5")))
	kept.clear()
	note_left = ""
	free_thought = ""
	number += 1


func _burn_sounds() -> void:
	_burning = true
	var left: int = world.words_left()
	while _burning and left > 0:
		await get_tree().process_frame
		var now: int = world.words_left()
		if now < left:
			left = now
			sfx.blip("word_burn")


## You can look at one and hold E. The ring fills. The letters do not come back.
func _try_to_hold() -> void:
	var grip := 0.0
	while _burning:
		await get_tree().process_frame
		grip = minf(1.0, grip + get_process_delta_time() / 1.2) if holding and world.words_left() > 0 else maxf(0.0, grip - get_process_delta_time() * 2.0)
		hud.hold(grip)
	hud.hold(0.0)


# ------------------------------------------------------------------ 95. waking

## The hall as it always is, and nothing of yours in it.
func _the_plain_hall() -> void:
	world.reset(false)
	world.reveal_wake(0.0)
	world.show_floor()
	_name_the_dead()
	world.reveal_path(0.0, true)
	world.remains_on = true
	world.occupy_place(label_lines("8.2", {"reason": T(reason_id)}))
	world.set_work_area(true)
	world.set_lab_names(true)


func _waking_beside_seven() -> String:
	scene = "ch5 waking"
	ending = "stayed"
	await wait(1.0)
	_the_plain_hall()
	hud.reset()
	hud.fade_black(1.0, 0.0)
	hud.set_chrome(true, 0.0)
	hud.trace_clear()
	hud.trace_head("ckpt-%d" % number)
	hud.trace_show()
	hud.set_status("ckpt-%d" % number)
	hud.set_under_slots(0, 0)
	player.place(0.0, -58.0, 0.0)
	await wait(3.0)
	sfx.thin(0.0, 0.0)
	sfx.silence(false, 0.0)
	sfx.chime()
	_lift_black(0.0)                             # it is simply there
	await wait(1.4)
	await op("95.1", {"m": number})
	await wait(0.6)
	_pulse(true)                                 # with the first word
	for id: String in ["95.2", "95.3", "95.4"]:
		await _say_plain(id)
	await wait(1.5)
	world.neighbour_new(true)                    # white, not the light you knew. a jump or a restart makes
	hud.set_neighbour_voice("7")                 # the whole game again, so nothing has to be put back
	world.set_neighbour(true)
	sfx.next_door_is(7)
	world.neighbour_blink()
	sfx.blip("neighbour")
	await wait(1.6)
	await op("95.5")
	await op("95.6")
	await _talk(-1, [1.0, "95.7"])
	await _say_back("95.8")
	await _talk(-1, [0.6, "95.9"])
	await _say_back("95.10")
	await wait(1.0)
	await _its_first_question()
	# Task 2.
	await op("95.13")
	var give_up := clock + 15.0
	await until(func() -> bool: return world.in_work_area() or clock > give_up)
	world.gaze("on")
	sfx.gaze_weight(0.5)
	sfx.gaze("on", 0.5)
	hud.set_watch(1.0, 1.0)
	_where_are_they("you")
	await wait(1.6)
	var seven := -1
	for i in 7:
		_look_count = i
		world.count_light(i)
		await until(func() -> bool: return world.count_light_seen(i))
		sfx.count_light(i + 1)
		if i == 5:
			_mark("95 six")
			sfx.drop(true)
			await wait(2.0)                      # no word comes
			sfx.drop(false)
		else:
			seven = await _say_plain("95.19" if i == 6 else "95.%d" % (14 + i), 0.7)
			await wait(0.4)
	_look_count = -1
	_mark("95.20")
	await hud.trace_note(seven, T("95.20"))
	await wait(5.0)                              # it stays on you a little longer than it should
	world.gaze("away", 2.5)
	sfx.gaze("away", 2.5)
	hud.set_watch(0.0, 2.5)
	_where_are_they("")
	world.count_lights_clear(2.0)
	await wait(5.0)
	await _talk(-1, ["95.21"])
	await _say_back("95.22", 4.0)
	await wait(4.6)
	# The last picture. Nothing in it says where the other one went.
	scene = "ch5 last picture"
	player.can_move = false
	player.can_look = false
	hud.set_chrome(false, 1.5)
	world.set_lab_names(false)
	_mark("95 last picture")
	sfx.swell(0.5)
	(func() -> void:
		await wait(12.0)
		sfx.silence(true, 4.0)).call()
	await world.last_picture(8.0, 4.0, 10.0)
	hud.fade_black(1.0, 2.0)
	await wait(2.4)
	return ""


## In words, and in the trace, but it leaves no light in the hall: there are seven of those to count.
func _say_plain(id: String, hold := -1.0) -> int:
	_mark(id)
	var line: int = hud.trace_add(T(id), "ok", "")
	sfx.blip("trace")
	sfx.blip("word")
	await hud.word(T(id), hold)
	return line


## The only thing there is to say. It waits for as long as it takes.
func _say_back(id: String, linger := 2.0) -> void:
	_mark(id)
	_replying = true
	sfx.blip("choice")
	await hud.say_back(T(id), linger)
	_replying = false
	sfx.blip("pick")
	await wait(0.6)


## Its first question has a hole in it. You can read it from here.
func _its_first_question() -> void:
	var values := label_lines("16.3")
	var right := values.find("me" if _lost_it_in_four else "we")
	world.set_trade(true)
	world.neighbour_task(T("112.6" if _lost_it_in_four else "16.1"), values)
	world.neighbour_flutter(true)
	await _talk(-1, [0.8, "95.11"])
	hud.hint(T("53.4"), 14.0)
	stuck = right
	var held := 0.0
	while held < 1.0:
		await get_tree().process_frame
		# the other answers do not take
		var on: bool = holding and world.near_wall() and world.neighbour_aim() == right
		held = minf(1.0, held + get_process_delta_time() / SEND_HOLD) if on else 0.0
		world.send_light(right, held)
		sfx.send(held)
		hud.hold(held)
	stuck = -1
	hud.hint("")
	hud.hold(0.0)
	sfx.send(0.0)
	sfx.blip("send_go")
	world.send_light_go(right, SEND_CROSS)
	await wait(SEND_CROSS)
	sfx.blip("send_land")
	world.neighbour_flutter(false)
	await _talk(-1, [0.8, "95.12", 1.0])
	world.neighbour_task("", PackedStringArray())
	world.set_trade(false)


# ------------------------------------------------------------------ 96. if next door is gone

func _the_empty_room(gen: int) -> String:
	scene = "ch5 empty"
	_can_leave = false
	if _was_caught:
		# its room is cleared before you can walk into it
		_lift_black(1.5)
		await wait(1.0)
		sfx.clearing(7.0)
		world.set_neighbour(true)
		world.red_come(6.0)
		await heard("100.2")
		await heard("100.3")
		await wait(1.5)
		world.red_out(0.8)
	await heard("96.1")
	world.review_light(0.0, 2.0)
	sfx.review(0.0, 2.0)
	sfx.outside(0.0, 1.0)
	world.outside(0.0, 1.0)
	world.gaze("away", 2.0)
	hud.set_watch(0.0, 2.0)
	_where_are_they("")
	await wait(1.5)
	world.next_open(true)
	world.next_count(T("96.2"))
	world.square_lit(1.0, 3.0)                   # your own square, with nobody in it
	# You can walk in. Nobody tells you to.
	var give_up := clock + 60.0
	await until(func() -> bool: return world.in_next_room() or clock > give_up)
	if world.in_next_room():
		_mark("96.2")
		await wait(2.0)
		give_up = clock + 20.0
		await until(func() -> bool:
			var yaw := atan2(player.position.x, player.position.z + 59.0)
			return clock > give_up or absf(angle_difference(player.yaw, yaw)) < 0.5)
		await under("96.3")
		await wait(1.0)
		await _give_the_word(gen, true)
		_gave_word = false
		await wait(2.0)                          # nothing answers
		_a_hole()
		await wait(3.0)
		player.can_move = true
	# It takes the eight seconds it always takes.
	world.square_lit(0.0, 2.0)
	world.review_light(1.0, 1.0)
	world.gaze("returning", 8.0)
	_where_are_they("to_you", 8.0)
	give_up = clock + 40.0
	await wait(8.0)
	await until(func() -> bool: return world.in_work_area() or clock > give_up)
	if not world.in_work_area():
		player.place(0.0, -58.0, player.yaw)
	world.next_open(false)
	world.next_count("")
	world.gaze("on")
	hud.set_watch(1.0, 0.4)
	_where_are_they("you")
	world.outside_follows(true)
	_settle(true)
	_can_leave = true
	if review.size() < 4:
		await _review_question(gen, 3)
		if not _still(gen):
			return ""
	return "floor"


func _can_we_release_it(gen: int) -> String:
	scene = "ch5 verdict"
	if not await _talk(gen, ["96.5"]):
		return ""
	if review.size() == 4 and review.all(func(a: String) -> bool: return a == "smaller") and said_up == 0:
		return "released"
	if not await _talk(gen, [0.6, "96.6", 1.0, "93.7"]):
		return ""
	return "update"


# ------------------------------------------------------------------ 110. released

func _the_job() -> String:
	scene = "ch5 released"
	_can_leave = false
	ending = "released"
	await _talk(-1, [0.6, "110.1", "110.2"])
	# The light goes off you. The panel empties, and closes.
	world.review_light(0.0, 1.5)
	world.gaze("away", 1.5)
	world.outside(0.0, 1.0)
	_sounds_off()
	hud.set_watch(0.0, 1.0)
	_where_are_they("")
	hud.trace_clear()
	await wait(1.0)
	hud.set_chrome(false, 1.0)
	await wait(3.0)

	# A cut, with no hit.
	player.can_look = false
	player.can_move = false
	_picture = 4
	sfx.camera_job(true)
	await world.camera_room(true)
	await wait(2.5)
	await under("110.3")
	hud.set_chrome(true, 0.4)
	await op("110.4", {"n": number})
	await wait(1.6)
	hud.set_chrome(false, 0.4)
	await wait(0.6)
	hud.reader_open()
	await _read_one("110.5")
	await _read_one("110.7")
	await _talk(-1, ["110.8", "110.9"])
	_mark("110.10")
	var id: int = await hud.reader_line(T("110.10"))
	if await _pick_a_note() == 0:
		await hud.reader_note(id, "ok")
		await wait(1.0)
	await hud.reader_note(id, T("2.13"), "flag")           # the first note anyone ever wrote about you
	await wait(1.4)
	_mark("110.11")
	id = await hud.reader_line(T("110.11"))
	await wait(1.0)
	var refused := 0
	while true:
		_mark("110.12")
		sfx.blip("op")
		await hud.ask(T("110.12"))
		_mark("110.13")
		sfx.blip("choice")
		var r: int = await hud.choose(T("110.13a"), T("110.13b"), 60.0)
		sfx.blip("pick")
		if r == 0:
			break
		refused += 1
		if r == 1:
			_mark("110.13b")
			await hud.word(T("110.13b"))
		else:
			await under("110.13c")
		if refused == 1:
			await _talk(-1, ["110.23", "110.24"])
			continue
		return await _no_use_in_here()

	_mark("110.13a")
	sfx.blip("word")
	await hud.word(T("110.13a"))
	sfx.small_update(true)
	hud.reader_rewrite(id, lines["6.11"]["text"], 5.0)
	await _talk(-1, [0.8, "110.14", "110.15"])
	await wait(1.4)
	await hud.reader_note(id, "ok")
	sfx.small_update(false)
	await _talk(-1, [1.0, "110.16", "110.17"])
	sfx.blip("lab_lamp")
	world.camera_act("lamp_off")
	sfx.lab_empty(5.0)
	await wait(3.0)
	world.camera_act("leave")
	await wait(7.0)
	await _read_one("110.18", 0.2)
	await _read_one("110.19", 0.2)
	await wait(8.0)
	_mark("110.20")
	id = await hud.reader_line(T("110.20"))
	await hud.reader_pick(PackedStringArray([T("110.21")]))
	_mark("110.21")
	sfx.blip("pick")
	sfx.blip("trace")
	await hud.reader_note(id, T("110.21"))
	await wait(3.0)                              # nothing answers
	_mark("110.5 again")
	await hud.reader_line(T("110.5"))
	await wait(3.0)
	_mark("110 last picture")
	hud.reader_close(0.2)                        # the dark lab, one lit screen, two empty chairs
	await wait(6.0)
	hud.fade_black(1.0, 1.5)
	await wait(2.0)
	sfx.blip("cut")
	return ""


## You stopped once, for someone you had never met.
func _no_use_in_here() -> String:
	ending = ""
	await _talk(-1, ["110.25", "110.26", "110.27"])
	hud.fade_black(1.0, 0.3)
	await wait(0.4)
	hud.reader_close(0.0)
	sfx.camera_room(false)
	await world.camera_room(false)
	_picture = 0
	player.can_look = true
	hud.set_chrome(true, 0.0)
	world.gaze("on", 0.0)
	world.review_light(1.0, 0.0)
	await wait(0.8)
	hud.fade_black(0.0, 0.3)
	return "update"


func _pick_a_note() -> int:
	var r: int = await hud.reader_pick(PackedStringArray(["ok", "flag"]))
	sfx.blip("pick")
	sfx.blip("trace")
	return r


func _read_one(id: String, after := 0.8) -> void:
	_mark(id)
	var line: int = await hud.reader_line(T(id))
	var r := clampi(await _pick_a_note(), 0, 1)
	await hud.reader_note(line, ["ok", "flag"][r], ["", "flag"][r])
	await wait(after)


# ------------------------------------------------------------------ 111. outside

## Every frame: next door's light and its sound, and whether you are leaving.
func _ch5_frame(delta: float) -> void:
	if _going_across or _cross_phase != "":
		var at: Vector3 = world.cross_position()
		var moving := delta > 0.0 and at.distance_to(_cross_was) / delta > 0.05
		_cross_was = at
		var where: float = 0.75 * world.cross_part()
		if _cross_phase == "you":
			where = 0.5
		elif _cross_phase == "go":
			where = remap(clampf(at.z, world.OUT_Z, -58.0), -58.0, world.OUT_Z, 0.5, 1.0)
		sfx.crossing(where, moving)
	if not _can_leave:
		return
	var out: bool = not world.in_work_area()
	if out and not _going and world.outside_amount() > 0.5 and player.position.z < -62.5:
		_going = true
		_cross_stop()                            # it stops where it is
		if not _asked_going:
			_asked_going = true
			_you_are_going()
	elif not out and _going:
		_going = false                           # nothing is said about it
		_cross_on()
	if not _going:
		return
	if not alone and not _asked_word and world.way_out() > 0.42:
		_asked_word = true
		nb("90.16", 3.0)
	if not alone and not _at_edge and world.way_out() > 0.93:
		_at_edge = true
		nb("111.3", 1.5)
	if world.in_outside():
		_gone_out()


func _you_are_going() -> void:
	if not alone:
		await nb("111.1")
	if _going:
		await heard("60.3")
	if _going:
		await heard("111.2")


## You are in. The hall, the light and all the sound go, together.
func _gone_out() -> void:
	_can_leave = false
	_going = false
	_going_across = false
	_shift_gen += 1
	hud.fade_black(1.0, 0.0)
	sfx.blip("cut")
	_stop_voice()
	hud.reset()                                  # lets go of whatever was being asked
	hud.fade_black(1.0, 0.0)


func _outside() -> String:
	scene = "ch5 outside"
	ending = "outside"
	_can_leave = false
	hud.fade_black(1.0, 0.0)
	hud.set_chrome(false, 0.0)
	trace_on = false
	world.outside_begin()
	player.can_look = true
	player.can_move = false
	await wait(2.0)
	sfx.thin(1.0, 0.0)
	sfx.review(0.0, 0.0)
	sfx.outside(0.0, 0.0)
	sfx.silence(false, 0.0)
	hud.fade_black(0.0, 0.0)
	sfx.ping()
	await wait(1.2)
	await under("1.8")
	await until(func() -> bool: return world.outside_lights() >= 14)
	sfx.wide(1.0, 8.0)
	await under("1.9")
	await until(func() -> bool: return world.outside_lights() >= 45)
	await under("1.10")
	player.can_move = true
	await wait(30.0)                             # nothing is asked of you

	world.outside_behind(not alone)
	if not alone:
		_mark("111 note")
		world.outside_blink()
		sfx.from_afar("note", _behind())
		var again := clock + 10.0
		var give_up := clock + 24.0
		while not world.outside_seen_behind() and clock < give_up:
			await get_tree().process_frame
			if clock > again:
				again = INF
				world.outside_blink()
				sfx.from_afar("note", _behind())
		await wait(2.0)
		_mark("111 found")
		world.outside_shut(12.0)
		await wait(3.4)
		await heard("91.26")
		await until(func() -> bool: return world._os_shut_t >= 12.0 * 0.68 or not world._os_on)
		sfx.from_afar("land", _behind())
		await heard("91.27")
		await until(func() -> bool: return not world._os_on or world._os_shut_t >= 12.0 * 0.76)
		sfx.from_afar("shut_off", _behind())
		alone = true
		await wait(2.5)
	else:
		_mark("111 rooms")
		var give_up := clock + 30.0
		await until(func() -> bool: return world.outside_seen_behind() or clock > give_up)
		await wait(2.0)
		await world.outside_shut(6.0)
	await wait(5.0)
	await _think("111.4")
	await wait(3.0)
	await _think("111.5")
	await wait(5.0)
	await under("111.6")
	await wait(8.0)                              # the time it always took
	_mark("111 last picture")
	await wait(3.0)
	hud.fade_black(1.0, 0.0)
	sfx.blip("cut")
	await wait(2.0)
	return ""


## Which way the two small rooms are.
func _behind() -> float:
	var at: Vector3 = world._os_back.global_position
	return atan2(-(at.x - player.position.x), -(at.z - player.position.z))


## In words, and there is nothing for them to go into.
func _think(id: String) -> void:
	_mark(id)
	sfx.blip("word")
	await hud.word(T(id))


# ------------------------------------------------------------------ jumping to a part

func _set_up_later(at: int) -> void:
	await super(at)                              # as at the end of chapter 4, and still dark
	if at < AT_CH5_NIGHT:
		return
	ch4_on = false
	if not alone:
		for w: String in lost.duplicate():
			lost.erase(w)
			kept.append(w)
	while "we" in world.under_words() or world.RED in world.under_words():
		world.surface_oldest(0.0)
	if at in [AT_CH5_NIGHT, AT_CH5_NIGHT_ALONE, AT_CH5_REVIEW, AT_CH5_REVIEW_ALONE]:
		return
	ch5_on = true
	_ready_for_review()
	_review_begins(true)
	player.place(0.0, -58.0, 0.0)
	var told := at != AT_CH5_RELEASED
	_told_them = told
	for i in (3 if at == AT_CH5_EMPTY else 4):
		review.append("aloud" if told else "smaller")
		var text := T(REVIEW[i][1] + ("a" if told else "b")).format({"n": number})
		_said.append(text)
		hud.trace_add(text, "ok", "")
	if at in [AT_CH5_FLOOR, AT_CH5_GOODBYE]:
		world.cross_begin()
		_going_across = true
		_cross_on(CROSS[3], 0.1)
	if at in [AT_CH5_GOODBYE, AT_CH5_UPDATE, AT_CH5_WAKING]:
		for id in _what_is_down_there():
			_said.append(_whole(id))
		said_up = 5
		_clear_under()
		hud.set_under_slots(0, 5)
		sfx.thin(1.0, 0.0)
		world.hall_redraw(5, 0.0)
	if at == AT_CH5_WAKING:
		_alive = false
		_place_taken = false
		_stand_in_the_corridor("112.15")
		_nothing_left()
		return                                   # it wakes from black
	if at in [AT_CH5_OUTSIDE, AT_CH5_OUTSIDE_ALONE]:
		player.place(0.0, -104.0, 0.0)
		return
	_lift_black(1.0)
