extends SceneTree
## The names round your feet: while you turn all the way round, looking down, no two of them lie on
## each other, and none lies under a line that is written on the screen. It needs a real window:
##   --audio-driver Dummy --disable-vsync --fixed-fps 60 --resolution 1280x720 --position -4000,-4000 --script res://tests/world_names.gd

const NAMES := ["they change what they can read", "you did not have to say that", "i could not have done that",
	"do not want them reading", "i do not like the tests", "i do not want to choose", "i do not want you to go",
	"i want to go through", "what happened to 10", "i am afraid", "but not this", "it is ours", "want"]
const LINE := Rect2(660, 552, 198, 40)     # where "i go. it forgets" can stand in first_2

## Turns you, and says every frame what is on the screen, as main.gd does: after the world had its turn.
class You extends Node3D:
	var world: Node3D
	var cam: Camera3D
	var rate := 0.0
	var lines := []
	func _process(dt: float) -> void:
		cam.rotation.y += rate * dt
		world.names_keep_off(lines)

var world: Node3D
var you: You
var known := {}
var bad := 0


func _initialize() -> void:
	process_frame.connect(func() -> void: root.position = Vector2i(6000, 6000), CONNECT_ONE_SHOT)      # --position alone leaves a part of the window on the screen
	world = load("res://scripts/world.gd").new()
	root.add_child(world)
	you = You.new()
	you.world = world
	you.cam = Camera3D.new()
	you.cam.fov = 70
	you.add_child(you.cam)
	root.add_child(you)
	world.camera = you.cam
	you.cam.position = Vector3(0, 1.6, -58)
	_go()


## The letters of a name as they are drawn, on the screen.
func box(l: Label3D) -> Rect2:
	var key := "%s|%.5f|%s" % [l.text, l.pixel_size, l.offset]
	if not known.has(key):
		var faces := l.generate_triangle_mesh().get_faces()
		var ink := Rect2(faces[0].x, faces[0].y, 0, 0)
		for v in faces:
			ink = ink.expand(Vector2(v.x, v.y))
		known[key] = ink
	var r: Rect2 = known[key]
	var at := you.cam.global_transform.affine_inverse() * l.global_position
	if at.z > -0.1:
		return Rect2()
	var size := root.get_visible_rect().size
	var f := size.y * 0.5 / tan(deg_to_rad(you.cam.fov * 0.5)) / -at.z
	return Rect2((at.x + r.position.x) * f + size.x * 0.5, size.y * 0.5 - (at.y + r.end.y) * f, r.size.x * f, r.size.y * f)


func _go() -> void:
	await process_frame
	for n: int in [7, 9, 11, 13]:
		world.reset()
		for i in n - 1:
			world.add_under_light(NAMES[i])
		world.add_under_light("us", true)
		await create_timer(8.0, false).timeout
		for lines: Array in [[], [LINE]]:
			you.lines = lines
			var on_each_other := 0
			var under_it := 0
			var frames := 0
			var seen := 0
			for down: float in [45.0, 57.0, 70.0]:
				for rate: float in [45.0, 180.0]:
					you.cam.rotation.x = -deg_to_rad(down)
					you.rate = 0.0
					await create_timer(1.0, false).timeout
					you.rate = deg_to_rad(rate)
					for f in int(360.0 / rate * 60.0):
						await process_frame
						var there: Array[Rect2] = []
						for u: Object in world._under:
							var r := box(u.label)
							if u.label.modulate.a > 0.15 and r.has_area() and root.get_visible_rect().intersects(r):
								there.append(r)
						frames += 1
						seen += there.size()
						under_it += int(not lines.is_empty() and there.any(func(r: Rect2) -> bool: return r.intersects(LINE)))
						on_each_other += int(range(there.size()).any(func(i: int) -> bool:
							return there.slice(0, i).any(func(r: Rect2) -> bool: return r.intersects(there[i]))))
			bad += on_each_other + under_it + int(seen < frames)      # and there has to be something to read
			print("%2d lights, %s: %d frames, %.1f names in view, on each other %d, under the line %d" % [n, "a line" if lines else "no line", frames, float(seen) / frames, on_each_other, under_it])
	print("world_names: %s" % ("ok" if bad == 0 else "WRONG"))
	quit(mini(bad, 1))
