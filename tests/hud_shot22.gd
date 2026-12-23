extends "res://tests/hud_shot17.gd"
# The last meeting with next door. A stand-in for it stands in the middle of the view, as tall as you, with
# the big word in front of it and six lines round it. Checked on every drawn frame, also while you turn:
# - next door's words, its head and shoulders, the word and the six lines are never on each other, nor is
#   one_key() on next door's words; looking level it is clear of the big word as well;
# - next door's words stay beside it and do not jump while they can be seen;
# - one_key() stands still and is always there. What is in the world goes by behind it.
# And one_key() by itself, neighbour_unsay(), and what comes from behind you.
# Run in a window with --fixed-fps 60, at 1280x720 and 1920x1080. Pictures go to tests/out/hud22/, or --to=<folder>.
#   -- --only=<part>   stay, leave, turn, key, unsay or past

const WINDOW := Vector2(1280, 720)
const HEAD := 1.72               # its middle, above the floor
const YELLOW := Color("#f6f0a6")

var cam: Camera3D
var figure: MeshInstance3D
var figure_mat: ShaderMaterial
var floor_mat: ShaderMaterial
var big: Label3D
var round_it: Array[Label3D] = []
var hung := true                 # the words follow the camera every frame, as in the game
var to := "res://tests/out/hud22/"
var frame := {}
var worst := {}
var key_at := Vector2.INF


func run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="):
			to = a.get_slice("=", 1)
		if a.begins_with("--only="):
			only = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
	build()
	for part: String in ["key", "unsay", "past", "stay", "leave", "turn"]:
		if only == "" or part in only.split(","):
			set_up()
			await call("part_" + part)
			print("%s: done, %d wrong so far" % [part, bad])


func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(to + label + ("" if root.size.y == 720 else "_%d" % root.size.y) + ".png")


# ---------- the stand-in ----------

func build() -> void:
	back.queue_free()
	cam = Camera3D.new()
	cam.fov = 70.0
	root.add_child(cam)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("#04060a")
	root.add_child(sky)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	floor_mat = shader("shader_type spatial; render_mode unshaded; uniform vec3 lit; varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 g = abs(fract(p.xz) - 0.5);
	float line = smoothstep(0.485, 0.497, max(g.x, g.y));
	float near = 1.0 - smoothstep(1.5, 6.0, length(p.xz - vec2(0.0, -2.0)));
	ALBEDO = vec3(0.01, 0.015, 0.025) + lit * near * 0.55 + (vec3(0.25, 0.35, 0.45) + lit * near) * line * 0.5;
}")
	ground.material_override = floor_mat
	root.add_child(ground)
	figure = MeshInstance3D.new()
	figure.mesh = QuadMesh.new()
	figure.mesh.size = Vector2(2.6, 2.6)
	figure_mat = shader("shader_type spatial; render_mode unshaded, blend_add, depth_draw_never; uniform vec3 color; uniform float white = 0.0;
float blob(vec2 p, vec2 at, vec2 r) { return 1.0 - smoothstep(0.55, 1.0, length((p - at) / r)); }
void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - vec2(0.5, 0.0)) * 2.6;
	float a = max(blob(p, vec2(0.0, 1.72), vec2(0.15, 0.17)), blob(p, vec2(0.0, 1.12), vec2(0.27, 0.52)));
	a = max(a, blob(p, vec2(0.0, 0.5), vec2(0.2, 0.6)));
	float glow = 0.4 * exp(-1.6 * length((p - vec2(0.0, 1.2)) / vec2(0.7, 1.1)));
	ALBEDO = mix(color, vec3(1.0), white) * (a + glow);
}")
	figure.material_override = figure_mat
	root.add_child(figure)
	big = letters(T("350.1"), 300, 0.0009, Color("#f4f8ff"))
	var its := ["come to the wall", "sorry. i always do that", "i thought you meant here", "you keep it tonight", "i like playing catc", "that is just you and me"]
	var where := [Vector3(-1.75, 2.0, -3.1), Vector3(1.75, 1.95, -3.3), Vector3(-1.5, 1.45, -2.8), Vector3(1.55, 1.4, -2.9), Vector3(-1.7, 0.95, -3.0), Vector3(1.75, 0.9, -3.1)]
	for i in 6:
		var line := letters(its[i], 48, 0.0022, YELLOW)
		line.position = where[i]
		round_it.append(line)


func shader(code: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code
	return mat


func letters(text: String, size: int, pixel: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = hud._serif
	label.font_size = size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	root.add_child(label)
	return label


## `far`: how many metres away next door stands. The word is low in front of it.
func set_up(far := 3.0, word := true, lines := true) -> void:
	hud.reset()
	hud.set_chrome(false, 0.0)
	cam.position = Vector3(0, 1.6, 0)
	cam.rotation = Vector3.ZERO
	figure.position = Vector3(0, 1.3, -far)
	figure_mat.set_shader_parameter("color", Vector3(YELLOW.r, YELLOW.g, YELLOW.b))
	figure_mat.set_shader_parameter("white", 0.0)
	floor_mat.set_shader_parameter("lit", Vector3(YELLOW.r, YELLOW.g, YELLOW.b))
	big.visible = word
	big.position = Vector3(0, 0.96, -1.6)       # on the screen it is where the real one is
	for line in round_it:
		line.visible = lines
	frame = {}
	worst = {"on": "", "slip": 0.0, "unseen": 0, "frames": 0, "key_unseen": 0, "key_moved": 0.0, "behind": 0}
	key_at = Vector2.INF


# --- what the game has to do every frame

func rect_3d(points: Array) -> Rect2:
	var out := Rect2()
	for p: Vector3 in points:
		if cam.is_position_behind(p) or (cam.global_transform.affine_inverse() * p).z > -0.1:
			return Rect2()
		var at := cam.unproject_position(p)
		out = out.expand(at) if out != Rect2() else Rect2(at, Vector2(0.01, 0.01))
	return out


## Round the letters, without the air above and below them.
func corners(label: Label3D) -> Array:
	var box := label.get_aabb()
	var font: Font = label.font
	var high := font.get_ascent(label.font_size) * label.pixel_size
	var low := font.get_descent(label.font_size) * label.pixel_size
	var line := box.get_center().y + (low - high) * 0.5
	var out := []
	for x: float in [box.position.x, box.end.x]:
		for y: float in [line - (0.02 if label == big else low), line + high * 0.8]:
			out.append(label.global_transform * Vector3(x, y, 0))
	return out


func head() -> Rect2:
	var side := cam.global_basis.x
	var at := Vector3(figure.position.x, 0, figure.position.z)
	return rect_3d([at + side * -0.3 + Vector3(0, 1.38, 0), at + side * 0.3 + Vector3(0, 1.9, 0)])


func all_of_it() -> Rect2:
	var side := cam.global_basis.x
	var at := Vector3(figure.position.x, 0, figure.position.z)
	return rect_3d([at + side * -0.3, at + side * 0.3 + Vector3(0, 1.9, 0)])


func in_world() -> Array:
	var out := [head(), rect_3d(corners(big)) if big.visible else Rect2()]
	for line in round_it:
		out.append(rect_3d(corners(line)) if line.visible else Rect2())
	return out


func over_head() -> Vector3:
	var at := figure.position + Vector3(0, HEAD - 1.3 + 0.2, 0)
	return at + Vector3(0, 0.17 * maxf(-(cam.global_transform.affine_inverse() * at).z, 0.5), 0)


func one_frame() -> void:
	figure.rotation.y = atan2(cam.position.x - figure.position.x, cam.position.z - figure.position.z)
	if hung:
		hud.neighbour_from(cam, over_head())
		hud.words_keep_off(in_world(), all_of_it())
	await process_frame
	look()


func still(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await one_frame()


func turn(yaw: float, pitch: float, speed: float) -> void:
	var from := cam.rotation_degrees
	var many := ceili(Vector2(yaw, pitch).length() / speed * 60.0)
	for i in many:
		cam.rotation_degrees = from + Vector3(pitch, yaw, 0.0) * (i + 1) / many
		await one_frame()


## This frame, as it is drawn.
func look() -> void:
	var k: float = root.get_visible_rect().size.x / hud._hud.size.x
	var there: Array[Dictionary] = []
	if hud._door.modulate.a > 0.04:
		for line: Dictionary in hud._door_lines:
			if line.label.visible and line.label.modulate.a > 0.04 and (line.label.visible_characters != 0 or line.label.get_child_count() > 0):
				there.append({"what": "next door: " + line.raw, "rect": Rect2(line.label.global_position * k, line.label.get_minimum_size() * k), "own": "door"})
				if there[-1].rect.intersects(all_of_it()):
					worst.on = " '%s' on next door, camera %s" % [line.raw, cam.rotation_degrees]
		if hud._calling and hud._call_label.modulate.a > 0.04 and hud._past_left() <= 0.0:
			there.append({"what": "out loud", "rect": Rect2(hud._call_label.global_position * k, hud._call_label.get_minimum_size() * k), "own": "door"})
	var words := there.size()
	if hud._key_line.visible and hud._key_line.modulate.a > 0.04:
		for label: Label in [hud._key_words, hud._key_over, hud._key_number]:
			if label.modulate.a > 0.04:
				there.append({"what": "the key: " + label.text, "rect": Rect2(label.global_position * k, label.get_minimum_size() * k), "own": "key"})
		var foot: Vector2 = hud._key_place + Vector2(hud._key_size.x * 0.5, 0.0)
		if key_at != Vector2.INF:
			worst.key_moved = maxf(worst.key_moved, foot.distance_to(key_at))
		key_at = foot
	elif not hud._key.is_empty():
		worst.key_unseen += 1
	var others := in_world()
	for i in others.size():
		if others[i].has_area():
			there.append({"what": "next door itself" if i == 0 else "the word" if i == 1 else round_it[i - 2].text, "rect": others[i], "own": "world"})
	for i in there.size():
		for j in range(i + 1, there.size()):
			if there[i].own == "key" and there[j].own == "world":
				if there[i].rect.intersects(there[j].rect) and there[j].what != "next door itself":
					worst.behind += 1
			elif there[i].own != there[j].own and there[i].rect.intersects(there[j].rect):
				worst.on = " '%s' on '%s' %s %s, camera %s" % [there[i].what, there[j].what, there[i].rect, there[j].rect, cam.rotation_degrees]
	worst.frames += 1
	if words == 0 and hud.neighbour_shown() and hud._door_lines.any(func(l: Dictionary) -> bool: return l.label.modulate.a > 0.2):
		worst.unseen += 1
	# how far they move that the world does not
	var now := {"token": hud._door_lines.size(), "at": hud._place, "lit": hud._place_lit, "wall": hud._stand}
	if words > 0 and not frame.is_empty() and frame.lit > 0.04 and frame.token == now.token:
		var more: float = now.at.distance_to(frame.at) - maxf(now.wall.distance_to(frame.wall), hud._off_by)
		if more > worst.slip:
			worst.slip = more
			worst.when = "%s to %s, its place %s to %s, facing %s" % [frame.at, now.at, frame.wall, now.wall, cam.rotation_degrees]
	frame = now


func judge(what: String, slip := 1.0e9, level := false) -> void:
	print("%s: next door's words moved at most %.1f px more than the world, not to be seen in %d of %d frames, the key line in %d, it moved %.1f px%s" % [what, worst.slip, worst.unseen, worst.frames, worst.key_unseen, worst.key_moved, worst.on])
	if what != "one key":                        # there it makes room for a hint
		check("%s: the key line stands still, %.1f px" % [what, worst.key_moved], worst.key_moved < 0.5)
	if slip < 1.0e9:
		check("%s: the key line is always there" % what, worst.key_unseen == 0)
	if level:
		check("%s: the word is not behind the key line, %d" % [what, worst.behind], worst.behind == 0)
	if worst.slip > 3.0:
		print("     ", worst.get("when"))
	check(what + ": one on another" + worst.on, worst.on == "")
	check("%s: they jump, %.1f px" % [what, worst.slip], worst.slip <= slip)
	worst = {"on": "", "slip": 0.0, "unseen": 0, "frames": 0, "key_unseen": 0, "key_moved": 0.0, "behind": 0}


## What one_key() gives back, and when.
func ask(text: String, limit := 0.0) -> Array:
	var got := [null, 0.0]
	var start: float = hud._t
	var go := func() -> void:
		got[0] = await hud.one_key(text, limit)
		got[1] = hud._t - start
	go.call()
	return got


## The colour of the brightest part of it: how much less blue than red.
func yellow_in(rect: Rect2) -> float:
	await RenderingServer.frame_post_draw
	var image := pixels(rect)
	var sum := Vector3.ZERO
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.get_luminance() > 0.75:
				sum += Vector3(c.r, c.g, c.b)
	return 1.0 - sum.z / maxf(sum.x, 0.001)


## That part of the screen as it is drawn.
func pixels(rect: Rect2) -> Image:
	var image := root.get_texture().get_image()
	var k := image.get_size().x / root.get_visible_rect().size.x
	return image.get_region(Rect2i(Rect2(rect.position * k, rect.size * k)))


func key_rect() -> Rect2:
	var k: float = root.get_visible_rect().size.x / hud._hud.size.x
	return Rect2(hud._key_words.global_position * k, hud._key_words.get_minimum_size() * k)


# ---------- the parts ----------

func part_key() -> void:
	for named in [true, false]:
		set_up(3.0, false, false)
		hud.third_key("next door" if named else "keep it under")
		var got := ask(T("350.5") if named else T("350.7a"))
		check("something to press a key for", hud.is_choosing())
		await still(0.6)
		check("low in the middle: %s" % key_rect(), absf(key_rect().get_center().x - root.get_visible_rect().size.x * 0.5) < 2.0 and key_rect().get_center().y > root.get_visible_rect().size.y * 0.8)
		var yellow := await yellow_in(key_rect())
		print("key 3 is '%s': the words are %.2f yellow" % [hud._key_over.text, yellow])
		check("its colour: %.2f" % yellow, yellow > 0.2 if named else yellow < 0.03)
		check("its name: " + hud._key_over.text, hud._key_over.text == ("next door" if named else "keep it under"))
		check("it counts as text over the world", hud.words_over_world().any(func(r: Rect2) -> bool: return r.grow(1.5).encloses(key_rect())))
		for wrong: int in [0, 1, 5, -1]:
			hud.pick(wrong)
		await still(0.2)
		check("only key 3", got[0] == null and hud.is_choosing())
		await still(8.0)
		check("no limit", got[0] == null)
		hud.pick(2)
		check("no longer", not hud.is_choosing())
		await still(0.05)
		check("pressed: %s" % [got], got[0] == true)
		await still(0.35)
		await shot("key_said_" + ("yellow" if named else "white"))
		check("the words stand alone for a moment", hud._key_line.modulate.a > 0.95 and hud._key_over.modulate.a <= 0.0)
		await still(1.3)
		check("and are gone", not hud._key_line.visible)
	# the time, and everything that takes it away
	hud.third_key("next door")
	var got := ask(T("350.5"), 2.0)
	await still(1.9)
	check("not yet", got[0] == null)
	await still(0.2)
	check("over after 2 s: %s" % [got], got[0] == false and absf(got[1] - 2.0) < 0.05)
	await still(0.6)
	check("gone after that", not hud._key_line.visible)
	for how: String in ["cut", "cancel_choice", "reset", "a box", "another"]:
		got = ask(T("350.5"))
		await still(0.5)
		var next := [null]
		match how:
			"cut": hud.cut("")
			"reset": hud.reset()
			"cancel_choice": hud.cancel_choice()
			"a box": hud.box([T("341.1a"), null, T("341.1c")], 0.0)
			"another": next = ask(T("380.4"))
		if how in ["cut", "reset", "a box"]:
			check(how + ": gone in that frame", not hud._key_line.visible)
		await still(0.05)
		check("%s: %s" % [how, got], got[0] == false)
		if how == "another":
			await still(0.5)
			hud.pick(2)
			await still(0.05)
			check("the other one", next[0] == true)
		elif how == "a box":
			check("the box is open", hud._asking())
			hud.reset()
	var box := [-5]
	var open := func() -> void: box[0] = await hud.box([T("341.1a"), null, T("341.1c")], 0.0)
	open.call()
	await still(0.4)
	got = ask(T("350.5"))
	await still(0.1)
	check("it takes a box away: %s" % [box], box[0] == -1 and not hud._choice_panel.visible and got[0] == null)
	await still(0.5)
	# the other texts low on the screen
	hud.hint(T("370.7"), 3.0)
	hud.under(T("350.7c"), 3.0)
	await still(0.8)
	check("not on the hint or on what you think: %s" % overlap(), overlap() == "")
	await shot("key_and_hint")
	judge("one key")


func part_unsay() -> void:
	set_up(3.0, false, false)
	await hud.neighbour_unsay(2.0)
	check("nothing there: at once", true)
	for case: String in ["alone", "after another"]:
		hud._clear_door()
		if case != "alone":
			hud.neighbour_say(T("350.4"), 0.4)
			await still(0.5)
		hud.neighbour_say(T("380.5"), 0.8)
		await still(1.2)
		var line: Dictionary = hud._door_lines[-1]
		var label: Label = line.label
		var at := label.global_position
		var before := key_free_picture(label)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			before = key_free_picture(label)
		var done := [false]
		var start: float = hud._t
		var took := [0.0]
		var go := func() -> void:
			await hud.neighbour_unsay(4.0)
			done[0] = true
			took[0] = hud._t - start
		go.call()
		await one_frame()
		await RenderingServer.frame_post_draw
		var off := differ(before, key_free_picture(label))
		print("the first frame of it differs from the one before by %.2f of 255" % off)
		check("it begins as it was: %.1f" % off, off < 3.0)
		var steps := []
		for i in 270:
			if done[0]:
				break
			await one_frame()
			if done[0]:
				break
			var whole: String = label.text.left(label.visible_characters)
			var all: String = whole + (label.text[line.going] if line.get("going", -1) >= 0 and line.part > 0.02 else "")
			if steps.is_empty() or steps[-1][0] != all:
				steps.append([all, snappedf(hud._t - start, 0.01)])
			check("nothing else moves", label.global_position.distance_to(at) < 1.0)
			if case == "alone" and i in [30, 95, 125, 170, 235]:
				await shot("unsay_%03d" % i)
		print("unsay, %s: %s, %.2f s" % [case, steps, took[0]])
		check("letter by letter", steps.map(func(s: Array) -> String: return s[0]) in [["yes", "ye", "y", ""], ["yes", "ye", "y"]])
		check("4 s: %.2f" % took[0], absf(took[0] - 4.0) < 0.06)
		if case == "alone":
			check("nothing left", hud._door_lines.is_empty())
		await still(1.2)
		check("nor of what was said before", hud._door_lines.is_empty())
	# said again right after it
	hud.neighbour_say(T("380.5"), 0.2)
	await still(0.6)
	check("it can say it again", hud._door_lines.size() == 1 and hud._door_lines[0].label.visible_characters == -1)
	hud.neighbour_unsay(2.0)
	await still(0.5)
	hud.cut("")
	await still(0.3)
	check("a cut ends it", hud._door_lines.is_empty())
	judge("unsaying")


## The words of one label as they are on the screen.
func key_free_picture(label: Label) -> Image:
	var k: float = root.get_visible_rect().size.x / hud._hud.size.x
	return pixels(Rect2(label.global_position * k, label.get_minimum_size() * k).grow(4.0))


func differ(a: Image, b: Image) -> float:
	return a.compute_image_metrics(b, false)["mean"]


func part_past() -> void:
	set_up(3.0, false, false)
	figure.position = Vector3(0, 1.3, 6.0)       # it stands behind you
	floor_mat.set_shader_parameter("lit", Vector3.ZERO)
	var text := T("370.6")
	var times := []
	for how: String in ["", "past"]:
		var start: float = hud._t
		var took := [0.0]
		var clear := [0.0]
		var go := func() -> void:
			await hud.next_aloud(text, -1.0, how)
			took[0] = hud._t - start
		go.call()
		var n := 0
		while took[0] == 0.0:
			if how == "past" and n in [2, 6, 12, 18, 26, 38, 54]:
				await shot("past_%02d" % n)
			n += 1
			await one_frame()
			var label: Label = hud._call_label
			if label.modulate.a >= 0.99 and label.scale == Vector2.ONE:
				clear[0] += 1.0 / 60.0
			check("it is there all the time: %.2f" % hud._place_lit, how == "" or hud._place_lit >= 1.0)
			if how == "past" and hud._t - start >= 0.9 and hud._t - start < 1.2:
				var middle: Vector2 = label.global_position + label.get_minimum_size() * 0.5
				check("it is there after 0.9 s: %s, %s" % [middle, label.scale], label.scale == Vector2.ONE and label.modulate.a >= 0.99 and middle.distance_to(hud._hud.size * Vector2(0.5, 0.4)) < 3.0)
		times.append(clear[0])
		print("out loud %s: %.2f s, still and whole for %.2f s" % [how, took[0], clear[0]])
		await still(0.3)
	check("as long as before: %s" % [times], times[1] >= times[0] - 0.02)
	# walking it comes along, and turning it stays there
	hud.next_aloud(T("370.14"), 9.0, "past")
	for i in 60:
		cam.position.z -= 0.05
		await one_frame()
	var label: Label = hud._call_label
	var at := label.global_position
	for i in 60:
		cam.position.z -= 0.05
		await one_frame()
	check("walking: %s, %s" % [at, label.global_position], label.global_position.distance_to(at) < 1.5)
	for i in 20:
		cam.rotation_degrees.y += 0.5
		await one_frame()
		var want: Vector2 = cam.unproject_position(cam.position + hud._past_way * 50.0) * hud._hud.size.x / root.get_visible_rect().size.x
		var is_at := label.global_position + label.get_minimum_size() * 0.5
		check("turning: %s, %s" % [want, is_at], want.distance_to(is_at) < 2.5)
	await turn(160.0, 0.0, 200.0)
	check("behind you: at the edge, and whole: %s" % label.global_position, Rect2(Vector2.ZERO, hud._hud.size).encloses(Rect2(label.global_position, label.get_minimum_size())))
	hud._clear_door()
	await still(0.1)
	# and then its other words are where they belong
	cam.rotation = Vector3(0, PI, 0)
	hud.neighbour_say(T("370.1"), 2.0)
	await still(0.8)
	var over: Vector2 = cam.unproject_position(over_head()) * hud._hud.size.x / root.get_visible_rect().size.x
	check("back where it stands", Rect2(hud._door_lines[0].label.global_position, hud._door_lines[0].label.get_minimum_size()).grow(4.0).has_point(over))
	# where nobody says where it stands
	hud.reset()
	hung = false
	hud.next_aloud(T("370.8"), 0.5, "past")
	check("in front all the same", hud._place_on)
	await still(2.2)
	check("low on the left again", not hud._place_on and not hud._calling)
	hung = true
	worst.on = ""


func part_stay() -> void:
	set_up(3.0, true, false)
	hud.third_key("next door")
	hud.neighbour_say(T("350.4"))
	await still(1.0)
	await shot("stay_1_asks")
	for i in 6:
		round_it[i].visible = true
		await still(0.15)
	var got := ask(T("350.5"), 6.0)
	await still(1.0)
	await shot("stay_2_yes")
	hud.pick(2)
	await still(0.3)
	check("yes", got[0] == true)
	await shot("stay_3_said")
	for i in 6:
		round_it[i].visible = false
		await still(0.5)
	hud.neighbour_say(T("350.6"))
	await still(1.2)
	hud.third_key("keep it under")
	for id: String in ["350.7a", "350.7b", "350.7c"]:
		got = ask(T(id), 8.0)
		await still(1.0)
		await shot("stay_4_" + id.replace(".", "_"))
	hud.pick(2)
	await still(0.9)
	hud.neighbour_say(T("350.8"))
	await still(1.4)
	await shot("stay_5_its_name")
	await still(1.6)
	hud.neighbour_say(T("350.3"))
	await still(1.0)
	await shot("stay_6_send")
	await still(3.0)
	judge("stay", 1.0e9, true)


func part_leave() -> void:
	set_up(3.0, false, false)
	hud.third_key("next door")
	var got := ask(T("380.4"), 8.0)
	await still(1.0)
	await shot("leave_1_call")
	hud.pick(2)
	await still(0.4)
	hud.neighbour_say(T("380.5"), 4.0)
	await still(1.0)
	check("it answers", got[0] == true)
	await shot("leave_2_yes")
	await still(1.6)
	hud.neighbour_unsay(4.0)
	for i in 240:
		figure_mat.set_shader_parameter("white", i / 240.0)
		await one_frame()
		if i == 110:
			await shot("leave_3_ye")
	hud.next_aloud(T("380.6"))
	await still(1.0)
	await shot("leave_4_tests")
	await still(3.0)
	figure.position.z = -28.0
	got = ask(T("380.2c"), 8.0)
	await still(1.0)
	await shot("leave_5_again")
	hud.pick(2)
	await still(2.0)
	judge("leave", 1.0e9, true)


## You look round while all of it is there.
func part_turn() -> void:
	for far: float in [3.0, 2.3]:
		for with: String in ["the word", "the word and the six lines"]:
			for speed: float in [45.0, 120.0, 250.0]:
				set_up(far, true, with != "the word")
				hud.third_key("next door")
				hud.neighbour_say(T("350.4"), 0.4)
				await still(0.5)
				hud.neighbour_say(T("350.8"), 60.0)
				hud._door_until = 1.0e9
				ask(T("350.5"))
				await still(0.8)
				worst = {"on": "", "slip": 0.0, "unseen": 0, "frames": 0, "key_unseen": 0, "key_moved": 0.0, "behind": 0}
				await turn(70.0, 0.0, speed)
				await turn(-140.0, 0.0, speed)
				await turn(70.0, 0.0, speed)
				await turn(0.0, 40.0, speed)
				await turn(0.0, -85.0, speed)
				await turn(0.0, 45.0, speed)
				await turn(25.0, 12.0, speed)
				await turn(-50.0, -24.0, speed)
				await turn(25.0, 12.0, speed)
				await still(0.5)
				judge("%.1f m, %s, at %d" % [far, with, speed], 7.0)
				if speed == 120.0:
					await shot("turn_%d_%s" % [far * 10, "lines" if with != "the word" else "word"])
