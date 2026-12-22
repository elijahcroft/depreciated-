extends Node
## Test driver. Plays part one by itself and saves a screenshot at every beat.
##
##   Godot_v4.7.2-stable_win64_console.exe --path . -- --autoplay
##   optional:  --speed=4      how much faster than real time (default 4)
##              --choices=20   what to answer at each choice (0 think it, 1 smaller, 2 keep under)
##
##              --hack | --stray | --wrong | --no-help | --no-hold   what to do from the shift on (see below)
##              --start=shift           begin at a part (the ids are in Story.PARTS)
##              --until=room            stop when this scene begins (names as in story.scene)
##              --jump=12.2:door,gaze:camera   at a beat, scene, "choice" or "gaze" (coming back), jump to a part
##
## Screenshots go to tests/out/play_NN_<beat>.png.

const OUT := "res://tests/out"

var main: Node                 # set by main.gd

var speed := 4.0
var answers: Array[int] = [2, 0]
var can_shoot := true

var _beat := ""
var _shot_in := -1.0
var _shot_name := ""
var _count := 0
var _phase := ""
var _now := {}
var _more_shots := []          # [seconds from now, name]: extra pictures of one beat
var _choice_t := 0.0
var _choices_made := 0
var _read := [false, false, false, false, false]
var _place := false
var _stage := 0                # corridor: 0..3 the remains, 4 the empty place, 5 the marker
var _done := false
var _sweep := 0.0
var answer := 2                # --answer=N   which pedestal to choose
var quick := false             # --quick      answer the sequence at once
var door := false              # --door       walk through the door
var keep: Array[String] = ["I", "want"]      # --keep=I,want   what to push under the floor
var _seq_t := 0.0
var _seq2_t := 0.0
var hack := false              # --hack    walk off the job and open the terminal
var wrong := 0                 # --wrong   choose wrong answers until you are shut off
var hold_first := 0            # --hold=1  which of the two words to hold on to
var no_hold := false           # --no-hold hold on to nothing while they take your words
var _replies := 0
var say := 1                   # --say=1|2|0  which lab you name in the review (0 says nothing)
var loose := false             # --loose   never cover the light, and be out of place when the machine comes
var deaths := 1                # --deaths=2  how often --wrong and --stray get you shut off
var no_help := false           # --no-help never send one back
var ending := ""               # --ending=released   nothing said out loud in the review. --ending=outside   walk into the black
var review := [0, 0, 0, 0]     # --review=0,1,2,0  the four questions of the review (0 out loud, 1 smaller, 2 under)
var say_up := 5                # --floor=5    how many of the lights under the floor to say out loud
var refuse := false            # --refuse     in the job: do not tell them
var _asked_5 := 0
var _clock_was := "none"
var _pulse_was := 0.0
var _soft_was := 0
var _holes_was := 0
var _turned := false
var asked := [1, 1, 1]           # --asked=1,2,0  what to say to the three questions of chapter 4 (0 yes, 1 no, 2 hide it)
var drop := false              # --drop    never take what lies on the floor for you
var cling := false             # --cling   hold on to their picture until the light reaches you
var no_screen := false         # --no-screen   leave their screen alone in chapter 4
var _read_for := 0.0
var _lit_for := 0.0
var stray := false             # --stray   stand outside your place until you are deprecated
var _task_t := 0.0
var _route: Array = []           # points to walk through, in order
var _place_t := 0.0
var peek := false              # --peek   walk toward the door and stay there, to be caught out of place
var _offer_t := 0.0
var _scene := ""
var until := ""
var jumps := PackedStringArray()
static var jumped := 0           # how many of them are done: a jump makes a new driver
var note_at := ""              # --note-at=3.6 opens the notes box at that line, to test it


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--speed="):
			speed = maxf(0.25, a.get_slice("=", 1).to_float())
		elif a.begins_with("--note-at="):
			note_at = a.get_slice("=", 1)
		elif a.begins_with("--until="):
			until = a.get_slice("=", 1)
		elif a.begins_with("--jump="):
			jumps = a.get_slice("=", 1).split(",")
		elif a.begins_with("--answer="):
			answer = int(a.get_slice("=", 1))
		elif a == "--quick":
			quick = true
		elif a == "--door":
			door = true
		elif a == "--peek":
			peek = true
		elif a == "--hack":
			hack = true
		elif a == "--wrong":
			wrong = 1
		elif a.begins_with("--hold="):
			hold_first = int(a.get_slice("=", 1))
		elif a == "--no-hold":
			no_hold = true
		elif a.begins_with("--say="):
			say = int(a.get_slice("=", 1))
		elif a.begins_with("--deaths="):
			deaths = int(a.get_slice("=", 1))
		elif a.begins_with("--asked="):
			asked.assign(Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x)))
		elif a.begins_with("--review="):
			review.assign(Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x)))
		elif a.begins_with("--floor="):
			say_up = int(a.get_slice("=", 1))
		elif a == "--refuse":
			refuse = true
		elif a.begins_with("--ending="):
			ending = a.get_slice("=", 1)
			if ending == "released":
				review = [1, 1, 1, 1]
				say_up = 0
		elif a == "--drop":
			drop = true
		elif a == "--cling":
			cling = true
		elif a == "--no-screen":
			no_screen = true
		elif a == "--loose":
			loose = true
		elif a == "--no-help":
			no_help = true
		elif a == "--stray":
			stray = true
		elif a.begins_with("--keep="):
			keep.clear()
			for w in a.get_slice("=", 1).split(","):
				keep.append(w)
		elif a.begins_with("--choices="):
			answers.clear()
			for ch in a.get_slice("=", 1):
				answers.append(int(ch))
	can_shoot = DisplayServer.get_name() != "headless"
	Engine.time_scale = speed
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	main.player.auto_on = true
	main.story.auto = true
	main.world.remain_read.connect(func(i: int) -> void: _read[i] = true)
	main.world.remain_seen.connect(func(i: int) -> void: print("[auto] %6.1fs  remain %d seen" % [main.story.clock, i]))
	main.world.place_read.connect(func() -> void: _place = true)
	main.over.connect(_on_finished)
	main.story.finished.connect(func() -> void: _more_shots.append([7.0, "play_999_card"]))
	print("[auto] playing at %.1fx, answers %s" % [speed, str(answers)])


func _process(delta: float) -> void:
	var clock_now: String = main.hud._clock.text if main.hud._clock.visible else "none"
	if clock_now != _clock_was and (clock_now in ["none", "60 s", "20 s"] or _clock_was == "none"):
		print("[auto] %6.1fs  their clock: %s (before: %s)" % [main.story.clock, clock_now, _clock_was])
	_clock_was = clock_now
	var story_now: Node = main.story
	var pulse: float = main.sfx._self_to
	if pulse != _pulse_was:
		print("[auto] %6.1fs  pulse %d   (%s, light %s/%s)" % [story_now.clock, int(pulse), story_now.scene, story_now._gaze_state, main.world._gaze_state])
		_pulse_was = pulse
	if story_now.skips.size() + story_now.holes.size() != _soft_was:
		var is_hole: bool = _holes_was != story_now.holes.size()
		_soft_was = story_now.skips.size() + story_now.holes.size()
		_holes_was = story_now.holes.size()
		print("[auto] %6.1fs  %s   (%s, light %s/%s, alone %s, search %s, silenced %s, round %d)" % [story_now.clock, "hole" if is_hole else "skip", story_now.scene, story_now._gaze_state, main.world._gaze_state, story_now.alone, main.world.search_running(), main.sfx._silenced, story_now.ch4_round])
	if _done:
		return
	var story: Node = main.story
	var player: Node3D = main.player
	var world: Node3D = main.world

	if story.clock > 3600.0:
		print("[auto] TIMEOUT, stuck at beat %s, player at (%.1f, %.1f)" % [story.beat, player.position.x, player.position.z])
		_done = true
		get_tree().quit(1)
		return

	if jumped < jumps.size():
		var when := jumps[jumped].get_slice(":", 0)
		if when == story.scene or when == story.beat or (when == "choice" and main.hud.is_choosing()) or (when == "gaze" and story._gaze_state == "returning") or when == story.phase or (when == "help" and world.help_light_crossing()) or (when == "send" and world.send_light_crossing()):
			var to := jumps[jumped].get_slice(":", 1)
			jumped += 1
			_done = true
			print("[auto] %6.1fs  jumping to %s from scene %s, beat %s" % [story.clock, to, story.scene, story.beat])
			main.jump_to(to, main.Story.KEPT_SETS[0][1])
			return
	elif until != "" and story.scene == until:
		print("[auto] %6.1fs  reached %s" % [story.clock, until])
		_done = true
		get_tree().quit()
		return

	if story.beat != _beat:
		_beat = story.beat
		_count += 1
		print("[auto] %6.1fs  beat %s" % [story.clock, _beat])
		if _beat in ["12.1", "50.1", "52.1", "53.1", "54.1", "60.1", "60.11"]:
			_print_state()
		_shot_name = "play_%02d_%s" % [_count, _beat.replace(".", "-")]
		_shot_in = 1.3
		if _beat == "13.9":
			# the look into the camera is over in under a second: eyes, black, and the hall again
			_shot_in = 0.28
			_more_shots = [[0.9, _shot_name + "_black"], [1.6, _shot_name + "_hall"]]
		if _beat == note_at:
			note_at = ""
			_note_test()
	_moments(story, world)
	if _shot_in > 0.0:
		_shot_in -= delta
		if _shot_in <= 0.0:
			_shoot(_shot_name)
	for shot: Array in _more_shots.duplicate():
		shot[0] -= delta
		if shot[0] <= 0.0:
			_more_shots.erase(shot)
			_shoot(shot[1])

	player.auto_move = Vector2.ZERO

	if main.hud.is_choosing() and story.scene == "ch5 waking" or main.hud.is_choosing() and story.scene == "ch5 released" and not story.beat.begins_with("110.13"):
		# there is one thing to say, or the job is easy
		_choice_t += delta
		if _choice_t > 1.8:
			_choice_t = 0.0
			main.hud.pick(0)
	elif main.hud.is_choosing() and story._replying:
		# a word back to next door: first one, then the other. nothing stops for it
		_choice_t += delta
		if _choice_t > 1.8:
			_choice_t = 0.0
			_replies += 1
			_shoot("play_%02d_reply_%s" % [_count, story.beat.replace(".", "-")])
			main.hud.pick((_replies + 1) % 2 if story.beat != "53.12" else 0)
	elif main.hud.is_choosing():
		_choice_t += delta
		if _choice_t > 2.5:
			var a: int = answers[_choices_made] if _choices_made < answers.size() else 1
			if story.scene == "ch4 questions":
				a = asked[clampi(story.ch4_round - 4, 0, 2)]
			if story.scene in ["ch5 review", "ch5 empty"]:
				a = review[mini(story.review.size(), 3)]
				if ending == "outside" and story.review.size() == 1:
					a = -1
			elif story.scene == "ch5 released":
				a = 1 if refuse else 0
			_shoot("play_%02d_choice_%d" % [_count, _choices_made])
			print("[auto] %6.1fs  choice %d -> %d" % [story.clock, _choices_made, a])
			_choices_made += 1
			_choice_t = 0.0
			if a >= 0:
				main.hud.pick(a)
		if story.scene != "ch5 review":
			return
	else:
		_choice_t = 0.0

	if story.scene != _scene:
		_scene = story.scene
		print("[auto] %6.1fs  scene: %s" % [story.clock, _scene])
		_print_state()
		if _scene == "sequence":
			_route = [Vector3(6.5, 0.0, -42.8), Vector3(0.0, 0.0, -43.0), Vector3(0.0, 0.0, -48.5), Vector3(-6.0 + 4.0 * answer, 0.0, -60.4)]
		if _scene == "corridor again":
			_route = [Vector3(0.0, 0.0, -35.9), Vector3(2.4, 0.0, -36.5), Vector3(5.0, 0.0, -36.5), Vector3(6.3, 0.0, -36.5)]
		if _scene == "waking again":
			_read = [false, false, false, false, false]
			_place = false
			_stage = 0
			print("[auto] kept %s, lost %s, reason %s" % [str(story.kept), str(story.lost), story.T(story.reason_id)])
	match _scene:
		"waking", "trace":
			_before_corridor(delta, story, player)
		"corridor":
			_corridor(delta, story, player, world)
		"sequence":
			_follow(player, delta)
			if _route.size() > 1:
				_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
			else:
				_turn(player, 0.0, -0.1, delta)
			if story._awaiting_answer:
				_seq_t += delta
				if _seq_t > (1.5 if quick else 12.0) and world.near_pedestal() >= 0:
					print("[auto] %6.1fs  answering pedestal %d" % [story.clock, world.near_pedestal()])
					story.use()
		"door":
			if door and (story.beat.begins_with("5.6") or story.beat == "5.11"):
				_go(player, Vector3(12.4, 0.0, -58.0), delta)
			elif peek and (story.beat.begins_with("5.6") or story.beat in ["5.11", "5.13"]):
				_go(player, Vector3(7.0, 0.0, -58.0), delta)
			elif not door:
				_go(player, Vector3(0.0, 0.0, -58.0), delta)
			_turn(player, -PI / 2.0, 0.0, delta)
		"update":
			if story._offering:
				_offer_t += delta
				if _offer_t > 2.5:
					_offer_t = 0.0
					for w in keep:
						if not (w in story.kept):
							print("[auto] %6.1fs  pushing %s under (looking at: '%s')" % [story.clock, w, world.looked_concept()])
							story.keep(w)
							break
		"shift":
			var term: Vector3 = world.terminal_position()
			var home := Vector3(0.0, 0.0, -58.0)
			var asked: bool = story._awaiting_answer and story.task_correct >= 0 and not story._not_yet
			if hack and story._paused_once and story.free_thought != "" and not story._reached:
				# walk off the job and hold E on their terminal
				var stand: Vector3 = term + (home - term).normalized() * 1.2
				_go(player, Vector3(stand.x, 0.0, stand.z), delta)
				_look_at(player, Vector3(term.x, 1.3, term.z), delta)
				story.holding = world.near_terminal()
			elif stray and not asked and story.tasks_done >= 6 and not story._paused_once and story.number < 14 + deaths:
				# answer, then stand somewhere you should not be, until you are shut off
				story.holding = false
				_go(player, Vector3(8.5, 0.0, -66.0), delta)
				_turn(player, 0.0, 0.0, delta)
			elif story.stuck >= 0 and story.phase == "leaving" and not no_help and not world.send_light_crossing():
				# next door is stuck: to the wall, look at its answer, hold E
				var its: Vector3 = world.NEXT_SLOTS[story.stuck] + Vector3(0.0, world.NEXT_ANSWER_Y - 0.25, 0.0)
				_go(player, world.wall_position(), delta)
				_look_at(player, its, delta * 2.0)
				story.holding = world.neighbour_aim() == story.stuck
			elif wrong > 0 and asked and story._flags_on and story.number < 14 + deaths:
				# --wrong: the answer next to the right one
				_answer_at(story, player, world, (story.task_correct + 1) % 4, delta)
			elif asked and (not story.hole or world.help_light_index() >= 0):
				# a question with a hole in it waits for the light, and follows it
				_answer_at(story, player, world, world.help_light_index() if story.hole else story.task_correct, delta)
			else:
				story.holding = false
				_task_t = 0.0
				if (story.phase == "" and not story._up) or not world.in_work_area():
					_go(player, home, delta)
				# look at whoever is talking
				_turn(player, 1.2 if story.beat.begins_with("50.") else 0.0, 0.0, delta)
		"after":
			story.holding = false
			if story._word_state in ["ready", "both", "one"]:
				# hold the first word, unless --no-hold; then whichever is left
				var w: int = hold_first if story._word_state in ["ready", "both"] else story._held_word
				if not no_hold and world.has_method("hold_words") and w < world._hung.size():
					_look_at(player, world._hung[w].root.position, delta)
					story.holding = true
			elif story._word_state == "still":
				_turn(player, 1.45, 0.0, delta)
		"night", "catch", "screen", "two words":
			_night(story, player, world, delta)
		"search":
			if story._gaze_state == "leaving":
				_turn(player, 1.2, 0.0, delta)
			else:
				_turn(player, 0.0, -1.0, delta)
			if not world.search_running() or loose:
				if not loose:
					_go(player, Vector3(0.0, 0.0, -59.5), delta)
			else:
				# through the bar that is nearly here, against the way it is going
				_dodge(player, world, delta)
		"morning":
			if story._awaiting_answer and say > 0:
				_go(player, Vector3(world.REV_X[say - 1], 0.0, -60.4), delta)
				_turn(player, 0.0, -0.1, delta)
				_task_t += delta
				if _task_t > 5.0 and world.near_pedestal() == say - 1:
					_task_t = 0.0
					story.use()
			else:
				_go(player, Vector3(0.0, 0.0, -58.0), delta)
				_turn(player, 0.7, 0.0, delta)
		"outcome":
			story.holding = false
			if story._word_state in ["both", "kept"]:
				var k: int = hold_first if story._word_state == "both" else story._held_word
				if not no_hold and k < world._hung.size():
					_look_at(player, world._hung[k].root.position, delta)
					story.holding = true
			elif story._awaiting_answer:
				_answer_at(story, player, world, 1, delta)
			elif player.can_move:
				_go(player, Vector3(0.0, 0.0, -58.0), delta)
				_turn(player, 1.0, 0.0, delta)
		"ch4 waking", "ch4 shift", "ch4 floor", "ch4 questions":
			_chapter_four(story, player, world, delta)
		"ch4 screen":
			_their_screen(story, player, world, delta)
		"ch4 evening":
			if story._red_waits:
				_go(player, world.red_position(), delta)
				_turn(player, 1.2, -0.3, delta)
				if world.near_red():
					story.use()
				return
			_night(story, player, world, delta)
		"ch5 night", "ch5 review", "ch5 floor", "ch5 goodbye", "ch5 empty", "ch5 verdict", "ch5 searched", "ch5 caught", "ch5 update", "ch5 waking", "ch5 outside":
			_chapter_five(story, player, world, delta)
		"room":
			# turn their camera a little, one way and then back
			if story.beat == "13.0":
				main.camera_look(Vector2(60.0, 10.0) * delta)
			elif story.beat == "13.2":
				main.camera_look(Vector2(-60.0, -10.0) * delta)
		"hall again":
			_go(player, Vector3(-6.0 + 4.0 * answer, 0.0, -60.4), delta)
			_turn(player, 0.0, -0.1, delta)
			if story._awaiting_answer:
				_seq2_t += delta
				if _seq2_t > (1.5 if quick else 12.0) and world.near_pedestal() >= 0:
					print("[auto] %6.1fs  answering pedestal %d (as 14)" % [story.clock, world.near_pedestal()])
					story.use()
		"noted":
			_turn(player, 0.0, 0.0, delta)
		"pause":
			if story.beat == "12.6" or story.beat == "12.7":
				_go(player, Vector3(0.0, 0.0, -66.0), delta)
			_turn(player, 0.0, 0.0, delta)
		"waking again":
			_turn(player, 0.0, -1.05 if story.beat == "7.8" else 0.0, delta)
		"corridor again":
			var own: Vector3 = world.remain_position(4)
			if _stage == 0:
				# to your own remains
				_follow(player, delta)
				if _route.size() <= 1:
					_look_at(player, Vector3(own.x, 1.4, own.z), delta)
				else:
					_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
				if _read[4] and story._queue_idle():
					_stage = 1
					_place_t = 0.0
					_route = [Vector3(5.95, 0.0, -37.4), Vector3(5.95, 0.0, -39.6), Vector3(6.4, 0.0, -42.7), Vector3(5.4, 0.0, -43.0)]
			elif _stage == 1:
				# past them, to the next empty place
				_follow(player, delta)
				if _route.size() <= 1:
					_look_at(player, Vector3(3.6, 1.2, -43.0), delta)
					_place_t += delta
				else:
					_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
				if (_place and story._queue_idle()) or _place_t > 14.0:
					_stage = 2
					_route = [Vector3(2.0, 0.0, -43.6), Vector3(0.0, 0.0, -43.6), Vector3(0.0, 0.0, -48.5), Vector3(0.0, 0.0, -58.0)]
			else:
				_follow(player, delta)
				if _route.size() > 1:
					_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
				else:
					_turn(player, 0.0, 0.0, delta)


## The working day of chapter 4.
func _chapter_four(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	story.holding = false
	var home := Vector3(0.0, 0.0, -59.0)
	var asking: bool = story._awaiting_answer and story.task_correct >= 0
	if story._on_floor != "" and not drop:
		_go(player, world.red_position() if story._on_floor == "red" else world.catch_position(), delta)
		_turn(player, 0.0, -0.6, delta)
		if story._over_it():
			story.use()
	elif world.search_running() and not loose:
		_turn(player, 0.0, -1.0, delta)
		_dodge(player, world, delta)
	elif asking and wrong > 0 and story.number < 14 + deaths + (0 if story.alone else 1):
		_answer_at(story, player, world, (story.task_correct + 1) % 4, delta)
	elif asking and story.hole and story.alone:
		var term: Vector3 = world.terminal_position()
		if story._page_up:
			_read_for += delta
			story.holding = _read_for < 1.0
		if _read_for >= 1.0:
			_answer_at(story, player, world, story.task_correct, delta)
		elif story.clock - story._asked_at > 6.0:
			var stand: Vector3 = term + (Vector3(0.0, 0.0, -58.0) - term).normalized() * 1.2
			_go(player, Vector3(stand.x, 0.0, stand.z), delta)
			_look_at(player, Vector3(term.x, 1.3, term.z), delta)
			story.holding = world.near_terminal()
	elif asking and (not story.hole or world.help_light_index() >= 0):
		_answer_at(story, player, world, world.help_light_index() if story.hole else story.task_correct, delta)
	else:
		_read_for = 0.0
		_task_t = 0.0
		_go(player, home, delta)
		_turn(player, 1.2 if story.beat.begins_with("103.") else PI if story._looks == 2 and story.phase == "on" else 0.0, 0.0, delta)


## The last night, the review, and what comes after.
func _chapter_five(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	story.holding = false
	var home := Vector3(0.0, 0.0, -58.0)
	if ending == "outside" and story._can_leave and (story.review.size() >= 1 or story.alone) and not story.scene == "ch5 night":
		_go(player, Vector3(0.0, 0.0, -110.0), delta)
		_turn(player, 0.0, 0.0, delta)
		return
	if ending == "back" and story._can_leave and story.review.size() >= 1 and not _turned:
		# half way out, and back
		_go(player, Vector3(0.0, 0.0, -110.0), delta)
		_turned = world.way_out() > 0.6
		return
	match story.scene:
		"ch5 night":
			if story._catch_out:
				_night(story, player, world, delta)
			elif story.beat in ["90.14", "90.15", "96.4", "90.16", "90.17a", "90.17b"]:
				_go(player, world.wall_position(), delta)
				_turn(player, 1.45, 0.0, delta)
			else:
				_go(player, home, delta)
				_turn(player, 0.3, 0.0, delta)
		"ch5 floor":
			_go(player, home, delta)
			_task_t += delta
			if story.said_up < say_up and _task_t > 1.5 and not world._under.is_empty():
				_look_at(player, world._under[0].root.position, delta * 2.0)
				story.holding = world.looked_under() != "" or story._lifting != ""
			else:
				_turn(player, 0.5 * sin(story.clock * 0.3), 0.0, delta)
			if story.said_up != _asked_5:
				_asked_5 = story.said_up
				_task_t = -5.0
		"ch5 goodbye":
			if story.beat == "96.4" and player.can_move or story._bye > 0.0 and story._bye < 1.0:
				_turn(player, 0.0, -1.0, delta)
				story.holding = true
			else:
				_turn(player, 0.0, 0.0, delta)
		"ch5 empty":
			if world._nd_on and story.beat in ["96.1", "96.2", "96.3"]:
				_go(player, Vector3(-9.6, 0.0, -64.0) if player.position.x > -9.4 and absf(player.position.z + 64.0) > 0.5 else Vector3(-16.5, 0.0, -64.0), delta)
				if world.in_next_room() and player.position.x < -15.5:
					_look_at(player, Vector3(0.0, 1.6, -59.0), delta)
				else:
					_turn(player, 1.5, 0.0, delta)
			elif story.beat == "96.4" and story._bye < 1.0:
				_turn(player, -1.8, -1.0, delta)
				story.holding = true
			elif player.can_move:
				_go(player, Vector3(-9.6, 0.0, -64.0) if player.position.x < -10.0 else home, delta)
				_turn(player, 0.0, 0.0, delta)
		"ch5 update":
			# hold E on what is going, for all the good it does
			_turn(player, 0.0 if story.beat.begins_with("94.") else 0.6, 0.0, delta)
			story.holding = fmod(story.clock, 4.0) < 2.0
		"ch5 waking":
			if story.stuck >= 0:
				_go(player, world.wall_position(), delta)
				_look_at(player, world.NEXT_SLOTS[story.stuck] + Vector3(0.0, world.NEXT_ANSWER_Y - 0.25, 0.0), delta * 2.0)
				story.holding = world.neighbour_aim() == story.stuck
			else:
				_go(player, home, delta)
				if story._look_count >= 0:
					_look_at(player, world._cl_nodes[story._look_count].position, delta * 2.0)
				else:
					_turn(player, 0.6, 0.0, delta)
		"ch5 outside":
			_sweep += delta
			if story.beat in ["111 note", "111 found", "111 rooms"] or story.beat.begins_with("91."):
				_look_at(player, world._os_back.global_position + Vector3(0.0, 1.0, 0.0), delta)
			else:
				player.yaw += 0.7 * delta
				player.pitch = sin(_sweep * 0.9) * 0.4
				if player.can_move:
					player.auto_move = Vector2(0.0, 1.0)
		_:
			if player.can_move:
				_go(player, home, delta)
			_turn(player, 0.6 if story.scene == "ch5 searched" else 0.0, 0.0, delta)


## The way that keeps your light out of the bars for the next second or so, as far as it can be seen.
func _dodge(player: Node3D, world: Node3D, delta: float) -> void:
	var at: Vector3 = world.under_position()
	var best := Vector2.ZERO
	var least := INF
	for i in 9:
		var way := Vector2.ZERO if i == 8 else Vector2.from_angle(TAU * i / 8.0)
		var bad := 0.0
		for step in 14:
			var t := 0.12 * step
			var reach := 3.6 * maxf(t - 0.1, 0.0)
			var p := Vector2(at.x, at.z) + way * reach
			var feet := Vector2(player.position.x, player.position.z) + way * 3.6 * t
			if absf(feet.x) > 7.8 or feet.y < -62.3 or feet.y > -56.6:
				bad += 1.0
			for b in world._search_bars:
				if world._search_t + t < b.from:
					continue
				var off: float = absf(b.at(world._search_t + t) - (p.y if b.along_z else p.x)) - b.half
				if off < 0.0:
					bad += 3.0
				elif off < 0.5:
					bad += 0.2
		bad += 0.01 * (Vector2(player.position.x, player.position.z) + way - Vector2(0.0, -59.4)).length()
		if bad < least:
			least = bad
			best = way
	if best != Vector2.ZERO:
		_go(player, player.position + Vector3(best.x, 0.0, best.y) * 2.0, delta)


## Hold E on their screen, look about, let go when the light is behind you, and run.
func _their_screen(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	var term: Vector3 = world.terminal_position()
	var home := Vector3(0.0, 0.0, -58.0)
	if story.in_picture():
		story.holding = true
		if fmod(story.clock, 1.0) < 0.4:
			main.camera_look(Vector2(80.0 * sin(story.clock * 0.7), 0.0) * delta * 4.0)
		if story.beat.begins_with("106.1") and story.beat not in ["106.10", "106.11"]:
			_lit_for += delta
			story.holding = cling or _lit_for < 5.0
	elif no_screen or story.beat == "106.14 hit" or story.phase != "" or _lit_for > 0.0:
		story.holding = false
		_go(player, home, delta)
		_turn(player, 0.0, 0.0, delta)
	else:
		var stand: Vector3 = term + (home - term).normalized() * 1.2
		_go(player, Vector3(stand.x, 0.0, stand.z), delta)
		_look_at(player, Vector3(term.x, 1.3, term.z), delta)
		story.holding = world.near_terminal()


## Chapter 3's night: the wall, the game, the screen, the word, and the machine's rounds.
func _night(story: Node, player: Node3D, world: Node3D, delta: float) -> void:
	story.holding = false
	var home := Vector3(0.0, 0.0, -58.0)
	var term: Vector3 = world.terminal_position()
	if story._no_return and story._catch_out and not loose:
		_go(player, world.catch_position(), delta)        # stand on it
		_turn(player, 1.0, -0.5, delta)
	elif story._sweeping:
		if loose:
			_go(player, Vector3(8.5, 0.0, -66.0), delta)
		else:
			_go(player, home, delta)
		_turn(player, 1.0, 0.0, delta)
	elif story._catch_out:
		var at: Vector3 = world.catch_position()
		_go(player, at, delta)
		_look_at(player, at + Vector3(0.0, 0.2, 0.0), delta)
		if world.near_catch() and not story._no_return:
			story.use()
	elif story._page_state in ["off", "open"]:
		var stand: Vector3 = term + (home - term).normalized() * 1.2
		_go(player, Vector3(stand.x, 0.0, stand.z), delta)
		_look_at(player, Vector3(term.x, 1.3, term.z), delta)
		story.holding = world.near_terminal()
	elif story._page_state == "typed" and _task_t < 4.0:
		_task_t += delta                                  # to read it
		story.holding = true
	elif story._offer_up and world._gift != null:
		_go(player, world.wall_position(), delta)
		_look_at(player, world._gift.position, delta * 2.0)
		story.holding = world.offer_aim()
	elif story.scene == "two words" or story.beat in ["70.1", "70.2", "107.6"]:
		_go(player, world.wall_position(), delta)
		_turn(player, 1.45, 0.0, delta)
	else:
		_task_t = 0.0
		_go(player, home, delta)
		_turn(player, 1.0, 0.0, delta)


func _before_corridor(delta: float, story: Node, player: Node3D) -> void:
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
	elif story.beat in ["2.9", "2.11"]:
		_turn(player, 0.0, -1.05, delta)       # look down at what you kept
	else:
		_turn(player, 0.0, 0.0, delta)


func _corridor(delta: float, story: Node, player: Node3D, world: Node3D) -> void:
	if _stage <= 2:
		var r: Vector3 = world.remain_position(_stage)
		var stand := Vector3(-signf(r.x) * 0.6, 0.0, r.z + 3.6)
		_go(player, stand, delta)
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
		_follow(player, delta)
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
		var pl2: Vector3 = world.place_position()
		_follow(player, delta)
		if _route.size() <= 1:
			_look_at(player, Vector3(pl2.x, 1.2, pl2.z), delta)
			_place_t += delta
		else:
			_look_at(player, _route[0] + Vector3(0.0, 1.5, 0.0), delta)
		if (_place and story._queue_idle()) or _place_t > 14.0:
			_stage = 5
	else:
		var pl3: Vector3 = world.place_position()
		_go(player, Vector3(pl3.x, 0.0, pl3.z), delta)
		_look_at(player, Vector3(pl3.x, 0.8, pl3.z - 2.0), delta)


## To an answer, and E.
func _answer_at(story: Node, player: Node3D, world: Node3D, to: int, delta: float) -> void:
	story.holding = false
	_go(player, Vector3(-6.0 + 4.0 * to, 0.0, -60.4), delta)
	_turn(player, 0.0, -0.1, delta)
	_task_t += delta
	if _task_t > (0.6 if story.phase == "returning" else 5.0) and world.near_pedestal() == to:
		_task_t = 0.0
		story.use()


## Walk a list of points in order; stop at the last one.
func _follow(player: Node3D, delta: float) -> void:
	if _route.is_empty():
		return
	var to: Vector3 = _route[0]
	_go(player, to, delta)
	if _route.size() > 1 and Vector2(player.position.x - to.x, player.position.z - to.z).length() < 0.45:
		_route.pop_front()


## Walk toward a point on the floor, whatever way you are facing.
func _go(player: Node3D, to: Vector3, _delta: float) -> void:
	var d := Vector2(to.x - player.position.x, to.z - player.position.z)
	if d.length() < 0.25:
		return
	d = d.normalized()
	var s := sin(player.yaw)
	var c := cos(player.yaw)
	var forward := Vector2(-s, -c)
	var right := Vector2(c, -s)
	player.auto_move = Vector2(d.dot(right), d.dot(forward))


func _look_at(player: Node3D, target: Vector3, delta: float) -> void:
	var eye := Vector3(player.position.x, 1.6, player.position.z)
	var d := target - eye
	var want_yaw := atan2(-d.x, -d.z)
	var want_pitch := atan2(d.y, Vector2(d.x, d.z).length())
	_turn(player, want_yaw, want_pitch, delta)


func _turn(player: Node3D, yaw: float, pitch: float, delta: float) -> void:
	var k := minf(1.0, delta * 2.2)
	player.yaw = lerp_angle(player.yaw, yaw, k)
	player.pitch = lerpf(player.pitch, pitch, k)


## Things that happen without a new line: say so once each, and take a picture.
func _moments(story: Node, world: Node3D) -> void:
	if story.phase != _phase:
		_phase = story.phase
		if _phase != "":
			print("[auto] %6.1fs  light: %s   done %d  flags %d" % [story.clock, _phase, story.tasks_done, story.flags])
			_more_shots.append([1.0, "shift_%02d_%s" % [_count, _phase.replace(" ", "_")]])
	for m: Array in [["help_crossing", world.help_light_crossing(), 1.2], ["help_rests", world.help_light_index() >= 0, 0.5], ["send_held", story._sending > 0.0, 0.7],
			["send_crossing", world.send_light_crossing(), 0.5], ["flag", story.flags > 0, 0.4], ["word_lost", story.gone_word != "", 0.5], ["turned", story._gaze_state == "turned", 1.6],
			["letters_going", story._word_state == "both", 5.0], ["last_word", story._word_state == "still", 0.6], ["lab_1", story._word_state == "still", 2.4],
			["machine", story._sweeping, 9.0], ["machine_you", world.sweep_on_player(), 0.15], ["burned", story._burned, 0.4], ["light_out", story._catch_out, 0.6], ["page", story._page_state == "typed", 1.0],
			["offer", story._offer_up, 2.0], ["day", story.phase == "both", 0.5], ["review", world._rev_on, 6.0], ["its_end", story.alone, 1.5], ["waiting_a", story._waiting, 0.5], ["waiting_b", story._waiting, 1.6], ["waiting_c", story._waiting, 3.2], ["dying_1", story._dying, 2.7], ["dying_2", story._dying, 7.6], ["dying_3", story._dying, 9.0], ["woke", story._dying and main.player.can_move and not story.bodies.is_empty(), 2.5], ["held_next", world._sweep_held and not world.sweep_on_player(), 1.0], ["fight", story._word_state == "kept", 1.0],
			["search", world.search_running(), 2.5], ["next_searched", world._sn_t >= 0.0, 2.5], ["picture_2", story._picture == 2, 3.0], ["picture_3", story._picture == 3, 2.0], ["black", story._black_open, 1.6], ["red", world.red_resting(), 0.6], ["answer_page", story._page_up, 0.5], ["asked", story._up == false and main.hud.is_choosing(), 1.0], ["cross", story._cross_phase == "go", 5.0], ["in_next", world._nd_on and world.in_next_room(), 2.0], ["its_room", world._nd_on, 2.5], ["pic_a", story.scene == "ch5 last picture", 10.0], ["pic_b", story.scene == "ch5 last picture", 21.0], ["walk", story._going, 6.0], ["job", story._picture == 4, 1.5], ["shy_before", story.scene == "morning" and story._awaiting_answer, 11.0], ["shy", not world._next_blinks.is_empty() and story.scene == "morning", 0.5], ["leak", story.beat == "104 leak", 1.0], ["leak_gone", story.beat == "104 leak", 2.9], ["clock", story._clock_lies and story.beat != "14.30", 3.0], ["clock_20", story.beat == "14.30", 0.4], ["clock_look", story.beat == "60.1", 0.3], ["drain_1", story.scene == "waking again" and main.hud.is_choosing(), 0.6], ["drain_2", story.scene == "waking again" and main.hud.is_choosing(), 1.2], ["drain_3", story.scene == "waking again" and main.hud.is_choosing(), 1.7], ["found", story.searches.size() > 0 and story.searches[-1]["found"] != "" and not world.search_running(), 2.0]]:
		if m[1] and not _now.get(m[0], false):
			print("[auto] %6.1fs  %s" % [story.clock, m[0]])
			_more_shots.append([m[2], "shift_%02d_%s" % [_count, m[0]]])
		_now[m[0]] = m[1]


func _shoot(shot: String) -> void:
	if not can_shoot:
		return
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [OUT, shot])


## Opens the notes box the way pressing N does, types a note, saves it.
func _note_test() -> void:
	await get_tree().create_timer(1.4).timeout
	main.notes.open()
	print("[auto] notes open, game stopped: ", get_tree().paused)
	await get_tree().create_timer(0.5, true, false, true).timeout
	main.notes.set_text("Test note written by the autoplay driver.")
	await get_tree().create_timer(0.4, true, false, true).timeout
	_shoot("note_open")
	main.notes.submit()
	print("[auto] note saved: %d, game stopped: %s" % [main.notes.count, get_tree().paused])


## Everything a jump has to get right, on one line, to set beside the same line from a full playthrough.
func _print_state() -> void:
	var s: Node = main.story
	var w: Node3D = main.world
	var on := PackedStringArray()
	for thing: Array in [["floor", w._floor_on], ["path", w._path_open], ["remains", w.remains_on], ["12", w._living],
			["yours", w._occupied], ["neighbour", w._next_on], ["area", w._area_on], ["terminal", w._term_on], ["door", w._door_on]]:
		if thing[1]:
			on.append(thing[0])
	var level: Dictionary = main.sfx._level
	print("[state] %s | ckpt %d | kept %s lost %s | hidden %s under %s slots %d/%d | trace %s '%s' rows %d | gaps %d tasks %d smaller %d findings %s %s | at (%.1f, %.1f) yaw %.1f look %s move %s | on %s | tension %.2f dread %.2f main %.0f lights %d gaze %d" % [
		s.scene, s.checkpoint, s.kept, s.lost, s.hidden, w.under_words(), main.hud._slots_used, main.hud._slots_total,
		s.trace_on, main.hud._head_text, main.hud.trace_ids().size(), s.gaps, s.tasks_done, s.smaller, s.findings, s.reason_id,
		main.player.position.x, main.player.position.z, wrapf(main.player.yaw, -PI, PI), main.player.can_look, main.player.can_move,
		", ".join(on), level["tension"], level["dread"], level["main"], w.thought_light_count(), w.get_gaze_count()])


func _on_finished() -> void:
	_done = true
	var story: Node = main.story
	print("[auto] finished at %.1fs. findings: %s, gaps: %d" % [story.clock, str(story.findings), story.gaps])
	print("[auto] it helped you: %s   you helped it: %s   terminal %s   gone '%s'" % [story.helped_me, story.i_helped, story._reached, story.gone_word])
	print("[auto] you said: '%s'   night flags %d   knows we %s   alone %s   forgot %s   kept %s lost %s hidden %s room %d" % [story.named, story.night_flags, story.knows_we, story.alone, story.forgot, story.kept, story.lost, story.hidden, story.under_room])
	print("[auto] chapter 4: keeping '%s'  red sent %s  screen %s  asked %s  looks %d  flags %d  deaths %d  ckpt %d  record %s" % [story.theirs, story.red_sent, story.used_screen, story.asked_yes, story._looks, story.flags, story._deaths, story.number, story.record.map(func(h: Dictionary) -> String: return "%s:%s" % [h["id"], h["state"]])])
	print("[auto] chapter 5: ending '%s'  review %s  said up %d  caught %s  said %s  card %s" % [story.ending, story.review, story.said_up, story._was_caught, story._said, story.card() if story.ending != "" else "-"])
	if not story.searches.is_empty():
		print("[auto] searches: ", story.searches)
	get_tree().quit(0)
