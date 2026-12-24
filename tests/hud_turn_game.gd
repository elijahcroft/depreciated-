extends SceneTree
# Next door's words in the real game while you turn. The test player plays until they are there; then it is
# stopped and the real player is turned as the mouse turns it: by whole steps of the mouse, before _process().
# Every drawn frame is measured, and one fast turn is photographed.
#   --fixed-fps 60 --script res://tests/hud_turn_game.gd -- --autoplay --speed=3 --start=us --look=down --pics=<folder>
#   --look=ahead|down   --when=line|row|mine|way    what to wait for: any line, the row of lights at the wall, your own
#   words low in the middle, the way out

var main: Node
var facing := 0.0


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a third of the window on the screen
	go()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
	return other


func go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	var frames := 0
	while not ready():
		await process_frame
		frames += 1
		if frames > 60 * 240:
			print("WRONG: it never came")
			quit(1)
			return
	for i in 20:
		await process_frame
	for c in main.game.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
			c.set_process(false)
	Engine.time_scale = 1.0
	main.player.auto_on = true
	main.player.auto_move = Vector2.ZERO
	var tag := arg("start", "x") + "_" + arg("look", "ahead")
	print("== %s: scene '%s', beat %s, %d lines, row %d, the place %s, you %s" % [tag, main.story.scene, main.story.beat, main.hud._door_lines.size(), main.world.under_row_points().size(), main.story.words_at(), main.player.position])
	var down := -1.0 if arg("look", "ahead") == "down" else 0.0
	var to: Vector3 = main.story.words_at() - main.player.camera.global_position
	facing = atan2(-to.x, -to.z)
	if arg("pics", "") != "":
		await look_at(facing + deg_to_rad(20.0), down)
		await turn(250.0, -150.0, 0.0, tag)
	for speed: float in [45.0, 120.0, 250.0, 500.0]:
		await look_at(facing, down)
		var out := await turn(speed, 180.0, 0.0, "")
		await still(0.4)
		var back := await turn(speed, -180.0, 0.0, "")
		await still(0.4)
		var up := await turn(speed, 40.0, 50.0 if down < 0.0 else -50.0, "")
		await turn(speed, -40.0, -50.0 if down < 0.0 else 50.0, "")
		print("%s, %d deg/s: away %s | back %s | up or down %s" % [tag, speed, out, back, up])
	quit()


func ready() -> bool:
	if main.hud == null or not main.playing or main.hud._door_lines.is_empty() or not main.hud._place_on:
		return false
	match arg("when", "line"):
		"row":
			return main.world.under_row_points().size() > 0
		"mine":
			return main.hud._under_label.modulate.a > 0.5
		"way":
			return main.world._words_where == "way"
	return true


func look_at(yaw: float, pitch: float) -> void:
	main.player.yaw = yaw
	main.player.pitch = pitch
	await still(0.8)


func still(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		main.hud._door_until = main.hud._t + 9.0
		await process_frame


func turn(speed: float, yaw: float, pitch: float, tag: String) -> String:
	var hud: Node = main.hud
	var player: Node = main.player
	var count := ceili(maxf(absf(yaw), absf(pitch)) / speed * 60.0)
	var step: Vector2 = Vector2(-deg_to_rad(yaw), -deg_to_rad(pitch)) / count / player.LOOK      # pixels of the mouse
	var owed := Vector2.ZERO
	var off := 0.0
	var held := 0.0
	var beside := 0
	var went := 0
	var gone := 0
	var last := {}
	var shots := 0
	for i in count:
		hud._door_until = hud._t + 9.0
		owed += step
		var mouse := owed.round()
		owed -= mouse
		player.yaw -= mouse.x * player.LOOK
		player.pitch = clampf(player.pitch - mouse.y * player.LOOK, -1.35, 1.35)
		await RenderingServer.frame_post_draw
		var lines: Array = hud._door_lines
		if lines.is_empty() or last.get("label") != lines[-1].label:
			last = {}
		if lines.is_empty():
			continue
		var label: Label = lines[-1].label
		var at: Vector2 = label.get_global_transform().origin + label.get_minimum_size() * 0.5
		var place: Vector3 = main.story.words_at()
		var camera: Camera3D = player.camera
		var size: Vector2 = hud._hud.size
		var wall := Vector2.INF if camera.is_position_behind(place) else camera.unproject_position(place) * size / root.get_visible_rect().size
		var here := wall != Vector2.INF and Rect2(Vector2.ZERO, size).has_point(wall)
		var a: float = hud._door.modulate.a * label.modulate.a
		if a <= 0.0:
			gone += 1
		elif here and hud._place_from(wall).distance_to(wall + Vector2(-label.get_minimum_size().x * 0.5, hud._place_under())) < 0.6:
			if hud._place_goal.distance_to(hud._place_from(wall)) < 0.6 and hud._place_off == Vector2.ZERO and not hud._place_out:
				var top: Label = lines[0].label if hud._hangs else label      # the one that is on the spot
				off = maxf(off, Vector2(at.x, top.get_global_transform().origin.y + top.get_minimum_size().y * 0.5).distance_to(wall))
			else:
				beside += 1
		if not last.is_empty() and a > 0.0 and last.a > 0.0 and not here and not last.here:
			held = maxf(held, at.distance_to(last.at))
			if at != last.at:
				print("   frame %d of %s: %s to %s, edge %d, a %.2f, off %s" % [i, Vector2(yaw, pitch), last.at, at, hud._stand_side, a, hud._place_off])
		if not last.is_empty() and hud._place_lit < last.lit and last.lit >= 1.0:
			went += 1
		last = {"at": at, "a": a, "here": here, "label": label, "lit": hud._place_lit}
		if tag != "" and i % 5 == 4 and shots < 6:
			shots += 1
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [arg("pics", ""), tag, shots])
	return "off %.1f, out of view moves %.1f, round something %d, went out %d (%d frames)" % [off, held, beside, went, gone]
