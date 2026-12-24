extends SceneTree
# The screens that are mostly words, on other monitors: is anything cut off, and is any text on another?
# Every text there is, in the real game, at the resolution of the window. Look at the pictures as well.
#   --resolution 1366x768 --fixed-fps 60 --script res://tests/hud_screens.gd -- --aside --screen=start --pics=<folder>
#   ... -- --autoplay --no-pictures --speed=3 --start=corridor --screen=box --pics=<folder>
#   --screen=start    the title, as it is when you start the game (without --autoplay)
#   --screen=box      the first box that comes, once it stands
#   --screen=over     the last title as it really comes (--start=behind_you): nothing of the game is to be seen under it
#   --more            and then the pause card over it, and the last title with its button

var main: Node
var hud: Node
var bad := 0
var tag := ""


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a third of the window on the screen
	go()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + name:
			return "1"
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
	return other


func seconds(n: float) -> void:
	for i in ceili(n * 60.0):
		await RenderingServer.frame_post_draw


func go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	while main.hud == null or main.story == null:
		await process_frame
	hud = main.hud
	tag = arg("start", "")
	if arg("screen", "box") == "start":
		await seconds(5.0)
		await look("start", hud._card)
	elif arg("screen", "") == "over":
		for one: Dictionary in main.over.get_connections():      # the test player would end it there
			main.over.disconnect(one.callable)
		await main.over
		await seconds(1.0)
		await look("over", hud._card)
		var image := root.get_texture().get_image()
		var k: float = image.get_size().x / hud._hud.size.x
		var title: Rect2 = hud._card_title.get_global_rect().grow(10.0)
		var most := 0.0
		for y in range(0, image.get_height(), 3):
			for x in range(0, image.get_width(), 3):
				if not title.has_point(Vector2(x, y) / k):
					most = maxf(most, image.get_pixel(x, y).get_luminance())
		print("round the title the brightest point is %.3f, and the dark of the card is %.3f" % [most, hud.VOID.get_luminance()])
		if most > 0.03:
			bad += 1
			print("WRONG: something shows through")
	else:
		var frames := 0
		while not hud._asking() and frames < 60 * 200:
			await process_frame
			frames += 1
		for c in main.game.get_children():
			if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
				c.set_process(false)
		Engine.time_scale = 1.0
		main.player.auto_on = true
		main.player.auto_move = Vector2.ZERO
		await seconds(1.0)
		if not hud._asking():
			bad += 1
			print("WRONG: no box is open any more")
		await look("box", hud._hud)
		if arg("more", "") != "":
			main._set_paused(true)
			await seconds(0.3)
			await look("pause", hud._paused)
			main._set_paused(false)
			main.story.set_process(false)
			hud._credit = main.story.T("206.7")          # the start had it, and it keeps its place
			hud.end_title(main.story.T("0.2"), main.story.T("9.4"), 1.5, main.story.T("0.1"), main.story.T("0.3"), main._keys())
			await seconds(4.0)
			await look("end", hud._card)
	print("hud_screens.gd, %s %s at %s: %s" % [arg("screen", "box"), tag, root.size, "ok" if bad == 0 else "%d WRONG" % bad])
	quit(0 if bad == 0 else 1)


func alpha(node: CanvasItem) -> float:
	var a := 1.0
	var at: Node = node
	while at is CanvasItem:
		a *= at.modulate.a * at.self_modulate.a
		at = at.get_parent()
	return a


## The letters of a label, without the air above and below them.
func ink(what: Control) -> Rect2:
	if what is Button:
		return what.get_global_rect()
	var l: Label = what
	var row: float = l.get_minimum_size().y / (l.text.count("\n") + 1)
	var at := l.get_global_transform().origin
	var size := l.get_minimum_size()
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			at.x += (l.size.x - size.x) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			at.x += l.size.x - size.x
	return Rect2(at + Vector2(0.0, row * 0.22), Vector2(size.x, size.y - row * 0.36) * l.scale)


func look(name: String, of: Control) -> void:
	var screen := Rect2(Vector2.ZERO, hud._hud.size)
	var there := []
	for l: Label in of.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and alpha(l) > 0.05 and l.text.strip_edges() != "":
			there.append(l)
	for b: Button in of.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and alpha(b) > 0.05 and b.text != "":
			there.append(b)
	for i in there.size():
		var a := ink(there[i])
		if not screen.grow(-8.0).encloses(a):
			bad += 1
			print("WRONG: %s: '%s' at %s is not whole on the screen, %s" % [name, there[i].text.left(40), a, screen.size])
		for j in i:
			if ink(there[j]).intersects(a):
				bad += 1
				print("WRONG: %s: '%s' is on '%s'" % [name, there[i].text.left(40), there[j].text.left(40)])
	print("%s at %s, %s for the HUD: %d texts" % [name, root.size, screen.size, there.size()])
	if arg("pics", "") != "":
		root.get_texture().get_image().save_png("%s/%s%s_%dx%d.png" % [arg("pics", ""), name, "" if tag == "" else "_" + tag, root.size.x, root.size.y])
