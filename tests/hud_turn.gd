extends "res://tests/hud_shot17.gd"
# Next door's words while the player turns, looks up and down and walks. On every drawn frame:
# - with their place on the wall in view and nothing in the way they are on it, at most 2 px off;
# - with it out of view, turning and walking do not move them on the screen at all, and tilting the
#   view moves them no faster than it moves the wall;
# - as long as they can be seen they never move further in a frame than the wall did;
# - looking down at the lights under the floor, they are in the upper part of the screen.
# Run in a window with --fixed-fps 60 (and 30, and 144), at 1280x720 and 1920x1080.
#   -- --hud=<path>   tries another hud.gd

const AT := Vector3(-4.0, 1.35, 0.0)
const SPEEDS := [45.0, 120.0, 250.0, 500.0]
const STEP := 400.0              # how fast they may go round something else, px a second
const DOWN := -57.0

var cam: Camera3D
var place := AT
var frame := {}                  # what the last frame looked like
var worst := {}
var busy := false                # something else is on the screen: they may be on their way round it
var totals := none()
var row := []                    # lights under the floor along the wall, as in the ninth scene


func fresh(layout := "corner") -> void:
	super(layout)
	back.texture = null


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hud="):
			var script: GDScript = load("res://scripts/hud.gd")
			script.source_code = FileAccess.get_file_as_string(a.get_slice("=", 1))
			script.reload()
	super()


func run() -> void:
	cam = Camera3D.new()
	cam.fov = 70.0
	root.add_child(cam)
	for with: String in ["nothing else", "the panel and a reply box", "a box in the panel"]:
		busy = with != "nothing else"
		worst = none()
		for speed: float in SPEEDS:
			await set_up(with)
			# away to one side and back, to the other and back, with a stop where it is out of view
			for way: float in [1.0, -1.0]:
				await turn(way * 75.0, 0.0, speed)
				await still(0.3)
				await turn(-way * 75.0, 0.0, speed)
				await still(0.3)
			print("%s, %d deg/s: %s" % [with, speed, told()])
			judge("%s, side to side at %d" % [with, speed])
			await set_up(with)
			await turn(0.0, 60.0, speed)
			await still(0.2)
			await turn(0.0, -120.0, speed)
			await still(0.2)
			await turn(0.0, 60.0, speed)
			judge("%s, up and down at %d" % [with, speed])
			await set_up(with)
			await turn(360.0, 0.0, speed)
			await turn(-360.0, 0.0, speed)
			judge("%s, all the way round at %d" % [with, speed])
			# the way a hand does it: never only sideways
			await set_up(with)
			await turn(80.0, 25.0, speed)
			await turn(10.0, -40.0, speed)
			await turn(-85.0, 5.0, speed)
			await turn(-90.0, -15.0, speed)
			await turn(120.0, 30.0, speed)
			await turn(-30.0, -5.0, speed)
			judge("%s, sideways and up at %d" % [with, speed])
			await look_down(with, speed)
		await walk_past(with)
		await a_new_line(with)
		await aloud(with)
	await the_row_at_the_wall()
	await far_away()
	await over_the_world()
	await a_hand(4000)
	print("all of it: ", totals)


func none() -> Dictionary:
	return {"off": 0.0, "held": 0.0, "jump": 0.0, "low": 0.0, "on": "", "free": 0, "out": 0, "gone": 0, "frames": 0}


func told() -> String:
	return "%d px off the wall in view, %d px of movement out of view, %d px further than the wall in one frame, not seen in %d of %d frames" \
			% [ceili(worst.off), ceili(worst.held), ceili(worst.jump), worst.gone, worst.frames]


func judge(what: String) -> void:
	check("%s: %s%s" % [what, told(), worst.on], worst.off <= 2.0 and worst.held <= 0.01 and worst.jump <= 1.5 and worst.on == "")
	check("%s: %d px too low while looking down" % [what, worst.low], worst.low <= 0.0)
	for key: String in totals:
		if key in ["free", "out", "gone", "frames"]:
			totals[key] += worst[key]
		elif key != "on":
			totals[key] = maxf(totals[key], worst[key])
	worst = none()


func set_up(with: String) -> void:
	frame = {}
	place = AT
	fresh()
	cam.position = Vector3(0, 1.6, 0)
	cam.rotation_degrees = Vector3(0, 90, 0)
	hud.neighbour_from(cam, place)
	hud.third_key("next door")
	hud.neighbour_say(T("201.23"), 0.2)
	if with == "the panel and a reply box":
		hud.trace_add(T("201.1"), "ok")
		hud.trace_add(T("343.1a"), "ok")
		hud.reply([T("230.4a"), T("230.4b")])
	elif with == "a box in the panel":
		hud.box([T("341.1a"), T("341.2a"), T("341.1c")], 0.0)
	for i in 10:
		await one_frame()
	hud.neighbour_say(T("201.24"), 60.0)
	await still(2.2)
	frame = {}
	worst = none()


## One frame: the view has moved, then the words are placed, then it is drawn.
func one_frame() -> void:
	hud._door_until = hud._t + 9.0
	if busy and hud._choice_small:
		hud._awake_until = hud._t + 3.0      # the panel stays open
	hud.neighbour_from(cam, place)
	hud.keep_clear_from(cam, row)
	await process_frame
	look()


func tick() -> float:
	return maxf(root.get_process_delta_time(), 0.002)


func still(seconds: float) -> void:
	for i in ceili(seconds / tick()):
		await one_frame()


func turn(yaw: float, pitch: float, speed: float) -> void:
	var long := Vector2(yaw, pitch).length() / speed
	var from := cam.rotation_degrees
	var t := 0.0
	while t < long:
		t = minf(t + tick(), long)
		cam.rotation_degrees = from + Vector3(pitch, yaw, 0.0) * t / long
		await one_frame()


## The lights lie in a ring round you: you look down at them, turn, and look up again somewhere else.
func look_down(with: String, speed: float) -> void:
	await set_up(with)
	await turn(0.0, DOWN, speed)
	await still(0.3)
	var before: float = rect_of(newest()).get_center().y
	await turn(360.0, 0.0, speed)
	await still(0.3)
	check("%s: the same height after a full turn: %d, %d" % [with, before, rect_of(newest()).get_center().y], absf(rect_of(newest()).get_center().y - before) < 4.0 or busy)     # the panel may be just above
	await turn(180.0, 0.0, speed)
	await still(0.3)
	if not busy:
		check("facing away, up at the side: %s" % rect_of(newest()), rect_of(newest()).get_center().y < hud._hud.size.y * 0.4)
	await turn(0.0, -DOWN, speed)
	await still(0.3)
	await turn(180.0, 0.0, speed)
	judge("%s, looking down at %d" % [with, speed])


func walk_past(with: String) -> void:
	for facing: float in [90.0, 50.0]:
		await set_up(with)
		cam.position = Vector3(-1.6, 1.6, 5.0)
		cam.rotation_degrees.y = facing
		await still(1.0)
		frame = {}
		worst = none()
		for i in ceili(10.0 / 3.6 / tick()):
			cam.position.z -= 3.6 * tick()
			cam.position.y = 1.6 + sin(hud._t * 0.8) * 0.025
			await one_frame()
		judge("%s, walking past, facing %d" % [with, facing])


## While you turn, it says something else.
func a_new_line(with: String) -> void:
	for speed: float in [120.0, 500.0]:
		await set_up(with)
		later(0.1, func() -> void:
			hud._door_free_at = 0.0
			hud.neighbour_say(T("201.12"), 60.0))
		await turn(75.0, 0.0, speed)
		await turn(-75.0, 0.0, speed)
		await still(0.8)
		check("%s: a new line while turning, then on its place: %.1f" % [with, off_now()], off_now() <= 2.0 or busy)
		check("%s: nothing on anything%s" % [with, worst.on], worst.on == "")


func aloud(with: String) -> void:
	await set_up(with)
	hud.next_aloud(T("350.3"), 60.0)
	await still(1.0)
	frame = {}
	worst = none()
	for speed: float in SPEEDS:
		await turn(75.0, 0.0, speed)
		await turn(-75.0, 0.0, speed)
	judge("%s, out loud" % with)


## You look down at your own words in a row along the wall, which next door's are never to be on, and turn. The row
## goes past them. They stand still, or are not to be seen for a moment, and nothing that was said is lost.
func the_row_at_the_wall() -> void:
	busy = false
	for speed: float in SPEEDS:
		for tilt: float in [0.0, -20.0, DOWN]:        # at 25 they may be over or under it, by which way they came
			await set_up("nothing else")
			place = Vector3(-5.5, 1.35, -1.5)
			row = range(11).map(func(i: int) -> Vector3: return Vector3(-4.7, -0.45, 3.0 - 0.75 * i))
			cam.rotation_degrees = Vector3(tilt, 75.0, 0.0)
			await still(1.2)
			frame = {}
			worst = none()
			var many: int = hud._door_lines.size()
			var height: float = rect_of(newest()).get_center().y
			for way: float in [-150.0, 150.0, 120.0, -120.0]:
				await turn(way, 0.0, speed)
				if way == 150.0 or way == -120.0:
					await still(0.6)
					frame = {}
					check("the row, %d down at %d: back where they were: %d, %d" % [-tilt, speed, height, rect_of(newest()).get_center().y], absf(height - rect_of(newest()).get_center().y) < (4.0 if tilt > DOWN else 60.0))     # further along the edge the row is higher or lower
			check("the row, %d down at %d: %d lines, then %d" % [-tilt, speed, many, hud._door_lines.size()], many == hud._door_lines.size())
			print("the row, %d down, %d deg/s: %s" % [-tilt, speed, told()])
			judge("the row, %d down at %d" % [-tilt, speed])
			row = []


## Its light goes away very fast: they stay with it. And it is somewhere else all at once: they go out, and come up there.
func far_away() -> void:
	busy = false
	await set_up("nothing else")
	cam.rotation_degrees.y = 60.0
	place = Vector3(-30.0, 8.0, -20.0)
	await still(1.0)
	frame = {}
	worst = none()
	var least := 1.0
	for i in ceili(1.0 / tick()):
		place += Vector3(-0.8, 0.1, -0.5) * tick() * 60.0
		await one_frame()
		least = minf(least, hud._place_lit)
	judge("far away and fast")
	check("they do not blink: %.2f" % least, least >= 1.0)
	place = Vector3(-10.0, 1.35, -5.0)
	var seen_at := []
	for i in ceili(0.5 / tick()):
		await one_frame()
		if hud._place_lit > 0.04 and not rect_of(newest()).get_center().round() in seen_at:
			seen_at.append(rect_of(newest()).get_center().round())
	check("somewhere else: two places and nothing between them: %s" % [seen_at], seen_at.size() == 2)


## words_over_world(): where they are drawn, in this very frame, and nothing that is not to be seen.
func over_the_world() -> void:
	busy = false
	await set_up("nothing else")
	check("two lines: %s" % [hud.words_over_world()], hud.words_over_world().size() == 2)
	hud.under(T("320.9c"))
	hud.hint("stand over it · E to send it back", 20.0)
	hud.prompt("E")
	await still(1.0)
	var got := []
	hud.placed.connect(func() -> void: got.assign(hud.words_over_world()))
	for i in 20:
		cam.rotation_degrees.y += 3.0
		await one_frame()
		var k: float = root.get_visible_rect().size.x / hud._hud.size.x
		var all: Array = [hud._under_label, hud._hint, hud._prompt] + (hud._door_lines.map(func(l: Dictionary) -> Label: return l.label) if hud._door.modulate.a > 0.2 else [])
		if hud._door.modulate.a > 0.0 and hud._door.modulate.a <= 0.2:
			continue
		check("as many as there are: %s" % [got], got.size() == all.size())
		for one: Control in all:
			var box := one.get_combined_minimum_size()
			var middle := one.get_global_rect().get_center() * k
			check("%s is one of them: %s in %s" % [one.name, middle, got], got.any(func(r: Rect2) -> bool: return r.get_center().distance_to(middle) < 3.0 and r.size.distance_to(box * k) < 1.0))
	hud.placed.disconnect(hud.placed.get_connections()[-1].callable)
	hud.cut("black")
	await frames(2)
	check("nothing left after a cut", hud.words_over_world().is_empty())
	hud.cut("")


## Anybody: quick and slow, stopping anywhere, walking a little.
func a_hand(count: int) -> void:
	seed(5)
	busy = false
	await set_up("nothing else")
	var speed := Vector2.ZERO
	var want := Vector2.ZERO
	for i in count:
		if randf() < 0.03:
			want = [Vector2.ZERO, Vector2(randf_range(-1, 1), randf_range(-0.4, 0.4)) * [40.0, 150.0, 400.0].pick_random()].pick_random()
		speed = speed.lerp(want, 0.3)
		cam.rotation_degrees.y += speed.x * tick()
		cam.rotation_degrees.x = clampf(cam.rotation_degrees.x + speed.y * tick(), -77.0, 77.0)
		cam.position.x = clampf(cam.position.x + sin(i * 0.01) * 0.03, -2.5, 3.0)
		await one_frame()
	print("a hand on the mouse: ", told())
	judge("a hand on the mouse")


## Where it belongs on the screen, by the camera itself, and whether that is in view.
func on_wall() -> Array:
	var size: Vector2 = hud._hud.size
	if cam.is_position_behind(place):
		return [Vector2.INF, false]
	var at := cam.unproject_position(place) * size / root.get_visible_rect().size
	return [at, Rect2(Vector2.ZERO, size).has_point(at)]


func newest() -> Label:
	return hud._call_label if hud._calling else hud._door_lines[-1].label if not hud._door_lines.is_empty() else null


func rect_of(label: Label) -> Rect2:
	return Rect2(label.get_global_transform().origin, label.get_minimum_size())


func off_now() -> float:
	return rect_of(newest()).get_center().distance_to(on_wall()[0])


## After a frame has been drawn: what was on it, compared with the one before.
func look() -> void:
	var label := newest()
	if label == null:
		return
	var size: Vector2 = hud._hud.size
	var me := rect_of(label)
	var all := me
	if not hud._calling:
		for line: Dictionary in hud._door_lines:
			all = all.merge(rect_of(line.label))
	var wall := on_wall()
	var now := {"at": me.get_center(), "a": seen(label), "wall": wall[0], "in": wall[1], "who": label, "tilt": cam.rotation.x}
	var on := overlap() if busy else ""
	if on != "" and worst.on == "":
		worst.on = ", " + on
	worst.frames += 1
	if now.a <= 0.04:
		worst.gone += 1
	elif wall[1]:
		# all of it, if it stood exactly on its place
		var there := Rect2(all.position + wall[0] - now.at, all.size)
		var free := Rect2(Vector2.ONE * 64.0, size - Vector2.ONE * 128.0).encloses(there)
		if busy:
			for text in texts():
				if text.group != label and not hud._door_lines.any(func(l: Dictionary) -> bool: return l.label == text.group):
					free = free and not text.rect.grow(17.0).intersects(there)
		# after something was in the way: a moment to come back
		# nor under the row, or so close above it that they go below it
		for light in row:
			var at := cam.unproject_position(light) * size / root.get_visible_rect().size
			free = free and (at.x < there.position.x - 150.0 or at.x > there.end.x + 150.0 or at.y - 56.0 > maxf(280.0, there.end.y + 60.0))
		var since: float = frame.get("since", 0.0) + tick() if free else 0.0
		now.since = since
		if free and (not busy and row.is_empty() or since > 0.35):
			worst.free += 1
			worst.off = maxf(worst.off, now.at.distance_to(wall[0]))
	for light in row:
		if now.a > 0.3 and not cam.is_position_behind(light) and all.grow(8.0).has_point(cam.unproject_position(light) * size / root.get_visible_rect().size):
			worst.on = ", on a light of the row"
	if row.is_empty() and now.a > 0.04 and not wall[1] and now.tilt <= deg_to_rad(DOWN + 1.0):
		worst.low = maxf(worst.low, all.end.y - size.y * (0.42 if not busy else 0.55))      # a box may be up there itself
	var around := STEP * tick() if busy or not row.is_empty() and wall[1] else 0.0
	if not frame.is_empty() and frame.who == label and frame.a > 0.04 and now.a > 0.04:
		var moved: float = now.at.distance_to(frame.at)
		if wall[1] or frame["in"]:
			var its: float = INF if wall[0] == Vector2.INF or frame.wall == Vector2.INF else wall[0].distance_to(frame.wall)
			worst.jump = maxf(worst.jump, moved - its - around)
		elif is_equal_approx(now.tilt, frame.tilt):
			worst.out += 1
			worst.held = maxf(worst.held, moved - around)
		else:
			# the wall itself, in the middle of the screen, for as much
			var its := absf(now.tilt - frame.tilt) * size.y * 0.5 / tan(deg_to_rad(cam.fov * 0.5))
			worst.jump = maxf(worst.jump, moved - its * 1.6 - around)
	frame = now
