extends Node
## Boots the game and owns the things that sit outside the story:
## the title and end cards, pausing, and the keyboard.

const World := preload("res://scripts/world.gd")
const Hud := preload("res://scripts/hud.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Player := preload("res://scripts/player.gd")
const Story := preload("res://scripts/story_v2.gd")
const Notes := preload("res://scripts/notes.gd")
const Autoplay := preload("res://scripts/autoplay.gd")
const Jump := preload("res://scripts/jump.gd")

## What a jump takes across. The whole game is thrown away and made again, so that nothing of the
## old scene can still be running; this is all that is left of it.
static var carry := {}

const AGAIN_AFTER := 15.0      # the last card is alone this long before it offers to start again
const SKIP_HOLD := 1.0         # hold Space this long to go past a scene you have seen before

signal over                    # the last card is up

var game: Node                 # everything that stops when the game is paused
var world: Node3D
var hud: CanvasLayer
var sfx: Node
var player: Node3D
var story: Node
var notes: CanvasLayer
var jump: CanvasLayer

var playing := false
var _at_title := false
var _muted := false
var _panning := false           # the camera's motor may be making a sound
var _space_no := -1             # the scene that Space went down in, if it is one that goes on by itself
var _space_for := 0.0


func _ready() -> void:
	# This node keeps running while the game is paused; everything under `game` stops.
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = Node.new()
	game.name = "Game"
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)

	world = World.new()
	player = Player.new()
	hud = Hud.new()
	sfx = Sfx.new()
	story = Story.new()
	game.add_child(world)
	game.add_child(player)
	game.add_child(hud)
	hud.set_layout(carry.get("layout", "corner"))                 # the panel in the top right; F2 cycles corner -> one -> classic
	game.add_child(sfx)
	game.add_child(story)

	player.world = world
	world.camera = player.camera
	story.world = world
	story.hud = hud
	story.sfx = sfx
	story.player = player

	player.moved.connect(_words_follow)
	hud.placed.connect(_names_make_room)
	hud.gap_lit.connect(func(_index: int) -> void: sfx.blip("gap"))

	# playtest notes sit outside the game, so they work while it is stopped
	notes = Notes.new()
	add_child(notes)
	notes.story = story
	notes.closed.connect(func(saved: bool) -> void:
		if saved:
			hud.hint("note saved", 2.5))

	var autoplay := "--autoplay" in OS.get_cmdline_user_args()
	var part: String = carry.get("part", "")
	var kept: Array = carry.get("kept", Story.KEPT_SETS[0][1])
	var hid: Array = carry.get("hid", Story.HID_SETS[0][1])
	if carry.is_empty():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--start="):
				part = a.get_slice("=", 1)
				if Story.part_index(part) < 0:
					push_error("There is no part called %s. Starting from the beginning." % part)
					part = ""
			elif a.begins_with("--keep="):
				kept = Array(a.get_slice("=", 1).split(","))
			elif a.begins_with("--hide="):
				hid = Story.HID_SETS[maxi(0, ["usual", "all", "none"].find(a.get_slice("=", 1)))][1]
	if carry.get("muted", false):
		_muted = sfx.toggle_mute()
	jump = Jump.new()
	add_child(jump)
	jump.build(Story.PARTS, Story.KEPT_SETS, kept, Story.HID_SETS, hid)
	jump.part_now = story.part
	jump.picked.connect(jump_to)

	if autoplay:
		notes.path = Autoplay.out_dir() + "/notes_test.md"
		var driver := Autoplay.new()
		driver.main = self
		game.add_child(driver)
	elif carry.is_empty():
		get_window().mode = Window.MODE_FULLSCREEN      # F11 switches back to a window
	if part != "":
		if not autoplay:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not autoplay:
		_at_title = true
		jump.set_tip(true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.title_credit(story.T("206.7"))
		await hud.show_card(story.T("0.1"), story.T("0.2"), story.T("0.3"), story.T("0.4"), _keys())
		_at_title = false
		jump.set_tip(false)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if part != "" and Story.part_index(part) >= Story.AT_V2:
		hud.fade_black(1.0, 0.0)                 # the later sounds are being made, and it can stick for a moment
		sfx.start()
		await get_tree().create_timer(0.8).timeout
	else:
		sfx.start()
	playing = true
	notes.set_tip(not autoplay)
	story.run(part if part != "" else "waking", kept, hid)
	await story.finished
	playing = false
	notes.set_tip(false)

	# The title, where it stood at the start. The other words are not shown: they only keep its place.
	await hud.end_title(story.T("0.2"), story.T("9.4"), -1.0 if autoplay else AGAIN_AFTER, story.T("0.1"), story.T("0.3"), _keys())
	over.emit()
	if autoplay:
		return      # the driver decides when to quit
	carry = {}
	get_tree().reload_current_scene()


## The keys, as the title lists them. N is not one of them in a built game.
func _keys() -> PackedStringArray:
	var keys := PackedStringArray()
	for id: String in ["0.5", "0.6", "0.7", "0.8", "0.9", "0.10", "0.12", "0.11"]:
		if id != "0.10" or Notes.allowed():
			keys.append(story.T(id))
	return keys


## Start again from the beginning of one part (an id from Story.PARTS). hid: which thoughts you are taken to have hidden.
func jump_to(part: String, kept: Array, hid: Array) -> void:
	carry = {"part": part, "kept": kept, "hid": hid, "layout": hud.layout(), "muted": _muted}
	playing = false
	_at_title = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not ("--autoplay" in OS.get_cmdline_user_args()) else Input.MOUSE_MODE_VISIBLE
	set_process(false)
	_start_over.call_deferred()              # not from inside something that is about to be gone


## The old game goes first, all at once. Left to reload_current_scene, it is out of the tree for a
## moment while its loops still run, and a loop that can no longer wait for a frame never ends.
func _start_over() -> void:
	game.free()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _input(event: InputEvent) -> void:
	if jump == null or jump.is_open():
		return
	if (playing or _at_title) and not notes.is_open() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J:
		get_viewport().set_input_as_handled()
		jump.open()
		return
	if not playing or notes.is_open():
		return

	if get_tree().paused:
		if event is InputEventMouseButton and jump.on_tip(event.position):
			return                               # the click is for the list
		# any click or Esc resumes
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE):
			_set_paused(false)
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				_set_paused(true)
			KEY_1, KEY_KP_1:
				hud.pick(0)
			KEY_2, KEY_KP_2:
				hud.pick(1)
			KEY_3, KEY_KP_3:
				hud.pick(2)
			KEY_N:
				get_viewport().set_input_as_handled()
				notes.open()
			KEY_E:
				story.use()
			KEY_F2:
				var order := ["corner", "one", "classic"]
				hud.set_layout(order[(order.find(hud.layout()) + 1) % order.size()])
				hud.hint("text layout: " + hud.layout(), 2.0)
			KEY_SPACE:
				if story.locked == "":
					hud.hurry()
				else:                                # nothing hurries these. a second of it, begun in the scene
					_space_no = story.locked_no
					_space_for = 0.0
			KEY_M:
				_muted = sfx.toggle_mute()
				hud.hint("sound off" if _muted else "sound on", 2.0)
			KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			story.use()
		elif not hud.is_choosing():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_look(event.relative)


## Space held down in a scene that goes on by itself: past it, if you have seen it before. It has to go down after
## the scene began, so that hurrying the words before it never does this.
func _skip_frame(delta: float) -> void:
	if _space_no < 0:
		return
	if story.locked == "" or story.locked_no != _space_no or not Input.is_physical_key_pressed(KEY_SPACE):
		_space_no = -1
		return
	_space_for += delta
	if _space_for >= SKIP_HOLD:
		_space_no = -1
		story.skip()


## In the camera room the mouse turns their camera a little, not you.
func camera_look(relative: Vector2) -> void:
	if story.scene == "room" or story.in_picture():
		world.camera_pan(relative)


## The sound of the camera's motor follows how fast it is turning.
func _camera_motor() -> void:
	if not (sfx.has_method("pan") and world.has_method("camera_pan_amount")):
		return
	if story.scene == "room" or story.in_picture():
		_panning = true
		sfx.pan(world.camera_pan_amount())
	elif _panning:
		_panning = false
		sfx.pan(0.0)


func _process(delta: float) -> void:
	if sfx != null and player != null:
		sfx.face(player.yaw)                 # what belongs to a place stays there when you turn
	if playing:
		_camera_motor()
		if not get_tree().paused:
			_skip_frame(delta)
	# E is also a hold (the terminal)
	if story != null and not ("--autoplay" in OS.get_cmdline_user_args()):
		story.holding = playing and not get_tree().paused and (Input.is_physical_key_pressed(KEY_E) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED))


## After you have turned and before the HUD puts its words there, so that both are drawn in the same frame.
func _words_follow() -> void:
	if not playing:
		return
	hud.neighbour_from(player.camera, story.words_at(), story.words_low)     # what next door says stands where it is
	hud.words_keep_off(world.keep_off_rects(), world.keep_off_whole())       # next door close to you, the big word, the lines round it
	hud.spare_light(player.camera, world.neighbour_position(), world.next_light_seen())
	hud.keep_clear_from(player.camera, world.under_row_points())     # and never on the row of lights at the wall


## And once those are there, the names under the floor keep off them.
func _names_make_room() -> void:
	if playing and world.has_method("names_keep_off"):
		world.names_keep_off(hud.words_over_world())


func _set_paused(on: bool) -> void:
	get_tree().paused = on
	hud.set_paused_card(on)
	jump.set_tip(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	# losing the window pauses, so nothing is missed
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and playing and not get_tree().paused and not ("--autoplay" in OS.get_cmdline_user_args()):
		_set_paused(true)
