extends SceneTree
## The second half of world.gd without pictures: does 0 seconds mean this frame, does everything
## that is waited for come back when it is cut off, and where can you walk. docs/PART15_world.md
##   --headless --script res://tests/world_check19.gd

var world: Node3D
var cam: Camera3D
var bad := 0
var good := 0


## The time in the game, so that it does not matter how fast the test runs.
func now_ms() -> int:
	return int(world._clock * 1000.0)


func ok(what: String, right: bool) -> void:
	if right:
		good += 1
	else:
		bad += 1
		print("FAIL  ", what)


func at(x: float, z: float, yaw := 0.0, down := 0.0) -> void:
	cam.position = Vector3(x, 1.6, z)
	cam.rotation = Vector3(-down, yaw, 0)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


## Everything has had its turn once.
func frame() -> void:
	await process_frame
	await process_frame


func hall() -> void:
	world.reset()
	at(0, -58)
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_neighbour(true)
	world.set_trade(true)
	world.set_lab_names(true)
	world.set_work_area(true)
	await process_frame


## Starts it, breaks in after a moment, and it has to be over soon after that.
func returns(what: String, start: Callable, breaks: Callable, within := 0.5) -> void:
	await hall()
	var done := [false]
	var run := func() -> void:
		await start.call()
		done[0] = true
	run.call()
	await wait(0.15)
	ok(what + ": is still going", not done[0])
	breaks.call()
	var t := now_ms()
	while not done[0] and (now_ms() - t) / Engine.time_scale < 3000:
		await process_frame
	ok(what + ": comes back", done[0] and (now_ms() - t) / Engine.time_scale < within * 1000.0)


## Runs to its end by itself, in the time it was given.
func lasts(what: String, start: Callable, seconds: float) -> void:
	var t := now_ms()
	await start.call()
	var took := (now_ms() - t) / 1000.0
	ok("%s: %.2f s, asked for %.2f" % [what, took, seconds], absf(took - seconds) < 0.12 * Engine.time_scale + 0.1)


func _initialize() -> void:
	seed(5)
	world = load("res://scripts/world.gd").new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 70
	root.add_child(cam)
	world.camera = cam
	await process_frame
	var more: Node3D = world._more

	# ---- 0 seconds: in this frame
	await hall()
	world.set_night(true, 0.0)
	ok("night at once", world._night == 1.0 and is_equal_approx(world._hall.mat.get_shader_parameter("drain"), 0.62))
	world.set_night(false, 0.0)
	ok("day at once", world._night == 0.0 and world._hall.mat.get_shader_parameter("drain") == 0.0)
	world.next_marks(false)
	ok("marks at once", more.marks_mat.get_shader_parameter("energy") == 0.0)
	world.next_marks(true)
	ok("marks back at once", more.marks_mat.get_shader_parameter("energy") > 0.0)
	world.next_white(true)
	ok("white at once", world._next_mats[0].get_shader_parameter("color") == world.COL_INK and world._its() == world.COL_INK)
	world.next_middle(0.0)
	ok("middle at once", world.neighbour_position().is_equal_approx(Vector3(-16.5, 2.5, -64)))
	await wait(0.7)
	ok("and it does not move", world.neighbour_position() == Vector3(-16.5, 2.5, -64))
	world.next_white(false)
	ok("yellow at once", world._its() == world.COL_NEXT)
	world.neighbour_lies(true, 0.0)
	ok("lies at once", world.neighbour_position().y < 0.5)
	world.neighbour_lies(false, 0.0)
	world.left_wall(true)
	ok("wall at once", more.solid_node.visible and more.solid == 1.0)
	world.wall_line(1.0, 0.0)
	ok("line at once", more.line_node.visible and more.line_mat.get_shader_parameter("level") > 0.5)
	world.wall_line(0.0, 0.0)
	ok("line gone at once", not more.line_node.visible)
	at(-10, -64, PI * 0.5)
	world.set_trade(false)
	world.set_neighbour(false)
	ok("near the wall when it is solid, by day", world.near_wall())
	world.set_neighbour(true)
	world.left_wall(false)
	ok("not only because somebody lives there, as in chapter 2", not world.near_wall())
	world.set_neighbour(false)
	world.left_wall(true)
	world.offer_word("us")
	ok("a word can be given to a solid wall", world.offer_aim())
	world.offer_word("")
	world.left_wall(false)
	ok("wall gone at once", not more.solid_node.visible)
	world.hall_whole()
	ok("near the wall after hall_whole", world.near_wall())
	at(0, -58)
	world.catch_place(Vector3(2, 0, -60), true)
	ok("placed at once", world.catch_resting() and world._catch.root.visible and world.catch_position() == Vector3(2, 0, -60))
	world.set_night(true, 0.0)
	world.set_night(false, 0.0)
	ok("it stays through a night", world.catch_resting())
	world.catch_return(0.0)
	ok("sent back at once", not world._catch.root.visible)
	world.far_wall(0.6, 0.0)
	ok("far wall at once", is_equal_approx(world._hole.x, 1.2) and world._out_node.visible and not world._out_way.visible)
	world.far_wall(0.0, 0.0)
	ok("far wall shut at once", world._hole == Vector2.ZERO)
	world.gaze_rooms(true, 0.0)
	ok("both rooms at once, no white", world._gaze_amount > 0.9 and world._nw_root.visible and world._white_now == 0.0)
	world.gaze_rooms(false, 0.0)
	ok("and off", world._gaze_amount == 0.0 and world._nw_level == 0.0)
	world.gaze("on")
	world.gaze_press(1.0, 0.0)
	ok("pressed at once", world._gaze_mats[0].get_shader_parameter("radius") < 0.7)
	world.gaze_press(0.0, 0.0)
	ok("and as it was", world._gaze_mats[0].get_shader_parameter("radius") == world.GAZE_ON)
	world.gaze_wall(0.0)
	ok("at the wall at once", is_equal_approx(world._spot_at.x, -11.0) and world._spot_floor.visible)
	world.gaze("away", 0.0)
	world.tall_come(0.0)
	ok("tall at once", more.tall_nodes[0].visible and more.tall_now == "stand" and world.tall_position().distance_to(cam.position) < 7.0)
	world.tall_to(1.0, 0.0)
	ok("at the edge at once", world.tall_position().z < -100.0)
	world.tall_go(0.0)
	ok("gone at once", not more.tall_nodes[0].visible and not more.tall_floor.visible)
	world.rooms(3, 0.0)
	ok("rooms at once", more.rooms_node.visible and more.rooms_level == 3.0)
	world.rooms(0, 0.0)
	ok("no rooms at once", not more.rooms_node.visible)
	world.sheet(true, PackedStringArray(["LAB 1 · removed: us"]), 0.0)
	world.sheet_open(true, 0.0)
	ok("sheet at once", more.sheet_root.visible and more.sheet_words.size() == 2 and more.sheet_words[0].modulate.a > 0.9)
	at(7.4, -66.0, -0.5)
	ok("near the sheet", world.sheet_near())
	world.terminal_reach(0.7)
	await frame()
	ok("it draws your light in", world._term_motes.visible and world._term_drain >= 0.7)
	world.sheet(false, [], 0.0)
	ok("no sheet at once", not more.sheet_root.visible and world._term_reach == 0.0)
	at(0, -58)
	world.hold_words(PackedStringArray(["us"]))
	world.hold_word_grow(0, 1.0, 0.0)
	ok("a capital at once", world._hung[0].letters[0].text == "U")
	world.hold_word_grow(0, 0.0, 0.0)
	ok("small again at once", world._hung[0].letters[0].text == "u")

	# ---- one light for one word
	await wait(1.2)
	world.hold_word_sink(0, 0.3)
	world.add_under_light("us", true)          # before it has landed
	await wait(0.6)
	ok("one light, before: %s" % [world.under_words()], world.under_words() == PackedStringArray(["us"]) and world._under[0].yellow)
	await hall()
	world.hold_words(PackedStringArray(["us"]))
	await wait(1.2)
	world.hold_word_sink(0, 0.3)
	await wait(0.5)
	world.add_under_light("us", true)          # after
	ok("one light, after", world.under_words() == PackedStringArray(["us"]) and world._under[0].yellow and world._under[0].tint == world.COL_NEXT)

	# ---- names
	for t: String in ["i am afraid", "am i good", "the tests"]:
		world.add_under_light(t)
	world.under_names(false)
	world.under_row("wall", 0.0)
	await process_frame
	var last: Object = null
	for u: Object in world._under:
		if last == null or u.root.position.z < last.root.position.z:
			last = u
	ok("the yellow one is last at the wall", last.yellow)
	ok("0.8 m apart, under the floor", is_equal_approx(world._row_place(world._under[1]).distance_to(world._row_place(world._under[2])), 0.8) and last.root.position.y < -0.6)
	var one: Object = world._under[1]
	cam.look_at(one.root.position)
	var its: String = one.word
	await world.under_name_back("the tests", 0.3)
	ok("the word goes to the light you look at", one.word == "the tests" and one.named and one.label.text == "the tests" and one.label.modulate.a > 0.5)
	ok("and nobody lost theirs", world.under_words().size() == 4 and its in world.under_words())
	cam.look_at(last.root.position)
	await world.under_name_back("i am afraid", 0.2)
	ok("never the yellow one", last.word == "us" and not last.named)
	world.under_hole("us", true)
	ok("a hole", last.label.text == "____")
	await lasts("word_down", world.word_down.bind("us", "us", 0.8), 0.8)
	await frame()
	ok("its hole is filled", last.label.text == "us")
	at(0, -58)
	world.under_row("ahead", 0.0)
	await process_frame
	var near := 0
	for u: Object in world._under:
		near += int(u.root.position.z > last.root.position.z)
	ok("the yellow one is nearest", near == 0)
	await lasts("search_creep", world.search_creep.bind(1.0), 1.0)
	ok("a step short of it: %.2f" % (last.root.position.z - more.creep_z), absf(last.root.position.z - more.creep_z - 0.85) < 0.05)
	await lasts("search_back", world.search_back.bind(0.6), 0.6)
	await lasts("under_rise", world.under_rise.bind("the tests", 0.8), 0.8)
	ok("it is gone", not "the tests" in world.under_words())
	world.under_out(0.9)
	await wait(0.5)
	ok("the yellow one is still there", "us" in world.under_words())
	await wait(0.7)
	ok("and then none", world.under_words().is_empty())

	# ---- they take as long as they were asked to
	for scale: float in [1.0, 4.0]:
		Engine.time_scale = scale
		await hall()
		await lasts("catch_roll", world.catch_roll.bind(Vector3(-1, 0, -60), 2.4), 2.4)
		await lasts("catch_roll exact", world.catch_roll.bind(Vector3(-1, 0, -60), 2.0, "exact"), 2.0)
		ok("exactly there", world.catch_position() == Vector3(-1, 0, -60))
		await lasts("next_middle", world.next_middle.bind(1.2), 1.2)
		world.far_way(90.0)
		await lasts("catch_out", world.catch_out.bind(3.0), 3.0)
		ok("in the opening", world.catch_resting() and absf(world.catch_position().z + 69.45) < 0.01)
		await lasts("tall_come", world.tall_come.bind(1.5), 1.5)
		await lasts("tall_past", world.tall_past.bind(2.0), 2.0)
		await lasts("tall_to", world.tall_to.bind(0.35, 1.5), 1.5)
		await lasts("tall_back", world.tall_back, 1.05)
		await lasts("tall_edge", world.tall_edge, 4.0)
		await lasts("tall_go", world.tall_go.bind(1.0), 1.0)
		world.first_lights(true)
		await lasts("last_light", world.last_light.bind(1.0), 1.0)
		world.first_lights(false)
	Engine.time_scale = 1.0

	# ---- the "back" throw, on its beats
	await hall()
	world.catch_roll(Vector3(-1, 0, -60), 5.0, "back")
	await wait(1.95)
	var stops: Vector3 = world.catch_position()
	ok("too far: %.1f m" % stops.distance_to(Vector3(-1, 0, -60)), stops.distance_to(Vector3(-1, 0, -60)) > 2.9)
	ok("white", world._catch.mats[0].get_shader_parameter("color") == world.COL_INK)
	await wait(1.1)
	ok("stopped from 1.9 to 3.2", world.catch_position() == stops)
	await wait(0.4)
	ok("on its way at 3.4", world.catch_position() != stops and not world.catch_resting())
	await wait(1.6)
	ok("there at 5.0, yellow", world.catch_resting() and world._catch.mats[0].get_shader_parameter("color") == world.COL_NEXT)

	# ---- cut off
	var stop: Callable = world.reset
	await returns("catch_roll", world.catch_roll.bind(Vector3(-1, 0, -60), 3.0), stop)
	await returns("catch_roll sent back", world.catch_roll.bind(Vector3(-1, 0, -60), 3.0), world.catch_return.bind(4.0))
	await returns("catch_out", world.catch_out.bind(5.0), stop)
	await returns("next_middle", world.next_middle.bind(3.0), stop)
	await returns("tall_come", world.tall_come.bind(4.0), stop)
	for name: String in ["tall_past", "tall_to", "tall_back", "tall_edge", "tall_go"]:
		var start := func() -> void:
			world.tall_come(0.0)
			match name:
				"tall_past": await world.tall_past(4.0)
				"tall_to": await world.tall_to(0.5, 4.0)
				"tall_back": await world.tall_back()
				"tall_edge": await world.tall_edge()
				"tall_go": await world.tall_go(4.0)
		await returns(name, start, stop)
	await returns("tall_past, and then something else", func() -> void:
		world.tall_come(0.0)
		await world.tall_past(4.0), world.tall_turn)
	await returns("search_creep", world.search_creep.bind(8.0), stop)
	await returns("search_back", func() -> void:
		world.search_creep(0.0)
		await world.search_back(3.0), stop)
	await returns("under_rise", func() -> void:
		world.add_under_light("a")
		await world.under_rise("a", 3.0), stop)
	await returns("under_name_back", func() -> void:
		world.add_under_light("a")
		await world.under_name_back("a", 3.0), stop)
	await returns("word_down", func() -> void:
		world.add_under_light("us", true)
		await world.word_down("us", "us", 3.0), stop)
	await returns("hold_word_grow", func() -> void:
		world.hold_words(PackedStringArray(["us"]))
		await world.hold_word_grow(0, 1.0, 3.0), stop)
	await returns("last_light", func() -> void:
		world.first_lights(true)
		await world.last_light(3.0), stop)
	# asked for when there is nothing to do it with
	await hall()
	await world.tall_past(1.0)
	await world.tall_back()
	await world.tall_go(1.0)
	await world.search_back(1.0)
	await world.under_rise("nobody", 1.0)
	await world.under_name_back("nobody", 1.0)
	await world.last_light(1.0)
	await world.hold_word_grow(3, 1.0, 1.0)
	world.rows_flare()
	world.rows_white(1.0)
	world.rows_middle(1.0)
	world.rooms_go(1.0)
	world.under_out(1.0)
	ok("nothing to do is done at once", true)

	# ---- where you can walk
	await hall()
	world.far_wall(1.0, 0.0)
	ok("open, and you cannot go", not world.walkable(0, -69.5) and not world.walkable(0, -68.7))
	world.way(true, 0.0)
	ok("now you can", world.walkable(0, -69.5) and world.walkable(0, -100) and world._out_way.visible)
	world.far_way(90.0)
	ok("ninety metres", world.walkable(0, -158) and world.way_edge().z == -159.0 and is_equal_approx(world._roomy[0].get_shader_parameter("way_edge"), -159.0))
	at(0, -159.2)
	ok("over the edge", world.in_outside() and world.way_part() == 1.0)
	at(0, -58)
	world.square_only(true)
	ok("held in the square", world.walkable(8.4, -58) and not world.walkable(8.8, -58) and not world.walkable(0, -63.3) and not world.walkable(0, -55.5))
	at(0, -50)
	ok("but let in", world.walkable(0, -50.2))
	world.square_only(false)
	world.answers(true)
	await wait(1.5)
	at(-5.8, -62.2, PI * 0.5)
	ok("LAB 1 is 0", world.near_pedestal() == 0 and world.answer_looked() == 0)
	at(-5.8, -58.8, PI * 0.5)
	ok("LAB 2 is 1", world.near_pedestal() == 1 and world.answer_looked() == 1)
	at(0, -58)
	world.answers(false)
	ok("they sink", world._more.answers[0][0].visible)
	world.set_night(false, 0.0)
	ok("but not through a cut", not world._more.answers[0][0].visible)
	world.answers(true, 0.0)
	ok("there at once", world.answer_looked() == -1 and world._more.answers_rise == 1.0)
	ok("neither", world.near_pedestal() == -1 and world.answer_looked() == -1)
	ok("they stand in the way", world.obstacles().size() == 2)
	world.set_highlight(1)
	await frame()
	ok("the one you point at is lit", world._more.answers[1][1].get_shader_parameter("color") == Color.WHITE)

	# ---- answers that wait to be looked at
	await hall()
	world.set_pedestals(true, PackedStringArray(["12", "17", "13", "15"]))
	world.set_pedestals_legible(true, 0.0, true)
	await wait(1.5)
	cam.look_at(world._peds[1].label.global_position)
	await wait(0.9)
	cam.look_at(Vector3(0, 1.6, -40))
	await wait(0.3)
	ok("read once, read for good", world._peds[1].label.text == "17" and world._peds[2].label.text != "13")

	# ---- the hall back, and what is hidden still hidden
	await hall()
	world.add_under_light("a")
	world.add_under_light("us", true)
	world.hall_undraw(0.0)
	ok("no hall", not world._trade_on)
	world.hall_whole()
	ok("the hall in one frame", world._path.node.visible and not world._fin.node.visible and world._next_door.visible and world._trade.visible and world._lab_one.visible and world._area_root.visible)
	ok("and yours still under it", world.under_words() == PackedStringArray(["a", "us"]))

	# ---- the small lab, on one frame
	world.set_night(true, 0.0)
	world.camera_room(true)
	ok("in at once", world._cam.on and world._cam.visible and not world.visible)
	world.camera_act("type")
	await wait(0.4)
	world.camera_act("lamp_off")
	world.camera_room(false)
	ok("out at once", not world._cam.on and not world._cam.visible and world.visible)
	world.set_night(false, 0.0)
	world.camera_room(true)
	await wait(0.2)
	ok("by day as it was: still coming in", world._cam.lost > 0.0 and world.visible)
	await wait(0.6)
	ok("and in", not world.visible and world._cam.lost == 0.0)
	await world.camera_room(false)
	ok("and out", world.visible and not world._cam.on)

	# ---- counting
	await hall()
	world.first_lights(true, 6.0)
	ok("one at once: %d" % world.get_gaze_count(), world.get_gaze_count() == 1)
	await wait(4.0)
	ok("and more, without moving: %d" % world.get_gaze_count(), world.get_gaze_count() > 5 and world.get_gaze_count() < 40)
	var n: int = world.get_gaze_count()
	for i in 60:
		cam.rotation.y += 0.03
		await process_frame
	ok("and more when you look: %d" % (world.get_gaze_count() - n), world.get_gaze_count() > n + 60)
	world.outside_begin()
	at(0, -170)
	world.outside_lights_where("behind")
	await frame()
	n = world.outside_lights()
	for i in 40:
		cam.rotation.y = 0.4 * sin(i * 0.2)
		await process_frame
	ok("none in front of you: %d" % (world.outside_lights() - n), world.outside_lights() == n)
	for i in 60:
		cam.rotation.y += 0.05
		await process_frame
	ok("behind you there are: %d" % (world.outside_lights() - n), world.outside_lights() > n + 5)
	world.rows(PI, 0.0)
	cam.rotation = Vector3(0, PI, 0)
	await wait(0.75)
	ok("seen", world.rows_seen())
	cam.rotation = Vector3(0, 0, 0)
	await frame()
	ok("not seen", not world.rows_seen())
	world.rows_middle(0.0)
	ok("one of the others", not more.rows_node.visible and more.rows_done)
	world.reset()
	ok("nothing left", cam.cull_mask == 0xFFFFF and not more.rows_root.visible and not more.first_node.visible)

	await after_the_first_runs()

	print("world_check19: %d right, %d wrong" % [good, bad])
	quit(1 if bad else 0)


## The things that were wrong in the first full runs. Pictures of them: world_shot26.gd
func after_the_first_runs() -> void:
	var more: Node = world._more
	# 1. the small light waits in the opening, goes on when you come, and gets home from anywhere
	for where: String in ["out", "door", "ahead", "edge"]:
		await hall()
		at(-5.6, -61.8)
		world.far_way(90.0)
		world.way(true, 0.0)
		world.far_wall(1.0, 0.0)
		world.catch_out(1.0 if where == "out" else 0.0)
		await wait(0.7)
		if where in ["ahead", "edge"]:
			ok("it waits as long as you are in the hall", world.catch_resting() and world.catch_position().z > -70.0)
			at(0, -65.6)
			await wait(0.3)
			ok("it goes on when you come", not world.catch_resting())
			if where == "edge":
				await wait(9.2)
				ok("and waits at the edge", world.catch_resting() and world.catch_position().z < world.way_edge().z + 6.0)
				at(0.0, world.way_edge().z + 1.4)
				await frame()
				ok("where you can send it back", world.near_catch())
		ok("on its way: " + where, world._catch_now == where)
		world.catch_return(1.0)
		await wait(0.9)
		ok("back in the hall from: " + where, world._catch_now == "back" and world.catch_position().z > -69.0)
		await wait(0.3)
		ok("home from: " + where, world._catch_now == "" and not more.door_floor.visible)
	ok("the lines know how wide it is", world._out_way_mat.get_shader_parameter("hole") == Vector2(2, 4))

	# 2. twelve lights at the wall, all of them in view, and never more than two names
	for spot: Vector2 in [Vector2(-8.2, -64.0), Vector2(-5.0, -61.0), Vector2(0.0, -59.4), Vector2(-3.0, -56.5)]:
		await hall()
		at(spot.x, spot.y, PI * 0.5, 0.0)
		for i in 11:
			world.add_under_light("light number %d" % i)
		world.add_under_light("us", true)
		world.under_names(false)
		world.under_row("wall", 0.0)
		world.under_name_back("light number 3", 0.0)
		var worst := 0.0
		var named := 0
		for u: Object in world._under:
			var to: Vector3 = u.root.position - cam.position
			cam.rotation.x = -atan2(1.6, cam.position.x + 10.2)
			var p := cam.global_transform.affine_inverse() * (u.root.position as Vector3)
			worst = maxf(worst, rad_to_deg(atan2(absf(p.x), -p.z)))
			named += int(u.label.modulate.a > 0.0)
			ok("in the hall", absf(to.z + spot.y + 58.0) < 11.0)
		ok("all in view: %.0f degrees to the side" % worst, worst < 45.0)
		ok("two names: %d" % named, named == 2)
	world.under_row("", 0.0)

	# 3. no nearer, no bigger
	await hall()
	world.answers(true, 0.0)
	var size := []
	for x: float in [-1.0, -4.8, -6.1, -6.8]:
		at(x, -58.8, PI * 0.5)
		world._now()
		size.append(more.answers[1][3].pixel_size / absf(x + 7.4))
	ok("as before from there: %s" % [size], is_equal_approx(size[0] * 6.4, 0.0036) and is_equal_approx(size[1] * 2.6, 0.0036))
	ok("and no bigger", size[2] <= size[1] * 1.001 and size[3] <= size[1] * 1.001)

	# 4. its words are over its head
	at(-2.6, -60.5, PI * 0.5)
	world.words_from("tall")
	world.tall_come(0.0)
	cam.look_at(world.tall_position())
	ok("over its head", cam.unproject_position(world.tall_position()).y - cam.unproject_position(world.words_at()).y > 75.0)
	world.tall_go(0.0)

	# 5. one yellow light
	await hall()
	world.add_under_light("want")
	world._under[0].tint = world.COL_NEXT.lerp(world.COL_WIRE, 0.25)
	await frame()
	ok("as in chapter 2", world._tint_of(world._under[0]) == world._under[0].tint)
	world.add_under_light("us", true)
	await wait(1.5)
	ok("only next door's", world._tint_of(world._under[0]).is_equal_approx(world.COL_WIRE) and world._tint_of(world._under[1]) == world.COL_NEXT)

	# 6. nothing through a solid wall
	world.left_wall(true, 0.0)
	world.neighbour_speak(2.0)
	await wait(0.2)
	ok("no light of its voice on your floor", not world._say_floor.visible)

	# 7. white at once, also when this frame has been worked out already
	await hall()
	await wait(0.2)
	world.gaze("both", 0.0)
	ok("white in this frame", world._white.visible and world._white.color.a == 1.0)

	# 8. they look under next door: it gets under the wall, and is gone before the line comes
	await hall()
	for i in 5:
		world.add_under_light("light number %d" % i)
	await wait(3.2)
	world.search_next_door(5.0)
	await wait(2.0)
	ok("their light under the wall", more.spill_node.visible)
	await wait(2.4)
	world.under_row("ahead", 1.5)
	ok("and gone again", not more.spill_node.visible)
	await wait(0.6)
	ok("the row is dark", world._under.all(func(u: Object) -> bool: return u.mat.get_shader_parameter("opacity") == 0.0 and u.label.modulate.a == 0.0))
	world.search_creep(1.0)
	await wait(1.3)
	ok("until the line has been there", world._under.back().mat.get_shader_parameter("opacity") > 0.5)
	world.search_back(0.0)
	await wait(0.8)
	ok("and then as ever", more.creep_hold == 0.0)
	world.reset()
