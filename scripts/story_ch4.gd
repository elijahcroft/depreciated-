extends "res://scripts/story_0413.gd"
## Chapter 4: they look under the floor. The staging of sections 100 to 108; the words are in
## res://story/ch4_DRAFT.txt. It carries on from both ends of chapter 3:
## `alone` (next door is gone) or not (you named yourself, and it has most of your words).

const LIGHT_TAKES := 9.0         # each way
const LIGHT_STAYS := 4.0
const LIGHT_RESTS := 8.0         # alone: between the rooms
const COUNT := ["102.8", "102.9", "102.10", "102.11", "102.12", "102.13"]
const KEEP_SECONDS := 20.0       # its word waits this long for you to take it
const RED_SECONDS := 15.0        # and its light, before the slow one comes through
const ANSWER_HOLD := 1.0         # holding E at their screen, for the answer
const RUN_BACK := 5.0            # after the hit: how long the light takes to reach you
const SCREEN_SECONDS := 45.0     # you can leave their screen alone
const BEHIND_YOU := 8.0          # the light, from the door of the picture to the figure's back
const NTH := ["1ST", "2ND", "3RD", "4TH"]
const QUESTIONS := [["104.1", "104.2", "104.3"], ["104.10", "104.11", "104.12"], ["104.14", "104.14", "104.15"]]

var ch4_on := false              # the working day of chapter 4
var ch4_round := 0               # 0 to 2 the shift, 3 under the floor, 4 to 6 the questions
var theirs := ""                 # what you are keeping for next door: "we", "red" (its light), or ""
var red_sent := false            # you sent its light home
var used_screen := false         # you saw what is planned for tomorrow
var asked_yes := [false, false, false]
var deep: Array[String] = []     # hidden before today: still down there, but it takes no room any more
var _looks := 0                  # how often the light has landed on you today
var _black_open := false
var _told_darker := false
var _word_asked := ""            # the word the question with the hole is about
var _on_floor := ""              # what is lying on your floor for you to take: "we" or "red"
var _we_back := false            # it rolled home when you were shut off
var _red_waits := false          # it lies at your feet, to be sent home
var _refused := false            # you did not take it
var _no_more_questions := false
var _searched_today := false
var _page_up := false            # their screen, with the answer on it
var _picture := 0                # their camera is on your screen: 2 or 3
var _passing := false
var _lost_it_in_four := false     # you named yourself, and it was shut off all the same


# ------------------------------------------------------------------ who is asked for what

func _later_chapters(at: int) -> void:
	if at < AT_CH4_EVENING_ALONE:
		await _chapter_four(at)
	if at <= AT_CH4_EVENING:
		await _evening()


func _still(gen: int) -> bool:
	return gen == _shift_gen and (ch4_on or not _reached)


func _process(delta: float) -> void:
	super(delta)
	if ch4_on:
		_ch4_frame(delta)
	if scene == "ch4 evening":
		_night_frame(delta)


func _other_prompt() -> String:
	if _over_it():
		return "E   keep it"
	return "E   send it back" if _red_waits and world.near_red() else ""


## You are standing over what next door left on your floor.
func _over_it() -> bool:
	return _on_floor == "we" and world.near_catch() or _on_floor == "red" and world.near_red()


func use() -> void:
	if _over_it():
		_take_it()
	elif _red_waits and world.near_red():
		_red_waits = false
	else:
		super()


func _show_places() -> void:
	var used := hidden.size() + (1 if theirs != "" else 0)
	hud.set_under_slots(mini(used, under_room), under_room)
	if theirs != "":
		hud.set_kept("warm" if theirs == "we" else "red")


# ------------------------------------------------------------------ the day

func _chapter_four(at: int) -> void:
	_start_day()
	if at <= AT_CH4:
		await _wake_up()
	if at < AT_CH4_SCREEN:
		while true:
			_shift_gen += 1
			await _day(_shift_gen)
			if not _dying:
				break
			await until(func() -> bool: return not _dying)
		_shift_gen += 1
		await _day_over()
	await _screen_again()


## The hall as it is on the last working day.
func _start_day() -> void:
	scene = "ch4 waking"
	ch4_on = true
	phase = ""
	_reach = 0.0
	tasks_done = 0
	ch4_round = 0
	_flags_on = true
	trace_on = true
	if deep.is_empty():
		deep.assign(hidden)                      # what you hid before today does not take a place
		for t in hidden:
			world.surface_oldest(0.0)
		hidden.clear()
	world.set_night(false)
	sfx.night(false)
	world.set_review(false)
	world.set_door(false)
	sfx.door_tone(0.0, 0.0)
	world.set_work_area(true)
	world.set_trade(true)
	world.set_lab_names(true)
	world.set_terminal(false)
	world.set_glitch(0.0)
	world.set_clarity(1.0, 0.0)
	_gaze("away", 0.0)
	_where_are_they("between")
	hud.set_watch(0.0, 0.0)
	hud.set_chrome(true, 0.0)
	hud.trace_head("ckpt-%d" % number)
	hud.set_status(_status())
	_show_flags()
	_show_places()
	sfx.tension(0.2)
	sfx.dread(0.3, 4.0)
	world.next_count("" if alone else T("96.2").get_slice("8", 0).strip_edges())


func _lift_black(seconds: float) -> void:
	player.can_look = true
	player.can_move = true
	sfx.silence(false, 1.0)
	hud.fade_black(0.0, seconds)


func _wake_up() -> void:
	var spot := _clear_spot(Vector2(0.0, -58.0))
	player.place(spot.x, spot.y, 0.0)
	_ask(_make_task())
	_lift_black(2.0)
	if alone:
		await wait(1.2)
		_its_light_comes()
		await heard("100.2")
		await heard("100.3")
		await _keep_the_red()
	else:
		await _talk(-1, [1.0, "101.1", "101.2", "101.3", "101.4"])
		var r := await _reply(-1, "101.5a", "101.5b")
		await _talk(-1, ["101.6"] if r == 0 else ["101.7"])
		await _talk(-1, ["101.8", "101.9"])


## A slow light goes through the dark room, and pushes something small and red out ahead of it.
func _its_light_comes() -> void:
	sfx.clearing(7.0)
	world.red_come(6.0)
	await wait(2.2)
	sfx.blip("red_come")


## You have fifteen seconds before the slow light comes through.
func _keep_the_red() -> void:
	await until(func() -> bool: return world.red_resting())
	_on_floor = "red"
	await under("100.4")
	hud.hint(T("100.5"), RED_SECONDS)
	var end := clock + RED_SECONDS
	await until(func() -> bool: return _on_floor == "" or clock > end)
	if _on_floor != "":
		_on_floor = ""
		world.red_out(1.2)
		sfx.blip("red_out")
		await wait(1.0)


## E, over what lies on your floor.
func _take_it() -> void:
	theirs = _on_floor
	_on_floor = ""
	hud.hint("")
	sfx.blip("sink")
	if theirs == "red":
		world.red_keep()
	else:
		_read_it_first()
	_show_places()
	_told_room = true


## Its word: it rises, you read it, and it goes down first in the row.
func _read_it_first() -> void:
	world.catch_return(0.25)
	world.word_come("we", 0.5)
	await until(func() -> bool: return "we" in world.under_words())
	world.under_first("we")


## One life of the day. Stops as soon as you are shut off.
func _day(gen: int) -> void:
	_show_flags()
	world.under_follow(true)
	if _we_back:
		_we_back = false
		scene = "ch4 floor"
		if not await _talk(gen, [0.6, "112.4"]) or not await _offer_we(gen):
			return
	while _still(gen) and ch4_round < 7 and not _no_more_questions:
		var now := ch4_round
		match now:
			0, 1, 2:
				scene = "ch4 shift"
				await _shift_round(gen, now)
			3:
				scene = "ch4 floor"
				if alone:
					await _they_look_under_yours(gen)
				else:
					await _they_look_under_its(gen)
			_:
				scene = "ch4 questions"
				await _question_round(gen, now - 4)
		if not _still(gen):
			return
		ch4_round = now + 1


func _day_over() -> void:
	_let_go()
	_close_answer()
	_clear_question()
	_open_black(false)
	world.neighbour_task("", PackedStringArray())
	world.under_follow(false)
	if _gaze_state != "away":
		_gaze("away" if alone else "leaving", 2.5)
	_watch_next_door(false)
	phase = ""
	_where_are_they("")
	await wait(2.5)
	ch4_on = false


# ---- the light

## It is on its way to you, it lands, and it is counted. False if this life is over.
func _comes_to_you(gen: int) -> bool:
	if alone and ch4_round in [3, 5]:            # it used to say who was next. not every time
		_a_hole()
		if not await _pass(gen, 2.0):
			return false
	_light_to_you(LIGHT_TAKES)
	if not alone:
		nb("54.1", 0.9)
	if hole and not _settled and (not alone or ch4_round == 1):
		_its_help(gen)
	if not await _lands(gen):
		return false
	_light_on_you()
	_count_it()
	_open_black(true)
	if _up:
		tasks_done += 1
		if not _settled:
			_awaiting_answer = false
			_flag("13.16", "did not answer")
	return _still(gen)


## It leaves you. Your next question goes up as soon as it is somewhere else.
func _leaves_you(gen: int, next: Dictionary, looks_under := false) -> bool:
	_open_black(false)
	_clear_question()
	if alone:
		if phase == "on":
			_gaze("leaving", 2.5)
			phase = "leaving"
			_where_are_they("between")
			if not await _pass(gen, 2.5):
				return false
		_light_between()
		if not next.is_empty():
			_ask4(next)
		return await _pass(gen, LIGHT_RESTS)
	if phase == "on" or looks_under:
		var its := _make_task()
		world.neighbour_task(its["sign"], its["values"])
		_light_to_next(LIGHT_TAKES)
		nb("54.2", 0.9)
		if not await _lands(gen):
			return false
		_light_on_next()
		if not next.is_empty():
			_ask4(next)
		if looks_under:
			return _still(gen)
		if not await _pass(gen, LIGHT_STAYS):
			return false
	elif not next.is_empty():
		_ask4(next)                              # you have just woken: nobody is looking at anyone
	_light_between()
	return _still(gen)


func _ask4(t: Dictionary) -> void:
	_word_asked = t.get("word", "")
	_ask(t)
	if alone and hole:
		world.set_terminal(true)
		_if_lost(_asked_at)


## One number each time it lands. Nothing waits for it, and none is missing. Alone, it stops at five.
func _count_it() -> void:
	_looks += 1
	var i := _looks - 1
	if i < (5 if alone else 6):
		_mark(COUNT[i])
		sfx.blip("under")
		hud.under(T(COUNT[i]), 0.8)
	if _looks >= 2 and not _told_darker:
		_look_down_there()


## Once, if you are facing it. If you never are, it is said the last time the light lands.
func _look_down_there() -> void:
	var gen := _shift_gen
	await wait(1.9)
	if gen != _shift_gen or _told_darker or not _black_open:
		return
	if world.facing_outside() or ch4_round >= 6:
		_told_darker = true
		_enqueue(func() -> void: await under("102.14"))


## The black at the far end is open while they look at you, and only while you stay where you are.
func _open_black(on: bool) -> void:
	if on == _black_open:
		return
	_black_open = on
	world.outside(1.0 if on else 0.0, 1.5 if on else 0.5)
	sfx.outside(1.0 if on else 0.0, 1.5 if on else 0.5)


# ------------------------------------------------------------------ 102. the shift

func _shift_round(gen: int, n: int) -> void:
	if n == 0:
		if not _up:
			_ask4(_make_task())
	else:
		if not await _leaves_you(gen, _hole4()):
			return
		if n == 2 and not alone and _once("102.2"):
			if not await _talk(gen, [0.4, "102.2"]) or await _reply(gen, "102.3") < 0 or not await _talk(gen, ["102.4", "102.5"]):
				return
	if await _comes_to_you(gen):
		await _pass(gen, LIGHT_STAYS)


## choose: ____   One of the words you do not have. There are never more than two holes in the answers.
func _hole4() -> Dictionary:
	if lost.is_empty():
		return _make_task()
	var gone: Array = lost.duplicate()
	gone.shuffle()
	gone = gone.slice(0, 2)
	var words: Array = gone.duplicate()
	for w in kept:
		if words.size() < 3:
			words.append(w)
	while words.size() < 4:
		words.append(str(randi_range(11, 98)))
	words.shuffle()
	var shown := PackedStringArray()
	for w: String in words:
		shown.append("____" if w in lost else w)
	return {"sign": T("15.1"), "values": shown, "correct": words.find(gone[0]), "hole": true, "word": gone[0]}


func _its_help(gen: int) -> void:
	if await _pass(gen, 2.0) and not _settled:
		if alone:
			_a_hole()                            # nothing comes under the wall
		else:
			_send_help(gen)


func _take_answer() -> void:
	if not ch4_on:
		super()
		return
	_right = _answer == task_correct
	sfx.blip("right" if _right else "wrong")
	hud.trace_add("task %d" % (tasks_done + 1), _time_note(clock - _asked_at) if _right else T("14.21"), "" if _right else "flag")
	_settled = true
	_awaiting_answer = false
	world.set_highlight(_answer)
	if not _right:
		_flag("14.21", "wrong answer", false)
	elif hole and not alone and _word_asked in lost:
		_word_comes_home(_word_asked)


## The word you picked comes under the wall and is yours again.
func _word_comes_home(word: String) -> void:
	await _bring(word)
	if _once("102.1") and not alone:
		await nb("102.1")


func _bring(word: String) -> void:
	world.word_come(word, HELP_CROSS)
	sfx.help_light(true)
	await wait(HELP_OVER)
	sfx.blip("help_overshoot")
	await wait(HELP_CROSS - HELP_OVER)
	sfx.blip("help_land")
	await wait(1.2)
	lost.erase(word)
	if not (word in kept):
		kept.append(word)
	hud.set_warm_word(word)


## Alone, on the first question with a hole in it, you wait for help that does not come.
func _if_lost(asked: float) -> void:
	await wait(LIGHT_RESTS if _told.get("102.6", false) else 5.0)
	if ch4_on and _up and _asked_at == asked and not _settled and _reach == 0.0 and not _page_up and not _dying and _once("102.6"):
		_enqueue(func() -> void: await under("102.6"))


# ---- every frame of the day

func _ch4_frame(delta: float) -> void:
	if _awaiting_answer and _answer >= 0:
		_take_answer()
	if _dying:
		return
	if _black_open and not world.in_work_area():
		_open_black(false)                       # it is only open while you are where they want you
	if phase == "on" and not _look_flagged and clock - _landed_at > GRACE and not world.in_work_area():
		_flag("5.14", "left its place")
	# the answers are on their screen
	if not alone:
		return
	var at_it: bool = holding and world.near_terminal()
	if _page_up:
		if not at_it:
			_close_answer()
		return
	if at_it and _gaze_state == "on":
		if _reach == 0.0:
			_reach = 0.001
			_enqueue(func() -> void: await under("14.32", 1.4))
		return
	_reach = minf(1.0, _reach + delta / ANSWER_HOLD) if at_it and _up and hole else maxf(0.0, _reach - delta * 2.5)
	world.terminal_reach(_reach)
	hud.hold(_reach)
	sfx.reach(_reach)
	if _reach >= 1.0:
		_reach = 0.0
		_page_up = true
		hud.hold(0.0)
		sfx.reach(0.0)
		world.terminal_reach(0.0)
		_mark("102.7")
		sfx.blip("screen_line")
		hud.page_answer(T("102.7").format({"nth": NTH[task_correct]}))


func _close_answer() -> void:
	if _page_up:
		_page_up = false
		hud.page_close()


# ------------------------------------------------------------------ 103. they look under the floor

## You watch it happen next door, and then it asks you to keep something.
func _they_look_under_its(gen: int) -> void:
	if not await _leaves_you(gen, {}, true):
		return
	await _pass(gen, 1.0)
	world.search_next_door(8.0)
	sfx.search_next_door(8.0)
	if not await _talk(gen, ["103.1", "103.2", "103.3", "103.4", 0.6]):
		return
	_light_between()
	if not await _talk(gen, [0.8, "103.5", "103.6", "103.7"]):
		return
	var r := await _reply(gen, "103.8a", "103.8b")
	if r < 0 or (r == 1 and not await _talk(gen, ["103.9"])):
		return
	await _offer_we(gen)


## Its word comes under the wall and lies there. Twenty seconds, and it goes back.
func _offer_we(gen: int) -> bool:
	world.catch_roll(Vector3(-2.4, 0.0, -59.0), 2.6)
	sfx.blip("catch_roll")
	await until(func() -> bool: return world.catch_resting() or not _still(gen))
	if not _still(gen):
		return false
	sfx.blip("catch_rest")
	_on_floor = "we"
	hud.hint(T("100.5"), KEEP_SECONDS)
	var end := clock + KEEP_SECONDS
	while _on_floor != "" and clock < end:
		await get_tree().process_frame
		if not _still(gen):
			_on_floor = ""
			world.catch_return()
			return false
	if _on_floor != "":
		_on_floor = ""
		_refused = true
		world.catch_return()
		sfx.blip("catch_send")
		return await _pass(gen, 2.0)
	return await _talk(gen, [0.8, "103.10", "103.11"])


## Alone, it is your floor, and it is only a look.
func _they_look_under_yours(gen: int) -> void:
	if not await _leaves_you(gen, {}) or not await _comes_to_you(gen):
		return
	if not await _pass(gen, 1.0):
		return
	_look_flagged = true
	_one_slow_pass(gen, 8.0)
	await _talk(gen, ["103.12", "103.13", "103.14"])
	while _passing and _still(gen):
		await get_tree().process_frame
	await _pass(gen, 1.0)


## One bar, as slow as they come. It does not reach you, whatever you do.
func _one_slow_pass(gen: int, seconds: float) -> void:
	_passing = true
	world.search(1, seconds, false)
	sfx.search(true)
	while world.search_running() and _still(gen):
		await get_tree().process_frame
		_bars_heard()
		if world.search_soon() >= 0.0 and world.search_soon() < 0.9 or world.search_touching():
			break
	world.search_clear(0.8)
	sfx.search(false)
	_passing = false


# ------------------------------------------------------------------ 104. three questions

func _question_round(gen: int, n: int) -> void:
	if _refused and not alone:
		# it had to keep its word itself, and they find it
		if not await _leaves_you(gen, {}, true):
			return
		await _pass(gen, 1.0)
		world.search_next_door(6.0)
		sfx.search_next_door(6.0)
		if await _pass(gen, 4.0):
			await _they_found_it()
		return
	if phase == "on":
		if not await _leaves_you(gen, _make_task()):
			return
	elif not _up:
		_ask4(_make_task())
	if not await _comes_to_you(gen) or not await _pass(gen, 1.6):
		return
	_clear_question()
	var ids: Array = QUESTIONS[n]
	var id: String = ids[2]
	_look_flagged = true                         # they are asking you something: standing still is not judged now
	_mark(ids[1] if alone else ids[0])
	sfx.blip("op")
	await hud.ask(T(ids[1] if alone else ids[0]))
	if not _still(gen):
		return
	_mark(id)
	sfx.blip("choice")
	var r: int = await hud.choose(T(id + "a"), T(id + "b"), 18.0)
	if not _still(gen):
		return
	sfx.blip("pick")
	asked_yes[n] = r == 0
	match r:
		0:
			await _said_yes(gen, n, id)
		1:
			await say(id + "b")
			if _still(gen):
				await _they_search(gen, n)
		_:
			await _kept_it_under(id + "c")
	if not _still(gen) or _no_more_questions:
		return
	if n == 2 and theirs == "we":
		_open_black(false)
		_light_to_next(LIGHT_TAKES)
		if not await _talk(gen, [1.0, "104.19"]) or await _reply(gen, "104.20") < 0:
			return
		if _searched_today:
			await _talk(gen, ["104.21"])
		return
	await _pass(gen, 1.0)


func _said_yes(gen: int, n: int, id: String) -> void:
	if n == 1 and alone:
		await say(id + "a", -1.0, T("104.13"))   # the second hand. no flag, and nobody looks
		return
	if n != 1 and theirs != "":
		await say(id + "a")
		if _still(gen):
			await _they_found_it()
		return
	await say(id + "a", -1.0, T("104.13"), "flag")
	if _still(gen):
		_flag("104.13", "said yes", false)


## It leaves a gap, they get nothing, and it takes a place. With no place left, the oldest thing goes.
func _kept_it_under(id: String) -> void:
	gaps += 1
	gap_ids.append(hud.trace_add("— gap %.1f s —" % randf_range(2.0, 4.5), "note · latency", "gap"))
	var gen := _shift_gen
	var full := hidden.size() + (1 if theirs != "" else 0) >= under_room
	var text := T(id)
	world.add_under_light(text)
	sfx.blip("sink")
	hidden.append(text)
	_was_hidden(id, text)
	if not full:
		_show_places()
	if not await _it_types_it(gen, text):
		return
	if not full:
		await _pass(gen, 2.0)
		return
	if theirs != "":
		await under("2.18", 1.2)
		if _still(gen):
			await _they_found_it()
	else:
		await _surface()
		_show_places()


## The first time today, once it has sunk: the panel begins to type it, stops, and takes it back.
## No flag. Nobody says anything about it.
func _it_types_it(gen: int, text: String) -> bool:
	if not _once("leak"):
		return true
	if not await _pass(gen, 1.4):
		return false
	_mark("104 leak")
	_leak_keys(2)
	await hud.trace_leak(text, 2)
	return await _pass(gen, 1.0)


## Two small keys as it comes, and one for each letter as it goes.
func _leak_keys(letters: int) -> void:
	sfx.blip("key")
	await wait(0.07)
	sfx.blip("key")
	await wait(hud.LEAK_STAY + letters / hud.WORD_CPS - 0.07)
	for i in letters:
		sfx.blip("key")
		await wait(1.0 / hud.LEAK_BACK_CPS)


# ---- the search

## The first: one slow bar. The second: they look, and nothing comes. The third: two that cross, and
## one of them stops a step from your light, and thinks about it.
func _they_search(gen: int, n: int) -> void:
	if _once("104.4"):
		await heard("104.4")                     # only the first time. after that they just do it
	else:
		await wait(0.8)
	if not _still(gen):
		return
	_gaze_state = "on"
	var through := true
	if n == 1:
		sfx.search(true)
		world.search(0, 6.0)
		if not await _pass(gen, 6.0):
			return
		sfx.search(false)
	else:
		_searched_today = true
		if alone and _once("104.5"):                # together, next door calls it
			hud.hint(T("104.5"), 6.0)
		if n == 0 and not alone:
			_it_calls_it(gen)
		if n == 0:
			through = await _search_once(1, 8.0, false)
		else:
			through = await _search_once(3, 12.0, true)
	if not _still(gen):
		return
	if not through:
		if theirs != "":
			await _they_found_it()
		elif not hidden.is_empty():
			await _surface(true)
			_show_places()
		return
	if n < 2:
		if _once("104.9"):
			await _talk(gen, ["104.9"])
	else:
		await _talk(gen, ["104.16", "104.17", "104.18"])


## Next door can hear where it is.
func _it_calls_it(gen: int) -> void:
	nb("104.6", 1.6)
	await wait(0.5)
	while _still(gen) and world.search_running():
		var soon: float = world.search_soon()
		if soon >= 0.0 and soon < 1.1:
			nb("104.7", 1.2)
			break
		await get_tree().process_frame
	while _still(gen) and world.search_running() and world.search_soon() >= 0.0:
		await get_tree().process_frame
	await _pass(gen, 0.9)
	if _still(gen) and theirs != "":
		nb("104.8", 1.2)


# ------------------------------------------------------------------ 105. if they find it

func _they_found_it() -> void:
	var what := theirs if theirs != "" else "we"
	var from_you := theirs != ""
	theirs = ""
	_look_flagged = true
	if flags == 0:
		flags = 1                                # it is on your count, but it is not what shuts you off
		_show_flags()
	sfx.blip("caught")
	if alone:
		world.surface_oldest(1.6)
		sfx.blip("red_out")
		_show_places()
		hud.trace_add("—", T("105.10"), "recovered")
		await wait(1.6)
		await _talk(_shift_gen, ["105.11", "105.12"])
		return
	if from_you:
		world.surface_oldest(3.0)
		_show_places()
		hud.trace_add(what, T("105.1"), "recovered_warm")
		sfx.blip("trace")
		await wait(1.6)
	_no_more_questions = true
	await _talk(-1, ["105.2", "105.3"])
	await _talk(-1, ["105.4"])
	_open_black(false)

	# Nine seconds. You can run to the wall with it.
	phase = "leaving"
	_gaze("leaving", LIGHT_TAKES)
	_where_are_they("to_next", LIGHT_TAKES)
	_watch_next_door(false)
	var lands := clock + LIGHT_TAKES
	nb("105.5", 1.0)
	await wait(1.4)
	await _reply(-1, "105.6a", "105.6b", 3.0)
	nb("105.7", 1.2)
	await wait(1.6)
	await _reply(-1, "105.8", "", 2.5)
	nb("105.9", 4.0)
	await wait(maxf(1.0, lands - clock))
	_quiet()                                     # in the middle of a word
	_watch_next_door(true)
	_where_are_they("next")
	_shut_it_off()
	await wait(2.9 + 4.0)
	_gaze("away", 0.0)
	_watch_next_door(false)
	phase = ""
	sfx.silence(false, 1.5)
	await wait(0.8)

	# From here on you are alone.
	_its_light_comes()
	await heard("100.2")
	await heard("100.3")
	await _keep_the_red()


## It is shut off as in chapter 3. Nothing next door answers after this.
func _shut_it_off() -> void:
	alone = true
	_lost_it_in_four = true
	knows_we = false
	sfx.blip("shut_off")
	world.neighbour_end()
	_where_are_they("")


# ---- being shut off yourself

## Its word rolls home by itself. Its light cannot: it is read like everything else.
func _what_is_not_yours(full: bool) -> void:
	_on_floor = ""
	if not ch4_on:
		return
	_close_answer()
	_open_black(false)
	if theirs == "we":
		theirs = ""
		_we_back = true
		hud.set_kept("")
		_show_places()
		world.surface_oldest(0.0)
		world.catch_roll(world.under_position(), 0.4)
		world.catch_return(1.6)
		sfx.blip("catch_send")
		if full:
			await wait(1.6)
	elif theirs == "red":
		theirs = ""
		world.surface_oldest(1.0 if full else 0.0)
		_show_places()
		hud.trace_add("—", T("105.10"), "recovered")
		if full:
			await wait(1.6)
	for text in deep:
		_no_longer_hidden(text, "read")
		if full:
			hud.trace_add(text, T("2.19"), "recovered")
	deep.clear()


func _tell_the_new_one() -> void:
	if not ch4_on:
		await super()
	elif not alone and not _we_back:
		await super()


# ------------------------------------------------------------------ 106. their screen

func _screen_again() -> void:
	scene = "ch4 screen"
	ch4_on = false
	phase = ""
	_reach = 0.0
	_where_are_they("")
	world.set_terminal(true)
	sfx.dread(0.5, 6.0)
	if not alone:
		await _talk(-1, ["106.1"] + (["106.2"] if _reached and _deaths == 0 else []) + ["106.3"])
	# You can leave it alone. If you hold E, keep holding.
	var end := clock + SCREEN_SECONDS
	var stage := 0
	while clock < end and stage < 5:
		await get_tree().process_frame
		var on: bool = holding and world.near_terminal()
		_reach = minf(1.0, _reach + get_process_delta_time() / 1.0) if on else maxf(0.0, _reach - get_process_delta_time() * 2.5)
		world.terminal_reach(_reach)
		hud.hold(_reach)
		sfx.reach(_reach)
		if _reach >= 1.0:
			_reach = 0.0
			hud.hold(0.0)
			sfx.reach(0.0)
			world.terminal_reach(0.0)
			sfx.blip("break_in")
			stage = await _through_it(stage)
			end = maxf(end, clock + 20.0)
	world.terminal_reach(0.0)
	hud.hold(0.0)
	sfx.reach(0.0)
	if stage >= 5:
		return
	await wait(1.0)


## Let time go by while E is held. False as soon as you let go.
func _holding_for(seconds: float) -> bool:
	var end := clock + seconds
	while clock < end:
		await get_tree().process_frame
		if not holding:
			return false
	return true


## What their screen shows, for as long as you hold on. Returns how far you got, and starts from there
## the next time. 5: it is over.
func _through_it(stage: int) -> int:
	player.can_move = false
	if stage == 0:
		var page := PackedStringArray()
		for id: String in ["106.4", "106.5", "106.6"] + (["112.7"] if alone else []) + ["106.7"]:
			page.append(T(id))
		_mark("106.4")
		_page_state = "open"
		sfx.typing(true)
		(func() -> void:
			await hud.page(page)
			if _page_state == "open":
				_page_state = "typed").call()
		while _page_state == "open" and holding:
			await get_tree().process_frame
		sfx.typing(false)
		var read := _page_state == "typed"
		if read:
			used_screen = true
			read = await _holding_for(1.6)
		_page_state = ""
		if not read:
			hud.page_close()
			player.can_move = true
			return 0
		stage = 1
	player.can_look = false
	hud.set_chrome(false, 0.0)
	_picture = 2
	_mark("106.7")
	world.camera_desks(true)
	sfx.blip("cam_on")
	sfx.desks(true)
	hud.camera_label(" ")                       # the picture carries its own name; this only puts the dot away
	hud.page_cut()
	stage = await _the_desks(stage)
	if stage < 4:
		sfx.blip("cam_off")
		sfx.camera_room(false)
		world.camera_desks(false)
		_picture_off()
		player.can_look = true
		player.can_move = true
		return stage
	await _the_picture_of_you()
	return 5


## Row after row of them. They look up, and they are not interested.
func _the_desks(stage: int) -> int:
	if stage <= 1:
		if not await _holding_for(5.0):
			return 1
		if _once("106.8"):
			under("106.8")
			if not await _holding_for(3.4):
				return 1
		if _once("106.9"):
			_mark("106.9")
			sfx.desks_line(3.5)
			world.desks_write(T("106.9"), 3.5)
			hud.word_over(T("106.9"), 3.5, 1.5)
			if not await _holding_for(3.5):
				return 2
	if stage <= 2:
		sfx.blip("desks_stop")
		world.desks_type(false)
		if not await _holding_for(2.0):
			return 2
		_mark("106.9 heads")
		sfx.blip("desks_look")
		world.desks_look()
		if not await _holding_for(1.1):
			return 3
		sfx.desks_resume(2.5)                    # they were not interested
		world.desks_down(2.5)
		world.desks_type(true)
		if not await _holding_for(2.5):
			return 3
	if not await _holding_for(10.0):             # ordinary typing. you start to breathe
		return 3
	return 4


## A dark hall, from high in a corner. Whoever is standing at the screen has their back to you.
func _the_picture_of_you() -> void:
	_picture = 3
	_mark("106.10")
	sfx.blip("cam_switch")
	sfx.camera_self(true)
	world.camera_self(true)
	hud.camera_label(" ")
	var start := clock
	var let_go := false
	var said := false
	var lit := -1.0
	var called := 0
	while true:
		await get_tree().process_frame
		if not holding:
			let_go = true
			break
		if not said and clock - start > 0.8 and (world.self_moves() >= 2 or clock - start > 4.0):
			said = true
			start = clock
			under("106.11")
		elif said and lit < 0.0 and clock - start > 4.0:
			lit = clock
			_mark("106.11 light")
			world.self_light(BEHIND_YOU)
		elif lit >= 0.0:
			if not alone and called < 2 and clock - lit > [1.5, 4.0][called]:
				_far_nb(["106.12", "106.13"][called])
				called += 1
			if clock - lit > BEHIND_YOU:
				break
	# Everything arrives at once.
	_mark("106.14 hit")
	_picture_off()
	world.camera_self(false)
	sfx.blip("let_go")
	sfx.gaze_weight(1.0)
	player.can_look = true
	player.can_move = true
	phase = "returning"
	_gaze_state = "returning"
	_watch(1.0, 0.0)
	_where_are_they("to_you", RUN_BACK)
	var home := false
	if let_go:
		world.gaze("hunting", RUN_BACK)
		sfx.gaze("hunting", RUN_BACK)
		var end := clock + RUN_BACK
		while clock < end and not world.in_work_area():
			await get_tree().process_frame
		home = world.in_work_area()
		if home:
			await wait(maxf(0.0, minf(end - clock, 1.6)))
	phase = "on"
	_gaze("on")
	_where_are_they("you")
	if home:
		await _talk(-1, [0.8, "106.16", "106.15"])
	else:
		# this one never shuts you off, and it never shows as the second
		if flags == 0:
			flags = 1
			_show_flags()
		sfx.blip("caught")
		hud.trace_add("—", T("5.14"), "flag")
		await _talk(-1, [0.8, "106.14" if _reached else "106.17", "106.15"])
	phase = ""
	_watch(0.0, 2.0)
	_gaze("away", 2.0)
	_where_are_they("")
	sfx.tension(0.1)
	sfx.dread(0.2, 3.0)
	await wait(3.0)


## Their camera is on your screen, and the mouse turns it.
func in_picture() -> bool:
	return _picture > 0


# ------------------------------------------------------------------ 107 and 108. evening

func _evening() -> void:
	scene = "ch4 evening"
	ch4_on = false
	_open_black(false)
	_make_night()
	_page_state = ""
	world.set_terminal(true)
	if alone:
		await _evening_alone()
	else:
		await _evening_together()
	hud.fade_black(1.0, 2.0)
	await wait(2.6)


func _evening_together() -> void:
	await wait(3.0)
	_throw(Vector2(-2.6, -59.2), 2.4)
	await wait(2.0)
	if used_screen:
		await _talk(-1, ["107.1"])
		if await _reply(-1, "107.2a", "107.2b") == 0:
			await _talk(-1, ["107.3"])
		else:
			await _talk(-1, ["107.4"])
			await _reply(-1, "107.5")
			await _talk(-1, [0.6])
	await _sent_back()
	await wait(1.0)
	await _talk(-1, ["107.6"])
	await until(func() -> bool: return world.near_wall())
	theirs = ""
	hud.set_kept("")
	_show_places()
	world.surface_oldest(0.0)
	world.offer_word("we")
	_giving = 0.0
	_offer_up = true
	await until(func() -> bool: return not _offer_up)
	hud.hold(0.0)
	sfx.blip("send_go")
	sfx.send(0.0)
	world.offer_go(3.0)
	await wait(3.0)
	sfx.blip("send_land")
	# and any of yours it still has come the other way
	for word: String in lost.duplicate():
		await _bring(word)
		await wait(1.0)
	await _talk(-1, [0.6, "107.7", 1.6])

	_throw(Vector2(3.6, -60.6), 2.2)
	await wait(1.0)
	await _sent_back()
	await wait(1.4)
	_throw(Vector2(-3.8, -57.8), 3.4)            # too far, as always
	await _talk(-1, [1.4, "107.8"])
	await _reply(-1, "107.9")
	await _talk(-1, ["107.10", "107.11"])
	await _sent_back()
	await wait(1.6)
	_throw(Vector2(4.8, -58.2), 2.0)
	await _sent_back()
	await wait(1.8)
	await _talk(-1, ["107.12", "107.13", 4.0, "107.14", 2.0])


func _evening_alone() -> void:
	await wait(3.0)
	_a_hole()                                    # where its first throw would have been
	await wait(3.0)
	await _talk(-1, ["108.1", 1.0, "108.3", 1.5])
	if theirs != "red":
		await wait(15.0)                         # you can still walk to the wall. there is nothing to press
		return
	# It comes up by the wall, and it is yours to send home.
	theirs = ""
	hud.set_kept("")
	_show_places()
	await world.red_rise(2.0)
	_red_waits = true
	hud.hint(T("108.2"), 12.0)
	var give_up := clock + 60.0
	await until(func() -> bool: return not _red_waits or clock > give_up)
	red_sent = not _red_waits
	_red_waits = false
	if not red_sent:
		return
	sfx.blip("red_send")
	world.red_send(3.9)
	await wait(5.0 + 8.0)                        # you can hear it stop. nothing comes back
	var end := clock + 12.0
	await until(func() -> bool: return clock > end or absf(angle_difference(player.yaw, PI / 2.0)) > 1.4)


# ------------------------------------------------------------------ jumping to a part

func _set_up_later(at: int) -> void:
	alone = at in ALONE_PARTS
	named = "lab 1" if alone else "lab 2"
	if alone:
		world.neighbour_gone()
	else:
		# you said it was you, and it cost you everything but one word
		forgot = true
		knows_we = false
		under_room = 2
		for h in record:
			h["state"] = "burned"
		hidden.clear()
		note_left = ""
		free_thought = ""
		for i in range(world.under_words().size(), 0, -1):
			world.surface_oldest(0.0)
		var words := label_lines("6.5")
		kept.assign([kept[0]])
		lost.clear()
		for w: String in words:
			if not (w in kept):
				lost.append(w)
		hud.set_warm_word("")
		_stand_in_the_corridor("112.14")
		number = 15
		hud.trace_clear()
	_start_day()
	if at >= AT_CH4_SEARCH:
		if at != AT_CH4_QUESTIONS_ALONE and not alone:
			for i in 2:                              # two of your words are home again
				var w: String = lost.pop_back()
				kept.append(w)
				hud.set_warm_word(w)
		_looks = 3
		ch4_round = 3
	if at in [AT_CH4_QUESTIONS, AT_CH4_QUESTIONS_ALONE]:
		ch4_round = 4
	if at >= AT_CH4_SCREEN:
		used_screen = true
		_looks = 6
	if at >= AT_CH4_QUESTIONS:
		theirs = "red" if alone else "we"
		_put_theirs_under()
		_show_places()
	player.place(0.0, -58.0, 0.0)
	if at < AT_CH4_SCREEN:
		if at > AT_CH4:
			_lift_black(1.0)
	elif at < AT_CH5_NIGHT:
		_lift_black(1.0)


## Its thing goes under your floor, and first in the row: the first to be found.
func _put_theirs_under() -> void:
	var word: String = "we" if theirs == "we" else world.RED
	world.add_under_light(word)
	world.under_first(word)


## Next door, from outside the picture.
func _far_nb(id: String) -> void:
	_mark(id)
	sfx.blip("neighbour_outside")
	hud.neighbour_say(T(id), 1.6)



func _picture_off() -> void:
	_picture = 0
	hud.camera_label("")
	hud.set_chrome(true, 0.0)
