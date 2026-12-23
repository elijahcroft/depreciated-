extends "res://tests/hud_shot19.gd"
# The cards, the trace running, every gap lighting up, and the last word at the place of the first.

const CREDIT := "Piano: Salamander Grand Piano, recorded by Alexander Holm, CC-BY 3.0 (adapted)"


func run() -> void:
	await first_and_last()
	await the_cards()
	await black_cards()
	await running()
	await gaps()


## `us` and `I am.` at the end, and the first "I am." there was: chapter 1 shows it before there is a trace.
func first_and_last() -> void:
	hud.reset()
	back.visible = false

	hud.word("I am.", 2.2)
	await wait(1.2)
	var then := middle(await picture())
	await shot("h5_first")
	await wait(2.0)

	# after everything: a panel full of lines, a fade, a cut
	var ends := {
		"no chrome": func() -> void:
			hud.cut("")
			hud.set_chrome(false, 0.0),
		"no chrome, then the cut": func() -> void:
			hud.set_chrome(false, 0.0)
			hud.cut(""),
		"over black": func() -> void:
			hud.cut("black")
			hud.over_black(true),
	}
	for name: String in ends:
		for word: String in ["I am.", "us"]:
			fresh()
			hud.set_chrome(true, 0.0)
			back.texture = null
			hud.trace_add(T("341.4a"), "ok")
			hud.neighbour_at(Vector2(200, 300), true)
			hud.neighbour_say(T("350.3"), 3.0)
			hud.box([T("320.9a"), T("320.9b"), T("320.9c")], 18.0)
			await wait(1.0)
			ends[name].call()
			hud.word(word, 2.0, true)
			await wait(1.2)
			var now := middle(await picture())
			if word == "I am.":
				# the hall is not quite black, and the black is
				check("%s: 'I am.' is not where the first one was: %d" % [name, differ(then, now)], differ(then, now) <= (16.0 if name == "over black" else 0.0))
			else:
				var label: Label = hud._word_label
				var at: Vector2 = label.get_global_rect().get_center()
				check("%s: 'us' has the size and the middle of it: %s" % [name, at],
						label.label_settings.font_size == 40 and at.distance_to(Vector2(hud._hud.size.x * 0.5, hud._hud.size.y * 0.64)) < 1.0)
			if name == "over black":
				await shot("h5_%s" % ("i_am" if word == "I am." else "us"))
			hud.set_chrome(true, 0.0)
	back.visible = true


## The part of the picture where it stands, without the aiming dot and the trace.
func middle(image: Image) -> Image:
	var size := Vector2(image.get_size())
	return image.get_region(Rect2i(size.x * 0.2, size.y * 0.56, size.x * 0.6, size.y * 0.16))


func the_cards() -> void:
	var lines := PackedStringArray()
	for id: String in ["0.5", "0.6", "0.7", "0.8", "0.9", "0.10", "0.12", "0.11"]:
		lines.append(C(id))
	fresh()
	hud.title_credit(CREDIT)
	hud.show_card(C("0.1"), C("0.2"), C("0.3"), C("0.4"), lines)
	await wait(0.3)
	check("the credit is there from the start", hud._card_credit.visible)
	await wait(3.0)
	await shot("title_card")
	var title: Rect2 = hud._card_title.get_global_rect()
	var smallest := 99
	for label: Label in [hud._card_eyebrow, hud._card_body, hud._card_lines]:
		smallest = mini(smallest, label.label_settings.font_size)
	check("the smallest letters of the card", hud._card_credit.label_settings.font_size <= smallest)
	check("dimmer than the keys", hud._card_credit.label_settings.font_color.get_luminance() < hud._card_lines.label_settings.font_color.get_luminance())
	hud._on_card_button()
	await wait(1.0)
	check("closed", not hud._card.visible)

	hud.cut("black")
	var ended := [false]
	var end := func() -> void:
		await hud.end_title(C("0.2"), C("9.4"), 3.0)
		ended[0] = true
	end.call()
	await wait(0.62)
	await shot("h8_end_title")
	check("there after 0.6 s", hud._card_title.modulate.a > 0.99)
	check("exactly where it stood: %s %s" % [title, hud._card_title.get_global_rect()], hud._card_title.get_global_rect() == title)
	for part: Control in hud._card_box.get_children():
		check("and nothing else", part == hud._card_title or seen(part) == 0.0)
	await wait(2.2)
	check("no button yet", hud._card_button.get_parent().modulate.a == 0.0)
	await wait(2.0)
	await shot("h8_end_title_button")
	check("the button", hud._card_button.get_parent().modulate.a > 0.9 and not ended[0])
	hud._on_card_button()
	await frames(3)
	check("pressed", ended[0])
	hud.reset()
	ended[0] = false
	end = func() -> void:
		await hud.end_title(C("0.2"), C("9.4"), -1.0)
		ended[0] = true
	end.call()
	await wait(0.7)
	check("without a button it returns", ended[0])
	await wait(6.0)
	check("and none comes", hud._card_button.get_parent().modulate.a == 0.0)
	hud.reset()
	# a card after it is an ordinary one, and has no credit
	hud.show_card(C("0.1"), C("0.2"), C("0.3"), C("0.4"))
	await wait(1.5)
	check("no credit on another card", not hud._card_credit.visible)
	hud._on_card_button()
	await wait(0.6)

	# after a jump there was no first card: the places come with the call
	hud.get_script().set("_first_card", {})
	hud.end_title(C("0.2"), C("9.4"), -1.0, C("0.1"), C("0.3"), lines)
	await wait(0.7)
	check("the same after a jump", hud._card_title.get_global_rect() == title)
	hud.reset()


## The words of the title card are in the file of the first chapters.
func C(id: String) -> String:
	for line in FileAccess.get_file_as_string("res://story/0413_script.txt").split("\n"):
		if line.begins_with(id + " "):
			return line.substr(id.length()).strip_edges().trim_prefix("card").strip_edges()
	check("line %s" % id, false)
	return "[missing]"


func black_cards() -> void:
	fresh()
	hud.fade_black(1.0, 0.0)
	var begun: float = hud._t
	var over := [-1.0]
	var card := func() -> void:
		await hud.black_card(T("202.3"), 2.0)
		over[0] = hud._t - begun
	card.call()
	var at_once: Image = await picture()
	await wait(1.0)
	await shot("black_card")
	check("there at once", differ(at_once, await picture()) == 0.0)
	while over[0] < 0.0:
		await process_frame
	check("two seconds: %.3f" % over[0], absf(over[0] - 2.0) < 0.04)
	check("gone at once", flat(await picture(), Color.BLACK))
	# over whatever there is, and reset() ends it
	fresh()
	over[0] = -1.0
	card.call()
	await wait(0.5)
	hud.reset()
	await frames(2)
	check("reset ends it", over[0] >= 0.0 and not hud._black_card.visible)


## Everything you ever said runs through the trace and stops at each gap.
func running() -> void:
	for layout: String in ["corner", "one", "classic"]:
		var tag: String = "" if layout == "corner" else "_" + layout
		fresh(layout)
		hud.third_key("next door")
		await wait(1.0)
		var all := many(24, 4)
		var stops := []
		var expected := []
		for i in all.size():
			if all[i].gap:
				expected.append(i)
		for n in 4:
			var stop := [-2]
			var go := func() -> void: stop[0] = await hud.trace_run(all, 1.6)
			go.call()
			await wait(0.8)
			if n == 0:
				await shot("h6_running" + tag)
			await wait(1.0)
			stops.append(stop[0])
			if n == 0:
				await shot("h6_gap" + tag)
				hud.box_until_said([T("341.1a"), null, T("341.1c")], 6.0, func() -> void: pass)
				await wait(0.8)
				await shot("h6_gap_box" + tag)
				hud.pick(0)
				await frames(2)
				hud.say_aloud(T("341.1a"), 0.8)
				await wait(3.4)
				await shot("h6_gap_filled" + tag)
		check("%s: it stops at every gap: %s %s" % [layout, stops, expected], stops == expected)
		check("%s: and then there are none" % layout, await hud.trace_run(all, 0.4) == -1)
		# the same with only what comes next
		hud.cut("")
		var first: int = await hud.trace_run(all.slice(0, 8), 0.3)
		check("%s: only a part: %d" % [layout, first], first == expected[0])
		check("%s: no time at all" % layout, await hud.trace_run(all, 0.0) >= -1)
		hud.cut("")
		# the way the story does it: each time only what comes next, up to the gap. Two gaps in a row look alike
		var pieces := [all.slice(0, 7), [{"text": "— gap 2.0 s —", "gap": true}], [{"text": "— gap 2.0 s —", "gap": true}], [{"text": T("341.2a"), "gap": false}]]
		var found := []
		for piece: Array in pieces:
			found.append(await hud.trace_run(piece, 0.2))
		check("%s: piece by piece: %s" % [layout, found], found == [expected[0], 0, 0, -1])
		hud.cut("")


## Forty lines, twelve gaps, while one of them says "not out loud".
func gaps() -> void:
	for layout: String in ["corner", "one", "classic"]:
		var tag: String = "" if layout == "corner" else "_" + layout
		fresh(layout)
		for i in 9:
			hud.trace_add(many(9, 2)[i].text, "ok")
		await wait(5.0)
		var all := many(40, 12)
		var lit := []
		var said := [-1.0]
		var line_done := [-1.0]
		var begun: float = hud._t
		var on := func(index: int) -> void: lit.append([index, hud._t - begun])
		hud.gap_lit.connect(on)
		var go := func() -> void:
			await hud.gaps_light(0.35, all)
			said[0] = hud._t - begun
		var talk := func() -> void:
			await hud.overheard("b", T("300.5"))
			line_done[0] = hud._t - begun
		go.call()
		talk.call()
		var in_sight := 0
		var shown := 0
		while said[0] < 0.0:
			await process_frame
			if lit.size() > shown:
				# this one has just lit up: is it on the screen?
				shown = lit.size()
				var index := -1
				var n := -1
				for i in all.size():
					if all[i].gap:
						n += 1
						if n == shown - 1:
							index = i
				var view: Control = hud._run_small if layout == "classic" else hud._run_view
				var tops: PackedFloat64Array = hud._run_tops()
				var y: float = tops[index] - hud._run_scroll(tops, view.size.y)
				if y >= -1.0 and y + (tops[index + 1] - tops[index]) <= view.size.y + 1.0:
					in_sight += 1
				if shown in [1, 6, 12]:
					await shot("h6_gaps_%02d%s" % [shown, tag])
		check("%s: every gap is lit, one after another: %s" % [layout, lit], lit.size() == 12 and lit.map(func(l: Array) -> int: return l[0]) == range(12))
		check("%s: every one can be seen: %d" % [layout, in_sight], in_sight == 12)
		while line_done[0] < 0.0:
			await process_frame
		print("%s: 12 gaps in %.2f s, their line %.2f s, one every %.3f s" % [layout, said[0], line_done[0], (lit[11][1] - lit[0][1]) / 11.0])
		check("%s: about as long as their line" % layout, absf(said[0] - line_done[0]) < 0.25)
		await wait(0.5)
		await shot("h6_gaps_after" + tag)
		await wait(4.0)
		await shot("h6_gaps_closed" + tag)
		hud.gap_lit.disconnect(on)
		check("%s: it closes by itself" % layout, hud._run.is_empty())
	fresh()
	await hud.gaps_light(0.35, [])
	var three := [0.0]
	three[0] = hud._t
	await hud.gaps_light(0.35, many(10, 3))
	check("three gaps take their own time: %.2f" % (hud._t - three[0]), absf(hud._t - three[0] - 1.4) < 0.06)
