extends SceneTree
# Chapter 1, the corridor: a box opens beside the sign of ckpt-11. In the real game, from where the test player stands and
# from other places, on five monitors: nothing of the sign is under the box, and nothing of it is on the red shape.
#   --resolution 1280x720 --fixed-fps 60 --script res://tests/world_signs.gd -- --autoplay --no-pictures --speed=2 --start=corridor --pics=<folder>

const SIZES: Array[Vector2i] = [Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(1280, 720)]
const ELEVEN := 2

var main: Node
var world: Node3D
var hud: Node
var good := 0
var bad := 0


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a part of the window on the screen
	go()


func ok(what: String, yes: bool, how := "") -> void:
	good += int(yes)
	bad += int(not yes)
	print("%s  %s%s" % ["ok   " if yes else "WRONG", what, "   (%s)" % how if how != "" else ""])


func arg(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
	return ""


func frames(n: int) -> void:
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw


## Where its lines are in the picture, whole, whatever is out of them.
func rows_of(l: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var cam: Camera3D = world.camera
	for k in l.labels.size():
		var one: Label3D = l.labels[k]
		var scale: float = one.pixel_size * one.global_basis.get_scale().x
		var wide: float = one.font.get_string_size(l.lines[k].strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, -1, one.font_size).x
		var a := one.global_position + (cam.global_basis.x * one.offset.x + cam.global_basis.y * one.offset.y) * scale
		var b := a + (cam.global_basis.x * wide - cam.global_basis.y * one.font_size * 1.3) * scale
		out.append(Rect2(cam.unproject_position(a), Vector2.ZERO).expand(cam.unproject_position(b)))
	return out


func box() -> Rect2:
	return Rect2(hud._panel.get_global_rect().position, Vector2(hud._panel.get_global_rect().size.x, hud._panel_h))


## What is wrong with it from here, or nothing.
func seen(l: Node, whole: bool) -> String:
	var told := ""
	var cam: Camera3D = world.camera
	var heart: Vector3 = world.remain_position(ELEVEN) + Vector3(0, 1.6, 0)
	var at := cam.unproject_position(heart)
	var round_it := at.distance_to(cam.unproject_position(heart + cam.global_basis.x * 0.42))
	var rows := rows_of(l)
	for k in rows.size():
		if rows[k].grow(4.0).intersects(box()):
			told += " '%s' is under the box, %s and %s." % [l.lines[k], rows[k], box()]
		if at.distance_to(at.clamp(rows[k].position, rows[k].end)) < round_it:
			told += " '%s' is on the red shape." % l.lines[k]
		if whole and not Rect2(Vector2.ZERO, hud._hud.size).grow(-8.0).encloses(rows[k]):
			told += " '%s' is not whole in the picture." % l.lines[k]
	return told


func go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await frames(2)
	main = current_scene
	while main.player == null or main.hud == null or main.story == null:
		await process_frame
	world = main.world
	hud = main.hud
	var n := 0
	while not hud._asking() and n < 60 * 200:
		await process_frame
		n += 1
	for c in main.game.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
			c.set_process(false)
	Engine.time_scale = 1.0
	main.player.auto_on = true
	main.player.auto_move = Vector2.ZERO
	await frames(60)
	var l: Node = world._remains[ELEVEN].label
	ok("the box about ckpt-10 is open, beside ckpt-11", hud._asking() and main.story.scene == "corridor" and world._flat_distance(main.player.position, l.position) < 7.0)
	var words: PackedStringArray = main.story.label_lines("3.10")
	ok("every word of the sign is there, and no other", "".join(l.lines) == "".join(words) and "".join(l.labels.map(func(one: Label3D) -> String: return one.text)) == "".join(words), " / ".join(l.lines))
	for size in SIZES:
		root.size = size
		await frames(12)
		var told := seen(l, true)
		ok("all of it is beside the box at %dx%d" % [size.x, size.y], told == "", told if told != "" else "it ends at %d, the box begins at %d" % [rows_of(l)[-1].end.x, box().position.x])
		if arg("pics") != "":
			root.get_texture().get_image().save_png("%s/sign_ckpt-11_%dx%d.png" % [arg("pics"), size.x, size.y])
	# from further off and from nearer, at either wall, looking at the shape or up at the sign
	var r: Vector3 = world.remain_position(ELEVEN)
	var wrong := ""
	for x: float in [-0.4, 0.2, 0.8, 1.4]:
		for z: float in [3.0, 3.6, 4.5, 5.5, 6.5]:
			for high: float in [1.6, 2.0, 2.9]:
				var from := Vector3(x, 1.6, r.z + z)
				main.player.place(x, r.z + z, atan2(from.x - r.x, z))
				main.player.pitch = atan2(high - 1.6, Vector2(from.x - r.x, z).length())
				await frames(2)
				var told := seen(l, false)
				if told != "":
					wrong += " From %.1f, %.1f m, looking %.1f high:%s" % [x, z, high, told]
	ok("and from sixty other places", hud._asking() and wrong == "", wrong)
	# the others have one line for their reason, and it takes the same time to write itself
	for i in 2:
		ok("ckpt-%d is as it was" % (9 + i), world._remains[i].label.lines.size() == 3 and world._remains[i].label.goes_on == -1)
	var times := []
	for beside: bool in [false, true]:
		var one: Node3D = l.get_script().new()
		one.font = l.font
		one.beside_box = beside
		world.add_child(one)
		one.set_lines(words)
		one.start()
		var t := 0
		while not one.tick(0.01):
			t += 1
		times.append(t)
		one.queue_free()
	ok("it takes as long to write itself as in one line", absi(times[0] - times[1]) <= 1, "%s hundredths of a second" % [times])
	print("world_signs: %d right, %d WRONG" % [good, bad])
	quit(bad)
