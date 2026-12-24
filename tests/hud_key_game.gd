extends SceneTree
# one_key() in the last meeting of the real game, with the real figure, the real word and what the world gives to
# hud.words_keep_off(). The test player plays until the line is there; then it is stopped, the line stays for as
# long as it takes, and the real player looks level, at next door's head and 12 degrees up, and turns round.
#   --fixed-fps 60 --script res://tests/hud_key_game.gd -- --autoplay --no-pictures --speed=3 --start=are_you_there_2 --who=1 --pics=<folder>
#   --who=0|1    if you forgot: `who are you` or `i think i know you`

const LEVEL := 0.0
const UP := 12.0
const CLEAR := 8.0               # so many pixels between the letters of the word and the line are enough
const DRIFT := 7.9               # seconds: the eye goes up and down once

var main: Node
var hud: Node
var bad := 0
var places := {}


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
		print("WRONG: ", what)


func go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	while main.hud == null or main.story == null:
		await process_frame
	hud = main.hud
	var fast := Engine.time_scale
	for n in 2:
		main.story._who = int(arg("who", "0"))
		var frames := 0
		while hud._key.is_empty() or hud._key_shown < 1.0:
			await process_frame
			fast = maxf(fast, Engine.time_scale)
			frames += 1
			if frames > 60 * 100:
				print("WRONG: the line never came")
				quit(1)
				return
			if n == 1:                               # the test player is stopped, and the lights and its lines go by themselves
				Engine.time_scale = fast
		for c in main.game.get_children():
			if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
				c.set_process(false)
		Engine.time_scale = 1.0
		main.player.auto_on = true
		main.player.auto_move = Vector2.ZERO
		await one_line()
	check("one place for both: %s" % [places], places.values().all(func(p: Vector2) -> bool: return p == places.values()[0]))
	print("hud_key_game.gd, %s: %s" % [arg("start", ""), "ok" if bad == 0 else "%d WRONG" % bad])
	quit(0 if bad == 0 else 1)


## The same line once more, with no limit. The story does not notice, and waits.
func hold_it() -> void:
	var text: String = hud._key_words.text
	main.story._shift_gen += 1
	hud.one_key(text)
	await process_frame
	await process_frame
	main.story._shift_gen -= 1


func one_line() -> void:
	await hold_it()
	var text: String = hud._key_words.text
	var tag: String = text.replace(" ", "_")
	var to: Vector3 = main.world.tall_position() - main.player.camera.global_position
	var facing := atan2(-to.x, -to.z)
	# where the head is: as far up as that is the middle of the view
	await look_at(facing, LEVEL)
	var cam: Camera3D = main.player.camera
	var head: Rect2 = main.world.keep_off_rects()[0]
	var middle := head.get_center()
	var up := rad_to_deg(asin(cam.project_ray_normal(Vector2(hud._hud.size.x * 0.5, middle.y)).y)) if head.has_area() else 0.0
	print("== '%s', '%s': next door's head is %.1f degrees up" % [text, hud._key_over.text, up])
	var step := 0.0
	while step <= 14.0:
		await look_at(facing, step)
		print("  %4.1f degrees up: %s" % [step, told()])
		step += 2.0
	for at: Array in [["level", LEVEL], ["head", up], ["up12", UP]]:
		await look_at(facing, at[1])
		await still(0.7)
		await shot("%s_%s" % [tag, at[0]])
		print("  %s: %s" % [at[0], told()])
	for at: Array in [["level", LEVEL], ["its head at its highest, 5.5 degrees", 5.5], ["up12", UP]]:
		await look_at(facing, at[1])
		print("  %s, the whole drift: %s" % [at[0], await missing()])
	places[text] = hud._key_place + Vector2(hud._key_size.x * 0.5, 0.0)
	await look_at(facing, LEVEL)
	var was: Vector2 = hud._key_place
	var least := 1.0
	var moved := 0.0
	var on := 0
	var frames := 0
	for turn: Array in [[70.0, 0.0, 120.0], [-140.0, 0.0, 120.0], [70.0, 0.0, 45.0], [0.0, 14.0, 20.0], [0.0, -40.0, 45.0], [0.0, 26.0, 120.0], [360.0, 0.0, 250.0], [25.0, 12.0, 60.0], [-50.0, -12.0, 60.0], [25.0, 0.0, 60.0]]:
		var many := ceili(Vector2(turn[0], turn[1]).length() / turn[2] * 60.0)
		for i in many:
			main.player.yaw += deg_to_rad(turn[0]) / many
			main.player.pitch += deg_to_rad(turn[1]) / many
			await one_frame()
			frames += 1
			least = minf(least, hud._key_line.modulate.a if hud._key_line.visible else 0.0)
			moved = maxf(moved, hud._key_place.distance_to(was))
			var big: Rect2 = main.world.keep_off_rects()[1]
			if big.intersects(hud._key_rect()):
				on += 1
			for r: Rect2 in door():
				check("next door's words on the line, %s on %s" % [r, hud._key_rect()], not r.intersects(hud._key_rect()))
	print("  turning: %d frames, it moved %.1f px, it was never fainter than %.2f, the word was behind it in %d" % [frames, moved, least, on])
	check("it stands still: %.1f px" % moved, moved < 0.5)
	check("it is always there: %.2f" % least, least >= 0.99)
	await look_at(facing, LEVEL)
	hud.pick(2)
	main.story._key3_is = 1
	await still(1.6)


## The words of next door that can be seen.
func door() -> Array:
	var out := []
	if hud._door.modulate.a > 0.04:
		for line: Dictionary in hud._door_lines:
			if line.label.visible and line.label.modulate.a > 0.04:
				out.append(Rect2(line.label.global_position, line.label.get_minimum_size()))
	return out


func told() -> String:
	var rects: Array = main.world.keep_off_rects()
	var key: Rect2 = hud._key_rect()
	var bar := -1.0
	for h in main.world._hung:
		if is_instance_valid(h.root) and h.bar.is_visible_in_tree():
			bar = main.player.camera.unproject_position(h.bar.global_position).y
	return "the word's letters %.0f to %.0f, the line under it %.0f, the figure's foot %.0f; the key line %.0f to %.0f, %.0f px between, dark from %.0f" % [rects[1].position.y, rects[1].end.y, bar,
		main.world.keep_off_whole().end.y, key.position.y, key.end.y, key.position.y - rects[1].end.y, hud._key_line.position.y + hud._key_halo.position.y]


## How much higher the big word has to hang for the line to be clear of it, at the worst moment of a whole drift.
func missing() -> String:
	var limit: float = hud._key_rect().position.y - CLEAR
	var foot := -INF
	var least := INF
	var metres := 0.0
	for i in ceili(DRIFT * 60.0):
		await one_frame()
		var big: Rect2 = main.world.keep_off_rects()[1]
		if not big.has_area():
			return "no word"
		least = minf(least, big.end.y)
		if big.end.y > foot:
			foot = big.end.y
			var h: Object = main.world._hung.filter(func(one: Object) -> bool: return is_instance_valid(one.root))[0]
			var cam: Camera3D = main.player.camera
			var off := foot - cam.unproject_position(h.root.global_position).y
			metres = 0.0
			while metres < 2.0 and cam.unproject_position(h.root.global_position + Vector3(0, metres, 0)).y + off > limit:
				metres += 0.005
	return "the letters end at %.0f to %.0f, and clear of the line is %.0f: %.0f px too low, %.3f m" % [least, foot, limit, maxf(foot - limit, 0.0), metres]


func look_at(yaw: float, pitch: float) -> void:
	main.player.yaw = yaw
	main.player.pitch = deg_to_rad(pitch)
	await still(0.3)


func still(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await one_frame()


## What next door said last stays there as well.
func one_frame() -> void:
	if not hud._key.is_empty():
		hud._door_until = hud._t + 9.0
	await RenderingServer.frame_post_draw


func shot(label: String) -> void:
	var to := arg("pics", "")
	if to != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/%s%s.png" % [to, label, "" if root.size.y == 720 else "_%d" % root.size.y])
