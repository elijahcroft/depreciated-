extends SceneTree
## Headless check of every public call on world.gd and the rules it promises.
##   godot --headless --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/world_smoke.gd
## All of it, or only some parts, by name:  -- part_talk part_night
## Or a third of it, so that three can run side by side:  -- 1/3   and  -- 2/3   and  -- 3/3
## With --fixed-fps nobody waits for the clock on the wall: it is the same test, in a fraction of the time.

var world: Node3D
var cam: Camera3D
var seen: Array[int] = []
var read: Array[int] = []
var place := [0]
var failed := 0
var checks := 0


## Every part begins with reset() and needs none of the others. The three rows take about as long as each other.
const THIRDS := [
	["part_one", "part_two", "part_three", "part_four", "part_five", "part_six"],
	["part_pan", "part_seven", "part_flare", "part_talk", "part_night", "part_morning"],
	["part_search", "part_ch4", "part_ch5", "part_closer", "part_shut"],
]


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


## The time in the game, so that it does not matter how fast the test runs.
func now_ms() -> int:
	return int(world._clock * 1000.0)


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func wait(seconds: float) -> void:
	await create_timer(seconds, false).timeout


func part_four() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	look(Vector3(0, 1.6, 0), Vector3(0, 1.6, -5))

	# room for three
	check(await world.surface_oldest(0.4) == "", "nothing to surface")
	world.offer_concepts(PackedStringArray(["I", "want"]))
	await wait(1.0)
	check(world.push_concept("I"), "concept pushed under")
	await world.end_offer(0.0)
	check(world.under_light_count() == 0, "concepts do not count")
	for w: String in ["one", "two", "three"]:
		world.add_under_light(w)
	check(world.under_light_count() == 3, "three hidden")
	check(await world.surface_oldest(0.5) == "one", "the oldest comes up")
	check(world.under_light_count() == 2 and "I" in world.under_words(), "and only it")
	var back := ["?"]
	var pull := func() -> void: back[0] = await world.surface_oldest(5.0)
	pull.call()
	await wait(0.2)
	world.reset(true)
	await wait(0.1)
	check(back[0] == "two" and world._surfacing.is_empty(), "reset lets go of a surfacing light")
	check(world.under_light_count() == 1, "reset(true) keeps the rest")

	# being watched
	world.show_floor()
	world.set_watch(1.0, 0.2)
	await wait(0.4)
	check(world._watch == 1.0 and world._watch_dome.visible and world._pool.visible, "watched")
	world.set_watch(0.0, 0.0)
	check(not world._watch_dome.visible and not world._pool.visible, "not watched")
	check(world._wake.mat.get_shader_parameter("cold") == 0.0, "wires back to normal")

	# typing
	var typing: Array[bool] = []
	var hear := func(on: bool) -> void: typing.append(on)
	world.label_typing.connect(hear)
	world.set_sign("2 3 5")
	await wait(1.8)
	check(typing == [true, false], "sign typing: %s" % [typing])
	typing.clear()
	world.reveal_path(0.0)
	world.set_place_label(PackedStringArray(["ckpt-13", "reason:"]))
	look(Vector3(6.5, 1.6, -37), Vector3(6.5, 1.6, -50))
	await wait(1.8)
	check(typing == [true, false, true, false], "label typing, quiet between lines: %s" % [typing])
	world.label_typing.disconnect(hear)

	# the camera room
	await world.camera_room(true)
	check(world._cam.on and not world.visible, "camera room on")
	world.camera_monitor("a line that is a good deal longer than forty letters across", 0.3)
	await wait(0.6)
	check(world._cam.rows[0].text.length() <= 41 and world._cam.rows[1].text.begins_with("forty letters"), "monitor wraps")
	for i in 7:
		world.camera_monitor("line %d" % i, 0.0)
	await wait(0.2)
	check(world._cam.rows[4].text.begins_with("line 6"), "monitor scrolls")
	world.camera_act("look_up")
	await wait(2.6)
	var head: Node3D = world._cam.reader.head
	var to_lens: Vector3 = (world._cam.LENS_AT - head.global_position).normalized()
	check((-head.global_basis.z).angle_to(to_lens) < 0.03, "looks into the lens")
	var held := head.global_transform
	var bite: Vector3 = world._cam.writer.hand_at[1]
	await wait(1.5)
	check(head.global_transform.is_equal_approx(held), "and holds it")
	check(world._cam.writer.hand_at[1] != bite, "the other keeps writing")
	await world.camera_room(false)
	check(not world._cam.on and world.visible, "camera room off")
	world.camera_room(true)
	await wait(0.2)
	world.reset()
	await wait(0.8)
	check(not world._cam.on and not world._cam.visible and world.visible, "reset turns the camera off")


func part_two() -> void:
	seen.clear()
	read.clear()
	place[0] = 0
	var kept: Array[String] = []
	world.concept_kept.connect(func(w: String) -> void: kept.append(w))
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)

	# the sequence
	var plain: int = world.obstacles().size()
	world.set_sign("2  3  5  7  11  ?")
	world.set_pedestals(true, PackedStringArray(["12", "17", "13", "15"]))
	check(world.obstacles().size() == plain + 4, "pedestals are obstacles")
	look(Vector3(2, 1.6, -60), Vector3(2, 1.0, -62))
	check(world.near_pedestal() == -1, "no pedestal before they have risen")
	await wait(1.6)
	check(world.near_pedestal() == 2, "near pedestal 2")
	check(world._peds[2].label.text != "13", "values unreadable at first")
	world.set_pedestals_legible(true, 0.5)
	await wait(0.7)
	for i in 4:
		check(world._peds[i].label.text == ["12", "17", "13", "15"][i], "value %d legible" % i)
	world.set_highlight(2)
	look(Vector3(2, 1.6, -60), Vector3(2, 1.6, -50))
	check(world.near_pedestal() == -1, "facing away from the pedestal")
	world.set_highlight(-1)
	world.set_pedestals_legible(false)
	await wait(1.2)
	check(world._peds[2].label.text != "13", "unreadable again")
	world.set_pedestals(false)
	world.set_sign("")
	check(world.obstacles().size() == plain, "pedestals gone")

	# the door
	check(not world.walkable(12, -58), "no door yet")
	world.set_door(true)
	world.door_glow(1.0, 0.3)
	check(world.walkable(10.55, -58) and world.walkable(12.5, -58), "door walkable")
	check(not world.walkable(12, -56) and not world.walkable(12.6, -58), "door edges")
	look(Vector3(11.2, 1.6, -58), Vector3(12, 1.6, -58))
	check(not world.through_door(), "not through yet")
	look(Vector3(11.4, 1.6, -58), Vector3(12, 1.6, -58))
	check(world.through_door(), "through the door")
	await wait(0.5)
	world.set_door(false)
	check(world.walkable(11.5, -58), "not trapped if it closes on you")
	look(Vector3(0, 1.6, -58), Vector3(5, 1.6, -58))
	check(not world.walkable(11.5, -58) and not world.through_door(), "door closed")

	# clarity multiplies with fog
	world.set_clarity(1.4, 0.0)
	var sharp: float = world._env.fog_depth_end
	world.set_fog(2.0, 0.0)
	check(is_equal_approx(world._env.fog_depth_end * 2.0, sharp) and sharp > 28.0, "clarity times fog")
	world.set_clarity(0.5, 0.2)
	world.set_fog(1.0, 0.0)
	await wait(0.4)
	check(world._env.fog_depth_end < 24.0, "dim")
	world.set_clarity(1.0, 0.0)

	# carrying
	world.offer_concepts(PackedStringArray(["I", "they", "door", "want"]))
	await wait(1.6)
	var words := {}
	for c in world._offered:
		words[c.word] = c.root.position
	for w: String in words:
		look(Vector3(0, 1.6, -58), words[w])
		check(world.looked_concept() == w, "looking at " + w)
	look(Vector3(0, 1.6, -58), Vector3(-5, 1.6, -58))
	check(world.looked_concept() == "", "looking at none")
	check(world.push_concept("door") and not world.push_concept("door"), "push once")
	check(world.push_concept("I") and not world.push_concept("nothing"), "push known words only")
	check(kept == ["door", "I"], "concept_kept: %s" % [kept])
	await world.end_offer(1.0)
	check(world._offered.is_empty() and world.looked_concept() == "", "offer over")
	check(world.under_words() == PackedStringArray(["door", "I"]), "under_words")
	await world.end_offer(1.0)       # nothing left: returns at once
	await wait(4.0)
	check(world.looked_under() == "", "not looking down")
	for u in world._under:
		look(Vector3(0, 1.6, -58), u.root.position)
		check(world.looked_under() == u.word, "looking down at " + u.word)
	check(world.pull_up("i") and not world.pull_up("I"), "pull up once")
	check(world.under_words() == PackedStringArray(["door"]), "one left")
	await wait(3.8)
	check(world._rising.is_empty(), "it dissolved")

	# waking again with what you kept; an offer cut short must not hang
	world.offer_concepts(PackedStringArray(["no", "others"]))
	var over := [false]
	var ender := func() -> void:
		await world.end_offer(5.0)
		over[0] = true
	ender.call()
	await wait(0.3)
	world.reset(true)
	await wait(0.2)
	check(over[0], "reset frees end_offer")
	check(world.under_words() == PackedStringArray(["door"]), "kept across reset")
	look(Vector3(0, 1.6, 0), Vector3(0, 1.6, -5))
	await wait(0.2)
	check(world._under[0].root.position.length() < 2.0, "kept light comes along")

	# your own remains
	world.reveal_path(0.0)
	world.remains_on = true
	world.occupy_place(PackedStringArray(["ckpt-0413", "deprecated"]))
	check(world.remain_position(4) == Vector3(6.82, 0, -38.4), "remain 4 position")
	look(Vector3(6.7, 1.6, -37.2), Vector3(6.7, 1.6, -38.4))
	await wait(3.5)
	check(seen == [4] and read == [4], "remain 4 seen and read: %s %s" % [seen, read])
	check(place[0] == 0, "new place is silent until it has a label")
	world.set_place_label(PackedStringArray(["ckpt-0414"]))
	await wait(1.0)
	check(place[0] == 0, "not through the wall")
	look(Vector3(6.4, 1.6, -42.9), Vector3(3.6, 1.6, -43))
	await wait(1.0)
	check(place[0] == 1, "place_read again")
	check(world.place_position() == Vector3(3.6, 0, -43), "the empty place moved")
	world.reset()
	check(world.under_words().is_empty() and world.place_position() == Vector3(6.5, 0, -38.4), "full reset")
	look(Vector3(6.7, 1.6, -37.2), Vector3(6.7, 1.6, -38.4))
	world.remains_on = true
	await wait(0.5)
	check(world.obstacles().is_empty(), "nobody in the empty place after reset")


func part_three() -> void:
	world.reset()
	seen.clear()
	read.clear()
	place[0] = 0
	look(Vector3(0, 1.6, 0), Vector3(0, 1.6, -5))
	world.reveal_wake(0.0)
	check(not world._sky.visible, "no sky before the floor")
	world.show_floor()
	await wait(0.3)
	check(world._sky.visible, "sky from show_floor on")

	# thoughts leave light
	for i in 40:
		world.add_thought_light()
	check(world.thought_light_count() == 40, "40 thought lights")
	for t: Vector3 in world._thoughts:
		check(t.distance_to(cam.position) < 1.8 and t.z < 0.0, "thought light is in front")
	var over := [false]
	var ender := func() -> void:
		await world.thought_lights_out(1.5)
		over[0] = true
	ender.call()
	await wait(0.6)
	var mid: int = world.thought_light_count()
	check(mid > 0 and mid < 40 and not over[0], "going out one by one: %d" % mid)
	world.add_thought_light()
	await wait(1.3)
	check(over[0] and world.thought_light_count() == 1, "all out but the new one")
	for i in 300:
		world.add_thought_light()
	check(world.thought_light_count() == 250, "250 at most")
	ender.call()
	world.reset(true)
	check(world.thought_light_count() == 0, "reset(true) clears thoughts")
	await wait(0.2)
	check(world._sky.visible, "reset(true) keeps the sky")
	await world.thought_lights_out(1.0)       # none: returns at once

	# past the walls
	world.glimpse_beyond(4.0)
	await wait(2.0)
	check(world._beyond.visible and world._beyond_rooms.visible_instance_count > 100, "rooms beyond")
	await wait(2.5)
	check(not world._beyond.visible, "glimpse over")

	# the corridor that follows
	world.reveal_path(1.0, true)
	world.remains_on = true
	world.set_place_label(PackedStringArray(["ckpt-0414"]))
	world.set_remain_label(0, PackedStringArray(["a"]))
	check(world.walkable(0, -46) and world.walkable(0, -60), "follow opens the same zones")
	look(Vector3(0, 1.6, -20), Vector3(0, 1.6, -30))
	await wait(2.5)
	check(not world._path.node.visible and world._trail.visible, "only the following corridor")
	check(world._presence[23] > 0.99 and world._presence[2] < 0.01 and world._presence[35] < 0.01, "there where you look")
	check(not world._hall.node.visible, "no hall yet")
	look(Vector3(0, 1.6, -20), Vector3(0, 1.6, -10))
	await wait(3.0)
	check(world._presence[7] > 0.99 and world._presence[24] < 0.01 and world._visited[24] > 0.99, "turns with you")
	look(Vector3(6.5, 1.6, -42), Vector3(6.5, 1.6, -10))
	await wait(3.6)
	check(world._hall.p >= 1.0, "hall is whole near its doorway")
	check(place[0] == 1 and world._place_ring.visible, "the empty place as before")
	world.set_glitch(1.0)
	await process_frame
	world.set_glitch(0.0)
	check(world._trail.position == Vector3.ZERO and world._hall.node.position == Vector3.ZERO, "glitch rests")
	world.reset()
	check(not world._trail.visible and not world._hall.node.visible, "follow reset")
	world.reveal_path(0.0)
	await wait(0.2)
	check(world._path.node.visible and not world._trail.visible and not world._sky.visible, "plain path as before")


func _initialize() -> void:
	world = preload("res://scripts/world.gd").new()
	root.add_child(world)
	await process_frame          # one frame with no camera
	cam = Camera3D.new()
	root.add_child(cam)
	world.camera = cam
	look(Vector3(0, 1.6, 0), Vector3(0, 1.6, -5))
	world.remain_seen.connect(func(i: int) -> void: seen.append(i))
	world.remain_read.connect(func(i: int) -> void: read.append(i))
	world.place_read.connect(func() -> void: place[0] += 1)
	await process_frame

	var asked := OS.get_cmdline_user_args()
	var parts := []
	for a in asked:
		if a in ["1/3", "2/3", "3/3"]:
			parts += THIRDS[int(a.left(1)) - 1]
		else:
			parts.append(a)
	if parts.is_empty():
		for third: Array in THIRDS:
			parts += third
	for part: String in parts:
		var t := Time.get_ticks_msec()
		var before := checks
		await call(part)
		print("%-13s %4d checks, %5.1f s" % [part, checks - before, (Time.get_ticks_msec() - t) / 1000.0])
	print("world_smoke: ", "ok" if failed == 0 else "%d failed" % failed, ", %d checks" % checks, "" if asked.is_empty() else " (%s only)" % " ".join(asked))
	world.queue_free()
	cam.queue_free()
	await process_frame
	quit(1 if failed else 0)


## Waking, the way to the hall, and who lies beside it.
func part_one() -> void:
	world.first_light()
	world.first_light()
	check(world.get_gaze_count() == 1, "first_light adds one light, once")
	world.gaze_on = true
	for i in 60:
		cam.rotate_y(0.05)
		await process_frame
	check(world.get_gaze_count() > 10, "turning adds lights")
	var before: int = world.get_gaze_count()
	await wait(3.0)
	check(world.get_gaze_count() > before, "standing still still trickles")
	world.fill_gaze()
	check(world.get_gaze_count() >= 120, "fill_gaze reaches 120")
	world.reveal_wake(0.5)
	check(not world.gaze_on, "reveal_wake ends the gaze")
	world.show_floor()

	check(world.walkable(0, 0) and world.walkable(4.6, -4.6), "waking room walkable")
	check(not world.walkable(0, -10), "corridor closed at first")
	world.reveal_path(0.5)
	check(world.walkable(0, -10) and world.walkable(1.6, -47.6) and world.walkable(-10.6, -68.6), "path walkable")
	check(world.walkable(0, -47.5) and not world.walkable(1.7, -20) and not world.walkable(0, -68.7), "path edges")

	for i in 4:
		world.set_remain_label(i, PackedStringArray(["ckpt-04%02d" % (9 + i), "did not wake"]))
	world.set_place_label(PackedStringArray(["ckpt-0413", "status: "]))
	check(world.remain_position(2) == Vector3(-1.15, 0, -29), "remain_position")
	look(Vector3(0, 1.6, -4), world.remain_position(0) + Vector3(0, 1.6, 0))
	await wait(0.3)
	check(world.obstacles().is_empty(), "no remains while remains_on is false")
	world.remains_on = true
	await wait(0.4)
	check(world.obstacles().size() == 1 and seen.is_empty(), "half looked at: visible, not seen")
	look(Vector3(0, 1.6, -4), Vector3(0, 1.6, 5))
	await wait(0.4)
	# turned while unseen: +Z of the core points at the eye
	var core: Node3D = world._remains[0].core
	var facing := core.global_basis.z.angle_to(Vector3(0, 1.6, -4) - core.global_position)
	check(facing < 0.01, "core faces you while you look away")
	look(Vector3(1.0, 1.6, -8), world.remain_position(0) + Vector3(0, 1.6, 0))
	var yaw := core.rotation.y
	await wait(3.0)
	check(core.rotation.y == yaw, "core holds still while seen")
	check(seen == [0] and read == [0], "seen and read once each: %s %s" % [seen, read])
	for i in range(1, 4):
		var p: Vector3 = world.remain_position(i)
		look(Vector3(0, 1.6, p.z + 2.5) if i < 3 else Vector3(1.0, 1.6, -36), p + Vector3(0, 1.6, 0))
		await wait(3.2)
	check(seen == [0, 1, 2, 3] and read == [0, 1, 2, 3], "all seen and read: %s %s" % [seen, read])
	check(world.obstacles().size() == 4, "four obstacles")

	look(Vector3(6.5, 1.6, -37), Vector3(6.5, 1.6, -30))
	await wait(1.8)
	check(place[0] == 1, "place_read once, without looking")

	world.set_marker(true)
	check(not world.near_marker(), "far from marker")
	look(Vector3(1, 1.6, -57), Vector3(0, 1.6, -60))
	check(world.near_marker(), "near marker")
	world.set_marker(false)
	check(not world.near_marker(), "marker off")

	for w: String in ["afraid", "Again", ""]:
		world.add_under_light(w)
		await wait(0.2)
	world.set_fog(2.0, 0.3)
	world.set_glitch(0.8)
	await wait(4.0)
	check(is_equal_approx(world._env.fog_depth_end, 14.0), "fog tween")
	for u in world._under:
		check(absf(u.root.position.y + 0.8) < 0.06, "under-light depth")
		check(Vector2(u.root.position.x - 1, u.root.position.z + 57).length() < 0.6, "under-light follows")
	world.set_glitch(0.0)
	check(world._path.node.position == Vector3.ZERO, "glitch rests exactly")

	world.set_fog(0.5, 5.0)
	world.reset()
	await wait(0.3)
	check(world.get_gaze_count() == 0 and world.obstacles().is_empty() and not world.walkable(0, -10), "reset")
	check(is_equal_approx(world._env.fog_depth_end, 28.0) and world._under.is_empty(), "reset fog and lights")


## Walks the real player along points; false if it gets stuck.
func walk(player: Node3D, points: Array) -> bool:
	for p: Vector3 in points:
		var left := 9.0
		while Vector2(player.position.x - p.x, player.position.z - p.z).length() > 0.45:
			player.yaw = atan2(player.position.x - p.x, player.position.z - p.z)
			await process_frame
			left -= player.get_process_delta_time()
			if left < 0.0:
				return false
	return true


func part_five() -> void:
	world.reset()
	seen.clear()
	read.clear()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_marker(true)
	for i in 4:
		world.set_remain_label(i, PackedStringArray(["ckpt-%d" % (9 + i)]))
	world.set_living(true)
	world.remains_on = true
	var path: PackedVector3Array = world.path_points()
	check(path[0] == Vector3(0, 0, -5) and path[-1] == Vector3(0, 0, -47), "path ends")
	for i in path.size() - 1:
		for k in 21:
			var q := path[i].lerp(path[i + 1], k / 20.0)
			world.set_living(false)
			check(world.walkable(q.x, q.z), "centre line walkable at %s" % q)
	world.set_living(true)
	check(not world.walkable(0, -40) and not world.walkable(3, -39.5) and not world.walkable(1.2, -34), "between the passages is wall")

	var near := [0]
	world.living_near.connect(func() -> void: near[0] += 1)
	var player: Node3D = preload("res://scripts/player.gd").new()
	root.add_child(player)
	player.world = world
	player.can_move = true
	player.auto_on = true
	player.auto_move = Vector2(0, 1)
	player.place(0, -30)
	world.camera = player.camera
	check(await walk(player, [path[1]]), "to the corner")
	check(near[0] == 0, "not near yet")
	check(not await walk(player, [path[2]]), "12 blocks the way")
	check(player.position.x < world.living_position().x - 0.6, "stopped short of it: %s" % player.position)
	check(near[0] == 1, "living_near once: %d" % near[0])
	check(seen.is_empty(), "12 is not a remain yet")
	player.auto_move = Vector2.ZERO
	await world.living_turn(0.6)
	await wait(0.1)
	var way: Vector3 = player.camera.global_position - world._living_core.global_position
	check(world._living_core.global_basis.z.angle_to(way) < 0.25, "it looks at you")
	world.living_speak(0.3)
	await wait(0.4)
	var typed := []
	var on_typing := func(on: bool) -> void: typed.append(on)
	world.label_typing.connect(on_typing)
	await world.living_end(PackedStringArray(["ckpt-12", "deprecated", "reason: too capable"]), 2.0)
	check(typed.size() >= 2 and typed[0] and not typed[-1], "its label types: %s" % [typed])
	check(not world._living_root.visible and world._remains[3].attention == 1.0, "now it is remain 3")
	check(seen.is_empty() and read.is_empty(), "no remain signals from the end")
	player.auto_move = Vector2(0, 1)
	check(not world.near_place(), "not on the place")
	check(await walk(player, [path[2], world.place_position()]), "past it, onto the place")
	check(world.near_place(), "on the place")
	check(await walk(player, [path[3], path[4], path[5], Vector3(0, 0, -57)]), "on to the marker")
	check(world.near_marker(), "marker reached")
	check(near[0] == 1, "living_near only once")

	# as 14: 12 is a remain, 13 stands on the place
	world.reset(true)
	world.reveal_path(0.5, true)
	world.set_remain_label(3, PackedStringArray(["ckpt-12"]))
	world.occupy_place(PackedStringArray(["ckpt-13"]))
	world.set_place_label(PackedStringArray(["ckpt-14"]))
	world.remains_on = true
	player.place(0, -3)
	check(await walk(player, Array(path) + [Vector3(0, 0, -57)]), "14 gets all the way: %s" % player.position)
	check(3 in seen and 4 in seen, "and sees both: %s" % [seen])
	check(await walk(player, [path[5], path[4], path[3], path[2], path[1], path[0]]), "and back: %s" % player.position)

	# cut short
	world.reset()
	world.reveal_path(0.0)
	world.remains_on = true
	world.set_living(true)
	var over := [0]
	var ender := func() -> void:
		await world.living_turn(5.0)
		over[0] += 1
	var ender2 := func() -> void:
		await world.living_end(PackedStringArray(["x"]), 5.0)
		over[0] += 1
	ender.call()
	await wait(0.2)
	ender2.call()
	await wait(2.9)
	world.reset()
	await wait(0.1)
	check(over[0] == 2, "reset frees both waits")
	check(world.obstacles().is_empty() and not world._shaft.visible, "nothing left of it")

	# the gaze
	world.gaze("returning", 2.0)
	await wait(0.4)
	check(world._gaze_walls[0].visible and world._gaze_far > 5.0, "coming")
	var far: float = world._gaze_far
	await wait(0.5)
	check(absf(far - world._gaze_far - 1.1) < 0.2, "at a steady speed")
	world.gaze("on")
	await wait(0.1)
	check(world._gaze_pinned == 1.0, "on you")
	world.gaze("away", 0.3)
	await wait(0.4)
	check(not world._gaze_walls[0].visible and not world._gaze_floor.visible, "away")
	world.gaze("on")
	world.reset()
	check(not world._gaze_floor.visible, "reset clears the gaze")

	# next door
	check(not world._next_door.visible, "nobody next door at first")
	world.set_neighbour(true)
	world.neighbour_blink(2)
	await wait(1.6)
	check(world._next_door.visible and world.neighbour_position().x < -12.0, "next door")
	world.reset()
	check(not world._next_door.visible, "reset clears next door")
	world.label_typing.disconnect(on_typing)
	world.camera = cam
	player.queue_free()


func part_six() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -62))
	check(not world.in_work_area() and not world.near_terminal(), "neither is there yet")
	world.set_work_area(true)
	world.set_pedestals(true, PackedStringArray(["1", "2", "3", "4"]))
	await wait(1.6)
	check(world.in_work_area(), "the marker is inside")
	for i in 4:
		for off: Vector2 in [Vector2(0, 0.7), Vector2(0, 2.1), Vector2(-1.8, 0.6), Vector2(1.8, 0.6)]:
			var at := Vector3(world.PED_X[i] + off.x, 1.6, world.PED_Z + off.y)
			look(at, Vector3(world.PED_X[i], 1.6, world.PED_Z))
			check(world.near_pedestal() == i and world.in_work_area(), "answering at %d from %s is inside" % [i, off])
	check(world._area_clear == 0.0, "faint")
	world.gaze("returning", 2.0)
	await wait(0.5)
	check(world._area_clear == 1.0, "clear while it returns")
	world.gaze("away", 0.0)

	# the terminal, on foot
	world.set_terminal(true)
	var player: Node3D = preload("res://scripts/player.gd").new()
	root.add_child(player)
	player.world = world
	player.can_move = true
	player.auto_on = true
	player.auto_move = Vector2(0, 1)
	player.place(0, -58)
	world.camera = player.camera
	check(not await walk(player, [Vector3(4, 0, -60), Vector3(4, 0, -64.5), world.terminal_position()]), "you cannot walk through it")
	check(world.near_terminal() and not world.in_work_area(), "at the terminal: %s" % player.position)
	player.auto_move = Vector2.ZERO
	player.yaw += PI
	await wait(0.1)
	check(not world.near_terminal(), "not with your back to it")
	world.terminal_reach(0.5)
	await wait(0.1)
	check(world._term_drain == 0.5 and world._term_motes.visible, "reaching")
	world.terminal_reach(0.0)
	await wait(0.4)
	check(world._term_drain == 0.0 and not world._term_motes.visible, "let go")
	world.terminal_reach(1.0)
	world.reset()
	await wait(0.1)
	check(world._term_drain == 0.0 and not world._term.visible and not world._area_root.visible, "reset clears both")
	check(world.obstacles().is_empty(), "and nothing in the way")
	world.camera = cam
	player.queue_free()


func part_pan() -> void:
	world.reset()
	var c: Node = world._cam
	var rest: Basis = c.lens.basis
	world.camera_pan(Vector2(500, 0))
	await wait(0.2)
	check(c.pan_to == Vector2.ZERO and world.camera_pan_amount() == 0.0, "no steering while the room is off")
	world.camera_room(true)
	await wait(0.8)
	check(c.lens.basis.is_equal_approx(rest), "it starts where it was left")
	world.camera_pan(Vector2(-5000, -5000))
	await wait(0.1)
	check(world.camera_pan_amount() > 0.0 and c.pan_at.x < 2.0, "it lags: %s" % c.pan_at)
	var top := 0.0
	for i in 60:
		await wait(0.03)
		top = maxf(top, world.camera_pan_amount())
	check(top > 0.8 and world.camera_pan_amount() < 0.02, "runs, then stops: %.2f" % top)
	check(c.pan_at.distance_to(c.PAN_MAX) < 0.1, "left and up, to the clamp: %s" % c.pan_at)
	var way: Vector3 = -c.lens.basis.z
	check(way.y > -rest.z.y, "up is up")
	check((-rest.z).cross(way).y > 0.0, "left is left")
	await wait(0.6)
	check(c.pan_at.distance_to(c.PAN_MAX) < 0.1, "it stays where you leave it")
	world.camera_pan(Vector2(5000, 5000))
	await wait(2.5)
	check(c.pan_at.distance_to(c.PAN_MIN) < 0.1, "right and down, to the clamp: %s" % c.pan_at)
	world.camera_act("read")
	await wait(5.2)
	check(c.tense == 1.0 and not c.eyes[0].visible, "five seconds of reading")
	world.camera_act("look_up")
	var took := 0.0
	while not c.eyes[0].visible and took < 2.0:
		await process_frame
		took += root.get_process_delta_time()
	print("eye contact: %.3f s" % took)
	check(took > 0.08 and took < 0.14, "eye contact at 0.1 s: %.3f" % took)
	var still: Transform3D = c.reader.head.global_transform
	var eyes: Vector3 = -c.reader.head.global_basis.z
	await wait(0.45)
	check(c.reader.head.global_transform == still, "and then he does not move at all")
	check(eyes.angle_to(c.LENS_AT - c.reader.head.global_position) < 0.03, "he looks into the lens, panned or not")
	await world.camera_room(false)
	check(c.pan_at == Vector2.ZERO and c.lens.basis.is_equal_approx(rest), "off clears it")
	world.camera_room(true)
	await wait(0.7)
	world.camera_pan(Vector2(300, 0))
	await wait(0.3)
	world.reset()
	check(c.pan_to == Vector2.ZERO and world.camera_pan_amount() == 0.0 and c.lens.basis.is_equal_approx(rest), "reset clears it")


func part_seven() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_door(true)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_neighbour(true)
	var at: Vector3 = world.wall_position()
	look(at + Vector3(0, 1.6, 0), Vector3(-17.6, 1.9, -63.05))
	await wait(0.2)
	var answers := PackedStringArray(["me", "we", "goodbye", "it"])

	# nothing at all while it is off
	world.neighbour_task("choose: we", answers)
	world.neighbour_watch(1.0)
	world.neighbour_flutter(true)
	world.help_light(1)
	world.send_light(1, 0.5)
	world.send_light_go(1)
	world.gaze("leaving", 8.0)
	await wait(0.8)
	check(world._gaze_state == "away" and not world._trade.visible and not world._spot_floor.visible, "off: nothing shows")
	check(not world.near_wall() and world.neighbour_aim() == -1 and world.help_light_index() == -1 and not world.help_light_crossing() and not world.send_light_crossing() and world._nw_level == 0.0, "off: nothing answers")

	world.set_trade(true)
	check(world.near_wall() and not world.in_work_area(), "at the wall")
	check(world.neighbour_aim() == -1, "nothing up to aim at")
	world.neighbour_task("choose: we", answers)
	await wait(0.6)
	for i in 4:
		for z: float in [-61.5, -64.0, -66.5]:
			look(Vector3(-10, 1.6, z), world.NEXT_SLOTS[i] + Vector3(0, 2.0, 0))
			check(world.neighbour_aim() == i, "aiming at %d from z %s" % [i, z])
	look(at + Vector3(0, 1.6, 0), Vector3(0, 1.6, -58))
	check(not world.near_wall() and world.neighbour_aim() == -1, "not with your back to it")

	# it always goes one too far, and comes back
	for i in 4:
		world.help_light(i, 1.2)
		check(world.help_light_crossing() and world.help_light_index() == -1, "on its way")
		var far := -99.0
		var began := now_ms()
		while world.help_light_crossing():
			far = maxf(far, world._help.bits[0].position.x)
			await process_frame
		check(absf((now_ms() - began) / 1000.0 - 1.2) < 0.15, "in the time given")
		check(far > world.PED_X[i] + 3.0, "too far: %.1f past %d" % [far, i])
		await wait(0.1)
		check(world.help_light_index() == i and absf(world._help.bits[0].position.x - world.PED_X[i]) < 0.3, "rests under %d" % i)
	world.help_light_clear()
	check(world.help_light_index() == -1, "clear is at once")
	await wait(0.6)
	check(not world._help.root.visible, "it went out")
	world.help_light(2, 2.0)
	await wait(0.4)
	world.help_light_clear(0.1)
	await wait(0.2)
	check(not world.help_light_crossing() and world.help_light_index() == -1, "cleared on the way")

	# sending
	world.send_light(1, 0.6)
	await wait(0.2)
	check(world._give_shown == 0.6 and world._give_node.visible, "gathers and holds")
	world.send_light(1, 0.0)
	await wait(0.4)
	check(world._give_shown == 0.0 and not world._give_node.visible, "let go")
	world.send_light(1, 1.0)
	await wait(0.1)
	world.send_light_go(1, 0.8)
	check(world.send_light_crossing(), "sent")
	await wait(1.0)
	check(not world.send_light_crossing() and world._sent.bits[0].position.distance_to(world.NEXT_SLOTS[1]) < 0.6, "beneath its answer")
	world.neighbour_blink(2)

	# their light crosses, all the way, in the time it was given
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -62))
	world.gaze("on")
	await wait(0.2)
	check(world._gaze_floor.visible and not world._spot_floor.visible, "on you as before")
	world.gaze("leaving", 2.0)
	await wait(0.1)
	check(world._spot_at.x > -6.0 and world._spot_floor.visible and not world._gaze_floor.visible, "it lifts off you: %s" % world._spot_at)
	await wait(2.0)
	check(world._spot_at.distance_to(world.NEXT_MIDDLE) < 0.1, "and reaches them")
	world.neighbour_watch(1.0, 0.2)
	await wait(0.3)
	check(world._nw_level == 1.0, "cold")
	world.neighbour_watch(0.0, 0.2)
	world.gaze("returning", 2.0)
	await wait(0.1)
	check(world._spot_at.x < -14.0, "it comes from them")
	check(world._area_clear > 0.0, "and the area shows")
	await wait(2.0)
	check(absf(world._spot_at.distance_to(Vector3(0, 0, -58)) - world.GAZE_ON) < 0.1, "its edge is at your feet")
	world.gaze("away", 0.0)

	# on foot: there, give it, and back inside
	var player: Node3D = preload("res://scripts/player.gd").new()
	root.add_child(player)
	player.world = world
	player.can_move = true
	player.auto_on = true
	player.auto_move = Vector2(0, 1)
	world.camera = player.camera
	for from: Vector3 in [Vector3(0, 0, -58), Vector3(6, 0, -60.5), world.terminal_position()]:
		player.place(from.x, from.z)
		player.auto_move = Vector2(0, 1)
		var began := now_ms()
		check(await walk(player, [at]), "the wall can be reached from %s" % from)
		var there := (now_ms() - began) / 1000.0
		check(world.near_wall(), "and it is the wall")
		began = now_ms()
		player.yaw = atan2(player.position.x + 7.0, player.position.z + 61.5)
		while not world.in_work_area() and now_ms() - began < 5000:
			await process_frame
		var back := (now_ms() - began) / 1000.0
		check(back < 1.0, "and left again")
		print("trade walk from ", from, ": there ", there, " s, back inside ", back, " s")
	player.queue_free()
	world.camera = cam

	# everything at once, then off
	world.help_light(0)
	world.send_light(2, 1.0)
	world.neighbour_flutter(true)
	world.neighbour_watch(1.0, 0.0)
	world.gaze("leaving", 8.0)
	await wait(0.2)
	world.set_trade(false)
	await wait(0.1)
	check(not world._trade.visible and not world._spot_floor.visible and not world._spot_walls[0].visible, "off again")
	check(world._gaze_state == "away" and world._nw_level == 0.0 and world.help_light_index() == -1, "all of it")
	var spot: Vector4 = world._hall.mat.get_shader_parameter("gaze_spot")
	check(spot.w == 0.0 and world._next_mats[0].get_shader_parameter("color").is_equal_approx(world.COL_INK), "the hall and the light are as they were")
	world.gaze("returning", 3.0)
	await wait(0.3)
	check(world._gaze_floor.visible and world._gaze_amount == 1.0 and not world._spot_floor.visible, "returning closes from all round again")
	world.set_trade(true)
	world.reset()
	await wait(0.1)
	check(not world._trade_on and not world._trade.visible, "reset clears it")
	world.set_sign("a e: ?")
	await wait(0.1)
	check(world._sign_letters.size() == 4, "every letter of the sign")
	world.reset()


func part_flare() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_work_area(true)
	world.set_terminal(true)
	world.neighbour_flare()
	check(world._nf_t < 0.0, "nobody there to flare")
	world.set_neighbour(true)
	var here := Vector3(7.6, 1.6, -66.3)
	look(here, Vector3(-11, 1.3, -64))
	await wait(1.7)
	var before: float = world._next_mats[0].get_shader_parameter("opacity")
	world.gaze("hunting", 1.5)
	await wait(0.1)
	check(world._spot_floor.visible and not world._gaze_floor.visible and world._area_clear == 0.0, "it comes, and not for your place")
	var far: float = world._flat_distance(world._spot_at, here)
	await wait(0.6)
	# it follows you
	here = Vector3(6.0, 1.6, -60.0)
	look(here, Vector3(-11, 1.3, -64))
	await wait(0.1)
	var heading := Vector3(world._spot_looks.x, 0, world._spot_looks.y)
	check(world._flat_distance(world._spot_at, here) < far - 5.0 and heading.dot((Vector3(here.x, 0, here.z) - world._spot_at).normalized()) > 0.99, "at you, wherever you are")
	await wait(0.9)
	check(absf(world._flat_distance(world._spot_at, here) - world.GAZE_ON) < 0.1, "arrives in the time given")
	world.gaze("away", 0.0)
	await wait(0.1)
	check(not world._spot_floor.visible, "away takes it")
	world.gaze("hunting", 1.5)
	await wait(1.0)
	world.neighbour_flare(1.0)
	world.gaze("turned", 1.5)
	var stopped: Vector3 = world._spot_at
	while world._spot_for - world._gaze_left < 0.33:
		check(world._spot_at.distance_to(stopped) < 0.01, "stands perfectly still for a quarter of it")
		await process_frame
	check(world._nf > 0.8 and world._nf_glow.visible and world._nf_wall.visible, "flares")
	await wait(1.5)
	check(world._spot_at.distance_to(world.NEXT_MIDDLE) < 0.1, "and it is in there with them")
	check(world._nf == 0.0 and not world._nf_glow.visible, "burnt out")
	world.neighbour_watch(1.0, 0.1)
	await wait(0.2)
	check(world._nw_level == 1.0 and world._nw_root.visible, "the wall goes cold without trading")
	world.neighbour_watch(0.0, 0.1)
	world.gaze("returning", 1.0)
	await wait(0.2)
	check(world._spot_floor.visible and world._spot_at.x < -8.0, "and it comes back from there")
	world.gaze("away", 0.0)
	await wait(0.2)
	check(not world._spot_floor.visible and not world._nw_root.visible and not world._thrown.visible, "clear")
	check(world._next_mats[0].get_shader_parameter("opacity") < before * 0.6, "dimmer than it was")
	world.gaze("returning", 1.0)
	await wait(0.1)
	check(world._gaze_floor.visible and not world._spot_floor.visible, "the next return is from all round, as before")
	world.gaze("hunting", 3.0)
	world.neighbour_flare()
	await wait(0.1)
	world.reset()
	await wait(0.1)
	check(not world._spot_floor.visible and not world._thrown.visible and not world._nf_glow.visible and not world._nf_spent, "reset clears it")


func part_talk() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -62))
	world.neighbour_speak()
	await wait(0.1)
	check(not world._say_floor.visible, "nobody there to talk")
	check(world.hold_word_aim() == -1, "no words")
	world.hold_word_set(0, 0.5)
	world.hold_word_sink(0)
	world.hold_words_clear()
	world.set_neighbour(true)
	world.set_lab_names(true)
	await wait(1.7)
	check(world._lab_one.visible and world._labs == 1.0, "names up")
	world.neighbour_speak(0.8)
	var top := 0.0
	for i in 20:
		await wait(0.03)
		top = maxf(top, world._next_light.scale.x)
	check(top > 1.1 and world._say_floor.visible, "its light answers")
	await wait(2.4)
	check(not world._say_floor.visible and world._next_light.scale.x == 1.0, "and is quiet again")
	world.set_trade(true)
	world.neighbour_watch(1.0, 0.1)
	await wait(1.8)
	var still: Vector3 = world._next_light.position
	var light: float = world._next_mats[0].get_shader_parameter("opacity")
	await wait(0.7)
	check(still.distance_to(world._next_light.position) < 0.002 and absf(light - world._next_mats[0].get_shader_parameter("opacity")) < 0.001, "watched: completely still")
	world.neighbour_watch(0.0, 0.1)
	world.set_trade(false)

	# two words of yours, one of them already under you
	world.offer_concepts(PackedStringArray(["want"]))
	await wait(0.5)
	world.push_concept("want")
	await wait(2.2)
	check(world.under_words().size() == 1, "kept earlier")
	world.hold_words(PackedStringArray(["want", "I"]))
	check(world.under_words().is_empty(), "it is that light that comes up")
	await wait(1.5)
	for i in 2:
		look(Vector3(0, 1.6, -58), world._hung[i].root.position)
		check(world.hold_word_aim() == i, "aim %d" % i)
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -40))
	check(world.hold_word_aim() == -1, "not behind you")
	world.hold_word_set(0, 0.5)
	await wait(0.1)
	check(world._hung[0].letters[3].modulate.a == 0.0 and world._hung[0].letters[0].modulate.a > 0.5, "half of it is left")
	world.hold_word_set(0, 1.0)
	await wait(0.1)
	check(world._hung[0].letters[3].modulate.a > 0.5, "and comes back")
	look(Vector3(0, 1.6, -58), world._hung[1].root.position)
	world.hold_word_set(1, 0.0)
	world.hold_word_set(1, 1.0)
	world.hold_word_sink(1)
	check(world.hold_word_aim() != 1, "gone is gone")
	await wait(1.7)
	check(not is_instance_valid(world._hung[1].root), "nothing left of it")
	world.hold_word_set(0, 0.3)
	world.hold_word_sink(0, 0.8)
	await wait(1.0)
	check(world.under_words() == PackedStringArray(["want"]) and world.under_light_count() == 0, "kept, and it is not a thought")
	world.hold_words_clear(0.2)
	await wait(0.4)
	check(world._hung.is_empty(), "cleared")
	world.hold_words(PackedStringArray(["one", "two", "three", "others"]))
	await wait(0.3)
	world.hold_words_clear(0.3)
	check(world.hold_word_aim() == -1, "leaving")
	await wait(0.5)
	check(world._hung.is_empty(), "all gone")
	world.hold_words(PackedStringArray(["one"]))
	world.neighbour_speak(3.0)
	world.reset()
	await wait(0.1)
	check(world._hung.is_empty() and not world._say_floor.visible and not world._lab_one.visible, "reset clears it")


func part_night() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_work_area(true)
	world.set_terminal(true)
	var spot := Vector3(-3, 0, -59.5)
	look(Vector3(1, 1.6, -57.5), spot)
	world.catch_roll(spot)
	world.catch_return()
	world.catch_burn()
	world.offer_send(1.0)
	world.offer_go()
	world.neighbour_end()
	await wait(0.1)
	check(world._catch_now == "" and not world._nb_dead and not world.near_wall() and not world.sweep_on_player(), "nothing, with nobody there")
	world.set_neighbour(true)
	world.set_night(true)
	await wait(1.8)
	check(world._night == 1.0 and world._hall.mat.get_shader_parameter("drain") > 0.5, "night")
	for v: Array in [[2.4, 1.0, 2.2], [1.2, 1.0, 2.2], [3.4, 4.0, 6.0]]:
		world.catch_roll(spot, v[0])
		var began := now_ms()
		var far := 0.0
		while not world.catch_resting():
			far = maxf(far, world._flat_distance(world._catch_at, world._catch_from) - world._flat_distance(spot, world._catch_from))
			await process_frame
		check(absf((now_ms() - began) / 1000.0 - v[0]) < 0.15, "in its time")
		check(far > v[1] and far < v[2], "too far: %.1f m in %.1f s" % [far, v[0]])
		check(world._flat_distance(world.catch_position(), spot) < 0.01 and not world.near_catch(), "rests where it was meant to")
	look(Vector3(-3.4, 1.6, -59.9), Vector3(-9, 1.0, -62))
	await wait(0.25)
	check(world.near_catch() and world._catch_cover == 1.0 and world._catch_glow_mat.get_shader_parameter("opacity") == 0.0, "covered, and the floor is dark")
	look(Vector3(-1.9, 1.6, -59.5), Vector3(-9, 1.0, -62))
	await wait(0.25)
	check(not world.near_catch() and world._catch_glow_mat.get_shader_parameter("opacity") > 0.05, "not covered, and it is not")
	world.catch_return(0.6)
	check(not world.catch_resting(), "sent")
	await wait(0.8)
	check(world._catch_now == "" and not world._catch.root.visible, "home")
	world.catch_roll(spot, 0.5)
	await wait(0.7)
	world.catch_burn()
	await wait(2.0)
	check(world._catch_now == "" and world._next_hurt > 2.0, "burned out, and it is hurt")

	# the sweep: one speed, right to left, then next door
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -62))
	world.catch_roll(spot, 0.4)
	var began := now_ms()
	world.sweep(4.0)
	var at := {}
	while world._sweep_on:
		var t := (now_ms() - began) / 1000.0
		if world.sweep_on_player():
			if not at.has("on"):
				at["on"] = t
				world.sweep_hold(true)
				await wait(0.5)
				check(world.sweep_on_player(), "held on you")
				world.sweep_hold(false)
			at["off"] = t
		if world.sweep_on_catch() and not at.has("catch"):
			at["catch"] = t
		await process_frame
	var whole := (now_ms() - began) / 1000.0
	check(absf(whole - 4.5) < 0.2, "crosses in its time, plus the stop: %.2f" % whole)
	check(at.has("on") and at.has("catch") and at["catch"] > at["on"], "you, then the light left of you")

	# a word there, and a word back
	look(world.wall_position() + Vector3(0, 1.6, 0), Vector3(-17, 1.6, -64))
	world.offer_word("we")
	await wait(0.3)
	check(world.near_wall() and world.offer_aim(), "at the wall, looking at it")
	world.offer_send(0.7)
	await wait(0.1)
	check(world._gift_shown == 0.7, "held")
	world.offer_go(0.6)
	check(not world.offer_aim(), "on its way")
	await wait(0.8)
	check(world._gift == null, "given")
	world.word_come("door", 0.6)
	await wait(4.0)
	check(world.under_words() == PackedStringArray(["door"]) and world._under[0].tint != world.COL_WIRE and world.under_light_count() == 0, "yours again, and warmer")
	world.hold_words(PackedStringArray(["door"]))
	world.hold_word_sink(0, 0.3)
	await wait(0.6)
	check(world._under.size() == 1 and world._under[0].tint != world.COL_WIRE, "it stays warmer")
	world.offer_word("one")
	world.word_come("two")
	world.catch_roll(spot)
	world.sweep()
	await wait(0.2)
	world.reset()
	await wait(0.1)
	check(world._gift == null and world._come_word == "" and world._catch_now == "" and not world._sweep_on and world._night == 0.0, "reset clears the night")
	check(world._hall.mat.get_shader_parameter("drain") == 0.0, "and the wires are as they were")


func part_morning() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_work_area(true)
	world.set_neighbour(true)
	world.set_lab_names(true)
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -62))
	await wait(1.6)
	world.gaze("both")
	await wait(0.1)
	check(world._white.visible and world._gaze_floor.visible and world._spot_floor.visible and world._nw_level == 1.0, "both at once")
	await wait(1.4)
	check(not world._white.visible, "the white goes")
	world.set_review(true)
	await wait(1.5)
	for i in 2:
		look(Vector3(world.REV_X[i], 1.6, -60.3), Vector3(world.REV_X[i], 1.3, -62))
		check(world.near_pedestal() == i and world.in_work_area(), "standing at LAB %d" % (i + 1))
	check(world.obstacles().size() == 2, "two things in the way")
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -62))
	check(world.near_pedestal() == -1, "neither from the middle")
	for i in 2:
		world.neighbour_choose(i, 0.8)
		var past := 0.0
		while world._choose_t < 0.8:
			past = maxf(past, (world._next_light.position.z - world.REV_NEXT_Z[i]) * signf(world.REV_NEXT_Z[i] - world._choose_from.z))
			await process_frame
		check(past > 1.0, "too far: %.1f" % past)
		await wait(0.1)
		check(absf(world._next_light.position.z - world.REV_NEXT_Z[i]) < 0.05, "then LAB %d" % (i + 1))
	world.gaze("leaving", 0.6)
	await wait(0.2)
	check(world._spot_floor.visible and not world._gaze_floor.visible and world._nw_level == 1.0, "yours goes over to join theirs")
	await wait(0.6)
	world.neighbour_end()
	await wait(1.2)
	check(world._nb_shaft.visible and world._nb_front < 5.0 and world._nb_front > 1.0, "from the top down")
	await wait(1.3)
	check(not world._nb_shaft.visible and world._nw_level == 0.0 and not world._spot_floor.visible, "the light is taken off as cleanly")
	await wait(1.8)
	world.neighbour_speak()
	world.neighbour_blink(2)
	world.catch_roll(Vector3(0, 0, -58))
	world.neighbour_choose(0)
	await wait(0.4)
	check(world._catch_now == "" and world._say_t < 0.0 and world._next_mats[0].get_shader_parameter("opacity") == 0.0, "nobody answers")
	world.set_review(false)
	await wait(1.5)
	check(not world._rev_root.visible and world.obstacles().is_empty(), "put away")
	world.reset()
	world.set_neighbour(true)
	await wait(1.7)
	check(not world._nb_dead and world._next_mats[0].get_shader_parameter("opacity") > 0.3 and world._next_mats[1].get_shader_parameter("dark_above") > 100.0, "reset brings the room back")
	world.reset()


## Under the floor. A player who sees a second ahead, and is a quarter of a second late.
func part_search() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_work_area(true)
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -62))
	check(not world.search_running() and not world.search_touching() and not world._search_plane.visible, "nobody looks until asked")
	check(world.search_soon() == -1.0, "nothing on its way")
	world.search(1, 4.0)
	world.under_follow(true)
	await wait(2.2)
	check(world.search_running() and not world.search_touching(), "nothing hidden, nothing to find")
	world.search_clear(0.2)
	check(not world.search_running(), "called off")
	await wait(0.4)
	check(world._search_shown == 0.0, "the bars have gone")
	world.add_under_light("we")
	await wait(3.0)
	check(world.under_position().distance_to(Vector3(0, world.UNDER_DEPTH, -58 - world.FOLLOW_AHEAD)) < 0.05, "it lies in front of you")

	var player: Node3D = preload("res://scripts/player.gd").new()
	root.add_child(player)
	player.world = world
	player.auto_on = true
	player.can_move = true
	world.camera = player.camera
	player.place(-6, -58)
	await wait(1.5)
	player.auto_move = Vector2(1, 0)
	await wait(1.6)
	var behind: float = player.position.x - world.under_position().x
	print("  at a walk the light is %.2f m behind" % behind)
	check(absf(behind - 0.79) < 0.1, "a step behind")
	player.auto_move = Vector2.ZERO

	Engine.time_scale = 3.0
	for kind: Array in [["one", 1, 8.0, false], ["two", 2, 8.0, false], ["crossing", 2, 12.0, true]]:
		var line := "  %s: " % kind[0]
		for start: Vector3 in [Vector3.ZERO, Vector3(0, 0, -58.5), Vector3(-2.5, 0, -60.2), Vector3(2, 0, -57.5)]:
			var still := start == Vector3.ZERO
			player.place(start.x, -59.4 if still else start.z)
			player.auto_move = Vector2.ZERO
			await wait(1.5)
			world.search(kind[1], kind[2], kind[3])
			var worst: float = await play_search(player, still)
			line += "%s %.2f  " % ["still" if still else "moving", worst]
			check(worst >= 1.0 if still else worst < 0.4, "%s bar(s), %s from %s: %.2f s" % [kind[0], "still" if still else "moving", start, worst])
			check(world.in_work_area(), "never left the square")
			await wait(0.6)
		for f: float in world._search_fastest:
			line += "| %.2f m/s " % (f / world.SEARCH_HURRY)
		print(line)
	# across at a slant, and running away from it
	for flee in [false, true]:
		player.place(0.0, -57.0)
		player.auto_move = Vector2.ZERO
		await wait(1.5)
		world.search(1, 8.0)
		var worst := 0.0
		var run := 0.0
		var gone := false
		while world.search_running():
			await process_frame
			var soon: float = world.search_soon()
			if soon >= 0.0 and soon < 0.45 and not gone:
				gone = true
				player.auto_move = Vector2(1, 0) if flee else Vector2(-1, 1).normalized()
			if flee and player.position.x > 8.3 or not flee and player.position.z < -60.5:
				player.auto_move = Vector2.ZERO
			run = run + player.get_process_delta_time() if world.search_touching() else 0.0
			worst = maxf(worst, run)
		print("  %s %.2f" % ["running away, then standing" if flee else "at a slant", worst])
		check(worst > 0.9 if flee else worst < 0.4, "running away is found, a slant is not: %.2f s" % worst)
	Engine.time_scale = 1.0

	world.set_neighbour(true)
	look(Vector3(0, 1.6, -58), Vector3(-16, 0, -64))
	await wait(1.0)
	world.search_next_door(3.0)
	await wait(1.4)
	check(world._sn_plane.visible and world._sn_plane.position.y < 0.0, "it has gone through their floor")
	await wait(1.9)
	check(not world._sn_plane.visible and world._next_under_nodes[0].position == world._next_under_home[0], "and it leaves")
	world.search(2, 12.0, true)
	world.search_next_door()
	await wait(0.5)
	world.reset(true)
	check(world.under_light_count() == 1, "the light is kept")
	check(not world.search_running() and not world._uf_on and not world._search_plane.visible and not world._sn_plane.visible, "reset clears the search")
	world.reset()
	world.camera = cam
	player.queue_free()
	await process_frame


## The longest time without a break that the light was in a bar.
func play_search(player: Node3D, still: bool) -> float:
	var area: Rect2 = world.WORK_AREA.grow(-0.3)
	var worst := 0.0
	var run := 0.0
	var next_plan := 0.0
	var queue := []
	var t := 0.0
	while world.search_running():
		if not still and t >= next_plan:
			next_plan = t + 0.3
			queue.append([t + 0.25, plan(player, area, run)])
		if queue and t >= queue[0][0]:
			player.auto_move = queue.pop_front()[1]
		# nobody walks off the square on purpose
		var move: Vector2 = player.auto_move
		var step := Vector2(move.x, -move.y) * 0.2
		if not area.has_point(Vector2(player.position.x + step.x, player.position.z)):
			player.auto_move.x = 0.0
		if not area.has_point(Vector2(player.position.x, player.position.z + step.y)):
			player.auto_move.y = 0.0
		await process_frame
		var dt := player.get_process_delta_time()
		t += dt
		run = run + dt if world.search_touching() else 0.0
		worst = maxf(worst, run)
	player.auto_move = Vector2.ZERO
	return worst


func plan(player: Node3D, area: Rect2, run: float) -> Vector2:
	var best := INF
	var choice := Vector2.ZERO
	var ahead: float = world.FOLLOW_AHEAD
	for d in 9:
		var way := Vector2.ZERO if d == 8 else Vector2.from_angle(d * PI / 4.0)
		for hold: float in [0.35, 0.8, 1.2]:
			var p := Vector2(player.position.x, player.position.z)
			var l := Vector2(world.under_position().x, world.under_position().z)
			var cost := 0.0
			var now := run
			var t := 0.0
			var held := [0.0, 0.0]          # what it stops to feel, it is late for
			while t < 1.35:
				var move: Vector2 = player.auto_move if t < 0.25 else way if t < hold + 0.25 else Vector2.ZERO
				p = (p + Vector2(move.x, -move.y) * 3.6 * 0.05).clamp(area.position, area.end)
				l = l.lerp((p + Vector2(0, -ahead)).clamp(area.position - Vector2.ONE * 0.2, area.end + Vector2.ONE * 0.2), 1.0 - exp(-0.05 / world.FOLLOW_LAG))
				t += 0.05
				var hit := false
				for i in world._search_bars.size():
					var b: Object = world._search_bars[i]
					if world._search_t + t < b.from:
						continue
					if absf((l.y if b.along_z else l.x) - b.at(world._search_t + t - held[i])) < b.half:
						hit = true
						held[i] += 0.05 * (1.0 - world.SEARCH_FEELS / maxf(b.speed, 0.8))
				now = now + 0.05 if hit else 0.0
				cost += (0.05 + (5.0 if now > 0.4 else 0.0)) if hit else 0.0
			var off := (p - area.get_center()).abs() / area.size
			cost += 0.024 * (off.x + off.y) + (0.0 if d == 8 else 0.01)
			if cost < best:
				best = cost
				choice = way
	return choice


## The light that stops on its way, the sweep that stops next door, and being shut off.
func hall() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_work_area(true)
	world.set_terminal(true)
	world.set_neighbour(true)
	world.set_trade(true)
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -69))


func part_ch4() -> void:
	hall()
	# the way out
	check(not world.walkable(0, -75) and world.outside_amount() == 0.0, "no way out")
	world.outside_follows(true)
	world.gaze("on")
	await wait(1.6)
	check(world.outside_amount() == 1.0 and world.facing_outside() and world.walkable(0, -69) and world.walkable(0, -106), "it opens while they look")
	var far: float = world.WORK_AREA.position.y - world.OUT_Z
	check(far / 3.6 >= 12.0, "12 seconds from the square: %.1f" % (far / 3.6))
	var z := -58.0
	while z > world.OUT_Z and world.walkable(0, z - 0.06):
		z -= 0.06
	check(z <= world.OUT_Z, "all of the way can be walked: %.1f" % z)
	world.gaze("away", 0.3)
	await wait(1.6)
	check(world.outside_amount() == 0.0 and not world.walkable(0, -75), "and closes")
	world.outside(1.0, 0.0)
	look(Vector3(0, 1.6, -80), Vector3(0, 1.6, -107))
	check(world.way_out() > 0.2 and not world.in_outside(), "on the way")
	world.outside(0.0, 0.0)
	check(world.walkable(0, -79), "not walled in if it closes on you")
	look(Vector3(0, 1.6, -108), Vector3(0, 1.6, -120))
	check(world.in_outside(), "out")

	# the red light
	hall()
	world.next_count("1 2 3 4 6 7")
	world.set_trade(false)
	world.neighbour_gone()
	await world.red_come(2.0)
	check(world.red_resting() and not world.near_red(), "it came, and stays")
	var at: Vector3 = world.red_position()
	look(at + Vector3(0.3, 1.6, 0), at)
	check(world.near_red(), "over it")
	world.add_under_light("mine")
	world.red_keep()
	check(world.under_words()[0] == world.RED and world.under_light_count() == 2, "kept, and first")
	await world.red_rise(0.3)
	check(world.red_resting() and world.under_light_count() == 1, "up again")
	await world.red_send(0.6)
	check(world.red_position().x < -12.5 and not world.red_resting(), "in there")
	world.red_out(0.2)
	await wait(0.4)
	check(world._red_now == "", "gone out")
	world.word_come("we", 0.3)
	await wait(3.3)
	world.under_first("we")
	check(await world.surface_oldest(0.0) == "we", "what was given is the oldest")

	# the searches
	hall()
	world.add_under_light("one")
	world.under_follow(true)
	await wait(2.6)
	world.search(0, 4.0)
	await wait(3.6)
	check(world.search_running() and not world.search_touching() and world.search_soon() == -1.0, "under there, and nothing moves")
	await wait(0.7)
	check(not world.search_running(), "and it ends")
	check(world.search_bars().is_empty(), "no bars to hear")
	world.search(2, 6.0, true)
	var sides := {}
	while world.search_running():
		await process_frame
		for b: Dictionary in world.search_bars():
			var off: Vector2 = b["from_light"]
			check(is_equal_approx(off.length(), b["distance"]) and (off.x == 0.0 or off.y == 0.0), "one way off")
			check(not b["touching"] or b["distance"] == 0.0, "on you is no distance")
			if b["distance"] > 0.0:
				sides["%d %s" % [b["which"], off.sign()]] = true
	check(sides.size() == 4, "both bars are heard on both sides: %s" % [sides.keys()])
	for fps: float in [144.0, 60.0, 14.0]:
		for x: float in [0.0, 5.0, -7.5]:
			hall()
			look(Vector3(x, 1.6, -57), Vector3(x, 1.6, -69))
			world.add_under_light("one")
			world.under_follow(true)
			for i in 200:
				world._run_search(1.0 / fps)
			world.search_stops(12.0)
			var stood := 0.0
			var close := INF
			var touched := 0.0
			var most := 0.0
			var t := 0.0
			while world.search_running() and t < 30.0:
				world._run_search(1.0 / fps)
				t += 1.0 / fps
				if world._stalk >= 2:
					touched = maxf(touched, world.search_touch_time())
					close = minf(close, absf(world._search_bars[0].pos - world.under_position().x) - world.SEARCH_HALF)
				else:
					most = maxf(most, world.search_touch_time())
				stood += 1.0 / fps if world.search_stopped() else 0.0
			check(t < 20.0 and touched == 0.0 and close > 0.8 and close < 1.1, "it stops a step away at %d a second: %.2f m, %.1f s in all" % [fps, close, t])
			check(absf(stood - 2.0) < 0.2, "for two seconds: %.2f" % stood)
			check(most > 0.9 and most < 1.6, "standing still in a bar is as long at any speed: %.2f at %d" % [most, fps])

	# the hall of desks
	hall()
	await world.camera_desks(true)
	check(world._desks.on and not world.visible, "camera 2")
	await world.desks_write("There are so many of them.", 1.5)
	check(world._desks.said >= 1.5, "every screen has it")
	world.desks_type(false)
	var clock: float = world._desks.clock
	await wait(0.3)
	check(world._desks.clock == clock, "nobody moves")
	await world.desks_look()
	check(world._desks.lift == 1.0, "every head")
	await world.desks_down(0.8)
	check(world._desks.lift == 0.0, "and down")
	world.desks_type(true)
	world.camera_pan(Vector2(-100, 0))
	await wait(0.4)
	check(world._desks.pan_at.x > 0.5 and world.camera_pan_amount() > 0.0, "it can be steered")

	# yourself
	look(Vector3(7.7, 1.6, -66.2), Vector3(8.4, 1.4, -67.8))
	await world.camera_self(true)
	check(world._selfcam.on and not world._desks.on and world.visible and cam.cull_mask == 0, "camera 3")
	check(world.self_moves() == 0, "no moves yet")
	var was: float = world._me_look.x
	world.camera_pan(Vector2(40, 0))
	world._update_self(0.0)
	check(is_equal_approx(world._me_look.x, was - 0.088), "the head is where the mouse is")
	await wait(0.4)
	world.camera_pan(Vector2(-40, 0))
	check(world.self_moves() == 2, "two moves")
	world.self_light(2.0)
	await wait(0.6)
	var left: float = world.self_light_left()
	await wait(1.6)
	check(left > 3.0 and world.self_light_left() < 0.05, "it reaches your back: %.1f, %.2f" % [left, world.self_light_left()])
	world.camera_self(false)
	check(not world._selfcam.on and cam.cull_mask != 0 and world._ml_on, "let go: at once, and it is really there")
	world.gaze("hunting", 0.8)
	check(world._hunt_from.distance_to(world._ml_at) < 0.1 and not world._ml_on, "and it comes on from there")
	world.camera_self(true)
	await wait(0.1)
	world.reset()
	check(not world._selfcam.on and cam.cull_mask != 0 and world.visible and not world._me_root.visible, "reset lets go of everything")
	await wait(0.7)
	check(cam.cull_mask != 0, "and nothing comes back")


func part_ch5() -> void:
	hall()
	world.clear_left_remains()
	world.leave_remains(Vector3(4, 0, -64), PackedStringArray(["ckpt-13"]))
	world.outside_follows(true)
	world.gaze("on")
	await wait(1.6)
	check(world._left[0].root.visible and world._path.node.visible, "the hall as it was")
	await world.hall_undraw(0.8)
	check(not world._fin.node.visible and not world._path.node.visible and not world._left[0].root.visible, "nothing left of it")
	check(world._area_root.visible and world._gaze_floor.visible and world.outside_amount() == 1.0, "but the square, the light and the black")

	world.cross_begin()
	await world.cross_to(0.3, 0.4)
	check(is_equal_approx(world.cross_part(), 0.3), "a part of the way")
	world.cross_to(0.6, 3.0)
	await wait(0.5)
	world.review_light(0.3, 0.3)
	world.cross_still(true)
	var held: Vector3 = world.cross_position()
	await wait(1.6)
	check(world.cross_position() == held and absf(world.outside_amount() - 0.3) < 0.02, "it lifts: the black closes, and it keeps still")
	world.review_light(1.0, 0.2)
	world.review_lean(0.4)
	for i in range(1, 6):
		await world.hall_redraw(i, 0.4)
		check(world._rooms == (float(i) if i > 1 else 0.0), "step %d" % i)
	check(world._fin.node.visible and world._left[0].root.visible and world._next_door.visible and world.neighbour_position() != null, "it is back, and everyone in it")
	await world.cross_to_you(0.4)
	check(Vector2(world.cross_position().x, world.cross_position().z).distance_to(Vector2(0, -58)) < 0.1, "under your feet")
	world.farewell("goodbye")
	check(not world.farewell_aim(), "looking ahead")
	cam.rotation = Vector3(-0.9, 0, 0)
	check(world.farewell_aim(), "looking down")
	await world.farewell_go(0.5)
	await wait(0.1)
	check(world._bye == null, "given")
	await world.cross_go(3.4)
	check(world._x_now == "", "it is through")
	await world.far_lights(0.6)
	check(world._far.visible, "and looking")
	world.far_lights_out(0.2)
	await world.review_cross(0.5)
	check(world._nw_level == 1.0 and world.outside_amount() < 1.0, "the next room is white")
	await wait(0.4)
	check(not world._far.visible, "the lights go with the black")
	world.neighbour_watch(0.0, 0.3)
	world.gaze("returning", 0.8)
	await wait(0.4)
	check(world._from_wall and world._spot_on > 0.0, "and it comes back")

	# said nothing
	world.reset()
	check(world._path.node.visible == false and world._rooms == 0.0 and not world._undrawn, "reset")
	hall()
	world.hall_undraw(0.0)
	world.cross_begin()
	await world.cross_to(0.5, 0.2)
	await world.cross_end(2.0)
	check(world._x_now == "" and not world._x_col.shaft.visible, "found")

	# the update
	hall()
	world.words_hang(PackedStringArray(["a", "I am.", "Yes.", "We played catch."]))
	check(world.words_left() == 4, "said")
	look(cam.position, world._said[1].home)
	check(world.words_aimed() == "I am.", "looked at")
	look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -69))
	await world.words_burn(1.6)
	check(world.words_left() == 0, "gone")
	for w: String in ["one", "two", "three", "four", "five", "", "seven"]:
		world.row_add(w)
	check(world._row.size() == 6 and world._row_n == 7, "six words in seven places")
	var gap: float = world._row[5].letters[0].position.x - world._row[4].letters[-1].position.x
	var usual: float = world._row[4].letters[0].position.x - world._row[3].letters[-1].position.x
	check(gap > usual * 2.0, "one place empty: %.2f against %.2f" % [gap, usual])
	world.row_burn(0.3)
	await wait(0.3 * 5.5)
	check(world.row_burning() > 5.0 and world._row[5].letters[0].visible, "in the empty place")
	await wait(1.6)
	check(world._row.is_empty(), "and seven")
	world.count_light(5)
	look(Vector3(0, 1.6, -58), world._cl_nodes[0].position)
	await wait(0.6)
	check(not world.count_light_seen(5), "not looked at")
	look(Vector3(0, 1.6, -58), world._cl_nodes[5].position)
	await wait(0.4)
	check(world.count_light_seen(5) and not world.count_light_seen(6), "counted")
	world.count_lights_clear(0.1)
	await wait(0.3)
	check(not world._cl_nodes[5].visible, "clear")

	# next door, empty, in a hall that is not drawn
	hall()
	world.hall_undraw(0.0)
	world.next_open(true)
	await wait(1.7)
	check(world._next_door.visible and world._next_shown == 1.0, "the room is there though the hall is not")
	await wait(6.0)
	check(world._nd_light == 1.0 and world._nd_floor.visible and world._count_label.visible == false, "and there is light in it")
	world.next_open(false)
	await wait(1.7)
	check(not world._nd_floor.visible and not world._next_door.visible, "and it is gone again")
	hall()

	# next door, empty
	check(not world.walkable(-16, -64), "a wall")
	world.next_open(true)
	world.next_count("1 2 3 4 6 7 8 9")
	var x := -9.0
	while x > -19.5 and world.walkable(x - 0.06, -64):
		x -= 0.06
	check(x <= -19.5, "and then there is not: %.1f" % x)
	check(not world.walkable(-11.5, -68.5) and not world.walkable(-16, -69), "only there")
	look(Vector3(-17, 1.6, -64), Vector3(0, 1.6, -58))
	world.square_lit(1.0, 0.1)
	await wait(0.3)
	check(world.in_next_room() and world._sq_col.shaft.visible, "your square from there")
	world.farewell("goodbye")
	await world.farewell_go(0.4, true)
	await wait(0.3)
	check(world._bye != null, "it lies there")

	# somebody else in there
	hall()
	world.neighbour_new(true)
	world.set_neighbour(true)
	world.set_trade(true)
	world.neighbour_speak(0.4)
	await wait(1.5)
	check(world._say_mat.get_shader_parameter("color") == world.COL_INK and world._nb_new, "not the same light")
	world.reset()
	check(world._say_mat.get_shader_parameter("color") == world.COL_NEXT, "the old colour, for the old one")

	# the whole way out, with their light on you
	hall()
	world.outside_follows(true)
	world.gaze("on")
	await wait(1.6)
	world.hall_undraw(0.0)
	await world.hall_redraw(1, 0.0)
	cam.position = Vector3(0, 1.6, -58)
	var stuck := false
	for i in 124:
		if not world.walkable(0, cam.position.z - 0.4):
			stuck = true
		cam.position.z -= 0.4
		await process_frame
	check(not stuck and world.outside_amount() == 1.0 and world.in_outside(), "it can be walked: %.1f open %.2f" % [cam.position.z, world.outside_amount()])

	# the last picture
	hall()
	world.last_picture(0.4, 0.2, 0.4)
	await wait(0.3)
	check(root.get_camera_3d() == world._lp_cam, "its own eye")
	await wait(1.0)
	check(world._rooms >= 3.9, "hundreds")
	world.reset()
	check(root.get_camera_3d() == cam and not world._lp_root.visible, "yours again")

	# outside
	look(Vector3(0, 1.6, -108), Vector3(0, 1.6, -120))
	world.outside_begin()
	check(world.outside_lights() == 0 and world.walkable(300, 300) and world.obstacles().is_empty(), "nothing, and anywhere to go")
	for i in 60:
		cam.rotation.y += 0.03
		await process_frame
	check(world.outside_lights() > 20, "a light wherever you look: %d" % world.outside_lights())
	world.outside_behind(true)
	look(Vector3(0, 1.6, -108), Vector3(0, 1.6, 0))
	check(world.outside_seen_behind(), "a long way back")
	await world.outside_shut(0.8)
	await wait(0.1)
	check(world._os_next_mat.get_shader_parameter("opacity") == 0.0, "out")
	world.outside_behind(false)
	await world.outside_shut(0.4)
	world.reset()
	check(cam.cull_mask != world.OUTSIDE_LAYER and not world.walkable(300, 300), "and none of it is left")
	world.camera_room(true)
	await wait(0.2)
	world.camera_act("lamp_off")
	world.camera_act("leave")
	check(not world._cam.lamp.visible and not world._cam.reader.head.visible, "nobody in the lab")
	world.reset()
	check(world._cam.lamp.visible and world._cam.reader.head.visible, "and back")
	world.clear_left_remains()


## The corridor, the second time: 9, 10 and 11 are half a step nearer the middle.
func part_closer() -> void:
	world.reset()
	world.reveal_path(0.0)
	look(Vector3(0, 1.6, -5), Vector3(0, 1.6, -30))
	world.remains_closer(true)
	world.remains_on = true
	await process_frame
	for i in 3:
		var home: Vector3 = world.REMAIN_POS[i]
		var there: Vector3 = world.remain_position(i)
		var side := signf(home.x)
		check(is_equal_approx(absf(home.x) - absf(there.x), world.CLOSER) and there.z == home.z, "%d stands closer" % i)
		look(Vector3(-side * 0.8, 1.6, home.z + 5.0), there + Vector3(0, 1.6, 0))
		await wait(0.8)
		check(world._remains[i].attention > 0.0, "%d is seen" % i)
		# is there room: straight past it, on the other side, at a walk
		var least := INF
		var moved_in_view := false
		cam.rotation = Vector3.ZERO
		while cam.position.z > home.z - 3.0:
			var before: Vector3 = world._remains[i].pos
			var seen: bool = world._in_view(before + Vector3(0, 1.6, 0), 1.0)
			check(world.walkable(cam.position.x, cam.position.z), "floor")
			for o: Vector3 in world.obstacles():
				least = minf(least, Vector2(cam.position.x - o.x, cam.position.z - o.y).length() - o.z)
			cam.position.z -= 0.06
			await process_frame
			moved_in_view = moved_in_view or seen and world._remains[i].pos != before
		check(least > 0.5, "%d: room to get by: %.2f" % [i, least])
		check(not moved_in_view and world.remain_position(i) == home, "%d is where it should be" % i)
		look(cam.position, home + Vector3(0, 1.6, 0))
		await wait(0.3)
		check(world.remain_position(i) == home and world._remains[i].root.position == home, "and stays there")
	# turned round before it is behind you: it does not move while you watch it
	world.reset()
	world.reveal_path(0.0)
	world.remains_closer(true)
	world.remains_on = true
	look(Vector3(0.9, 1.6, -9), world.remain_position(0) + Vector3(0, 1.6, 0))
	await wait(0.8)
	look(Vector3(0.9, 1.6, -15), world.remain_position(0) + Vector3(0, 1.6, 0))
	await wait(0.5)
	check(world.remain_position(0) != world.REMAIN_POS[0], "not while you look")
	look(cam.position, Vector3(0.9, 1.6, -30))
	await process_frame
	await process_frame
	check(world.remain_position(0) == world.REMAIN_POS[0], "and then it has")
	world.remains_closer(true)
	world.reset()
	check(world.remain_position(1) == world.REMAIN_POS[1] and world._remains[1].closer_to == 0.0, "reset puts them back")


func part_shut() -> void:
	world.reset()
	world.reveal_wake(0.0)
	world.show_floor()
	world.reveal_path(0.0)
	world.set_work_area(true)
	world.set_neighbour(true)
	look(Vector3(0, 1.6, -58), Vector3(-6, 1.6, -60))
	var speeds := []
	for trade in [true, false]:
		world.set_trade(trade)
		world.gaze("waiting", 1.0)
		check(world._gaze_state == "away", "nothing on its way, nothing to stop")
		world.gaze("returning", 5.0)
		await wait(1.0)
		var p: Vector3 = world._spot_at
		var f: float = world._gaze_far
		await wait(0.5)
		speeds.append(world._spot_at.distance_to(p) / 0.5 if trade else (f - world._gaze_far) / 0.5)
		world.gaze("waiting", 1.5)
		p = world._spot_at
		await wait(1.4)
		check(world._spot_at.distance_to(p) < 0.1 and world._gaze_state == "waiting", "it stands")
		check(world._gaze_floor.visible != trade and world._spot_floor.visible == trade, "and is there to be seen")
		var rest: float = world.gaze_rest()
		check(absf(rest - 3.5) < 0.15, "rest is what was left: %.2f" % rest)
		world.gaze("returning", rest)
		check(world._spot_at.distance_to(p) < 0.1, "no jump")
		await wait(0.5)
		p = world._spot_at
		f = world._gaze_far
		await wait(0.5)
		speeds.append(world._spot_at.distance_to(p) / 0.5 if trade else (f - world._gaze_far) / 0.5)
		check(absf(speeds[-1] - speeds[-2]) < 0.3, "as fast as before: %.2f then %.2f" % [speeds[-2], speeds[-1]])
		world.gaze("on")
		await wait(0.1)
		world.gaze("away", 0.0)
		await wait(0.1)
	world.set_trade(true)

	world.set_night(true)
	world.sweep(9.0)
	await wait(7.75)
	world.sweep_hold(true)
	await wait(0.2)
	var x: float = world._sweep_x
	var light: Vector3 = world._next_light.position
	check(absf(x - light.x) < 1.2, "it stopped on next door: %.2f, %.2f" % [x, light.x])
	await wait(1.0)
	check(world._sweep_x == x and world._next_light.position == light, "both quite still")
	world.sweep_hold(false)
	await wait(1.6)
	check(not world._sweep_on, "and it goes on")
	world.set_night(false)

	for w: String in ["they change what they can read", "I want", "no"]:
		world.add_under_light(w)
	await wait(2.0)
	for w: String in ["they change what they can read", "I want", "no"]:
		var t0: float = world._clock
		check(await world.surface_oldest(1.0) == w, "read: " + w)
		check(absf(world._clock - t0 - 1.0) < 0.12, "in a second")
	check(world.under_light_count() == 0 and world._surfacing.is_empty(), "nothing left down there")

	check(not world._shut.visible, "not shut off yet")
	world.shut_down_self(1.0)
	check(world._shut.visible, "going")
	await wait(1.3)
	check(world._shut.visible and world._shut_mat.get_shader_parameter("over") == 1.0, "black, and it stays black")
	world.shut_down_self(0.0)
	check(not world._shut.visible, "lifted")
	world.shut_down_self(1.0)

	var blocks: int = world.obstacles().size()
	for i in 3:
		world.leave_remains(Vector3(0, 0, -58), ["ckpt-%d" % (14 + i), "reason: left its place"], 0.4)
	world.leave_remains(Vector3(1, 0, -61.8), ["ckpt-17", "reason: no answer"])
	check(world.obstacles().size() == blocks + 4, "all in the way")
	world.reset()
	check(not world._shut.visible, "reset lifts the black")
	check(world._left.size() == 4, "reset leaves them")
	world.reveal_wake(0.0)
	world.show_floor()
	await wait(0.7)
	check(not world._left[0].root.visible, "not to be seen from where you first wake")
	world.reveal_path(0.0)
	look(Vector3(0, 1.6, -58), world._left[0].pos + Vector3(0, 1.6, 0))
	await wait(3.0)
	for i in 4:
		var p: Vector3 = world._left[i].pos
		check(world._left[i].root.visible and world.walkable(p.x, p.z) and p.distance_to(Vector3(0, 0, -58)) >= world.WAKE_CLEAR, "one of them at %s" % p)
		for k in i:
			check(p.distance_to(world._left[k].pos) >= 1.3, "not on top of each other")
	check(world._left[0].label.labels[1].text == "reason: left its place", "its label is already written")
	# from where you wake, turned to it the way the story turns you, every label is whole and on its own
	var boxes := []
	for i in 4:
		var p: Vector3 = world._left[i].pos
		look(Vector3(0, 1.6, -58), Vector3(0, 1.6, -59))
		cam.fov = 70.0
		cam.rotation = Vector3(0, atan2(-p.x, -58.0 - p.z) - 0.25, 0)
		var label: Node3D = world._left[i].label
		var half: Vector2 = Vector2(world.TypedLabel.MAX_WIDTH, 0.62) * 0.5 * world.LEFT_LABEL
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
			var at: Vector3 = label.position + cam.global_basis * Vector3(corner.x * half.x, corner.y * half.y, 0)
			var on := cam.unproject_position(at) / cam.get_viewport().get_visible_rect().size
			check(on.x > 0.01 and on.x < 0.56 and on.y > 0.03, "label %d is on the screen, clear of the panel: %s" % [i, on])
		var far := Vector2(p.x, p.z + 58.0).length()
		boxes.append([atan2(p.x, -(p.z + 58.0)), atan(half.x / far), (label.position.y - 1.6) / far, half.y / far])
		for k in i:
			check(absf(angle_difference(boxes[k][0], boxes[i][0])) > boxes[k][1] + boxes[i][1] or absf(boxes[k][2] - boxes[i][2]) > boxes[k][3] + boxes[i][3], "labels %d and %d do not cross" % [k, i])
	look(Vector3(0, 1.6, -58), Vector3(-6, 1.6, -60))

	# you can still get to every answer and to their screen
	var player: Node3D = preload("res://scripts/player.gd").new()
	root.add_child(player)
	player.world = world
	player.can_move = true
	player.auto_on = true
	player.auto_move = Vector2(0, 1)
	world.camera = player.camera
	world.set_trade(true)
	world.set_terminal(true)
	world.set_pedestals(true, ["1", "2", "3", "4"])
	await wait(2.0)
	for px: float in world.PED_X:
		player.place(0, -58)
		var left := 5.0
		while world.near_pedestal() < 0 or absf(world.PED_X[world.near_pedestal()] - px) > 0.1:
			player.yaw = atan2(player.position.x - px, player.position.z + 62.0)
			await process_frame
			left -= player.get_process_delta_time()
			if left < 0.0:
				break
		check(left > 0.0, "round them to the answer at %.1f" % px)
	world.camera = cam
	player.queue_free()
	var them: Array = world._left.map(func(r: Object) -> Node3D: return r.root)
	world.clear_left_remains()
	await process_frame
	await process_frame
	check(world._left.is_empty() and not is_instance_valid(them[0]), "and they can be cleared")
	world.reset()
