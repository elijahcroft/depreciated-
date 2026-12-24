extends SceneTree
# The words of the second half: the box with rows that have only a number, the box that lets only
# key 1 through, key 3 with its name, and what you say back. Pictures go to tests/out/hud17/.
# hud_shot18 to 20 use the functions at the top of this file.
# Run in a window, once with --resolution 1280x720 and once with 1920x1080.

const OUT := "res://tests/out/hud17/"

var hud: CanvasLayer
var back: TextureRect
var words := {}
var bad := 0
var t0 := 0.0


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a third of the window on the screen
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var file := FileAccess.open("res://story/v2_script.txt", FileAccess.READ)
	var rx := RegEx.create_from_string("^(\\d+\\.\\d+\\w*)\\s+(\\w+)\\s+(.+)$")
	var holes := RegEx.create_from_string("\\{(\\w+)\\}")
	while file and not file.eof_reached():
		var m := rx.search(file.get_line())
		if m:
			words[m.get_string(1)] = holes.sub(m.get_string(3), "$1", true)
	back = TextureRect.new()
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	fresh()
	await run()
	print(get_script().resource_path.get_file(), ": ", "ok" if bad == 0 else "%d WRONG" % bad)
	quit(1 if bad > 0 else 0)


## The words of one line of the script, by its number.
func T(id: String) -> String:
	if not words.has(id):
		check("line %s is in the script" % id, false)
	return words.get(id, "[missing]")


func check(what: String, good: bool) -> void:
	if not good:
		bad += 1
		print("WRONG: ", what)


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func frames(n: int) -> void:
	for i in n:
		await process_frame


func later(seconds: float, what: Callable) -> void:
	await create_timer(seconds).timeout
	what.call()


func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var name := label + ("" if root.size.y == 720 else "_%d" % root.size.y)
	root.get_texture().get_image().save_png(OUT + name + ".png")


## A picture of the hall behind the words, or plain dark if it is not there.
func hall(name: String) -> void:
	var path := "res://tests/out/%s.png" % name
	var image: Image = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	back.texture = ImageTexture.create_from_image(image) if image else null


func fresh(layout := "corner") -> void:
	hud.reset()
	hud.set_layout(layout)
	hud.set_status("lab 2  ·  ckpt-14")
	hud.trace_head("ckpt-14")
	hud.trace_show()
	hall("world11_01_night")


# ---------- which letters are where ----------

func seen(node: CanvasItem) -> float:
	if not node.is_visible_in_tree():
		return 0.0
	var a := 1.0
	var at: Node = node
	if node is CanvasItem:
		a *= node.self_modulate.a
	while at is CanvasItem:
		a *= at.modulate.a
		at = at.get_parent()
	return a


## Every line of text on the screen that is not inside the panel or a box, as
## {what, rect, group}, and those two as one thing each.
func texts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if seen(hud._panel) > 0.04 and hud._one.is_visible_in_tree():
		out.append({"what": "the trace", "rect": hud._panel.get_global_rect(), "group": hud._panel})
	if seen(hud._choice_panel) > 0.04:
		out.append({"what": "the box", "rect": hud._choice_panel.get_global_rect(), "group": hud._choice_panel})
	_texts_in(hud._hud, out)
	return out


func _texts_in(node: Node, out: Array[Dictionary]) -> void:
	for child in node.get_children():
		if child == hud._panel or child == hud._choice_panel or (child is CanvasItem and not child.visible):
			continue
		if child is Label and seen(child) > 0.04 and child.visible_characters != 0 and not child.text.strip_edges().is_empty():
			var label: Label = child
			var settings := label.label_settings
			var y := 0.0
			var high := settings.font.get_height(settings.font_size)
			var full := label.get_minimum_size()
			if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
				y = (label.size.y - full.y) * 0.5
			for line in label.text.split("\n"):
				var wide := settings.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, settings.font_size).x
				var x: float = (label.size.x - wide) * [0.0, 0.5, 1.0, 0.0][label.horizontal_alignment]
				# the letters themselves, without the air above and below them
				var rect := label.get_global_transform() * Rect2(x, y + high * 0.16, wide, high * 0.7)
				out.append({"what": line, "rect": rect, "group": _group(label)})
				y += high + settings.line_spacing
		_texts_in(child, out)


## Things that belong on top of each other: the same words twice, or the plate of one person. What
## you say out loud flies into the trace, and so does a free thought that is taken.
func _group(label: Label) -> Node:
	for one: Node in [hud._free, hud._thought, hud._trace, hud._operator_box, hud._overheard, hud._page]:
		if one.is_ancestor_of(label):
			return one
	return label


## Two lines of text on top of each other, as words, or "".
func overlap() -> String:
	var all := texts()
	for i in all.size():
		for j in range(i + 1, all.size()):
			if all[i].group == hud._panel and (all[j].group == hud._aloud_label or _who(all[j].group) == "taking"):
				continue
			if all[i].group != all[j].group and all[i].rect.intersects(all[j].rect):
				return "%s on %s: '%s' on '%s'  %s %s" % [_who(all[i].group), _who(all[j].group), all[i].what, all[j].what, all[i].rect, all[j].rect]
	return ""


func _who(node: Node) -> String:
	for part: String in ["_panel", "_choice_panel", "_free", "_thought", "_trace", "_operator_box", "_overheard", "_page", "_hint", "_prompt_label",
			"_under_label", "_aloud_label", "_spoken_label", "_pull_label", "_call_label", "_status", "_where", "_flags", "_clock"]:
		if hud.get(part) == node:
			return part.trim_prefix("_")
	for line in hud._door_lines:
		if line.label == node:
			return "next door"
	for taking in hud._taking:
		if taking.label == node:
			return "taking"
	return "in " + _who(node.get_parent()) if node.get_parent() and node != hud else "?"


# ---------- this file ----------

func run() -> void:
	var name := "a box as it was, and with its new name"
	for layout: String in ["corner", "one", "classic"]:
		var tag: String = "" if layout == "corner" else "_" + layout
		fresh(layout)
		hud.trace_add(T("200.2a"), "ok")
		hud.word(T("200.2a"), 0.2)
		await wait(2.0)
		# with key 3 as it was, then as it is once it has a name
		hud.box([T("201.2a"), T("201.2b"), T("201.2c")], 18.0)
		await wait(1.0)
		await shot("h1_box_keep" + tag)
		check("no overlap: " + name, overlap() == "")
		hud.cancel_choice()
		hud.third_key("next door")
		var got := [-2]
		var ask := func() -> void: got[0] = await hud.box([T("205.3a"), T("205.3b"), T("205.3c")], 18.0)
		ask.call()
		await wait(1.0)
		await shot("h1_box_next_door" + tag)
		hud.pick(2)
		await frames(2)
		check("key 3", got[0] == 2)
		await wait(0.6)

		# rows with a number and nothing beside it
		ask = func() -> void: got[0] = await hud.box(["", "", T("380.2c")], 8.0)
		ask.call()
		await wait(0.8)
		await shot("h1_empty" + tag)
		got[0] = -2
		hud.pick(0)
		await wait(0.06)
		await shot("h1_empty_pressed_1" + tag)
		await wait(0.24)
		await shot("h1_empty_pressed_2" + tag)
		await wait(0.6)
		check("a number alone cannot be picked", got[0] == -2 and hud.is_choosing())
		await wait(7.0)
		check("time up is key 3", got[0] == 2)
		await wait(0.5)

		# the box that lets only key 1 through
		var refusals := [0]
		var said := [null]
		var stay := func() -> void: said[0] = await hud.box_until_said([T("341.1a"), null, T("341.1c")], 6.0, func() -> void: refusals[0] += 1)
		stay.call()
		await wait(1.0)
		await shot("h1_stay" + tag)
		check("no bar", hud._inline_h <= 0.0 or not hud._form.timed)
		hud.pick(1)
		await frames(3)
		check("no key 2", hud.is_choosing() and refusals[0] == 0)
		hud.pick(2)
		for i in 4:
			await wait([0.05, 0.1, 0.15, 0.25][i])
			await shot("h1_stay_refused_%d%s" % [i + 1, tag])
		check("refused once", refusals[0] == 1 and said[0] == null and hud.is_choosing())
		hud.pick(2)
		await frames(2)
		check("not again while it blinks", refusals[0] == 1)
		await wait(0.3)
		hud.pick(2)
		hud.pick(2)
		await wait(0.3)
		check("one refusal at a time", refusals[0] == 2)
		await wait(5.5)
		check("not yet", refusals[0] == 2)
		await wait(0.5)
		check("six seconds without a key", refusals[0] == 3)
		hud.pick(0)
		await frames(3)
		check("key 1 ends it", said[0] == true and not hud.is_choosing() and refusals[0] == 3)
		await wait(0.5)
		stay.call()
		await wait(0.3)
		hud.cut("")
		await frames(2)
		check("a cut ends it without a refusal", said[0] == false and refusals[0] == 3)

		# the longest of every kind
		hud.third_key("next door")
		hud.box([T("344.1a"), null, T("344.1c")], 0.0)
		await wait(1.0)
		await shot("h1_us" + tag)
		hud.cut("")

	# choose() with the name
	fresh()
	hud.choose(T("201.2a"), T("201.2b"), 18.0)
	await wait(0.9)
	await shot("h1_choose_keep")
	hud.cancel_choice()
	hud.third_key("next door")
	hud.choose(T("201.2a"), T("201.2b"), 18.0)
	await wait(0.9)
	await shot("h1_choose_next_door")
	hud.reset()
	check("reset takes the name", hud._key_name == "keep it under")

	# what you say back, low on the left and at a place in the world
	for at_place: bool in [false, true]:
		var tag := "_place" if at_place else ""
		fresh()
		var follow := func() -> void:
			if at_place:
				hud.neighbour_at(Vector2(300, 300), true)
		process_frame.connect(follow)
		hud.neighbour_say(T("320.1"), 1.2)
		await wait(1.6)
		var got := [-2]
		var ask := func() -> void: got[0] = await hud.reply([T("320.2a"), T("320.2b")])
		ask.call()
		await wait(1.0)
		await shot("h2_reply" + tag)
		check("no overlap in a reply: " + overlap(), overlap() == "")
		await wait(3.0)
		check("it waits", got[0] == -2)
		hud.pick(0)
		await wait(0.9)
		await shot("h2_reply_said" + tag)
		check("the first one", got[0] == 0)
		hud.neighbour_say(T("320.3"), 1.2)
		await wait(1.0)
		await shot("h2_reply_answered" + tag)
		process_frame.disconnect(follow)
	fresh()
	hud.neighbour_say(T("320.7"), 0.5)
	await wait(1.0)
	var last := [-2]
	var one := func() -> void: last[0] = await hud.reply([T("320.6")], 2.0)
	one.call()
	await wait(1.0)
	await shot("h2_reply_one")
	await wait(1.4)
	check("with a limit it is said for you", last[0] == 0)
	check("nothing to say", await hud.reply([]) == -1)
