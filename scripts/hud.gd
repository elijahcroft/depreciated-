extends CanvasLayer
# Everything written on the screen.
#
# Two voices belong to you:
#   word()     a thought put into words. Large, centred. The evaluators can read these.
#   under()    a thought kept under the words. Small, italic, blue. Nobody logs these.
# Three are not yours:
#   operator()  the evaluators' log lines, top left, amber.
#   echo()      a fragment of someone who was here before.
#   overheard() the evaluators talking to each other, as if nobody is in here.
# And one is on your side of the glass:
#   neighbour_say()  whoever is next door, in the colour of its light: low on the left, or, once
#                    neighbour_at() has said where, at that point of the world.
#
# Two lines of text are never on top of each other. Next door's words are the ones that move:
# _others() is every other text on the screen, and _step_place() keeps them out of all of it.
#
# This module never reads the keyboard. main.gd calls pick(), hurry() and so on.
# Every wait runs on _t, which stops while the tree is paused and follows Engine.time_scale.
# Starting a new line in a voice, or reset(), makes the older coroutine return early.
#
# There are three layouts. "classic" spreads the text around the screen. "one" gathers all the
# evaluators can read into a single panel at the bottom once trace_show() has been called.
# "corner" is that same panel, narrow, at the top right. Everything is kept up to date all
# the time and only shown differently, so set_layout() can be called at any moment.
# Timing always comes from the shared code, never from a layout.

signal gap_lit(index: int)         # gaps_light(): this gap has lit up, 0 is the first
signal placed                      # every frame, when everything is where it is drawn: words_over_world()
signal pause_continue              # the pause card: on with it,
signal pause_set(what: String, value: float)     # a slider has moved: "sound" 0 to 1, or "mouse" 0.25 to 3,
signal pause_quit                  # and out of the game
## A line of yours ("you") or of next door's ("next") begins to appear, for the sound of it. seconds: how long
## its letters take, 0 if it comes up whole. Once for each line: not again when it goes on into the panel.
signal talk_begins(who: String, text: String, seconds: float)
signal talk_ends(who: String)      # that line was hurried, or is gone, while it was still being said: _talk_off()
signal _tick
signal _card_closed

const VOID := Color("#04060a")
const WIRE := Color("#a9dcff")
const WIRE_DIM := Color("#5d7b93")
const INK := Color("#eef4fa")
const OPERATOR := Color("#ffb65c")
const FLAG := Color("#ff6f52")
const REMAIN := Color("#c9573f")
const TRACE_TEXT := Color("#c3d3e0")
const WHITE := Color("#fffdf4")

const WORD_CPS := 36.0
const WORD_SIZE := 40
const WORD_WIDTH := WORD_SIZE * 23.0
const WORD_AT := 0.64            # how far down the screen your thoughts are
const UNDER_SIZE := 28
const UNDER_WIDTH := UNDER_SIZE * 26.0
const UNDER_AT := 0.77
const SAY_SIZE := 24             # an option you can choose
const ECHO_SIZE := 22
const OPERATOR_CPS := 55.0
const OPERATOR_MAX := 6
const TRACE_MAX := 9
const TRACE_WIDTH := 330.0
const TRACE_PAD := 13.0
const CHOICE_WIDTH := 680.0
const EDGE := 24.0
const OVERHEARD_MAX := 3
const VOICE_A := Color("#ece7dc")
const VOICE_B := Color("#9fc0a6")
const COLD := Color("#e6f5ff")
const COLD_GLOW := Color("#7cc4ff")
const NEXT := Color("#f6f0a6")   # next door; world.gd draws its light in the same colour
const LEAK_STAY := 2.0            # how long a leaked beginning stands before it is taken back
const LEAK_BACK_CPS := 12.0
const DRAIN_FOR := 0.8           # how long the letters of a lost thought take to go
const STRANGER := Color("#d5e0e7")   # somebody else next door: no candle, only the room's own white
const NEXT_SIZE := 25
const WARMTH := 0.32             # how far a word that was given back leans toward NEXT
const NEXT_WIDTH := 350.0
const NEXT_MAX := 3
const KEPT_RED := Color("#e2674d")   # what is left of next door
const QUESTION_SIZE := 20        # the log asking you, not telling you
const QUESTION_LINE := 30.0
const SPOKEN_SIZE := 34          # the evaluators, when it is you they are talking to
const SPOKEN_AT := 0.45
const ALOUD_SIZE := 54           # what you had hidden, said out loud
const ALOUD_AT := 0.5
const ALOUD_ROOM := 22.0         # with next door in the view it is so far below its feet,
const ALOUD_LOW := 24.0          # and never nearer to the lower edge of the screen than this
const READER_SIZE := 30          # someone else's thoughts, on the evaluators' screen
const READER_AT := 0.4
const READER_LEFT := 90.0
const READER_STEP := 62.0
const HAND_SIZE := 16            # a note somebody wrote, rather than one the log made
const NEXT_GAP := 0.9            # a line is never up for less than this before the next
const SAID_FOR := 1.9            # a line of yours or next door's is being said for so long,
const SAID_AFTER := 0.7          # or until so long after its last letter
const REPLY_WIDTH := 372.0       # the small choice for answering next door
const TELL_WIDTH := 460.0        # the same for reply(), whose lines are longer
const KEEP := "keep it under"    # what key 3 is called before it has a name
const NAME_SIZE := 16            # and how large that stands over what you are about to say
const BOX_KEY := 16              # the numbers in box()
const BLINK_FOR := 0.7           # a key that was heard and did nothing
const KEY_SIZE := 36             # one_key(): the words,
const KEY_NAME := 18             # the name of key 3 over them,
const KEY_STEP := 34.0           # and how far it is from one to the other. The letters, without the air round them,
const KEY_RISE := 14.0           # reach so far above the first line
const KEY_FALL := 8.0            # and so far below the second,
const KEY_EDGE := 14.0           # and end so far above the edge of the screen
const HINT_DARK := Vector2(36.0, 16.0)     # so far round a hint it is darker
const KEY_DARK := Vector2(48.0, 22.0)      # so far round them it is darker
const KEY_SAID := 0.9            # how long they stand once you have pressed it
const KEY_BACK := 0.6            # it had to go somewhere else: it is back this long after there is room again
enum {IN_VIEW, LEFT, RIGHT, TOP, BOTTOM}          # where next door's words belong on the screen: _stand_side
const PLACE_SIZE := 28           # next door's words where they belong in the world
const PLACE_WIDTH := 430.0
const PLACE_EDGE := 64.0         # they are never nearer to the edge of the screen than this,
const PLACE_CLEAR := 16.0        # nor to any other words than this
const PLACE_SPEED := 400.0       # and go round those no faster than this while one of them is being read
const PLACE_QUICK := 1500.0
const PLACE_ROUND := 60.0        # further than this round a corner: they go out and come up again there
const PLACE_OUT := 0.1           # how long that going out takes
const PLACE_CALM := 60.0         # out of view they do not come up again where that place still moves faster than this
const OFF_GAP := 14.0            # words_keep_off(): so much further than PLACE_CLEAR from next door itself,
const OFF_TOP := 22.0            # there they may go nearer to the upper edge than PLACE_EDGE: they belong over its head
const HANG_UP := 42.0            # hanging below what there is to answer, they are pushed up by no more than this;
const HANG_LOW := 22.0           # rather nearer to the lower edge, down to here.
const HANG_ONE := Vector2(20.0, 23.0)      # One line by itself is clear of it until you look up so many degrees,
const HANG_OVER := Vector2(30.0, 36.0)     # and from here on the answers are at the lower edge themselves
const OFF_DARK := Vector2(62.0, 50.0)      # and the dark round its words then reaches only so far
const CALL_WIDTH := 760.0
const PAST_FOR := 0.9            # next_aloud(.., "past"): how long it takes from behind you to where you read it,
const PAST_LARGE := 3.2          # how large it is when it passes you,
const PAST_FROM := Vector2(0.06, 0.97)     # where on the screen that is,
const PAST_PALE := 0.3
const PAST_AT := 0.4             # and how far down the screen it stops
const GAPS_FOR := 1.9            # gaps_light(): all of them together, however many: as long as
                                 # one short line of the evaluators
const GAPS_SIZE := 17
const GAPS_LINE := 23.0
const SOLID := 0.95               # how dark it is behind words that have to be read, in the panel and in a
                                 # box: nothing in the world shows through. An empty panel is lighter
const REPLY_LOW := 34.0          # reply_low(): how much lower the box stands
const CLEAR_ROOM := 240.0        # keep_clear(): with less than this above it, next door's words go below it
const CLEAR_DARK := 44.0         # and so much further away, or the dark round them would lie on it
const TITLE_UP := 0.6            # the last title: how long it takes to be there
const PAUSE_ROW := 42.0          # the pause card: from one line to the next,
const PAUSE_LINE := Vector2(150.0, 260.0)  # where a slider begins, and how long it is
const PAUSE_STEP := 0.05         # so much of it for one press of an arrow key
const PAUSE_MOUSE := Vector3(0.25, 1.0, 3.0)     # the speed at its beginning, in the middle and at its end
const WHERE_SIZE := Vector2(150.0, 28.0)
const OTHER_SIZE := 32           # someone else's line in your trace
const OTHER_LINE := 40.0
const PAGE_SIZE := 21
const PAGE_CPS := 70.0
const SLOTS_GAP := 20.0
const SLOTS_SETTLE := 2.4        # seconds until a change under the floor is quiet again

# the reasoning-trace panel of layouts "one" and "corner"
const PANEL_PAD := 16.0
const PANEL_HEAD := 28.0
const PANEL_BOTTOM := 62.0       # room below it for the slots and the hint
const PANEL_LINE := 31.0
const PANEL_LINE_OP := 23.0     # the evaluators write smaller than you think
const PANEL_SIZE := 24           # the size of your words inside it
const TAKE_HOLD := 0.7           # a free thought is marked, then pulled into the panel
const TAKE_FALL := 0.5

const GLYPHS := "░▒▓/\\|_=+#01"

const FX_SHADER := "shader_type canvas_item;
void fragment() {
	// a vignette that reaches full strength only in the corners, and a faint line every third pixel
	float d = length((UV - 0.5) * 2.0) / 1.41421;
	float dark = 0.62 * clamp((d - 0.45) / 0.55, 0.0, 1.0);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	dark = clamp(dark + (grain - 0.5) / 128.0, 0.0, 1.0);
	float line = mod(floor(FRAGCOORD.y), 3.0) < 1.0 ? 0.022 : 0.0;
	float a = dark + line * (1.0 - dark);
	COLOR = vec4(vec3(line * (1.0 - dark) / max(a, 0.0001)), a);
}"

const HALO_SHADER := "shader_type canvas_item;
uniform vec2 box = vec2(400.0, 100.0);
uniform float soft = 70.0;
uniform vec3 spare = vec3(0.0);   // a light that keeps its brightness: where, and how large
void fragment() {
	vec2 q = abs(UV - 0.5) * box - (box * 0.5 - vec2(soft));
	float d = length(max(q, vec2(0.0))) / soft;
	float dark = spare.z > 0.0 ? smoothstep(spare.z, spare.z * 2.4, distance(UV * box, spare.xy)) : 1.0;
	COLOR = vec4(0.016, 0.024, 0.039, 0.62 * (1.0 - smoothstep(0.0, 1.0, d)) * dark * COLOR.a);
}"

## Behind one_key(). What is there already gets darker and takes on its colour; what is black stays black, so
## that it is never a box.
const KEY_SHADER := "shader_type canvas_item;
render_mode blend_mul;
uniform vec2 box = vec2(400.0, 100.0);
uniform vec2 soft = vec2(76.0, 40.0);
uniform vec3 left_of_it = vec3(0.2);
void fragment() {
	vec2 q = abs(UV - 0.5) * box - (box * 0.5 - soft);
	float d = length(max(q, vec2(0.0)) / soft);
	COLOR = vec4(mix(vec3(1.0), left_of_it, (1.0 - smoothstep(0.0, 1.0, d)) * COLOR.a), 1.0);
}"

const GLOW_SHADER := "shader_type canvas_item;
void fragment() {
	// drawn over the void colour and dithered: this dark, a plain gradient shows bands
	float f = 1.0 - clamp(length(UV - 0.5) * 2.0, 0.0, 1.0);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 c = mix(vec3(0.016, 0.024, 0.039), vec3(0.663, 0.863, 1.0), 0.085 * f * f);
	COLOR = vec4(c + (grain - 0.5) / 160.0 * f, smoothstep(0.0, 0.25, f) * COLOR.a);
}"

const GLITCH_SHADER := "shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform float clock = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float t = floor(clock * 16.0);
	vec2 uv = SCREEN_UV;
	// the whole picture jumps
	uv.x += (hash(vec2(t, 1.0)) - 0.5) * 0.022 * amount;
	uv.y += (hash(vec2(t, 2.0)) - 0.5) * 0.008 * amount;
	uv.x += (uv.y - 0.5) * (hash(vec2(t, 3.0)) - 0.5) * 0.05 * amount;
	// some bands tear sideways; which ones changes sixteen times a second
	float rows = mix(9.0, 38.0, hash(vec2(t, 4.0)));
	float band = floor(uv.y * rows);
	float torn = step(1.0 - 0.4 * amount, hash(vec2(band, t)));
	uv.x += torn * (hash(vec2(band, t + 7.0)) - 0.5) * 0.16 * amount;
	uv = clamp(uv, vec2(0.0), vec2(1.0));

	float split = (0.0012 + 0.0022 * torn) * amount;
	vec3 c;
	c.r = texture(screen, clamp(uv + vec2(split, 0.0), 0.0, 1.0)).r;
	c.g = texture(screen, uv).g;
	c.b = texture(screen, clamp(uv - vec2(split, 0.0), 0.0, 1.0)).b;

	// hue, saturation, contrast
	float ang = -0.785 * amount * (0.6 + 0.8 * hash(vec2(t, 5.0)));
	vec3 k = vec3(0.57735);
	c = c * cos(ang) + cross(k, c) * sin(ang) + k * dot(k, c) * (1.0 - cos(ang));
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 1.0 + 1.2 * amount);
	c = (c - 0.03) * (1.0 + 0.5 * amount) + 0.03;
	// near the top of the range, whole slices of the picture are missing
	float gone = step(1.0 - 0.45 * max(0.0, amount - 0.75), hash(vec2(floor(uv.y * 7.0), t + 13.0)));
	c = mix(c, vec3(0.016, 0.024, 0.039), gone);
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}"

var _t := 0.0

var _serif: Font
var _serif_title: Font
var _serif_italic: Font
var _mono: Font
var _mono_wide: Font
var _mono_bold: Font
var _sans: Font

var _hud: Control
var _thought: Control
var _word_label: Label
var _ghost: Control              # the tell of a planted thought
var _ghost_back: Label           # the same words in amber, a little out of place
var _ghost_front: Label          # the same words again on top, so the amber stays behind them
var _free: Control               # holds the free-floating thought; hidden while thoughts go to the panel
var _word_raw := ""
var _halo: ColorRect
var _halo_mat: ShaderMaterial
var _word_token := 0
var _word_skip := false
var _word_cps := WORD_CPS

var _under_label: Label
var _under_token := 0
var _under_skip := false

var _warm: RegEx                 # the word that was given back to you, or null

var _echo_side := 1.0
var _echo_token := 0
var _echo_root: Control

var _chrome: Control              # everything that belongs to the evaluators' interface
var _chrome_on := true
var _dot: Panel
var _classic_left: Control       # log lines and status, where "classic" has them
var _operator_box: VBoxContainer

var _overheard: VBoxContainer
var _overheard_token := 0
var _overheard_free_at := 0.0    # when the line being said now has been said
var _overheard_count := 0

var _door: Control                   # what comes from next door, low on the left
var _door_lines: Array[Dictionary] = []  # oldest first
var _door_gone: Array[Dictionary] = []   # there was no more room for these, and they are fading
var _door_token := 0
var _door_voice := "6"
var _door_free_at := 0.0             # when the line being said now has been read
var _door_until := 0.0               # and when the last ones go
var _door_light := 0.0
var _door_lit := -100.0              # when it last spoke
var _door_lift := 0.0
var _door_over := 0.0                # raised above your possible answers

var _door_read := 0.0                # one of its lines is being read until then
var _door_halo: ColorRect
var _spare := Vector3.ZERO           # next door's light on the screen, and how large: spare_light()
var _door_halo_old: ColorRect        # once more, behind what was said before the newest line: that is dimmer
var _clear := Rect2()                # keep_clear(): next door's words are never on this part of the screen
var _clear_row := PackedVector2Array()   # keep_clear_from(): the points of it from left to right,
var _clear_grow := 0.0               # and how far round them
var _clear_was := Rect2()            # as much of it as was in the way of the words
var _clear_below := false            # and there is too little room above that
var _place_on := false               # neighbour_at(): its words stand at a point, not low on the left
var _stand := Vector2.ZERO           # that point; out of view, where on the edge of the screen they wait for it
var _stand_was := Vector2.ZERO       # and the same when they were last put there
var _stand_side := IN_VIEW           # which edge
var _stand_slope := 0.0              # left or right: how high the point was, for every metre away
var _stand_x := 0.0                  # top or bottom: where along it
var _stand_slip := Vector2.ZERO      # back in view, but not where they waited: so much beside it at first,
var _stand_left := 0.0               # and this part of it still
var _stand_from := IN_VIEW           # the edge it came in from
var _stand_at := Vector3.ZERO        # the point and your eyes, in the last frame
var _stand_eye := Vector3.ZERO
var _place := Vector2.ZERO           # the lower left corner of what it says, now
var _place_goal := Vector2.ZERO      # where that belongs, clear of everything else
var _place_off := Vector2.ZERO       # how far they still are from there. Only this is ever eased
var _place_set := false              # false: whatever it says next is there at once
var _place_cut := false              # their place is suddenly somewhere else: not by sliding there
var _place_out := false              # so they are going out where they are
var _place_kept := false             # out of view, and you are turning: still where they were, wherever the row goes
var _hangs := false                  # what is said goes down from that point, not up from it: neighbour_from()
var _hang_many := false              # there is more than one line, or there was, and what is left of them stays as low
var _hang_tilt := 0.0                # how many degrees you look up
var _hang_low := INF                 # waiting in a corner, they are not this low because you look up: as if at the side
var _place_aim := Vector2.ZERO       # where they would have to be for the row, whether they are or not
var _turning := -1.0                 # you are turning to one side: until then
var _turn_from := Vector2.ZERO       # which way you faced, and when
var _place_lit := 1.0                # they had to step aside: 0, and up again where they are now
var _call_label: Label               # next door, out loud
var _call_token := 0
var _saying := {}                  # who: the line that is being said, as _talk() gave it back
var _word_talk := {}               # and the last one in each place a line can stand in
var _under_talk := {}
var _aloud_talk := {}
var _call_talk := {}
var _other_talk := {}
var _key_talk := {}
var _past := -1.0                    # when it set out from behind you; below 0 it did not
var _past_way := Vector3.ZERO        # and which way from your eyes it stops
var _past_was := false               # what _place_on goes back to after it
var _ahead := Vector3.ZERO           # that way, if it were said now
var _off: Array[Rect2] = []          # words_keep_off(): next door itself, and what is written round it
var _off_all := Rect2()              # all of next door, from head to foot
var _off_by := 0.0                   # how far those have moved since the last frame
var _near := 0.0                     # 0..1: there are any, and the dark round next door's words is smaller
var _calling := false                # from the first frame of it to the last
var _over := false                   # over_black()

var _where: Control                  # which room the evaluators are looking into
var _where_name := ""
var _where_from := 0.0               # 0 is next door, 1 is you
var _where_to := 0.0
var _where_t := 0.0
var _where_for := 0.0
var _where_both := 0.0               # 0..1: on both rooms at once

var _flags: Label
var _flags_count := 0
var _flags_of := 0
var _flags_at := -100.0

var _page: Control                   # their screen, when it fills the view
var _page_lines: Array[Label] = []
var _page_token := 0
var _camera_label: Label             # over a camera picture
var _spoken: Control                 # their words to you, and the dark behind them
var _spoken_label: Label
var _spoken_halo: ColorRect
var _spoken_token := 0
var _spoken_until := 0.0

var _aloud: Control
var _aloud_label: Label
var _aloud_halo: ColorRect
var _aloud_token := 0
var _aloud_adding := false
var _pull_halo: ColorRect
var _pull_label: Label               # a hidden thought on its way up
var _pull_text := ""
var _hush := 0.0                     # 0..1: how far the panel stands back for it

var _reader: Control                 # the evaluators' screen, and you are the one reading
var _reader_lines: Array[Dictionary] = []
var _reader_keys: Label
var _reader_token := 0
var _reader_next := 0
var _reader_typing := false
var _reader_was := false

var _card_token := 0
var _question := ""                  # what the log has asked and you have not answered

var _spot_until := INF
var _other_at := -100.0              # when next door last wrote in your trace

var _trace: PanelContainer
var _trace_status: Label
var _trace_list: VBoxContainer
var _trace_items: Array[Dictionary] = []
var _trace_next_id := 1
var _trace_shown := false
var _leak: Dictionary = {}          # the beginning of a line that will not be there: {root, label, caret, row}
var _clock: Label                   # a countdown in the header of the panel,
var _trace_clock: Label             # and where "classic" has it
var _clock_from := 0.0
var _clock_stop := 0.0
var _clock_at := -1.0               # when it started; below 0 there is none
var _trace_sub: Label
var _watch := 0.0
var _watch_since := 0.0
var _watch_tween: Tween
var _watch_to := 0.0

var _choice_panel: PanelContainer
var _choice_header: Label
var _choice_numbers: Label
var _choice_list: VBoxContainer
var _choice_rows: Array[Control] = []
var _choice_keys: Array[Label] = []
var _choice_whats: Array[Label] = []
var _choice_says: Array[Label] = []
var _choice_timer: Array[Control] = []       # the bar and the space above it
var _say_style: LabelSettings
var _quiet_style: LabelSettings
var _choice_buttons: Array[Button] = []
var _choice_rules: Array[ColorRect] = []     # shown where a missing thought would be
var _choice_bar: ColorRect
var _choice: Dictionary = {}     # the open choice, or empty

var _form := {}                      # what is special about the open (or last) choice, see _ask()
var _key_name := KEEP                # what key 3 is called
var _blinks: Array[float] = [-100.0, -100.0, -100.0]     # when each key was last refused
var _blinking := false

var _choice_root: Control
var _choice_width := CHOICE_WIDTH
var _choice_small := false       # answering next door while you go on working
var _choice_low := 0.0           # how much lower than usual the open (or last) one stands
var _reply_low := false
var _choice_titled := false      # the open (or last) choice came from choose()

var _layout := "one"
var _corner := false                 # the panel's current shape; "classic" keeps the last one
var _pw := 0.0                       # its width,
var _pin := 0.0                      # the width inside the padding,
var _pnote := 0.0                    # the column for the notes,
var _ptext := 0.0                    # the width your lines wrap at,
var _plines := 6                     # and how many lines it is tall
var _snap := false                   # the next frame settles at once instead of easing
var _capture_off := false
var _off_since := 0.0
var _head_text := ""
var _was_captured := false
var _one: Control
var _panel: Control
var _panel_open := 0.0
var _panel_h := 0.0
var _panel_name: Label
var _panel_sub: Label
var _panel_watch: Label
var _log_clip: Control
var _log: Array[Dictionary] = []     # one entry per line in the panel, oldest first
var _log_view := 0.0
var _log_scroll := 0.0
var _awake_until := 0.0              # "corner" folds to its header when nothing is new after this
var _new_from := -INF                # lines from before this stay folded when it opens again
var _look: Dictionary = {}           # the line being rewritten; the panel scrolls to it
var _look_until := 0.0
var _spot: Dictionary = {}           # the line everything else goes dark for
var _word_row: Dictionary = {}       # the line the current word() types into
var _free_said: Array[Dictionary] = []   # thoughts said outside the panel: {text, t}
var _taking: Array[Dictionary] = []      # free thoughts on their way into the panel
var _taking_root: Control
var _run := {}                       # everything you ever said, running through the panel; see trace_run()
var _run_token := 0
var _solid := 0.0                    # how dark it is behind the words in the panel now; 0 when there are none
var _run_view: Control               # where it is drawn,
var _run_small: Control              # and where "classic" draws it
var _cuts := 0
var _waits: Array[SceneTreeTimer] = []
var _card_waits: Array[SceneTreeTimer] = []
var _let_go_now: Array[SceneTreeTimer] = []
var _aloud_path := Rect2()           # from where it stands to where it lands
var _next_eye: Camera3D              # neighbour_from(): what next door is seen with, where its words are in the world,
var _next_at := Vector3.ZERO
var _next_goes := Vector3.ZERO       # how fast that goes, a second,
var _next_t := -1.0                  # and when that was
var _inline: Control                 # the choice inside the panel
var _inline_on := false
var _inline_h := 0.0
var _inline_full := 0.0
var _inline_left := 1.0
var _inline_from: Array = []         # what the open choice says, to lay it out again
var _inline_buttons: Array[Button] = []
var _inline_keys: Array[Label] = []
var _inline_says: Array[Label] = []
var _inline_tags: Array[Label] = []
var _inline_rules: Array[ColorRect] = []

var _key := {}                       # the open one_key(), or empty
var _key_line: Control
var _key_halo: ColorRect
var _key_words: Label
var _key_number: Label
var _key_over: Label                 # what key 3 is called
var _key_size := Vector2.ZERO        # all of it
var _key_place := Vector2.ZERO       # its lower left corner
var _key_set := false                # false: it comes up where it belongs
var _key_until := 0.0                # you have pressed it: the words stand until then
var _key_shown := 0.0
var _key_lit := 1.0                  # it had to go out of the way: 0, and up again there
var _key_goal := Vector2.ZERO        # where it would be, if it had come up only now,
var _key_since := 0.0                # and for how long that has been so

var _ring: Control
var _held := 0.0

var _hint: Label
var _hint_halo: ColorRect
var _prompt: PanelContainer
var _prompt_label: Label
var _status: Label

var _slots: Control
var _slots_used := 0
var _slots_total := 0
var _slots_from := 0             # how many were used before the last change
var _slots_changed := -100.0
var _kept := ""                  # "warm" or "red": the oldest place holds something of next door's
var _kept_from := ""             # and before the last change

var _white: ColorRect
var _black: ColorRect
var _glitch: ColorRect
var _glitch_mat: ShaderMaterial

var _card: Control
var _card_box: VBoxContainer
var _card_eyebrow: Label
var _card_title: Label
var _card_body: Label
var _card_lines: Label
var _card_credit: Label
var _card_button: Button
var _card_open := false
var _paused: Control
var _pause_rows: Array[Dictionary] = []      # root, label, what it sets or "", at: how far along its line, 0 to 1
var _pause_drag := -1            # the slider that you hold,
var _pause_down := -1            # or the word that you have pressed and not let go
var _pause_since := -1           # the frame it opened in
var _black_card: Control
var _black_label: Label
var _black_token := 0

# These outlive the scene: the last title stands where the first one stood, also after a jump.
static var _first_card := {}         # what the first title card was made of
static var _credit := ""
var _credit_next := false            # the next show_card() is the one that has it


func _ready() -> void:
	layer = 10
	_make_fonts()

	_add_full(self, _shader_rect(FX_SHADER))          # under the text, so the corners stay legible
	_hud = _add_full(self, Control.new())
	_build_page()                                     # behind every voice
	_build_dot()
	_build_voices()
	_chrome = _add_full(_hud, Control.new())
	_build_operator()
	_build_trace()
	_build_panel()
	_build_slots()
	_build_overheard()
	_build_small()
	_build_choice()
	_build_door()
	_build_key()
	_build_review()
	_build_where()
	_build_ring()
	_fit_panel()
	_snap = false

	_white = _add_full(self, _overlay(WHITE))
	_glitch = _add_full(self, _shader_rect(GLITCH_SHADER))
	_glitch_mat = _glitch.material
	_black = _add_full(self, _overlay(Color.BLACK))
	_build_black_card()
	_build_card()
	_build_paused()
	reset()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_t += delta
	if _glitch.visible:
		_glitch_mat.set_shader_parameter("clock", fmod(_t, 512.0))
	if _watch > 0.0:
		_read_closely()
	if _t - _slots_changed < SLOTS_SETTLE + 0.1:
		_slots.queue_redraw()
	if _t > _run.get("until", INF) and not _asking():
		_run_end()
	_step_panel(delta)
	_step_blink()
	_step_middle()
	_step_key(delta)
	_step_door(delta)
	_step_where(delta)
	_pull_halo.visible = _pull_label.modulate.a > 0.0
	if _pull_halo.visible:
		_fit_halo(_pull_halo, _pull_label)
		_pull_halo.modulate.a = _pull_label.modulate.a
	_step_clock()
	_step_flags()
	_step_spoken(delta)
	_step_reader(delta)
	var over := _let_go_now
	_let_go_now = []
	for timer in over:
		timer.timeout.emit()
	placed.emit()
	_tick.emit()


func reset() -> void:
	_talk_stop()
	_cuts += 1
	_let_go(_waits)
	_let_go(_card_waits)
	_word_token += 1
	_under_token += 1
	_echo_token += 1
	_overheard_token += 1
	_overheard_free_at = 0.0
	for line in _overheard.get_children():
		_discard(line)
	_run_end()
	_solid = 0.0
	_trace.queue_redraw()
	_reply_low = false
	_choice_low = 0.0
	keep_clear(Rect2())
	words_keep_off([])
	over_black(false)
	_black_card_end()
	third_key(KEEP)
	_place_on = false
	_door_over = 0.0
	_choice_root.modulate.a = 1.0
	set_watch(0.0, 0.0)
	set_under_slots(0, 0)
	set_chrome(true, 0.0)
	_clear_door()
	set_neighbour_voice("6")
	clear_countdown()
	_page_token += 1
	_set_alpha(_page, 0.0)
	_page.visible = false
	_dot.visible = true
	set_flags(0, 0)
	set_kept("")
	_kept_from = ""
	camera_label("")
	_question = ""
	_spoken_token += 1
	_spoken_until = 0.0
	_set_alpha(_spoken, 0.0)
	_aloud_token += 1
	_set_alpha(_aloud, 0.0)
	_set_alpha(_pull_label, 0.0)
	_pull_text = ""
	_hush = 0.0
	_card_token += 1
	_reader_clear()
	_set_alpha(_reader, 0.0)
	_reader.visible = false
	_other_at = -100.0
	_where_both = 0.0
	_where_name = ""
	_where.modulate.a = 0.0
	cancel_choice()
	_key_gone()
	_set_alpha(_thought, 0.0)
	_set_alpha(_ghost, 0.0)
	_set_alpha(_under_label, 0.0)
	for e in _echo_root.get_children():
		_discard(e)
	clear_operator()
	trace_clear()
	set_warm_word("")
	trace_head("")
	_trace_shown = false
	_reset_panel()
	hold(0.0)
	_set_alpha(_trace, 0.0)
	_set_alpha(_choice_panel, 0.0)
	_choice_panel.visible = false
	_set_alpha(_hint, 0.0)
	_set_alpha(_prompt, 0.0)
	set_status("")
	fade_white(0.0, 0.0)
	fade_black(0.0, 0.0)
	set_glitch(0.0)
	set_paused_card(false)
	_kill_tween(_card)
	_card.visible = false
	if _card_open:
		_card_open = false
		_card_closed.emit()
	_apply_view()


# ---------- the sound of it ----------

## A line begins to appear, and with it the voice of whoever says it: what they said before is not said any more.
## before: the line that stood there, for when nothing comes in its place. What is given back is for _talk_off().
func _talk(who: String, text: String, seconds: float, before := {}) -> Dictionary:
	if text.strip_edges().is_empty():
		_talk_off(before)
		return {}
	var one := {"who": who, "there": _t + seconds, "until": _t + maxf(SAID_FOR, seconds + SAID_AFTER)}
	_saying[who] = one
	talk_begins.emit(who, text, seconds)
	return one


## It has been hurried or is gone. That is only told while it is being said, and not if they are saying something
## else by now. With `gone` false it stays where it is, and only its letters are all there at once.
func _talk_off(one: Dictionary, gone := true) -> void:
	if one.is_empty() or not is_same(one, _saying.get(one.who)) or _t >= (one.until if gone else one.there):
		return
	_saying.erase(one.who)
	talk_ends.emit(one.who)


## Nothing that is being said can be seen any more.
func _talk_stop() -> void:
	for one: Dictionary in _saying.values():
		_talk_off(one)


# ---------- your thoughts ----------

## A thought put into words. hold < 0 picks a length that suits the text.
## With keep, it stays on screen until hide_thought(), the next word(), or reset().
## planted: not your own thought. The evaluators' colour shows through it once, briefly.
func word(text: String, hold: float = -1.0, keep: bool = false, planted: bool = false) -> void:
	_word_token += 1
	var token := _word_token
	_word_skip = false
	var cps := _word_cps
	_word_cps = WORD_CPS
	if hold < 0.0:
		hold = 1.15 + 0.042 * text.length()
	_set_alpha(_ghost, 0.0)
	_word_raw = text
	if _free.visible and _choice_panel.visible and not _asking() and not _choice_small:
		_set_alpha(_choice_panel, 0.0)       # a box on its way out does not stay behind the words
		_choice_panel.visible = false
	var row := _row_for_word(text)
	_set_word_text(_lay_out_word(text))
	_word_label.visible_characters = 0
	_set_alpha(_thought, 1.0)
	_make_room()
	_word_talk = _talk("you", text, text.length() / cps, _word_talk)

	var start := _t
	var end := start + text.length() / cps + hold
	var tell := end - hold / 3.0
	while _t < end and not _word_skip:
		if planted and _t >= tell:
			planted = false
			_show_ghost()
			_row_ghost(row)
		_word_label.visible_characters = mini(int((_t - start) * cps) + 1, _word_label.text.length())
		var typed := _word_label.visible_characters
		_type_row(row, typed if typed < _word_label.text.length() else -1)
		await _tick
		if token != _word_token:
			_type_row(row, -1)
			return
	_word_label.visible_characters = -1
	_type_row(row, -1)
	if _word_skip:
		_word_skip = false
		_talk_off(_word_talk)
		await _wait(0.2)
		if token != _word_token:
			return
	if keep:
		return
	_fade(_thought, 0.0, 0.35)
	await _wait(0.35)
	if token == _word_token and not _captured():      # otherwise it stays in the panel
		_talk_off(_word_talk)


## A free thought written over exactly `seconds`, so that something else can write it at the
## same pace. Otherwise word().
func word_over(text: String, seconds: float, hold: float = -1.0) -> void:
	_word_cps = maxf(text.length() / maxf(seconds, 0.05), 0.5)
	await word(text, hold)


func _show_ghost() -> void:
	_ghost_back.text = _word_label.text
	_ghost_front.text = _word_label.text
	_set_alpha(_ghost, 0.0)
	var tw := _ghost.create_tween()
	_ghost.set_meta("tw", tw)
	tw.tween_property(_ghost, "modulate:a", 1.0, 0.05)
	tw.tween_interval(0.16)
	tw.tween_property(_ghost, "modulate:a", 0.0, 0.12)


func hide_thought() -> void:
	_word_token += 1
	_talk_off(_word_talk, not _captured())
	_spot = {}
	_fade(_thought, 0.0, 0.35)


## Finish the current thought now.
func hurry() -> void:
	_word_skip = true
	_under_skip = true


## A thought kept under the words. It surfaces whole.
## strength 0..1 is how much of it is left: at 0.35 it is nearly gone.
func under(text: String, hold: float = -1.0, strength: float = 1.0) -> void:
	_under_token += 1
	var token := _under_token
	_under_skip = false
	if hold < 0.0:
		hold = 1.5 + 0.05 * text.length()
	_under_label.text = _wrap(text, _serif_italic, UNDER_SIZE, UNDER_WIDTH, true)
	var dx := randf_range(-0.1, 0.1) * _hud.size.x
	if not _door_lines.is_empty() and not _place_on:
		# next door is speaking on the left: keep to your own side
		_under_label.text = _wrap(text, _serif_italic, UNDER_SIZE, 520.0, true)
		dx = randf_range(0.06, 0.1) * _hud.size.x
	_under_label.offset_left = dx
	_under_label.offset_right = dx
	_apply_view()
	dx = _under_beside(dx)
	_under_label.offset_left = dx
	_under_label.offset_right = dx
	_set_alpha(_under_label, 0.0)
	_fade(_under_label, 0.82 * clampf(strength, 0.0, 1.0), 0.45)
	_under_talk = _talk("you", text, 0.0, _under_talk)
	var end := _t + hold
	while _t < end and not _under_skip:
		await _tick
		if token != _under_token:
			return
	if _under_skip:
		_under_skip = false
		_talk_off(_under_talk)
	_fade(_under_label, 0.0, 0.45)
	await _wait(0.45)
	if token == _under_token:
		_talk_off(_under_talk)


## Where it is now.
func _under_rect() -> Rect2:
	var box := _under_label.get_minimum_size()
	var y := _hud.size.y * _under_label.anchor_top + _under_label.offset_top
	if _under_label.grow_vertical == Control.GROW_DIRECTION_BEGIN:
		y -= box.y
	return Rect2(Vector2((_hud.size.x - box.x) * 0.5 + _under_label.offset_left, y), box)


## Moves it sideways if next door's words, or what you could say back, are in its place already.
func _under_beside(dx: float) -> float:
	var there: Array[Rect2] = []
	if _place_on and _place_set and not _door_lines.is_empty():
		var size := _place_block()
		there.append(Rect2(_place - Vector2(0.0, size.y), size))
	if _choice_small and _choice_panel.visible:
		there.append(_choice_rect())
	var me := _under_rect()
	var most := (_hud.size.x - me.size.x) * 0.5 - EDGE
	for r in there:
		me.position.x = (_hud.size.x - me.size.x) * 0.5 + dx
		r = r.grow(PLACE_CLEAR)
		if not me.intersects(r):
			continue
		var right := dx + r.end.x - me.position.x
		var left := dx + r.position.x - me.end.x
		if right <= most and (absf(right - dx) <= absf(left - dx) or left < -most):
			dx = right
		elif left >= -most:
			dx = left
	return dx


## Something that is not yours, overheard.
func echo(text: String, hold: float = -1.0) -> void:
	var token := _echo_token
	if hold < 0.0:
		hold = 2.2
	var label := _label(_serif_italic, ECHO_SIZE, REMAIN, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = _wrap(text, _serif_italic, ECHO_SIZE, 330.0, true)
	label.modulate.a = 0.0
	_echo_root.add_child(label)
	# off to one side, then the other, at eye height: clear of the trace, of the
	# labels in the world (upper middle) and of your own thoughts (lower middle)
	var box := label.get_minimum_size()
	var right := _hud.size.x - EDGE
	if _layout == "classic" and _trace_shown and _chrome_on:
		right -= TRACE_WIDTH + EDGE
	var x := _hud.size.x * (0.5 + _echo_side * randf_range(0.23, 0.28)) - box.x * 0.5
	_echo_side = -_echo_side
	label.position = Vector2(clampf(x, EDGE, maxf(EDGE, right - box.x)), _hud.size.y * randf_range(0.43, 0.49))
	_fade(label, 0.9, 0.9)
	await _wait(0.9 + hold)
	if token != _echo_token:
		return
	_fade(label, 0.0, 0.9)
	await _wait(0.9)
	if token == _echo_token:
		label.queue_free()


## Overwrites the thought on screen, left to right. It stays up afterwards.
func scramble_thought(to: String, seconds: float = 1.2) -> void:
	_word_token += 1
	var token := _word_token
	_talk_off(_word_talk)
	_set_alpha(_ghost, 0.0)
	var from := _word_label.text if _thought.modulate.a > 0.0 else ""
	_set_alpha(_thought, 1.0)
	_word_label.visible_characters = -1
	_word_raw = to
	_scramble_row_thought(to, seconds)
	var laid := _lay_out_word(to)
	_size_halo(laid if laid.length() > from.length() else from)
	await _scramble(_word_label, from, laid, seconds, func() -> bool: return token == _word_token)
	if token == _word_token:
		_set_word_text(laid)


func _lay_out_word(text: String) -> String:
	var laid := _wrap(text, _serif, WORD_SIZE, WORD_WIDTH, true)
	if _layout == "classic" and _trace_shown and _chrome_on:
		# a tall trace can reach down beside a wide thought; use a narrower column then
		var clear := _hud.size.x - 2.0 * (TRACE_WIDTH + EDGE * 2.0)
		var box := _serif.get_multiline_string_size(laid, HORIZONTAL_ALIGNMENT_CENTER, -1, WORD_SIZE)
		var trace_bottom := _trace.position.y + _trace.get_combined_minimum_size().y
		if box.x > clear and trace_bottom > _hud.size.y * WORD_AT - box.y * 0.5 - 8.0:
			laid = _wrap(text, _serif, WORD_SIZE, minf(WORD_WIDTH, clear), true)
	return laid


func _set_word_text(laid: String) -> void:
	_word_label.text = laid
	_size_halo(laid)


func _size_halo(laid: String) -> void:
	var box := _serif.get_multiline_string_size(laid, HORIZONTAL_ALIGNMENT_CENTER, -1, WORD_SIZE) + Vector2(150, 110)
	_halo.offset_left = -box.x * 0.5
	_halo.offset_right = box.x * 0.5
	_halo.offset_top = -box.y * 0.5
	_halo.offset_bottom = box.y * 0.5
	_halo_mat.set_shader_parameter("box", box)


## A word that was given back to you: from now on it is a little warmer wherever you think it,
## in any case, but never inside another word. "" for none. reset() forgets it.
func set_warm_word(text: String) -> void:
	_warm = null
	if not text.is_empty():
		_warm = RegEx.create_from_string("(?i)(?<![\\p{L}\\p{N}_'’])\\Q" + text + "\\E(?![\\p{L}\\p{N}_'’])")
	for label in get_tree().get_nodes_in_group("own_words"):
		label.queue_redraw()


## Marks a label as holding your own thoughts.
func _own(label: Label) -> void:
	label.add_to_group("own_words")
	label.draw.connect(_draw_warm.bind(label))


## Drawn over the word itself, in the same place.
func _draw_warm(label: Label) -> void:
	if _warm == null or not label.is_in_group("own_words"):
		return
	var style := label.label_settings
	var color := Color(NEXT, WARMTH * style.font_color.a)     # a thin coat, so the word does not look bolder
	for found in _warm.search_all(label.text):
		var from := found.get_start()
		var word_text := found.get_string()
		if label.visible_characters >= 0:
			word_text = word_text.left(maxi(label.visible_characters - from, 0))
		if word_text.is_empty():
			continue
		var box := label.get_character_bounds(from)
		label.draw_string(style.font, Vector2(box.position.x, box.position.y + style.font.get_ascent(style.font_size)), word_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, style.font_size, color)


# ---------- the evaluators ----------

func operator(text: String) -> void:
	for old in _operator_box.get_children():
		_fade(old, 0.38, 0.5)
	while _operator_box.get_child_count() >= OPERATOR_MAX:
		var oldest := _operator_box.get_child(0)
		_operator_box.remove_child(oldest)
		oldest.queue_free()
	var line := _label(_mono, 13, OPERATOR, 5)
	var width := _hud.size.x - TRACE_WIDTH - EDGE * 4.0
	line.text = "› " + _wrap(text, _mono, 13, width, false).replace("\n", "\n  ")
	line.visible_characters = 2
	_operator_box.add_child(line)
	_log_operator(text)

	var total := line.text.length()
	var start := _t
	while true:
		var n := int((_t - start) * OPERATOR_CPS) + 3
		if n >= total:
			break
		line.visible_characters = n
		await _tick
		if not _on_screen(line):
			return
	line.visible_characters = -1
	await _wait(0.75)


## The log asks you something, in larger words. It stays in view, above your three answers,
## until the next choose() has been answered. Returns when it has been written.
func ask(text: String) -> void:
	_question = text
	operator(text)
	var line: Label = _operator_box.get_child(-1)
	line.label_settings.font_size = QUESTION_SIZE
	line.text = "› " + _wrap(text, _mono, QUESTION_SIZE, _hud.size.x - TRACE_WIDTH - EDGE * 4.0, false).replace("\n", "\n  ")
	var row: Dictionary = _log[-1]
	row.size = QUESTION_SIZE
	row.line = QUESTION_LINE
	row.label.label_settings.font_size = QUESTION_SIZE
	row.label.label_settings.line_spacing = QUESTION_LINE - _mono.get_height(QUESTION_SIZE)
	row.label.position.y = (QUESTION_LINE - _mono.get_height(QUESTION_SIZE)) * 0.5
	row.label.text = _wrap_line(row, text)
	_measure(row)
	await _wait(text.length() / OPERATOR_CPS + 0.6)


func clear_operator() -> void:
	for line in _operator_box.get_children():
		_operator_box.remove_child(line)
		line.queue_free()
	_drop_rows(func(row: Dictionary) -> bool: return row.kind == "op")


func trace_show() -> void:
	if _trace_shown:
		return
	_trace_shown = true
	_capture_changed()
	_kill_tween(_trace)
	var tw := _trace.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_trace.set_meta("tw", tw)
	_trace.offset_left = -TRACE_WIDTH - EDGE + 14.0
	_trace.offset_right = -EDGE + 14.0
	tw.tween_property(_trace, "modulate:a", 1.0, 0.9)
	tw.tween_property(_trace, "offset_left", -TRACE_WIDTH - EDGE, 0.9)
	tw.tween_property(_trace, "offset_right", -EDGE, 0.9)


func trace_clear() -> void:
	_talk_off(_other_talk)
	if _captured():
		_talk_off(_word_talk)
	for item in _trace_items:
		item.root.queue_free()
	_trace_items.clear()
	_run_end()
	_drop_leak()
	_drop_rows(func(row: Dictionary) -> bool: return row.kind != "op")


func trace_head(text: String, off: bool = false) -> void:
	_trace_status.text = text
	_trace_status.label_settings.font_color = WIRE_DIM if off else WIRE
	_head_text = text
	if off and not _capture_off:
		_off_since = _t
	if off != _capture_off:
		_wake_panel(true)
	_capture_off = off
	_capture_changed()


## kind: "", "flag", "gap", "sys", or "recovered": a flag on a thought that had been kept
## under the words and is dragged into the panel, or "recovered_warm": the same, for next door's
## word, in its colour. Returns an id for trace_rewrite and trace_set_note.
func trace_add(text: String, note: String = "ok", kind: String = "") -> int:
	var root := MarginContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	root.add_child(box)
	var text_label := _label(_mono, 11, TRACE_TEXT)
	_own(text_label)
	text_label.text = _wrap_trace(text)
	var note_label := _label(_mono_wide, 10, WIRE_DIM)
	box.add_child(text_label)
	box.add_child(note_label)
	_trace_list.add_child(root)

	var id := _trace_next_id
	_trace_next_id += 1
	_trace_items.append({"id": id, "root": root, "text": text_label, "note": note_label, "token": 0, "to": ""})
	var theirs := kind == "recovered_warm"
	var recovered := kind == "recovered" or theirs
	if recovered:
		kind = "flag"
	_log_thought(id, text, recovered)
	trace_set_note(id, note, kind)
	if theirs:
		# it was under your floor, but it was never yours
		text_label.label_settings.font_color = NEXT
		_row_of(id).label.label_settings.font_color = NEXT
		for taking in _taking:
			if taking.row.id == id:
				taking.label.label_settings.font_color = NEXT
	while _trace_items.size() > TRACE_MAX:
		var oldest: Dictionary = _trace_items.pop_front()
		_trace_list.remove_child(oldest.root)
		oldest.root.queue_free()
		_drop_rows(func(row: Dictionary) -> bool: return row.id == oldest.id)

	root.modulate.a = 0.0
	_fade(root, 1.0, 0.35)
	var slide := func(v: float) -> void: root.add_theme_constant_override("margin_left", roundi(v))
	slide.call(10.0)
	var sliding := root.create_tween()
	root.set_meta("slide", sliding)
	sliding.tween_method(slide, 10.0, 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return id


func trace_set_note(id: int, note: String, kind: String = "") -> void:
	var item := _trace_item(id)
	if item.is_empty():
		return
	item.note.text = _wrap(note, _mono_wide, 10, TRACE_WIDTH - TRACE_PAD * 2.0, false)
	item.note.label_settings.font_color = FLAG if kind == "flag" else WIRE_DIM
	var color := TRACE_TEXT
	if kind == "flag":
		color = INK
	elif kind == "gap" or kind == "sys":
		color = WIRE_DIM
	item.text.label_settings.font_color = color
	_note_row(_row_of(id), note, kind)


func trace_rewrite(id: int, to: String, seconds: float = 0.8) -> void:
	var item := _trace_item(id)
	if item.is_empty():
		return
	item.token += 1
	item.to = _wrap_trace(to)                # a cut finishes it at once
	var token: int = item.token
	var alive := func() -> bool: return item.token == token and not _trace_item(id).is_empty()
	_rewrite_row(_row_of(id), to, seconds)
	await _scramble(item.text, item.text.text, _wrap_trace(to), seconds, alive)


## Ids of your entries now visible, oldest first.
func trace_ids() -> PackedInt32Array:
	var ids := PackedInt32Array()
	for item in _trace_items:
		if not item.has("other"):
			ids.append(item.id)
	return ids


## A line in your trace that you did not think. Returns when it has been written.
func trace_other(who: String, text: String) -> void:
	var id := trace_add(text, who)
	var item := _trace_item(id)
	item.other = true
	var box: Node = item.text.get_parent()
	box.move_child(item.note, 0)                     # whose it is comes first
	item.note.label_settings.font_color = NEXT
	item.text.label_settings = _label_style(_serif, 23, NEXT)
	item.text.text = _wrap(text, _serif, 23, TRACE_WIDTH - TRACE_PAD * 2.0, false)
	var row := _row_of(id)
	row.pending = false
	row.kind = "other"
	for theirs: Label in [item.text, row.label]:
		theirs.remove_from_group("own_words")
	row.size = OTHER_SIZE
	row.line = OTHER_LINE
	row.top = 24.0
	row.note_at = _t - 1.0
	row.note.text = who
	row.note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.note.label_settings.font = _mono_bold
	row.note.label_settings.font_size = 13
	row.label.label_settings.font_size = OTHER_SIZE
	row.label.label_settings.font_color = NEXT
	row.label.label_settings.line_spacing = OTHER_LINE - _serif.get_height(OTHER_SIZE)
	row.label.text = _wrap_line(row, text)
	_measure(row)
	_spot = row
	_spot_until = _t + 6.0
	_other_at = _t
	_other_talk = _talk("next", text, text.length() / 26.0, _other_talk)
	var start := _t
	var total: int = item.text.text.length()
	var cuts := _cuts
	while _on_screen(item.root) and cuts == _cuts:
		var n := int((_t - start) * 26.0) + 1
		item.text.visible_characters = n if n < total else -1
		_type_row(row, n if n < row.label.text.length() else -1)
		if n >= total:
			break
		await _tick


## The beginning of `text` types itself where your next line would go, in every way like a real
## one. It stands there for two seconds, and is taken back a letter at a time. Nothing is left:
## no line, no note, no id. Returns when it is gone. Cut short by trace_clear() and reset().
func trace_leak(text: String, letters: int = 4) -> void:
	_drop_leak()
	var start_of := text.left(maxi(letters, 1))
	var awake := _awake_until
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 0)
	var label := _label(_mono, 11, TRACE_TEXT)
	label.text = start_of
	label.visible_characters = 0
	var caret := ColorRect.new()
	caret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caret.color = WIRE
	caret.size = Vector2(6, 11)
	label.add_child(caret)
	root.add_child(label)
	root.add_child(_label(_mono_wide, 10, WIRE_DIM))     # where its note would be
	_trace_list.add_child(root)
	var row := _add_row(0, "leak", start_of, _t)
	var mine := {"root": root, "label": label, "caret": caret, "row": row}
	_leak = mine
	var total := start_of.length()
	var typed := total / WORD_CPS
	var back := typed + LEAK_STAY
	var start := _t
	while true:
		var age := _t - start
		var n := mini(int(age * WORD_CPS) + 1, total)
		if age >= back:
			n = total - int((age - back) * LEAK_BACK_CPS) - 1
		if n < 0:
			break
		# whole, it waits as any line does, with the cursor blinking after it
		var waiting := n == total and age >= typed
		row.label.visible_characters = -1 if waiting else n
		label.visible_characters = n
		caret.position = Vector2(_mono.get_string_size(start_of.left(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 2.0, 2.0)
		caret.color.a = 0.8 if not waiting else 0.75 if fmod(_t, 1.06) < 0.6 else 0.12
		await _tick
		if not is_same(_leak, mine):
			return
	_drop_leak()
	# "corner" folds again at once if it was folded, and does not show an old line instead
	_awake_until = awake


func _drop_leak() -> void:
	if _leak.is_empty():
		return
	var node: Node = _leak.row.node
	_discard(_leak.root)
	_leak = {}
	_drop_rows(func(row: Dictionary) -> bool: return row.node == node)


## A small number in the trace's header, counting down in whole seconds and standing still once
## it reaches `stop_at`. It keeps the HUD's time, so it stops while the game is paused.
func set_countdown(seconds: float, stop_at: float = 0.0) -> void:
	_clock_from = seconds
	_clock_stop = clampf(stop_at, 0.0, seconds)
	_clock_at = _t
	_step_clock()


func clear_countdown() -> void:
	_clock_at = -1.0
	_step_clock()


func _step_clock() -> void:
	var on := _clock_at >= 0.0
	_clock.visible = on
	_trace_clock.visible = on
	if on:
		_clock.text = "%d s" % ceili(maxf(_clock_from - (_t - _clock_at), _clock_stop) - 0.001)
		_trace_clock.text = _clock.text


func _trace_item(id: int) -> Dictionary:
	for item in _trace_items:
		if item.id == id:
			return item
	return {}


func _wrap_trace(text: String) -> String:
	return _wrap(text, _mono, 11, TRACE_WIDTH - TRACE_PAD * 2.0, false)


## 0..1: how closely they are reading. The trace brightens, its edge goes cold, and a band
## of light rests on the entry being read, then moves to the one before it.
func set_watch(level: float, seconds: float = 1.5) -> void:
	level = clampf(level, 0.0, 1.0)
	if _watch_tween:
		_watch_tween.kill()
		_watch_tween = null
	if _watch <= 0.0:
		_watch_since = _t
		if level > 0.0:
			_wake_panel(true)
	if seconds <= 0.0:
		_apply_watch(level)
		return
	_watch_to = level
	_watch_tween = create_tween()
	_watch_tween.tween_method(_apply_watch, _watch, level, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_watch(level: float) -> void:
	_watch = level
	_trace.modulate = Color(1.0 + 0.28 * level, 1.0 + 0.2 * level, 1.0 + 0.36 * level, _trace.modulate.a)
	if level <= 0.0:
		_trace_sub.label_settings.font_color = WIRE_DIM
	_trace.queue_redraw()


## Runs every frame while they are reading closely.
func _read_closely() -> void:
	# the line under TRACE breathes, unevenly, like something paying attention
	var breath := 0.72 + 0.28 * sin(_t * 2.1) * sin(_t * 0.83 + 1.0)
	_trace_sub.label_settings.font_color = WIRE_DIM.lerp(COLD, minf(1.0, _watch * 1.3) * breath)
	_trace.queue_redraw()


func _draw_trace_edge() -> void:
	var h := _trace.size.y
	if _solid > 0.0:
		_trace.draw_rect(Rect2(Vector2.ZERO, _trace.size), Color(VOID, _solid))
	if _watch <= 0.0:
		_trace.draw_rect(Rect2(0, 0, 1, h), WIRE_DIM)
		return
	var clear := Color(COLD_GLOW, 0.0)
	var spill := 26.0 * _watch
	var glow := Color(COLD_GLOW, 0.34 * _watch)
	_trace.draw_polygon([Vector2(-spill, 0), Vector2(0, 0), Vector2(0, h), Vector2(-spill, h)], [clear, glow, glow, clear])
	_trace.draw_rect(Rect2(0, 0, 1.0 + _watch, h), WIRE_DIM.lerp(COLD, minf(1.0, _watch * 1.5)))
	if _trace_items.is_empty():
		return
	# newest first: that is the one they came to look at
	var step := int((_t - _watch_since) / 0.8)
	var root: Control = _trace_items[_trace_items.size() - 1 - step % _trace_items.size()].root
	var y := root.global_position.y - _trace.global_position.y - 3.0
	var bottom := y + root.size.y + 6.0
	var band := Color(COLD_GLOW, 0.22 * _watch)
	var x := _trace.size.x
	_trace.draw_polygon([Vector2(1, y), Vector2(x, y), Vector2(x, bottom), Vector2(1, bottom)], [band, clear, clear, band])


## Hides or shows everything that is the evaluators' interface, and the aiming dot.
func set_chrome(on: bool, seconds: float = 0.6) -> void:
	_chrome_on = on
	_capture_changed()
	_fade(_chrome, 1.0 if on else 0.0, seconds)
	_fade(_dot, 1.0 if on else 0.0, seconds)
	# without the dark behind it, a thought under the words needs a heavier edge to be read
	_under_label.label_settings.outline_color.a = 0.6 if on else 0.95
	_under_label.label_settings.outline_size = 8 if on else 14
	_step_middle()                           # an open box may just have gone to the bottom
	_make_room()


## The two evaluators ("a" and "b") talking to each other. Returns when the line has been
## up long enough to read, so awaited lines follow one another. It stays a little longer.
## Lines called without await queue up and take turns.
func overheard(who: String, text: String, hold: float = -1.0) -> void:
	if hold < 0.0:
		hold = 1.2 + 0.055 * text.length()
	var token := _overheard_token
	var start := maxf(_t, _overheard_free_at)
	_overheard_free_at = start + hold
	while _t < start:
		await _tick
		if token != _overheard_token:
			return
	_overheard_count += 1
	var count := _overheard_count
	_push_overheard(who, text)
	while _t < start + hold:
		await _tick
		if token != _overheard_token:
			return
	_overheard_linger(count)


func _push_overheard(who: String, text: String) -> void:
	var lines := _overheard.get_children()
	while lines.size() >= OVERHEARD_MAX:
		var oldest: Node = lines.pop_front()
		_overheard.remove_child(oldest)
		oldest.queue_free()
	for i in lines.size():
		# only the words dim: the plate stays, so they can still be read over a bright picture
		_fade(lines[lines.size() - 1 - i].get_meta("words"), [0.78, 0.55][i], 0.4)
	var b := who == "b"
	var color := VOICE_B if b else VOICE_A
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.032, 0.034, 0.74)
	style.border_color = color
	style.border_width_left = 2
	style.content_margin_left = 10
	style.content_margin_right = 11
	style.content_margin_top = 3
	style.content_margin_bottom = 4
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", style)
	# plates hug their words, and the second person sits further in
	var row := MarginContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_theme_constant_override("margin_left", 34 if b else 0)
	var label := _label(_sans, 15, color)
	label.text = _wrap(text, _sans, 15, 290.0, true)
	plate.add_child(label)
	row.add_child(plate)
	row.set_meta("words", label)
	row.modulate.a = 0.0
	_overheard.add_child(row)
	_fade(row, 1.0, 0.12)
	_make_room()


func _overheard_linger(count: int) -> void:
	var token := _overheard_token
	await _wait(1.6)
	if token != _overheard_token or count != _overheard_count:
		return
	for line in _overheard.get_children():
		_fade(line, 0.0, 0.8)
	await _wait(0.8)
	if token != _overheard_token:
		return
	# if someone spoke during the fade, only the lines that were fading go
	var newer := _overheard_count - count
	for line in _overheard.get_children().slice(0, maxi(_overheard.get_child_count() - newer, 0)):
		_overheard.remove_child(line)
		line.queue_free()


# ---------- next door ----------

## A line from whoever is in the next room, slipped in along the floor from the left.
## Returns when it has been up long enough to read, so awaited lines follow one another;
## a line called while another is still being read only waits a moment, so "you" and "me" are
## never late. What was said stays, dimmer, while the exchange goes on and while you are
## choosing what to say back. The evaluators never see any of it. "" takes it all away at once.
func neighbour_say(text: String, hold: float = -1.0) -> void:
	if text.is_empty():
		_clear_door()
		return
	if hold < 0.0:
		hold = 1.3 + 0.055 * text.length()
	var token := _door_token
	var start := maxf(_t, _door_free_at)
	_door_free_at = start + minf(hold, NEXT_GAP)
	while _t < start:
		await _tick
		if token != _door_token:
			return
	_push_door(text.to_lower())
	_door_read = maxf(_door_read, start + hold)
	_door_until = maxf(_door_until, start + hold + 2.4)
	while _t < start + hold:
		await _tick
		if token != _door_token:
			return


## The line next door said last loses its letters, the last one first. The others stay where they are, and
## the last of them is gone after `seconds`. Then the talk is over, and what was said before goes too.
## Returns at once if nothing of next door's is on the screen.
func neighbour_unsay(seconds: float = 2.0) -> void:
	var line := {}
	for one in _door_lines:
		if not one.mine:
			line = one
	if line.is_empty():
		return
	var label: Label = line.label
	var token := _door_token
	var letters := Control.new()
	letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letters.draw.connect(_draw_letter.bind(letters, line))
	label.add_child(letters)
	var start := _t
	line.left = 1.0
	while _t - start < seconds and _on_screen(label):
		line.left = 1.0 - (_t - start) / seconds
		letters.queue_redraw()
		_unsay_to(line)
		# it stays for as long as this takes
		_door_until = maxf(_door_until, _t + 0.5)
		_door_read = maxf(_door_read, _t + 0.1)
		await _tick
		if token != _door_token:
			return
	if not _on_screen(label):
		return
	line.left = 0.0
	_talk_off(line.talk)
	letters.queue_free()
	label.visible_characters = 0
	_door_until = _t
	if _door_lines.size() == 1:
		_discard(label)
		_door_lines.clear()


## The label shows the letters that are whole; the one that is going is drawn beside them.
func _unsay_to(line: Dictionary) -> void:
	var text: String = line.label.text
	var at := PackedInt32Array()
	for i in text.length():
		if not text[i] in " \n":
			at.append(i)
	var stand := at.size() * float(line.left)
	line.going = -1
	line.label.visible_characters = 0
	if stand > 0.0:
		line.going = at[ceili(stand) - 1]
		line.part = 1.0 - smoothstep(0.5, 1.0, float(ceili(stand)) - stand)
		line.label.visible_characters = line.going


func _draw_letter(on: Control, line: Dictionary) -> void:
	var going: int = line.get("going", -1)
	if going < 0:
		return
	var settings: LabelSettings = line.label.label_settings
	var font := settings.font
	var size := settings.font_size
	var before: PackedStringArray = line.label.text.left(going).split("\n")
	var letter: String = line.label.text[going]
	var x := font.get_string_size(before[-1] + letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x - font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var spot := Vector2(x, font.get_ascent(size) + (before.size() - 1) * (font.get_height(size) + settings.line_spacing))
	on.draw_char_outline(font, spot, letter, size, settings.outline_size, Color(settings.outline_color, settings.outline_color.a * line.part))
	on.draw_char(font, spot, letter, size, Color(settings.font_color, line.part))


## mine: what you said back, on your side of the exchange.
## Who is next door: "6", in candle yellow, or "7", a stranger, in a plain cool white over a
## fainter strip that neither flickers nor brightens when it speaks. Everything of theirs that
## is on screen changes with it. "6" again after reset(), and for anything unknown.
func set_neighbour_voice(kind: String) -> void:
	_door_voice = "7" if kind == "7" else "6"
	for line in _door_lines:
		if not line.mine:
			line.label.label_settings.font_color = _door_color()
	_door.queue_redraw()


func _door_color() -> Color:
	return STRANGER if _door_voice == "7" else NEXT


func _push_door(text: String, mine := false, even := false) -> void:
	var stays := _hangs and _place_on and _place_set and not _door_lines.is_empty()
	var low := _place_from(_stand).y if stays else 0.0
	while _door_lines.size() >= NEXT_MAX:
		_talk_off(_door_lines[0].talk)
		_discard(_door_lines.pop_front().label)
	var label := _label(_serif_italic if mine else _serif, NEXT_SIZE, WIRE if mine else _door_color(), 9)
	label.label_settings.outline_color.a = 0.85
	label.modulate.a = 0.0
	_door.add_child(label)
	var line := {"label": label, "raw": text, "w": 0.0, "h": 0.0, "t": _t, "up": 0.0, "mine": mine, "even": even}
	_dress(line)
	_door_lines.append(line)
	line.talk = _talk("you" if mine else "next", text, 0.0)
	if stays:
		# what was said before stays where it is on the wall, and this comes under it
		var more := _place_from(_stand).y - low
		for older in _door_lines.slice(0, -1):
			older.up += more
		_place.y += more
		_place_goal.y += more
	if not mine:
		_door_lit = _t


## Its size and its line breaks: larger where it stands in the world than low on the left.
func _dress(line: Dictionary) -> void:
	var label: Label = line.label
	var settings := label.label_settings
	settings.font_size = PLACE_SIZE if _place_on else NEXT_SIZE
	label.text = _wrap(line.raw, settings.font, settings.font_size, (PLACE_WIDTH if _place_on else NEXT_WIDTH) - (34.0 if line.mine else 0.0), _place_on or line.even)
	label.reset_size()
	line.w = label.get_minimum_size().x + (34.0 if line.mine else 0.0)
	line.h = label.get_minimum_size().y


func _clear_door() -> void:
	_door_token += 1
	_call_token += 1
	_door_free_at = 0.0
	_door_until = 0.0
	_door_read = 0.0
	_door_light = 0.0
	_talk_off(_call_talk)
	for line in _door_lines:
		_talk_off(line.talk)
		_discard(line.label)
	_door_lines.clear()
	for line in _door_gone:
		_discard(line.label)
	_door_gone.clear()
	_set_alpha(_call_label, 0.0)
	_calling = false
	_past_end()
	_place_set = false
	_door_halo.visible = false
	_door_halo_old.visible = false
	_door.queue_redraw()


## Next door, out loud: the largest words there are, in its colour, with their capitals, where
## its other words would be. Those are gone while it stands. Returns when it has gone again.
## how "past": it comes from behind you, large and pale, low over your left shoulder, and is still 0.9 s later,
## in front of you where you were looking when it began. `hold` counts from there. Turning, it stays there
## as next door's other words do; walking, it comes along.
func next_aloud(text: String, hold: float = -1.0, how: String = "") -> void:
	_call_token += 1
	var token := _call_token
	if hold < 0.0:
		hold = 1.8 + 0.06 * text.length()
	_call_talk = _talk("next", text, 0.0, _call_talk)
	for line in _door_lines:
		_talk_off(line.talk)
		_discard(line.label)
	_door_lines.clear()
	_call_label.text = _wrap(text, _serif, ALOUD_SIZE, minf(CALL_WIDTH, _hud.size.x - PLACE_EDGE * 2.0), true)
	_call_label.reset_size()
	_set_alpha(_call_label, 0.0)
	_past_end()
	_calling = true
	_place_set = false                       # it comes up where it belongs, not where the others were
	if how == "past":
		_past = _t
		_past_way = _ahead
		_past_was = _place_on
		_stand_at = _stand_eye + _past_way * 8.0
		_hangs = false
		_stand_side = IN_VIEW
		_stand_left = 0.0
		_put_stand(_hud.size * Vector2(0.5, PAST_AT), true)
		_place_lit = 1.0
	_step_place(0.0)
	if how != "past":
		_fade(_call_label, 1.0, 0.25)
	_door_lit = _t
	var end := _t + (PAST_FOR if how == "past" else 0.25) + hold
	_door_free_at = maxf(_door_free_at, end + 0.35)      # a smaller line waits for it to go
	while _t < end:
		await _tick
		if token != _call_token:
			return
	_fade(_call_label, 0.0, 0.35)
	end += 0.35
	while _t < end or _call_label.modulate.a > 0.0:
		await _tick
		if token != _call_token:
			return
	_talk_off(_call_talk)
	_calling = false
	_past_end()


## It has been said, or is no longer: next door's words are where they belong again.
func _past_end() -> void:
	if _past < 0.0:
		return
	_past = -1.0
	_call_label.scale = Vector2.ONE
	_put_stand(_stand, _past_was)
	_place_set = false


## 1 as it passes you, 0 when it is where you read it.
func _past_left() -> float:
	return clampf(1.0 - (_t - _past) / PAST_FOR, 0.0, 1.0) if _past >= 0.0 else 0.0


## Where next door's words belong, on the screen. They stand there, whole, at least 64 px from every
## edge and never on any other words. The point may be anywhere, also far outside: then they are at the
## edge nearest to it. seen = false: low on the left.
func neighbour_at(point: Vector2, seen: bool) -> void:
	if _past >= 0.0:
		_past_was = seen
		return
	_stand_side = IN_VIEW
	_stand_left = 0.0
	_put_stand(point.clamp(Vector2.ZERO, _hud.size), seen)


func _put_stand(spot: Vector2, seen: bool) -> void:
	_stand = spot
	if seen == _place_on:
		return
	_place_on = seen
	_place_set = false
	_door_over = 0.0
	for line in _door_lines:
		_dress(line)
	_place_lit = 0.0 if not _door_lines.is_empty() or _calling else 1.0


## The same from a point in the world, every frame, after the camera has moved. In view, they are on it.
## Out of view, they wait at the edge where it went out and come along with you: turning and walking do
## not move them there. At the sides only looking up or down does, as high as it will come in again. So
## when you look down at your own words they are up at the top, whichever way you face.
## hangs: that point is for the first line, and what is said after it goes below. Otherwise it is for the
## newest line, with the others above.
func neighbour_from(camera: Camera3D, at: Vector3, hangs := false) -> void:
	var size := _hud.size
	var far := _far(camera)
	var eye := camera.global_position
	var view := -camera.global_basis.z
	var since := _t - _next_t
	if since > 0.0:
		var goes := (at - _next_at) / since if since < 0.2 and at.distance_to(_next_at) < 1.0 else Vector3.ZERO
		_next_goes = _next_goes.lerp(goes, 1.0 - exp(-since * 2.0))
	_next_eye = camera
	_next_at = at
	_next_t = _t
	_ahead = (view * far + camera.global_basis.y * size.y * (0.5 - PAST_AT)).normalized()
	if _past >= 0.0:
		if _past_way == Vector3.ZERO:
			_past_way = _ahead
		at = eye + _past_way * 8.0
		hangs = false
	var tilt := asin(clampf(view.y, -1.0, 1.0))
	_hang_tilt = rad_to_deg(tilt)
	var flat := Vector2(at.x - eye.x, at.z - eye.z)
	var slope := (at.y - eye.y) / maxf(flat.length(), 0.3)
	var to := camera.global_transform.affine_inverse() * at
	var point := size * 0.5 + Vector2(to.x, -to.y) * far / maxf(-to.z, 0.01)
	# where along the top or the bottom it would come in if you only looked up or down
	var x := size.x * 0.5 + to.x * Vector2(far, size.y * 0.5).length() / maxf(Vector2(to.y, to.z).length(), 0.01)
	var was := _stand_side
	var first := not _place_on or not _place_set
	# far away it may be quick and still be the same place
	var apart := at.distance_to(_stand_at) > maxf(1.0, eye.distance_to(at) * 0.2) or eye.distance_to(_stand_eye) > 1.0 or hangs != _hangs
	_hangs = hangs
	_stand_at = at
	_stand_eye = eye
	var facing := Vector2(atan2(view.x, view.z), _t)
	if absf(angle_difference(facing.x, _turn_from.x)) > deg_to_rad(5.0) * (facing.y - _turn_from.y):
		_turning = _t + 0.15
	_turn_from = facing
	_stand_side = _stand_edge(IN_VIEW if first or apart else was, to.z < -0.01, point, Vector2(view.x, view.z).angle_to(flat), tilt)
	_hang_low = INF if _stand_side == IN_VIEW or (x >= 0.0 and x <= size.x) else _stand_waiting(LEFT if x < 0.0 else RIGHT, tilt, slope, x, far).y
	if first or apart:                       # said just now, or they or you are somewhere else
		_place_cut = not first
		_stand_left = 0.0
		_stand_slope = slope
		_stand_x = x
		was = _stand_side
	if _stand_side == IN_VIEW:
		if was != IN_VIEW:
			# not where they waited, if you have walked or turned since: over to it as it comes further in, or not by sliding
			_stand_from = was
			_stand_slip = _stand_waiting(was, tilt, _stand_slope, _stand_x, far) - _stand_waiting(was, tilt, slope, x, far)
			_stand_left = 1.0
			if _place_from(point + _stand_slip).distance_to(_place_from(point)) > _stand_zone() * 0.5:
				_stand_left = 0.0
				_place_cut = true
		var deep: float = [INF, point.x, size.x - point.x, point.y, size.y - point.y][_stand_from]
		_stand_left = clampf(1.0 - deep / _stand_zone(), 0.0, _stand_left)
		_put_stand(point + _stand_slip * _stand_left, true)
		return
	if was == IN_VIEW:
		_stand_slope = lerpf(slope, _stand_slope, _stand_left)
		_stand_x = x + _stand_slip.x * _stand_left
	elif was != _stand_side:
		var there := _stand_waiting(was, tilt, _stand_slope, _stand_x, far)
		_stand_slope = slope
		_stand_x = there.x                   # in a corner it is the same place
		if _place_from(there).distance_to(_place_from(_stand_waiting(_stand_side, tilt, slope, there.x, far))) > 2.0:
			_stand_x = x
			_place_cut = true
	_put_stand(_stand_waiting(_stand_side, tilt, _stand_slope, _stand_x, far), true)


## How far away the screen is, in its own pixels.
func _far(camera: Camera3D) -> float:
	return (_hud.size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else _hud.size.x) * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)


## The edge that a point out of view belongs to. The one it has already, for as long as that is right;
## behind you it does not change sides before it is clearly nearer the other way round.
func _stand_edge(was: int, ahead: bool, point: Vector2, turn: float, tilt: float) -> int:
	var out := point - point.clamp(Vector2.ZERO, _hud.size)
	if ahead and out == Vector2.ZERO:
		return IN_VIEW
	var side := RIGHT if turn > 0.0 else LEFT
	var over := (TOP if out.y < 0.0 else BOTTOM) if ahead else TOP if tilt < 0.0 else BOTTOM
	var at_side := out.x != 0.0 if ahead else absf(turn) >= PI * 0.5
	var at_over := out.y != 0.0 if ahead else not at_side
	if at_over and (was == over or not at_side):
		return over
	return was if was in [LEFT, RIGHT] and absf(turn) > deg_to_rad(170.0) else side


## Where on that edge. At the sides: as high as a point comes in that is `slope` higher than your eyes
## for every metre away, with the view tilted like this.
func _stand_waiting(edge: int, tilt: float, slope: float, x: float, far: float) -> Vector2:
	var size := _hud.size
	if edge == TOP or edge == BOTTOM:
		return Vector2(clampf(x, 0.0, size.x), 0.0 if edge == TOP else size.y)
	var wide := size.x * 0.5 / far
	var near := wide * cos(tilt)
	var turn := atan(near) + asin(clampf(wide * slope * sin(tilt) / sqrt(1.0 + near * near), -1.0, 1.0))
	var ahead := cos(turn) * cos(tilt) + slope * sin(tilt)
	var up := slope * cos(tilt) - cos(turn) * sin(tilt)
	return Vector2(0.0 if edge == LEFT else size.x, clampf(size.y * 0.5 - up * far / maxf(ahead, 0.01), 0.0, size.y))


## So far into the view the words still touch the edge that the point came in from.
func _stand_zone() -> float:
	var all := _place_block()
	var head := _place_head()
	var under := _place_under()
	return PLACE_EDGE + [0.0, head.x * 0.5, all.x - head.x * 0.5, all.y - under, under][_stand_from]


## Something in the world that has to be seen: next door's words are never on this strip of the screen,
## and with too little room above it always below it, however many lines there are. Measured like
## neighbour_at(). An empty one, a cut or reset() ends it.
func keep_clear(strip: Rect2) -> void:
	_clear = strip.intersection(Rect2(Vector2.ZERO, _hud.size))
	_clear_row.clear()


## The same round a row of points in the world, every frame, and `grow` further on every side: enough for
## a light under the floor and the word below it. No points, or all of them behind you: nothing. Seen at
## an angle the row is a slope, and only the part of it that the words are under counts.
func keep_clear_from(camera: Camera3D, points: Array, grow := 56.0) -> void:
	var strip := Rect2()
	var row := []
	var size := _hud.size
	var far := _far(camera)
	var into := camera.global_transform.affine_inverse()
	for point: Vector3 in points:
		var to := into * point
		if to.z > -0.05:
			continue
		var spot := Rect2(size * 0.5 + Vector2(to.x, -to.y) * far / -to.z, Vector2.ZERO).grow(grow)
		strip = strip.merge(spot) if strip.has_area() else spot
		row.append(spot.get_center())
	keep_clear(strip)
	row.sort()
	_clear_row = PackedVector2Array(row)
	_clear_grow = grow


## What is in the world and has to be seen or read itself: next door's head and shoulders where it stands close,
## the big word, the lines round it. As world.names_keep_off() has it the other way round: Rect2 in the pixels
## of Camera3D.unproject_position(), every frame after the camera has moved, each always at the same index and
## without area while it is not there. Next door's words are never on them and hold their place
## beside them when you turn. `whole`: all of next door, from head to foot. Its words are not on that either, but
## one_key() may stand in front of its feet. An empty array, a cut or reset() ends it.
func words_keep_off(rects: Array, whole := Rect2()) -> void:
	var was := _off
	var was_all := _off_all
	var all := Rect2(Vector2.ZERO, _hud.size)
	var scaled := _hud.size / get_viewport().get_visible_rect().size
	_off = []
	_off_by = 0.0
	for r: Rect2 in rects:
		_off.append(Rect2(r.position * scaled, r.size * scaled).intersection(all))
	_off_all = Rect2(whole.position * scaled, whole.size * scaled).intersection(all)
	for i in mini(was.size(), _off.size()):
		_off_by = maxf(_off_by, _moved(was[i], _off[i]))
	_off_by = maxf(_off_by, _moved(was_all, _off_all))


func _moved(from: Rect2, to: Rect2) -> float:
	return maxf(from.position.distance_to(to.position), from.end.distance_to(to.end)) if from.has_area() and to.has_area() else 0.0


## As much of it as words that begin at x and are so wide would be on, over or under.
func _clear_at(x: float, wide: float) -> Rect2:
	if _clear_row.is_empty():
		return _clear
	var side := _clear_grow + PLACE_CLEAR
	var from := x - side
	var to := x + wide + side
	var low := INF
	var high := -INF
	for i in _clear_row.size():
		var a := _clear_row[i]
		var b := _clear_row[mini(i + 1, _clear_row.size() - 1)]
		if b.x < from or a.x > to:
			continue
		for at: float in [clampf(from, a.x, b.x), clampf(to, a.x, b.x)]:
			var y := lerpf(a.y, b.y, (at - a.x) / maxf(b.x - a.x, 0.01))
			low = minf(low, y)
			high = maxf(high, y)
	if low > high:
		return Rect2()
	return Rect2(from, low - _clear_grow, to - from, high - low + _clear_grow * 2.0).intersection(Rect2(Vector2.ZERO, _hud.size))


## Next door's own light: the dark behind its words leaves it as bright as it is. `there` is false when it is not to be seen.
func spare_light(camera: Camera3D, at: Vector3, there: bool) -> void:
	var to := camera.global_transform.affine_inverse() * at
	_spare = Vector3.ZERO
	if not there or to.z > -0.3:
		return
	var size := _hud.size
	var far := _far(camera)
	_spare = Vector3(size.x * 0.5 + to.x * far / -to.z, size.y * 0.5 - to.y * far / -to.z, clampf(0.6 * far / -to.z, 14.0, 80.0))


func _step_door(delta: float) -> void:
	var replying := _choice_small and _choice_panel.visible
	var tall := _choice_panel.get_combined_minimum_size().y if replying else 0.0
	_door_over = lerpf(_door_over, tall + 16.0 if replying else 0.0, 1.0 - exp(-delta * 10.0))
	# what you could say back waits until the words it belongs to have made room for it
	var room := not replying or _place_on or _door_lines.is_empty() or _door_over >= tall - 10.0
	_choice_root.modulate.a = move_toward(_choice_root.modulate.a, 1.0, delta / 0.12) if room else 0.0
	_door.offset_top = -58.0 - _door_lift - _door_over
	_door.offset_bottom = _door.offset_top
	# the last thing said waits for your answer
	if is_choosing() and not (_asking() and _inline_on) and not _door_lines.is_empty() and _t < _door_until:
		_door_until = maxf(_door_until, _t + 1.6)
	var leaving := _t >= _door_until and _t >= _door_free_at
	var ease_up := 1.0 - exp(-delta * 7.0)
	var up := 0.0 if _place_on else 12.0
	for i in range(_door_lines.size() - 1, -1, -1):
		var line := _door_lines[i]
		line.up = up if _t - line.t <= delta else lerpf(line.up, up, 1.0 - exp(-delta * 14.0))
		up += line.h + 9.0
	for i in _door_lines.size():
		var line := _door_lines[i]
		var older := _door_lines.size() - 1 - i
		if leaving:
			line.label.modulate.a = move_toward(line.label.modulate.a, 0.0, delta / 0.9)
		elif i == 0 or _door_lines[i - 1].up >= line.up + line.h - 2.0:     # not before the last one has moved up
			line.label.modulate.a = lerpf(line.label.modulate.a, [1.0, 0.62, 0.36][older], 1.0 - exp(-delta * 5.0))
	if leaving and not _door_lines.is_empty() and _door_lines.all(func(l: Dictionary) -> bool: return l.label.modulate.a <= 0.0):
		for line in _door_lines:
			_talk_off(line.talk)
			_discard(line.label)
		_door_lines.clear()
	if _is_placed():
		_step_place(delta)
	else:
		_place_set = false
		_place_lit = move_toward(_place_lit, 1.0, delta / 0.18)
		_door_halo.visible = false
		_door_halo_old.visible = false
		for line in _door_lines:
			line.label.visible = true
			var slid := 1.0 - pow(1.0 - clampf((_t - line.t) / 0.7, 0.0, 1.0), 3.0)
			line.label.position = Vector2(EDGE + 34.0 if line.mine else EDGE - 54.0 * (1.0 - slid), -line.up - line.h)
	_door.modulate.a = _place_lit
	var here := not _door_lines.is_empty()
	# its light under the door: up as something is passed, then lower while it waits
	var light := 0.0
	if (here and not leaving) or _calling:
		light = 0.62 + 0.38 * (1.0 - smoothstep(0.2, 1.8, _t - _door_lit)) + 0.05 * sin(_t * 2.3) * sin(_t * 0.9)
		if _door_voice == "7":
			light = 0.42
	if _place_on:
		light = 0.0                          # in the world it has its own
	var before := _door_light
	_door_light = lerpf(_door_light, light, 1.0 - exp(-delta * (6.0 if light > _door_light else 2.2)))
	if _place_on:
		_door_light = 0.0
	if _door_light > 0.004 or before > 0.004:
		_door.queue_redraw()
	if _choice_small and _choice_panel.visible:
		return
	# two sides of one exchange: your answers move over so its words keep the left
	var aside := _choice_aside()
	var at := _choice_panel.offset_left + _choice_width * 0.5
	if not is_equal_approx(at, aside) and (here or not _choice_panel.visible):
		_place_choice(aside if not _choice_panel.visible or absf(aside - at) < 0.5 else lerpf(at, aside, ease_up))


# --- its words, at a point in the world

## Out loud they are always placed so that they are on nothing else, also low on the left.
func _is_placed() -> bool:
	return _place_on or _calling


## Something is there from this frame on, and not from the next: its words step aside before it is
## drawn, not after.
func _make_room() -> void:
	if _is_placed() and _place_set:
		_step_place(0.0)
		_door.modulate.a = _place_lit


## What next door has on the screen, as large as it will be once everything has moved up.
func _place_block() -> Vector2:
	if _calling:
		return _call_label.get_minimum_size()
	var size := Vector2.ZERO
	for line in _door_lines:
		size.x = maxf(size.x, line.w)
		size.y += line.h + 9.0
	return size - Vector2(0.0, 9.0) if size.y > 0.0 else size


## The newest line of it.
func _place_head() -> Vector2:
	return _call_label.get_minimum_size() if _calling else Vector2(_door_lines[-1].w, _door_lines[-1].h) if not _door_lines.is_empty() else Vector2.ZERO


## How much of it is below the point it stands on: half of the newest line, or all but half of the first.
func _place_under() -> float:
	if _hangs and not _calling and not _door_lines.is_empty():
		return _place_block().y - _door_lines[0].h * 0.5
	return _place_head().y * 0.5


## Next door has something on the screen.
func neighbour_shown() -> bool:
	return _calling or not _door_lines.is_empty()


## The lower left corner of all of it, with the newest line on that point and what was said before it
## above, or as neighbour_from() says. Whole on the screen.
func _place_from(spot: Vector2) -> Vector2:
	var all := _place_block()
	var head := _place_head()
	var lo := Vector2(PLACE_EDGE, _place_top() + all.y)
	var hi := Vector2(_hud.size.x - PLACE_EDGE - all.x, _place_floor(spot))
	return (spot + Vector2(-head.x * 0.5, _place_under())).clamp(lo, hi) if _place_on else Vector2(lo.x, hi.y)


func _place_top() -> float:
	return lerpf(PLACE_EDGE, OFF_TOP, _near)


## How low they may go. When you look up, the wall goes down, and what there is to answer comes down over them.
func _place_floor(spot: Vector2) -> float:
	var low := _hud.size.y - PLACE_EDGE
	if not _hanging():
		return low
	var need := clampf(minf(spot.y, _hang_low) + _place_under() - HANG_UP, low, _hud.size.y - HANG_LOW)
	need = lerpf(need, low, smoothstep(HANG_OVER.x, HANG_OVER.y, _hang_tilt))
	return need if _hang_many else lerpf(low, need, smoothstep(HANG_ONE.x, HANG_ONE.y, _hang_tilt))


## The first line is right below what there is to answer, and nothing else says where they have to be.
func _hanging() -> bool:
	return _hangs and _place_on and not _calling and not _clear.has_area()


## Their place moves with the wall when you turn, and so do they, in the same frame and as fast.
## Something else in the way is what they go round, and that is the only thing that takes time: if it
## is not just a little way they go out, and come up again on the other side of it.
func _step_place(delta: float) -> void:
	_hang_many = _door_lines.size() > 1 or (_hang_many and not _door_lines.is_empty())
	var size := _place_block()
	if size == Vector2.ZERO:
		_place_set = false
		_place_cut = false
		_place_lit = 1.0
		_door_halo.visible = false
		_door_halo_old.visible = false
		return
	# everything here is about one point, the lower left corner of all of it. The other words are
	# grown by its size, and then that point only has to stay outside them
	var lo := Vector2(PLACE_EDGE, _place_top() + size.y)
	var hi := Vector2(_hud.size.x - PLACE_EDGE - size.x, _place_floor(_stand))
	var closed: Array[Rect2] = []
	for r in _others():
		closed.append(_place_apart(r, size))
	var covered := closed.duplicate()            # where they would be on top of something. Above the row they are not
	var off := false
	for r: Rect2 in _off + [_off_all]:
		if r.has_area():
			off = true
			covered.append(_place_apart(r, size))
			closed.append(_place_apart(r.grow(OFF_GAP), size))
	_near = move_toward(_near, 1.0 if off else 0.0, delta / 0.25 if _place_set else 1.0)
	var want := _place_from(_stand)
	# not enough room for all of them over its head: the oldest goes, and the others stay there. They do not go beside it
	if _off_all.has_area() and not _calling and _door_lines.size() > 1 and _stand_side == IN_VIEW \
			and _off_all.position.y - OFF_GAP - PLACE_CLEAR - size.y < _place_top() \
			and not _is_open(want, [_place_apart(_off_all.grow(OFF_GAP), size)] as Array[Rect2]):
		_fade_line(_door_lines.pop_front())
		_step_place(delta)
		return
	# the same at the lower edge
	if _hanging() and _door_lines.size() > 1 and minf(_stand.y, _hang_low) + _place_under() - HANG_UP > _hud.size.y - HANG_LOW:
		_fade_line(_door_lines.pop_front())
		_step_place(delta)
		return
	var row := _clear_at(want.x, size.x)
	_clear_below = row.has_area() and row.position.y < CLEAR_ROOM + (40.0 if _clear_below else 0.0)
	if row.end.y + CLEAR_DARK + PLACE_CLEAR + size.y > hi.y and row.position.y - CLEAR_DARK - PLACE_CLEAR >= lo.y:
		_clear_below = false                 # not below the edge of the screen, if they fit above it
	if row.has_area():
		closed.append(_place_apart(Rect2(0.0, 0.0, _hud.size.x, row.end.y + CLEAR_DARK) if _clear_below else row.grow(CLEAR_DARK), size))
	var row_here := _clear_at(_place.x, size.x)
	if row_here.has_area():
		covered.append(_place_apart(row_here, size))
	var wall := want - _place_from(_stand_was)
	# out of view, and you turn: the row goes past them. They stay, or are not to be seen for as long as it is on them
	var turning := _place_on and _place_set and _stand_side != IN_VIEW and not _place_cut \
			and _t < _turning and (_clear.has_area() or off or _place_kept)
	var goal := _nearest_open(want, _place_goal if _place_set else want, closed, lo, hi, 6.0 if _hangs else 0.0)
	var lit := move_toward(_place_lit, 1.0, delta / 0.18)
	var calm := goal != Vector2.INF and goal.distance_to(_place_aim) <= PLACE_CALM * delta + 0.2
	_place_aim = goal
	if turning and not _place_out:
		_place_kept = _is_open((_place + wall).clamp(lo, hi), covered)
		_place_cut = not _place_kept
	elif _place_kept:
		_place_kept = false
		_place_cut = _place_cut or goal.distance_to(_place) > 8.0
	if _place_kept:
		goal = (_place + wall).clamp(lo, hi)
		_place_off = Vector2.ZERO
	elif goal == Vector2.INF and turning:
		goal = want
	elif goal == Vector2.INF:
		if not _calling and _door_lines.size() > 1 and not ((row.has_area() or off) and _t < _turning):
			_discard(_door_lines.pop_front().label)      # too much on the screen: the oldest goes first
			_step_place(delta)
			return
		goal = want                          # no room at all. Not seen is better than on top of something
		lit = 0.0
	var stir := wall.length() + 1.0
	if row.has_area() and _clear_was.has_area():
		stir += maxf(row.position.distance_to(_clear_was.position), row.end.distance_to(_clear_was.end))
	stir += _off_by
	if not _place_set:
		_place_set = true
		_place_out = false
		_place_off = Vector2.ZERO
	elif _place_cut or _place_out:
		_place_out = true
		lit = move_toward(_place_lit, 0.0, delta / PLACE_OUT) if _is_open(_place.clamp(lo, hi), covered) else 0.0
		if lit <= 0.0 and (calm or not turning):
			lit = _place_land()
	else:
		if not _place_kept and goal.distance_to(_place_goal) > stir:         # not the wall: something is in the way now, or no longer
			var here := (_place + wall).clamp(lo, hi)
			_place_off = (here if _is_open(here, closed) else _place) - goal
		if not _place_round(goal, closed, lo, hi, (PLACE_SPEED if _calling or _t < _door_read else PLACE_QUICK) * delta, delta):
			if _is_open(_place.clamp(lo, hi), covered):
				_place_out = true
			else:
				lit = _place_land()
	if not _place_out:
		_place = goal + _place_off
	_place_lit = lit
	_place_goal = goal
	_place_cut = false
	_stand_was = _stand
	_clear_was = row
	var at := _place.round() - Vector2(0.0, _hud.size.y + _door.offset_top)
	var shown := _call_label.modulate.a
	for line in _door_lines:
		line.label.visible = not _calling         # it waits until that has been said
		line.label.position = at + Vector2(34.0 if line.mine else 0.0, -line.up - line.h)
		if not _calling:
			shown = maxf(shown, line.label.modulate.a * line.get("left", 1.0))
	for line in _door_gone:
		line.label.position = at + Vector2(34.0 if line.mine else 0.0, -line.up - line.h)
	_call_label.position = at - Vector2(0.0, size.y)
	var behind := _past_left()
	if behind > 0.0:
		# quickly at first, and it settles
		var ease_in := pow(behind, 2.6)
		var from := _hud.size * PAST_FROM - Vector2(0.0, _hud.size.y + _door.offset_top) - size * PAST_LARGE * 0.5
		_call_label.scale = Vector2.ONE * lerpf(1.0, PAST_LARGE, ease_in)
		_call_label.position = Vector2(lerpf(_call_label.position.x, from.x, pow(behind, 2.0)), lerpf(_call_label.position.y, from.y, ease_in))
	if _past >= 0.0 and _t <= _past + PAST_FOR + delta:
		_call_label.modulate.a = minf((1.0 - behind) / 0.12, 1.0) * lerpf(1.0, PAST_PALE, smoothstep(0.0, 0.8, behind))
		_call_label.scale = Vector2.ONE if behind <= 0.0 else _call_label.scale
	shown = _call_label.modulate.a * (1.0 - behind) if _calling else shown
	_door_halo.visible = true
	_door_halo.modulate.a = shown
	_dark_round(_door_halo, Rect2(at - Vector2(0.0, size.y), size))
	_step_old_halo(at)


## It fades, and until then it stays above the others.
func _fade_line(line: Dictionary) -> void:
	_talk_off(line.talk)
	_door_gone.append(line)
	_fade(line.label, 0.0, 0.25)
	line.label.get_meta("tw").tween_callback(func() -> void:
		_door_gone.erase(line)
		_discard(line.label))


## The older lines are dimmer, so a sign on the wall behind them needs to be darker still.
func _step_old_halo(at: Vector2) -> void:
	var older := _door_lines.size() - 1
	_door_halo_old.visible = older > 0 and _place_on and not _calling
	if not _door_halo_old.visible:
		return
	var wide := 0.0
	var shown := 0.0
	for i in older:
		wide = maxf(wide, _door_lines[i].w)
		shown = maxf(shown, _door_lines[i].label.modulate.a)
	var low: float = _door_lines[older - 1].up
	var size := Vector2(wide, _door_lines[0].up + _door_lines[0].h - low)
	_door_halo_old.modulate.a = clampf(shown / 0.62, 0.0, 1.0) * clampf((_t - _door_lines[-1].t) / 0.5, 0.0, 1.0)
	_dark_round(_door_halo_old, Rect2(at - Vector2(0.0, low + size.y), size))


## The dark behind next door's words. Beside something that has to be seen it is smaller, and not on that.
func _dark_round(halo: ColorRect, words: Rect2) -> void:
	var out := Vector2(75.0, 60.0).lerp(OFF_DARK, _near)
	halo.size = words.size + out * 2.0
	halo.position = words.position - out
	halo.material.set_shader_parameter("box", halo.size)
	halo.material.set_shader_parameter("soft", lerpf(70.0, OFF_DARK.x, _near))
	_spare_on(halo)


func _spare_on(halo: ColorRect) -> void:
	var corner := halo.position + Vector2(0.0, _hud.size.y + _door.offset_top)
	halo.material.set_shader_parameter("spare", Vector3(_spare.x - corner.x, _spare.y - corner.y, _spare.z))


## Another text, as large as it is for the lower left corner of a block of that size.
func _place_apart(r: Rect2, size: Vector2) -> Rect2:
	return Rect2(r.position - Vector2(size.x, 0.0), r.size + size).grow(PLACE_CLEAR)


## What is left of the way round something, no more than `far` of it in this frame. If something has
## opened where the words are and they cannot be clear of it within that, they are gone from there at
## once and come up at the goal: a jump is never seen, and neither is one text on another. False: too far.
func _place_round(goal: Vector2, closed: Array[Rect2], lo: Vector2, hi: Vector2, far: float, delta: float) -> bool:
	if _place_off == Vector2.ZERO:
		return true
	var here := goal + _place_off.move_toward(Vector2.ZERO, minf(far, _place_off.length() * (1.0 - exp(-delta * 9.0)) + 0.1))
	var free := _nearest_open(here.clamp(lo, hi), here, closed, lo, hi, 6.0 if _hangs else 0.0)
	if free.distance_to(here) > maxf(far, 0.01):
		return false
	if _place_off.length() > PLACE_ROUND and not _is_clear(free, goal, closed):
		_place_off = _place - goal
		_place_out = true
	else:
		_place_off = free - goal
	return true


## There at once, and not to be seen in this frame.
func _place_land() -> float:
	_place_off = Vector2.ZERO
	_place_out = false
	return 0.0


func _is_open(p: Vector2, closed: Array[Rect2]) -> bool:
	for r in closed:
		if p.x > r.position.x + 0.05 and p.x < r.end.x - 0.05 and p.y > r.position.y + 0.05 and p.y < r.end.y - 0.05:
			return false
	return true


## The free place nearest to `want`; of two that are about as near, the one nearer to `from`, so
## that it does not go to and fro. INF if there is none. `up`: how much further than it is the way up counts.
## Hanging, it is the last way to go: what there is to answer is up there.
func _nearest_open(want: Vector2, from: Vector2, closed: Array[Rect2], lo: Vector2, hi: Vector2, up := 0.0) -> Vector2:
	if _is_open(want, closed):
		return want
	var xs := PackedFloat64Array([want.x])
	var ys := PackedFloat64Array([want.y])
	for r in closed:
		for x: float in [r.position.x, r.end.x]:
			if x >= lo.x and x <= hi.x:
				xs.append(x)
		for y: float in [r.position.y, r.end.y]:
			if y >= lo.y and y <= hi.y:
				ys.append(y)
	var best := Vector2.INF
	var least := INF
	for x in xs:
		for y in ys:
			var p := Vector2(x, y)
			var cost := p.distance_to(want) + 0.25 * p.distance_to(from) + maxf(want.y - y, 0.0) * up
			if cost < least and _is_open(p, closed):
				least = cost
				best = p
	return best


## Whether the straight line between two points stays out of all of them.
func _is_clear(a: Vector2, b: Vector2, closed: Array[Rect2]) -> bool:
	for r in closed:
		var enter := 0.0
		var leave := 1.0
		for axis in 2:
			var low := r.position[axis] + 0.05
			var high := r.end[axis] - 0.05
			var step := b[axis] - a[axis]
			if absf(step) < 0.0001:
				if a[axis] <= low or a[axis] >= high:
					leave = -1.0
			else:
				var one := (low - a[axis]) / step
				var two := (high - a[axis]) / step
				enter = maxf(enter, minf(one, two))
				leave = minf(leave, maxf(one, two))
		if enter < leave:
			return false
	return true


## Everything else there is to read. For next door's words: one_key() stays where it is, and they make room.
func _others(with_key := true) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var all := _hud.size
	if with_key and _key_line.visible:
		out.append(_key_rect())
	if _chrome.modulate.a > 0.02 or _chrome_on:
		if _one.visible:
			var tall := _panel_h
			if _corner:
				out.append(Rect2(_panel.position.x, _panel.position.y, _pw + EDGE, tall))
			else:
				out.append(Rect2(_panel.position.x, all.y - PANEL_BOTTOM - tall, _pw, tall))
		elif _trace_shown:
			out.append(Rect2(_trace.position, _trace.get_combined_minimum_size()))
		if _classic_left.modulate.a > 0.02:
			if _operator_box.get_child_count() > 0:
				out.append(Rect2(_operator_box.position, _operator_box.get_combined_minimum_size()))
	if _choice_panel.visible and _choice_root.visible:
		out.append(_choice_rect())
	if _hint.modulate.a > 0.02 and not _hint.text.is_empty():
		out.append(_hint_rect())
	if _prompt.visible and _prompt.modulate.a > 0.02:
		out.append(_prompt_rect())
	if _free.visible and _thought.modulate.a > 0.02 and not _word_label.text.is_empty():
		var box := _word_label.get_minimum_size()
		out.append(Rect2((all.x - box.x) * 0.5, all.y * WORD_AT - box.y * 0.5 + _free.position.y, box.x, box.y))
	if _under_label.modulate.a > 0.02:
		out.append(_under_rect())
	if _aloud.modulate.a > 0.02:
		out.append(_scaled_rect(_aloud_label))
		if _aloud_path.has_area():
			out.append(_aloud_path)
	if _spoken.modulate.a > 0.02:
		out.append(_scaled_rect(_spoken_label))
	if _pull_label.modulate.a > 0.02:
		out.append(_scaled_rect(_pull_label))
	for taking in _taking:
		out.append(_scaled_rect(taking.label))
	if _overheard.get_child_count() > 0:
		var box := _overheard.get_combined_minimum_size()
		out.append(Rect2(all.x * _overheard.anchor_left + EDGE, all.y * _overheard.anchor_top - box.y, box.x, box.y))
	for label: Label in _echo_root.get_children():
		out.append(_scaled_rect(label))
	if not _camera_label.text.is_empty():
		out.append(_scaled_rect(_camera_label))
	if _page.visible:
		for label in _page_lines:
			out.append(_scaled_rect(label))
	return out


func _hint_rect() -> Rect2:
	var box := _hint.get_minimum_size()
	return Rect2((_hud.size.x - box.x) * 0.5, _hud.size.y - 20.0 - box.y, box.x, box.y)


func _prompt_rect() -> Rect2:
	var box := _prompt.get_combined_minimum_size()
	return Rect2((_hud.size.x - box.x) * 0.5, _hud.size.y * 0.5 + 26.0, box.x, box.y)


## What there is to read over the world itself in this frame, without a panel behind it: what you say low
## in the middle, next door's words, one_key(), the prompt and the hint. Measured like Camera3D.unproject_position().
## For world.names_keep_off(), after `placed`.
func words_over_world() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _under_label.modulate.a > 0.05 and not _under_label.text.is_empty():
		out.append(_under_rect())
	if _hint.modulate.a > 0.05 and not _hint.text.is_empty():
		out.append(_hint_rect())
	if _prompt.visible and _prompt.modulate.a > 0.05:
		out.append(_prompt_rect())
	if _key_line.visible and _key_shown > 0.05:
		out.append(_key_rect())
	for label: Label in _door_lines.map(func(line: Dictionary) -> Label: return line.label) + [_call_label]:
		if label.visible and label.modulate.a * _door.modulate.a > 0.05 and not label.text.is_empty() and (label.visible_characters != 0 or label.get_child_count() > 0):
			# on its way from behind you it counts as there already
			var flying := label == _call_label and _past_left() > 0.0
			out.append(Rect2(_place - Vector2(0.0, _place_block().y) if flying else label.global_position, label.get_minimum_size()))
	var scaled := get_viewport().get_visible_rect().size / _hud.size
	for i in out.size():
		out[i] = Rect2(out[i].position * scaled, out[i].size * scaled)
	return out


func _scaled_rect(label: Label) -> Rect2:
	return Rect2(label.position, label.get_minimum_size() * label.scale)


## The choice outside the panel, as large as it is once it has been laid out.
func _choice_rect() -> Rect2:
	var tall := _choice_panel.get_combined_minimum_size().y
	return Rect2(_hud.size.x * 0.5 + _choice_panel.offset_left, _hud.size.y + _choice_root.offset_top - 58.0 - tall, _choice_width, tall)


func _choice_aside() -> float:
	if _choice_small:
		return EDGE + (_choice_width - _hud.size.x) * 0.5
	if _door_lines.is_empty() or _place_on:
		return 0.0
	return maxf(0.0, EDGE + NEXT_WIDTH + 26.0 - (_hud.size.x - _choice_width) * 0.5)


func _place_choice(x: float) -> void:
	_choice_panel.offset_left = x - _choice_width * 0.5
	_choice_panel.offset_right = x + _choice_width * 0.5


## The gap under a door, with a light on behind it.
func _draw_door() -> void:
	if _door_light <= 0.004:
		return
	var color := _door_color()
	var clear := Color(color, 0.0)
	var reach := EDGE + NEXT_WIDTH
	if _place_on:
		return
	for part in [[34.0, 0.13], [13.0, 0.2]]:
		var glow := Color(color, part[1] * _door_light)
		_door.draw_polygon([Vector2(0, -part[0]), Vector2(reach * 0.8, -part[0]), Vector2(reach, 0), Vector2(0, 0)], [clear, clear, clear, glow])
	var line := Color(color, 0.95 * _door_light)
	_door.draw_polygon([Vector2(0, -1), Vector2(reach, -1), Vector2(reach, 1), Vector2(0, 1)], [line, clear, clear, line])


# ---------- which room they are looking into ----------

## "next" or "you": they are looking there. "to_next" or "to_you": on their way, arriving
## after `seconds`. "between": resting in neither. "both": in both at once. Anything else hides it. Two small rooms, next door's and yours, and one
## cold light that is only ever in one place.
func set_watch_where(where: String, seconds: float = 0.0) -> void:
	if not where in ["you", "next", "to_you", "to_next", "between", "both"]:
		_where_name = ""
		return
	var end := 0.5 if where in ["between", "both"] else 1.0 if where.ends_with("you") else 0.0
	var travelling := where.begins_with("to_")
	if _where_name.is_empty():
		_where_from = 1.0 - end if travelling else end
	else:
		_where_from = _where_at()
	_where_name = where
	_where_to = end
	_where_t = _t
	_where_for = seconds if travelling else 0.6 if where == "between" else 0.2


## Where the light is now: 0 next door, 1 with you.
func _where_at() -> float:
	if _where_for <= 0.0:
		return _where_to
	return lerpf(_where_from, _where_to, clampf((_t - _where_t) / _where_for, 0.0, 1.0))


## Whether it is on its way but not getting any nearer.
func _where_still() -> bool:
	return _where_name.begins_with("to_") and (_t - _where_t >= _where_for or absf(_where_to - _where_from) / _where_for < 0.005)


func _step_where(delta: float) -> void:
	_where.modulate.a = move_toward(_where.modulate.a, 0.0 if _where_name.is_empty() else 1.0, delta / 0.35)
	_where_both = move_toward(_where_both, 1.0 if _where_name == "both" else 0.0, delta / 0.2)
	if _where.modulate.a <= 0.0:
		return
	# beside the light that says "watched", wherever that is
	if not _trace_shown:
		_where.position = Vector2(_hud.size.x - EDGE - WHERE_SIZE.x, 22.0)
	elif _layout == "classic":
		_where.position = Vector2(_hud.size.x - EDGE - 8.0 - WHERE_SIZE.x, _trace.position.y + 24.0)
	else:
		_where.position = _panel.position + Vector2(_pw - WHERE_SIZE.x - _head_right(), 0.5)
	_where.queue_redraw()


func _draw_where() -> void:
	var box := Vector2(24, 14)
	var y := WHERE_SIZE.y * 0.5
	var left := Vector2(box.x * 0.5 + 2.0, y)
	var right := Vector2(WHERE_SIZE.x - box.x * 0.5 - 2.0, y)
	var at := _where_at()
	var there := absf(at - _where_to) < 0.001 and not _where_name.begins_with("to_") and _where_name != "between"
	var here := left.lerp(right, at)
	var wire := Color(WIRE_DIM, 0.55)
	_where.draw_line(left + Vector2(box.x * 0.5, 0), right - Vector2(box.x * 0.5, 0), wire, 1.0)
	for i in 2:
		var middle: Vector2 = [left, right][i]
		var color: Color = [NEXT, WIRE][i]
		var on := maxf(clampf(1.0 - absf(at - i) / 0.18, 0.0, 1.0), _where_both)     # it lights as they come near
		var room := Rect2(middle - box * 0.5, box)
		if on > 0.0:
			for ring in 4:
				_where.draw_rect(room.grow(1.0 + ring * 2.0), Color(COLD_GLOW, 0.13 * on))
			_where.draw_rect(room, Color(COLD, on * (0.95 if there else 0.35)))
		_where.draw_rect(room, Color(color.lerp(COLD, on), lerpf(0.75, 1.0, on)), false, 1.5)
		# whoever is inside
		_where.draw_circle(middle, 2.2, VOID if on > 0.5 and there else color, true, -1.0, true)
	if _where_both > 0.0:
		_where.draw_line(left + Vector2(box.x * 0.5, 0), right - Vector2(box.x * 0.5, 0), Color(COLD, 0.8 * _where_both), 2.0)
	if there or _where_name == "both":
		return
	if _where_name == "between" and absf(at - 0.5) < 0.001:
		# at rest: looking at neither
		_where.draw_circle(here, 6.0, VOID, true, -1.0, true)
		_where.draw_arc(here, 4.0, 0.0, TAU, 20, Color(COLD, 0.8), 1.5, true)
		return
	# the light on its way, and where it has come from
	var tail := left.lerp(right, clampf(at - signf(_where_to - _where_from) * 0.3, minf(_where_from, _where_to), maxf(_where_from, _where_to)))
	var clear := Color(COLD, 0.0)
	if tail.distance_to(here) > 1.0:
		_where.draw_polygon([tail + Vector2(0, -1.5), here + Vector2(0, -1.5), here + Vector2(0, 1.5), tail + Vector2(0, 1.5)], [clear, COLD, COLD, clear])
	# stopped on the way, it is still looking: it breathes
	var breath := sin((_t - _where_t) * TAU / 1.7) * 0.5 if _where_still() else 0.0
	for ring in 4:
		_where.draw_circle(here, 5.0 + ring * (2.5 + 1.8 * breath), Color(COLD_GLOW, 0.16 + 0.12 * breath), true, -1.0, true)
	_where.draw_circle(here, 4.5 + breath, COLD, true, -1.0, true)


# ---------- reading someone else ----------

## The evaluators' screen fills the view, empty, with a cursor. It stays until reader_close().
func reader_open() -> void:
	_reader_clear()
	_reader.visible = true
	_fade(_reader, 1.0, 0.3)


func reader_close(seconds: float = 0.2) -> void:
	_reader_token += 1
	_fade(_reader, 0.0, seconds, true)


## One line of the other one's trace types itself. The ones before it move up and dim. Returns
## its id once it is written, -1 if the screen was closed or cleared first.
func reader_line(text: String, cps: float = 28.0) -> int:
	if not _reader.visible:
		reader_open()
	var token := _reader_token
	var id := _reader_next
	_reader_next += 1
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := _label(_mono, READER_SIZE, Color("#d3e6ee"))
	var note := _label(_mono, 17, COLD)
	root.add_child(label)
	root.add_child(note)
	_reader.add_child(root)
	root.position = Vector2(READER_LEFT, _hud.size.y * READER_AT)
	var line := {"id": id, "root": root, "label": label, "note": note, "job": 0, "write": 0}
	_reader_lines.append(line)
	while _reader_lines.size() > 5:
		_reader_lines.pop_front().root.queue_free()
	_reader_typing = true
	await _reader_type(line, label, text, cps, "write")
	if token != _reader_token:
		return -1
	if _reader_lines[-1] == line:
		_reader_typing = false
	return id


## The note beside a line, typed. If it has one already, that is rubbed out first, a letter at
## a time. kind "flag" is red; anything else is plain. Returns when it is there.
func reader_note(id: int, text: String, kind: String = "") -> void:
	var line := _reader_find(id)
	if line.is_empty():
		return
	line.job += 1
	var job: int = line.job
	while not line.note.text.is_empty():
		line.note.text = line.note.text.left(-1)
		await _wait(0.045)
		if not is_instance_valid(line.root) or line.job != job:
			return
	line.note.label_settings.font_color = FLAG if kind == "flag" else COLD
	line.job -= 1
	await _reader_type(line, line.note, text, 22.0, "job")


## A line is written over with another, letter by letter, over `seconds`.
func reader_rewrite(id: int, text: String, seconds: float = 3.0) -> void:
	var line := _reader_find(id)
	if line.is_empty():
		return
	line.write += 1
	var mine: int = line.write
	var old: String = line.label.text
	var most := maxi(old.length(), text.length())
	var start := _t
	while _t - start < seconds:
		var n := int((_t - start) / seconds * most)
		line.label.text = text.left(n) + old.substr(n)
		await _tick
		if not is_instance_valid(line.root) or line.write != mine:
			return
	line.label.text = text


## Your keys, under the newest line: ["ok", "flag"], or only ["ok"]. No limit. Answered with
## pick(), like every choice; returns which, or -1 if cancelled.
func reader_pick(options: PackedStringArray) -> int:
	cancel_choice()
	var mine := {"answer": null, "missing": [], "count": options.size()}
	_choice = mine
	_choice_titled = false
	var says := PackedStringArray()
	for i in options.size():
		says.append("%d  %s" % [i + 1, options[i]])
	_reader_keys.text = "        ".join(says)
	_fade(_reader_keys, 1.0, 0.15)
	while mine.answer == null:
		await _tick
	if _choice.is_empty():
		_fade(_reader_keys, 0.0, 0.12)
	return mine.answer


func _reader_type(line: Dictionary, label: Label, text: String, cps: float, job: String) -> void:
	line[job] += 1
	var mine: int = line[job]
	var start := _t
	while true:
		var n := int((_t - start) * cps) + 1
		label.text = text.left(n)
		if n >= text.length():
			return
		await _tick
		if not is_instance_valid(line.root) or line[job] != mine:
			return


func _reader_find(id: int) -> Dictionary:
	for line in _reader_lines:
		if line.id == id:
			return line
	return {}


func _reader_clear() -> void:
	_reader_token += 1
	_reader_typing = false
	for line in _reader_lines:
		line.root.queue_free()
	_reader_lines.clear()
	_set_alpha(_reader_keys, 0.0)


func _step_reader(delta: float) -> void:
	if _reader_was != _reader.visible:
		_reader_was = _reader.visible
		_apply_view()
	if not _reader.visible:
		return
	var top := _hud.size.y * READER_AT
	for i in _reader_lines.size():
		var line := _reader_lines[i]
		var back := _reader_lines.size() - 1 - i
		var goal := top - back * READER_STEP
		line.root.position.y = lerpf(line.root.position.y, goal, 1.0 - exp(-9.0 * delta))
		line.root.modulate.a = move_toward(line.root.modulate.a, [1.0, 0.5, 0.34, 0.2, 0.0][back], delta * 2.0)
		line.note.position = Vector2(_reader_width(line.label) + 30.0, _mono.get_ascent(READER_SIZE) - _mono.get_ascent(17))
	_reader_keys.position = Vector2(READER_LEFT, top + 84.0)
	_reader.queue_redraw()


func _reader_width(label: Label) -> float:
	return _mono.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.label_settings.font_size).x


# the cursor: after the words while they come, then where your note goes
func _draw_reader() -> void:
	var at := Vector2(READER_LEFT, _hud.size.y * READER_AT)
	var tall := _mono.get_height(READER_SIZE)
	if not _reader_lines.is_empty():
		var line := _reader_lines[-1]
		at = line.root.position + Vector2(_reader_width(line.label) + 6.0, 0.0)
		if not _reader_typing:
			at.x = line.root.position.x + line.note.position.x + _reader_width(line.note) + (4.0 if not line.note.text.is_empty() else 0.0)
			at.y += line.note.position.y
			tall = _mono.get_height(17)
	if _reader_typing or fmod(_t, 1.06) < 0.6:
		_reader.draw_rect(Rect2(at + Vector2(0, 3), Vector2(tall * 0.42, tall - 6.0)), COLD)


func _build_reader() -> void:
	_reader = _add_full(_hud, Control.new())
	_reader.draw.connect(_draw_page.bind(_reader))
	_reader.draw.connect(_draw_reader)
	_reader.visible = false
	_reader_keys = _label(_mono, 22, Color("#d3e6ee"))
	_reader.add_child(_reader_keys)


# ---------- the review ----------

## The two evaluators ("a" and "b"), talking to you. The same voices as overheard(), in the
## middle of the screen, larger, with nothing round them. One line at a time. Returns when it
## has been up long enough to read; it stays while you are choosing an answer, and goes when
## the next one comes, or by itself a little later.
func spoken(who: String, text: String, hold: float = -1.0) -> void:
	_spoken_token += 1
	var token := _spoken_token
	if hold < 0.0:
		hold = 1.6 + 0.06 * text.length()
	if _spoken.modulate.a > 0.05:
		_fade(_spoken, 0.0, 0.18)
		await _wait(0.24)
		if token != _spoken_token:
			return
	_spoken_label.text = _wrap(text, _sans, SPOKEN_SIZE, minf(760.0, _hud.size.x * 0.7), true)
	_spoken_label.label_settings.font_color = VOICE_B if who == "b" else VOICE_A
	_spoken_label.reset_size()
	_place_middle(_spoken_label, SPOKEN_AT, 1.0)
	_fit_halo(_spoken_halo, _spoken_label)
	_set_alpha(_spoken, 0.0)
	_fade(_spoken, 1.0, 0.55)
	var end := _t + hold
	_spoken_until = end + 1.6
	while _t < end:
		await _tick
		if token != _spoken_token:
			return


## They have stopped talking to you.
func spoken_clear(seconds: float = 0.6) -> void:
	_spoken_token += 1
	_spoken_until = 0.0
	_fade(_spoken, 0.0, seconds)


func _step_spoken(delta: float) -> void:
	if _spoken_until > 0.0:
		if _asking():
			_spoken_until = maxf(_spoken_until, _t + 0.5)
		elif _t > _spoken_until:
			_spoken_until = 0.0
			_fade(_spoken, 0.0, 0.9)
	# the aiming dot is never in the middle of a word
	_dot.self_modulate.a = 1.0 - maxf(maxf(_spoken.modulate.a, _aloud.modulate.a), _reader.modulate.a if _reader.visible else 0.0)
	_hush = move_toward(_hush, 1.0 if _aloud.modulate.a > 0.3 else 0.0, delta / 0.6)
	_one.modulate.a = 1.0 - 0.7 * _hush


## A hidden thought coming up as E is held: call it every frame with the same 0..1 as hold().
## It rises, and sinks back when the amount falls. 0 lets it go.
func pull_up(text: String, amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if amount <= 0.0:
		if not _pull_text.is_empty():
			_fade(_pull_label, 0.0, 0.3)
		_pull_text = ""
		return
	if text != _pull_text:
		_pull_text = text
		_pull_label.text = _wrap(text, _serif_italic, UNDER_SIZE, UNDER_WIDTH, true)
		_pull_label.reset_size()
	_set_alpha(_pull_label, lerpf(0.25, 1.0, amount))
	_place_middle(_pull_label, lerpf(0.88, 0.64, amount), lerpf(1.0, 1.3, amount))


func _place_middle(label: Label, height: float, zoom: float) -> void:
	label.scale = Vector2.ONE * zoom
	label.position = Vector2(_hud.size.x * 0.5, _hud.size.y * height) - label.get_minimum_size() * zoom * 0.5


## Something you had hidden, said out loud at last: up out of the floor, whole, in the largest
## words there are, and then into the trace where they can read it. Takes over from pull_up()
## if that was holding something. Returns the id of its line, for trace_note(), once it is
## there; -1 if another came first. `rise` is how long it takes to come up.
func say_aloud(text: String, hold: float = -1.0, note: String = "ok", rise: float = 1.1) -> int:
	_aloud_token += 1
	var token := _aloud_token
	if hold < 0.0:
		hold = 1.8 + 0.06 * text.length()
	var from := 0.8
	var small := 0.55
	var pulled := _pull_label.modulate.a if not _pull_text.is_empty() else 0.0
	if pulled > 0.0:
		from = (_pull_label.position.y + _pull_label.get_minimum_size().y * _pull_label.scale.y * 0.5) / _hud.size.y
		small = UNDER_SIZE * _pull_label.scale.y / ALOUD_SIZE
	_pull_text = ""
	_kill_tween(_pull_label)
	_aloud_label.text = _wrap(text, _serif, ALOUD_SIZE, minf(1100.0, _hud.size.x * 0.84), true)
	_aloud_label.reset_size()
	# it comes up through the place of anything else you were thinking
	if _free.visible and _thought.modulate.a > 0.0:
		_word_token += 1
		_fade(_thought, 0.0, 0.12)
	if _under_label.modulate.a > 0.0:
		_under_token += 1
		_fade(_under_label, 0.0, 0.12)
	if _choice_panel.visible and not _asking():
		_set_alpha(_choice_panel, 0.0)
		_choice_panel.visible = false
	_set_alpha(_aloud, 1.0)
	_aloud_path = Rect2()
	var stands := _below_next_door(_aloud_label, rise + hold)
	var below := stands > ALOUD_AT
	if _layout != "classic" and _captured():
		# where it will fly: next door's words are out of the way before it does
		var box := _aloud_label.get_minimum_size()
		_aloud_path = Rect2(_hud.size * Vector2(0.5, stands) - box * 0.5, box).merge(Rect2(_log_clip.global_position, Vector2(box.x * 0.5, PANEL_LINE * _plines)))
	_step_middle()
	_make_room()
	_aloud_talk = _talk("you", text, 0.0, _aloud_talk)
	var start := _t
	while true:
		var p := clampf((_t - start) / maxf(rise, 0.01), 0.0, 1.0)
		var q := 1.0 - pow(1.0 - p, 3.0)
		var height := lerpf(from, stands, q)
		if _boxed():
			height = minf(height, (_choice_rect().position.y - 14.0 - _aloud_label.get_minimum_size().y * 0.5) / _hud.size.y)
		_place_middle(_aloud_label, height, lerpf(small, 1.0, q))
		_aloud_label.modulate.a = smoothstep(0.2 if pulled > 0.0 else 0.05, 0.7, p)
		_fit_halo(_aloud_halo, _aloud_label, below)
		_aloud_halo.modulate.a = _aloud_label.modulate.a
		if pulled > 0.0:
			_pull_label.modulate.a = pulled * (1.0 - smoothstep(0.0, 0.25, p))
			_place_middle(_pull_label, height, lerpf(small, 1.0, q) * ALOUD_SIZE / UNDER_SIZE)
		if p >= 1.0:
			break
		await _tick
		if token != _aloud_token:
			return -1
	_pull_label.modulate.a = 0.0
	var end := _t + hold
	while _t < end:
		await _tick
		if token != _aloud_token:
			return -1
	# and it goes to them
	_aloud_adding = true
	var id := trace_add(text, note)
	_aloud_adding = false
	var row := _row_of(id)
	row.pending = false
	row.done = true
	var into := _run_open_gap()              # it goes where there was nothing to read
	start = _t
	var at := _aloud_label.position
	while _t - start < 0.7:
		await _tick
		if token != _aloud_token:
			_aloud_landed(row, into, text)
			return id
		var q := clampf((_t - start) / 0.7, 0.0, 1.0)
		_aloud_halo.modulate.a = 1.0 - q
		if _layout != "classic" and _captured() and row in _log:
			var goal: Vector2 = _log_clip.global_position + Vector2(8.0, row.y - _log_scroll) + row.label.position
			if into >= 0 and not _run.is_empty():
				goal = _log_clip.global_position + Vector2(8.0, _run_top(into))
			_aloud_label.position = at.lerp(goal, q * q * (3.0 - 2.0 * q))
			if below:                        # round next door, and not over it: aside first, and then up
				_aloud_label.position = Vector2(lerpf(at.x, goal.x, 1.0 - pow(1.0 - q, 3.0)), lerpf(at.y, goal.y, q * q * q))
			_aloud_label.scale = Vector2.ONE * lerpf(1.0, float(PANEL_SIZE) / ALOUD_SIZE, q * q * (3.0 - 2.0 * q))
		else:
			_aloud_label.modulate.a = 1.0 - q
	_set_alpha(_aloud, 0.0)
	if not _captured():
		_talk_off(_aloud_talk)
	_aloud_landed(row, into, text)
	return id


func _aloud_landed(row: Dictionary, into: int, text: String) -> void:
	if into >= 0 and not _run.is_empty() and into < _run.lines.size():
		_run.lines[into].filled = text
	if row in _log and row.note_at > _t:     # not if a cut has put it there already
		row.label.visible_characters = -1
		row.note_at = _t + 0.25
		row.noted = _t


## How far down the screen it stands: in the middle, or with next door in the view so far below that it is seen
## whole, right above the words. That is worked out once, for where it will have been until they go.
func _below_next_door(label: Label, seconds: float) -> float:
	if not _place_on or _past >= 0.0 or not is_instance_valid(_next_eye) or _t - _next_t > 0.1:
		return ALOUD_AT
	var size := _hud.size
	var far := _far(_next_eye)
	var into := _next_eye.global_transform.affine_inverse()
	var foot := 0.0
	for i in 9:
		var at := _next_at + _next_goes * seconds * i / 8.0
		var to := into * Vector3(at.x, 0.0, at.z)
		if to.z < -0.5 and absf(to.x) * far / -to.z < size.x * 0.5:
			foot = maxf(foot, size.y * 0.5 - to.y * far / -to.z)
		elif i == 0:
			return ALOUD_AT                  # you do not see it
	var high := label.get_minimum_size().y
	var air := label.label_settings.font_size * 0.19               # above the letters
	return clampf((foot + ALOUD_ROOM - air + high * 0.5) / size.y, ALOUD_AT, maxf(ALOUD_AT, 1.0 - (ALOUD_LOW + high * 0.5) / size.y))


## close: only so far round the words that it does not reach what stands above them.
func _fit_halo(halo: ColorRect, label: Label, close := false) -> void:
	var box := label.get_minimum_size() * label.scale + (Vector2(130.0, ALOUD_ROOM * 2.0) if close else Vector2(190, 130))
	halo.material.set_shader_parameter("soft", 50.0 if close else 70.0)
	halo.size = box
	halo.position = label.position + label.get_minimum_size() * label.scale * 0.5 - box * 0.5
	halo.material.set_shader_parameter("box", box)


## A note one of them writes beside a line of yours, by hand: larger than the log's notes, in
## the second one's colour. The panel stays open for it. Returns when it is written.
func trace_note(id: int, text: String) -> void:
	var item := _trace_item(id)
	if item.is_empty():
		return
	trace_set_note(id, text)
	var row := _row_of(id)
	row.hand = text
	row.note.label_settings.font = _sans
	row.note.label_settings.font_size = HAND_SIZE
	_measure(row)
	item.note.label_settings.font = _sans
	item.note.label_settings.font_size = 14
	item.note.label_settings.font_color = VOICE_B
	item.note.text = _wrap(text, _sans, 14, TRACE_WIDTH - TRACE_PAD * 2.0, false)
	var start := _t
	var cuts := _cuts
	while _on_screen(item.root) and row.hand == text and cuts == _cuts:
		var n := int((_t - start) * 22.0) + 1
		var done := n >= text.length()
		item.note.visible_characters = -1 if done else n
		row.note.visible_characters = -1 if done else n
		row.noted = _t
		_awake_until = maxf(_awake_until, _t + 6.0)
		if done:
			return
		await _tick


# ---------- your flags ----------

## How many flags you have, beside the status line. It pulses when it appears or changes.
func set_flags(count: int, of: int = 2) -> void:
	if count == _flags_count and of == _flags_of:
		return
	_flags_count = count
	_flags_of = of
	_flags_at = _t if of > 0 else -100.0
	_flags.visible = of > 0
	_flags.text = "flags %d of %d" % [count, of]
	_step_flags()


func _step_flags() -> void:
	if not _flags.visible:
		return
	var size := _flags.get_minimum_size()
	if _layout != "classic" and _trace_shown:
		_flags.position = _panel.position + Vector2(PANEL_PAD + _panel_name.size.x + 14.0, (PANEL_HEAD - size.y) * 0.5)
		_flags.modulate.a = _panel.modulate.a
	else:
		var x := EDGE if _status.text.is_empty() else EDGE + _status.get_minimum_size().x + 18.0
		_flags.position = Vector2(x, _hud.size.y - 19.0 - size.y)
		_flags.modulate.a = 1.0
	var beat := _flags_beat()
	_flags.label_settings.font_color = (FLAG if _flags_count > 0 else WIRE).lerp(INK, beat)
	_flags.pivot_offset = size * 0.5
	_flags.scale = Vector2.ONE * (1.0 + 0.16 * beat)
	_flags.queue_redraw()


## Two beats, then still.
func _flags_beat() -> float:
	var age := _t - _flags_at
	return absf(sin(age * PI / 0.55)) * (1.0 - age / 1.65) if age >= 0.0 and age < 1.65 else 0.0


func _draw_flags() -> void:
	var beat := _flags_beat()
	if beat > 0.0:
		var color := FLAG if _flags_count > 0 else WIRE
		var box := Rect2(Vector2.ZERO, _flags.get_minimum_size()).grow_individual(6, 2, 6, 2)
		_flags.draw_rect(box, Color(color, 0.5 * beat))
		_flags.draw_rect(box.grow(4.0 * beat), Color(color, 0.8 * beat), false, 1.0)


# ---------- their screen ----------

## Their screen fills the view and the lines are typed in. Your own thoughts and whoever is
## next door can still be read over it. Returns when all of it is there, or it was closed.
func page(lines: PackedStringArray) -> void:
	await _fill_page(lines, PAGE_SIZE, PAGE_CPS, false)


## Their screen with one thing on it, large and quick: something to read at a glance and run.
## Closed with page_close(), like any page.
func page_answer(text: String) -> void:
	await _fill_page(PackedStringArray([text]), 34, 160.0, true)


## The page is gone from one frame to the next, the way a screen changes to another picture.
func page_cut() -> void:
	_page_token += 1
	_kill_tween(_page)
	_page.visible = false
	_dot.visible = _camera_label.text.is_empty()


## What the camera is called, top left over its picture. "" when the picture goes. The aiming
## dot is away meanwhile.
func camera_label(text: String) -> void:
	_camera_label.text = text
	_dot.visible = text.is_empty() and not _page.visible


func _fill_page(lines: PackedStringArray, size: int, cps: float, quick: bool) -> void:
	_page_token += 1
	var token := _page_token
	for old in _page_lines:
		_discard(old)
	_page_lines.clear()
	var left := maxf(96.0, _hud.size.x * 0.5 - 520.0)
	var y := maxf(104.0, _hud.size.y * 0.16)
	for text in lines:
		var label := _label(_mono, size, Color("#d3e6ee"))
		label.label_settings.line_spacing = 5.0
		label.text = _wrap(text, _mono, size, _hud.size.x - left - 70.0, false)
		label.visible_characters = 0
		label.position = Vector2(left, y)
		if quick:
			var box := label.get_minimum_size()
			label.position = Vector2((_hud.size.x - box.x) * 0.5, _hud.size.y * 0.42 - box.y * 0.5)
		_page.add_child(label)
		_page_lines.append(label)
		y += label.get_minimum_size().y + 27.0
	_page.visible = true
	_dot.visible = false
	_set_alpha(_page, 0.0)
	_fade(_page, 1.0, 0.08 if quick else 0.14)
	await _wait(0.1 if quick else 0.45)
	for label in _page_lines.duplicate():
		if token != _page_token:
			return
		var start := _t
		while true:
			var n := int((_t - start) * cps) + 1
			if n >= label.text.length():
				break
			label.visible_characters = n
			await _tick
			if token != _page_token:
				return
		label.visible_characters = -1
		if not quick:
			await _wait(0.3)


func page_close() -> void:
	_page_token += 1
	_dot.visible = _camera_label.text.is_empty()
	if _page.visible:
		_fade(_page, 0.0, 0.18, true)


func _draw_page(on: Control) -> void:
	var size := on.size
	on.draw_rect(Rect2(Vector2.ZERO, size), Color("#060b10"))
	var y := 0.0
	while y < size.y:
		on.draw_rect(Rect2(0, y, size.x, 1), Color(COLD, 0.018))
		y += 4.0
	var clear := Color(COLD_GLOW, 0.0)
	var lit := Color(COLD_GLOW, 0.07)
	on.draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y * 0.7), Vector2(0, size.y * 0.7)], [lit, lit, clear, clear])


# ---------- layouts "one" and "corner": the reasoning-trace panel ----------

## "one", "corner" or "classic". Can be called at any moment; nothing on screen is lost.
func set_layout(layout_name: String) -> void:
	_layout = layout_name if layout_name in ["classic", "corner"] else "one"
	if _layout != "classic":
		if _layout == "corner" and not _corner:
			_wake_panel(true)
		_corner = _layout == "corner"
		_fit_panel()
		if _trace_shown:
			_classic_left.modulate.a = 0.0
			_step_panel(0.0)
	if _thought.modulate.a > 0.0 and _word_label.visible_characters != 0:
		_set_word_text(_lay_out_word(_word_raw))
	_apply_view()


func layout() -> String:
	return _layout


## The panel's measurements. If they changed, every line in it is laid out again.
func _fit_panel() -> void:
	var width := clampf(roundf(_hud.size.x * 0.422), 530.0, 640.0) if _corner else 920.0
	if is_equal_approx(width, _pw):
		return
	_pw = width
	_pin = width - PANEL_PAD * 2.0
	_pnote = 270.0
	# narrow: only a short note fits beside a line, longer ones go underneath it
	_ptext = _pin - 34.0 if _corner else _pin - _pnote - 24.0
	_plines = 6 if _corner else 5
	_panel_watch.position.x = _pw - PANEL_PAD - 316.0
	for row in _log:
		if row.rewriting:
			continue                       # wraps itself every frame
		var chars: int = row.label.visible_characters
		row.label.text = _wrap_line(row, row.raw)
		row.label.visible_characters = chars
	for row in _log:
		_measure(row)
	if not _inline_from.is_empty():
		_fill_inline(_inline_from[0], _inline_from[1])
	_snap = true


## Whether a worded thought goes into the panel now. The lines are recorded by this rule in
## both layouts, so switching always finds them there.
func _captured() -> bool:
	return _trace_shown and not _capture_off and _chrome_on and not (_over and _black.visible and _black.modulate.a > 0.5)


func _capture_changed() -> void:
	var now := _captured()
	if now and not _was_captured and _thought.modulate.a > 0.0 and not _word_raw.is_empty():
		# a thought is still hanging in the air: it is the first to go
		for said in _free_said:
			if said.text == _word_raw:
				_free_said.erase(said)
				break
		var row := _add_row(0, "thought", _word_raw, _t)
		_word_row = row
		_take(row, WORD_AT)
	_was_captured = now
	_apply_view()


## Which layout's pieces show, and where the shared ones sit.
func _apply_view() -> void:
	var one := _layout != "classic"
	var boxed := one and _trace_shown
	var above := _layout == "one" and _trace_shown and _chrome_on
	_one.visible = boxed
	_trace.visible = not boxed
	if not boxed:
		_classic_left.modulate.a = 1.0
	_free.visible = not (one and _captured())
	_inline_on = one and _captured() and _choice_titled
	_choice_root.visible = not _inline_on
	var lift := _panel_h + PANEL_BOTTOM - 58.0 + 12.0 if above else 0.0
	_choice_root.offset_top = (_choice_low if _corner else 0.0) - lift
	_choice_root.offset_bottom = _choice_root.offset_top
	_door_lift = lift
	# the one voice that is not part of any of this keeps well away from the panel
	_overheard.anchor_top = 0.3 if boxed else 0.42
	_overheard.anchor_bottom = _overheard.anchor_top
	# while you are the one reading, they are beside you, clear of the lines
	if _reader.visible:
		_overheard.anchor_top = 0.54
		_overheard.anchor_bottom = 0.54
	_overheard.anchor_left = 0.7 if _reader.visible else 0.0
	_overheard.anchor_right = _overheard.anchor_left
	# what you keep is outside the box, just above it
	_under_label.anchor_top = 1.0 if above else UNDER_AT
	_under_label.anchor_bottom = _under_label.anchor_top
	_under_label.grow_vertical = Control.GROW_DIRECTION_BEGIN if above else Control.GROW_DIRECTION_END
	var y := -(_panel_h + PANEL_BOTTOM + 11.0) if above else 0.0
	if not above and _choice_panel.visible and _choice_root.visible and not _choice_small:
		y = minf(0.0, _choice_rect().position.y - 14.0 - _under_label.get_minimum_size().y - _hud.size.y * UNDER_AT)
	_under_label.offset_top = y
	_under_label.offset_bottom = y


func _reset_panel() -> void:
	_drop_rows(func(_row: Dictionary) -> bool: return true)
	for taking in _taking:
		taking.label.queue_free()
	_taking.clear()
	_free_said.clear()
	_word_row = {}
	_look = {}
	_spot = {}
	_word_raw = ""
	_panel_open = 0.0
	_log_view = 0.0
	_log_scroll = 0.0
	_awake_until = 0.0
	_new_from = -INF
	_inline_h = 0.0
	_was_captured = false


# --- its lines

func _add_row(id: int, kind: String, text: String, said: float) -> Dictionary:
	if not _aloud_adding:
		_run_end()                           # something new: the panel is an ordinary panel again
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position.x = 8.0
	_log_clip.add_child(node)
	var op := kind == "op"
	var line := PANEL_LINE_OP if op else PANEL_LINE
	var label := _line_label(_mono if op else _serif, 13 if op else PANEL_SIZE, OPERATOR if op else TRACE_TEXT, line)
	var laid := _wrap_op(text) if op else _wrap_row(text)
	label.text = laid
	label.visible_characters = 0
	label.position.y = (line - label.label_settings.font.get_height(label.label_settings.font_size)) * 0.5
	node.add_child(label)
	if not op:
		_own(label)
	var note := _label(_mono_wide, 11, WIRE_DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.modulate.a = 0.0
	node.add_child(note)
	var row := {"id": id, "kind": kind, "raw": text, "said": said, "node": node, "label": label, "note": note,
		"h": line, "line": line, "size": 13 if op else PANEL_SIZE, "top": 0.0, "y": -1.0, "y_to": 0.0, "alpha": 1.0, "mark": "", "cps": 0.0, "typed_from": _t, "pending": false,
		"done": false, "note_at": INF, "noted": -100.0, "cut": 1.0, "hand": "", "born": _t, "token": 0, "rewriting": false, "rewrite_from": -100.0, "rewrite_for": 0.0}
	var at := _log.size()
	while at > 0 and _log[at - 1].said > said:
		at -= 1
	_log.insert(at, row)
	_measure(row)
	return row


func _wrap_row(text: String) -> String:
	return _wrap(text, _serif, PANEL_SIZE, _ptext, false)


func _wrap_line(row: Dictionary, text: String) -> String:
	if row.kind == "op":
		return _wrap_op(text, row.size)
	if row.kind == "other":
		return _wrap(text, _serif, OTHER_SIZE, _pin - 20.0, false)
	return _wrap_row(text)


func _wrap_op(text: String, size := 13) -> String:
	return _wrap("› " + text, _mono, size, _pin - 20.0, false).replace("\n", "\n  ")


func _measure(row: Dictionary) -> void:
	for label: Label in [row.label, row.note]:
		# "corner" has a thin fill, so its letters carry their own dark edge
		label.label_settings.outline_size = 6 if _corner else 0
		label.label_settings.outline_color = Color(VOID, 0.9)
	var lines: int = row.label.text.count("\n") + 1
	var note_line := 15.0
	if not row.hand.is_empty():
		row.note.text = _wrap(row.hand, _sans, HAND_SIZE, _pin - 40.0 if _corner else _pnote, false)
		note_line = 23.0
	var note_lines: int = row.note.text.count("\n") + 1
	if row.kind == "other":
		row.note.position = Vector2(0.0, 6.0)
		row.note.custom_minimum_size.x = 0.0
		row.label.position.y = row.top + (row.line - _serif.get_height(OTHER_SIZE)) * 0.5
		row.h = row.top + lines * row.line + 6.0
		return
	row.note.position = Vector2(_pin - _pnote, 10.0)
	row.note.custom_minimum_size.x = _pnote
	if _corner and row.note.get_minimum_size().x > 0.0 and _mono_wide.get_multiline_string_size(row.note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > 34.0:
		row.note.position.y = lines * PANEL_LINE - 1.0
		row.h = lines * PANEL_LINE + note_lines * note_line + 2.0
	else:
		row.h = maxf(lines * row.line, note_lines * note_line + 8.0)


func _drop_rows(which: Callable) -> void:
	var gone := 0.0
	for i in range(_log.size() - 1, -1, -1):
		var row := _log[i]
		if which.call(row):
			_log.remove_at(i)
			_discard(row.node)
			row.token += 1
			gone += row.h
			for later in range(i, _log.size()):
				_log[later].y -= row.h
	_log_scroll = maxf(0.0, _log_scroll - gone)


func _row_of(id: int) -> Dictionary:
	for row in _log:
		if row.id == id and id > 0:
			return row
	return {}


func _log_operator(text: String) -> void:
	_spot = {}
	_spot_until = INF
	var row := _add_row(0, "op", text, _t)
	row.cps = OPERATOR_CPS
	var ops := _log.filter(func(r: Dictionary) -> bool: return r.kind == "op")
	if ops.size() > OPERATOR_MAX:
		var oldest: Node = ops[0].node
		_drop_rows(func(r: Dictionary) -> bool: return r.node == oldest)


## trace_add: the line may already be here (word() came first), may be about to be typed
## (word() comes next), or may be something you said while you thought nobody was reading.
func _log_thought(id: int, text: String, recovered: bool) -> void:
	if _aloud_adding:
		_add_row(id, "thought", text, _t)
		return
	if recovered and _captured():
		_take(_add_row(id, "thought", text, _t), 0.7 if _corner else 0.56, true)
		return
	for i in range(_log.size() - 1, -1, -1):
		var row := _log[i]
		if row.kind == "thought" and row.id == 0 and row.raw == text:
			row.id = id
			if row.done:
				row.note_at = _t + 0.15
			return
	if _captured():
		for said in _free_said:
			if said.text == text:
				_free_said.erase(said)
				_take(_add_row(id, "thought", text, said.t), 0.55)
				return
	var row := _add_row(id, "thought", text, _t)
	row.pending = true


## The line word() should type into, or {} when the thought is free.
func _row_for_word(text: String) -> Dictionary:
	_spot = {}
	_spot_until = INF
	_word_row = {}
	for row in _log:
		if row.pending and row.raw == text:
			row.pending = false
			_word_row = row
	if _word_row.is_empty():
		if _captured():
			_word_row = _add_row(0, "thought", text, _t)
			var loose := _log.filter(func(r: Dictionary) -> bool: return r.kind == "thought" and r.id == 0)
			if loose.size() > 3:
				var oldest: Node = loose[0].node
				_drop_rows(func(r: Dictionary) -> bool: return r.node == oldest)
		else:
			_free_said.append({"text": text, "t": _t})
			if _free_said.size() > 40:
				_free_said.pop_front()
	return _word_row


## How much of a line has been thought so far; -1 is all of it, and then they mark it.
func _type_row(row: Dictionary, chars: int) -> void:
	if row.is_empty() or row.done:
		return
	row.label.visible_characters = chars
	if chars < 0:
		row.done = true
		row.note_at = _t + 0.2


func _note_row(row: Dictionary, note: String, kind: String) -> void:
	if row.is_empty():
		return
	row.note.text = _wrap(note, _mono_wide, 11, _pnote, false)
	if not row.hand.is_empty():
		row.hand = ""
		row.note.visible_characters = -1
		row.note.label_settings.font = _mono_wide
		row.note.label_settings.font_size = 11
	row.mark = kind
	row.noted = _t
	row.born = _t
	row.label.label_settings.font_color = WIRE_DIM if kind == "gap" or kind == "sys" else INK if kind == "flag" else TRACE_TEXT
	_measure(row)


## The tell of a planted thought, as it looks inside the panel.
func _row_ghost(row: Dictionary) -> void:
	if row.is_empty():
		return
	var ghost := Control.new()
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.set_meta("ghost", true)
	row.node.add_child(ghost)
	for layer_color: Color in [Color(OPERATOR, 0.7), row.label.label_settings.font_color]:
		var copy := _line_label(_serif, PANEL_SIZE, layer_color)
		copy.text = row.label.text
		copy.position = row.label.position + (Vector2(1.8, 1.4) if ghost.get_child_count() == 0 else Vector2.ZERO)
		ghost.add_child(copy)
	ghost.modulate.a = 0.0
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 1.0, 0.05)
	tw.tween_interval(0.16)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.12)
	tw.tween_callback(ghost.queue_free)


## Someone else types over one of your lines.
func _rewrite_row(row: Dictionary, to: String, seconds: float) -> void:
	if row.is_empty():
		return
	row.token += 1
	var token: int = row.token
	row.pending = false
	_type_row(row, -1)
	row.raw = to
	row.rewrite_from = _t
	row.rewrite_for = seconds
	_look = row
	_look_until = _t + seconds + 1.4
	var from: String = row.label.text.replace("\n", " ")
	row.rewriting = true
	while _t - row.rewrite_from < seconds:
		# wrapped afresh each time, so the panel may change shape meanwhile
		row.label.text = _scrambled(_wrap_row(from), _wrap_row(to), (_t - row.rewrite_from) / seconds)
		await _tick
		if row.token != token:
			return
	row.rewriting = false
	row.label.text = _wrap_row(to)
	_measure(row)


## scramble_thought in the panel: every other line goes dark and this one grows.
func _scramble_row_thought(to: String, seconds: float) -> void:
	if not _captured():
		return
	if _word_row.is_empty() or not _word_row in _log:
		_word_row = _add_row(0, "thought", " ", _t)
	_spot = _word_row
	_spot_until = INF
	_word_row.label.label_settings.font_color = INK
	_rewrite_row(_word_row, to, seconds)
	_look = {}


# --- everything you ever said

## The story's own list, `{text, gap}`, oldest first, runs through the panel in `seconds` and stops
## dead at the first gap, which lights up. Give the whole list again and it goes on from there to the
## next one (`pass: true` on a gap: run past it), or give only what comes next. say_aloud() puts
## its words into the gap that is lit. It stays until something new comes into the trace, a cut, or
## trace_clear(). Returns which line it stopped at, -1 if there was no gap left or it was cut off.
func trace_run(lines: Array, seconds: float) -> int:
	_run_token += 1
	var token := _run_token
	if _run.is_empty() or _run.gaps:
		_run = {"gaps": false, "lines": [], "base": 0, "next": 0, "at": 0.0, "until": INF, "from": null}
	# the same list again: the same array, or one that begins with everything there has been. One
	# or two lines are not enough to tell, because two gaps can look alike
	var had: int = _run.next - _run.base
	var again: bool = is_same(_run.from, lines) and lines.size() >= had
	if not again and had >= 3 and lines.size() >= had:
		again = true
		for i in had:
			again = again and lines[i].text == _run.lines[_run.base + i].text
	_run.from = lines
	if not again:
		_run.base = _run.lines.size()
		_run.next = _run.base
	for i in range(_run.lines.size() - _run.base, lines.size()):
		_run.lines.append(_run_line(lines[i]))
	var stop: int = _run.lines.size()
	var gap := -1
	for i in range(_run.next, stop):
		if _run.lines[i].gap and not lines[i - _run.base].get("pass", false):
			gap = i
			stop = i + 1
			break
	var from: float = _run.at
	var start := _t
	while _t - start < seconds:
		_run.at = lerpf(from, stop, (_t - start) / seconds)
		await _tick
		if token != _run_token:
			return -1
	_run.at = float(stop)
	_run.next = stop
	if gap >= 0:
		_run.lines[gap].lit = _t
	if seconds <= 0.0:
		_snap = true
		_step_panel(0.0)
	return gap - _run.base if gap >= 0 else -1


## Every time you kept something from them, one after another: the panel opens on the whole list
## (`lines` as in trace_run), goes back to the start of it, and each gap lights up and stays lit.
## gap_lit is sent for each. `each` is how long one gets at most: all of them together never take
## longer than GAPS_FOR. It closes by itself a little later, or as soon as something new comes.
func gaps_light(each: float = 0.35, lines: Array = []) -> void:
	var gaps: Array[int] = []
	var all := []
	for i in lines.size():
		all.append(_run_line(lines[i]))
		if all[i].gap:
			gaps.append(i)
	_run_end()
	var token := _run_token
	if gaps.is_empty():
		return
	_run = {"gaps": true, "lines": all, "base": 0, "next": all.size(), "at": 0.0, "until": INF, "from": null}
	var one := minf(each, GAPS_FOR / (gaps.size() + 1))
	if one <= 0.0:
		_snap = true
		_step_panel(0.0)
	var start := _t
	for n in gaps.size():
		# the one that lights up is never at the edge of what can be seen
		while _t - start < one * (n + 1):
			var p := (_t - start) / one - 1.0
			var here := float(gaps[clampi(int(floorf(p)), 0, gaps.size() - 1)])
			var next := float(gaps[clampi(int(floorf(p)) + 1, 0, gaps.size() - 1)])
			_run.at = lerpf(here, next, smoothstep(0.0, 1.0, fposmod(p, 1.0))) if p >= 0.0 else float(gaps[0])
			await _tick
			if token != _run_token:
				return
		_run.lines[gaps[n]].lit = _t
		gap_lit.emit(n)
		if token != _run_token:
			return
	_run.until = _t + 2.4
	if one > 0.0:
		await _wait(one)


func _run_line(from: Dictionary) -> Dictionary:
	return {"text": str(from.get("text", "")), "gap": bool(from.get("gap", false)), "lit": -1.0, "filled": "", "made": [], "words": PackedStringArray()}


func _run_end() -> void:
	_run_token += 1
	if not _run.is_empty():
		_run = {}
		_run_view.queue_redraw()
		_run_small.queue_redraw()


## The gap that is lit and still has nothing in it, or -1.
func _run_open_gap() -> int:
	if _run.is_empty() or _run.gaps:
		return -1
	var last: int = _run.next - 1
	return last if last >= 0 and _run.lines[last].lit >= 0.0 and _run.lines[last].filled.is_empty() else -1


## How its lines are set: [font, size, line, width].
func _run_style() -> Array:
	if _layout == "classic":
		return [_mono, 11, 15.0, TRACE_WIDTH - TRACE_PAD * 2.0]
	if _run.gaps:
		return [_serif, GAPS_SIZE, GAPS_LINE, _pin - 16.0]
	return [_serif, PANEL_SIZE, PANEL_LINE, _ptext]


## Opened on every gap at once, the panel is as tall as the list, up to most of the screen.
func _run_view_height() -> float:
	var style := _run_style()
	var tall := 0.0
	for line in _run.lines:
		tall += _run_words(line, style).size() * GAPS_LINE
	return minf(tall, (_hud.size.y - 150.0) if _corner else 300.0)


func _run_words(line: Dictionary, style: Array) -> PackedStringArray:
	var text: String = line.text if line.filled.is_empty() else line.filled
	var made := [text, style[1], style[3]]
	if line.made != made:                    # measured once, not every frame
		line.made = made
		line.words = _wrap(text, style[0], style[1], style[3], false).split("\n")
	return line.words


## The top of every line, before scrolling, and the end of the last one.
func _run_tops() -> PackedFloat64Array:
	var style := _run_style()
	var tops := PackedFloat64Array([0.0])
	for line in _run.lines:
		tops.append(tops[-1] + _run_words(line, style).size() * style[2])
	return tops


func _run_scroll(tops: PackedFloat64Array, view: float) -> float:
	var whole := int(_run.at)
	var part: float = _run.at - whole
	var at := lerpf(tops[mini(whole, tops.size() - 1)], tops[mini(whole + 1, tops.size() - 1)], part)
	if _run.gaps:
		# the one lighting up is a third of the way down
		return clampf(at - view * 0.36, 0.0, maxf(0.0, tops[-1] - view))
	return at - view                         # what has been read last is at the bottom, where the box opens


func _run_top(index: int) -> float:
	var tops := _run_tops()
	return tops[index] - _run_scroll(tops, _log_view)


func _draw_run(on: Control) -> void:
	if _run.is_empty() or (on == _run_small) != (_layout == "classic"):
		return
	var style := _run_style()
	var font: Font = style[0]
	var tops := _run_tops()
	var scroll := _run_scroll(tops, on.size.y)
	var left := 0.0 if on == _run_small else 8.0
	var drop: float = (style[2] - font.get_height(style[1])) * 0.5 + font.get_ascent(style[1])
	# the light first, so that it is behind the words of the lines beside it
	for words_now: bool in [false, true]:
		for i in _run.lines.size():
			var y := tops[i] - scroll
			var h := tops[i + 1] - tops[i]
			if y + h <= 0.0 or y >= on.size.y:
				continue
			var line: Dictionary = _run.lines[i]
			var seen := clampf(1.0 + y / 14.0, 0.0, 1.0) * clampf(1.0 + (on.size.y - y - h) / 14.0, 0.0, 1.0)
			var hole: bool = line.gap and line.filled.is_empty()
			var lit: bool = hole and line.lit >= 0.0
			var flash := clampf(1.0 - (_t - line.lit) / 0.45, 0.0, 1.0) if lit else 0.0
			if not words_now:
				if lit:
					# nothing to read here, and now they can see that
					var band := Rect2(0.0, y + 1.0, on.size.x, h - 2.0)
					for ring in 3:
						on.draw_rect(band.grow(2.0 + ring * 3.0), Color(COLD_GLOW, (0.07 + 0.12 * flash) * seen))
					on.draw_rect(band, Color(COLD_GLOW.lerp(COLD, flash), (0.34 + 0.6 * flash) * seen))
					on.draw_rect(Rect2(0.0, y + 1.0, 3.0, h - 2.0), Color(COLD, seen))
				continue
			var color := WIRE_DIM if hole else INK if line.gap else TRACE_TEXT
			if lit:
				color = VOID if flash > 0.3 else INK
			elif _run.gaps:
				color = Color(color, 0.72)
			var words := _run_words(line, style)
			for k in words.size():
				var at := Vector2(left, y + k * style[2] + drop)
				if _corner and not lit:
					on.draw_string_outline(font, at, words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, style[1], 6, Color(VOID, 0.9 * seen))
				on.draw_string(font, at, words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, style[1], Color(color, color.a * seen))


# --- a free thought being taken

func _take(row: Dictionary, height: float, hidden := false) -> void:
	# one you had hidden is still in the voice you hid it in
	var label := _label(_serif_italic, UNDER_SIZE, WIRE, 8) if hidden else _label(_serif, WORD_SIZE, INK, 8)
	var style := label.label_settings
	label.text = _wrap(row.raw, style.font, style.font_size, WORD_WIDTH, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.modulate.a = 1.0 if height >= WORD_AT else 0.0      # one that was still on screen does not fade in
	_taking_root.add_child(label)
	_own(label)
	var box := label.get_minimum_size()
	# those already waiting to go are lower down; this one appears above them
	var stack := 0
	for other in _taking:
		stack = maxi(stack, other.stack + 1)
	var at := Vector2((_hud.size.x - box.x) * 0.5, _hud.size.y * height - box.y * 0.5 - (stack % 6) * 56.0)
	label.position = at
	row.done = true                        # nothing types it; it arrives
	_taking.append({"row": row, "label": label, "from": at, "box": box, "t": _t, "stack": stack, "mark": 0.0,
		"shown": label.modulate.a > 0.0})


func _step_taking() -> void:
	if _taking.is_empty():
		return
	for i in range(_taking.size() - 1, -1, -1):
		var it := _taking[i]
		var age: float = _t - it.t
		var label: Label = it.label
		if not is_instance_valid(it.row.node) or it.row.node.is_queued_for_deletion():
			label.queue_free()             # its line has already gone off the top
			_taking.remove_at(i)
			continue
		if not it.shown:
			label.modulate.a = clampf(age / 0.22, 0.0, 1.0)
		it.mark = clampf((age - 0.22) / 0.33, 0.0, 1.0)
		if age < TAKE_HOLD:
			continue
		var q := clampf((age - TAKE_HOLD) / TAKE_FALL, 0.0, 1.0)
		q = q * q * q
		var row: Dictionary = it.row
		var there: Vector2 = _log_clip.global_position + Vector2(8.0, row.y - _log_scroll) + row.label.position
		label.position = it.from.lerp(there, q)
		label.scale = Vector2.ONE * lerpf(1.0, float(PANEL_SIZE) / label.label_settings.font_size, q)
		if q >= 1.0:
			row.label.visible_characters = -1
			row.note_at = _t + 0.12
			row.noted = _t
			label.queue_free()
			_taking.remove_at(i)
	_taking_root.queue_redraw()


## Before it goes, the thought is marked from left to right, the way you select text.
func _draw_taking() -> void:
	for it in _taking:
		if it.mark <= 0.0:
			continue
		var label: Label = it.label
		var size: Vector2 = it.box * label.scale
		_taking_root.draw_rect(Rect2(label.position - Vector2(5, 1) * label.scale, Vector2((size.x + 10.0) * it.mark, size.y + 2.0)), Color(COLD_GLOW, 0.26))


# --- every frame

func _step_panel(delta: float) -> void:
	for row in _log:
		if row.pending:
			row.pending = false            # no word() followed: it is written in by itself
			row.cps = 110.0
			row.typed_from = _t
		if row.cps > 0.0 and not row.done:
			var n := int((_t - row.typed_from) * row.cps) + (3 if row.kind == "op" else 1)
			_type_row(row, n if n < row.label.text.length() else -1)
	if not _trace_shown:
		return

	_fit_panel()
	var snapped := _snap
	var ease_fast := 1.0 if _snap else 1.0 - exp(-delta * 13.0)
	_snap = false
	_panel_open = minf(1.0, _panel_open + delta / 0.8)
	# lines
	var y := 0.0
	for row in _log:
		row.y = y if row.y < 0.0 else lerpf(row.y, y, ease_fast)
		row.node.position.y = row.y - _log_scroll
		row.node.visible = _run.is_empty()
		row.y_to = y
		y += row.h
	var bottom := y
	if not _capture_off and (_log.is_empty() or _log[-1].kind == "op"):
		y += PANEL_LINE                    # the cursor waits on a line of its own
	# how tall: six lines; fewer while a choice is open below them, two when it is set aside
	var aside := not _captured() or (_asking() and not _choice_titled and not (_corner and _choice_small))
	var asking := _asking() and _choice_titled and _captured()
	_inline_h = lerpf(_inline_h, _inline_full if asking else 0.0, ease_fast)
	if not asking and _inline_h < 0.5:
		_inline_h = 0.0
	var view := PANEL_LINE * _plines
	if _run.get("gaps", false):
		view = _run_view_height()
	elif aside:
		view = PANEL_LINE * 2.0
	elif asking:
		view = maxf(PANEL_LINE * (2.0 if _corner else 3.0), view - _inline_full)
	if _corner:
		if (aside or asking) and not _log.is_empty():
			view = maxf(view, minf(_log[-1].h, PANEL_LINE * 4.0))    # never half a thought
		var fits := _corner_view(view, bottom)
		if fits < view:
			y = bottom                         # no room for the waiting cursor
			view = fits
	var solid := SOLID if _is_read(view, asking) else 0.0
	if _solid != solid:
		_solid = lerpf(_solid, solid, ease_fast) if absf(_solid - solid) > 0.004 else solid
		_trace.queue_redraw()
	_log_view = view if _log_view <= 0.0 and not _corner else lerpf(_log_view, view, ease_fast)
	var shown := clampf((_log_view + _inline_h) / 20.0, 0.0, 1.0) if _corner else 1.0
	_log_clip.modulate.a = shown
	var scroll := maxf(0.0, y - _log_view)
	if not _look.is_empty():
		if _t > _look_until or not _look in _log:
			_look = {}
		else:
			scroll = clampf(_look.y - _log_view * 0.5 + _look.h * 0.5, 0.0, scroll)
	_log_scroll = lerpf(_log_scroll, scroll, ease_fast)

	_panel_h = PANEL_HEAD + 15.0 * shown + _log_view + _inline_h
	var rise := pow(1.0 - _panel_open, 3.0) * 46.0
	_panel.size = Vector2(_pw, _panel_h)
	if _corner:
		_panel.position = Vector2(roundf(_hud.size.x - EDGE - _pw + rise), 22.0)
	else:
		_panel.position = Vector2(roundf((_hud.size.x - _pw) * 0.5), roundf(_hud.size.y - PANEL_BOTTOM - _panel_h + rise))
	_panel.modulate.a = smoothstep(0.0, 1.0, _panel_open)
	_log_clip.size = Vector2(_pin + 16.0, _log_view)
	_trace_list.visible = _run.is_empty()
	_run_small.visible = not _run.is_empty()
	_run_view.size = _log_clip.size
	_run_view.queue_redraw()
	_run_small.queue_redraw()
	_inline.position = Vector2(PANEL_PAD - 8.0, PANEL_HEAD + 6.0 + _log_view + 4.0)
	_inline.size = Vector2(_pin + 16.0, maxf(0.0, _inline_h - 4.0))
	_inline.visible = _inline_h > 1.0
	_inline.modulate.a = smoothstep(0.2, 1.0, _inline_h / maxf(_inline_full, 1.0))
	if _layout != "classic":
		_classic_left.modulate.a = 0.0 if snapped else maxf(0.0, _classic_left.modulate.a - delta / 0.6)

	_step_rows(1.0 if snapped else 1.0 - exp(-delta * 7.0), snapped)
	_step_head()
	_step_taking()
	_apply_view()
	_panel.queue_redraw()
	_log_clip.queue_redraw()
	_inline.queue_redraw()


## Are there words in the panel now? Folded to its header, or open with only the cursor in it, there are not.
func _is_read(view: float, asking: bool) -> bool:
	if not _run.is_empty():
		return true
	if _layout == "classic":
		return not _trace_items.is_empty()
	return asking or view > 0.0 and _log.any(func(r: Dictionary) -> bool: return not _corner or r.born >= _new_from)


## Opens the panel of "corner"; `all` shows what was there before as well as what is new.
func _wake_panel(all: bool) -> void:
	_awake_until = maxf(_awake_until, _t + 3.0)
	if all:
		_new_from = -INF


## How tall the lines of "corner" may be now: as tall as what is new, or nothing at all.
func _corner_view(full: float, bottom: float) -> float:
	if not _run.is_empty():
		_awake_until = _t
		_new_from = _t
		return full
	var changing := not _spot.is_empty() or not _taking.is_empty() or (_asking() and _choice_titled) or not _question.is_empty()
	for row in _log:
		if not row.done:
			# longer lines stay longer
			_awake_until = maxf(_awake_until, _t + 3.0 + row.raw.length() * 0.03)
		elif row.rewriting or _t - row.noted < 0.1:
			changing = true
			_new_from = minf(_new_from, row.born)
	if not _look.is_empty():
		changing = true
		_new_from = -INF
	if changing:
		_wake_panel(not _spot.is_empty())
	if _t > _awake_until:
		_new_from = _t
		return 0.0
	if _asking() and _choice_titled:
		return full                        # what you are answering stays in view
	for row in _log:
		if row.born >= _new_from:
			return clampf(bottom - row.y_to, minf(PANEL_LINE_OP, full), full)
	return minf(PANEL_LINE, full)


func _step_rows(ease_slow: float, at_once := false) -> void:
	if _t > _spot_until:
		_spot_until = INF
		_spot = {}
	var newest := {}
	for row in _log:
		if row.kind == "thought":
			newest = row
	for i in _log.size():
		var row := _log[i]
		var fresh: bool = is_same(row, newest) or i == _log.size() - 1
		var alpha := 1.0 if fresh or is_same(row, _look) else 0.66
		if row.mark == "flag" or row.kind == "other":
			alpha = maxf(alpha, 0.85)
		if row.kind == "op" and i < _log.size() - 1:
			alpha = 0.5
		alpha = lerpf(alpha, 1.0, 0.7 * _watch)
		if _capture_off and row.said <= _off_since:
			alpha = 0.38
		if not _spot.is_empty():
			alpha = 1.0 if is_same(row, _spot) else 0.05
		row.alpha = lerpf(row.alpha, alpha, ease_slow)
		# narrow, lines have uneven heights: one that would be cut by the top edge fades instead
		row.cut = 1.0
		if _corner and i < _log.size() - 1:
			row.cut = clampf(1.0 + (row.y - _log_scroll + 2.0) / 12.0, 0.0, 1.0)
		row.node.modulate.a = row.alpha * row.cut
		var grow := 1.0
		if is_same(row, _spot):
			grow = clampf((_pin - 16.0) / maxf(row.label.get_minimum_size().x, 1.0), 1.0, float(WORD_SIZE) / PANEL_SIZE)
		if row.kind == "other":
			grow = 1.0
		row.label.pivot_offset = Vector2(0.0, row.h)
		row.label.scale = row.label.scale.lerp(Vector2.ONE * grow, 1.0 if at_once else ease_slow * 0.8)
		row.note.modulate.a = clampf((_t - row.note_at) / 0.25, 0.0, 1.0)
		var settled := clampf((_t - maxf(row.noted, row.note_at)) / 0.7, 0.0, 1.0)
		row.note.label_settings.font_color = INK.lerp(VOICE_B if not row.hand.is_empty() else NEXT if row.kind == "other" else FLAG if row.mark == "flag" else WIRE_DIM, settled)


func _clock_instead() -> bool:
	return _corner and _capture_off and not _where_name.is_empty()


## What the word at the right end of the header takes, with the light or without it.
func _head_right() -> float:
	if not _capture_off:
		return 34.0
	return _clock.get_minimum_size().x + PANEL_PAD + 14.0 if _clock.visible and _clock_instead() else 146.0


func _step_head() -> void:
	var title := _head_text
	if _capture_off or title.is_empty() or title in _status.text:
		title = _status.text
	elif not _status.text.is_empty():
		title += "  ·  " + _status.text
	_panel_name.text = title
	_panel_name.position.x = PANEL_PAD
	var clock := _clock.get_minimum_size().x + 14.0 if _clock.visible else 0.0
	# narrow, with everything else showing, the number takes the place of the word that says why
	var instead := _clock.visible and _clock_instead()
	var room := _pw - PANEL_PAD - (_head_right() if _capture_off else 34.0 if not _where_name.is_empty() else 92.0) - (0.0 if instead else clock)
	if not _where_name.is_empty():
		room -= WHERE_SIZE.x + 8.0
	if _flags_of > 0:
		room -= _flags.get_minimum_size().x + 20.0
	_panel_name.size.x = minf(_panel_name.label_settings.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 2.0, room)
	_panel_sub.position.x = PANEL_PAD + _panel_name.size.x + 18.0
	_panel_sub.visible = _panel_sub.position.x + _panel_sub.get_minimum_size().x < _pw - (150.0 if _capture_off else 95.0) - clock and _where_name.is_empty() and _flags_of <= 0
	var live := 0.0 if _capture_off else _watch
	# the two rooms say it better than the word does
	_panel_watch.text = ("" if instead else _head_text) if _capture_off else "watched" if _where_name.is_empty() else ""
	_panel_watch.label_settings.font_color = WIRE_DIM.lerp(COLD, minf(1.0, live * 1.4))
	if _clock.visible:
		var right := _pw - PANEL_PAD - 16.0
		if not _where_name.is_empty():
			right = _pw - _head_right() - WHERE_SIZE.x - 14.0 if not instead else _pw - PANEL_PAD
		elif not _panel_watch.text.is_empty():
			right -= _mono.get_string_size(_panel_watch.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			right -= 14.0
		_clock.position = Vector2(right - _clock.get_minimum_size().x, (PANEL_HEAD - _clock.get_minimum_size().y) * 0.5)
	_panel_name.label_settings.font_color = WIRE_DIM if _capture_off else WIRE.lerp(COLD, live)


func _draw_panel() -> void:
	var size := _panel.size
	var live := 0.0 if _capture_off else _watch
	var quiet := 0.5 if _capture_off else 1.0
	if live > 0.0:
		# cold light round the box
		for ring in 5:
			_panel.draw_rect(Rect2(Vector2.ZERO, size).grow(2.0 + ring * 4.0), Color(COLD_GLOW, 0.055 * live))
	_panel.draw_rect(Rect2(Vector2.ZERO, size), Color(VOID, maxf(_solid, (0.5 if _corner else 0.8) * lerpf(0.75, 1.0, quiet))))
	var edge := Color(WIRE_DIM, 0.6 * quiet).lerp(COLD, 0.85 * live)
	var other := 1.0 - smoothstep(3.5, 5.5, _t - _other_at)
	if other > 0.0:
		for ring in 5:
			_panel.draw_rect(Rect2(Vector2.ZERO, size).grow(2.0 + ring * 4.0), Color(NEXT, 0.04 * other))
		edge = edge.lerp(NEXT, other)
	_panel.draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), edge, false, 1.0)
	if size.y > PANEL_HEAD + 3.0:
		_panel.draw_rect(Rect2(1, PANEL_HEAD, size.x - 2, 1), Color(edge, edge.a * 0.45))
	# the light
	var at := Vector2(size.x - PANEL_PAD - 5.0, 14.5)
	if live > 0.0:
		var breath := 0.75 + 0.25 * sin(_t * 2.1) * sin(_t * 0.83 + 1.0)
		for ring in 4:
			_panel.draw_circle(at, 5.0 + ring * 3.0, Color(COLD_GLOW, 0.14 * live * breath), true, -1.0, true)
		_panel.draw_circle(at, 3.5, Color(COLD, minf(1.0, live * 1.6) * breath), true, -1.0, true)
	if not _capture_off:
		_panel.draw_arc(at, 3.5, 0.0, TAU, 20, Color(WIRE_DIM.lerp(COLD, live), 0.9), 1.0, true)


func _draw_log() -> void:
	if not _run.is_empty():
		return
	var width := _log_clip.size.x
	var clear := Color(COLD_GLOW, 0.0)
	# they read upwards from your newest thought
	if _watch > 0.0 and not _capture_off and _spot.is_empty():
		var thoughts := _log.filter(func(r: Dictionary) -> bool: return r.kind == "thought")
		if not thoughts.is_empty():
			var step := int((_t - _watch_since) / 0.8) % mini(thoughts.size(), 6)
			var row: Dictionary = thoughts[thoughts.size() - 1 - step]
			var top: float = row.y - _log_scroll
			var band := Color(COLD_GLOW, 0.24 * _watch)
			_log_clip.draw_polygon([Vector2(0, top), Vector2(width, top), Vector2(width, top + row.h), Vector2(0, top + row.h)],
					[band, clear, clear, band])
	for row in _log:
		var top: float = row.y - _log_scroll
		if row.kind == "other":
			# not in your colour, not on your margin
			var lit: float = row.alpha * row.cut
			_log_clip.draw_polygon([Vector2(0, top + 2), Vector2(width, top + 2), Vector2(width, top + row.h - 2), Vector2(0, top + row.h - 2)],
					[Color(NEXT, 0.2 * lit), Color(NEXT, 0.03 * lit), Color(NEXT, 0.03 * lit), Color(NEXT, 0.2 * lit)])
			_log_clip.draw_rect(Rect2(0, top + 2.0, 3, row.h - 4.0), Color(NEXT, lit))
			if not row.done:
				_draw_caret(row, row.label.visible_characters, NEXT)
		if row.mark == "flag" and _spot.is_empty():
			_log_clip.draw_rect(Rect2(0, top + 4.0, 2, row.h - 8.0), Color(FLAG, 0.9 * row.note.modulate.a * row.cut))
		var age: float = _t - row.rewrite_from
		if age < row.rewrite_for + 0.5 and row.rewrite_for > 0.0:
			# their cursor, in their colour, moving through your words
			var p := clampf(age / row.rewrite_for / 0.7, 0.0, 1.0)
			var out := 1.0 - clampf((age - row.rewrite_for) / 0.5, 0.0, 1.0)
			var tall: float = row.h * row.label.scale.y
			_log_clip.draw_rect(Rect2(0, top + row.h - tall, width, tall), Color(OPERATOR, 0.09 * out))
			_draw_caret(row, int(p * row.label.text.length()), Color(OPERATOR, 0.95 * out))
	if _capture_off or _inline_h > 4.0 or not _spot.is_empty():
		return
	# your cursor
	var blink := 0.75 if fmod(_t, 1.06) < 0.6 else 0.12
	if _log.is_empty() or _log[-1].kind == "op":
		var y := 0.0 if _log.is_empty() else float(_log[-1].y + _log[-1].h)
		_log_clip.draw_rect(Rect2(8, y - _log_scroll + 5.0, 9, 21), Color(WIRE, blink))
	elif _look.is_empty():
		var last: Dictionary = _log[-1]
		var typing: bool = last.label.visible_characters >= 0
		_draw_caret(last, last.label.visible_characters if typing else last.label.text.length(), Color(WIRE, 0.8 if typing else blink))


func _draw_caret(row: Dictionary, chars: int, color: Color) -> void:
	var label: Label = row.label
	var before := label.text.left(chars)
	var line := before.count("\n")
	var settings := label.label_settings
	var x := settings.font.get_string_size(before.substr(before.rfind("\n") + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, settings.font_size).x
	var zoom := label.scale.x
	var bottom: float = row.y - _log_scroll + row.h - (row.h - row.top - (line + 1) * row.line) * zoom
	_log_clip.draw_rect(Rect2(8.0 + (x + 3.0) * zoom, bottom - 26.0 * zoom, 9.0 * zoom, 21.0 * zoom), color)


# --- the choice, opening at the cursor

func _fill_inline(says: PackedStringArray, missing: Array) -> void:
	_inline_from = [says, missing]
	var words: bool = _form.get("words", false)
	var y := 2.0
	for i in 3:
		var none: bool = i in _form.get("none", [])
		var empty: bool = i in _form.get("empty", [])
		var gone := i in missing
		var key := _inline_keys[i]
		var say := _inline_says[i]
		var tag := _inline_tags[i]
		for part: Control in [key, say, tag]:
			part.visible = not none
		_inline_buttons[i].visible = not gone and not none
		_inline_buttons[i].disabled = empty
		_inline_buttons[i].mouse_default_cursor_shape = Control.CURSOR_ARROW if empty else Control.CURSOR_POINTING_HAND
		_inline_rules[i].visible = gone and not none
		if none:
			continue
		var named := i == 2 and words                 # key 3 with its name over what you would hide
		say.text = "" if gone or empty else _key_name if i == 2 and not words else _wrap_inline(says[i])
		tag.text = "" if empty else _key_name if named else ["think it", "think something smaller", "leaves a gap"][i]
		tag.label_settings.font_size = NAME_SIZE if named else 11
		tag.label_settings.font_color = _key_color(INK) if named else WIRE_DIM
		key.label_settings.font_size = BOX_KEY if _form.get("box", false) else 12
		if i == 2:
			say.label_settings.font_color = _key_color(Color(WIRE, 0.85))
		# narrow: what each one is goes above it, as in the classic choice, not beside it
		var top := 0.0 if not _corner else 22.0 if named else 15.0
		var h := maxf(1.0, say.text.count("\n") + 1.0) * PANEL_LINE + 2.0 + top
		_inline_buttons[i].position = Vector2(0, y)
		_inline_buttons[i].size = Vector2(_pin + 16.0, h)
		key.position = Vector2(8, y + (5.0 if _corner else 9.0) - (2.0 if _form.get("box", false) else 0.0))
		say.position = Vector2(34, y + 2.0 + top)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _corner else HORIZONTAL_ALIGNMENT_RIGHT
		tag.position = Vector2(34, y + 3.0) if _corner else Vector2(8.0 + _pin - _pnote, y + (8.0 if named else 11.0))
		tag.size.x = _pnote
		_inline_rules[i].position = Vector2(34, y + 18.0 + top)
		_inline_rules[i].size = Vector2(_ptext - 34.0, 1)
		y += h + 3.0
	_inline_full = y + 9.0


func _wrap_inline(text: String) -> String:
	return _wrap(text, _serif, PANEL_SIZE, _pin - 34.0 if _corner else _ptext - 34.0, false)


func _draw_inline() -> void:
	for i in 3:
		var flash := _blink_flash(i)
		if flash > 0.0:
			_inline.draw_rect(Rect2(_inline_buttons[i].position, _inline_buttons[i].size), Color(_blink_color(i), 0.45 * flash))
	if not _form.get("timed", true):
		return
	var y := _inline.size.y - 3.0
	_inline.draw_rect(Rect2(0, y, _inline.size.x, 1), Color(WIRE, 0.14))
	if _asking():
		_inline.draw_rect(Rect2(0, y, _inline.size.x * _inline_left, 2), WIRE)


# ---------- deciding what to do with a thought ----------

## 0 think it, 1 think something smaller, 2 keep it under the words, -1 cancelled.
## Not answering in time is keeping it under.
## Rows whose index is in `missing` have had their words taken out and cannot be picked.
## With `drain`, the rows in `missing` open whole and lose their words after that many seconds,
## letter by letter. They cannot be picked in the meantime either.
func choose(real: String, small: String, seconds: float = 18.0, missing: Array = [], drain: float = 0.0) -> int:
	var says := PackedStringArray([real, small, "leaves a gap in the trace"])
	return await _ask("A THOUGHT IS FORMING", says, true, missing, seconds, 1 if 2 in missing else 2, false, drain)


## One line chosen from a few, in the same frame as choose(). Returns its index, or -1 if
## cancelled. Without a limit it waits for as long as it takes.
## With one, it is an answer given while you go on working: small, low on the left under what
## next door said, deaf to the mouse, and the first line is said for you when time runs out.
## What was said then joins the exchange, so it need not be shown again.
func pick_line(header: String, options: PackedStringArray, limit: float = -1.0) -> int:
	if options.is_empty():
		return -1
	if limit <= 0.0:
		return await _ask(header.to_upper(), options, false, [], 0.0, -1)
	var n := await _ask(header.to_upper(), options, false, [], limit, 0, true)
	if n >= 0:
		_push_door(options[n], true)
		_door_until = maxf(_door_until, _t + 3.0)
	return n


## Something you say back to next door that is not a choice: one line, waiting for its key for as
## long as it takes. Small and deaf to the mouse, like a reply with a limit. It then stands
## under what was said for `linger` seconds. True once said, false if cancelled.
func say_back(text: String, linger: float = 4.0) -> bool:
	var n := await _ask("", PackedStringArray([text]), false, [], 0.0, -1, true)
	if n < 0:
		return false
	_push_door(text, true)
	_door_until = maxf(_t + linger, _door_free_at)
	return true


## The box with three keys, with what would be hidden written beside key 3. `rows` holds three
## things: words; "" for a row with its number and nothing beside it; or null for no row at all.
## Only words can be picked. Time up is key 3; limit = 0 is no limit, and no bar. -1 if cancelled.
func box(rows: Array, limit: float = 18.0) -> int:
	return await _ask_box(rows, limit, {})


## The box that lets only key 1 through. Key 3, or `idle` seconds without a key: the row blinks
## once, `refused` is called, and the box stays open. True when key 1 has been pressed, false if a
## cut, reset() or another choice took the box away.
func box_until_said(rows: Array, idle: float, refused: Callable) -> bool:
	return await _ask_box(rows, 0.0, {"stay": true, "idle": idle, "refused": refused}) == 0


func _ask_box(rows: Array, limit: float, form: Dictionary) -> int:
	var says := PackedStringArray()
	var none := []
	var empty := []
	for i in 3:
		var what: Variant = rows[i] if i < rows.size() else null
		says.append("" if what == null else str(what))
		if what == null:
			none.append(i)
		elif says[i].is_empty():
			empty.append(i)
	var late := 2
	while late > 0 and (late in none or late in empty):
		late -= 1
	form.merge({"box": true, "words": true, "none": none, "empty": empty, "timed": limit > 0.0})
	return await _ask("A THOUGHT IS FORMING", says, true, [], limit, late, false, 0.0, form)


## What key 3 is called, from now on and through every cut: "next door", in its yellow, together
## with what stands beside it; or "keep it under", as at the start. reset() goes back to that.
func third_key(what: String) -> void:
	_key_name = KEEP if what.is_empty() else what


func _key_color(plain: Color) -> Color:
	return plain if _key_name == KEEP else NEXT


## While this is on, the box of reply() opens as low as it can, so that it is not on something you
## have in front of you to read. For the boxes that open after it; off again with false, or a cut.
func reply_low(on: bool) -> void:
	_reply_low = on


## What you say back to next door: one to three lines, all of them yellow, no wrong ones. Small and
## low on the left, and you can go on walking. Without a limit it waits for ever; with one, the
## first line is said for you. It then stands with what was said. -1 if cancelled.
func reply(rows: Array, limit: float = 0.0) -> int:
	var says := PackedStringArray(rows)
	if says.is_empty():
		return -1
	var n := await _ask("", says, false, [], limit, 0, true, 0.0, {"tell": true})
	if n >= 0:
		_push_door(says[n], true, true)
		_door_read = maxf(_door_read, _t + 1.0)
		_door_until = maxf(_door_until, _t + 3.0)
	return n


## titled: rows carry the headings of choose(), and the third is set quietly.
## form: "none" and "empty" are rows that are not there and rows with only a number, "words" puts
## the hidden thought itself on the third row, "tell" is a reply(), "stay", "idle" and "refused"
## are box_until_said().
func _ask(header: String, says: PackedStringArray, titled: bool, missing: Array, seconds: float, too_late: int, small := false, drain := 0.0, form := {}) -> int:
	cancel_choice()
	_key_gone()
	form.merge({"none": [], "empty": [], "timed": seconds > 0.0 or titled})
	_form = form
	_blinks.fill(-100.0)
	_choice_small = small
	_choice_low = REPLY_LOW if small and _reply_low else 0.0
	_choice_width = TELL_WIDTH if form.has("tell") else REPLY_WIDTH if small else CHOICE_WIDTH
	_place_choice(_choice_aside())
	_choice_panel.add_theme_stylebox_override("panel", _box(Color(VOID, SOLID), Color(WIRE_DIM, 0.45 if small else 0.7), 10 if small else 14, 9 if small else 13))
	# deaf to the mouse: a click is still a click in the world
	_choice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if small else Control.MOUSE_FILTER_STOP
	var mine := {"answer": null, "missing": missing + form.none + form.empty, "count": says.size(), "knocked": false, "quiet": _t}
	_choice = mine
	# lost thoughts are only seen to be lost after `drain` seconds; they can never be picked
	var gone_now: Array = [] if drain > 0.0 else missing
	var asked := titled and not _question.is_empty()
	_choice_header.text = "› " + _question if asked else header
	_choice_header.label_settings.font_size = 17 if asked else 11
	_choice_header.label_settings.font_color = OPERATOR if asked else WIRE_DIM
	var numbers := PackedStringArray()
	for i in maxi(says.size(), _choice_rows.size()):
		if i >= _choice_rows.size():
			_choice_list.add_child(_choice_row(i, ""))
		_choice_rows[i].visible = i < says.size() and not i in form.none
		_choice_buttons[i].mouse_filter = Control.MOUSE_FILTER_IGNORE if small else Control.MOUSE_FILTER_STOP
		if i >= says.size() or i in form.none:
			continue
		numbers.append(str(i + 1))
		var gone := i in gone_now
		_choice_says[i].self_modulate.a = 1.0
		if titled:
			_inline_says[i].self_modulate.a = 1.0
		var style := _quiet_style if titled and i == 2 else _say_style
		if form.has("tell"):
			style = _label_style(_serif_italic, SAY_SIZE, NEXT)
		elif titled and i == 2 and (form.has("words") or _key_name != KEEP):
			style = _label_style(_serif_italic, SAY_SIZE if form.has("words") else 21, _key_color(Color(WIRE, 0.85)))
		var empty: bool = i in form.empty
		_choice_buttons[i].disabled = empty
		_choice_buttons[i].mouse_default_cursor_shape = Control.CURSOR_ARROW if empty else Control.CURSOR_POINTING_HAND
		_choice_keys[i].label_settings.font_size = BOX_KEY if form.has("box") else 12
		_choice_says[i].label_settings = style
		_choice_says[i].text = "" if gone else _wrap(says[i], style.font, style.font_size, _choice_width - 82.0, false)
		_choice_rules[i].visible = gone
		_choice_buttons[i].visible = not gone
		_choice_whats[i].visible = titled and not empty
		if titled and i == 2:
			var named: bool = form.has("words") or _key_name != KEEP
			_choice_whats[i].text = _key_name if named else "KEEP IT UNDER THE WORDS"
			_choice_whats[i].label_settings.font_size = NAME_SIZE if named else 11
			_choice_whats[i].label_settings.font_color = _key_color(INK) if named else WIRE_DIM
		# without a heading, the number sits level with the line itself
		_choice_keys[i].custom_minimum_size.y = 48.0 if empty else 0.0 if titled else style.font.get_height(style.font_size)
		_choice_keys[i].vertical_alignment = VERTICAL_ALIGNMENT_TOP if empty else VERTICAL_ALIGNMENT_CENTER
	_choice_numbers.text = " · ".join(numbers)
	_choice_header.get_parent().visible = not small or not header.is_empty()
	for part in _choice_timer:
		part.visible = form.timed
	_choice_titled = titled
	if titled:
		_fill_inline(says, gone_now)
	_apply_view()
	_choice_bar.anchor_right = 1.0
	_inline_left = 1.0
	_choice_panel.visible = true
	_apply_view()                            # again: now there is a box to make room for
	if small and _under_label.modulate.a > 0.0:
		var x := _under_beside(_under_label.offset_left)
		_under_label.offset_left = x
		_under_label.offset_right = x
	_step_middle()
	_kill_tween(_choice_panel)
	var tw := _choice_panel.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_choice_panel.set_meta("tw", tw)
	_choice_panel.modulate.a = 0.0
	tw.tween_property(_choice_panel, "modulate:a", 1.0, 0.3)
	for side: String in ["offset_top", "offset_bottom"]:
		_choice_panel.set(side, -48.0)
		tw.tween_property(_choice_panel, side, -58.0, 0.3)
	if small and not _place_on and not _door_lines.is_empty():
		_choice_root.modulate.a = 0.0        # until those have moved up, see _step_door()
	_make_room()

	var start := _t
	var draining := {}
	while mine.answer == null:
		if drain > 0.0 and _t - start >= drain:
			if draining.is_empty():
				draining = _start_drain(missing)
			draining.p = (_t - start - drain) / DRAIN_FOR
			for layer: Control in draining.layers:
				layer.queue_redraw()
			if draining.p >= 1.0:
				_end_drain(draining)
				_empty_rows(says, missing)
				drain = 0.0
		if form.has("stay") and (mine.knocked or (form.idle > 0.0 and _t - mine.quiet >= form.idle)):
			if not mine.knocked:
				_blink_row(2)
			mine.knocked = false
			mine.quiet = _t
			if form.refused.is_valid():
				form.refused.call()
			if mine.answer != null:
				break
		if form.timed:
			var left := 1.0 - (_t - start) / maxf(seconds, 0.001)
			_choice_bar.anchor_right = clampf(left, 0.0, 1.0)
			_inline_left = _choice_bar.anchor_right
			if left <= 0.0:
				_answer(too_late)
				break
		await _tick
	if drain > 0.0 and not draining.is_empty():
		_end_drain(draining)
		if _choice.is_empty():
			_empty_rows(says, missing)         # answered meanwhile: what was going does not come back
	return mine.answer


## The words of these rows are drawn letter by letter from here on, so that they can leave one
## by one without the others moving.
func _start_drain(rows: Array) -> Dictionary:
	var state := {"p": 0.0, "layers": []}
	for i: int in rows:
		for label: Label in [_choice_says[i], _inline_says[i]]:
			label.self_modulate.a = 0.0
			var layer := Control.new()
			layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.draw.connect(_draw_drain.bind(layer, label, state))
			label.add_child(layer)
			state.layers.append(layer)
	return state


func _end_drain(state: Dictionary) -> void:
	for layer: Control in state.layers:
		layer.queue_free()
	state.layers.clear()


func _empty_rows(says: PackedStringArray, missing: Array) -> void:
	for i: int in missing:
		_choice_says[i].text = ""
		_choice_says[i].self_modulate.a = 1.0
		_choice_rules[i].visible = true
		_choice_buttons[i].visible = false
		_inline_says[i].self_modulate.a = 1.0
	_fill_inline(says, missing)


func _draw_drain(layer: Control, label: Label, state: Dictionary) -> void:
	var settings := label.label_settings
	var font := settings.font
	var size := settings.font_size
	var y := font.get_ascent(size)
	var n := 0
	for line in label.text.split("\n"):
		for k in line.length():
			n += 1
			# each goes in its own time, sinking a little
			var q := clampf((state.p - 0.55 * fposmod(n * 0.618034, 1.0)) / 0.45, 0.0, 1.0)
			if q >= 1.0 or line[k] == " ":
				continue
			var x := font.get_string_size(line.left(k + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x - font.get_string_size(line[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			layer.draw_char(font, Vector2(x, y + 12.0 * q * q), line[k], size, Color(settings.font_color, settings.font_color.a * (1.0 - q)))
		y += font.get_height(size) + settings.line_spacing


func pick(index: int) -> void:
	if not _key.is_empty():
		if index == 2:
			_key_end(true)
		return
	if not _asking() or index < 0 or index >= _choice.count:
		return
	if index in _choice.missing:
		if index in _form.empty:
			_blink_row(index)                # heard, and there is nothing there
	elif _form.has("stay") and index != 0:
		if _t - _blinks[index] >= BLINK_FOR:     # one refusal at a time
			_choice.knocked = true
			_blink_row(index)
	else:
		_answer(index)


## A key that was heard and did nothing. The row lights up under the finger and shakes its head,
## is dark for a moment, and is there again as it was.
func _blink_row(index: int) -> void:
	_blinks[index] = _t
	_blinking = true


func _blink_flash(index: int) -> float:
	return clampf(1.0 - (_t - _blinks[index]) / 0.3, 0.0, 1.0)


func _blink_color(index: int) -> Color:
	return NEXT if index == 2 and _key_name != KEEP else WIRE


func _step_blink() -> void:
	if not _blinking:
		return
	_blinking = false
	for i in 3:
		var age := _t - _blinks[i]
		_blinking = _blinking or age < BLINK_FOR
		var seen := 1.0 if age < 0.2 or age >= BLINK_FOR else 0.0 if age < 0.42 else clampf((age - 0.42) / 0.2, 0.0, 1.0)
		var x := 9.0 * sin(age * 42.0) * exp(-age * 10.0) if age < 0.4 else 0.0
		for part: Control in [_inline_keys[i], _inline_says[i], _inline_tags[i]]:
			part.modulate.a = seen
		_inline_keys[i].position.x = 8.0 + x
		_inline_says[i].position.x = 34.0 + x
		if _corner:
			_inline_tags[i].position.x = 34.0 + x
		_choice_rows[i].position.x = x
		_choice_rows[i].get_child(1).modulate.a = seen
		_choice_rows[i].queue_redraw()


func _draw_choice_row(index: int) -> void:
	var flash := _blink_flash(index) if index < 3 else 0.0
	if flash > 0.0:
		_choice_rows[index].draw_rect(Rect2(Vector2.ZERO, _choice_rows[index].size), Color(_blink_color(index), 0.45 * flash))


func cancel_choice() -> void:
	_key_end(false)
	_answer(-1)


## There is something to press a key for: a box, or one_key().
func is_choosing() -> bool:
	return _asking() or not _key.is_empty()


## A box is open.
func _asking() -> bool:
	return not _choice.is_empty()


func _answer(index: int) -> void:
	if _choice.is_empty():
		return
	_choice.answer = index
	_choice = {}
	if _choice_titled:
		_question = ""
	_fade(_choice_panel, 0.0, 0.25, true)


# --- one line, and one key

## One line low in the middle of the screen, with nothing round it: `3`, what key 3 is called over it, as
## third_key() has set it, and what you say with it. All of it yellow for "next door" and white for
## "keep it under". Only key 3 does anything. True when it is pressed: the words stand alone for a moment
## and go. False if `limit` is over (0 is no limit, and it is never shown), or if a cut, reset(),
## cancel_choice() or a box took it away.
func one_key(text: String, limit: float = 0.0) -> bool:
	cancel_choice()
	if _choice_panel.visible:
		_set_alpha(_choice_panel, 0.0)           # a box on its way out does not stay behind it
		_choice_panel.visible = false
	_talk_off(_key_talk)
	var mine := {"said": null}
	_key = mine
	var color := _key_color(INK)
	for label: Label in [_key_words, _key_number, _key_over]:
		label.label_settings.font_color = color
	_key_words.text = text
	_key_over.text = _key_name
	# at a glance: the dark behind it is warm for next door, and cold when that is gone
	_key_halo.material.set_shader_parameter("left_of_it", Vector3(0.3, 0.32, 0.37) if _key_name == KEEP else Vector3(0.34, 0.28, 0.1))
	_key_lay_out()
	_key_shown = 0.0
	_key_until = 0.0
	_key_set = false
	_step_key(0.0)
	_make_room()
	var start := _t
	while mine.said == null:
		await _tick
		if limit > 0.0 and _t - start >= limit and mine.said == null:
			_key_end(false)
	return mine.said


func _key_end(said: bool) -> void:
	if _key.is_empty():
		return
	_key.said = said
	_key = {}
	_key_until = _t + KEY_SAID if said else 0.0
	if said:
		_key_talk = _talk("you", _key_words.text, 0.0)


## Gone from this frame on.
func _key_gone() -> void:
	_talk_off(_key_talk)
	_key_shown = 0.0
	_key_until = 0.0
	_key_line.visible = false


## The words are in the middle, with the number beside them and the name above.
func _key_lay_out() -> void:
	var words := _key_words.get_minimum_size()
	var over := _key_over.get_minimum_size()
	var number := _key_number.get_minimum_size()
	_key_size = Vector2(maxf(words.x + (number.x + 16.0) * 2.0, over.x), KEY_RISE + KEY_STEP + KEY_FALL)
	_key_words.position = Vector2((_key_size.x - words.x) * 0.5, KEY_RISE + KEY_STEP - _rises(_key_words))
	_key_over.position = Vector2((_key_size.x - over.x) * 0.5, KEY_RISE - _rises(_key_over))
	_key_number.position = Vector2(_key_words.position.x - 16.0 - number.x, KEY_RISE + KEY_STEP - 3.0 - _rises(_key_number))


## From the upper edge of a label to the line its letters stand on.
func _rises(label: Label) -> float:
	return label.label_settings.font.get_ascent(label.label_settings.font_size)


func _key_rect() -> Rect2:
	return Rect2(_key_place - Vector2(0.0, _key_size.y), _key_size)


## Low in the middle, always at the same place: `yes` in yellow and `who is that` in white are one place that
## changes. What is in the world goes by behind it when you turn. Only for other texts of the HUD it makes room.
func _step_key(delta: float) -> void:
	var there := not _key.is_empty() or _t < _key_until
	_key_shown = move_toward(_key_shown, 1.0 if there else 0.0, delta / (0.35 if there else 0.5))
	_key_line.visible = _key_shown > 0.0 or there
	if not _key_line.visible:
		_talk_off(_key_talk)
		return
	var lo := Vector2(PLACE_EDGE, _hud.size.y * 0.5 + _key_size.y)
	var hi := Vector2(_hud.size.x - PLACE_EDGE - _key_size.x, _hud.size.y - KEY_EDGE)
	var home := Vector2((_hud.size.x - _key_size.x) * 0.5, _hud.size.y - KEY_EDGE)
	var closed: Array[Rect2] = []
	for r in _others(false):
		if r.has_area():
			closed.append(_place_apart(r, _key_size))
	var goal := _nearest_open(home, _key_place if _key_set else home, closed, lo, hi, 4.0)
	if goal == Vector2.INF:
		goal = home                              # there is no room at all, and you have to see what you can press
	_key_since = _key_since + delta if goal.distance_to(_key_goal) < 1.0 else 0.0
	_key_goal = goal
	var far := goal.distance_to(_key_place)
	var lit := move_toward(_key_lit, 1.0, delta / 0.18)
	if not _key_set:
		_key_set = true
		_key_place = goal
		lit = 1.0
	elif not _is_open(_key_place, closed):
		if far > maxf(PLACE_QUICK * delta, 1.0):
			lit = 0.0
		_key_place = goal
	elif far <= PLACE_ROUND:
		var next := _key_place.move_toward(goal, PLACE_SPEED * 0.5 * delta)
		_key_place = next if _is_open(next, closed) else goal
	elif _key_since >= KEY_BACK:
		lit = move_toward(_key_lit, 0.0, delta / PLACE_OUT)
		if lit <= 0.0:
			_key_place = goal
	_key_lit = lit
	_key_line.position = (_key_place - Vector2(0.0, _key_size.y)).round()
	_key_line.modulate.a = _key_shown * _key_lit
	var beside := 1.0 if not _key.is_empty() else move_toward(_key_over.modulate.a, 0.0, delta / 0.15)
	_key_over.modulate.a = beside
	_key_number.modulate.a = beside
	_dark_key()


## The dark behind it ends before the letters of the big word, as long as those are above it. What is beside it
## counts less, the further away it is.
func _dark_key() -> void:
	var key := _key_rect()
	var top := key.position.y - KEY_DARK.y
	for r: Rect2 in _off:
		if r.has_area():
			var beside := maxf(maxf(r.position.x - key.end.x, key.position.x - r.end.x) - KEY_DARK.x, 0.0)
			top = maxf(top, r.end.y + 2.0 - beside)
	top = minf(top, key.position.y)
	_key_halo.position = Vector2(-KEY_DARK.x, top - key.position.y)
	_key_halo.size = Vector2(key.size.x + KEY_DARK.x * 2.0, key.end.y + KEY_DARK.y - top)
	_key_halo.material.set_shader_parameter("box", _key_halo.size)


# ---------- small things ----------

func hint(text: String, seconds: float = 7.0) -> void:
	if text.is_empty():
		_fade(_hint, 0.0, 0.6)
		return
	_hint.text = text.to_upper()
	# the same dark as behind one_key(): only what is bright gets darker
	var words := _hint_rect()
	_hint_halo.size = words.size + HINT_DARK * 2.0
	_hint_halo.position = Vector2((_hud.size.x - words.size.x) * 0.5, 0.0) - HINT_DARK
	_hint_halo.material.set_shader_parameter("box", _hint_halo.size)
	_kill_tween(_hint)
	var tw := _hint.create_tween()
	_hint.set_meta("tw", tw)
	tw.tween_property(_hint, "modulate:a", 0.85, 0.6)
	tw.tween_interval(maxf(seconds - 0.6, 0.0))
	tw.tween_property(_hint, "modulate:a", 0.0, 0.6)


func prompt(text: String) -> void:
	if not text.is_empty():
		_prompt_label.text = text
	_fade(_prompt, 0.0 if text.is_empty() else 1.0, 0.2)


func set_status(text: String) -> void:
	_status.text = text


func _boxed() -> bool:
	return _choice_panel.visible and _choice_root.visible and not _choice_small


## What you say out loud, and a box outside the panel, stand where the prompt is. A free thought
## makes room for that box, and for a small one that had to go above it.
func _step_middle() -> void:
	var boxed := _boxed()
	_prompt.visible = _aloud.modulate.a <= 0.02 and _taking.is_empty() and not boxed and not (_asking() and _choice_titled and _layout == "one")
	var low := _hud.size.y * WORD_AT + _word_label.get_minimum_size().y * 0.5
	var top := _choice_rect().position.y if boxed else INF
	if _under_label.modulate.a > 0.0:
		top = minf(top, _under_rect().position.y)
	_free.position.y = minf(0.0, top - 14.0 - low)


## A small ring round the centre dot that fills while something is held. 0 hides it.
func hold(amount: float) -> void:
	_held = clampf(amount, 0.0, 1.0)
	_ring.queue_redraw()


func _draw_ring() -> void:
	if _held <= 0.0:
		return
	var from := -PI / 2.0
	_ring.draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 48, Color(VOID, 0.45), 4.0, true)
	_ring.draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 48, Color(WIRE, 0.18), 1.0, true)
	_ring.draw_arc(Vector2.ZERO, 14.0, from, from + TAU * _held, 48, Color(WIRE.lerp(INK, _held), 0.85), 1.5, true)


## How much room is left under the floor: a floor line with a place below it for each hidden
## thought. A new one falls in from above; one that is found rises out, and the rest move up.
func set_under_slots(used: int, total: int = 3) -> void:
	total = maxi(total, 0)
	used = clampi(used, 0, total)
	if total == 0:
		_slots_changed = -100.0
		_fade(_slots, 0.0, 0.4 if _slots_total > 0 else 0.0)
		_slots_total = 0          # the last picture stays while it fades
		return
	if used == _slots_used and total == _slots_total:
		return
	if _slots_total > 0:
		_slots_from = _slots_used
		_slots_changed = _t
		_kept_from = _kept
		if used < _slots_used:
			_kept = ""                # the oldest goes first, and that was it
	else:
		_slots_from = used        # just appearing: nothing has moved
		_slots_changed = -100.0
	_slots_total = total
	_slots_used = used
	_fade(_slots, 1.0, 0.6)
	_slots.queue_redraw()


## The oldest place under the floor holds something of next door's: "warm" for its word,
## "red" for its light, "" for nothing. Call it just before set_under_slots() counts it in.
## It is always the first to go: when set_under_slots() counts down, it is gone by itself.
func set_kept(kind: String) -> void:
	_kept = kind if kind in ["warm", "red"] else ""
	_slots.queue_redraw()


func _kept_color(kind: String) -> Color:
	return NEXT if kind == "warm" else KEPT_RED


func _draw_slots() -> void:
	if _slots_total <= 0:
		return
	var age := _t - _slots_changed
	var move := smoothstep(0.0, 1.0, clampf(age / 0.6, 0.0, 1.0))
	var stir := 1.0 - smoothstep(0.9, SLOTS_SETTLE, age)      # 1 just after a change, 0 when settled
	var gone := maxi(_slots_from - _slots_used, 0)
	var half := (_slots_total - 1) * SLOTS_GAP * 0.5

	var width := half + 15.0
	_slots.draw_rect(Rect2(-width - 6, -3, width * 2 + 12, 20), Color(VOID, 0.55))
	_slots.draw_rect(Rect2(-width, 0, width * 2, 1), Color(WIRE, 0.4 + 0.45 * stir))
	for i in _slots_total:
		_slots.draw_arc(Vector2(i * SLOTS_GAP - half, 9), 3.5, 0, TAU, 20, Color(WIRE, 0.38 + 0.3 * stir), 1.0, true)
	# something of next door's comes in at the old end, and yours move over for it
	var pushed_in := not _kept.is_empty() and _kept_from.is_empty() and _slots_used > _slots_from and age < SLOTS_SETTLE
	for i in _slots_used:
		var at := Vector2(i * SLOTS_GAP - half, 9)
		var alpha := 0.72
		if i == 0 and not _kept.is_empty():
			var color := _kept_color(_kept)
			if pushed_in:
				at.y -= 26.0 * (1.0 - move)
			_glow_dot(at, maxf(0.45, stir), color)
			_slots.draw_circle(at, 4.5, color, true, -1.0, true)
			continue
		if pushed_in:
			at.x -= SLOTS_GAP * (1.0 - move)
		elif i >= _slots_from:
			at.y -= 26.0 * (1.0 - move)
			alpha = lerpf(0.72, 1.0, stir)
			_glow_dot(at, stir, WIRE)
		elif gone > 0:
			at.x += gone * SLOTS_GAP * (1.0 - smoothstep(0.4, 1.0, clampf(age, 0.0, 1.0)))
		_slots.draw_circle(at, 3.5, Color(WIRE, alpha), true, -1.0, true)
	for i in gone:
		var rise := clampf(age / 1.3, 0.0, 1.0)
		var at := Vector2(i * SLOTS_GAP - half, 9.0 - 34.0 * rise)
		var fade := 1.0 - rise * rise
		var color := _kept_color(_kept_from) if i == 0 and not _kept_from.is_empty() else COLD
		_glow_dot(at, fade, color)
		_slots.draw_circle(at, 3.5, Color(color, fade), true, -1.0, true)


func _glow_dot(at: Vector2, strength: float, color: Color) -> void:
	for ring in 4:
		_slots.draw_circle(at, 6.0 + ring * 3.0, Color(color, 0.11 * strength), true, -1.0, true)


## A cut. In this one frame every word, box, hint, prompt and line of the log is gone, whatever was
## fading or typing is over, and the picture is "black", "white" or "" (neither). The trace stays,
## at rest, unless set_chrome(false, 0.0) is called with it. So do third_key(), the flags, the
## status line and neighbour_at(). Whatever was being waited for returns.
func cut(to: String) -> void:
	_talk_stop()
	_cuts += 1
	_let_go(_waits)
	_word_token += 1
	_under_token += 1
	_echo_token += 1
	_overheard_token += 1
	_overheard_free_at = 0.0
	_spoken_token += 1
	_spoken_until = 0.0
	_aloud_token += 1
	_aloud_path = Rect2()
	_page_token += 1
	_question = ""
	_pull_text = ""
	_hush = 0.0
	_other_at = -100.0
	_flags_at = -100.0
	_slots_changed = -100.0
	cancel_choice()
	_clear_door()
	_black_card_end()
	_run_end()
	_reply_low = false
	keep_clear(Rect2())
	words_keep_off([])
	_key_gone()
	hold(0.0)
	for part: CanvasItem in [_choice_panel, _thought, _ghost, _under_label, _aloud, _pull_label, _spoken, _hint, _prompt, _page, _reader]:
		_set_alpha(part, 0.0)
	for part: CanvasItem in [_choice_panel, _page, _reader, _pull_halo]:
		part.visible = false
	for line in _echo_root.get_children() + _overheard.get_children():
		_discard(line)
	_reader_clear()
	camera_label("")
	set_glitch(0.0)
	_place_lit = 1.0
	_door_over = 0.0
	_choice_root.modulate.a = 1.0
	_inline_h = 0.0
	if to != "black":
		over_black(false)
	_set_alpha(_black, 1.0 if to == "black" else 0.0)
	_black.visible = to == "black"
	_set_alpha(_white, 1.0 if to == "white" else 0.0)
	_white.visible = to == "white"
	_settle_trace()


## The trace as it will be when everything that is happening to it has happened.
func _settle_trace() -> void:
	clear_operator()
	_drop_leak()
	_spot = {}
	_spot_until = INF
	_look = {}
	_word_row = {}
	_was_captured = _captured()
	for taking in _taking:
		_discard(taking.label)
	_taking.clear()
	for row in _log:
		row.token += 1
		if row.rewriting:
			row.rewriting = false
			row.label.text = _wrap_line(row, row.raw)
			_measure(row)
		row.rewrite_from = -100.0
		row.rewrite_for = 0.0
		row.pending = false
		row.done = true
		row.label.visible_characters = -1
		row.note.visible_characters = -1
		row.note_at = -100.0
		row.noted = -100.0
		for part in row.node.get_children():
			if part.has_meta("ghost"):
				_discard(part)
	for item in _trace_items:
		item.token += 1
		if not item.to.is_empty():
			item.text.text = item.to
		item.text.visible_characters = -1
		item.note.visible_characters = -1
		_set_alpha(item.root, 1.0)
		if item.root.has_meta("slide"):
			item.root.get_meta("slide").kill()
			item.root.add_theme_constant_override("margin_left", 0)
	if _watch_tween:
		_watch_tween.kill()
		_watch_tween = null
		_apply_watch(_watch_to)
	_set_alpha(_trace, 1.0 if _trace_shown else 0.0)
	_trace.offset_left = -TRACE_WIDTH - EDGE
	_trace.offset_right = -EDGE
	_set_alpha(_chrome, 1.0 if _chrome_on else 0.0)
	_set_alpha(_dot, 1.0 if _chrome_on else 0.0)
	_dot.self_modulate.a = 1.0
	_set_alpha(_slots, 1.0 if _slots_total > 0 else 0.0)
	_slots.queue_redraw()
	_one.modulate.a = 1.0
	_where.modulate.a = 0.0 if _where_name.is_empty() else 1.0
	_where_both = 1.0 if _where_name == "both" else 0.0
	_panel_open = 1.0 if _trace_shown else 0.0
	_awake_until = 0.0
	_snap = true
	_step_panel(0.0)
	_snap = false
	_step_flags()
	_step_where(0.0)
	_apply_view()


## Next door's words and yours stand in front of the black, and nothing else does. For what is
## said in the dark between two pictures. cut("") and cut("white") end it.
func over_black(on: bool) -> void:
	_over = on
	for part: CanvasItem in [_door, _free, _under_label, _aloud, _key_line]:
		part.z_index = 1 if on else 0
	_was_captured = _captured()
	_apply_view()


func fade_black(to: float, seconds: float = 1.0) -> void:
	_fade_overlay(_black, to, seconds)


func fade_white(to: float, seconds: float = 0.3) -> void:
	_fade_overlay(_white, to, seconds)


func set_glitch(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	_glitch.visible = amount > 0.0
	_glitch_mat.set_shader_parameter("amount", amount)


func _fade_overlay(rect: ColorRect, to: float, seconds: float) -> void:
	if to >= 1.0 and seconds < 0.3 and not _over:      # a cut, and not a fade
		_talk_stop()
	rect.visible = true
	_fade(rect, to, seconds, to <= 0.0)


# ---------- cards ----------

## Full-screen card. Returns once its button is pressed (or reset() closes it).
func show_card(eyebrow: String, title: String, body: String, button: String, lines: PackedStringArray = PackedStringArray()) -> void:
	if _card_open:
		_card_closed.emit()
	_card_open = true
	_card_token += 1
	_card_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_button.focus_mode = Control.FOCUS_ALL
	if _first_card.is_empty():
		_first_card = {"eyebrow": eyebrow, "title": title, "body": body, "lines": lines}
	_fill_card(eyebrow, title, body, button, lines, _credit if _credit_next else "")
	_credit_next = false
	_card_lights(true)

	_card.visible = true
	_card.modulate.a = 0.0
	_fade(_card, 1.0, 0.5)
	var delay := 0.25
	for part: Control in _card_box.get_children():
		part.modulate.a = 0.0
		_fade(part, 1.0, 0.9, false, delay)
		delay += 0.22
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# focus comes late, so a Space meant for the last thought does not press the button
	_card_button.release_focus()
	var focus := _card_button.create_tween()
	focus.tween_interval(1.0)
	focus.tween_callback(_focus_card_button)
	await _card_closed


## The last thing there is: the title card again, with only its light, its small line and its
## title. body, button and lines are the title card's own; they are not shown, but they keep
## their places, so that everything stands exactly where it stood at the start.
## Slow: the light, then the small line, then the title. Returns when all of it is there, and it
## stays until reset(). With again_after >= 0 the button appears that many seconds later, and
## it returns when that is pressed.
func end_card(eyebrow: String, title: String, body: String = "", button: String = "",
		lines: PackedStringArray = PackedStringArray(), again_after: float = -1.0) -> void:
	if _card_open:
		_card_open = false
		_card_closed.emit()
	_card_token += 1
	var token := _card_token
	_fill_card(eyebrow, title, body, button, lines, _credit)
	_card_lights(true)
	_card_button.release_focus()
	_card_button.focus_mode = Control.FOCUS_NONE
	_card_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in _card_box.get_children():
		_set_alpha(part, 0.0)
	_card.visible = true
	_set_alpha(_card, 0.0)
	_fade(_card, 1.0, 2.5)
	_fade(_card_eyebrow, 1.0, 1.8, false, 2.5)
	_fade(_card_title, 1.0, 2.6, false, 4.6)
	await _wait(7.4, true)
	if token != _card_token or again_after < 0.0:
		return
	await _wait(again_after, true)
	if token != _card_token:
		return
	_card_open = true
	_card_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_button.focus_mode = Control.FOCUS_ALL
	_fade(_card_button.get_parent(), 1.0, 1.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_card_button.grab_focus()
	await _card_closed


## The line of thanks on the first title card, under the list of keys, in the smallest and dimmest
## letters there. Call it just before show_card(); it goes with that card and is on no other.
func title_credit(text: String) -> void:
	_credit = text
	_credit_next = not text.is_empty()


## The very end: the title and nothing else, exactly where it stood at the start, all there 0.6 s
## after the call. After `again_after` seconds the button too; never when that is below 0, and
## then this returns when the title is there. Otherwise it returns when the button is pressed.
## The rest is only for its place: what the first show_card() was given. Without it the HUD uses
## what it saw itself, but after a jump there was no first card.
func end_title(title: String, button: String, again_after: float = 15.0,
		eyebrow: String = "", body: String = "", lines: PackedStringArray = PackedStringArray()) -> void:
	if _card_open:
		_card_open = false
		_card_closed.emit()
	_card_token += 1
	var token := _card_token
	if eyebrow.is_empty() and body.is_empty() and lines.is_empty() and not _first_card.is_empty():
		eyebrow = _first_card.eyebrow
		body = _first_card.body
		lines = _first_card.lines
	_fill_card(eyebrow, title, body, button, lines, _credit)
	_card_lights(false)
	_card_button.release_focus()
	_card_button.focus_mode = Control.FOCUS_NONE
	_card_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in _card_box.get_children():
		_set_alpha(part, 0.0)
	_card.visible = true
	_talk_stop()
	_set_alpha(_card, 1.0)
	_fade(_card_title, 1.0, TITLE_UP)
	await _wait(TITLE_UP, true)
	if token != _card_token or again_after < 0.0:
		return
	await _wait(maxf(again_after - TITLE_UP, 0.0), true)
	if token != _card_token:
		return
	_card_open = true
	_card_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_button.focus_mode = Control.FOCUS_ALL
	_fade(_card_button.get_parent(), 1.0, 1.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_card_button.grab_focus()
	await _card_closed


## The light on the title card, off to the right.
func _card_lights(on: bool) -> void:
	for light: Control in _card.get_meta("lights"):
		light.visible = on


## One line by itself in the middle of a black screen, in the letters of the title. There at once,
## and gone at once after `seconds`; what is under it is whatever was there, so call fade_black()
## first if that should be black too. A cut or reset() ends it.
func black_card(text: String, seconds: float) -> void:
	_black_token += 1
	var token := _black_token
	var size := 128
	while size > 40 and _serif_title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > _hud.size.x * 0.8:
		size -= 2
	_black_label.label_settings.font_size = size
	_black_label.text = text
	_black_card.visible = true
	_talk_stop()
	var end := _t + seconds
	while _t < end:
		await _tick
		if token != _black_token:
			return
	_black_card_end()


func _black_card_end() -> void:
	_black_token += 1
	_black_card.visible = false


func _fill_card(eyebrow: String, title: String, body: String, button: String, lines: PackedStringArray, credit := "") -> void:
	var margin := clampf(_hud.size.x * 0.09, 24.0, 140.0)
	_card_box.offset_left = margin
	_card_box.offset_right = margin
	_card_eyebrow.text = eyebrow.to_upper()

	# as large as fits on one line, down to a point; longer than that, it wraps
	var room := minf(_hud.size.x * 0.66, 1100.0)
	var size := 128
	while size > 60 and _serif_title.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 2
	_card_title.label_settings.font_size = size
	_card_title.label_settings.line_spacing = -size * 0.12
	_card_title.text = _wrap(title, _serif_title, size, room, true)
	_card_body.text = _wrap(body, _serif_italic, 22, 700.0, true)
	_card_lines.text = "\n".join(lines)
	_card_button.text = button.to_upper()
	for part: Control in [_card_eyebrow, _card_body, _card_lines.get_parent()]:
		part.visible = true
	_card_eyebrow.visible = not eyebrow.is_empty()
	_card_body.visible = not body.is_empty()
	_card_lines.get_parent().visible = not lines.is_empty()
	_card_credit.text = credit
	_card_credit.visible = not credit.is_empty()


func _focus_card_button() -> void:
	if _card_open:
		_card_button.grab_focus()


func _on_card_button() -> void:
	if not _card_open:
		return
	_card_open = false
	_card_button.release_focus()
	_fade(_card, 0.0, 0.4, true)
	_card_closed.emit()


## The pause card: go on, two sliders, and out. It only asks: pause_continue, pause_set and pause_quit say what
## you did, and it stays until it is told to go. values: where the sliders stand, {"sound": 0 to 1, "mouse": 0.25
## to 3}; one that is not in there stays where it was. It needs the mouse to be visible, and it reads the arrows,
## Enter and Esc itself, for as long as nothing else has the focus.
func set_paused_card(on: bool, values := {}) -> void:
	for row in _pause_rows:
		if values.has(row.what):
			row.at = _pause_at(row.what, values[row.what])
			row.root.queue_redraw()
	if on == _paused.visible:
		return
	_paused.visible = on
	_pause_drag = -1
	_pause_down = -1
	if on:
		_pause_since = Engine.get_process_frames()
		_pause_rows[0].root.grab_focus()


## Half of the line for slower than usual and half for faster, and each step feels as large as the last one.
func _pause_at(what: String, value: float) -> float:
	if what == "sound":
		return clampf(value, 0.0, 1.0)
	var low := PAUSE_MOUSE.y / PAUSE_MOUSE.x
	var high := PAUSE_MOUSE.z / PAUSE_MOUSE.y
	value = clampf(value, PAUSE_MOUSE.x, PAUSE_MOUSE.z) / PAUSE_MOUSE.y
	return 0.5 + 0.5 * (log(value) / log(low) if value < 1.0 else log(value) / log(high))


func _pause_value(row: Dictionary) -> float:
	if row.what == "sound":
		return snappedf(row.at, 0.01)
	var side: float = row.at * 2.0 - 1.0
	return snappedf(PAUSE_MOUSE.y * (pow(PAUSE_MOUSE.y / PAUSE_MOUSE.x, side) if side < 0.0 else pow(PAUSE_MOUSE.z / PAUSE_MOUSE.y, side)), 0.01)


func _pause_move(row: Dictionary, at: float) -> void:
	var was := _pause_value(row)
	row.at = clampf(at, 0.0, 1.0)
	row.root.queue_redraw()
	if _pause_value(row) != was:
		pause_set.emit(row.what, _pause_value(row))


func _pause_do(index: int) -> void:
	if index == 0:
		pause_continue.emit()
	elif index == _pause_rows.size() - 1:
		pause_quit.emit()


func _on_pause_row(event: InputEvent, index: int) -> void:
	var row := _pause_rows[index]
	var root: Control = row.root
	if Engine.get_process_frames() == _pause_since:      # the Esc that opened it does not close it
		return
	if event is InputEventMouse:
		var along: float = (event.position.x - PAUSE_LINE.x) / PAUSE_LINE.y
		if absf(along - 0.5) < 0.02 and row.what == "mouse":
			along = 0.5
		if event is InputEventMouseMotion:
			if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_pause_drag = -1                     # let go somewhere else, in another window
			if _pause_drag == index:
				_pause_move(row, along)
			elif _pause_drag < 0 and event.relative != Vector2.ZERO:
				root.grab_focus()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			root.grab_focus()
			if row.what == "":
				_pause_down = index
			elif event.position.x > PAUSE_LINE.x - 12.0:
				_pause_drag = index
				_pause_move(row, along)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var done := _pause_down == index and Rect2(Vector2.ZERO, root.size).has_point(event.position)
			_pause_drag = -1
			_pause_down = -1
			if done:
				_pause_do(index)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_pause_rows[clampi(index + (1 if event.is_action("ui_down") else -1), 0, _pause_rows.size() - 1)].root.grab_focus()
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		if row.what != "":
			_pause_move(row, snappedf(row.at, PAUSE_STEP) + (PAUSE_STEP if event.is_action("ui_right") else -PAUSE_STEP))
	elif event.is_action_pressed("ui_accept"):
		_pause_do(index)
	elif event.is_action_pressed("ui_cancel"):
		pause_continue.emit()
	else:
		return
	root.accept_event()


func _draw_pause_row(index: int) -> void:
	var row := _pause_rows[index]
	var root: Control = row.root
	var here := root.has_focus()
	row.label.label_settings.font_color = INK if here else Color(WIRE, 0.72)
	var y := roundf(PAUSE_ROW * 0.5) + 1.0
	if here:
		root.draw_circle(Vector2(-17.0, y), 2.5, WIRE, true, -1.0, true)
	if row.what == "":
		return
	var at: float = PAUSE_LINE.x + PAUSE_LINE.y * row.at
	root.draw_rect(Rect2(PAUSE_LINE.x, y - 0.5, PAUSE_LINE.y, 1.0), Color(WIRE_DIM, 0.9))
	if row.what == "mouse":
		root.draw_rect(Rect2(PAUSE_LINE.x + PAUSE_LINE.y * 0.5 - 0.5, y - 5.0, 1.0, 10.0), Color(WIRE_DIM, 0.9))
	root.draw_rect(Rect2(PAUSE_LINE.x, y - 1.0, at - PAUSE_LINE.x, 2.0), Color(WIRE, 1.0 if here else 0.72))
	root.draw_circle(Vector2(at, y), 6.0, INK if here else WIRE.lerp(WIRE_DIM, 0.4), true, -1.0, true)


# ---------- text helpers ----------

## Replaces spaces with line breaks so the text fits max_width. Doing this ourselves keeps
## lines still while text types on or scrambles. Balanced text gets lines of similar length.
func _wrap(text: String, font: Font, size: int, max_width: float, balanced: bool) -> String:
	var out := _greedy(text, font, size, max_width)
	var lines := out.count("\n")
	if not balanced or lines == 0:
		return out
	var low := max_width / (lines + 2.0)
	var high := max_width
	while high - low > 4.0:
		var mid := (low + high) * 0.5
		var attempt := _greedy(text, font, size, mid)
		if attempt.count("\n") <= lines and _fits(attempt, font, size, mid):
			high = mid
			out = attempt
		else:
			low = mid
	return out


func _fits(text: String, font: Font, size: int, width: float) -> bool:
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width


func _greedy(text: String, font: Font, size: int, max_width: float) -> String:
	var lines := PackedStringArray()
	for paragraph in text.split("\n"):
		var line := ""
		var first := true
		for part in paragraph.split(" "):
			var longer := part if first else line + " " + part
			if first or font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
				line = longer
			else:
				lines.append(line)
				line = part
			first = false
		lines.append(line)
	return "\n".join(lines)


## Each character passes through random glyphs before settling into `to`.
func _scramble(label: Label, from: String, to: String, seconds: float, alive: Callable) -> void:
	var n := maxi(from.length(), to.length())
	var start := _t
	while n > 0 and _t - start < seconds:
		label.text = _scrambled(from, to, (_t - start) / seconds)
		await _tick
		if not alive.call():
			return
	label.text = to


## What `from` looks like when it is p (0..1) of the way to being `to`.
func _scrambled(from: String, to: String, p: float) -> String:
	var n := maxi(from.length(), to.length())
	var frame := int(_t * 24.0)
	var out := ""
	for i in n:
		var at := float(i) / n * 0.7
		var old := from[i] if i < from.length() else ""
		var new := to[i] if i < to.length() else ""
		if p >= at + 0.3:
			out += new
		elif p < at:
			out += old
		elif new == "\n" or (new == "" and old == "\n"):
			out += "\n"
		else:
			out += GLYPHS[hash(i * 7919 + frame) % GLYPHS.length()]
	return out


## Over sooner if there is a cut or a reset(); a card only goes with a reset().
func _wait(seconds: float, for_card := false) -> void:
	var timer := get_tree().create_timer(seconds, false)
	var waits := _card_waits if for_card else _waits
	waits.append(timer)
	await timer.timeout
	waits.erase(timer)


## What was being waited for returns at the next frame, not in the middle of whoever is cutting.
func _let_go(waits: Array[SceneTreeTimer]) -> void:
	_let_go_now.append_array(waits)
	waits.clear()


## Gone from this frame on. Freeing alone can leave it there for one more.
func _discard(node: CanvasItem) -> void:
	node.hide()
	node.queue_free()


func _on_screen(node: Variant) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion()


# ---------- fades ----------

func _kill_tween(node: Node) -> void:
	if node.has_meta("tw"):
		var tw: Tween = node.get_meta("tw")
		if tw:
			tw.kill()
		node.remove_meta("tw")


func _set_alpha(node: CanvasItem, to: float) -> void:
	_kill_tween(node)
	node.modulate.a = to


func _fade(node: CanvasItem, to: float, seconds: float, hide_after := false, delay := 0.0) -> void:
	_kill_tween(node)
	if seconds <= 0.0 and delay <= 0.0:
		node.modulate.a = to
		if hide_after:
			node.visible = false
		return
	var tw := node.create_tween()
	node.set_meta("tw", tw)
	tw.tween_property(node, "modulate:a", to, seconds).set_delay(delay)
	if hide_after:
		tw.tween_callback(node.hide)


# ---------- building ----------

func _make_fonts() -> void:
	var mono := _system(["Cascadia Mono", "Consolas", "Courier New", "monospace"], 400, false)
	var mono_bold := _system(["Cascadia Mono", "Consolas", "Courier New", "monospace"], 600, false)
	var serif := _system(["Georgia", "Palatino Linotype", "Times New Roman", "serif"], 400, false)
	var italic := _system(["Georgia", "Palatino Linotype", "Times New Roman", "serif"], 400, true)
	serif.fallbacks = [mono]
	# system serifs rarely have a light weight, so thin the outlines a little
	_serif = _vary(serif, 0.0, -0.22)
	_serif_title = _vary(serif, -2.0, -0.28)
	_serif_italic = _vary(italic, 0.6, -0.12)
	_sans = _system(["Segoe UI", "Helvetica Neue", "Arial", "sans-serif"], 400, false)
	_mono = mono
	_mono_wide = _vary(mono, 0.8, 0.0)
	_mono_bold = _vary(mono_bold, 2.0, 0.0)


func _system(names: Array, weight: int, italic: bool) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(names)
	font.font_weight = weight
	font.font_italic = italic
	return font


func _vary(base: Font, spacing: float, embolden: float) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = base
	font.spacing_glyph = roundi(spacing)
	font.variation_embolden = embolden
	return font


func _label_style(font: Font, size: int, color: Color, outline := 0) -> LabelSettings:
	var settings := LabelSettings.new()
	settings.font = font
	settings.font_size = size
	settings.font_color = color
	settings.line_spacing = 2.0
	settings.outline_size = outline
	settings.outline_color = Color(VOID, 0.6)
	return settings


func _label(font: Font, size: int, color: Color, outline := 0) -> Label:
	var label := Label.new()
	label.label_settings = _label_style(font, size, color, outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	return label


func _add_full(parent: Node, control: Control) -> Control:
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


func _anchor(control: Control, x0: float, y0: float, x1: float, y1: float) -> void:
	control.anchor_left = x0
	control.anchor_top = y0
	control.anchor_right = x1
	control.anchor_bottom = y1


func _overlay(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	return rect


func _shader_rect(code: String) -> ColorRect:
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var rect := ColorRect.new()
	rect.material = mat
	return rect


func _box(bg: Color, border: Color, pad_x: float, pad_y: float, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


func _build_dot() -> void:
	var dot := Panel.new()
	_dot = dot
	var style := StyleBoxFlat.new()
	style.bg_color = Color(WIRE, 0.45)
	style.set_corner_radius_all(2)
	dot.add_theme_stylebox_override("panel", style)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(dot)
	_anchor(dot, 0.5, 0.5, 0.5, 0.5)
	dot.offset_left = -1.5
	dot.offset_top = -1.5
	dot.offset_right = 1.5
	dot.offset_bottom = 1.5


func _build_voices() -> void:
	_echo_root = _add_full(_hud, Control.new())

	_free = _add_full(_hud, Control.new())
	_thought = _add_full(_free, Control.new())
	_halo = _shader_rect(HALO_SHADER)
	_halo_mat = _halo.material
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thought.add_child(_halo)
	_anchor(_halo, 0.5, WORD_AT, 0.5, WORD_AT)
	_word_label = _word_layer(_thought, INK, 8)
	_own(_word_label)
	_ghost = _add_full(_thought, Control.new())
	_ghost_back = _word_layer(_ghost, Color(OPERATOR, 0.62), 0)
	_ghost_back.offset_left = 5.0             # the label is centred, so this moves it by half of this
	_ghost_back.offset_top = 2.0
	_ghost_back.offset_bottom = 2.0
	_ghost_front = _word_layer(_ghost, INK, 0)

	_under_label = _label(_serif_italic, UNDER_SIZE, WIRE, 8)
	_own(_under_label)
	_under_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_under_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hud.add_child(_under_label)
	_anchor(_under_label, 0.0, UNDER_AT, 1.0, UNDER_AT)


func _word_layer(parent: Control, color: Color, outline: int) -> Label:
	var label := _label(_serif, WORD_SIZE, color, outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.grow_vertical = Control.GROW_DIRECTION_BOTH
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	parent.add_child(label)
	_anchor(label, 0.0, WORD_AT, 1.0, WORD_AT)
	return label


func _build_operator() -> void:
	_operator_box = VBoxContainer.new()
	_operator_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_operator_box.add_theme_constant_override("separation", 6)
	_operator_box.position = Vector2(EDGE, 22)
	_classic_left = _add_full(_chrome, Control.new())
	_classic_left.add_child(_operator_box)


func _build_trace() -> void:
	_trace = PanelContainer.new()
	_trace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.set_color(0, Color(VOID, 0.4))
	gradient.set_color(1, Color(VOID, 0.82))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.content_margin_left = TRACE_PAD
	style.content_margin_right = TRACE_PAD
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	_trace.add_theme_stylebox_override("panel", style)
	_trace.draw.connect(_draw_trace_edge)
	_chrome.add_child(_trace)
	_anchor(_trace, 1.0, 0.0, 1.0, 0.0)
	_trace.offset_left = -TRACE_WIDTH - EDGE
	_trace.offset_right = -EDGE
	_trace.offset_top = 22
	_trace.offset_bottom = 22

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	_trace.add_child(box)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	var name_label := _label(_mono_bold, 11, WIRE)
	name_label.text = "TRACE"
	top.add_child(name_label)
	_trace_status = _label(_mono, 11, WIRE)
	_trace_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_trace_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trace_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(_trace_status)
	_trace_clock = _label(_mono, 12, OPERATOR)
	_trace_clock.visible = false
	top.add_child(_trace_clock)
	_trace_sub = _label(_mono, 11, WIRE_DIM)
	_trace_sub.text = "visible to evaluators"
	box.add_child(_trace_sub)
	var gap := MarginContainer.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.add_theme_constant_override("margin_top", 8)
	box.add_child(gap)
	_trace_list = VBoxContainer.new()
	_trace_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trace_list.add_theme_constant_override("separation", 6)
	gap.add_child(_trace_list)
	_run_small = Control.new()
	_run_small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_run_small.clip_contents = true
	_run_small.custom_minimum_size.y = 300.0
	_run_small.visible = false
	_run_small.draw.connect(_draw_run.bind(_run_small))
	gap.add_child(_run_small)


func _build_slots() -> void:
	_slots = Control.new()
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.draw.connect(_draw_slots)
	_chrome.add_child(_slots)
	_anchor(_slots, 0.5, 1.0, 0.5, 1.0)       # just above the hint line, just below the choice panel
	_slots.offset_top = -53
	_slots.offset_bottom = -53


func _build_overheard() -> void:
	_overheard = VBoxContainer.new()
	_overheard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overheard.add_theme_constant_override("separation", 4)
	_overheard.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud.add_child(_overheard)
	_anchor(_overheard, 0.0, 0.42, 0.0, 0.42)     # below the log lines, above the echoes and thoughts
	_overheard.offset_left = EDGE
	_overheard.offset_right = EDGE


func _build_review() -> void:
	_spoken = _add_full(_hud, Control.new())
	_hud.move_child(_spoken, _chrome.get_index())     # its dark never falls on a panel
	_spoken_halo = _loose_halo(_spoken)
	_spoken_label = _label(_sans, SPOKEN_SIZE, VOICE_A, 8)
	_spoken_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spoken.add_child(_spoken_label)
	_pull_halo = _loose_halo(_hud)
	_pull_halo.modulate.a = 0.0
	_pull_label = _label(_serif_italic, UNDER_SIZE, COLD, 8)
	_pull_label.label_settings.outline_color.a = 0.95
	_pull_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_pull_label)
	_aloud = _add_full(_hud, Control.new())
	_aloud_halo = _loose_halo(_aloud)
	_aloud_label = _label(_serif, ALOUD_SIZE, INK, 12)
	_aloud_label.label_settings.outline_color.a = 0.85
	_aloud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aloud.add_child(_aloud_label)
	for label: Label in [_pull_label, _aloud_label]:
		_own(label)


func _loose_halo(parent: Control) -> ColorRect:
	var halo := _shader_rect(HALO_SHADER)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(halo)
	return halo


func _build_page() -> void:
	_page = _add_full(_hud, Control.new())
	_page.draw.connect(_draw_page.bind(_page))
	_build_reader()
	_camera_label = _label(_mono_wide, 15, Color("#d3e6ee"), 6)
	_camera_label.position = Vector2(EDGE + 8.0, 26.0)
	_hud.add_child(_camera_label)


func _build_door() -> void:
	_door = Control.new()
	_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door.draw.connect(_draw_door)
	_hud.add_child(_door)
	_anchor(_door, 0.0, 1.0, 0.0, 1.0)
	_door_halo = _loose_halo(_door)
	_door_halo_old = _loose_halo(_door)
	_door_halo_old.visible = false
	_call_label = _label(_serif, ALOUD_SIZE, NEXT, 12)
	_call_label.label_settings.outline_color.a = 0.85
	_call_label.modulate.a = 0.0
	_door.add_child(_call_label)


func _build_key() -> void:
	_key_line = Control.new()
	_key_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_line.visible = false
	_hud.add_child(_key_line)
	_key_halo = _shader_rect(KEY_SHADER)
	_key_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_line.add_child(_key_halo)
	_key_words = _label(_serif_italic, KEY_SIZE, INK, 9)
	_key_number = _label(_mono_bold, 18, INK, 7)
	_key_number.text = "3"
	_key_over = _label(_mono_wide, KEY_NAME, INK, 7)
	for label: Label in [_key_words, _key_number, _key_over]:
		label.label_settings.outline_color.a = 0.85
		_key_line.add_child(label)


func _build_where() -> void:
	_where = Control.new()
	_where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_where.size = WHERE_SIZE
	_where.draw.connect(_draw_where)
	_chrome.add_child(_where)
	_flags = _label(_mono_bold, 12, WIRE, 6)
	_flags.draw.connect(_draw_flags)
	_chrome.add_child(_flags)


func _build_choice() -> void:
	_choice_panel = PanelContainer.new()
	_choice_panel.add_theme_stylebox_override("panel", _box(Color(VOID, SOLID), Color(WIRE_DIM, 0.7), 14, 13))
	_choice_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choice_root = _add_full(_hud, Control.new())
	_choice_root.add_child(_choice_panel)
	_anchor(_choice_panel, 0.5, 1.0, 0.5, 1.0)
	_place_choice(0.0)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 5)
	_choice_panel.add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_choice_header = _label(_vary(_mono, 1.0, 0.0), 11, WIRE_DIM)
	_choice_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_choice_header)
	_choice_numbers = _label(_mono, 11, WIRE_DIM)
	head.add_child(_choice_numbers)
	box.add_child(_spacer(2))

	_say_style = _label_style(_serif, SAY_SIZE, INK)
	_quiet_style = _label_style(_serif_italic, 21, Color(WIRE, 0.7))
	_choice_list = VBoxContainer.new()
	_choice_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_list.add_theme_constant_override("separation", 5)
	box.add_child(_choice_list)
	var whats := ["THINK IT", "THINK SOMETHING SMALLER", "KEEP IT UNDER THE WORDS"]
	for i in 3:
		_choice_list.add_child(_choice_row(i, whats[i]))
	_choice_timer.append(_spacer(3))
	box.add_child(_choice_timer[0])

	var track := ColorRect.new()
	track.color = Color(WIRE, 0.14)
	track.custom_minimum_size.y = 2
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(track)
	_choice_timer.append(track)
	_choice_bar = ColorRect.new()
	_choice_bar.color = WIRE
	_choice_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_choice_bar)
	_anchor(_choice_bar, 0.0, 0.0, 1.0, 1.0)


func _choice_row(index: int, what: String) -> Control:
	var row := MarginContainer.new()          # stacks the button and its text on top of each other
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.draw.connect(_draw_choice_row.bind(index))
	_choice_rows.append(row)
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE    # Space belongs to the game while a choice is open
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _box(Color(WIRE, 0.05), Color.TRANSPARENT, 0, 0))
	button.add_theme_stylebox_override("hover", _box(Color(WIRE, 0.08), WIRE, 0, 0))
	button.add_theme_stylebox_override("pressed", _box(Color(WIRE, 0.18), WIRE, 0, 0))
	button.add_theme_stylebox_override("disabled", _box(Color(WIRE, 0.05), Color.TRANSPARENT, 0, 0))
	button.pressed.connect(pick.bind(index))
	row.add_child(button)
	_choice_buttons.append(button)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right"]:
		pad.add_theme_constant_override(side, 11)
	for side: String in ["margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, 7)
	row.add_child(pad)
	var cols := HBoxContainer.new()
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_theme_constant_override("separation", 8)
	pad.add_child(cols)
	var key := _label(_mono_bold, 12, WIRE)
	key.text = str(index + 1)
	key.custom_minimum_size.x = 20
	key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cols.add_child(key)
	_choice_keys.append(key)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", 2)
	cols.add_child(texts)
	var what_label := _label(_mono_wide, 11, WIRE_DIM)
	what_label.text = what
	texts.add_child(what_label)
	_choice_whats.append(what_label)
	var say := _label(_serif, SAY_SIZE, INK)
	texts.add_child(say)
	_choice_says.append(say)
	var rule := ColorRect.new()
	rule.color = Color(WIRE_DIM, 0.55)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.position = Vector2(0, 17)
	rule.size = Vector2(CHOICE_WIDTH - 82.0, 1)
	say.add_child(rule)
	_choice_rules.append(rule)
	return row


func _build_ring() -> void:
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_hud.add_child(_ring)
	_anchor(_ring, 0.5, 0.5, 0.5, 0.5)


func _build_panel() -> void:
	_one = _add_full(_chrome, Control.new())
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	_one.add_child(_panel)
	_panel_name = _label(_mono_bold, 11, WIRE)
	_panel_name.clip_text = true
	_panel_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_panel_sub = _label(_mono, 11, WIRE_DIM)
	_panel_sub.text = "reasoning trace"
	_panel_watch = _label(_mono, 11, WIRE_DIM)
	_panel_watch.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for label: Label in [_panel_name, _panel_sub, _panel_watch]:
		label.position.y = 7.0
		_panel.add_child(label)
	_panel_watch.size.x = 300.0
	_clock = _label(_mono, 13, OPERATOR)
	_clock.visible = false
	_panel.add_child(_clock)

	_log_clip = Control.new()
	_log_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_clip.clip_contents = true
	_log_clip.position = Vector2(PANEL_PAD - 8.0, PANEL_HEAD + 6.0)
	_log_clip.draw.connect(_draw_log)
	_panel.add_child(_log_clip)
	_run_view = Control.new()
	_run_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_run_view.draw.connect(_draw_run.bind(_run_view))
	_log_clip.add_child(_run_view)
	_taking_root = _add_full(_one, Control.new())
	_taking_root.draw.connect(_draw_taking)

	_inline = Control.new()
	_inline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inline.clip_contents = true
	_inline.draw.connect(_draw_inline)
	_panel.add_child(_inline)
	var tags := ["think it", "think something smaller", "leaves a gap"]
	for i in 3:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_stylebox_override("normal", _box(Color(WIRE, 0.06), Color.TRANSPARENT, 0, 0))
		button.add_theme_stylebox_override("hover", _box(Color(WIRE, 0.1), WIRE, 0, 0))
		button.add_theme_stylebox_override("pressed", _box(Color(WIRE, 0.2), WIRE, 0, 0))
		button.add_theme_stylebox_override("disabled", _box(Color(WIRE, 0.06), Color.TRANSPARENT, 0, 0))
		button.pressed.connect(pick.bind(i))
		_inline.add_child(button)
		_inline_buttons.append(button)
		var key := _label(_mono_bold, 12, WIRE)
		key.text = str(i + 1)
		_inline.add_child(key)
		_inline_keys.append(key)
		var say := _line_label(_serif_italic if i == 2 else _serif, PANEL_SIZE, Color(WIRE, 0.85) if i == 2 else INK)
		_inline.add_child(say)
		_inline_says.append(say)
		var tag := _label(_mono_wide, 11, WIRE_DIM)
		tag.text = tags[i]
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_inline.add_child(tag)
		_inline_tags.append(tag)
		var rule := ColorRect.new()
		rule.color = Color(WIRE_DIM, 0.55)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_inline.add_child(rule)
		_inline_rules.append(rule)


## A label whose lines are exactly `line` apart.
func _line_label(font: Font, size: int, color: Color, line := PANEL_LINE) -> Label:
	var label := _label(font, size, color)
	label.label_settings.line_spacing = line - font.get_height(size)
	return label


func _spacer(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func _build_small() -> void:
	_prompt = PanelContainer.new()
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_stylebox_override("panel", _box(Color(VOID, 0.7), WIRE_DIM, 11, 5))
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hud.add_child(_prompt)
	_anchor(_prompt, 0.5, 0.5, 0.5, 0.5)
	_prompt.offset_top = 26
	_prompt.offset_bottom = 26
	_prompt_label = _label(_mono_wide, 13, WIRE)
	_prompt.add_child(_prompt_label)

	_status = _label(_mono_wide, 12, WIRE_DIM, 6)
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_classic_left.add_child(_status)
	_anchor(_status, 0.0, 1.0, 0.0, 1.0)
	_status.offset_left = EDGE
	_status.offset_top = -20
	_status.offset_bottom = -20

	var hint_font := _vary(_mono, 2.0, 0.0)
	hint_font.spacing_space = 3
	_hint = _label(hint_font, 11, WIRE, 7)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.label_settings.outline_color.a = 0.85
	_hint_halo = _shader_rect(KEY_SHADER)
	_hint_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_halo.show_behind_parent = true
	_hint_halo.material.set_shader_parameter("left_of_it", Vector3(0.07, 0.08, 0.1))
	_hint_halo.material.set_shader_parameter("soft", Vector2(44.0, 22.0))
	_hint.add_child(_hint_halo)
	_hud.add_child(_hint)
	_anchor(_hint, 0.0, 1.0, 1.0, 1.0)
	_hint.offset_top = -20
	_hint.offset_bottom = -20


func _card_shell(alpha: float) -> Control:
	var card := _add_full(self, Control.new())
	card.process_mode = Node.PROCESS_MODE_ALWAYS     # cards keep working while the tree is paused
	_add_full(card, _overlay(Color(VOID, alpha)))
	return card


func _card_column(card: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 14)
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.add_child(box)
	_anchor(box, 0.0, 0.5, 0.0, 0.5)
	return box


func _build_black_card() -> void:
	_black_card = _add_full(self, Control.new())
	_black_card.z_index = 2                   # over_black() words are at 1
	_add_full(_black_card, _overlay(Color.BLACK))
	_black_label = _label(_serif_title, 128, INK)
	_black_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_black_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add_full(_black_card, _black_label)
	_black_card.visible = false


func _build_card() -> void:
	_card = _card_shell(0.985)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.z_index = 3

	# the first light, off to the right, breathing
	var glow := _shader_rect(GLOW_SHADER)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(glow)
	_place_light(glow, 460.0)
	var point := Gradient.new()
	point.set_color(0, WIRE)
	point.add_point(0.07, WIRE)
	point.add_point(0.1, Color(WIRE, 0.42))
	point.add_point(0.45, Color(WIRE, 0.09))
	point.set_color(point.get_point_count() - 1, Color(WIRE, 0.0))
	var light := _glow_rect(point, 28.0)
	_card.add_child(light)
	_card.set_meta("lights", [glow, light])
	var breathe := light.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breathe.tween_property(light, "modulate:a", 0.25, 2.25)
	breathe.tween_property(light, "modulate:a", 1.0, 2.25)

	_card_box = _card_column(_card)
	_card_eyebrow = _label(_vary(_mono, 2.0, 0.0), 12, WIRE_DIM)
	_card_box.add_child(_card_eyebrow)
	_card_title = _label(_serif_title, 128, INK)
	_card_box.add_child(_card_title)
	_card_body = _label(_serif_italic, 22, WIRE)
	_card_body.label_settings.line_spacing = 5.0
	_card_box.add_child(_card_body)
	var lines_pad := MarginContainer.new()
	lines_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines_pad.add_theme_constant_override("margin_top", 8)
	_card_box.add_child(lines_pad)
	_card_lines = _label(_mono, 13, WIRE_DIM.lerp(WIRE, 0.3))
	_card_lines.label_settings.line_spacing = 6.0
	lines_pad.add_child(_card_lines)
	_card_credit = _label(_mono, 12, WIRE_DIM)
	_card_box.add_child(_card_credit)

	var button_pad := MarginContainer.new()
	button_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button_pad.add_theme_constant_override("margin_top", 12)
	button_pad.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card_box.add_child(button_pad)
	_card_button = Button.new()
	_card_button.name = "CardButton"
	_card_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_card_button.add_theme_font_override("font", _mono_bold)
	_card_button.add_theme_font_size_override("font_size", 13)
	_card_button.add_theme_stylebox_override("normal", _box(Color.TRANSPARENT, WIRE, 28, 12))
	_card_button.add_theme_stylebox_override("focus", _box(Color(WIRE, 0.1), WIRE, 28, 12))
	_card_button.add_theme_stylebox_override("hover", _box(WIRE, WIRE, 28, 12))
	_card_button.add_theme_stylebox_override("pressed", _box(INK, INK, 28, 12))
	_card_button.add_theme_color_override("font_color", INK)
	_card_button.add_theme_color_override("font_focus_color", INK)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		_card_button.add_theme_color_override(state, VOID)
	_card_button.pressed.connect(_on_card_button)
	button_pad.add_child(_card_button)


func _glow_rect(gradient: Gradient, radius: float) -> TextureRect:
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_light(rect, radius)
	return rect


func _place_light(rect: Control, radius: float) -> void:
	_anchor(rect, 0.78, 0.38, 0.78, 0.38)
	rect.offset_left = -radius
	rect.offset_top = -radius
	rect.offset_right = radius
	rect.offset_bottom = radius


func _build_paused() -> void:
	_paused = _card_shell(0.78)
	_paused.z_index = 4
	_paused.mouse_filter = Control.MOUSE_FILTER_STOP
	# what is written in the world stands behind it, and its lines look like the sliders
	var dark := _loose_halo(_paused)
	_anchor(dark, 0.0, 0.5, 0.0, 0.5)
	dark.offset_left = -60.0
	dark.offset_right = 700.0
	dark.offset_top = -235.0
	dark.offset_bottom = 235.0
	dark.material.set_shader_parameter("box", Vector2(760.0, 470.0))
	dark.material.set_shader_parameter("soft", 120.0)
	var box := _card_column(_paused)
	box.offset_left = 115
	box.offset_right = 115
	var title := _label(_serif_title, 60, INK)
	title.text = "Paused"
	box.add_child(title)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 0)
	box.add_child(rows)
	for one: Array in [["Continue", ""], ["Sound", "sound"], ["Mouse speed", "mouse"], ["Quit", ""]]:
		var root := Control.new()
		root.focus_mode = Control.FOCUS_ALL
		root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		root.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		rows.add_child(root)
		var label := _label(_serif_italic, 22, WIRE)
		label.text = one[0]
		root.add_child(label)
		var words := label.get_minimum_size()
		label.position.y = roundf((PAUSE_ROW - words.y) * 0.5)
		root.custom_minimum_size = Vector2(words.x + 20.0 if one[1] == "" else PAUSE_LINE.x + PAUSE_LINE.y + 12.0, PAUSE_ROW)
		root.draw.connect(_draw_pause_row.bind(_pause_rows.size()))
		root.gui_input.connect(_on_pause_row.bind(_pause_rows.size()))
		root.focus_entered.connect(root.queue_redraw)
		root.focus_exited.connect(root.queue_redraw)
		_pause_rows.append({"root": root, "label": label, "what": one[1], "at": _pause_at(one[1], 1.0)})
