extends "res://tests/hud_shot17.gd"
# Next door's words at a point in the world. The point is thrown about, off every edge, behind you,
# across the trace, the box, a hint and your own words. On every frame: no two lines of text on top
# of each other, nothing nearer to the edge than 64 px, and nothing going round anything faster than
# 400 px/s while it is being read: with the point they go as fast as it does (hud_turn.gd is about that).
# The checks need a window too: without one the screen has another shape.

var want := Vector2(640, 360)
var in_view := true
var watching := false
var last := {}
var last_t := 0.0
var last_lit := 1.0
var last_spot := Vector2.ZERO
var fastest := 0.0
var seen_words := 0
var hops := 0
var looked := 0


func run() -> void:
	process_frame.connect(func() -> void:
		if watching:
			look()
		hud.neighbour_at(want, in_view))
	await pictures()
	for layout: String in ["corner", "one", "classic"]:
		await scripted(layout)
	seed(17)
	for layout: String in ["corner", "corner", "one", "classic"]:
		await thrown_about(layout)
	await turning()
	print("frames looked at: %d, with words of next door on them: %d, fastest while being read: %d px/s, times they stepped aside: %d" % [looked, seen_words, fastest, hops])


## After every frame has been drawn: what was on it.
func look() -> void:
	looked += 1
	var what := overlap()
	# F2 has two more layouts. In those only next door's words are looked at, where they are placed
	if not what.is_empty() and (hud._layout == "corner" or (hud._place_on and ("next door" in what or "call_label" in what))):
		check("t %.2f %s, %s: %s" % [hud._t, hud._layout, "place" if hud._place_on else "home", what], false)
		if bad < 6:
			await shot("h3_WRONG_%d" % bad)
	var aside: bool = hud._place_lit < last_lit
	if aside and hud._t < hud._door_read:
		hops += 1
	last_lit = hud._place_lit
	var now := {}
	var screen: Vector2 = hud._hud.size
	for line in hud._door_lines + [{"label": hud._call_label}]:
		var label: Label = line.label
		var a := seen(label)
		if a <= 0.04:
			continue
		seen_words += 1
		var rect := label.get_global_rect()
		if hud._place_on and hud._place_lit >= 1.0:
			check("%s: whole on the screen: %s %s" % [hud._layout, label.text, rect], Rect2(Vector2.ONE * 63.0, screen - Vector2.ONE * 126.0).encloses(Rect2(rect.position, label.get_minimum_size())))
		now[label] = [rect.position, a, label.text]
	# the newest line is the one being read
	var newest: Label = hud._call_label if seen(hud._call_label) > 0.04 else hud._door_lines[-1].label if not hud._door_lines.is_empty() else null
	var dt: float = hud._t - last_t
	if hud._place_on and newest and dt > 0.0 and now.has(newest) and last.has(newest) and last[newest][2] == newest.text and hud._t < maxf(hud._door_read, hud._door_free_at):
		var far: float = maxf(0.0, now[newest][0].distance_to(last[newest][0]) - hud._stand.distance_to(last_spot))
		if not aside:                            # when it steps aside it is not there while it does
			fastest = maxf(fastest, (far - 1.5) / dt)
			check("%s: too fast, %d px/s: %s  t %.2f lit %.2f %s from %s" % [hud._layout, far / dt, newest.text, hud._t, hud._place_lit, now[newest], last[newest]], far <= 400.0 * dt + 1.5)
	last = now
	last_t = hud._t
	last_spot = hud._stand


func say(id: String, hold := 1.2) -> void:
	hud.neighbour_say(T(id), hold)


func pictures() -> void:
	for light: String in ["world11_01_night", "world11_30_morning_a"]:
		var tag := "_night" if light.ends_with("night") else "_morning"
		fresh()
		hall(light)
		await wait(0.9)
		in_view = true
		want = Vector2(430, 330)
		say("320.8", 4.0)
		await wait(1.2)
		await shot("h3_point" + tag)
		hud.under(T("210.1"))
		hud.hint(T("240.4") if words.has("240.4") else "HINT", 5.0)
		await wait(1.0)
		await shot("h3_with_under" + tag)
		var at := {"left": Vector2(-900, 300), "right": Vector2(2300, 300), "top": Vector2(500, -700), "bottom": Vector2(640, 1500), "corner": Vector2(1500, -200)}
		for side: String in at:
			want = at[side]
			hud.reset()
			hud.trace_show()
			hud.hint("stand over it · E to send it back", 20.0)
			await wait(0.8)
			say("320.8", 4.0)
			await wait(1.0)
			await shot("h3_%s%s" % [side, tag])
		# across the box
		fresh()
		hall(light)
		await wait(0.9)
		hud.third_key("next door")
		hud.trace_add(T("341.4a"), "ok")
		want = Vector2(900, 200)
		say("340.5", 6.0)
		hud.box([T("320.9a"), T("320.9b"), T("320.9c")], 18.0)
		await wait(1.0)
		await shot("h3_box" + tag)
		want = Vector2(640, 420)
		hud.cancel_choice()
		await wait(1.4)
		hud.next_aloud(T("350.3"), 3.0)
		await wait(0.8)
		await shot("h4_aloud" + tag)
		want = Vector2(1200, 100)
		hud.next_aloud("Hello.", 3.0)
		await wait(0.8)
		await shot("h4_hello" + tag)
		in_view = false
		say("320.8", 3.0)
		await wait(4.2)
		await shot("h3_not_seen" + tag)
		in_view = true
	fresh()


## Everything that can be on the screen, one after another, while the point goes to and fro.
func scripted(layout: String) -> void:
	fresh(layout)
	hud.third_key("next door")
	watching = true
	last = {}
	var begun: float = hud._t
	var path := func() -> void:
		var t: float = hud._t - begun
		want = Vector2(640 + 900 * sin(t * 1.9), 360 + 560 * sin(t * 1.37 + 1.0))
	process_frame.connect(path)
	say("320.8", 2.5)
	await wait(1.0)
	hud.trace_add(T("343.1a"), "ok")
	hud.word(T("343.1a"), 1.0)
	await wait(2.0)
	hud.hint("stand over it · E to send it back", 4.0)
	hud.under(T("320.9c"))
	say("340.5", 1.5)
	await wait(1.5)
	hud.overheard("a", T("310.5"))
	hud.overheard("b", T("310.6"))
	hud.operator(T("300.8"))
	await wait(2.5)
	hud.box([T("320.9a"), T("320.9b"), T("320.9c")], 18.0)
	say("320.7", 1.5)
	await wait(2.0)
	hud.pick(2)
	hud.under(T("320.9c"))
	await wait(0.4)
	say("320.12", 1.2)
	hud.next_aloud(T("350.3"), 1.5)
	await wait(1.0)
	hud.say_aloud("Us.", 1.0)
	await wait(4.0)
	say("320.1")
	await wait(1.0)
	hud.reply([T("320.2a"), T("320.2b")])
	await wait(1.6)
	hud.pick(0)
	await wait(0.5)
	say("320.3")
	hud.prompt("E")
	await wait(1.5)
	hud.prompt("")
	hud.set_chrome(false, 0.3)
	hud.word(T("341.2a"), 1.0)
	say("320.5", 1.0)
	await wait(2.5)
	hud.set_chrome(true, 0.3)
	hud.cut("black")
	hud.over_black(true)
	say("320.8", 1.5)
	hud.word("Us.", 1.0)
	await wait(1.5)
	hud.under(T("210.1"))
	await wait(1.5)
	hud.cut("")
	watching = false
	process_frame.disconnect(path)


## Anything at any moment, and the point jumps as well as glides.
func thrown_about(layout: String) -> void:
	fresh(layout)
	hud.third_key("next door")
	watching = true
	last = {}
	in_view = true
	var speed := [Vector2.ZERO]
	var path := func() -> void:
		want += speed[0] / 60.0
		if randf() < 0.01:
			speed[0] = Vector2.from_angle(randf() * TAU) * [0.0, 100.0, 600.0, 3000.0].pick_random()
		if randf() < 0.004:
			want = Vector2(randf_range(-600, 1900), randf_range(-400, 1100))
		want = want.clamp(Vector2(-2000, -1500), Vector2(3300, 2200))
	process_frame.connect(path)
	var nb := []
	var mine := []
	for id: String in words:
		var part := id.get_slice(".", 0).to_int()
		if part >= 210 and not "/" in words[id]:
			if hudless(words[id]):
				nb.append(words[id])
			else:
				mine.append(words[id])
	for i in 130:
		match randi() % 17:
			0, 1, 2, 3, 4:
				hud.neighbour_say(nb.pick_random(), randf_range(0.6, 2.5))
			5:
				hud.word(mine.pick_random(), randf_range(0.2, 1.5))
			6:
				hud.under(nb.pick_random())
			7:
				hud.hint("walk to one · E to choose", randf_range(1.0, 4.0))
			8:
				hud.box([mine.pick_random(), mine.pick_random(), nb.pick_random()], 6.0)
			9:
				hud.reply([nb.pick_random(), nb.pick_random()].slice(0, randi_range(1, 2)))
			10:
				hud.pick(randi() % 3)
			11:
				hud.overheard(["a", "b"].pick_random(), nb.pick_random())
			12:
				hud.next_aloud(mine.pick_random(), 1.0)
			13:
				hud.say_aloud(["Us.", "I am afraid."].pick_random(), 0.8)
			14:
				hud.set_chrome(randf() < 0.7, 0.4)
			15:
				hud.trace_add(mine.pick_random(), "ok")
				hud.prompt(["", "E"].pick_random())
			16:
				if randf() < 0.3:
					in_view = not in_view
				elif randf() < 0.4:
					hud.cut(["", "white", "black"].pick_random())
				else:
					hud.operator(mine.pick_random())
		await wait(randf_range(0.05, 1.6))
	in_view = true
	watching = false
	process_frame.disconnect(path)
	hud.set_chrome(true, 0.0)
	hud.reset()


func hudless(text: String) -> bool:
	return text == text.to_lower()


## neighbour_from(): you turn all the way round while it stands still, and then face away from it.
func turning() -> void:
	fresh()
	var camera := Camera3D.new()
	camera.fov = 70.0
	root.add_child(camera)
	var at := Vector3(0.0, 0.0, -5.0)
	process_frame.disconnect(process_frame.get_connections()[-1].callable)
	watching = true
	last = {}
	hud.neighbour_say(T("320.8"), 9.0)
	var biggest := 0.0
	var before := Vector2.INF
	for i in 480:
		await process_frame
		look()
		camera.rotation.y = TAU * i / 240.0
		hud.neighbour_from(camera, at)
		if i % 60 == 0:
			await shot("h3_turn_%d" % (i / 60))
	# facing away, and a hand that is never still
	var sides := 0
	var side: int = hud._stand_side
	for i in 240:
		await process_frame
		camera.rotation.y = PI + 0.12 * sin(i * 0.4)
		hud.neighbour_from(camera, at)
		if side != hud._stand_side:
			sides += 1
			side = hud._stand_side
	check("it stays on one side while you face away, %d changes" % sides, sides <= 1)
	watching = false
	camera.queue_free()
