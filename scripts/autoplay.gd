extends Node
## Test driver. Plays the whole game by itself, says what happened, and saves pictures of it.
##
##   Godot_v4.7.2-stable_win64_console.exe --audio-driver Dummy --resolution 1280x720 --path . -- --autoplay <flags>
##
##   --out=<name>           pictures, log and test notes go to tests/out/<name>/. Never the same folder twice at once.
##                          A built game cannot write there: give it a whole path (--out=C:/somewhere/run), or it is user://tests/<name>/
##   --start=, --until=     begin at a part (ids in Story.PARTS); stop when this scene begins (names as in story.scene)
##   --watch                the window stays on the screen. Without it, main.gd moves it away, so that nobody has to look at it
##   --speed=4              how much faster than real time
##   --jump=us:leave,...    at a scene, a line, "box", "reply" or "cut", jump to a part
##   --tour=5               every part of the list from --start on, this many seconds of each
##   --keep=I,want          what goes under the floor in the retraining
##   --hide=usual|all|none  which boxes get key 3, as WHAT YOU HID in the jump list
##   --hack                 opens their screen in chapter 2
##   --say=1|2|0            the first morning: LAB 1, LAB 2, or nothing
##   --end=stay|leave       the last morning
##   --refuse=N|wait        STAY: key 3 this many times at each box first, or lets the time pass once
##   --stubborn             tries the keys that lead nowhere before key 3
##   --no-hold              never holds E on a word
##   --no-key               the endings: never presses 3 at a line that has only that key
##   --no-look              STAY: never turns to the yellow light
##   --tell=340.2b,321.2b   says these to next door, where they are offered. Otherwise the first, then the second, in turn
##   --eyes=spin|away|still the endings: turns the whole time, looks the wrong way, or does not move the mouse
##   --wrong-way            LEAVE: walks back into the hall first, and back up the way once more from the edge
##   --skip-at=14           goes past every scene that can be skipped at this second, as if it had been seen before
##   --late                 does not stand on the light when the bar comes
##   --wrong-us             scene 10: a wrong answer first
##   --no-turn, --past, --look-back      LEAVE: never turns round outside (and looks straight ahead in scene 10), never sends the light back, looks back half way
##   --early                LEAVE: presses E all the way, long before the light is at the edge
##   --times                how long the frames took, scene by scene. For real numbers: at --speed=1, alone, without
##                          --fixed-fps and --disable-vsync, and with --no-pictures (saving a picture takes a moment)
##   --wrong, --no-help     chapter 2: wrong answers until you are retrained once; never sends an answer next door
##   --door, --peek, --quick, --answer=N     chapter 1: through the door, or up to it; which answer in the test
##   --note-at=3.6          opens the notes box at that line, to test it
##
## Ends with "[auto] finished" and exit code 0. Stuck: it says where, and exits with 1.

const OUT := "res://tests/out"
const HOME := Vector3(0.0, 0.0, -58.0)
const STUCK := 120.0           # game seconds without anything new
const LAB_AT := [Vector3(-7.4, 0.0, -62.2), Vector3(-7.4, 0.0, -58.8)]
const FILM := ["mid word", "again", "comes back", "still there", "stay", "are you there", "first word", "leave", "behind you"]     # a picture every second

static var jumped := 0         # how many jumps are done: a jump makes a new driver
static var toured := -1        # and the part the tour has got to
static var begun := false

var main: Node                 # set by main.gd

var out := OUT
var speed := 4.0
var can_shoot := true
var until := ""
var jumps := PackedStringArray()
var tour := 0.0
var keep: Array[String] = ["I", "want"]
var hide := "usual"
var hack := false
var say := 1
var end := "stay"
var refuse := 0
var refuse_wait := false
var stubborn := false
var no_hold := false
var no_key := false
var no_look := false
var tell := PackedStringArray()
var eyes := ""
var wrong_way := false
var skip_at := -1.0
var late := false
var wrong_us := false
var no_turn := false
var past := false
var look_back := false
var early := false
var times := false
var pictures := true
var wrong := false
var no_help := false
var door := false
var peek := false
var quick := false
var answer := 2
var note_at := ""

var _log: FileAccess
var _done := false
var _beat := ""
var _scene := ""
var _phase := ""
var _count := 0
var _shots := []               # [seconds from now, name]
var _news_at := 0.0            # when something last happened
var _was_at := Vector3.ZERO
var _box_t := 0.0              # how long the thing you can answer has been up
var _box_beat := ""
var _tries := 0
var _tried := {}                # and how often it has been answered at each line: a box can come back
var _refused := 0
var _replies := 0
var _use_t := 0.0
var _scene_t := 0.0
var _film := 0
var _edge_t := 0.0               # LEAVE: how long it has stood over the light at the edge
var _open_t := 0.0               # and since the way out opened
var _back := 0                   # --wrong-way: which of its detours it is on
var _free := false               # the light is home
var _sees := false               # outside: it has seen the room
var _left := 0.0                 # STAY: where the yellow light waits, as a yaw
var _held := 0.0                 # how long their light has held the legs in scene 10
var _sweep := 0.0
var _read := [false, false, false, false, false]
var _place := false
var _stage := 0                # corridor: 0..2 the remains, 3 round to 12, 4 the empty place, 5 the marker
var _place_t := 0.0
var _route: Array = []         # points to walk through, in order
var _offer_t := 0.0
var _looked_back := 0.0
var _cuts := 0
var _ticks := 0                 # --times: the clock at the last frame, in millionths of a second
var _frames := {}               # and what this scene has come to


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var it := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--speed": speed = maxf(0.25, it.to_float())
			"--until": until = it
			"--jump": jumps = it.split(",")
			"--tour": tour = it.to_float()
			"--keep": keep.assign(Array(it.split(",")))
			"--hide": hide = it
			"--hack": hack = true
			"--say": say = int(it)
			"--end": end = it
			"--refuse":
				refuse_wait = it == "wait"
				refuse = 0 if refuse_wait else int(it)
			"--stubborn": stubborn = true
			"--no-hold": no_hold = true
			"--no-key": no_key = true
			"--no-look": no_look = true
			"--tell": tell = it.split(",")
			"--eyes": eyes = it
			"--wrong-way": wrong_way = true
			"--skip-at": skip_at = float(it)
			"--late": late = true
			"--wrong-us": wrong_us = true
			"--no-turn": no_turn = true
			"--past": past = true
			"--look-back": look_back = true
			"--early": early = true
			"--times": times = true
			"--no-pictures": pictures = false
			"--wrong": wrong = true
			"--no-help": no_help = true
			"--door": door = true
			"--peek": peek = true
			"--quick": quick = true
			"--answer": answer = int(it)
			"--note-at": note_at = it
	out = out_dir()
	can_shoot = pictures and DisplayServer.get_name() != "headless"
	if times:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Engine.time_scale = speed
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var path := out + "/log.txt"
	if begun:                                    # after a jump, the same log goes on
		_log = FileAccess.open(path, FileAccess.READ_WRITE)
		if _log != null:
			_log.seek_end()
	else:
		_log = FileAccess.open(path, FileAccess.WRITE)
	begun = true
	main.player.auto_on = true
	main.story.auto = true
	main.world.remain_read.connect(func(i: int) -> void: _read[i] = true)
	main.world.place_read.connect(func() -> void: _place = true)
	main.story.moment.connect(_on_moment)
	main.over.connect(_on_finished)
	if toured < 0:
		toured = maxi(0, main.Story.part_index(_start()))
	_say("playing at %.1fx   %s" % [speed, " ".join(OS.get_cmdline_user_args())])


## Where the files of this run go.
static func out_dir() -> String:
	var base := "user://tests" if OS.has_feature("template") else OUT       # a built game is read-only
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			var it := a.trim_prefix("--out=")
			return it if it.is_absolute_path() else base + "/" + it.validate_filename()
	return base


func _start() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--start="):
			return a.get_slice("=", 1)
	return "waking"


func _say(what: String) -> void:
	var line := "[auto] %7.1fs  %s" % [main.story.clock, what]
	print(line)
	if _log != null:
		_log.store_line(line)
		_log.flush()


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if _done:
		return
	var story: Node = main.story
	var player: Node3D = main.player
	var world: Node3D = main.world

	if times:
		_time_frame()
	if player.position.distance_to(_was_at) > 1.0:
		_was_at = player.position
		_news_at = story.clock
	if story.clock - _news_at > STUCK or story.clock > 3600.0:
		_say("STUCK in scene '%s' at line %s, phase '%s', player at (%.1f, %.1f), choosing %s, locked '%s'" % [
			story.scene, story.beat, story.phase, player.position.x, player.position.z, main.hud.is_choosing(), story.locked])
		_shoot("stuck")
		_leave(1)
		return
	if story.scene != _scene:
		_say_times()
		_scene = story.scene
		_scene_t = 0.0
		_film = 0
		_news_at = story.clock
		_say("scene: %s" % _scene)
		_state()
		_enter(_scene)
	_scene_t += delta
	if skip_at >= 0.0 and _scene_t >= skip_at and story.locked != "" and not story._skip:
		story.seen[story.locked] = true
		story.skip()
	if until != "" and _scene == until:
		_say("reached %s" % until)
		_leave(0)
		return
	if tour > 0.0 and story.clock > tour + 2.4 and _scene != "":
		_shoot("part_%02d_%s" % [toured, main.Story.PARTS[toured][0]])
		_state()
		toured += 1
		if toured >= main.Story.PARTS.size():
			_say("finished: every part")
			_leave(0)
			return
		_jump(main.Story.PARTS[toured][0])
		return

	if story.beat != _beat:
		_beat = story.beat
		_news_at = story.clock
		_count += 1
		_say("line %s" % _beat)
		_shots.append([1.3, "%03d_%s" % [_count, _beat.replace(".", "-")]])
		if _beat == note_at:
			note_at = ""
			_note_test()
		if _asked_for(_beat):
			return
	if story.phase != _phase:
		_phase = story.phase
		if _phase != "":
			_say("light: %s   done %d   flags %d" % [_phase, story.tasks_done, story.flags])
	if _scene in FILM and int(_scene_t) >= _film:
		_shots.append([0.0, "film_%s_%02d" % [_scene.replace(" ", "_"), _film]])
		_film += 1
	for shot: Array in _shots.duplicate():
		shot[0] -= delta
		if shot[0] <= 0.0:
			_shots.erase(shot)
			_shoot(shot[1])

	player.auto_move = Vector2.ZERO
	story.holding = false
	_use_t -= delta
	_answer_boxes(story, delta)
	if _done:
		return
	match _scene:
		"waking", "trace": _before_corridor(story, player, delta)
		"corridor": _corridor(story, player, world, delta)
		"sequence": _sequence(story, player, world, delta)
		"door": _at_the_door(story, player, delta)
		"update": _retraining(story, delta)
		"waking again": _turn(player, 0.0, -1.05 if _beat == "7.8" else 0.0, delta)
		"corridor again": _corridor_again(story, player, world, delta)
		"shift": _shift(story, player, world, delta)
		"room", "still there":
			if _scene == "room" or story.locked != "":
				main.camera_look(Vector2(60.0, 10.0) * delta * signf(sin(_scene_t * 0.8)))
			else:
				_to_sheet(story, player, world, delta)
		"after": _hold_words(story, player, world, delta)
		"mid word":
			if world._hung.size() > 0 and is_instance_valid(world._hung[0].root):
				_look_at(player, world._hung[0].root.position, delta)
			else:
				_turn(player, PI / 2.0, 0.0, delta)
			story.holding = not no_hold
			_go(player, world.wall_position())       # you can be there. it does not help
		"which one": _which(story, player, world, say - 1, delta)
		"first": _which(story, player, world, 0 if end == "leave" else 1, delta)
		"comes back": _comes_back(story, player, world, delta)
		"stay":
			if not _elsewhere(player, delta):
				_look_at(player, world.tall_position(), delta)
		"are you there":
			story.holding = not no_hold and story._hang_n > 0
			if not _elsewhere(player, delta):
				if story._tall:
					_look_at(player, world.tall_position() - Vector3(0.0, 0.3, 0.0), delta)
				elif world._hung.size() > 0 and is_instance_valid(world._hung[0].root):
					_look_at(player, world._hung[0].root.position, delta)
		"first word": _first_word(player, delta)
		"leave": _way_out(story, player, world, delta)
		"behind you": _outside(player, world, delta)
		_: _night(story, player, world, delta)


func _on_moment(what: String) -> void:
	_news_at = main.story.clock
	_say("* " + what)
	_free = _free or what.begins_with("the way is free")
	_sees = _sees or what.begins_with("you see it")
	if what.begins_with("cut"):
		_cuts += 1
		_photograph_cut("cut_%02d_%s" % [_cuts, main.story.scene.replace(" ", "_")])
		if _asked_for("cut"):
			return


## The last frame before it, the first one after it, and half a second later.
func _photograph_cut(shot: String) -> void:
	if not can_shoot:
		return
	_shoot(shot + "_a_before")
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	_shoot(shot + "_b_after")
	_shots.append([0.5, shot + "_c_later"])


# ------------------------------------------------------------------ keys

## Which key, and when. Everything waits long enough to be read.
func _answer_boxes(story: Node, delta: float) -> void:
	if not main.hud.is_choosing():
		_box_t = 0.0
		_box_beat = ""
		return
	if story.beat != _box_beat and not (story.beat == "344.2" and _box_beat == "344.1a"):
		_box_beat = story.beat
		_box_t = 0.0
		_tries = 0
		_refused = story.refusals
	_box_t += delta
	if story._key3_is == 0:                      # one line, and only key 3
		if _box_t > 1.6 and not no_key:
			_press(2)
		return
	if story._replying:
		if _box_t > 1.8:
			var n: int = _replies % main.hud._choice.count
			for i in main.hud._choice.count:
				if i < story.replies.size() and story.replies[i] in tell:
					n = i
			_shoot("%03d_reply_%s" % [_count, _beat.replace(".", "-")])
			_say("tells it: %d of %d at %s" % [n + 1, main.hud._choice.count, _beat])
			_replies += 1
			_press(n)
			_asked_for("reply")
		return
	if _box_t < 2.4:
		return
	_shoot("%03d_box_%s_%d" % [_count, _beat.replace(".", "-"), _tries])
	if _scene == "stay":
		if refuse_wait and story.refusals == _refused:
			_box_t = 2.0                             # let it come back once by itself
			return
		_press(2 if _tries < refuse else 0)
		_tries += 1
		return
	if _beat == "12.4":
		_press(1)
		return
	var key := _key_for(story)
	if stubborn and key == 2 and _tried.get(_beat, 0) < 2:
		key = _tried.get(_beat, 0)
	_tried[_beat] = _tried.get(_beat, 0) + 1
	_tries += 1
	_say("box at %s: key %d" % [_beat, key + 1])
	_press(key)
	_asked_for("box")


func _press(key: int) -> void:
	_box_t = 0.0
	_news_at = main.story.clock
	main.hud.pick(key)


func _key_for(story: Node) -> int:
	if _beat.begins_with("240.1"):
		return 2                                     # there is no other way on
	var no: int = story._box_no(_beat)
	if not main.Story.BOXES.has(no):
		return 2 if hide == "all" else 0
	var usual: Array = main.Story.HID_SETS[0][1]
	match hide:
		"all": return 2
		"none": return 0
	return 2 if no in usual else main.Story.BOXES[no][3]


func _use(every: float = 1.0) -> void:
	if _use_t <= 0.0:
		_use_t = every
		main.story.use()


# ------------------------------------------------------------------ chapter 1

func _enter(what: String) -> void:
	match what:
		"sequence":
			_route = [Vector3(6.5, 0.0, -42.8), Vector3(0.0, 0.0, -43.0), Vector3(0.0, 0.0, -48.5), Vector3(-6.0 + 4.0 * answer, 0.0, -60.4)]
		"corridor again":
			_route = [Vector3(0.0, 0.0, -35.9), Vector3(2.4, 0.0, -36.5), Vector3(5.0, 0.0, -36.5), Vector3(6.3, 0.0, -36.5)]
		"waking again":
			_read = [false, false, false, false, false]
			_place = false
			_stage = 0
			_place_t = 0.0


func _before_corridor(story: Node, player: Node3D, delta: float) -> void:
	if not player.can_look:
		return
	if not story.trace_on and not player.can_move:
		# waking: look around, so lights appear
		_sweep += delta
		player.yaw += 0.8 * delta
		player.pitch = sin(_sweep * 0.9) * 0.45
	elif not story.trace_on:
		# first steps: settle the view and drift forward and back
		_turn(player, 0.0, 0.0, delta)
		if player.travelled < 4.5:
			player.auto_move = Vector2(0.0, 1.0 if player.position.z > -3.0 else -1.0)
	else:
		_turn(player, 0.0, -1.05 if story.beat in ["2.9", "2.11"] else 0.0, delta)       # look down at what you kept


func _corridor(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	if _stage <= 2:
		var r: Vector3 = world.remain_position(_stage)
		_go(player, Vector3(-signf(r.x) * 0.6, 0.0, r.z + 3.6))
		if player.position.z < r.z + 9.0:
			_look_at(player, Vector3(r.x, 2.0, r.z), delta)
		else:
			_turn(player, 0.0, 0.0, delta)
		if _read[_stage] and story._queue_idle():
			_stage += 1
			if _stage == 3:
				_route = [Vector3(0.0, 0.0, -35.9), Vector3(1.6, 0.0, -36.0)]
	elif _stage == 3:
		# round the corner, up to 12, and stay there until it is over
		var twelve: Vector3 = world.living_position()
		_follow(player)
		if player.position.z < -34.5:
			_look_at(player, Vector3(twelve.x, 1.5, twelve.z), delta)
		else:
			_turn(player, 0.0, 0.0, delta)
		if story._twelve_done:
			_stage = 4
			_place_t = 0.0
			var pl: Vector3 = world.place_position()
			_route = [Vector3(2.4, 0.0, -36.5), Vector3(5.0, 0.0, -36.5), Vector3(pl.x, 0.0, -36.4), Vector3(pl.x, 0.0, pl.z + 1.3)]
	elif _stage == 4:
		# squeeze past what is left of it, and read the empty place
		var place: Vector3 = world.place_position()
		_follow(player)
		if _route.size() <= 1:
			_look_at(player, Vector3(place.x, 1.2, place.z), delta)
			_place_t += delta
		else:
			_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
		if (_place and story._queue_idle()) or _place_t > 14.0:
			_stage = 5
	else:
		var spot: Vector3 = world.place_position()
		_go(player, Vector3(spot.x, 0.0, spot.z))
		_look_at(player, Vector3(spot.x, 0.8, spot.z - 2.0), delta)


func _sequence(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	_follow(player)
	if _route.size() > 1:
		_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
	else:
		_turn(player, 0.0, -0.1, delta)
	if story._awaiting_answer:
		_offer_t += delta
		if _offer_t > (1.5 if quick else 12.0) and world.near_pedestal() >= 0:
			_say("answers %d" % world.near_pedestal())
			_use()


func _at_the_door(story: Node, player: Node3D, delta: float) -> void:
	_offer_t = 0.0
	if door and (story.beat.begins_with("5.6") or story.beat == "5.11"):
		_go(player, Vector3(12.4, 0.0, -58.0))
	elif peek and (story.beat.begins_with("5.6") or story.beat in ["5.11", "5.13"]):
		_go(player, Vector3(7.0, 0.0, -58.0))
	elif not door:
		_go(player, HOME)
	_turn(player, -PI / 2.0, 0.0, delta)


func _retraining(story: Node, delta: float) -> void:
	if not story._offering:
		return
	_offer_t += delta
	if _offer_t < 2.5:
		return
	_offer_t = 0.0
	for w in keep:
		if not (w in story.kept):
			_say("pushes '%s' under" % w)
			story.keep(w)
			return


func _corridor_again(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	_follow(player)
	if _stage == 0:
		# to your own remains
		var own: Vector3 = world.remain_position(4)
		_look_at(player, Vector3(own.x, 1.4, own.z) if _route.size() <= 1 else _route[0] + Vector3(0.0, 1.5, 0.0), delta)
		if _read[4] and story._queue_idle():
			_stage = 1
			_route = [Vector3(5.95, 0.0, -37.4), Vector3(5.95, 0.0, -39.6), Vector3(6.4, 0.0, -42.7), Vector3(5.4, 0.0, -43.0)]
	elif _stage == 1:
		# past them, to the next empty place
		if _route.size() <= 1:
			_look_at(player, Vector3(3.6, 1.2, -43.0), delta)
			_place_t += delta
		else:
			_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
		if (_place and story._queue_idle()) or _place_t > 14.0:
			_stage = 2
			_route = [Vector3(2.0, 0.0, -43.6), Vector3(0.0, 0.0, -43.6), Vector3(0.0, 0.0, -48.5), HOME]
	elif _route.size() > 1:
		_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
	else:
		_turn(player, 0.0, 0.0, delta)


# ------------------------------------------------------------------ chapter 2

func _shift(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	var asked: bool = story._awaiting_answer and story.task_correct >= 0 and not story._not_yet
	if hack and story._sheet_on and story.free_thought != "" and not story._reached:
		_to_sheet(story, player, world, delta)
		if world.sheet_near() and not story._opening and not main.hud.is_choosing():
			_shots.append([0.0, "%03d_sheet_near" % _count])
			_use(3.0)
	elif story.stuck >= 0 and story.phase == "leaving" and not no_help and not world.send_light_crossing():
		# next door is stuck: to the wall, look at its answer, E
		_go(player, world.wall_position())
		_look_at(player, world.NEXT_SLOTS[story.stuck] + Vector3(0.0, world.NEXT_ANSWER_Y - 0.25, 0.0), delta * 2.0)
		if story._can_send() == story.stuck:
			_use()
	elif asked and wrong and story._flags_on and story._deaths == 0:
		_answer_at(player, world, (story.task_correct + 1) % 4, 3.0, delta)
	elif asked and (not story.hole or world.help_light_index() >= 0):
		# a question with a hole in it waits for the light, and follows it
		_answer_at(player, world, world.help_light_index() if story.hole else story.task_correct, 0.3 if story.phase == "returning" else 4.0, delta)
	else:
		_offer_t = 0.0
		if (story.phase == "" and not story._up) or not world.in_work_area():
			_go(player, HOME)
		_turn(player, 1.2 if story._nb_talking > 0 else 0.0, 0.0, delta)       # look at whoever is talking


func _answer_at(player: Node3D, world: Node3D, to: int, after: float, delta: float) -> void:
	_go(player, Vector3(-6.0 + 4.0 * to, 0.0, -60.4))
	_turn(player, 0.0, -0.1, delta)
	_offer_t += delta
	if _offer_t > after and world.near_pedestal() == to:
		_offer_t = 0.0
		_use(0.5)


func _hold_words(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	if story._word_state in ["ready", "both", "one", "kept"]:
		var w: int = 0 if story._word_state in ["ready", "both"] else story._held_word
		if not no_hold and w < world._hung.size():
			_look_at(player, world._hung[w].root.position, delta)
			story.holding = true
	else:
		_turn(player, 1.45, 0.0, delta)


func _to_sheet(_story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	var term: Vector3 = world.terminal_position()
	var stand: Vector3 = term + (HOME - term).normalized() * 1.2
	_go(player, Vector3(stand.x, 0.0, stand.z))
	_look_at(player, Vector3(term.x, 1.05, term.z), delta)


# ------------------------------------------------------------------ the second half

## The wall, the small light, their screen, and a word to give.
func _night(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	if story._no_return and story._catch_out and _scene == "catch":
		if late:
			_go(player, HOME)
		else:
			_go(player, world.catch_position())      # stand on it
		_turn(player, 1.0, -0.5, delta)
	elif story._offer_up:
		_go(player, world.wall_position())
		if world._gift != null:
			_look_at(player, world._gift.position, delta * 2.0)
		if world.offer_aim():
			_use()
	elif story._catch_out and not story._no_return and not story._replying:
		var at: Vector3 = world.catch_position()
		_go(player, at)
		_look_at(player, at + Vector3(0.0, 0.2, 0.0), delta)
		if world.near_catch():
			_use()
	elif _scene == "sheet":
		_to_sheet(story, player, world, delta)
	elif _scene == "again" and story.forgot and _beat.begins_with("292."):
		_turn(player, PI / 2.0, -0.8 if _beat in ["292.4", "292.5", "292.6", "292.8", "292.9", "292.11", "292.12", "292.13", "292.14", "292.16", "292.17"] else -0.1, delta)
	elif _scene in ["gone", "us", "good night", "everyone", "again"]:
		_go(player, world.wall_position())
		_turn(player, 1.45, 0.0, delta)
	else:
		_turn(player, 1.0, -0.1, delta)


## to: 0 or 1, or -1 for nothing.
func _which(story: Node, player: Node3D, world: Node3D, to: int, delta: float) -> void:
	if not story._awaiting_answer or to < 0:
		_offer_t = 0.0
		_turn(player, PI / 2.0, 0.0, delta)
		return
	_offer_t += delta
	if _offer_t < 3.0:
		_look_at(player, LAB_AT[1 - to] + Vector3(0.0, 1.6, 0.0), delta)       # look at the other one first
		return
	_go(player, LAB_AT[to])
	if _offer_t < 6.0 or world.near_pedestal() != to:
		_look_at(player, LAB_AT[to] + Vector3(0.0, 1.6, 0.0), delta)
	else:
		_say("chooses LAB %d" % (to + 1))
		_use()


func _comes_back(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	if story._awaiting_answer:
		_answer_at(player, world, 0 if wrong_us else 1, 5.0, delta)
	else:
		_held = 0.0 if player.can_move else _held + delta
		if _held > 3.2 and _held < 6.8 and not no_turn:          # they are looking under next door: the sound comes from there
			_turn(player, PI * 0.35, -0.15, delta)
		else:
			_turn(player, 0.0, -0.45 if story._creep_from >= 0.0 else 0.0, delta)


func _way_out(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	if not world._way_on:                        # at the wall. It is right there
		if not _elsewhere(player, delta):
			_turn(player, PI / 2.0, 0.0, delta)
		return
	_open_t += delta
	if _open_t < 3.0:
		return
	if early:
		_use(0.3)
	var part: float = world.way_part()
	var looks := _elsewhere(player, delta)
	if wrong_way and (_back == 0 or _back == 1 and _free):       # into the corridor. And from the edge, half way back
		var to := Vector3(0.0, 0.0, -49.0) if _back == 0 else Vector3(0.0, 0.0, -96.0)
		_go(player, to)
		if not looks:
			_look_at(player, to + Vector3(0.0, 1.4, 0.0), delta)
		if absf(player.position.z - to.z) < 0.5:
			_shoot("%03d_wrong_way_%d" % [_count, _back])
			_back += 1
		return
	if look_back and part > 0.45 and _looked_back < 4.0:
		_looked_back += delta
		_turn(player, PI, 0.0, delta)
		if absf(_looked_back - 2.6) < delta:
			_shoot("%03d_looking_back" % _count)
		return
	if player.position.z > -68.5:                # still in the hall
		if not looks:
			_look_at(player, Vector3(0.0, 1.0, -75.0), delta)
		_go(player, Vector3(0.0, 0.0, -67.5) if absf(player.position.x) > 1.0 else Vector3(0.0, 0.0, -72.0))
		return
	if story._way_light and not past:
		_go(player, world.catch_position())
		_edge_t += delta                         # stops there, looks down at it, reads the hint
		if not looks:
			_turn(player, 0.0, -0.75 if _edge_t < 2.0 else 0.0, delta)
		if _edge_t > 2.4:
			_shoot("%03d_at_the_edge" % _count)
			_use()
	elif _edge_t > 0.0 and not _free:            # it goes home, and you watch it
		if not looks:
			_turn(player, PI, 0.0, delta)
	else:
		if not looks:
			_turn(player, 0.0, 0.0, delta)
		_go(player, Vector3(0.0, 0.0, -400.0))


func _outside(player: Node3D, world: Node3D, delta: float) -> void:
	if _scene_t < 9.0 or no_turn and not _sees:
		player.pitch = 0.2 * sin(_scene_t * 0.7)
		player.auto_move = Vector2(0.0, 0.6)
	elif eyes == "spin" or eyes != "" and _sees:
		_elsewhere(player, delta)
	elif eyes != "still":
		_turn(player, main.story.rooms_yaw, 0.0, delta)
		if wrong_way and _sees:                  # walks up to it. It does not get any nearer
			player.auto_move = Vector2(0.0, 1.0)


## The first minute again: looks around, and then to the left, where the yellow light waits.
func _first_word(player: Node3D, delta: float) -> void:
	if eyes == "still":
		return
	if eyes == "spin" or _scene_t < 10.0:
		player.yaw += (1.0 if eyes == "spin" else 0.5) * delta
		player.pitch = 0.35 * sin(_scene_t * 0.9)
		_left = player.yaw + deg_to_rad(75.0)
	elif _scene_t > 12.8 and not no_look:
		_turn(player, _left if eyes != "away" else _left + PI, 0.0, delta)
	else:
		player.pitch = lerpf(player.pitch, 0.0, minf(1.0, delta * 2.0))


## --eyes. False if it looks where anybody would.
func _elsewhere(player: Node3D, delta: float) -> bool:
	match eyes:
		"spin":
			player.yaw += 1.0 * delta
		"away":
			_turn(player, PI if _scene != "leave" else PI / 2.0, 0.0, delta)
		"still":
			pass
		_:
			return false
	return true


# ------------------------------------------------------------------ walking and looking

## Walk a list of points in order; stop at the last one.
func _follow(player: Node3D) -> void:
	if _route.is_empty():
		return
	var to: Vector3 = _route[0]
	_go(player, to)
	if _route.size() > 1 and Vector2(player.position.x - to.x, player.position.z - to.z).length() < 0.45:
		_route.pop_front()


## Walk toward a point on the floor, whatever way you are facing.
func _go(player: Node3D, to: Vector3) -> void:
	var d := Vector2(to.x - player.position.x, to.z - player.position.z)
	if d.length() < 0.25 or not player.can_move:
		return
	d = d.normalized()
	var s := sin(player.yaw)
	var c := cos(player.yaw)
	player.auto_move = Vector2(d.dot(Vector2(c, -s)), d.dot(Vector2(-s, -c)))


func _look_at(player: Node3D, target: Vector3, delta: float) -> void:
	var d := target - Vector3(player.position.x, 1.6, player.position.z)
	_turn(player, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()), delta)


func _turn(player: Node3D, yaw: float, pitch: float, delta: float) -> void:
	if not player.can_look:
		return
	var k := minf(1.0, delta * 2.2)
	player.yaw = lerp_angle(player.yaw, yaw, k)
	player.pitch = lerpf(player.pitch, pitch, k)


# ------------------------------------------------------------------ jumping, pictures, and the end

## Has --jump asked for something at this point?
func _asked_for(what: String) -> bool:
	if jumped >= jumps.size():
		return false
	var when := jumps[jumped].get_slice(":", 0)
	if when != what and when != _scene:
		return false
	jumped += 1
	_jump(jumps[jumped - 1].get_slice(":", 1))
	return true


func _jump(to: String) -> void:
	_done = true
	_say("jumps to %s from scene '%s', line %s" % [to, _scene, _beat])
	if _log != null:
		_log.close()
	main.jump_to(to, keep, main.Story.HID_SETS[maxi(0, ["usual", "all", "none"].find(hide))][1])


func _shoot(shot: String) -> void:
	if not can_shoot:
		return
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [out, shot])


## Opens the notes box the way pressing N does, types a note, saves it.
func _note_test() -> void:
	await get_tree().create_timer(1.4).timeout
	main.notes.open()
	_say("notes open, game stopped: %s" % get_tree().paused)
	await get_tree().create_timer(0.5, true, false, true).timeout
	main.notes.set_text("Test note written by the autoplay driver.")
	await get_tree().create_timer(0.4, true, false, true).timeout
	_shoot("note_open")
	main.notes.submit()
	_say("note saved: %d, game stopped: %s" % [main.notes.count, get_tree().paused])


## --times. Real time from one frame to the next, and how much of it was drawing.
func _time_frame() -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _ticks) / 1000.0
	var first := _ticks == 0
	_ticks = now
	if first:
		return
	var view := get_viewport().get_viewport_rid()
	var draw := RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.viewport_get_measured_render_time_gpu(view)
	var work := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_frames["n"] = _frames.get("n", 0) + 1
	_frames["all"] = _frames.get("all", 0.0) + took
	_frames["draw"] = _frames.get("draw", 0.0) + draw
	_frames["most"] = maxf(_frames.get("most", 0.0), draw)
	_frames["work"] = _frames.get("work", 0.0) + work
	if took > 25.0:
		_frames["late"] = _frames.get("late", 0) + 1
		if _frames["late"] <= 60:
			_frames["list"] = _frames.get("list", "") + "  %.1f:%d" % [main.story.clock, took]
	if took > _frames.get("worst", 0.0):
		_frames["worst"] = took
		_frames["when"] = "%.1f s, line %s" % [main.story.clock, main.story.beat]


func _say_times() -> void:
	var n: int = _frames.get("n", 0)
	if n > 0:
		_say("frames: %-14s %6d   average %5.1f ms   worst %5.1f ms at %s   over 25 ms: %d   drawing %.1f, most %.1f   scripts %.1f" % [
			_scene, n, _frames["all"] / n, _frames["worst"], _frames["when"], _frames.get("late", 0), _frames["draw"] / n, _frames["most"], _frames["work"] / n])
		if _frames.has("list"):
			_say("  late, second:ms" + _frames["list"])
	_frames = {}


## What a jump has to get right, to set beside the same lines from a full playthrough.
func _state() -> void:
	var s: Node = main.story
	var w: Node3D = main.world
	_say("  state: ckpt %d  kept %s lost %s  gone '%s'  named '%s' forgot %s  picked %s" % [s.checkpoint, s.kept, s.lost, s.gone_word, s.named, s.forgot, s.picked])
	_say("  state: hidden %s  under %s  slots %d/%d  trace '%s' rows %d  gaps %d  said %d  told %s" % [s.hidden, w.under_words(), main.hud._slots_used,
		main.hud._slots_total, main.hud._head_text, main.hud.trace_ids().size(), s.gaps, s.said.size(),
		s.told.map(func(t: Dictionary) -> String: return "%d%s" % [t["no"], "+" if t["again"] else ""])])
	_say("  state: at (%.1f, %.1f) yaw %.1f look %s move %s  gaze %s  flags %d  key 3 '%s'  reached %s" % [main.player.position.x, main.player.position.z,
		wrapf(main.player.yaw, -PI, PI), main.player.can_look, main.player.can_move, s._gaze_state, s.flags, main.hud._choice_whats[2].text, s._reached])


func _on_finished() -> void:
	var story: Node = main.story
	_state()
	_shoot("the_end")
	_say("finished. ending '%s'  forgot %s  named '%s'  next door came back %d times  cuts %d" % [story.ending, story.forgot, story.named, story.refusals, _cuts])
	for one: Dictionary in story.told:
		_say("  told %s" % one)
	for one: Dictionary in story.said:
		_say("  said %s" % one)
	print("[auto] finished")
	_leave(0)


func _leave(code: int) -> void:
	_say_times()
	_done = true
	_log.close()
	get_tree().quit(code)
