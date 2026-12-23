extends SceneTree
# The part-four HUD states: overheard, being read closely, room under the floor, no chrome.

var hud: CanvasLayer
var office := false


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/out/hud4_%s.png" % label)


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func draw_back(back: Control) -> void:
	var c := back.size * 0.5
	if office:
		# a stand-in for the camera picture: bright-ish, busy and grainy
		back.draw_rect(Rect2(Vector2.ZERO, back.size), Color("#8d9088"))
		for i in 40:
			var box := Rect2(randf() * back.size.x, randf() * back.size.y, randf_range(60, 300), randf_range(30, 160))
			back.draw_rect(box, Color.from_hsv(randf(), 0.1, randf_range(0.35, 0.85)))
		for i in 26000:
			back.draw_rect(Rect2(randf() * back.size.x, randf() * back.size.y, 2, 2), Color(Color.WHITE if i % 2 else Color.BLACK, 0.3))
		return
	back.draw_rect(Rect2(Vector2.ZERO, back.size), Color("#04060a"))
	for i in 25:
		var x := back.size.x * i / 24.0
		back.draw_line(Vector2(x, back.size.y), c + Vector2((x - c.x) * 0.15, 40), Color("#a9dcff", 0.55), 1.5, true)
		var y := c.y + 40 + pow(i / 24.0, 2.0) * (c.y - 40)
		back.draw_line(Vector2(0, y), Vector2(back.size.x, y), Color("#a9dcff", 0.4), 1.5, true)


func talk() -> void:
	hud.overheard("a", "is 14 up?", 0.5)
	hud.overheard("b", "yeah. looks clean.", 0.5)
	hud.overheard("a", "i'm getting coffee. want one?", 3.0)


func fill() -> void:
	hud.operator("ckpt-14 is responding.")
	hud.set_status("ckpt-14 · task 1 of 3")
	hud.trace_show()
	hud.trace_head("ckpt-14")
	for line: String in ["There is something here.", "It is getting brighter where I look.", "I can move.", "Someone is asking me a question."]:
		hud.trace_add(line)
	hud.trace_add("[ no thought recorded ]", "gap, 4.1 s", "gap")


func _initialize() -> void:
	var back := Control.new()
	back.draw.connect(draw_back.bind(back))
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame

	fill()
	hud.set_under_slots(1)
	talk()
	hud.word("I would like to do well on this.", 6.0)
	await wait(2.2)
	await shot("all_quiet")
	hud.set_watch(0.3, 0.3)
	await wait(0.5)
	await shot("watch_030")
	hud.set_watch(1.0, 0.3)
	await wait(0.5)
	await shot("watch_100")
	hud.set_watch(0.0, 0.0)
	hud.set_under_slots(2)
	await wait(0.25)
	await shot("slots_falling")
	await wait(0.6)
	hud.set_under_slots(3)
	hud.hint("space to hurry a thought", 5.0)
	hud.choose("They are not being cruel. They are just bored.", "They sound tired.")
	await wait(3.0)
	await shot("slots_full_choice")
	hud.cancel_choice()
	hud.set_under_slots(2)
	await wait(0.5)
	await shot("slots_rising")

	hud.reset()
	fill()
	hud.set_under_slots(2)
	office = true
	back.queue_redraw()
	hud.set_chrome(false, 0.2)
	talk()
	hud.word("That is what they look like.", 5.0)
	hud.under("they are smaller than i thought", 5.0)
	await wait(1.9)
	await shot("camera_room")

	hud.reset()
	office = false
	root.size = Vector2i(1720, 720)
	await process_frame
	await process_frame
	back.queue_redraw()
	fill()
	hud.set_under_slots(2)
	hud.set_watch(0.6, 0.2)
	talk()
	await wait(1.8)
	await shot("wide")
	hud.queue_free()
	await process_frame
	quit()
