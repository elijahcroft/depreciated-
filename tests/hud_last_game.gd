extends SceneTree
# The last meeting in the real game, with the test player, and three things that can be seen there:
#   aloud   what you say out loud stands below next door, once and still, and next door is seen whole above it
#   back    `i will send it back` stays above its head and goes with it: no jump, and never out of sight. Every frame
#   hint    `e to send it back` can be read on the bright floor
#   --fixed-fps 60 --script res://tests/hud_last_game.gd -- --autoplay --no-pictures --speed=3 --start=stay_1 --pics=<folder>
#   --start=are_you_there_1 is only the second, --start=leave only the third
#   --look=play|still|down|up|away|round     where you look while it goes. play: as the test player does

const BACK := "i will send it back"

var main: Node
var hud: Node
var bad := 0
var tag := ""


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a third of the window on the screen
	go()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
	return other


func check(what: String, ok: bool) -> void:
	if not ok:
		bad += 1
		if bad < 25:
			print("WRONG: ", what)


func go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	while main.hud == null or main.story == null:
		await process_frame
	hud = main.hud
	tag = arg("start", "x") + "_" + arg("look", "play")
	var fast := Engine.time_scale
	var frames := 0
	while frames < 60 * 200:
		await process_frame
		fast = maxf(fast, Engine.time_scale)
		frames += 1
		if hud._aloud.modulate.a > 0.0 and hud._aloud_label.modulate.a > 0.0:
			Engine.time_scale = 1.0
			await aloud()
			Engine.time_scale = fast
		elif not hud._door_lines.is_empty() and hud._door_lines[-1].raw == BACK and arg("start", "") != "leave":
			Engine.time_scale = 1.0
			await back()
			break
		elif hud._hint.modulate.a > 0.8 and hud._hint.text == "E TO SEND IT BACK" and arg("start", "") == "leave":
			await hinted()
			break
	check("it never came", frames < 60 * 200)
	print("hud_last_game.gd, %s: %s" % [tag, "ok" if bad == 0 else "%d WRONG" % bad])
	quit(0 if bad == 0 else 1)


## Next door as it is on the screen, from its head to its foot, also when it is far away.
func figure() -> Rect2:
	var more: Node = main.world._more
	if more.tall_now == "":
		return Rect2()
	return more._seen_rect(more.tall_at, Vector3(more.tall_lean.x, 0, more.tall_lean.y), 0.3 * more.tall_big, 0.0, 2.0 * more.tall_big)


## The letters of a label, without the air above and below them.
func ink(label: Label) -> Rect2:
	var size: float = label.label_settings.font_size * label.scale.y
	var box := Rect2(label.global_position, label.get_minimum_size() * label.scale)
	return box.grow_individual(0.0, -size * 0.16, 0.0, -size * 0.1)


func shot(label: String) -> void:
	var to := arg("pics", "")
	if to != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/%s%s.png" % [to, label, "" if root.size.y == 720 else "_%d" % root.size.y])


func aloud() -> void:
	var label: Label = hud._aloud_label
	var text := label.text
	var at := Vector2.INF
	var still := 0
	var moved := 0.0
	var on := 0
	var on_the_way := 0
	var nearest := INF
	var from := Rect2()
	var to := Rect2()
	while hud._aloud.modulate.a > 0.0 and label.text == text:
		await RenderingServer.frame_post_draw
		var its := figure()
		if hud._aloud.modulate.a <= 0.0:
			break
		if label.scale == Vector2.ONE and (at == Vector2.INF or label.position.distance_to(at) < 0.01 or still < 30):
			if at != Vector2.INF:
				moved = maxf(moved, label.position.distance_to(at))
			else:
				from = its
			at = label.position
			still += 1
			to = its
			if its.has_area():
				nearest = minf(nearest, ink(label).position.y - its.end.y)
				if ink(label).intersects(its):
					on += 1
			if still in [6, 60]:
				await shot("%s_%s_%d" % [tag, text.replace(" ", "_").replace(".", "").replace("?", ""), still])
		elif at != Vector2.INF and its.has_area() and ink(label).intersects(its):
			on_the_way += 1
	print("'%s': at %.0f of 720, still for %d frames, it moved %.1f px. Next door %.0f to %.0f high at first, %.0f to %.0f at last, %.0f px between at least; %d frames on it, and %d on the way to the panel" % [text, at.y + label.get_minimum_size().y * 0.5, still, moved,
		from.position.y, from.end.y, to.position.y, to.end.y, nearest, on, on_the_way])
	check("'%s' stands on next door, %d frames" % [text, on], on == 0)
	check("'%s' goes over next door, %d frames" % [text, on_the_way], on_the_way == 0)
	check("'%s' moves, %.1f px" % [text, moved], moved < 0.5)


func back() -> void:
	var look := arg("look", "play")
	var player: Node = main.player
	var yaw: float = player.yaw
	var pitch: float = player.pitch
	if look != "play":
		for c in main.game.get_children():
			if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
				c.set_process(false)
		player.auto_on = true
		player.auto_move = Vector2.ZERO
	var n := 0
	var last := {}
	var hidden := 0
	var in_view := 0
	var most := 0.0
	var beside := 0
	var lines := 0
	var nth := int(arg("nth", "0"))
	var frames := 0
	while not hud._door_lines.is_empty() and hud._door_lines[-1].raw == BACK:
		var t := n / 60.0
		match look:
			"down":                             # slowly to the floor, and up again
				player.pitch = pitch - deg_to_rad(11.0) * (0.5 - 0.5 * cos(minf(t / 6.0, 1.0) * TAU))
			"up":
				player.pitch = pitch + deg_to_rad(14.0) * (0.5 - 0.5 * cos(minf(t / 6.0, 1.0) * TAU))
			"away":                             # a quarter to the side as it goes, and back
				player.yaw = yaw + deg_to_rad(100.0) * (smoothstep(1.6, 2.4, t) - smoothstep(3.6, 4.4, t))
			"round":
				player.yaw = yaw + deg_to_rad(25.0) * sin(t * 1.7)
				player.pitch = pitch + deg_to_rad(5.0) * sin(t * 2.3)
		await RenderingServer.frame_post_draw
		if hud._door_lines.is_empty():
			break
		n += 1
		var line: Dictionary = hud._door_lines[-1]
		var label: Label = line.label
		var a: float = label.modulate.a * hud._door.modulate.a if label.visible else 0.0
		var its := figure()
		var seen: bool = its.has_area() and Rect2(Vector2.ZERO, hud._hud.size).grow(-20.0).has_point(Vector2(its.get_center().x, its.position.y))
		var box := Rect2(label.global_position, label.get_minimum_size())
		if t > 0.5 and hud._t < hud._door_until:
			if a < 0.9 or lettered(box) < 0.004:
				hidden += 1
			frames += 1
			if seen:
				in_view += 1
				var aside := absf(box.get_center().x - its.get_center().x)
				# over it is where they are; the first letter is that of the longest line, so it is not the middle to the pixel
				if aside > 90.0 + box.size.x * 0.5 or box.position.y > its.position.y:
					beside += 1
				if last.get("seen", false) and last.a > 0.05 and a > 0.05:
					var its_way: float = its.position.distance_to(last.its.position)
					var step: float = box.position.distance_to(last.box.position) - its_way
					if step > most:
						most = step
						last["worst"] = "frame %d: %s to %s, next door %s to %s, %d lines" % [n, last.box.position, box.position, last.its.position, its.position, hud._door_lines.size()]
				check("frame %d: on next door, %s on %s" % [n, box, its], not box.intersects(its))
		last = {"seen": seen, "a": a, "box": box, "its": its, "worst": last.get("worst", "")}
		lines = maxi(lines, hud._door_lines.size())
		if nth > 0 and n % nth == 0:
			root.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [arg("pics", ""), tag, n], 0.8)
	print("'%s', %s: %d frames, up to %d lines, in view for %d. Not to be seen in %d of the %d pictures while it is said, beside it in %d, at most %.1f px further than next door in one frame" % [BACK, look, n, lines, in_view, hidden, frames, beside, most])
	print("     ", last.get("worst", ""))
	check("they are gone for %d frames" % hidden, hidden <= (12 if look == "away" else 0))
	check("they are beside it in %d frames" % beside, beside == 0)
	check("they jump %.1f px" % most, most < 12.0)


## In the picture as it is drawn: how much of that part is as bright and as yellow as its letters.
func lettered(box: Rect2) -> float:
	var image := root.get_texture().get_image()
	var k: float = image.get_size().x / hud._hud.size.x
	var part := image.get_region(Rect2i(Rect2(box.position * k, box.size * k)).intersection(Rect2i(Vector2i.ZERO, image.get_size())))
	var many := 0
	for y in range(0, part.get_height(), 2):
		for x in range(0, part.get_width(), 2):
			var c := part.get_pixel(x, y)
			if c.get_luminance() > 0.7 and c.r - c.b > 0.1:
				many += 1
	return many * 4.0 / maxf(part.get_width() * part.get_height(), 1.0)


## On the letters and right between them: how much brighter the letters are, where the floor is brightest.
func hinted() -> void:
	var label: Label = hud._hint
	var text := label.text
	var worst := {}
	var n := 0
	while label.text == text and label.modulate.a > 0.8 and n < 60 * 30:
		await RenderingServer.frame_post_draw
		n += 1
		if n % 15 != 0:
			continue
		var image := root.get_texture().get_image()
		var k: float = image.get_size().x / hud._hud.size.x
		var box: Rect2 = hud._hint_rect()
		var part := image.get_region(Rect2i(Rect2(box.position * k, box.size * k)))
		var all := []
		for y in part.get_height():
			for x in part.get_width():
				all.append(part.get_pixel(x, y).get_luminance())
		all.sort()
		var letters: float = all[int(all.size() * 0.97)]
		var ground: float = all[int(all.size() * 0.4)]
		var floor_there := 0.0
		for x: float in [box.position.x - 60.0, box.end.x + 60.0]:
			floor_there = maxf(floor_there, image.get_pixel(int(x * k), int(box.get_center().y * k)).get_luminance())
		if worst.is_empty() or floor_there > worst.floor:
			worst = {"floor": floor_there, "letters": letters, "ground": ground, "image": image}
	print("'%s', %d frames. Where the floor is brightest, %.2f: letters %.2f, between them %.2f, %.1f to 1" % [text, n, worst.floor, worst.letters, worst.ground, (worst.letters + 0.05) / (worst.ground + 0.05)])
	check("it cannot be read", (worst.letters + 0.05) / (worst.ground + 0.05) > 4.5)
	if arg("pics", "") != "":
		worst.image.save_png("%s/%s_hint.png" % [arg("pics", ""), tag])
