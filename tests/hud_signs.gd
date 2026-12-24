extends SceneTree
# Next door's words and what there is to answer, in the real game: from all over your square, in every direction,
# a little up and down, and while you turn. The words must never touch what is written on the answers.
#   --fixed-fps 60 --script res://tests/hud_signs.gd -- --autoplay --speed=3 --start=first_2 --when=labs
#   --when=labs|yours|its      what has to be there: LAB 1 and LAB 2, a question of yours, a question of its
#   --lines=3                  so many things said, one after the other (they are in the script)
#   --most=1                   and never more than so many at a time
#   --wall                     also at the wall, right in front of its room
#   --every=3                  only every third direction
#   --pitches=20,10            only looking so far up or down
#   --still                    without the turning
#   --note=<file>              where every view had them, to compare two builds
#   --wait=30                  for an older build, which let the words slide: so many frames until they are there
#   --pics=<folder>

const SAID := ["51.2", "52.3", "53.3"]
const SPEEDS := [45.0, 120.0, 250.0, 500.0]
const PITCHES := [0.0, -10.0, 10.0, -20.0, 20.0]

var main: Node
var hud: Node
var wrong := 0
var slid := 0.0
var stepped := 0.0
var note: FileAccess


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


func check(what: String, ok: bool) -> void:
	if not ok:
		wrong += 1
		print("WRONG: ", what)


# ---- what is where on the screen

## What is really drawn of a text: from the top of its tall letters to its lowest line.
func sign_rect(l: Label3D, cam: Camera3D, k: float) -> Rect2:
	if l.text.strip_edges() == "" or cam.is_position_behind(l.global_position):
		return Rect2()
	var fs := l.font_size
	var wide := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var base := l.font.get_ascent(fs) - wide.y * 0.5
	var low := base
	for c in "gjpqy_":
		if l.text.contains(c):
			low = base + 0.2 * fs
	var turned := l.billboard == BaseMaterial3D.BILLBOARD_DISABLED
	var right := l.global_basis.x.normalized() if turned else cam.global_basis.x
	var up := l.global_basis.y.normalized() if turned else cam.global_basis.y
	var out := Rect2()
	for x: float in [-0.5 * wide.x, 0.5 * wide.x]:
		for y: float in [base - 0.72 * fs, low]:
			var at := l.global_position + (right * x - up * y) * l.pixel_size
			if cam.is_position_behind(at):
				return Rect2()
			var s := cam.unproject_position(at) * k
			out = Rect2(s, Vector2.ZERO) if out == Rect2() else out.expand(s)
	return out


func signs() -> Array:
	var w: Node = main.world
	var out := []
	for i in 2:
		out.append_array([w._more.answers[i][3], w._more.answers[i][4], w._rev_next_labels[i]])
	for p in w._peds:
		out.append(p.label)
	out.append_array(w._nb_labels)
	out.append(w._nb_sign)
	return out.filter(func(l: Label3D) -> bool: return l.is_visible_in_tree() and l.modulate.a > 0.2)


func words() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for line in hud._door_lines:
		var l: Label = line.label
		if l.visible and l.modulate.a * hud._door.modulate.a > 0.1:
			var s := l.get_minimum_size()
			var row := s.y / (l.text.count("\n") + 1)
			out.append(Rect2(l.get_global_transform().origin + Vector2(0, row * 0.22), Vector2(s.x, s.y - row * 0.36)))
	return out


## [how near, what]. Under 0: on it.
func nearest() -> Array:
	var cam: Camera3D = main.player.camera
	var k: float = hud._hud.size.y / root.get_visible_rect().size.y
	var best := [INF, ""]
	var said := words()
	for l: Label3D in signs():
		var r := sign_rect(l, cam, k)
		if not r.has_area() or not Rect2(Vector2.ZERO, hud._hud.size).intersects(r):
			continue
		for a in said:
			var over := a.intersection(r)
			var far := Vector2(maxf(maxf(a.position.x - r.end.x, r.position.x - a.end.x), 0.0), maxf(maxf(a.position.y - r.end.y, r.position.y - a.end.y), 0.0)).length()
			if over.has_area():
				far = -minf(over.size.x, over.size.y)
			if far < best[0]:
				best = [far, l.text]
	return best


# ---- the test

func go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	hud = main.hud
	var frames := 0
	while not there():
		await process_frame
		frames += 1
		if frames > 60 * 240:
			print("WRONG: it never came")
			quit(1)
			return
	for c in main.game.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
			c.set_process(false)
	Engine.time_scale = 1.0
	main.player.auto_on = true
	main.player.auto_move = Vector2.ZERO
	await still(1.5)
	main.story.set_process(false)                # its clock stands, and so does everything that waits for it
	var tag := "%s, %s" % [arg("start", "x"), arg("when", "labs")]
	for i in arg("lines", "1").to_int() - hud._door_lines.size():
		hud._push_door(main.story.T(SAID[i]))
		await still(0.5)
	print("== %s: scene '%s', beat %s, %d lines, %d signs, the words at %s" % [tag, main.story.scene, main.story.beat, hud._door_lines.size(), signs().size(), main.story.words_at()])
	if arg("note", "") != "":
		note = FileAccess.open(arg("note", ""), FileAccess.WRITE)
	await all_over(tag)
	if arg("still", "") == "":
		await turning(tag)
	print("%s: coming back into view, at most %.1f px from where its light has gone meanwhile; round other text, at most %.1f px" % [tag, slid, stepped])
	print("hud_signs.gd, %s: %s" % [tag, "ok" if wrong == 0 else "%d WRONG" % wrong])
	quit()


func there() -> bool:
	if hud == null or not main.playing or hud._door_lines.is_empty() or not hud._place_on:
		return false
	var w: Node = main.world
	match arg("when", "labs"):
		"labs":
			return w._more.answers_rise >= 1.0
		"yours":
			return w._ped_rise >= 1.0
		"its":
			return w._nb_sign_text != "" and w._nb_task >= 1.0
	return false


func spots() -> Array[Vector2]:
	var area: Rect2 = main.world.WORK_AREA.grow(-0.1)
	var out: Array[Vector2] = []
	for x in 8:
		for z in 4:
			out.append(area.position + area.size * Vector2(x / 7.0, z / 3.0))
	if arg("wall", "") != "":
		for z: float in [-66.0, -64.0, -62.0]:
			out.append_array([Vector2(-9.0, z), Vector2(-10.2, z)])
	return out


func stand(at: Vector2) -> void:
	main.player.position = Vector3(at.x, main.player.position.y, at.y)


func look(yaw: float, pitch: float) -> void:
	main.player.yaw = yaw
	main.player.pitch = pitch


func still(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await frame()


func frame() -> void:
	hud._door_until = hud._t + 9.0
	while arg("most", "") != "" and hud._door_lines.size() > arg("most", "").to_int():
		hud._discard(hud._door_lines.pop_front().label)
	await RenderingServer.frame_post_draw


## Every place, every direction, every tilt, once everything stands still.
func all_over(tag: String) -> void:
	var slow := arg("wait", "0").to_int()
	var pitches: Array = Array(arg("pitches", "").split(",", false)).map(func(p: String) -> float: return p.to_float()) if arg("pitches", "") != "" else PITCHES
	for pitch: float in pitches:
		var worst := [INF, ""]
		var where := ""
		var views := 0
		var on := 0
		var close := 0
		for at in spots():
			stand(at)
			for turn in range(0, 24, arg("every", "1").to_int()):
				look(TAU * turn / 24.0, deg_to_rad(pitch))
				await frame()
				for i in slow:
					await frame()
				if "_place_lit" in hud:
					for i in 40:
						if hud._place_lit >= 1.0 and not hud.get("_place_out"):
							break
						await frame()
				var now := nearest()
				if note != null:
					note.store_line("%d %s %d %s %.2f %s" % [pitch, at.snapped(Vector2.ONE * 0.01), turn * 15, "-" if now[0] == INF else str(roundi(now[0])), hud._door.modulate.a, " ".join(words().map(func(r: Rect2) -> String: return str(r.position.round())))])
				if now[0] == INF:
					continue
				views += 1
				on += int(now[0] <= 0.0)
				close += int(now[0] < 20.0)
				if now[0] < worst[0]:
					worst = now
					where = "at %s, %d degrees round, near '%s'" % [at.snapped(Vector2.ONE * 0.1), turn * 15, worst[1]]
					if arg("pics", "") != "":
						root.get_texture().get_image().save_png("%s/worst_%d.png" % [arg("pics", ""), pitch])
		var told := "%s, looking %d: %d views with both, %d touching, %d nearer than 20 px, nearest %d px %s" % [tag, pitch, views, on, close, worst[0], where]
		print(told)
		check(told, on == 0)


## Right round and back, from nine places: no touching while it moves either, and nothing off the wall.
func turning(tag: String) -> void:
	var area: Rect2 = main.world.WORK_AREA.grow(-0.4)
	for speed: float in SPEEDS:
		var worst := [INF, ""]
		var on := 0
		var both := 0
		var off := 0.0
		for i in 9:
			stand(area.position + area.size * Vector2((i % 3) * 0.5, (i / 3) * 0.5))
			for pitch: float in [0.0, -12.0, 12.0]:
				look(0.0, deg_to_rad(pitch))
				await still(0.5)
				var count := ceili(360.0 / speed * 60.0)
				for n in count:
					look(TAU * (n + 1) / count, deg_to_rad(pitch))
					await frame()
					off = maxf(off, from_the_wall())
					var now := nearest()
					if now[0] == INF:
						continue
					both += 1
					on += int(now[0] <= 0.0)
					if now[0] < worst[0]:
						worst = now
		var told := "%s, turning at %d: %d frames with both, %d touching, nearest %d px '%s', %.1f px off the wall" % [tag, speed, both, on, worst[0], worst[1], off]
		print(told)
		check(told, on == 0 and off <= 2.0)


## How far the first line, or the only one, is from its spot, if the spot is far enough inside the screen and nothing is in the way.
func from_the_wall() -> float:
	var cam: Camera3D = main.player.camera
	var place: Vector3 = main.story.words_at()
	if hud._door_lines.is_empty() or cam.is_position_behind(place) or hud._door.modulate.a <= 0.0:
		return 0.0
	if "_place_off" in hud and (hud._place_off != Vector2.ZERO or hud._place_out):
		return 0.0
	if hud.get("_stand_left"):               # its light has moved while you looked away: they are on their way over to it
		slid = maxf(slid, (hud._stand_slip * hud._stand_left).length())
		return 0.0
	if hud.has_method("_place_under") and hud._place_goal.distance_to(hud._place_from(hud._stand)) > 0.6:
		stepped = maxf(stepped, hud._place_goal.distance_to(hud._place_from(hud._stand)))      # round the prompt, or your own words
		return 0.0
	var spot: Vector2 = cam.unproject_position(place) * hud._hud.size / root.get_visible_rect().size
	var newest: Label = hud._door_lines[-1].label
	var first: Dictionary = hud._door_lines[0 if "_hangs" in hud and hud._hangs else -1]
	var line: Label = first.label
	var half := Vector2(newest.get_minimum_size().x, line.get_minimum_size().y) * 0.5
	var all: Vector2 = hud._place_block()
	var room: Rect2 = Rect2(Vector2(64.0 + half.x, 64.0 + all.y), hud._hud.size - Vector2(128.0 + all.x + half.x, 128.0 + all.y * 2.0))
	if not room.has_point(spot):
		return 0.0
	half.x += 17.0 * float(hud._door_lines[-1].mine)
	# what you say is further in
	return (line.get_global_transform().origin + Vector2(-34.0 * float(first.mine), 0.0) + half).distance_to(spot)
