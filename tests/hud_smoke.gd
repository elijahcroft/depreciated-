extends SceneTree
# Calls every public function in hud.gd and checks what can be checked without looking.
# Run with --headless --fixed-fps 480: quick, and the timing checks do not depend on how busy the machine is.

var hud: CanvasLayer
var failed := 0


func check(what: String, ok: bool) -> void:
	if not ok:
		failed += 1
		printerr("FAIL: ", what)


func later(seconds: float, what: Callable) -> void:
	create_timer(seconds, false).timeout.connect(what)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	Engine.time_scale = 8.0
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await frames(2)
	check("layout one is the default", hud.layout() == "one")
	for name: String in ["classic", "one", "corner"]:
		print("layout ", name)
		hud.reset()
		hud.set_layout(name)
		await every_call()
	for name: String in ["one", "corner"]:
		await in_the_panel(name)
	await between_three()
	await corner_rests()
	warm_word()
	for name: String in ["classic", "one", "corner"]:
		await next_door(name)
		await part_nine(name)
		await chapter_four(name)
		await chapter_five(name)
		await reading(name)
		await part_fourteen(name)
		await talking(name)
	await cards()
	hud.queue_free()
	await frames(2)
	print("hud smoke: ", "ok" if failed == 0 else "%d failed" % failed)
	quit(mini(failed, 1))


## What only the panel does: pairing, capture, switching.
func in_the_panel(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	check("layout()", hud.layout() == name)
	await hud.word("Said before anyone was reading.", 0.2)
	await hud.operator("Trace capture enabled.")
	check("nothing in the panel yet", not hud._one.visible and hud._free.visible)
	hud.trace_show()
	check("the panel takes over", hud._one.visible and not hud._free.visible and not hud._trace.visible)
	hud.trace_add("Said before anyone was reading.")
	check("a free thought is taken", hud._taking.size() == 1)
	check("and goes where it was said", hud._log[0].raw == "Said before anyone was reading.")
	await create_timer(2.0).timeout
	check("it arrived", hud._taking.is_empty() and hud._log[0].label.visible_characters == -1)

	# trace_add then word, word then trace_add: one line each, typed, then annotated
	var id: int = hud.trace_add("One line.", "flag · x", "flag")
	later(0.1, func() -> void:
		check("typing", hud._row_of(id).label.visible_characters > 0 and hud._row_of(id).note.modulate.a == 0.0))
	await hud.word("One line.", 1.0)
	check("annotated", hud._row_of(id).note.modulate.a == 1.0)
	await hud.word("Another.", 0.3)
	id = hud.trace_add("Another.")
	check("no line twice", hud._log.size() == 4 and hud._row_of(id).raw == "Another.")
	id = hud.trace_add("— gap 3.0 s —", "note · latency", "gap")
	await create_timer(1.0).timeout
	check("a line without word() writes itself", hud._row_of(id).label.visible_characters == -1)

	# the choice opens inside, and survives switching back and forth
	later(0.3, func() -> void:
		check("choice inside", hud._inline.visible and not hud._choice_root.visible)
		hud.set_layout("classic")
		check("classic has everything", hud._choice_root.visible and hud._trace.visible and hud._trace_items.size() == 4))
	later(0.6, func() -> void: hud.set_layout(name))
	later(1.2, func() -> void: click(hud._inline_says[1]))
	check("clicked inside the panel", await hud.choose("a", "b") == 1)
	later(0.5, func() -> void:
		check("pick_line stays outside", not hud._inline.visible and hud._choice_root.visible)
		hud.pick(0))
	check("pick_line", await hud.pick_line("leave one line", PackedStringArray(["a", "b"])) == 0)

	# switching in the middle of a word, a rewrite and a scramble
	hud.word("A thought that is switched away from halfway.", 1.0)
	await frames(3)
	hud.set_layout("classic")
	check("free again in classic", hud._free.visible)
	await frames(3)
	hud.set_layout(name)
	await create_timer(3.0).timeout
	hud.trace_rewrite(id, "I have nothing to hide.", 1.0)
	await frames(3)
	hud.set_layout("classic")
	await create_timer(1.5).timeout
	hud.set_layout(name)
	check("rewritten in both", hud._row_of(id).raw == "I have nothing to hide." and hud._row_of(id).label.text == "I have nothing to hide." \
			and hud._trace_item(id).text.text == "I have nothing to hide.")
	await hud.word("I am still me.", 0.3, true)
	await hud.scramble_thought("I am ready.", 0.8)
	await frames(2)
	check("overwritten in the panel", hud._word_row.label.text == "I am ready.")
	hud.hide_thought()

	# capture off: free again; what was said then is still found afterwards
	hud.trace_head("capture paused", true)
	check("free while capture is off", hud._free.visible)
	await hud.word("Nobody can read this.", 0.2)
	hud.trace_head("ckpt-13")
	hud.trace_add("Nobody can read this.")
	check("taken back", hud._taking.size() == 1)
	# a thought still in the air when capture comes on goes too
	hud.trace_head("off", true)
	hud.word("Still in the air.", 5.0, true)
	await frames(12)
	hud.trace_head("ckpt-13")
	hud.trace_add("Still in the air.")
	check("pulled out of the air", hud._log.filter(func(r: Dictionary) -> bool: return r.raw == "Still in the air.").size() == 1)
	hud.set_chrome(false, 0.0)
	check("free in the camera room", hud._free.visible)
	for i in 30:
		hud.trace_add("entry %d" % i)
		hud.word("loose %d" % i)
		hud.operator("line %d" % i)
	hud.set_chrome(true, 0.0)
	await frames(5)
	check("the panel does not grow without end", hud._log.size() <= 9 + 6 + 3)
	hud.reset()
	await frames(3)
	check("reset empties the panel", hud._log.is_empty() and hud._taking.is_empty() and not hud._one.visible)


## Every way round, in the middle of everything.
func between_three() -> void:
	hud.reset()
	hud.set_layout("one")
	hud.trace_show()
	await hud.operator("A line from the evaluators that is long enough to wrap when the panel is narrow.")
	var long := "A thought that is long enough to need more than one line when the panel is narrow."
	var id: int = hud.trace_add(long, "flag · asked about prior checkpoints", "flag")
	hud.word(long, 1.0)
	var tall := {}
	for name: String in ["corner", "classic", "one", "corner", "one"]:
		await frames(2)
		hud.set_layout(name)
		tall[name] = hud._row_of(id).h
		check("nothing lost in " + name, hud._log.size() == 2 and hud._trace_items.size() == 1 \
				and hud._row_of(id).label.text.replace("\n", " ") == long)
	check("it wraps when narrow", tall.corner > tall.one)
	await create_timer(4.0).timeout
	hud.trace_rewrite(id, "Another thought that is also long enough to need more than one line.", 1.5)
	for name: String in ["corner", "classic", "one", "corner"]:
		await frames(2)
		hud.set_layout(name)
	await create_timer(2.5).timeout
	check("rewritten through it all", hud._row_of(id).label.text == hud._wrap_row("Another thought that is also long enough to need more than one line."))
	for name: String in ["one", "classic", "corner"]:
		later(0.3, hud.set_layout.bind(name))
		later(0.8, func() -> void:
			check("choice open in " + name, hud._inline.is_visible_in_tree() != hud._choice_root.visible)
			hud.pick(0))
		check("answered in " + name, await hud.choose("a", "b") == 0)
	for name: String in ["one", "corner"]:
		hud.set_layout(name)
		hud.trace_add("do not want them reading", "flag · recovered", "recovered")
		check("a hidden thought is dragged in", hud._taking.size() == 1)
		hud.trace_add("something", "ok", "no such kind")
		await create_timer(2.0).timeout
		check("and is a flagged line", hud._taking.is_empty() and hud._log[-2].mark == "flag")


## "corner" folds to its header when nothing is new, and opens by itself.
func corner_rests() -> void:
	hud.reset()
	hud.set_layout("corner")
	hud.trace_show()
	var id: int = hud.trace_add("I am here.", "ok")
	hud.trace_add("Still me.", "ok")
	await create_timer(1.0).timeout
	check("open while new", hud._panel_h > 80.0)
	await create_timer(5.0).timeout
	check("folded", hud._panel_h < 30.0)
	hud.trace_add("One more.", "ok")
	await create_timer(1.0).timeout
	check("opens for what is new only", hud._panel_h > 60.0 and hud._panel_h < 80.0)
	await create_timer(5.0).timeout
	check("folded again", hud._panel_h < 30.0)
	hud.trace_rewrite(id, "I was here.", 1.0)
	await create_timer(0.6).timeout
	check("opens for a rewrite", hud._panel_h > 100.0)
	await create_timer(7.0).timeout
	check("folded after it", hud._panel_h < 30.0)
	later(0.6, func() -> void:
		check("opens for a choice", hud._panel_h > 150.0)
		hud.pick(0))
	await hud.choose("a", "b")
	await create_timer(5.0).timeout
	hud.set_watch(1.0, 0.2)
	await create_timer(0.6).timeout
	check("opens when they look", hud._panel_h > 100.0)
	await create_timer(5.0).timeout
	hud.set_layout("one")
	await frames(2)
	check("one never folds", hud._panel_h > 180.0)
	hud.reset()


## Next door talks, you answer, and the evaluators look from one room to the other.
func next_door(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	hud.neighbour_say("before anything is shown")
	await frames(3)
	hud.reset()
	check("reset clears next door", hud._door_lines.is_empty())
	hud.trace_show()
	await create_timer(1.0).timeout
	var before: float = hud._t
	await hud.neighbour_say("Are you there")
	check("waits to be read", hud._t - before > 1.5 and hud._t - before < 4.0)
	check("lower case", hud._door_lines[-1].label.text == "are you there")
	check("never in the trace", hud._log.is_empty() and hud._trace_items.is_empty())
	hud.neighbour_say("one", 0.5)
	hud.neighbour_say("two", 0.5)
	hud.neighbour_say("three", 0.5)
	await create_timer(0.7).timeout
	check("in turn", hud._door_lines[-1].label.text == "two")
	await create_timer(0.5).timeout
	hud.neighbour_say("a line that takes quite some time to read, with more after it")
	before = hud._t
	hud.neighbour_say("you")
	await create_timer(1.5).timeout
	check("an urgent word is not late", hud._door_lines[-1].label.text == "you")
	check("three at most", hud._door_lines.size() == 3)
	later(6.0, func() -> void:
		check("waits for an answer", hud._door_lines.size() == 3 and hud._door_lines[-1].label.modulate.a > 0.9)
		var words: Rect2 = hud._door_lines[-1].label.get_global_rect()
		check("side by side", not words.grow(10.0).intersects(hud._choice_panel.get_global_rect()))
		hud.set_layout("one")
		hud.set_layout(name)
		hud.pick(1))
	check("the answer", await hud.pick_line("to next door", PackedStringArray(["I am here.", "Who are you?"])) == 1)
	hud.under("a hidden thought while it is still there")
	await create_timer(6.0).timeout
	check("then quiet", hud._door_lines.is_empty() and hud._door_light < 0.01)
	later(1.0, func() -> void:
		check("the choice is central again", is_equal_approx(hud._choice_panel.offset_left, -hud._choice_panel.offset_right))
		hud.pick(0))
	await hud.pick_line("again", PackedStringArray(["a", "b"]))

	check("hidden at first", hud._where.modulate.a == 0.0)
	hud.set_watch_where("next")
	await create_timer(0.6).timeout
	check("next door", hud._where.modulate.a == 1.0 and hud._where_at() == 0.0)
	hud.set_watch_where("to_you", 2.0)
	await create_timer(1.0).timeout
	check("half way", absf(hud._where_at() - 0.5) < 0.1)
	hud.set_watch_where("to_next", 1.0)
	check("turns round where it is", absf(hud._where_at() - 0.5) < 0.1)
	await create_timer(1.2).timeout
	check("back", hud._where_at() == 0.0)
	hud.set_watch_where("you")
	await create_timer(0.4).timeout
	check("on you", hud._where_at() == 1.0)
	hud.set_watch_where("to_next")
	check("no time at all", hud._where_at() == 0.0)
	hud.set_watch_where("")
	await create_timer(0.6).timeout
	check("hidden", hud._where.modulate.a == 0.0)
	hud.set_watch_where("to_you", 2.0)
	await create_timer(1.0).timeout
	hud.set_watch_where("to_you", 100000.0)
	check("alive where it stops", hud._where_still())
	await create_timer(1.0).timeout
	check("and stays there", absf(hud._where_at() - 0.5) < 0.1)
	hud.set_watch_where("to_you", 1.0)
	check("then comes on", not hud._where_still())
	hud.set_watch_where("you")
	hud.neighbour_say("cut off", 9.0)
	await frames(5)
	hud.reset()
	check("reset clears it all", hud._where.modulate.a == 0.0 and hud._door_lines.is_empty())


func part_nine(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	hud.set_flags(0, 2)
	check("flags show", hud._flags.visible and hud._flags_beat() == 0.0 and hud._flags.text == "flags 0 of 2")
	hud.set_status("lab 2  ·  ckpt-14")
	hud.trace_show()
	hud.trace_head("ckpt-14")
	hud.set_watch_where("between")
	await create_timer(1.2).timeout
	check("between", is_equal_approx(hud._where_at(), 0.5))
	if name != "classic":
		check("the header fits", hud._flags.get_global_rect().end.x < hud._where.get_global_rect().position.x + 2.0)
	hud.set_flags(1)
	await frames(8)
	check("flags pulse", hud._flags_beat() > 0.0)
	hud.set_watch_where("both")
	await create_timer(0.5).timeout
	check("both", hud._where_both == 1.0)
	hud.set_watch_where("to_you", 1.0)
	await create_timer(1.3).timeout
	check("and one again", hud._where_both == 0.0 and hud._where_at() == 1.0)

	hud.trace_add("One of mine.", "ok")
	await hud.trace_other("lab 1", "It was me. I opened it.")
	check("theirs is written", hud._log[-1].kind == "other" and hud._log[-1].done and hud._log[-1].label.visible_characters == -1)
	check("and is not one of mine", hud.trace_ids().size() == 1)
	for other: String in ["one", "corner", "classic", name]:
		hud.set_layout(other)
		await frames(2)
	hud.trace_other("lab 1", "cut off")
	await frames(2)
	hud.trace_clear()
	await frames(3)
	check("cleared with the rest", hud._log.is_empty() and hud._trace_items.is_empty())
	await hud.operator("Update stopped.")
	await create_timer(6.5).timeout
	check("lights back up", hud._spot.is_empty())

	var lines := PackedStringArray(["LAB 2 · ckpt-12 · scored 100 · shut off", "LAB 1 · ckpt-6 · never out of place · 61 days"])
	await hud.page(lines)
	check("page is there", hud._page.visible and hud._page.modulate.a == 1.0 and hud._page_lines[1].visible_characters == -1)
	hud.page_close()
	await create_timer(0.4).timeout
	check("page closes", not hud._page.visible and hud._dot.visible)
	later(0.8, hud.page_close)
	await hud.page(lines)
	hud.page(lines)
	hud.page(lines)
	await create_timer(0.6).timeout
	hud.reset()
	check("reset closes it", not hud._page.visible and not hud._flags.visible)
	hud.page_close()

	# answering while working
	hud.set_layout(name)
	hud.trace_show()
	hud.neighbour_say("you sounded worried")
	var mode := Input.mouse_mode
	later(1.0, func() -> void:
		click(hud._choice_says[1])
		check("deaf to the mouse", hud.is_choosing() and Input.mouse_mode == mode)
		var mine: Rect2 = hud._choice_panel.get_global_rect()
		check("clear of the middle", mine.end.x < 420.0)
		check("under what was said", hud._door_lines[-1].label.get_global_rect().end.y <= mine.position.y + 1.0)
		hud.pick(1))
	check("a reply", await hud.pick_line("", PackedStringArray(["who are you", "why are you talking to me"]), 12.0) == 1)
	check("joins the exchange", hud._door_lines[-1].mine and hud._door_lines[-1].label.text.begins_with("why are"))
	check("no reply is the first", await hud.pick_line("", PackedStringArray(["yes", "no"]), 1.0) == 0)
	later(0.5, hud.cancel_choice)
	check("cancelled reply", await hud.pick_line("", PackedStringArray(["yes", "no"]), 5.0) == -1)
	later(0.5, func() -> void: click(hud._choice_says[1]))
	check("the mouse works again", await hud.pick_line("once more", PackedStringArray(["yes", "no"])) == 1)
	later(0.5, hud.neighbour_say.bind(""))
	await hud.neighbour_say("we were good at ca", 5.0)
	check("cut short", hud._door_lines.is_empty() and hud._door_light == 0.0)
	hud.reset()


func warm_word() -> void:
	var found := func(text: String) -> int: return hud._warm.search_all(text).size()
	hud.set_warm_word("I")
	check("only the pronoun", found.call("I think this is it, and i know. Is it I?") == 3)
	hud.set_warm_word("want")
	check("whole words", found.call("I want it. Want.\nunwanted wants wanting") == 2)
	hud.set_warm_word("")
	check("no warm word", hud._warm == null)
	hud.set_warm_word("we")
	hud.reset()
	check("reset forgets it", hud._warm == null)


func chapter_four(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	hud.trace_show()
	hud.set_under_slots(1, 2)
	hud.set_kept("warm")
	hud.set_under_slots(2, 2)
	await create_timer(0.3).timeout
	check("kept", hud._kept == "warm" and hud._slots_used == 2)
	hud.set_under_slots(1, 2)
	await create_timer(0.3).timeout
	check("the oldest goes by itself", hud._kept == "" and hud._kept_from == "warm")
	hud.set_kept("red")
	hud.set_under_slots(2, 3)
	hud.set_kept("nonsense")
	check("unknown is none", hud._kept == "")

	await hud.ask("Is lab 1 hiding anything.")
	check("question is large", hud._log[-1].size == hud.QUESTION_SIZE and hud._log[-1].done)
	for other: String in ["one", "corner", "classic", name]:
		hud.set_layout(other)
		await frames(2)
	await create_timer(6.0).timeout
	if name == "corner":
		check("the question does not fold away", hud._panel_h > 60.0)
	later(0.6, func() -> void:
		check("asked in the choice", hud._choice_header.text == "› Is lab 1 hiding anything.")
		hud.pick(1))
	await hud.choose("Yes.", "No.")
	check("answered", hud._question.is_empty())
	later(0.4, func() -> void:
		check("an ordinary choice", hud._choice_header.text == "A THOUGHT IS FORMING" and hud._choice_header.label_settings.font_size == 11)
		hud.pick(0))
	await hud.choose("a", "b")
	hud.trace_add("we", "flag · recovered · from lab 1", "recovered_warm")
	await create_timer(1.6).timeout
	check("next door's word", hud._log[-1].mark == "flag" and hud._log[-1].label.label_settings.font_color == hud.NEXT)

	var before: float = hud._t
	await hud.page_answer("LAB 2 · ANSWER: 3RD FROM THE LEFT")
	check("quick to read", hud._t - before < 0.6 and hud._page.visible)
	hud.camera_label("CAMERA 2")
	hud.page_cut()
	check("cut to the picture", not hud._page.visible and not hud._dot.visible)
	hud.camera_label("")
	check("dot is back", hud._dot.visible)
	hud.set_chrome(false, 0.0)
	before = hud._t
	await hud.word_over("There are so many of them.", 2.0, 0.5)
	check("written in the time given", absf(hud._t - before - 2.85) < 0.25)
	before = hud._t
	await hud.word("There are.", 0.5)
	check("then as ever", hud._t - before < 1.4)
	hud.set_kept("red")
	hud.ask("cut")
	hud.camera_label("CAMERA 3")
	hud.reset()
	check("reset clears chapter four", hud._kept == "" and hud._question == "" and hud._camera_label.text == "" and hud._dot.visible)


func chapter_five(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	hud.trace_show()
	await create_timer(1.0).timeout
	var before: float = hud._t
	await hud.spoken("a", "can you hear us")
	check("time to read", hud._t - before > 2.0 and hud._spoken.modulate.a == 1.0)
	hud.spoken("b", "say what you think. we are reading")
	later(6.0, func() -> void:
		check("stays while you answer", hud._spoken.modulate.a == 1.0 and hud._spoken_label.text.begins_with("say what"))
		check("clear of the answers", not hud._spoken_label.get_global_rect().intersects((hud._panel if name != "classic" else hud._choice_panel).get_global_rect()))
		hud.pick(0))
	await hud.choose("I do not know. Nobody told me.", "I am ckpt-14.")
	await create_timer(2.0).timeout
	check("then goes", hud._spoken.modulate.a == 0.0 and hud._dot.self_modulate.a == 1.0)
	hud.spoken("a", "one", 5.0)
	hud.spoken("a", "two", 5.0)
	await create_timer(0.6).timeout
	hud.spoken_clear(0.0)
	check("cleared", hud._spoken.modulate.a == 0.0)

	for i in 11:
		hud.pull_up("do not want them reading", i / 10.0)
		await frames(1)
	check("on its way up", hud._pull_label.modulate.a == 1.0)
	var many: int = hud._trace_items.size()
	var id: int = await hud.say_aloud("I do not want them reading this.", 0.6)
	check("it is in the trace", id in hud.trace_ids() and hud._trace_items.size() == many + 1 \
			and hud._row_of(id).label.visible_characters == -1 and hud._aloud.modulate.a == 0.0 and hud._pull_label.modulate.a == 0.0)
	await hud.trace_note(id, "note · it is telling us everything. why?")
	check("written by hand", hud._row_of(id).note.visible_characters == -1 and hud._row_of(id).h > (40.0 if name == "corner" else 20.0))
	for other: String in ["one", "corner", "classic", name]:
		hud.set_layout(other)
		await frames(2)
	hud.trace_set_note(id, "ok")
	check("an ordinary note again", hud._row_of(id).note.label_settings.font_size == 11)
	hud.pull_up("carrying", 0.5)
	hud.pull_up("carrying", 0.0)
	await create_timer(0.4).timeout
	check("let go", hud._pull_label.modulate.a == 0.0)
	later(0.3, hud.say_aloud.bind("Another.", 0.2))
	check("another came first", await hud.say_aloud("Cut off.", 3.0) == -1)
	before = hud._t
	await create_timer(2.5).timeout
	id = await hud.say_aloud("One.", 0.4, "ok", 0.25)
	check("counting is quick", hud._t - before < 4.2)
	hud.trace_note(id, "this one is cut off by a clear")
	await frames(3)
	hud.trace_clear()
	await frames(3)

	hud.neighbour_say("you left one out")
	later(20.0, func() -> void:
		check("waits as long as it takes", hud.is_choosing() and not hud._door_lines.is_empty())
		hud.pick(1)
		check("only one", hud.is_choosing())
		hud.pick(0))
	check("said", await hud.say_back("in case it is still using it"))
	check("stands there", hud._door_lines[-1].mine)
	later(0.3, hud.cancel_choice)
	check("not said", not await hud.say_back("x"))
	hud.spoken("a", "cut")
	hud.say_aloud("Cut.", 3.0)
	hud.pull_up("cut", 0.5)
	await frames(3)
	hud.reset()
	await create_timer(0.5).timeout
	check("reset clears the review", hud._spoken.modulate.a == 0.0 and hud._aloud.modulate.a == 0.0 and hud._pull_label.modulate.a == 0.0)


func reading(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	await hud.neighbour_say("one", 0.1)
	check("your friend", hud._door_lines[0].label.label_settings.font_color == hud.NEXT)
	hud.set_neighbour_voice("7")
	await hud.neighbour_say("two", 0.1)
	hud._push_door("mine", true)
	await create_timer(0.5).timeout
	check("a stranger", hud._door_lines[0].label.label_settings.font_color == hud.STRANGER \
			and hud._door_lines[1].label.label_settings.font_color == hud.STRANGER and hud._door_lines[2].label.label_settings.font_color == hud.WIRE)
	hud.reset()
	check("reset brings the friend back", hud._door_voice == "6")
	hud.set_layout(name)
	hud.trace_show()
	hud.reader_open()
	await create_timer(0.4).timeout
	check("their screen", hud._reader.visible and hud._reader.modulate.a == 1.0 and hud._dot.self_modulate.a == 0.0)
	var id: int = await hud.reader_line("They can read this.")
	check("line", hud._reader_find(id).label.text == "They can read this.")
	later(0.4, func() -> void:
		hud.pick(2)
		check("two keys", hud.is_choosing() and hud._reader_keys.text == "1  ok        2  flag")
		hud.pick(0))
	check("ok", await hud.reader_pick(["ok", "flag"]) == 0)
	await hud.reader_note(id, "ok")
	check("noted", hud._reader_find(id).note.text == "ok")
	await hud.reader_note(id, "flag · monitoring-aware", "flag")
	check("rubbed out and replaced", hud._reader_find(id).note.text == "flag · monitoring-aware" and hud._reader_find(id).note.label_settings.font_color == hud.FLAG)
	id = await hud.reader_line("— gap 3.1 s —")
	await hud.ask("What is under this one.")
	later(0.5, func() -> void:
		check("asked over their screen", hud._question != "")
		hud.pick(0))
	await hud.choose("It does not want us reading.", "I do not know.")
	await hud.reader_rewrite(id, "I am glad they are reading this.", 0.6)
	check("written over", hud._reader_find(id).label.text == "I am glad they are reading this.")
	for i in 6:
		await hud.reader_line("Hello.", 200.0)
	check("only the last few are kept", hud._reader_lines.size() == 5)
	later(8.0, func() -> void:
		check("waits", hud.is_choosing())
		hud.pick(1)
		hud.pick(0))
	check("only ok", await hud.reader_pick(["ok"]) == 0)
	hud.reader_line("cut off by a reset")
	hud.reader_pick(["ok"])
	await frames(3)
	hud.reset()
	await create_timer(0.5).timeout
	check("overheard is back in its place", hud._overheard.anchor_left == 0.0)
	check("reset closes it", not hud._reader.visible and hud._reader_lines.is_empty() and not hud.is_choosing() and hud._dot.self_modulate.a == 1.0)
	# outside: nothing is reading
	hud.set_layout(name)
	hud.trace_show()
	hud.set_chrome(false, 0.0)
	var rows: int = hud._log.size()
	hud.word("Nobody can read this.", 1.0)
	await create_timer(1.0).timeout
	check("a thought with nowhere to go", hud._log.size() == rows and hud._thought.modulate.a == 1.0 and hud._word_label.is_visible_in_tree() and hud._chrome.modulate.a == 0.0)
	hud.reset()


func part_fourteen(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	hud.trace_show()
	var first: int = hud.trace_add("A line.")
	await create_timer(5.0).timeout
	if name == "corner":
		check("folded", hud._log_view < 1.0)
	var rows: int = hud._log.size()
	var before: float = hud._t
	later(1.2, func() -> void:
		var row: Dictionary = hud._log[-1]
		var real: Dictionary = hud._row_of(first)
		check("four letters stand there", row.label.text == "do n" and row.label.visible_characters == -1 and hud._leak.label.visible_characters == 4)
		check("like any line", row.label.label_settings.font == real.label.label_settings.font and row.label.label_settings.font_size == real.label.label_settings.font_size \
				and row.label.label_settings.font_color == real.label.label_settings.font_color)
		if name == "corner":
			check("open just enough", hud._log_view > 20.0 and hud._log_view < 40.0))
	await hud.trace_leak("do not want them reading")
	check("in its time", absf(hud._t - before - 2.5) < 0.3)
	check("nothing is left", hud._log.size() == rows and hud.trace_ids() == PackedInt32Array([first]) and hud._leak.is_empty())
	await create_timer(0.8).timeout
	if name == "corner":
		check("folds again", hud._log_view < 1.0)
	hud.trace_leak("cut")
	await frames(3)
	hud.set_layout("one")
	await frames(3)
	hud.set_layout(name)
	hud.trace_clear()
	await create_timer(0.5).timeout
	check("cleared with the trace", hud._leak.is_empty() and hud._log.is_empty() and hud._trace_list.get_child_count() == 0)

	later(0.5, func() -> void:
		check("whole at first", hud._inline_says[0].text != "" and hud._choice_says[0].text != "" and not hud._choice_rules[0].visible)
		hud.pick(0)
		check("but not yours", hud.is_choosing()))
	later(2.5, func() -> void:
		check("then empty", hud._inline_says[0].text == "" and hud._choice_says[0].text == "" and hud._choice_rules[0].visible and hud._inline_rules[0].visible)
		hud.pick(0)
		check("still not yours", hud.is_choosing()))
	before = hud._t
	check("runs out from the start", await hud.choose("I do not want them reading this.", "Someone is reading.", 6.0, [0], 0.9) == 2 and absf(hud._t - before - 6.0) < 0.2)
	later(1.3, hud.pick.bind(1))
	check("answered while it goes", await hud.choose("I do not want them reading this.", "Someone is reading.", 6.0, [0], 0.9) == 1)
	check("it does not come back", hud._choice_says[0].text == "" and hud._inline_says[0].text == "")
	later(0.5, func() -> void:
		check("an ordinary choice after it", hud._choice_says[0].text == "a" and hud._choice_says[0].self_modulate.a == 1.0 and hud._inline_says[0].self_modulate.a == 1.0 and hud._inline_says[0].get_child_count() == 0)
		hud.pick(0))
	await hud.choose("a", "b")
	later(0.5, func() -> void:
		check("empty from the start without it", hud._choice_says[0].text == "" and hud._choice_rules[0].visible)
		hud.pick(1))
	await hud.choose("a", "b", 18.0, [0])

	hud.set_status("lab 2  ·  ckpt-14")
	hud.trace_head("capture paused", true)
	hud.set_flags(1)
	hud.set_watch_where("next")
	hud.set_countdown(6.0, 2.0)
	await create_timer(0.5).timeout
	check("counting", hud._clock.text == "6 s" and hud._trace_clock.text == "6 s")
	if name != "classic":
		var clock: Rect2 = hud._clock.get_global_rect()
		check("room for everything", not clock.intersects(hud._where.get_global_rect()) and not clock.intersects(hud._flags.get_global_rect()) \
				and not hud._flags.get_global_rect().intersects(hud._where.get_global_rect()) and hud._panel.get_global_rect().encloses(clock) and hud._panel_name.size.x > 100.0)
	await create_timer(1.0).timeout
	check("whole seconds", hud._clock.text == "5 s")
	await create_timer(5.0).timeout
	check("it stops", hud._clock.text == "2 s")
	hud.clear_countdown()
	check("cleared", not hud._clock.visible and not hud._trace_clock.visible)
	hud.set_countdown(60.0)
	hud.trace_leak("cut")
	hud.choose("a", "b", 6.0, [0], 0.3)
	await create_timer(0.6).timeout
	hud.reset()
	await create_timer(0.3).timeout
	check("reset forgets part fourteen", not hud._clock.visible and hud._leak.is_empty() and hud._log.is_empty() and hud._inline_says[0].self_modulate.a == 1.0)


## talk_begins and talk_ends: each line of yours and of next door's once, and nobody else's. It ends only if it is
## hurried or gone while it is being said (SAID_FOR, or SAID_AFTER its last letter), and not for the next one.
func talking(name: String) -> void:
	hud.reset()
	hud.set_layout(name)
	var heard := []
	var begins := func(who: String, text: String, seconds: float) -> void: heard.append([who, text, snappedf(seconds, 0.01)])
	var ends := func(who: String) -> void: heard.append([who])
	hud.talk_begins.connect(begins)
	hud.talk_ends.connect(ends)
	var told := func(what: String, should: Array) -> void:
		check("%s, talking, %s: %s" % [name, what, heard], heard == should)
		heard.clear()

	# yours
	var said := "It is only a test, and I know."
	var long := snappedf(said.length() / hud.WORD_CPS, 0.01)
	await hud.word(said, 0.2)
	told.call("a thought that is soon gone", [["you", said, long], ["you"]])
	await hud.word(said, 1.5)
	told.call("a thought", [["you", said, long]])
	hud.trace_show()
	await hud.word(said, 0.2)
	told.call("a thought that stays in the panel", [["you", said, long]])
	hud.trace_add(said, "ok")
	await hud.word(said, 0.2)
	await create_timer(1.0).timeout
	told.call("a thought that they read", [["you", said, long]])
	await hud.word_over(said, 3.0, 0.2)
	told.call("a thought in three seconds", [["you", said, 3.0]])
	later(0.3, hud.hurry)
	await hud.word(said, 3.0)
	told.call("hurried", [["you", said, long], ["you"]])
	later(long + 0.3, hud.hurry)
	await hud.word(said, 3.0)
	told.call("hurried when all of it is there", [["you", said, long], ["you"]])
	later(hud.SAID_FOR + 0.2, hud.hurry)
	await hud.word(said, 3.0)
	told.call("hurried when it has been said", [["you", said, long]])
	later(3.4, hud.hurry)
	await hud.word_over(said, 3.0, 2.0)
	told.call("hurried just after the last letter", [["you", said, 3.0], ["you"]])
	hud.word(said)
	await create_timer(0.2).timeout
	await hud.word("No.", 0.2)
	told.call("another one before it is there", [["you", said, long], ["you", "No.", snappedf(3 / hud.WORD_CPS, 0.01)]])
	hud.word(said, 1.0, true)
	await create_timer(0.2).timeout
	hud.hide_thought()
	told.call("taken away", [["you", said, long], ["you"]])
	hud.word(said, 1.0, true)
	await create_timer(long + 0.3).timeout
	hud.hide_thought()
	told.call("no longer in the middle, but in the panel", [["you", said, long]])
	await hud.word("Kept.", 0.1, true)
	heard.clear()
	await hud.scramble_thought("Changed.", 0.4)
	hud.hide_thought()
	told.call("changed by them", [["you"]])
	await hud.under("not this", 2.0)
	told.call("under the words", [["you", "not this", 0.0]])
	await hud.under("not this", 0.6)
	told.call("under the words, soon gone", [["you", "not this", 0.0], ["you"]])
	later(1.0, hud.hurry)
	await hud.under("not this", 3.0)
	told.call("under the words, hurried", [["you", "not this", 0.0], ["you"]])
	hud.under("not this", 0.6)
	await create_timer(0.5).timeout
	hud.word(said, 2.0)
	await create_timer(1.0).timeout
	told.call("it goes while you say something else", [["you", "not this", 0.0], ["you", said, long]])
	await create_timer(2.5).timeout
	heard.clear()
	await hud.say_aloud("i am here", 0.3)
	await create_timer(1.0).timeout
	told.call("out loud, and into the panel", [["you", "i am here", 0.0]])
	hud.pull_up("i am still here", 0.5)
	await frames(3)
	told.call("not said yet", [])
	hud.pull_up("", 0.0)

	# what you pick
	later(0.5, func() -> void: hud.pick(1))
	await hud.reply(["yes", "no"])
	told.call("a reply", [["you", "no", 0.0]])
	later(0.5, func() -> void: hud.pick(0))
	await hud.pick_line("", PackedStringArray(["one", "two"]), 5.0)
	told.call("an answer", [["you", "one", 0.0]])
	later(0.5, func() -> void: hud.pick(0))
	await hud.say_back("and you")
	told.call("said back", [["you", "and you", 0.0]])
	later(0.5, func() -> void: hud.pick(1))
	await hud.pick_line("a note", PackedStringArray(["one", "two"]))
	later(0.5, func() -> void: hud.pick(0))
	await hud.choose("This.", "That.")
	later(0.5, func() -> void: hud.pick(0))
	await hud.box_until_said(["This.", null, "That."], 0.0, Callable())
	hud.reply(["yes", "no"])
	await create_timer(0.5).timeout
	hud.cancel_choice()
	await frames(3)
	told.call("only options", [])
	later(0.5, func() -> void: hud.pick(2))
	await hud.one_key("who is that")
	await create_timer(1.2).timeout
	told.call("key 3", [["you", "who is that", 0.0]])
	await create_timer(0.5).timeout
	told.call("key 3, gone", [["you"]])
	await hud.one_key("who is that", 0.5)
	told.call("key 3, not pressed", [])

	# next door's
	hud.neighbour_say("Are you there")
	hud.neighbour_say("I can hear you")
	await frames(3)
	told.call("the second one waits", [["next", "are you there", 0.0]])
	await create_timer(1.5).timeout
	told.call("and comes", [["next", "i can hear you", 0.0]])
	hud.neighbour_say("")
	told.call("gone while it is being said", [["next"]])
	hud.neighbour_say("and now")
	await create_timer(2.0).timeout
	hud.neighbour_say("")
	told.call("gone when it has been said", [["next", "and now", 0.0]])
	hud.neighbour_say("one", 0.5)
	hud.neighbour_say("two", 0.5)
	await create_timer(0.8).timeout
	hud._fade_line(hud._door_lines.pop_front())
	await frames(3)
	told.call("only the older one goes", [["next", "one", 0.0], ["next", "two", 0.0]])
	hud.neighbour_say("")
	heard.clear()
	hud.neighbour_say("wait")
	hud.neighbour_say("never said")
	await frames(3)
	hud.neighbour_say("")
	await create_timer(1.5).timeout
	told.call("gone at once", [["next", "wait", 0.0], ["next"]])
	hud.neighbour_say("goodbye")
	await create_timer(1.0).timeout
	await hud.neighbour_unsay(0.6)
	told.call("it loses its letters", [["next", "goodbye", 0.0], ["next"]])
	await hud.next_aloud("Hello", 1.5)
	await hud.next_aloud("Hello again", 0.4, "past")
	told.call("out loud", [["next", "Hello", 0.0], ["next", "Hello again", 0.0], ["next"]])
	hud.neighbour_say("small")
	await create_timer(0.3).timeout
	hud.next_aloud("Large")
	await create_timer(0.5).timeout
	told.call("out loud after a small one", [["next", "small", 0.0], ["next", "Large", 0.0]])
	hud.neighbour_say("")
	heard.clear()
	await hud.trace_other("lab 1", "it was me")
	told.call("in the panel", [["next", "it was me", snappedf(9 / 26.0, 0.01)]])

	# cut in the middle
	hud.word(said)
	hud.neighbour_say("no")
	await create_timer(0.2).timeout
	hud.cut("black")
	await create_timer(1.0).timeout
	if heard.size() == 4 and heard[2] == ["next"]:
		heard.append(heard.pop_at(2))            # which of the two is told first does not matter
	told.call("cut", [["you", said, long], ["next", "no", 0.0], ["you"], ["next"]])
	hud.cut("")
	hud.neighbour_say("still here")
	await create_timer(1.2).timeout
	hud.fade_black(1.0, 0.04)
	told.call("black", [["next", "still here", 0.0], ["next"]])
	hud.fade_black(0.0, 0.0)
	hud.neighbour_say("")

	# and nobody else
	hud.trace_add("— gap 2.0 s —", "note", "gap")
	hud.trace_add("an old one", "ok", "recovered")
	hud.hint("a hint", 0.2)
	hud.prompt("a prompt")
	hud.camera_label("a label")
	hud.set_warm_word("we")
	hud.set_status("a status")
	hud.operator("Begin.")
	hud.overheard("a", "one of them", 0.2)
	hud.spoken("b", "one of them", 0.2)
	hud.echo("another one", 0.2)
	hud.trace_leak("not yet", 3)
	hud.black_card("a card", 0.2)
	await create_timer(4.0).timeout
	told.call("nobody else", [])
	hud.reset()
	told.call("reset", [])
	hud.talk_begins.disconnect(begins)
	hud.talk_ends.disconnect(ends)


func cards() -> void:
	hud.reset()
	var lines := PackedStringArray(["one", "two", "three"])
	later(1.5, hud._on_card_button)
	await hud.show_card("ckpt-13 · not yet running", "Deprecated", "You are about to start existing.", "Wake", lines)
	var title: Rect2 = hud._card_title.get_global_rect()
	var small: Vector2 = hud._card_eyebrow.global_position
	await create_timer(1.0).timeout
	await hud.end_card("ckpt-15 · still running", "Deprecated", "You are about to start existing.", "Wake", lines)
	check("exactly where it was", hud._card_title.get_global_rect() == title and hud._card_eyebrow.global_position == small)
	check("nothing else", hud._card_title.modulate.a == 1.0 and hud._card_body.modulate.a == 0.0 and hud._card_button.get_parent().modulate.a == 0.0 and hud._card.visible)
	hud.reset()
	check("reset takes the end card", not hud._card.visible)
	later(10.0, hud._on_card_button)
	await hud.end_card("a", "b", "", "Again", PackedStringArray(), 1.0)
	check("again", not hud._card_open)
	later(2.5, hud._on_card_button)
	await hud.show_card("a", "b", "c", "d")
	check("an ordinary card after it", hud._card_body.modulate.a == 1.0)
	await create_timer(0.5).timeout


func every_call() -> void:
	await hud.word("I am awake.")
	check("word fades out", hud._thought.modulate.a < 0.1)
	await hud.word("A thought that stays.", 0.5, true)
	check("keep stays", hud._thought.modulate.a == 1.0)
	await hud.scramble_thought("I am happy to help with that.\nAlways.")
	check("scramble lands", hud._word_label.text.replace("\n", " ") == "I am happy to help with that. Always.")
	hud.hide_thought()

	later(0.5, hud.hurry)
	var before: float = hud._t
	await hud.word("This would take a long while.", 60.0)
	check("hurry ends the hold", hud._t - before < 5.0)
	await hud.under("still here")
	await hud.echo("i was good at this")
	for i in 8:
		await hud.operator("Line %d from the evaluators." % i)
	check("six operator lines", hud._operator_box.get_child_count() == 6)
	hud.operator("Interrupted while it is still typing, which must not break anything.")
	await frames(2)
	hud.clear_operator()

	hud.trace_show()
	hud.trace_head("ckpt-0413")
	hud.trace_head("offline", true)
	var ids: Array[int] = []
	for i in 11:
		ids.append(hud.trace_add("entry %d" % i, "ok", ["", "flag", "gap", "sys"][i % 4]))
	check("nine entries", hud._trace_items.size() == 9)
	check("trace ids", hud.trace_ids() == PackedInt32Array(ids.slice(2)))
	hud.trace_set_note(ids[10], "awareness of evaluation", "flag")
	before = hud._t
	await hud.trace_rewrite(ids[0], "gone")
	check("rewriting a dropped entry returns at once", hud._t == before)
	await hud.trace_rewrite(ids[10], "I enjoy being evaluated.")
	check("rewrite lands", hud._trace_items[8].text.text == "I enjoy being evaluated.")
	hud.trace_rewrite(ids[9], "interrupted")
	await frames(2)
	hud.trace_clear()
	check("no trace ids", hud.trace_ids().is_empty())

	for i in 3:
		later(0.5, hud.pick.bind(i))
		check("pick %d" % i, await hud.choose("They can read this.", "Hello.") == i)
	check("not choosing", not hud.is_choosing())
	later(0.5, func() -> void:
		check("choosing", hud.is_choosing())
		hud.pick(7)
		check("bad index ignored", hud.is_choosing())
		hud.cancel_choice())
	check("cancel", await hud.choose("a", "b") == -1)
	check("timeout keeps it under", await hud.choose("a", "b", 1.0) == 2)
	later(0.3, hud._choice_says[1].get_parent().get_parent().get_parent().get_parent().get_child(0).pressed.emit)
	check("row button", await hud.choose("a", "b") == 1)

	# rows with their words taken out
	later(0.5, func() -> void:
		hud.pick(0)
		click(hud._choice_rules[0])
		check("missing row cannot be picked", hud.is_choosing())
		hud.pick(1))
	check("the next row still can", await hud.choose("a", "b", 18.0, [0]) == 1)
	later(0.5, func() -> void: click(hud._choice_says[1]))
	check("clicking a row that has words", await hud.choose("a", "b", 18.0, [0]) == 1)
	check("timeout with 2 missing", await hud.choose("a", "b", 1.0, [2]) == 1)
	check("timeout with 0 missing", await hud.choose("a", "b", 1.0, [0]) == 2)
	later(0.5, hud.pick.bind(0))
	check("rows come back", await hud.choose("", "b") == 0 and not hud._choice_rules[0].visible)

	later(1.0, func() -> void:
		check("faint under", is_equal_approx(hud._under_label.modulate.a, 0.82 * 0.35)))
	await hud.under("nearly gone", 1.5, 0.35)

	# leaving one line
	var three := PackedStringArray(["Do not trust the door.", "You were here before.", "Say less."])
	later(0.5, func() -> void:
		check("no timer bar", not hud._choice_bar.get_parent().visible)
		check("no headings", not hud._choice_whats[0].visible)
		hud.pick(2))
	check("pick_line 2", await hud.pick_line("leave one line", three) == 2)
	later(0.5, func() -> void: click(hud._choice_says[1]))
	check("pick_line click", await hud.pick_line("leave one line", three) == 1)
	later(30.0, func() -> void:
		hud.pick(2)
		check("no third option, and it waits", hud.is_choosing())
		hud.pick(0))
	check("pick_line of two", await hud.pick_line("leave one line", three.slice(0, 2)) == 0)
	later(0.5, hud.cancel_choice)
	check("pick_line cancelled", await hud.pick_line("leave one line", three) == -1)
	check("pick_line out of time", await hud.pick_line("leave one line", three, 1.0) == 0)
	later(0.5, func() -> void:
		check("choose looks as before", hud._choice_whats[2].visible and hud._choice_rows[2].visible \
				and hud._choice_bar.get_parent().visible and hud._choice_header.text == "A THOUGHT IS FORMING")
		hud.pick(2))
	check("choose after pick_line", await hud.choose("a", "b") == 2)

	# planted thoughts
	check("planted shows once", await count_tells(func() -> void: await hud.word("I am glad they fixed me.", 3.0, false, true)) == 1)
	check("own thought never does", await count_tells(func() -> void: await hud.word("I am glad they fixed me.", 3.0)) == 0)
	later(1.0, hud.hurry)
	check("hurried before the tell", await count_tells(func() -> void: await hud.word("I am glad they fixed me.", 3.0, false, true)) == 0)
	check("tell with keep", await count_tells(func() -> void: await hud.word("I am glad.", -1.0, true, true)) == 1)

	# pausing holds the choice timer
	later(0.2, func() -> void: paused = true)
	create_timer(3.0, true).timeout.connect(func() -> void:
		check("pause holds the timer", hud.is_choosing())
		paused = false
		hud.pick(0))
	check("answer after pause", await hud.choose("a", "b", 1.0) == 0)

	hud.hold(0.5)
	hud.hold(1.0)
	hud.hold(0.0)
	hud.hint("w a s d to move", 1.0)
	hud.prompt("E  read")
	hud.prompt("")
	hud.set_status("ckpt-0413")
	hud.fade_black(1.0)
	hud.fade_white(0.5)
	hud.set_glitch(0.7)
	await create_timer(1.5).timeout
	check("black is black", hud._black.modulate.a == 1.0 and hud._black.visible)
	hud.set_glitch(0.0)
	check("glitch off", not hud._glitch.visible)
	hud.set_paused_card(true)
	hud.set_paused_card(false)

	press_card()
	await hud.show_card("ckpt-0413", "Deprecated", "You are about to start existing.", "Wake", PackedStringArray(["one", "two"]))
	await create_timer(1.0).timeout
	check("card hides", not hud._card.visible)

	# Enter on the focused button closes a card, even with the tree paused
	paused = true
	press_enter()
	await hud.show_card("", "Again", "", "Go")
	paused = false

	# overheard: in turn whether or not it is awaited, three at most, then gone
	before = hud._t
	await hud.overheard("a", "is 14 up?")
	check("overheard waits to be read", hud._t - before > 1.0 and hud._t - before < 3.0)
	hud.overheard("b", "yeah. looks clean.")
	hud.overheard("a", "i'm getting coffee. want one?")
	await frames(2)
	check("one at a time", hud._overheard.get_child_count() == 2)
	await hud.overheard("b", "sure.", 1.0)
	check("last three", hud._overheard.get_child_count() == 3)
	await create_timer(4.0).timeout
	check("the channel goes quiet", hud._overheard.get_child_count() == 0)

	# being read closely; 0 is exactly the normal look
	hud.trace_show()
	hud.trace_add("something")
	await create_timer(1.5).timeout
	hud.set_watch(1.0, 0.5)
	await create_timer(1.0).timeout
	check("watch brightens", hud._watch == 1.0 and hud._trace.modulate.r > 1.0)
	hud.set_watch(0.0, 0.5)
	await create_timer(1.0).timeout
	check("watch 0 is the normal look", hud._trace.modulate == Color.WHITE and hud._watch == 0.0 \
			and hud._trace_sub.label_settings.font_color == hud.WIRE_DIM)

	hud.set_under_slots(0)
	hud.set_under_slots(3)
	await create_timer(3.0).timeout
	hud.set_under_slots(2)
	await frames(2)
	hud.set_under_slots(9, 3)
	check("slots clamp", hud._slots_used == 3)

	hud.set_chrome(false, 0.3)
	await create_timer(0.6).timeout
	check("chrome hides", hud._chrome.modulate.a == 0.0)
	hud.overheard("a", "still here")
	await frames(2)
	check("overheard outside the chrome", hud._overheard.get_child_count() == 1 and hud._overheard.is_visible_in_tree())
	hud.set_chrome(true, 0.3)
	await create_timer(0.6).timeout
	check("chrome returns", hud._chrome.modulate.a == 1.0)

	# reset in the middle of everything
	hud.set_chrome(false)
	hud.set_watch(0.8)
	hud.set_under_slots(1)
	hud.overheard("a", "cut off")
	hud.overheard("b", "cut off, and still waiting its turn")
	hud.word("Cut off.")
	hud.under("cut off")
	hud.echo("cut off")
	hud.operator("Cut off.")
	hud.choose("a", "b")
	hud.scramble_thought("Cut off again.")
	hud.trace_show()
	hud.trace_rewrite(hud.trace_add("cut"), "off")
	await frames(3)
	hud.reset()
	await create_timer(6.0).timeout
	check("reset hides the thought", hud._thought.modulate.a == 0.0)
	check("reset hides the trace", hud._trace.modulate.a == 0.0)
	check("reset closes the choice", not hud.is_choosing() and not hud._choice_panel.visible)
	check("reset clears part four", hud._watch == 0.0 and hud._slots.modulate.a == 0.0 and hud._chrome.modulate.a == 1.0 \
			and hud._overheard.get_child_count() == 0)
	check("echoes cleaned up", hud._echo_root.get_child_count() == 0)


func count_tells(run: Callable) -> int:
	var seen := [0, false]
	var watch := func() -> void:
		var on: bool = hud._ghost.modulate.a > 0.0
		if on and not seen[1]:
			seen[0] += 1
		seen[1] = on
	process_frame.connect(watch)
	await run.call()
	process_frame.disconnect(watch)
	return seen[0]


func click(on: Control) -> void:
	var at := on.get_global_transform_with_canvas() * Vector2(4, 0)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = at
		press.global_position = at
		press.pressed = down
		root.push_input(press, true)


func press_card() -> void:
	await frames(5)
	hud.find_child("CardButton", true, false).pressed.emit()


func press_enter() -> void:
	await create_timer(2.0, true).timeout
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = down
		root.push_input(key)
		await process_frame
