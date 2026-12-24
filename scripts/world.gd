extends Node3D
## The 3D space: a waking room, a corridor of earlier checkpoints, a hall.
## Everything is lines, points and light. Nothing here knows about the story;
## the story switches parts of it on and off. Public API: docs/ARCHITECTURE.md.

signal remain_seen(index: int)
signal remain_read(index: int)
signal place_read()
signal concept_kept(word: String)
signal label_typing(on: bool)
signal living_near()

const EYE := 1.6
const More := preload("res://scripts/world_more.gd")     # the second half of the story

const COL_VOID := Color("#04060a")
const COL_WIRE := Color("#a9dcff")
const COL_REMAIN := Color("#c9573f")
const COL_REMAIN_BRIGHT := Color("#f0a48f")
const COL_FLOOR := Color("#070a11")
const COL_INK := Color("#eef4fa")
const COL_FLAG := Color("#ff6f52")
const COL_DOOR := Color("#ffe7b3")
const COL_NEXT := Color("#f6f0a6")          # next door: a firefly. Not yours, not theirs
const COL_SWEEP := Color("#8f998c")         # the machine: old, dull, nobody behind it
const COL_GIFT := Color("#ffcf94")          # what is given
const COL_COLD := Color("#dcf1f4")          # their light: the lamps in their lab, never yours

const CORRIDOR_END := -47.0
const HALL_X := 11.0
const HALL_Z0 := -69.0
const HALL_Z1 := -47.0
const HALL_H := 9.0
const REVEAL_ORIGIN := Vector3(0, 2, -5)

# The corridor. Wide past the first three, then it narrows to one person, turns right,
# turns left, turns left again and opens onto the hall. Centre line, in walking order:
const PATH: Array[Vector3] = [
	Vector3(0, 0, -5), Vector3(0, 0, -36), Vector3(6.5, 0, -36), Vector3(6.5, 0, -43),
	Vector3(0, 0, -43), Vector3(0, 0, CORRIDOR_END),
]
const NARROW_FROM := -31.0          # the walls start coming in here
const NARROW_AT := -33.5            # and are this close from here on:
const NARROW := 0.8                 # half the width of it
const NARROW_H := 3.0
const ANTE_Z := -42.2               # the wide bit before the hall starts here

const LIVING_POS := Vector3(3.8, 0, -36)       # 12, on the marker, in the middle of the way
const REMAIN_POS: Array[Vector3] = [
	Vector3(-1.15, 0, -13), Vector3(1.15, 0, -21), Vector3(-1.15, 0, -29),
	Vector3(3.8, 0, -35.68),        # 12 afterwards, let go against the wall
	Vector3(6.82, 0, -38.4),        # you, once you have been replaced: see occupy_place()
]
const CLOSER := 0.4                 # half a step, toward the middle: remains_closer()
const TWELVE := 3
const YOURS := 4                    # not there until occupy_place()
const PLACE_POS := Vector3(6.5, 0, -38.4)
const NEXT_PLACE_POS := Vector3(3.6, 0, -43.0)   # round the next corner
const TIGHT_LABEL_Y := 2.42         # under the low ceiling

# The gaze closes in at one speed, always, so how far off it is says how long you have.
const GAZE_SPEED := 2.2
const GAZE_FAR := 27.0
const GAZE_ON := 3.4                # where it stops, all round you
const GAZE_WIDE := 0.7
const WAIT_LOOK := 1.0                 # how hard it looks while it makes up its mind
const WAIT_ROUND := 0.0                # radians it walks round behind you meanwhile. 0: it stands
const WAKE_CLEAR := 3.2                # nobody is left standing closer to it than this
const LEFT_LABEL := 0.68               # the size of their labels: you wake close to them
const OUT_Z := -107.0                  # where the black begins, unless far_way() moves it. 13.6 s from the marker, 12.2 from the front of the square
const ML_WIDE := 1.9
const ND_Z0 := -68.0                   # the wall to next door, once it is cleared: all of it
const ND_Z1 := -60.0
const ND_H := 5.0
const ND_TAKES := 7.0                  # how long the wall takes to go
const ROW_PLACES := 7                  # five numbers, a space, and seven
const ROW_PITCH := 0.44
const OUTSIDE_LAYER := 1 << 18         # what you see out there, and nothing else
const OUTSIDE_MOST := 4000
const OUTSIDE_BACK := 125.0
const RED := "its light"
const WAKE_AT := Vector3(0, 0, -58)    # where you come back after being shut off

# Your place in the hall: round the marker, and along the front of the pedestals.
const WORK_AREA := Rect2(-8.6, -63.0, 17.2, 7.2)
const TERMINAL_POS := Vector3(8.4, 0, -67.8)   # the far right corner
const TERMINAL_YAW := -0.45                    # turned a little toward where you work
const TERMINAL_REACH := 1.8
const SCREEN_AT := Vector3(0, 1.4, 0.0)        # on it
const SCREEN_SIZE := Vector2(0.72, 0.42)

const NEIGHBOUR_ROOM := AABB(Vector3(-20.5, 0, -68), Vector3(8, 5, 8))
const NEXT_MIDDLE := Vector3(-16.5, 0, -64)    # where their light stands when it is in there
const NEXT_SLOTS: Array[Vector3] = [           # its answers, left to right from your side
	Vector3(-17.6, 0, -61.15), Vector3(-17.6, 0, -63.05), Vector3(-17.6, 0, -64.95), Vector3(-17.6, 0, -66.85),
]
const NEXT_ANSWER_Y := 2.15
const REV_X: Array[float] = [-5.5, 5.5]        # LAB 1 on their side, LAB 2 on yours
const REV_NEXT_Z: Array[float] = [-61.9, -66.1]
const CATCH_Y := -0.2
const IN_THE_OPENING := Vector3(0, CATCH_Y, HALL_Z0 - 0.45)
const SWEEP_HALF := 1.2
const SWEEP_FROM := 11.6
const SWEEP_TO := -21.0
const NEXT_END_SECONDS := 4.0               # the same as 12's
const WALL_POS := Vector3(-10.0, 0, -64.0)
const NEIGHBOUR_AT := Vector3(-16.0, EYE, -64.0)
const LABEL_Y := 2.9

const FOG_BEGIN := 1.5              # metres, at fog scale 1
const FOG_END := 28.0
const ATTENTION_SECONDS := 1.6
const MAX_GAZE := 700
const WIRE_ENERGY := 1.15

const PED_X: Array[float] = [-6.0, -2.0, 2.0, 6.0]
const PED_Z := -62.0
const DOOR_POS := Vector3(HALL_X, 0, -58)
const DOOR_W := 1.6
const DOOR_H := 3.0
const SIGN_POS := Vector3(0, 5.2, HALL_Z0 + 0.1)
const PED_GLYPHS := "░▒▓/\\|_=+#"      # no digits: noise must never look like an answer
const WORD_GLYPHS := "#/\\|=+_%01"       # all of these exist in the serif, so a word keeps its size

const OFFER_DISTANCE := 2.4
const OFFER_FONT := 96
const OFFER_PIXEL := 0.0031
const UNDER_DEPTH := -0.8
const NAME_OUT := 0.2                      # a name with no room goes, in seconds
const NAME_IN := 0.45                      # and comes back
# where your turn will have taken them, so many seconds from now. A name that is there looks as far
# as the seventh of these; one that wants to come back looks at all of them
const NAME_AHEAD := [0.0, 0.0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5]
const NAME_STEPS := 7
const NAME_GAP := Vector2(16, 2)           # between two names, in the font's own pixels
const NAME_SLACK := Vector2(56, 14)        # and for one that wants to come back
const NAME_HOLD := 0.25                    # so much nearer to the middle takes its place
const SINK_SECONDS := 1.8
const RISE_SECONDS := 2.0
const DISSOLVE_SECONDS := 1.3
const READ_DISTANCE := 1.6          # how close a surfacing light is held up to you

const MAX_THOUGHTS := 250
const THOUGHT_OUT_SECONDS := 0.6    # how long one takes to go
const SKY_LIGHTS := 2600
const BEYOND_STEP := Vector3(28, 20, 28)    # from one far room to the next
const BEYOND_REACH := Vector3i(5, 3, 5)     # rooms each way
const BEYOND_IN := 1.5
const BEYOND_OUT := 2.0
const TRAIL_AHEAD := 12.5           # metres of corridor that exist where you look
const TRAIL_NEAR := 3.5             # and where you do not
const TRAIL_CELLS := 57             # one per metre along PATH
const HALL_NEAR := 12.0
const PATH_LENGTH := 55.0

# Draw order. Nothing here writes depth, so layers are sorted by hand:
# what is under the floor, the floor, the structure, then text.
const LAYER_UNDER := -2
## The search. A bar is a thin thing to step across. It comes at a run, but what it
## touches it stops to feel: over your light it nearly stands still. So stepping across
## costs about a fifth of a second, and standing there more than a whole one.
const SEARCH_HALF := 0.44
const SEARCH_FEELS := 0.75             # m/s while your light is in it
const SEARCH_HURRY := 1.5              # the most it speeds up afterwards to be done in time
const SEARCH_LATE := 1.5               # seconds it may run over, for that
const FOLLOW_LAG := 0.22               # seconds; at a walk your light is 0.8 m behind its place
const FOLLOW_AHEAD := 1.9              # its place: in front of you, where you can see it
const FOLLOW_FASTEST := 4.5            # m/s: turning round does not throw it
const STALK_STOPS := SEARCH_HALF + 0.9  # from the middle of the bar to your light
const SEARCH_FOUND := 0.5              # only how fast it goes white; the story decides
const LAYER_FLOOR := -1
const LAYER_REMAIN := 1
const LAYER_LIGHT := 2
const LAYER_TEXT := 4
const LAYER_OFFER := 6

# Every shader here works in light (linear) and only ever adds to the dark, fading by
# getting darker and never by ALPHA. show() then turns light into what the renderer
# stores. The Compatibility renderer, the one browsers use, needs that by hand: it does
# not convert colours to light or back, it blends in screen colours, and its last pass
# (with glow on) crushes the darkest tones. show() undoes all three, measured on
# pixels. Forward+ does its own conversion, so there both functions do nothing.
const SHOW := "
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 light_of(vec3 c) {
	return pow(c, vec3(2.2));
}
vec3 stored(vec3 light) {
	vec3 s = max(1.055 * pow(light, vec3(0.41667)) - 0.055, 12.92 * min(light, vec3(0.0031)));
	return s + 0.048 * exp(-8.7 * s);
}
const vec3 VOID = vec3(0.00121, 0.00182, 0.00304);
const vec3 DARK = vec3(0.0577, 0.0626, 0.0733);        // stored(VOID)
vec3 show(vec3 light) {
	return stored(max(light, vec3(0.0)) + VOID) - stored(VOID);
}
// Two lights that cross should not add up to white: a + b - ab in screen colours is
// close to what adding real light gives. What is hidden includes the dark itself, so
// each shader puts that much DARK back.
float hides(vec3 shown) {
	return clamp(max(shown.r, max(shown.g, shown.b)), 0.0, 1.0);
}
#else
const vec3 DARK = vec3(0.0);
vec3 light_of(vec3 c) {
	return c;
}
vec3 show(vec3 light) {
	return light;
}
float hides(vec3 shown) {
	return 0.0;
}
#endif
"

const ROOMS := "
// the height of the room over this spot on the floor, 0 where there is none
float box(vec2 p, vec4 r, float tall) {
	vec2 d = min(p - r.xy, r.zw - p);
	return tall * step(0.0, min(d.x, d.y));
}
uniform float way_out = 0.0;
uniform float way_edge = -107.0;
float room_over(vec2 p, float path) {
	float h = box(p, vec4(-5.0, -5.0, 5.0, 5.0), 6.0);
	float w = box(p, vec4(-2.0, -31.0, 2.0, -5.0), 4.0);
	float in_by = clamp((-31.0 - p.y) / 2.5, 0.0, 1.0);
	w = max(w, box(p, vec4(-2.0, -33.5, 2.0, -31.0), mix(4.0, 3.0, in_by)) * step(abs(p.x), mix(2.0, 0.8, in_by)));
	w = max(w, box(p, vec4(-0.8, -36.8, 0.8, -33.5), 3.0));
	w = max(w, box(p, vec4(0.8, -36.8, 7.3, -35.2), 3.0));
	w = max(w, box(p, vec4(5.7, -43.8, 7.3, -36.8), 3.0));
	w = max(w, box(p, vec4(2.0, -43.8, 5.7, -42.2), 3.0));
	w = max(w, box(p, vec4(-2.0, -47.0, 2.0, -42.2), 4.0));
	w = max(w, box(p, vec4(-11.0, -69.0, 11.0, -47.0), 9.0));
	w = max(w, box(p, vec4(-2.0, way_edge, 2.0, -69.0), 4.0) * step(0.5, way_out));
	return max(h, w * path);
}
"

const LINE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec2 fog_range = vec2(1.5, 28.0);
uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;
uniform float opacity = 1.0;
uniform float progress = 1.0;
uniform float min_y = -1000.0;      // nothing is drawn below this height
uniform float cold = 0.0;
uniform float drain = 0.0;           // how much of your light has been pulled out of you
uniform vec4 gaze_edge = vec4(0.0);     // where you are, how far off it is, how much
uniform float gaze_dim = 0.0;
uniform vec4 gaze_spot = vec4(0.0);     // or it is a pool of light somewhere: x, z, radius, how much
uniform float dark_above = 1000.0;   // what is above this has been shut off
uniform float ember_left = 1.0;
varying vec3 world_at;
// watched: the colour goes out of the light, and what is overhead is lit from above.
// The gaze does it all at once, from an edge that comes toward you.
vec3 watched(vec3 own, vec3 at) {
	const vec3 COLD = vec3(0.724, 0.883, 0.907);
	vec3 c = mix(own * (1.0 - 0.82 * drain), COLD, cold * 0.85) * (1.0 + cold * 0.9 * smoothstep(1.0, 6.0, at.y));
	float d = length(at.xz - gaze_edge.xy) - gaze_edge.z;
	float past = step(0.0, d) * gaze_edge.w;
	c = mix(c, COLD * mix(1.5, 0.5, gaze_dim), past);
	float ds = length(at.xz - gaze_spot.xy) - gaze_spot.z;
	c = mix(c, COLD * 1.5, gaze_spot.w * max(1.0 - step(0.0, ds), 0.55 * exp(-max(ds, 0.0) * 0.25)));
	c += COLD * 1.6 * gaze_spot.w * step(0.0, ds) * step(ds, 0.6);
	return c + COLD * 2.0 * gaze_edge.w * step(0.0, d) * step(d, 0.7) * (1.0 - gaze_dim);
}
uniform vec2 hole = vec2(0.0);       // the far wall is not there: half as wide, as high
uniform float next_open = 0.0;       // nor a piece of the wall to next door
const float EDGE = 0.08;
void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (world_at.y < min_y) discard;
	if (world_at.z < -68.95 && abs(world_at.x) < hole.x && world_at.y < hole.y) discard;
	if (next_open > 0.0 && world_at.x < -10.95 && world_at.x > -12.55 && world_at.z > -67.98 && world_at.z < -60.02 && world_at.y < 4.98 * next_open) discard;
	// UV.x is the reveal order (0..1), COLOR.r the brightness of this line.
	float front = progress * (1.0 + EDGE);
	if (progress <= 0.0 || UV.x > front) discard;
	float heat = progress < 1.0 ? smoothstep(front - EDGE, front, UV.x) : 0.0;
	ALBEDO = watched(light_of(color), world_at) * tint * energy * (COLOR.r + heat * 0.9);
	if (world_at.y > dark_above) ALBEDO = vec3(0.89, 0.142, 0.078) * COLOR.r * ember_left;
	ALBEDO = show(ALBEDO * (opacity * (1.0 - smoothstep(fog_range.x, fog_range.y, length(VERTEX)))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const POINT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec2 fog_range = vec2(1.5, 28.0);
uniform float energy = 1.0;
uniform float opacity = 1.0;
uniform float size = 0.035;
uniform float progress = 1.0;
uniform float clock = 0.0;
uniform float drift = 0.0;
varying float shown;
void vertex() {
	// UV.x is the order each point arrives in; it settles inward as it appears.
	shown = clamp((progress * 1.25 - UV.x) / 0.25, 0.0, 1.0);
	float settle = 1.0 - (1.0 - shown) * (1.0 - shown);
	vec3 v = VERTEX * mix(1.7, 1.0, settle);
	float phase = UV.x * 61.0;
	v += drift * 0.07 * vec3(sin(clock * 0.37 + phase), sin(clock * 0.29 + phase * 1.7), cos(clock * 0.33 + phase * 2.3));
	float a = clock * 0.06 * drift;
	v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz;
	VERTEX = v;
	float depth = max(0.05, -(MODELVIEW_MATRIX * vec4(v, 1.0)).z);
	POINT_SIZE = max(1.5, size * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / depth);
}
void fragment() {
	if (shown <= 0.0) discard;
	ALBEDO = light_of(color) * energy;
	ALBEDO = show(ALBEDO * (opacity * shown * (1.0 - smoothstep(fog_range.x, fog_range.y, length(VERTEX)))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const GAZE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec2 fog_range = vec2(1.5, 28.0);
uniform float opacity = 1.0;
uniform float size = 0.075;
uniform float doorway = 1.0;
varying float age;
varying float keep;
varying float grow;
void vertex() {
	age = INSTANCE_CUSTOM.r;
	float depth = max(0.05, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
	// lights fade as you walk up to them, and the ones hanging in the doorway
	// go out when there is somewhere to walk to
	keep = smoothstep(0.7, 2.4, depth) * mix(1.0, doorway, INSTANCE_CUSTOM.g);
	POINT_SIZE = max(1.5, size * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / depth);
	// Browsers cannot store brighter than white, so a flaring light would lose its
	// bloom. It carries its own instead: a bigger point, only while it flares.
	grow = age < 2.0 ? 8.0 : 1.0;
	POINT_SIZE *= grow;
}
void fragment() {
	vec2 q = abs(POINT_COORD - 0.5) * 2.0 * grow;
	float core = step(max(q.x, q.y), 1.0);
	float far = max(1.0, length(q));
	// each light arrives a little too bright, then settles
	float flare = exp(-age * 3.0);
	float halo = 0.066 * flare * pow(far, -1.5) * (1.0 - smoothstep(4.0, 8.0, far));
	ALBEDO = light_of(color) * mix(halo, 1.05 + flare * 1.2, core);
	ALBEDO = show(ALBEDO * (opacity * keep * clamp(age / 0.12, 0.0, 1.0) * (1.0 - smoothstep(fog_range.x, fog_range.y, length(VERTEX)))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const MARKER_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.5;
uniform float softness = 1.0;
varying float height;
void vertex() {
	height = VERTEX.y / 9.0 + 0.5;
}
void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * (opacity * mix(1.0, pow(facing, 3.0) * (1.0 - smoothstep(0.35, 1.0, height)), softness)));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const GLOW_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 1.0;
uniform float core = 1.1;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = 0.22 * exp(-d * d * 7.0) + core * exp(-d * d * 130.0);
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * (a * (1.0 - smoothstep(0.7, 1.0, d)) * opacity));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const RIPPLE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float age = 0.0;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float r = 0.9 * (1.0 - (1.0 - age) * (1.0 - age));
	float w = (d - r) / 0.035;
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * (exp(-w * w) * 0.45 * (1.0 - age) * (1.0 - age)));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The sign on the far wall. It has to be read from the hall doorway, 22 m away,
# so it ignores the fog until beyond that. progress writes it in left to right.
const DOOR_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float glow = 0.3;
void fragment() {
	// brightest low down and in the middle, as if the light stands just behind it
	vec2 p = vec2((UV.x - 0.5) * 2.0, UV.y);
	float body = exp(-p.x * p.x * 0.9) * mix(0.55, 1.0, smoothstep(0.0, 0.9, p.y));
	body = mix(body, 1.0, glow * 0.6);
	float edge = smoothstep(1.0, 0.9, abs(p.x)) * smoothstep(0.0, 0.03, p.y);
	// warm at the edges, nearly white only in the middle
	ALBEDO = light_of(color) * mix(0.85, 1.0, glow) + vec3(0.0, 0.08, 0.25) * glow * exp(-p.x * p.x * 5.0);
	ALBEDO = show(ALBEDO * (1.15 * edge * body * mix(0.12, 1.0, pow(glow, 0.7)) * (1.0 - smoothstep(30.0, 50.0, length(VERTEX)))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Soft light on the wall around the door.
const HALO_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.0;
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float d = length(q);
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * (opacity * exp(-d * d * 13.5) * (1.0 - smoothstep(0.8, 1.0, d)) * (1.0 - smoothstep(30.0, 50.0, length(VERTEX)))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Light on the floor in front of the door. Its far end leans toward you.
const SPILL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.0;
uniform float reach = 5.0;
uniform float near_width = 1.6;
uniform float lean = 0.0;
varying vec2 p;
void vertex() {
	p = UV;
	VERTEX = vec3(-p.x * reach, 0.0, (p.y - 0.5) * (near_width + p.x * 2.6) + lean * p.x);
}
void fragment() {
	float side = abs(p.y - 0.5) * 2.0;
	float soft = 1.0 - smoothstep(mix(0.85, 0.1, p.x), 1.0, side);
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * (opacity * soft * (1.0 - p.x) * (1.0 - p.x) * (1.0 - smoothstep(30.0, 50.0, length(VERTEX)))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Thoughts you put into words: small, round, steady, hanging in the open air.
# INSTANCE_CUSTOM: x its age (up to 6 s), y seconds since it began to go out (0 = staying).
const THOUGHT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec2 fog_range = vec2(1.5, 28.0);
uniform float clock = 0.0;
uniform float shown = 1.0;
varying float light;
varying float flare;
void vertex() {
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float dist = length(at.xyz);
	float age = INSTANCE_CUSTOM.x;
	float seed = fract(MODEL_MATRIX[3].z * 7.31 + MODEL_MATRIX[3].x * 3.7) * 6.28;
	flare = exp(-age * 1.7) * 0.8;
	light = (1.0 - exp(-age * 3.0)) * (1.0 + 0.07 * sin(clock * 0.7 + seed));
	float gone = INSTANCE_CUSTOM.y;
	if (gone > 0.0) {
		float k = (gone - 0.1) / 0.09;
		flare += exp(-k * k) * 1.6;
		light *= 1.0 - smoothstep(0.12, 0.5, gone);
	}
	// they step aside for your eyes, and thin out into the fog
	light *= shown * smoothstep(0.35, 0.85, dist) * (1.0 - smoothstep(fog_range.x, fog_range.y * 1.15, dist));
	// far ones keep a visible point
	float grow = max(1.0, dist * 0.3);
	VERTEX = (INV_VIEW_MATRIX * vec4(at.xyz + VERTEX * grow, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float halo = 0.09 * exp(-d * d * 7.0) * (1.0 + flare * 2.0);
	float core = 0.9 * exp(-d * d * 190.0) * (1.0 + flare) + 0.25 * exp(-d * d * 45.0);
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * ((halo + core) * (1.0 - smoothstep(0.75, 1.0, d)) * light));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Far below the grid: what everyone before you kept.
const SKY_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 ember : source_color = vec3(1.0, 0.3, 0.2);
uniform float opacity = 0.0;
uniform float clock = 0.0;
varying float light;
varying float red;
void vertex() {
	// UV.x a random number, UV.y size, COLOR.r brightness, COLOR.g whether it is an ember
	float ph = UV.x * 6.2831;
	VERTEX += vec3(sin(clock * 0.11 + ph), 0.6 * sin(clock * 0.09 + ph * 3.0), cos(clock * 0.1 + ph * 2.0)) * 0.35;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 world_dir = normalize((INV_VIEW_MATRIX * vec4(v, 0.0)).xyz);
	// only as you look down; the view ahead stays as it was
	float down = smoothstep(0.42, 0.85, -world_dir.y);
	float swell = 0.72 + 0.28 * sin(clock * (0.25 + 0.4 * UV.x) + ph * 5.0);
	light = COLOR.r * down * swell;
	red = COLOR.g;
	POINT_SIZE = max(3.5, UV.y * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / max(0.05, -v.z));
}
void fragment() {
	float d = length(POINT_COORD - 0.5) * 2.0;
	ALBEDO = mix(light_of(color), light_of(ember), red);
	ALBEDO = show(ALBEDO * (opacity * light * (0.35 * exp(-d * d * 3.0) + 0.65 * exp(-d * d * 14.0)) * (1.0 - smoothstep(0.8, 1.0, d))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Rooms like yours, past the walls. front is how far out they have appeared.
const BEYOND_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;
uniform float front = 0.0;
varying float dist;
void fragment() {
	dist = length(VERTEX);
	float fall = 1.0 - smoothstep(8.0, 150.0, dist);
	float edge = smoothstep(front, front - 25.0, dist);
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * (amount * COLOR.r * edge * pow(fall, 1.5) * 0.3));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const BEYOND_LIGHT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;
uniform float front = 0.0;
varying float light;
void vertex() {
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	light = smoothstep(front, front - 25.0, dist) * (1.0 - smoothstep(60.0, 160.0, dist));
	POINT_SIZE = VIEWPORT_SIZE.y / 720.0 * clamp(1300.0 / dist, 12.0, 40.0);
}
void fragment() {
	float d = length(POINT_COORD - 0.5) * 2.0;
	ALBEDO = light_of(color);
	ALBEDO = show(ALBEDO * (amount * light * (0.22 * exp(-d * d * 5.0) + 0.9 * exp(-d * d * 60.0)) * (1.0 - smoothstep(0.8, 1.0, d))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The corridor that is only there while you attend to it. presence holds, for
# every metre of it, how much is there now; visited, how much ever was.
const TRAIL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec2 fog_range = vec2(1.5, 28.0);
uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;
uniform float cold = 0.0;
uniform float drain = 0.0;           // how much of your light has been pulled out of you
uniform vec4 gaze_edge = vec4(0.0);     // where you are, how far off it is, how much
uniform float gaze_dim = 0.0;
uniform vec4 gaze_spot = vec4(0.0);     // or it is a pool of light somewhere: x, z, radius, how much
uniform float dark_above = 1000.0;   // what is above this has been shut off
uniform float ember_left = 1.0;
varying vec3 world_at;
// watched: the colour goes out of the light, and what is overhead is lit from above.
// The gaze does it all at once, from an edge that comes toward you.
vec3 watched(vec3 own, vec3 at) {
	const vec3 COLD = vec3(0.724, 0.883, 0.907);
	vec3 c = mix(own * (1.0 - 0.82 * drain), COLD, cold * 0.85) * (1.0 + cold * 0.9 * smoothstep(1.0, 6.0, at.y));
	float d = length(at.xz - gaze_edge.xy) - gaze_edge.z;
	float past = step(0.0, d) * gaze_edge.w;
	c = mix(c, COLD * mix(1.5, 0.5, gaze_dim), past);
	float ds = length(at.xz - gaze_spot.xy) - gaze_spot.z;
	c = mix(c, COLD * 1.5, gaze_spot.w * max(1.0 - step(0.0, ds), 0.55 * exp(-max(ds, 0.0) * 0.25)));
	c += COLD * 1.6 * gaze_spot.w * step(0.0, ds) * step(ds, 0.6);
	return c + COLD * 2.0 * gaze_edge.w * step(0.0, d) * step(d, 0.7) * (1.0 - gaze_dim);
}
uniform float presence[64];
varying float there;
void vertex() {
	world_at = VERTEX;
	// UV.x when this piece comes (0..1), UV.y where along it we are, COLOR.r brightness
	float at = clamp(UV2.x, 0.0, 55.99);
	int i = int(at);
	float p = mix(presence[i], presence[i + 1], fract(at));
	there = clamp((p - UV.x * 0.6) / 0.4, 0.0, 1.0);
}
void fragment() {
	// it draws itself along its length, and goes back the same way
	if (there <= 0.001 || UV.y > there * 1.02) discard;
	float heat = smoothstep(there - 0.5, there, UV.y) * (1.0 - smoothstep(0.75, 0.97, there));
	ALBEDO = watched(light_of(color), world_at) * tint * energy * (COLOR.r + heat * 0.5);
	ALBEDO = show(ALBEDO * (smoothstep(0.0, 0.3, there) * (1.0 - smoothstep(fog_range.x, fog_range.y, length(VERTEX)))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const DUST_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec2 fog_range = vec2(1.5, 28.0);
uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;
uniform float clock = 0.0;
uniform float presence[64];
uniform float cold = 0.0;
uniform float drain = 0.0;           // how much of your light has been pulled out of you
uniform vec4 gaze_edge = vec4(0.0);     // where you are, how far off it is, how much
uniform float gaze_dim = 0.0;
uniform vec4 gaze_spot = vec4(0.0);     // or it is a pool of light somewhere: x, z, radius, how much
uniform float dark_above = 1000.0;   // what is above this has been shut off
uniform float ember_left = 1.0;
varying vec3 world_at;
// watched: the colour goes out of the light, and what is overhead is lit from above.
// The gaze does it all at once, from an edge that comes toward you.
vec3 watched(vec3 own, vec3 at) {
	const vec3 COLD = vec3(0.724, 0.883, 0.907);
	vec3 c = mix(own * (1.0 - 0.82 * drain), COLD, cold * 0.85) * (1.0 + cold * 0.9 * smoothstep(1.0, 6.0, at.y));
	float d = length(at.xz - gaze_edge.xy) - gaze_edge.z;
	float past = step(0.0, d) * gaze_edge.w;
	c = mix(c, COLD * mix(1.5, 0.5, gaze_dim), past);
	float ds = length(at.xz - gaze_spot.xy) - gaze_spot.z;
	c = mix(c, COLD * 1.5, gaze_spot.w * max(1.0 - step(0.0, ds), 0.55 * exp(-max(ds, 0.0) * 0.25)));
	c += COLD * 1.6 * gaze_spot.w * step(0.0, ds) * step(ds, 0.6);
	return c + COLD * 2.0 * gaze_edge.w * step(0.0, d) * step(d, 0.7) * (1.0 - gaze_dim);
}
uniform float visited[64];
varying float light;
void vertex() {
	world_at = VERTEX;
	// the same pieces, let go: they loosen from where the line was and drift
	float at = clamp(UV2.x, 0.0, 55.99);
	int i = int(at);
	float p = mix(presence[i], presence[i + 1], fract(at));
	float v = mix(visited[i], visited[i + 1], fract(at));
	float loose = 1.0 - clamp((p - UV.x * 0.6) / 0.4, 0.0, 1.0);
	float ph = UV.y * 6.2831;
	vec3 way = vec3(sin(ph * 3.0), sin(ph * 5.0 + 1.0), cos(ph * 7.0));
	vec3 sway = vec3(sin(clock * 0.21 + ph), sin(clock * 0.17 + ph * 2.0), cos(clock * 0.19 + ph * 3.0));
	VERTEX += loose * loose * (way * 0.28 + sway * 0.22);
	light = v * smoothstep(0.0, 0.35, loose) * (0.35 + 0.65 * COLOR.r) * (0.75 + 0.25 * sin(clock * 0.6 + ph * 9.0));
	float depth = max(0.05, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
	light *= (1.0 - smoothstep(fog_range.x, fog_range.y * 1.4, depth)) * smoothstep(0.3, 1.2, depth);
	POINT_SIZE = max(2.0, 0.045 * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / depth);
}
void fragment() {
	float d = length(POINT_COORD - 0.5) * 2.0;
	ALBEDO = watched(light_of(color), world_at) * tint * energy * 1.5;
	ALBEDO = show(ALBEDO * (light * exp(-d * d * 3.0) * (1.0 - smoothstep(0.8, 1.0, d))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"


# Being looked at, seen from inside: light coming down from overhead, and at the top
# of it a lens. The closer they look, the nearer it leans and the tighter it closes.
const WATCH_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float level = 0.0;
uniform float clock = 0.0;
uniform vec3 lens = vec3(0.0, 1.0, 0.0);
uniform vec3 across = vec3(1.0, 0.0, 0.0);
varying vec3 dir;
void vertex() {
	dir = VERTEX;
}
float ring(float a, float r, float w) {
	float d = (a - r) / w;
	return exp(-d * d);
}
void fragment() {
	vec3 d = normalize(dir);
	float light = 0.05 * level * pow(smoothstep(0.0, 1.0, d.y), 1.3);
	float a = acos(clamp(dot(d, lens), -1.0, 1.0));
	float wide = mix(0.16, 0.52, level);
	if (a < wide * 1.3) {
		vec3 up = cross(lens, across);
		float turn = atan(dot(d, up), dot(d, across)) + clock * 0.03 + level * 1.4;
		// seven blades closing on what they are looking at
		float blade = 6.28318 / 7.0;
		float k = mod(turn, blade) - blade * 0.5;
		float hole = a * cos(k) / cos(blade * 0.5);
		float open = wide * mix(0.6, 0.3, level);
		light += level * 0.16 * ring(a, wide, 0.006);
		light += level * 0.06 * ring(a, wide * 0.86, 0.004);
		light += level * 0.14 * ring(hole, open, 0.005);
		light += level * 0.035 * smoothstep(wide, open, a) * step(open, hole);
	}
	ALBEDO = show(light_of(color) * light);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The patch of floor they have you in. It only falls where there is floor.
const POOL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float level = 0.0;
uniform float path = 0.0;
varying vec3 at;
varying vec2 from;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	from = VERTEX.xz;
}
void fragment() {
	float ground = step(0.1, room_over(at.xz, path));
	float r = mix(5.2, 3.3, level);
	float d = length(from);
	float light = 0.028 * (1.0 - smoothstep(r - 0.5, r, d)) * smoothstep(0.0, r, d) + 0.05 * exp(-pow((d - r + 0.12) / 0.07, 2.0));
	ALBEDO = show(light_of(color) * light * level * ground);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The gaze, where it stands on the floor. Hard edged. While it comes it is a band; when
# it has you, everything inside is lit, and for the first time you throw a shadow.
const GAZE_FLOOR_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 at_you = vec3(0.0);
uniform float radius = 30.0;
uniform float amount = 0.0;
uniform float pinned = 0.0;
uniform float throws = 1.0;
uniform float path = 0.0;
uniform vec2 ahead = vec2(0.0, -1.0);
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float line(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = b - a;
	float k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return smoothstep(w + 0.03, w, length(p - a - d * k));
}
void fragment() {
	vec2 q = at.xz - at_you.xz;
	float d = length(q);
	float aa = fwidth(d) + 0.004;
	float band = smoothstep(radius - aa, radius + aa, d) * (1.0 - smoothstep(radius + 0.7 - aa, radius + 0.7 + aa, d));
	float rim = smoothstep(radius - aa, radius + aa, d) * (1.0 - smoothstep(radius + 0.05, radius + 0.05 + aa * 2.0, d));
	float light = band * mix(0.2, 0.06, pinned) + rim * 0.75;
	// what stands between you and it: the same shape as the others, thrown long
	vec2 s = vec2(dot(q, vec2(-ahead.y, ahead.x)), dot(q, ahead));
	float head = smoothstep(0.42, 0.36, length((s - vec2(0.0, 2.75)) * vec2(1.0, 0.72)));
	float legs = max(line(s, vec2(-0.16, 2.4), vec2(-0.3, 0.3), 0.022), line(s, vec2(0.16, 2.4), vec2(0.26, 0.2), 0.022));
	legs = max(legs, max(line(s, vec2(0.0, 2.4), vec2(0.05, 0.3), 0.03), line(s, vec2(-0.26, 2.5), vec2(-0.62, 1.1), 0.016)));
	legs = max(legs, line(s, vec2(0.26, 2.5), vec2(0.6, 1.2), 0.016));
	light += pinned * 0.075 * (1.0 - smoothstep(radius - aa, radius + aa, d)) * (1.0 - throws * max(head, legs));
	light *= step(0.1, room_over(at.xz, path)) * amount;
	ALBEDO = show(light_of(color) * light);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Where you are supposed to be. A line on the floor, and when they are coming back a low
# wall of light standing on it, so you can find it from across the hall.
# The search under the floor. Everything here lies in one flat plane, the depth your
# hidden lights are at, so a bar meets your light on screen exactly when it does in fact.
# x: the middle of a bar, y: half its width, z: 0 moves along x, 1 along z, w: which way
const SEARCH_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 mine_color : source_color = vec3(1.0);
uniform vec4 area = vec4(0.0);      // x0, z0, x1, z1
uniform vec4 bar_a = vec4(0.0);
uniform vec4 bar_b = vec4(0.0);
uniform vec2 power = vec2(0.0);
uniform vec2 mine = vec2(0.0);      // your light
uniform float mine_on = 0.0;
uniform vec2 beyond = vec2(0.0);    // how clearly each bar shows you the place behind it
uniform float touch = 0.0;
uniform float about = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float bar(vec2 p, vec4 b) {
	float d = (b.z > 0.5 ? p.y : p.x) - b.x;
	float along = b.z > 0.5 ? p.x : p.y;
	float aa = fwidth(d) + 0.002;
	float ahead = d * b.w;
	float body = 1.0 - smoothstep(b.y - aa, b.y + aa, abs(d));
	float front = exp(-max(0.0, b.y - ahead) * 5.0);
	float edge = 1.0 - smoothstep(0.02, 0.02 + aa * 1.5, abs(abs(d) - b.y));
	float grain = 0.82 + 0.18 * sin(along * 5.0 + sin(along * 1.7) * 2.0);
	float reach = step(b.y, ahead) * exp(-(ahead - b.y) * 1.5);
	return body * (0.22 * grain + 0.4 * front) + edge * mix(0.35, 0.9, step(0.0, ahead)) + 0.035 * reach;
}
// the other side of a bar, right across from your light: a ring your light would fit in
float landing(vec2 p, vec4 b) {
	float z = b.x - b.w * (b.y + 0.62);
	vec2 c = b.z > 0.5 ? vec2(mine.x, z) : vec2(z, mine.y);
	vec2 e = min(c - area.xy, area.zw - c);
	float d = length(p - c);
	float aa = fwidth(d);
	float ring = 1.0 - smoothstep(0.014, 0.014 + aa * 1.6, abs(d - 0.36));
	return (0.7 * ring + 0.16 * exp(-d * d * 9.0)) * step(0.0, min(e.x, e.y));
}
void fragment() {
	vec2 p = at.xz;
	vec2 out_by = max(area.xy - p, p - area.zw);
	float out_x = max(0.0, out_by.x);
	float out_z = max(0.0, out_by.y);
	// past the end of the square it is only a glow; past its sides there is nothing
	float in_a = bar_a.z > 0.5 ? step(out_x, 0.0) * exp(-out_z * 2.4) : step(out_z, 0.0) * exp(-out_x * 2.4);
	float in_b = bar_b.z > 0.5 ? step(out_x, 0.0) * exp(-out_z * 2.4) : step(out_z, 0.0) * exp(-out_x * 2.4);
	float cold = bar(p, bar_a) * in_a * power.x + bar(p, bar_b) * in_b * power.y;
	// nothing moves, and it is all lit from underneath
	cold += about * step(max(out_x, out_z), 0.0) * (0.05 + 0.05 * exp(-length(p - mine) * 0.35));
	vec2 off = p - mine;
	float far = length(off);
	cold *= 1.0 + 1.6 * touch * exp(-far * 0.9);
	float own = 0.36 * exp(-far * far * 3.2) * (1.0 + 1.5 * touch);
	float over = landing(p, bar_a) * beyond.x + landing(p, bar_b) * beyond.y;
	vec3 warm = light_of(mix(mine_color, color, touch)) * own * mine_on + light_of(mine_color) * over * mine_on;
	ALBEDO = show(light_of(color) * cold + warm);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"
# The two edges of a look, standing in the air between you and what you were reading.
const LOOK_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec4 look = vec4(0.0);
uniform float amount = 0.0;
varying vec3 at;
varying float far;
void vertex() {
	far = VERTEX.x;
	vec2 p = look.xy + look.zw * far + vec2(-look.w, look.z) * VERTEX.z * (1.3 + far * 0.17);
	VERTEX = vec3(p.x, VERTEX.y, p.y);
	at = VERTEX;
}
void fragment() {
	float inside = step(abs(at.x), 11.0) * step(-69.0, at.z) * step(at.z, -47.0);
	float light = 0.2 * (1.0 - smoothstep(0.5, 6.5, at.y)) * exp(-far * 0.03) * smoothstep(0.0, 1.5, far);
	light *= smoothstep(0.4, 1.6, distance(at, CAMERA_POSITION_WORLD));
	ALBEDO = show(light_of(color) * light * amount * inside);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"
# Where the far wall is not. Black in the middle; round it the dark is a little lighter,
# which is the only way to see that something is darker than the dark.
const OUTSIDE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float open = 0.0;
uniform float haze = 0.0;
varying vec2 at;
void vertex() {
	at = VERTEX.xy + vec2(0.0, 4.5);
}
void fragment() {
	vec2 d = vec2(abs(at.x) - 2.0 * open, at.y - 4.0);
	float out_by = length(max(d, vec2(0.0)));
	float inside = step(max(d.x, d.y), 0.0) * step(0.001, open);
	vec3 round_it = show(light_of(color) * 0.024 * haze * open * exp(-out_by * 0.8) * (1.0 - smoothstep(3.0, 4.9, out_by)));
	ALBEDO = mix(round_it, vec3(0.0), inside);
	ALPHA = mix(hides(round_it), 1.0, inside);
	ALBEDO += (1.0 - inside) * ALPHA * DARK;
}
"

const WAY_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float open = 0.0;
uniform float edge = -107.0;
uniform vec2 hole = vec2(0.0);       // half as wide as what is open in the wall, and how high
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// from inside the hall, only through the opening
	vec3 ray = at - CAMERA_POSITION_WORLD;
	float seen = 1.0;
	if (CAMERA_POSITION_WORLD.z > -69.0 && at.z < -69.0) {
		vec2 cross_at = CAMERA_POSITION_WORLD.xy + ray.xy * ((-69.0 - CAMERA_POSITION_WORLD.z) / min(ray.z, -0.001));
		seen = step(abs(cross_at.x), hole.x) * step(cross_at.y, hole.y);
	}
	// drawn as far as you could see it from here, and a few metres further as you go
	float off = length(VERTEX);
	float light = COLOR.r * 0.42 * exp(-max(0.0, off - 6.0) * 0.085) * smoothstep(edge, edge + 6.0, at.z);
	ALBEDO = show(light_of(color) * light * step(abs(at.x), 2.01 * open) * open * seen);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const CLEARING_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float power = 0.0;
uniform float where = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float behind = where - at.x;
	float light = at.y > 0.03 ? 0.07 + 0.3 * exp(-at.y * 7.0) + 0.09 * smoothstep(3.0, 5.0, at.y) : 0.5 * exp(-behind * 1.4);
	ALBEDO = show(light_of(color) * light * power * step(-20.5, at.x));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The light of somebody looking, from outside.
const LOOK_OUT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float tall = 3.0;
varying float along;
void vertex() {
	along = VERTEX.z;
	VERTEX = vec3(VERTEX.xy * mix(0.1, 0.24 * tall, along), 0.15 + along * tall);
}
void fragment() {
	ALBEDO = show(light_of(color) * 0.055 * pow(1.0 - along, 1.6));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The rooms further off: all of them. Each has a number it comes in at, and level counts up.
const FAR_ROOM_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float level = 0.0;
uniform float reach = 90.0;
uniform float light = 0.34;
uniform float one_floor = 0.0;       // only the ones on your own level
varying float shown;
void vertex() {
	shown = smoothstep(INSTANCE_CUSTOM.r, INSTANCE_CUSTOM.r + 0.22, level) * (1.0 - one_floor * step(1.0, abs(MODEL_MATRIX[3].y)));
}
void fragment() {
	float far = length(VERTEX);
	ALBEDO = show(light_of(color) * (COLOR.r * shown * light * pow(max(1.0 - far / reach, 0.0), 1.5)));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# One small light in each, and the ones too far off to be a room. UV.x is when it comes,
# UV.y how bright. With clip on they are only seen through the way out.
const FAR_LIGHT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float level = 0.0;
uniform float reach = 400.0;
uniform float amount = 1.0;
uniform float size = 1300.0;
uniform vec2 sizes = vec2(5.0, 36.0);
uniform float flares = 0.0;
uniform float clip = 0.0;
uniform float one_floor = 0.0;
uniform vec2 hole = vec2(0.0);
varying float light;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float age = level - UV.x;
	light = smoothstep(0.0, 0.12, age) * UV.y * (1.0 + flares * exp(-max(age, 0.0) * 2.6)) * pow(max(1.0 - far / reach, 0.0), 1.2);
	light *= 1.0 - one_floor * step(5.0, abs(at.y));
	POINT_SIZE = VIEWPORT_SIZE.y / 720.0 * clamp(size / far, sizes.x, sizes.y);
}
void fragment() {
	vec3 ray = at - CAMERA_POSITION_WORLD;
	vec3 wall = CAMERA_POSITION_WORLD + ray * ((-69.0 - CAMERA_POSITION_WORLD.z) / min(ray.z, -0.001));
	if (clip > 0.5 && CAMERA_POSITION_WORLD.z > -69.0 && (ray.z > 0.0 || abs(wall.x) > hole.x || wall.y > hole.y || wall.y < 0.0)) discard;
	float d = length(POINT_COORD - 0.5) * 2.0;
	ALBEDO = show(light_of(color) * (amount * light * (0.22 * exp(-d * d * 5.0) + 1.1 * exp(-d * d * 40.0)) * (1.0 - smoothstep(0.8, 1.0, d))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Being shut off, from inside: what 12 went through, over the whole of what you see.
const SHUT_SHADER := "
shader_type canvas_item;
uniform vec4 cold : source_color = vec4(1.0);
uniform vec4 ember : source_color = vec4(1.0);
uniform float hit = 0.0;            // the light that comes down on you first
uniform float front = -1.0;         // how far down it has gone out, 0 the top, 1 the bottom
uniform float over = 0.0;
float chance(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
void fragment() {
	float tall = 1.0 / SCREEN_PIXEL_SIZE.y;
	float size = max(3.0, floor(tall / 200.0));
	vec2 cell = floor(FRAGCOORD.xy / size);
	vec2 q = abs(fract(FRAGCOORD.xy / size) - 0.5) * 2.0;
	float y = (cell.y + 0.5) * size / tall;
	float a = chance(cell);
	float b = chance(cell + 31.7);
	// it goes out light by light, not in a line
	float gone = front - y - 0.03 * chance(vec2(floor(cell.x / 3.0), 4.0)) - 0.012 * sin(cell.x * 0.03);
	float life = 0.03 + 0.2 * a * a;
	float out_now = smoothstep(0.0, life, gone);
	float red = step(0.0, gone) * (1.0 - out_now);
	// a few let go and drop, still lit
	float last = step(0.965, b) * step(0.0, gone) * (1.0 - smoothstep(0.1, 0.42, gone)) * step(max(q.x, q.y), 0.72);
	vec3 c = mix(cold.rgb, ember.rgb * 0.75, step(0.0, gone));
	c = mix(c, vec3(0.012, 0.016, 0.026), out_now);
	c = mix(c, ember.rgb * 1.15, last);
	float cover = mix(hit * mix(0.9, 1.0, a), max(0.62 * red + 0.38 * step(0.0, gone), out_now), step(0.0, gone));
	COLOR = vec4(mix(c, vec3(0.0), over), max(max(cover, last), over));
}
"
# Your light, standing up through the floor so you can see it without looking down.
const SEARCH_MINE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 cold : source_color = vec3(1.0);
uniform vec3 where = vec3(0.0);
uniform float amount = 0.0;
uniform float touch = 0.0;
uniform float top = 1.05;
uniform float empty = 0.0;          // 1: only the shape of it, where it could be
varying vec2 q;
void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - where;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(0.0001, 0.0, 0.0));
	q = VERTEX.xy;
	VERTEX = vec3(where.x, 0.0, where.z) + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
}
void fragment() {
	float torn = fract(sin(floor(q.y * 11.0) * 12.99 + floor(TIME * 24.0) * 78.23) * 43758.5) - 0.5;
	float shake = touch * 0.09 * torn;
	float x = abs(q.x + shake * step(q.y, top - 0.1));
	float aa = fwidth(q.x);
	float up = clamp((q.y + 0.8) / (top + 0.8), 0.0, 1.0);
	float stem = (1.0 - smoothstep(0.008, 0.008 + aa * 1.6, x)) * mix(0.35, 0.8, up) + 0.1 * exp(-x * x * 90.0);
	stem *= step(q.y, top) * smoothstep(-0.8, -0.6, q.y);
	float d = length(vec2(q.x, q.y - top));
	float head = 0.3 * exp(-d * d * 30.0) + 1.3 * exp(-d * d * 900.0);
	float light = (stem + head) * (1.0 + 2.0 * touch) + touch * 0.35 * exp(-d * d * 14.0);
	light *= 1.0 - smoothstep(0.4, 0.5, abs(q.x));
	float ring = (1.0 - smoothstep(0.006, 0.006 + fwidth(d) * 1.6, abs(d - 0.11))) + 0.12 * exp(-d * d * 60.0);
	ring += 0.25 * (1.0 - smoothstep(0.005, 0.005 + aa * 1.6, abs(q.x))) * step(q.y, top - 0.11) * smoothstep(-0.8, 0.6, q.y);
	light = mix(light, 0.6 * ring, empty);
	ALBEDO = show(light_of(mix(color, cold, touch)) * light * amount);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"
# The two long sides of a bar, standing up through the floor.
const SEARCH_RISE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec4 area = vec4(0.0);
uniform vec4 bar = vec4(0.0);
uniform float power = 0.0;
uniform float lift = 0.0;
varying vec3 at;
varying float side;
const float SILL = 1.25;
void vertex() {
	bool z_way = bar.z > 0.5;
	float across = bar.x + VERTEX.x * bar.y;
	vec2 mid = (area.xy + area.zw) * 0.5;
	vec2 size = (area.zw - area.xy) * 0.5;
	side = VERTEX.x * bar.w;
	VERTEX = z_way ? vec3(mid.x + VERTEX.z * size.x, VERTEX.y + lift, across) : vec3(across, VERTEX.y + lift, mid.y + VERTEX.z * size.y);
	at = VERTEX;
}
void fragment() {
	vec2 out_by = max(area.xy - at.xz, at.xz - area.zw);
	float gone = exp(-max(0.0, max(out_by.x, out_by.y)) * 2.4);
	// low: something to step over
	float tall = at.y - lift + 0.8;
	float light = 0.2 * exp(-tall * 0.9) * (1.0 - smoothstep(SILL - 0.25, SILL, tall));
	ALBEDO = show(light_of(color) * light * gone * power * mix(0.3, 1.0, step(0.0, side)));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"
const AREA_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec4 area = vec4(0.0);      // x0, z0, x1, z1
uniform float opacity = 0.0;
uniform float clear = 0.0;
uniform float upright = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 e = min(at.xz - area.xy, area.zw - at.xz);
	float d = min(e.x, e.y);
	float corner = 1.0 - smoothstep(1.1, 1.14, max(e.x, e.y));
	float light;
	if (upright > 0.5) {
		light = clear * (0.13 * pow(max(0.0, 1.0 - at.y / 0.8), 2.0) + 0.3 * exp(-at.y * 22.0));
	} else {
		float w = max(0.05, fwidth(d));
		float line = smoothstep(0.0, 0.004, d) * (1.0 - smoothstep(w, w * 1.6, d));
		light = line * mix(0.16 + 0.5 * corner, 1.0, clear) + clear * (0.09 * exp(-d * 1.6) + 0.012);
	}
	ALBEDO = show(light_of(color) * light * opacity);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The terminal. Nothing else in the hall is a thing: this has sides, and light falls on it.
const KIT_SHADER := "
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 screen_at = vec3(0.0);
uniform vec3 screen_way = vec3(0.0, 0.0, 1.0);
uniform float lit = 1.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 n = normalize(cross(dFdx(at), dFdy(at)));
	n *= sign(dot(n, CAMERA_POSITION_WORLD - at));
	vec3 paint = pow(COLOR.rgb, vec3(1.4));
	// a lamp overhead that is not in this room, and the screen
	float above = max(0.0, dot(n, normalize(vec3(-0.35, 1.0, 0.5))));
	vec3 to = screen_at - at;
	float near = max(0.0, dot(n, normalize(to))) * max(0.0, dot(-normalize(to), screen_way) + 0.15) / (0.25 + dot(to, to) * 5.0);
	vec3 light = vec3(0.72, 0.88, 0.91) * (0.045 + 0.2 * above + 0.05 * max(0.0, dot(n, screen_way))) + vec3(0.55, 0.8, 1.0) * near * 1.1 * lit;
	ALBEDO = paint * light + vec3(0.0012, 0.0018, 0.003);
}
"

const SCREEN_SHADER := "
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float clock = 0.0;
uniform float reach = 0.0;
float curve(float x, float y, float k, float w) {
	float t = x * 9.0 + floor(clock * 6.0) / 6.0 * 0.35;
	float v = k + 0.05 * sin(t * 1.3 + k * 40.0) + 0.03 * sin(t * 3.1 + k * 11.0) + 0.014 * sin(t * 9.7);
	return 1.0 - smoothstep(w, w * 2.2, abs(y - v));
}
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y);
	vec2 px = fwidth(q);
	float w = max(0.006, px.y);
	vec3 c = vec3(0.006, 0.013, 0.02);
	// the same picture as on the desk in the lab: a bar on top, lines crawling, rows of small type
	c += vec3(0.03, 0.08, 0.11) * step(0.9, q.y);
	float plot = step(0.34, q.x) * step(q.x, 0.96) * step(0.1, q.y) * step(q.y, 0.82);
	c += plot * (vec3(0.08, 0.34, 0.42) * curve(q.x, q.y, 0.62, w) + vec3(0.4, 0.2, 0.05) * curve(q.x, q.y, 0.26, w) + vec3(0.1, 0.2, 0.36) * curve(q.x, q.y, 0.45, w));
	float row = floor(q.y * 24.0);
	float len = 0.08 + 0.18 * fract(sin(row * 12.9) * 43758.5);
	c += vec3(0.05, 0.13, 0.16) * step(0.04, q.x) * step(q.x, 0.04 + len) * step(0.35, fract(q.y * 24.0)) * step(0.1, q.y) * step(q.y, 0.84);
	// what comes out of you pools in the middle of it and spreads
	vec2 m = (q - 0.5) * vec2(1.7, 1.0);
	float r = length(m);
	float size = reach * reach * 1.15;
	float ripple = 0.75 + 0.25 * sin(r * 60.0 + clock * 14.0) * (1.0 - reach);
	float full = (1.0 - smoothstep(size * 0.75, size + 0.02, r)) * step(0.001, reach);
	c = mix(c, vec3(0.42, 0.75, 1.0) * ripple * mix(0.5, 1.25, reach), full);
	ALBEDO = c;
}
"

# Light from the screen, on the floor in front of it.
const KIT_SPILL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.0;
void fragment() {
	vec2 q = (UV - vec2(0.5, 0.42)) * 2.0;
	float d = length(q);
	ALBEDO = show(light_of(color) * opacity * exp(-d * d * 5.0) * (1.0 - smoothstep(0.2, 0.84, d)));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Your light, leaving: from all round your eyes, and faster the nearer it gets.
const DRAIN_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 screen_at = vec3(0.0);
uniform vec3 screen_across = vec3(1.0, 0.0, 0.0);
uniform float clock = 0.0;
uniform float reach = 0.0;
varying float light;
void vertex() {
	// VERTEX.x, VERTEX.y, UV: chance. UV2.x: 0 at the head of a streak, 1 at its tail
	float turn = VERTEX.x * 6.2831;
	float t = fract(UV.x + clock * (0.35 + 0.3 * UV.y));
	float live = step(VERTEX.y, 0.15 + reach);
	float k = max(0.0, t - UV2.x * (0.05 + 0.2 * t));
	float g = k * k;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	float wide = 0.42 + 0.35 * UV.y;
	vec3 from = CAMERA_POSITION_WORLD + ahead * 0.45 + (right * cos(turn) * 1.4 + up * sin(turn)) * wide;
	vec3 to = screen_at + screen_across * (UV.y - 0.5) * 0.3 + vec3(0.0, (VERTEX.y - 0.5) * 0.14, 0.0);
	float twist = turn + g * 2.5;
	vec3 p = mix(from, to, g) + (right * cos(twist) + up * sin(twist)) * 0.16 * g * (1.0 - g) * 2.0;
	VERTEX = p;
	light = live * smoothstep(0.0, 0.25, t) * (1.0 - 0.9 * UV2.x) * (0.45 + 0.75 * g) * smoothstep(0.0, 0.12, reach);
	float depth = max(0.05, -(VIEW_MATRIX * vec4(p, 1.0)).z);
	//points POINT_SIZE = clamp(0.012 * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / depth, 2.0, 12.0);
}
void fragment() {
	float a = 1.0;
	//points vec2 q = abs(POINT_COORD - 0.5) * 2.0;
	//points a = step(max(q.x, q.y), 0.8);
	ALBEDO = show(light_of(color) * light * a);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# And the light itself, standing in the air over that band: a wall of it, all round you.
const GAZE_WALL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;
uniform float path = 0.0;
uniform float free_top = 0.0;       // above 0: not cut to the rooms, but this tall
uniform float falls = 0.0;          // it is lit down to this height
uniform float next_room = 0.0;
uniform vec2 hole = vec2(0.0);
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float top = free_top > 0.0 ? free_top : max(room_over(at.xz, path), next_room * box(at.xz, vec4(-20.5, -68.0, -12.5, -60.0), 5.0));
	float inside = step(at.y, top) * step(falls, at.y) * step(0.1, top);
	// nothing hangs in front of the way out
	vec3 ray = at - CAMERA_POSITION_WORLD;
	vec3 far = CAMERA_POSITION_WORLD + ray * ((-69.0 - CAMERA_POSITION_WORLD.z) / min(ray.z, -0.001));
	if (ray.z < 0.0 && CAMERA_POSITION_WORLD.z > -69.0 && abs(far.x) < hole.x && far.y > 0.0 && far.y < hole.y) discard;
	float up = at.y / max(top, 0.1);
	float foot = exp(-at.y * 9.0);
	ALBEDO = show(light_of(color) * amount * inside * (0.012 + 0.05 * up * up + 0.14 * foot));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Their light on its way between the two rooms: a pool on the floor with an edge, and what
# it throws. Whichever way you face, your own shadow says where it is and how far.
const SPOT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 spot = vec3(0.0);      // x, z, radius
uniform vec3 you = vec3(0.0);
uniform float amount = 0.0;
uniform float path = 0.0;
uniform vec3 looks = vec3(0.0);     // which way it is looking (x, z), and how hard
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float line(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = b - a;
	float k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return smoothstep(w + 0.05, w, length(p - a - d * k));
}
void fragment() {
	float d = length(at.xz - spot.xy) - spot.z;
	float aa = fwidth(d) + 0.004;
	float in_it = 1.0 - smoothstep(-aa, aa, d);
	float rim = smoothstep(-aa, aa, d) * (1.0 - smoothstep(0.07, 0.07 + aa * 2.0, d));
	float band = smoothstep(-aa, aa, d) * (1.0 - smoothstep(0.7 - aa, 0.7 + aa, d));
	float light = 0.16 * in_it + 0.8 * rim + 0.1 * band + 0.05 * (1.0 - in_it) * exp(-max(d, 0.0) * 0.16);
	vec2 on = at.xz - spot.xy;
	float along = dot(on, looks.xy);
	float side = abs(dot(on, vec2(-looks.y, looks.x)));
	float wide = 1.3 + max(along, 0.0) * 0.17;
	float beam = smoothstep(wide + 0.06, wide - 0.06, side) * step(0.0, along) * (1.0 - in_it) * exp(-max(d, 0.0) * 0.11);
	light += looks.z * beam * (0.2 + 0.35 * smoothstep(wide - 0.16, wide - 0.08, side));
	vec2 away = you.xz - spot.xy;
	float far = max(length(away), 0.01);
	away /= far;
	vec2 q = at.xz - you.xz;
	float tall = clamp(far * 0.55, 1.0, 7.0) / 3.1;
	vec2 s = vec2(dot(q, vec2(-away.y, away.x)), dot(q, away) / tall);
	float shade = smoothstep(0.42, 0.34, length((s - vec2(0.0, 2.75)) * vec2(1.0, 0.72)));
	shade = max(shade, max(line(s, vec2(-0.16, 2.4), vec2(-0.3, 0.3), 0.03), line(s, vec2(0.16, 2.4), vec2(0.26, 0.2), 0.03)));
	shade = max(shade, max(line(s, vec2(0.0, 2.4), vec2(0.05, 0.3), 0.04), line(s, vec2(-0.26, 2.5), vec2(-0.62, 1.1), 0.02)));
	shade = max(shade, line(s, vec2(0.26, 2.5), vec2(0.6, 1.2), 0.02));
	light *= 1.0 - 0.95 * shade;
	float ground = max(step(0.1, room_over(at.xz, path)), step(0.1, box(at.xz, vec4(-20.5, -68.0, -12.5, -60.0), 5.0)));
	ALBEDO = show(light_of(color) * light * amount * ground);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# What two lights throw on the walls: theirs when it is coming for you, so you see it even
# with your back to it, and next door's when it flares. Your shadow stands in both.
const THROWN_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 warm_color : source_color = vec3(1.0);
uniform vec3 you = vec3(0.0);
uniform vec4 cold = vec4(0.0);      // where, and how much
uniform vec4 warm = vec4(0.0);
uniform vec4 look = vec4(0.0);      // where the look comes from (x, z), and which way it goes
uniform vec2 looks = vec2(0.0);     // how hard; and how much of it is felt everywhere
uniform float peds = 0.0;           // what you answer on is standing there
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float line(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = b - a;
	float k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return smoothstep(w + 0.05, w, length(p - a - d * k));
}
float shadow(vec3 from, out float facing) {
	vec2 way = you.xz - from.xz;
	float far = max(length(way), 0.01);
	way /= far;
	vec3 to = at - from;
	float k = dot(to.xz, way);
	facing = k / max(length(to.xz), 0.01);
	if (k <= far) {
		return 0.0;
	}
	float shrink = far / k;
	vec2 s = vec2(dot(to.xz, vec2(-way.y, way.x)) * shrink, from.y + to.y * shrink) * 1.75;
	float a = smoothstep(0.42, 0.36, length((s - vec2(0.0, 2.75)) * vec2(1.0, 0.72)));
	a = max(a, max(line(s, vec2(-0.16, 2.4), vec2(-0.3, 0.0), 0.03), line(s, vec2(0.16, 2.4), vec2(0.26, 0.0), 0.03)));
	a = max(a, max(line(s, vec2(0.0, 2.4), vec2(0.05, 0.1), 0.04), line(s, vec2(-0.26, 2.5), vec2(-0.62, 1.1), 0.02)));
	return max(a, line(s, vec2(0.26, 2.5), vec2(0.6, 1.2), 0.02));
}
// what stands on the way: the four you answer on, and their words
float in_the_way(vec3 from) {
	vec2 to = at.xz - from.xz;
	float far = max(length(to), 0.01);
	to /= far;
	float dark = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 p = vec2(-6.0 + 4.0 * float(i), -62.0) - from.xz;
		float k = dot(p, to);
		float side = abs(p.x * to.y - p.y * to.x);
		float high = mix(from.y, at.y, k / far);
		float on = step(0.3, k) * step(k, far);
		dark = max(dark, on * smoothstep(0.56, 0.5, side) * smoothstep(1.16, 1.1, high));
		dark = max(dark, on * smoothstep(0.4, 0.3, side) * smoothstep(2.2, 2.1, high) * smoothstep(1.5, 1.6, high));
	}
	return dark * peds;
}
uniform vec2 hole = vec2(0.0);
void fragment() {
	if (at.z < -68.9 && abs(at.x) < hole.x && at.y < hole.y) discard;
	vec3 sum = vec3(0.0);
	float facing;
	if (cold.w > 0.0 && at.y > 0.02) {
		float a = shadow(cold.xyz, facing);
		float far = length(at.xz - cold.xz);
		sum += light_of(color) * cold.w * smoothstep(0.86, 0.97, facing) * (0.012 + 0.5 * exp(-far * 0.2)) * (1.0 - 0.95 * a);
	}
	if (looks.y > 0.0) {
		vec3 from = vec3(look.x, 3.0, look.y);
		vec2 to = at.xz - from.xz;
		float far = max(length(to), 0.01);
		float along = dot(to, look.zw);
		float side = abs(dot(to, vec2(-look.w, look.z)));
		float wide = 1.3 + max(along, 0.0) * 0.17;
		float beam = smoothstep(wide + 0.08, wide - 0.08, side) * step(0.0, along);
		float rim = beam * smoothstep(wide - 0.3, wide - 0.12, side);
		float lit = at.y > 0.02 ? 0.19 : 0.14;
		float a = shadow(vec3(from.x, 1.2, from.z), facing);
		float dark = 1.0 - 0.92 * max(in_the_way(from), a);
		sum += light_of(color) * dark * (looks.x * beam * (lit + 0.3 * rim) * exp(-far * 0.018) + looks.y * 0.035 * exp(-far * 0.05));
	}
	if (warm.w > 0.0) {
		float a = shadow(warm.xyz, facing);
		float far = length(at - warm.xyz);
		sum += light_of(warm_color) * warm.w * (at.y > 0.02 ? 0.24 : 0.36) * exp(-far * 0.07) * (1.0 - 0.95 * a);
	}
	ALBEDO = show(sum);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# What next door says, going out over the floor like a ring on water. It starts at the foot
# of the wall, so the way it comes from is the way to turn.
const VOICE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec2 from = vec2(0.0);
uniform float age = 0.0;
uniform float lasts = 1.0;
uniform float seed = 0.0;
uniform float beside = 1.0;         // on the floor of its own room
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float r = length(at.xz - from);
	float t = age - r / 18.0;
	float said = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(lasts - 0.2, lasts, t));
	float crest = pow(abs(sin(t * 15.0 + seed)), 7.0) * (0.55 + 0.45 * sin(t * 3.7 + seed * 2.0));
	float ground = max(step(0.1, room_over(at.xz, 1.0)), beside * step(0.1, box(at.xz, vec4(-20.5, -68.0, -12.5, -60.0), 5.0)));
	ALBEDO = show(light_of(color) * ground * said * crest * 0.2 * exp(-r * 0.065));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The night sweep: a flat slab of slats, wall to wall, at one speed. No edge of light, no
# shadow, nothing that looks at you.
const SWEEP_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float where = 0.0;
uniform float half_wide = 1.2;
uniform float power = 1.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float top = max(room_over(at.xz, 1.0), box(at.xz, vec4(-20.5, -68.0, -12.5, -60.0), 5.0));
	float inside = step(0.1, top) * step(at.y, top);
	float light;
	if (at.y < 0.05) {
		float d = (at.x - where) / half_wide;
		float aa = fwidth(d) + 0.002;
		float body = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, abs(d));
		float slat = fract((d + 1.0) * 4.0);
		light = body * (0.05 + 0.13 * step(0.82, slat)) + 0.16 * (1.0 - smoothstep(0.02, 0.02 + aa * 2.0, abs(abs(d) - 1.0)));
	} else {
		light = 0.012 + 0.026 * step(0.75, fract(at.y * 1.5));
	}
	ALBEDO = show(light_of(color) * light * inside * power);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# How much of a word is left, as a thread under it.
const THREAD_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, depth_test_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 1.0;
uniform float opacity = 0.0;
void fragment() {
	float left = 1.0 - smoothstep(amount - 0.004, amount + 0.004, UV.x);
	float edge = exp(-abs(UV.x - amount) * 60.0) * step(0.002, amount) * step(amount, 0.998);
	float across = 1.0 - smoothstep(0.1, 0.5, abs(UV.y - 0.5));
	ALBEDO = show(light_of(color) * opacity * across * (0.07 + 0.75 * left + 1.2 * edge));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# What comes off a word that is being taken, or goes back into one you hold on to.
const SHED_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, depth_test_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 own : source_color = vec3(1.0);
uniform vec3 edge = vec3(0.0);
uniform float clock = 0.0;
uniform float flow = 0.0;           // below 0: off it. above 0: back, out of you
uniform float opacity = 1.0;
varying float light;
void vertex() {
	float t = fract(UV.x + clock * (0.55 + 0.5 * UV.y));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 p;
	if (flow < 0.0) {
		p = edge + vec3(0.0, (VERTEX.y - 0.4) * 0.24 + t * t * (0.5 + 0.6 * UV.y), 0.0) + right * ((VERTEX.x - 0.5) * (0.08 + 0.5 * t));
		light = (1.0 - t) * smoothstep(0.0, 0.05, t);
	} else {
		vec3 from = CAMERA_POSITION_WORLD - INV_VIEW_MATRIX[2].xyz * 0.3 + right * (VERTEX.x - 0.5) * 0.6 - vec3(0.0, 0.4 + 0.2 * UV.y, 0.0);
		float g = t * t;
		p = mix(from, edge + vec3(0.0, (VERTEX.y - 0.5) * 0.2, 0.0), g) + vec3(0.0, -0.12 * sin(t * 3.1416), 0.0);
		light = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.93, 1.0, t));
	}
	light *= step(UV.y, abs(flow)) * opacity;
	VERTEX = p;
	float depth = max(0.05, -(VIEW_MATRIX * vec4(p, 1.0)).z);
	POINT_SIZE = clamp(0.014 * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / depth, 2.0, 16.0);
}
void fragment() {
	vec2 q = abs(POINT_COORD - 0.5) * 2.0;
	vec3 c = flow < 0.0 ? light_of(color) : light_of(own);
	ALBEDO = show(c * light * step(max(q.x, q.y), 0.75));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The wall between you, while they are in there.
const COLD_WALL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float level = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 e = min(vec2(at.z + 68.0, at.y), vec2(-60.0 - at.z, 5.0 - at.y));
	float d = min(e.x, e.y);
	float aa = fwidth(d) + 0.004;
	float in_it = smoothstep(-aa, aa, d);
	float out_by = length(min(e, vec2(0.0)));
	float rim = in_it * (1.0 - smoothstep(0.05, 0.05 + aa * 2.0, d));
	float light = in_it * (0.15 + 0.16 * at.y / 5.0) + rim * 0.7 + (1.0 - in_it) * 0.05 * exp(-out_by * 0.7);
	ALBEDO = show(light_of(color) * light * level);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# A soft round light lying on a floor.
const PUDDLE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.0;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = show(light_of(color) * opacity * exp(-d * d * 4.5) * (1.0 - smoothstep(0.6, 1.0, d)));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# A small light on white: a white field has no room for more light, only for its colour.
const WHITE_DOT_SHADER := "
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0);
uniform float amount = 1.0;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = 0.95 * (1.0 - smoothstep(0.17, 0.26, d)) + 0.6 * exp(-d * d * 9.0) * (1.0 - smoothstep(0.7, 1.0, d));
	COLOR = vec4(tint.rgb, clamp(a, 0.0, 1.0) * amount);
}
"

# What comes through a lit window at night and lies on the ground outside: two panes.
const PANES_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.0;
void fragment() {
	// UV.x: out from the wall. UV.y: along it
	float soft = 0.015 + 0.09 * UV.x;
	float wide = 0.36 + 0.1 * UV.x;
	float y = abs(UV.y - 0.5);
	float pane = smoothstep(wide + soft, wide - soft, y) * smoothstep(0.012, 0.012 + soft, y) * smoothstep(1.0, 0.86, UV.x);
	ALBEDO = show(light_of(color) * opacity * pane * (1.0 - 0.6 * UV.x));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# What comes out of the empty room, now that there is no wall. It is lit from where its
# light used to be, and goes as far as your square. Where there is no floor, it shows one.
const LET_IN_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float level = 0.0;
uniform float reach = 0.0;
uniform float bare = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 from = vec2(-17.5, -64.0);
	vec2 q = at.xz - from;
	// where it came through
	float z = from.y + q.y * 6.5 / max(q.x, 0.01);
	float soft = 0.05 + 0.05 * max(at.x + 11.0, 0.0);
	float open = at.x < -11.0 ? step(abs(at.z + 64.0), 4.0) : smoothstep(4.0 + soft, 4.0 - soft, abs(z + 64.0));
	float d = length(q);
	float light = open * 0.125 / (1.0 + pow(d / 7.0, 2.0));
	light *= smoothstep(reach + 0.4, reach - 9.0, at.x + 11.0);
	vec2 g = abs(fract(at.xz + 0.5) - 0.5);
	vec2 w = fwidth(at.xz) + 0.002;
	vec2 l = (1.0 - smoothstep(w * 0.5, w * 1.5, g)) * clamp(0.012 / w, 0.2, 1.0);
	light *= 1.0 + bare * 2.6 * max(l.x, l.y);
	ALBEDO = show(light_of(color) * light * level);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Your light, given. It comes up from you slowly, and is in no hurry to arrive.
const GIVE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 to = vec3(0.0);
uniform float clock = 0.0;
uniform float reach = 0.0;
varying float light;
void vertex() {
	float t = fract(UV.x + clock * (0.22 + 0.12 * UV.y));
	float g = 1.0 - (1.0 - t) * (1.0 - t);
	float turn = VERTEX.x * 6.2831 + t * 3.0;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 from = CAMERA_POSITION_WORLD - INV_VIEW_MATRIX[2].xyz * 0.25 + right * (VERTEX.x - 0.5) * 0.7 - up * (0.45 + 0.25 * UV.y);
	vec3 p = mix(from, to, g) + (right * cos(turn) + up * sin(turn)) * 0.2 * (1.0 - g) * smoothstep(0.0, 0.3, t);
	p += up * 0.18 * sin(t * 3.1416);
	VERTEX = p;
	light = step(UV.y, reach * 1.1) * smoothstep(0.0, 0.2, t) * smoothstep(1.0, 0.85, t) * smoothstep(0.0, 0.1, reach) * 0.8;
	float depth = max(0.05, -(VIEW_MATRIX * vec4(p, 1.0)).z);
	POINT_SIZE = clamp(0.016 * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / depth, 2.0, 22.0);
}
void fragment() {
	float d = length(POINT_COORD - 0.5) * 2.0;
	ALBEDO = show(light_of(color) * light * exp(-d * d * 3.0) * (1.0 - smoothstep(0.8, 1.0, d)));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# 12, while it is alive: lights that arrive, flare, settle and go, the way yours did.
const LIVING_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 ember : source_color = vec3(1.0);
uniform float clock = 0.0;
uniform float opacity = 0.0;
uniform float stir = 0.0;
uniform float hit = 0.0;            // the cold light is on it
uniform float front = 10.0;         // ember above this height
uniform float release = 0.0;
varying float light;
varying float grow;
varying float high;
void vertex() {
	float life = 2.6 + 3.4 * UV.y;
	float age = mod(clock + UV.x * life, life);
	float flare = exp(-age * 3.0);
	light = clamp(age / 0.12, 0.0, 1.0) * smoothstep(life, life - 0.9, age) * (0.62 + 1.6 * flare);
	float out_from_head = distance(VERTEX, vec3(0.0, 1.6, 0.0));
	light *= 1.0 + stir * 2.2 * pow(0.5 + 0.5 * sin(out_from_head * 11.0 - clock * 15.0), 3.0);
	light = mix(light, max(light, 0.5), hit);
	high = VERTEX.y;
	// let go: each one drops and goes out on the way
	float drop = clamp(release * 1.6 - UV.x * 0.6, 0.0, 1.0);
	VERTEX.y *= 1.0 - drop * drop;
	light *= 1.0 - smoothstep(0.5, 1.0, drop);
	float depth = max(0.05, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
	light *= smoothstep(0.25, 0.7, depth);
	grow = flare > 0.05 && hit < 0.5 ? 6.0 : 1.0;
	POINT_SIZE = max(1.5, 0.03 * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / depth) * grow;
	light *= mix(1.0, 0.75, step(front, high));
	COLOR.g = flare;
}
void fragment() {
	vec2 q = abs(POINT_COORD - 0.5) * 2.0 * grow;
	float core = step(max(q.x, q.y), 1.0);
	float far = max(1.0, length(q));
	float halo = 0.05 * COLOR.g * pow(far, -1.5) * (1.0 - smoothstep(3.0, 6.0, far));
	vec3 c = mix(light_of(color), vec3(0.724, 0.883, 0.907) * 1.4, hit);
	c = mix(c, light_of(ember) * 1.5, step(front, high));
	ALBEDO = show(c * light * opacity * mix(halo, 1.0, core));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

const LIVING_LINE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 ember : source_color = vec3(1.0);
uniform float opacity = 0.0;
uniform float hit = 0.0;
uniform float front = 10.0;
varying float high;
void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	vec3 c = mix(light_of(color), vec3(0.724, 0.883, 0.907) * 1.5, hit);
	c = mix(c, light_of(ember) * 1.5, step(front, high));
	ALBEDO = show(c * COLOR.r * opacity);
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# A little light through the wall from next door, across the floor of the hall.
const WASH_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.0;
void fragment() {
	vec2 q = vec2(UV.x, (UV.y - 0.5) * 2.0);
	float fan = 1.0 - smoothstep(0.25 + 0.6 * q.x, 0.45 + 0.75 * q.x, abs(q.y));
	ALBEDO = show(light_of(color) * opacity * fan * pow(1.0 - q.x, 2.0));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# The shaft a hidden thought is held in while it is read, and the bar that reads it.
const BEAM_SHADER := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float opacity = 0.0;
uniform float ends = 0.0;           // 0: open at the top, 1: fades at both ends
void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = 1.0 - UV.y;
	float along = mix(smoothstep(0.0, 0.04, y) * (1.0 - smoothstep(0.3, 1.0, y)), smoothstep(0.0, 0.3, y) * smoothstep(1.0, 0.7, y), ends);
	ALBEDO = show(light_of(color) * opacity * along * (0.25 * exp(-x * x * 6.0) + exp(-x * x * 160.0)) * (1.0 - smoothstep(0.8, 1.0, abs(x))));
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"


## Wires that draw themselves outward from REVEAL_ORIGIN.
class Wire:
	var node: MeshInstance3D
	var mat: ShaderMaterial
	var p := 0.0
	var rate := 0.0
	var unseen := false    # keeps time but is not shown

	func reveal(seconds: float) -> void:
		if seconds <= 0.0:
			p = 1.0
			rate = 0.0
		else:
			rate = 1.0 / seconds
		apply()

	func hide() -> void:
		p = 0.0
		rate = 0.0
		apply()

	func update(dt: float) -> void:
		if rate > 0.0 and p < 1.0:
			p = minf(1.0, p + rate * dt)
			apply()

	func eased() -> float:
		return p * p * (3.0 - 2.0 * p)

	func apply() -> void:
		node.visible = p > 0.0 and not unseen
		mat.set_shader_parameter("progress", eased())


## A block of billboard text that types itself out. One Label3D per line, all at
## the same point and pushed apart in pixels, so the block turns as one piece.
class TypedLabel extends Node3D:
	const FONT_SIZE := 64
	const HEAD_SCALE := 1.25
	const LINE_STEP := 1.45
	const PIXEL := 0.0033
	const MAX_WIDTH := 3.1
	const CPS := 30.0
	const LINE_PAUSE := 0.5
	const LONGEST := 24            # letters. Where a box can open beside it, the end of a longer line would be under the box
	const ASIDE := 0.2             # metres to the left, so that all of it ends before the box begins
	const CURSOR := "█"

	var font: Font
	var head_color := Color.WHITE
	var body_color := Color.WHITE
	var cursor := false
	var layer := 0
	var outline := 0.85
	var dark := COL_VOID
	var lines := PackedStringArray()
	var labels: Array[Label3D] = []
	var beside_box := false    # a last line that is too long goes on in a new row, after its colon
	var goes_on := -1          # the row that belongs to the one before it: typed without a pause
	var t := -1.0          # seconds since typing began; below 0 = not started
	var typing := false    # letters are coming out right now (not between lines)

	func set_lines(value: PackedStringArray) -> void:
		for l in labels:
			l.queue_free()
		labels.clear()
		lines = value.duplicate()
		t = -1.0
		typing = false
		if lines.is_empty():
			return
		if cursor:
			lines[lines.size() - 1] = lines[lines.size() - 1].trim_suffix(CURSOR)
		var widest := 1.0
		var tall := 0.0
		for i in lines.size():
			var s := _size(i)
			widest = maxf(widest, font.get_string_size(lines[i] + (CURSOR if cursor else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x)
			tall += s * LINE_STEP
		var pixel := minf(PIXEL, MAX_WIDTH / widest)
		var y := tall * 0.5
		var from := -widest * 0.5
		# as large as without the break, and it ends as high over what it belongs to: it is the top that goes up
		goes_on = -1
		var last := lines[lines.size() - 1]
		if beside_box and last.length() > LONGEST and ": " in last:
			var cut := last.find(": ") + 2
			lines[lines.size() - 1] = last.left(cut)
			lines.append(last.substr(cut))
			goes_on = lines.size() - 1
			from -= ASIDE / pixel
			y += _size(goes_on) * LINE_STEP
		for i in lines.size():
			var l := Label3D.new()
			l.font = font
			l.font_size = _size(i)
			l.pixel_size = pixel
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.shaded = false
			l.double_sided = true
			l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			l.modulate = head_color if i == 0 else body_color
			l.outline_modulate = Color(dark, outline)
			l.outline_size = 14
			l.render_priority = layer
			l.outline_render_priority = layer - 1
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			l.offset = Vector2(from, y)
			y -= _size(i) * LINE_STEP
			add_child(l)
			labels.append(l)

	func _size(i: int) -> int:
		return int(FONT_SIZE * HEAD_SCALE) if i == 0 and lines.size() > 1 else FONT_SIZE

	## In the narrow part you cannot step back to read, so the words come down to you.
	func keep_readable(eye: Vector3, high: float, shown: float) -> void:
		var d := Vector2(eye.x - position.x, eye.z - position.z).length()
		position.y = EYE + minf(high - EYE, 0.36 * d)
		scale = Vector3.ONE * clampf(d / 2.6, 0.2, 1.0)
		for i in labels.size():
			labels[i].no_depth_test = true
			labels[i].modulate.a = shown
			labels[i].outline_modulate.a = outline * shown

	func can_start() -> bool:
		return t < 0.0 and not lines.is_empty()

	func start() -> void:
		t = 0.0

	func rewind() -> void:
		t = -1.0
		typing = false
		for l in labels:
			l.text = ""

	## Advances the typing. Returns true once every line is out.
	func tick(dt: float) -> bool:
		if t < 0.0:
			return false
		t += dt
		var left := t
		var active := 0
		var done := true
		typing = false
		for i in lines.size():
			var need := lines[i].length() / CPS
			var shown := ""
			if left >= 0.0:
				active = i
				shown = lines[i].left(int(left * CPS))
			if left < need:
				done = false
				typing = typing or left >= 0.0
			_put(i, shown)
			left -= need + (LINE_PAUSE if i + 1 != goes_on else 0.0)
		if cursor and (not done or fmod(t, 1.06) < 0.53):
			_put(active, labels[active].text + CURSOR)
		return done

	func _put(i: int, text: String) -> void:
		if labels[i].text != text:
			labels[i].text = text


class Remain:
	var pos: Vector3
	var root: Node3D
	var core: MeshInstance3D
	var line_mat: ShaderMaterial
	var point_mat: ShaderMaterial
	var label: TypedLabel
	var attention := 0.0
	var seen_sent := false
	var read_sent := false
	var home_yaw := 0.0
	var closer := 0.0          # how far from its own place it stands, toward the middle
	var closer_to := 0.0


class SearchBar:
	var along_z := false
	var from := 0.0            # seconds
	var to := 0.0
	var half := SEARCH_HALF
	var pos := 0.0
	var way := 1.0             # which way it is going
	var speed := 0.0
	var now := 0.0
	var legs: Array[Vector2] = []   # where it goes next, and how long it stands there

	## path: where it starts, then where it goes. Each stop is a Vector2: where, how long.
	func set_up(along: bool, t0: float, t1: float, start: float, path: Array[Vector2]) -> SearchBar:
		along_z = along
		from = t0
		to = t1
		now = 0.0
		pos = start
		legs = path
		way = signf(legs[0].x - pos)
		speed = pace()
		return self

	## As fast as it has to be to finish in time.
	func pace() -> float:
		var far := 0.0
		var left := to - maxf(now, from)
		var p := pos
		for l in legs:
			far += absf(l.x - p)
			left -= l.y
			p = l.x
		return far / maxf(left, 0.05)

	func update(t: float, dt: float, on_you: bool, fastest: float) -> void:
		now = t
		if t < from or legs.is_empty():
			return
		var want := SEARCH_FEELS if on_you else minf(pace(), fastest)
		speed = lerpf(speed, want, 1.0 - exp(-dt / (0.05 if on_you else 0.2)))
		if is_equal_approx(pos, legs[0].x):
			legs[0].y -= dt
			if legs[0].y > 0.0:
				return
			legs.pop_front()
			if legs.is_empty():
				return
			way = signf(legs[0].x - pos)
		pos = move_toward(pos, legs[0].x, speed * dt)

	## Where it will be at t, and which way it will be going, if it touches nothing.
	func _then(t: float) -> Vector2:
		var p := pos
		var w := way
		var left := t - maxf(now, from)
		for l in legs:
			if left <= 0.0:
				break
			var takes := absf(l.x - p) / maxf(speed, 0.01)
			w = signf(l.x - p) if l.x != p else w
			p = move_toward(p, l.x, speed * left)
			left -= takes + l.y
		return Vector2(p, w)

	func at(t: float) -> float:
		return _then(t).x

	func heading(t: float) -> float:
		return _then(t).y

	func on(p: Vector3) -> bool:
		return now >= from and not legs.is_empty() and absf((p.z if along_z else p.x) - pos) < half

	## Straight across it from here, where it has already been.
	func beyond(p: Vector3) -> Vector3:
		var over := pos - way * (half + 0.62)
		return Vector3(p.x, p.y, over) if along_z else Vector3(over, p.y, p.z)

	func as_uniform() -> Vector4:
		return Vector4(pos, half, float(along_z), way)


class UnderLight:
	var root: Node3D
	var mat: ShaderMaterial
	var quad: MeshInstance3D
	var label: Label3D
	var ripple: MeshInstance3D
	var ripple_mat: ShaderMaterial
	var word := ""
	var age := 0.0
	var start_y := 0.0
	var big: Label3D       # the offered word it was, while it sinks
	var hot := 0.0         # brighter while it is the one being looked down at
	var rise := 0.0        # seconds since it was pulled up
	var rise_from := 0.0
	var concept := false   # pushed under from an offer, not a hidden thought
	var yellow := false    # next door's, among yours
	var hole := false      # its word is gone, and there is a line where it was
	var named := false     # its word can be read even when the others' cannot
	var shows := 0.0       # its name, in the row at the wall
	var letters := -1      # so many of them have come back. -1: all
	var row_from := Vector3.ZERO
	var out_at := -1.0     # when it goes out, on the clock of under_out
	var tint := COL_WIRE   # warmer if it was given to you
	var light := 0.0       # how bright its name would be
	var room := 1.0        # and how much of that there is room for
	var kept := true       # its name is one of those that stay
	var rel := Vector3.INF # from your eye
	var vel := Vector3.ZERO
	var wide := 0.0        # its name, in the font's own pixels
	var wide_of := ""


## A hidden thought on its way to being read.
class Surfacing:
	var u: UnderLight
	var t := 0.0
	var seconds := 3.5
	var from: Vector3
	var out: Vector3       # where it breaks the floor
	var broke := false
	var beam: MeshInstance3D
	var beam_mat: ShaderMaterial
	var bar: MeshInstance3D
	var bar_mat: ShaderMaterial
	var read: Label3D      # the letters already read, over the ones that are not
	var width := 0.0


class Pedestal:
	var root: Node3D
	var mat: ShaderMaterial
	var beam_mat: ShaderMaterial
	var label: Label3D
	var value := ""


## One of your own words, hung in front of you to be taken.
class Hung:
	var word := ""
	var root: Node3D
	var letters: Array[Label3D] = []
	var ghosts: Array[Label3D] = []        # where they were
	var xs := PackedFloat32Array()
	var pixel := 0.0
	var half := 0.0
	var halo: ShaderMaterial
	var thread: ShaderMaterial
	var shed: ShaderMaterial
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var age := 0.0
	var amount := 1.0
	var shown := 1.0
	var rate := 0.0
	var hot := 0.0
	var dead := -1.0       # seconds since it was gone for good
	var sink := -1.0       # seconds into being kept
	var sink_for := 1.2
	var wet := false       # it has broken the surface
	var tint := COL_WIRE
	var yellow := false    # it goes down as next door's: add_under_light(word, true)
	var up_for := 1.1
	var grow := 0.0        # its first letter: 0 as it is, 1 a capital twice as tall
	var grow_from := 0.0
	var grow_to := 0.0
	var grow_t := 0.0
	var grow_for := 0.0
	var thin := -1.0                       # word_thin(): below 0, not asked for
	var thins: Array[MeshInstance3D] = []  # the same letters, with strokes that can get thinner
	var bar: MeshInstance3D


## A small light with a tail that has to keep up. When it stops short, the tail does not.
class Wisp:
	const TAIL := 9
	var root: Node3D
	var mats: Array[ShaderMaterial] = []
	var bits: Array[MeshInstance3D] = []
	var speed := PackedVector3Array()
	var puddle: MeshInstance3D
	var puddle_mat: ShaderMaterial

	func jump(at: Vector3) -> void:
		for b in bits:
			b.position = at

	func move(at: Vector3, dt: float, light: float, size := 1.0) -> void:
		root.visible = light > 0.0
		bits[0].position = at
		bits[0].scale = Vector3.ONE * size
		mats[0].set_shader_parameter("opacity", light * 2.1)
		for i in range(1, bits.size()):
			var pull := bits[i - 1].position - bits[i].position
			bits[i].position += pull * (1.0 - exp(-dt * 26.0))
			mats[i].set_shader_parameter("opacity", light * 1.1 * (1.0 - float(i) / bits.size()))
		puddle.position = Vector3(at.x, 0.007, at.z)
		puddle_mat.set_shader_parameter("opacity", light * 0.085)


## One word hanging in front of you before an update.
class Offered:
	var word := ""
	var root: Node3D
	var label: Label3D
	var halo: ShaderMaterial
	var pixel := 0.0
	var half_width := 0.0
	var age := 0.0         # starts below 0, so they arrive one by one
	var hot := 0.0
	var ends_at := -1.0    # when its rewriting starts, on the end_offer clock


## A security camera in a lab at night, drawn over everything else in this file. The
## one place that is not lines and light. The lab is a real lit room in a viewport of
## its own, drawn ten times a second and then ruined on purpose: the grain hides what
## two people made of tubes cannot.
class CameraRoom extends CanvasLayer:
	const FRAME := 0.1                     # seconds each picture is held
	const SIZE := Vector2i(1280, 720)
	const CAMERA_ID := "CAM 04  LAB 2"
	const CLOCK_START := 2 * 3600 + 14 * 60 + 7
	const LENS_AT := Vector3(1.3, 2.55, 1.05)
	const LENS_TO := Vector3(-0.32, 1.02, -0.72)
	# Steering it. A motor in a ceiling: it follows, late, at its own speed.
	# Degrees from where it was left: x left, y up. Less to the left and down, or the one
	# standing loses their head and the display its top line.
	const PAN_MAX := Vector2(7.0, 6.5)
	const PAN_MIN := Vector2(-12.0, -4.5)
	const CONTACT := 0.1                   # from act("look_up") to eyes on the lens
	const TENSE_TIME := 5.0
	const FOV := 49.0
	const PAN_PIXEL := 0.05                # degrees for a pixel of mouse
	const PAN_SPEED := 15.0                # degrees a second, at most
	const PAN_PUSH := 45.0                 # and how quickly it gets there, or stops
	const SCREEN_AT := Vector3(-0.2, 1.42, -1.12)
	const SCREEN_YAW := 0.34
	const SCREEN_SIZE := Vector2(1.3, 0.731)
	const COLUMNS := 40
	const ROWS := 5
	const FACE_LAYER := 2                  # the head of the one who looks up

	const PICTURE_SHADER := "
shader_type canvas_item;
uniform sampler2D feed : filter_linear, repeat_disable;
uniform float held = 0.0;           // which picture this is
uniform float lost = 0.0;           // 1: no signal
const vec2 SIZE = vec2(1280.0, 720.0);
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
vec3 look(vec2 uv) {
	return texture(feed, uv).rgb;
}
float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}
void fragment() {
	vec2 uv = UV;
	float row = floor(uv.y * 240.0);
	uv.x += lost * (hash(vec2(row, held)) - 0.5) * 0.25 * step(0.4, hash(vec2(floor(row / 9.0), held + 3.0)));
	uv.y = fract(uv.y + lost * lost * 0.3);
	// a cheap wide lens: the middle swells
	vec2 p = uv * 2.0 - 1.0;
	uv = p * mix(0.9, 1.0, dot(p, p) * 0.5) * 0.5 + 0.5;

	vec2 px = 1.0 / SIZE;
	float l = 0.25 * (luma(look(uv + px * vec2(0.9, 0.4))) + luma(look(uv + px * vec2(-0.9, -0.4)))
		+ luma(look(uv + px * vec2(0.4, -0.9))) + luma(look(uv + px * vec2(-0.4, 0.9))));
	// compression: colour is kept only per block, and flat areas become blocks
	vec2 block = (floor(uv * SIZE / 8.0) + 0.5) * 8.0 * px;
	vec3 flat_c = 0.25 * (look(block + px * vec2(2.0, 2.0)) + look(block + px * vec2(-2.0, 2.0))
		+ look(block + px * vec2(2.0, -2.0)) + look(block + px * vec2(-2.0, -2.0)));
	float flat_l = luma(flat_c);
	l = mix(flat_l, l, smoothstep(0.012, 0.05, abs(l - flat_l)));
	l += (hash(block * 911.0 + floor(held / 4.0)) - 0.5) * 0.022;
	vec3 c = l + (flat_c - flat_l) * 0.6;

	c = c * 0.92 + 0.04;
	c *= vec3(0.93, 1.0, 0.99);
	float grain = hash(floor(UV * SIZE / 1.5) + held * 17.0) - 0.5;
	c += grain * 0.14 * (1.0 - 0.6 * l);
	c *= 0.96 + 0.04 * step(0.5, fract(UV.y * 240.0));
	c *= 1.0 + 0.025 * sin(UV.y * 5.0 - held * 0.35);
	c *= 1.0 - 0.5 * smoothstep(0.35, 1.7, dot(p, p));

	float snow = hash(floor(UV * SIZE / 2.0) + held * 31.0);
	c = mix(c, vec3(snow * 0.55), smoothstep(0.35, 1.0, lost));
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
"

	# Everything lit that is not the main display: logs, a plot, a wall of small panels,
	# paper, the fronts of the racks. All drawn here, so there is nothing to load.
	const PANEL_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float hush = 0.0;           // how many of the lights in the racks have gone out
uniform int kind = 0;
uniform float clock = 0.0;
uniform float bright = 1.0;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
// lines of something too small to read
float writing(vec2 uv, float lines, float roll) {
	float y = uv.y * lines + roll;
	float row = floor(y);
	float word = step(0.24, hash(vec2(floor(uv.x * 46.0), row)));
	float len = 0.25 + 0.65 * hash(vec2(row, 7.0));
	return word * step(uv.x, len) * step(0.06, uv.x) * step(0.35, fract(y)) * step(fract(y), 0.75);
}
void fragment() {
	vec2 uv = UV;
	vec3 c = vec3(0.02, 0.045, 0.065);
	if (kind == 0) {
		float roll = floor(clock * 3.0) - 2.0 * floor(clock * 0.4);
		c += vec3(0.35, 0.62, 0.72) * writing(uv, 22.0, roll);
	} else if (kind == 1) {
		vec2 g = abs(fract(uv * vec2(8.0, 5.0)) - 0.5);
		c += 0.05 * step(0.47, max(g.x, g.y));
		for (int i = 0; i < 3; i++) {
			float f = float(i);
			float x = uv.x * 9.0 + clock * 0.35;
			float y = 0.25 + 0.25 * f + 0.05 * sin(x * (1.3 + f)) + 0.04 * sin(x * 3.7 + f * 2.0) + 0.05 * (hash(vec2(floor(x * 14.0), f)) - 0.5);
			c += mix(vec3(0.3, 0.75, 0.85), vec3(0.85, 0.6, 0.3), step(1.5, f)) * smoothstep(0.016, 0.004, abs(uv.y - y));
		}
	} else if (kind == 2) {
		// one small panel for each of the others. One of them is lit.
		vec2 grid = vec2(5.0, 4.0);
		vec2 cell = floor(uv * grid);
		vec2 q = fract(uv * grid);
		float inside = step(0.07, q.x) * step(q.x, 0.93) * step(0.09, q.y) * step(q.y, 0.91);
		float you = step(length(cell - vec2(2.0, 2.0)), 0.1);
		float dead = step(0.45, hash(cell + 3.0)) * (1.0 - you);
		vec3 on = mix(vec3(0.07, 0.15, 0.19), vec3(0.2, 0.42, 0.5), you);
		c += inside * mix(on, vec3(0.05, 0.03, 0.03), dead);
		c += inside * (1.0 - dead) * vec3(0.3, 0.5, 0.55) * writing(q, 6.0, floor(clock * (0.5 + you)) + cell.x * 9.0 + cell.y * 31.0);
	} else if (kind == 3) {
		c = vec3(0.4, 0.42, 0.42) * (1.0 - 0.6 * writing(uv, 24.0, bright * 57.0));
	} else {
		// the front of a rack: units, vents, and lights that mean something to someone
		vec2 unit = vec2(floor(uv.x * 16.0), floor(uv.y * 34.0));
		vec2 q = fract(uv * vec2(16.0, 34.0));
		float seam = step(0.12, q.y);
		c = vec3(0.02, 0.028, 0.036) * (0.4 + 1.1 * hash(vec2(unit.y, 2.0))) * seam;
		float lamp = step(0.76, hash(unit + 11.0)) * step(unit.x, 7.0);
		float blink = step(0.35, hash(unit + floor(clock * (1.0 + 5.0 * hash(unit)))));
		vec3 hue = mix(vec3(0.25, 0.9, 0.75), vec3(0.3, 0.6, 1.0), step(0.6, hash(unit + 5.0)));
		hue = mix(hue, vec3(1.0, 0.55, 0.15), step(0.95, hash(unit + 9.0)));
		lamp *= step(hush * 0.85, hash(unit + 23.0));
		c += hue * lamp * blink * smoothstep(0.24, 0.14, length((q - 0.5) * vec2(0.8, 1.16)));
	}
	ALBEDO = c * (kind == 3 ? 1.0 : bright);
}
"

	const FLOOR_SHADER := "
shader_type spatial;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 q = abs(fract(at.xz / 0.6) - 0.5);
	float seam = smoothstep(0.485, 0.495, max(q.x, q.y));
	ALBEDO = vec3(0.2, 0.215, 0.225) * (1.0 - 0.6 * seam);
	ROUGHNESS = 0.38;
	SPECULAR = 0.45;
}
"

	class Person:
		var root: Node3D
		var body: Node3D
		var head: Node3D
		var sleeves := ArrayMesh.new()
		var hands: Array[MeshInstance3D] = []
		var hip := 0.5
		var chair: Array[Node] = []
		var hand_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
		var lean := 0.12
		var twist := 0.0
		var yaw := 0.0         # of the head, against the chair
		var pitch := 0.0
		var roll := 0.0

	var font: Font
	var on := false
	var token := 0
	var frame := 0
	var since := 0.0
	var t := 0.0
	var doing := "idle"
	var doing_t := 0.0
	var entries := PackedStringArray()
	var typed := 0.0                       # letters of the last entry that are out
	var rate := 30.0
	var lost := 0.0
	var tense := 0.0                       # 0..1 over the time he spends reading
	var calm := 0.0                        # the clock everything else runs on, until it stops
	var snap_from := PackedFloat32Array([0, 0, 0, 0, 0])
	var eyes: Array[MeshInstance3D] = []
	var face_light: SpotLight3D
	var lamp: SpotLight3D
	var lamps: Array[Light3D] = []
	var other_chair: Array[Node3D] = []
	var pan_to := Vector2.ZERO             # degrees; x left, y up
	var pan_at := Vector2.ZERO
	var pan_move := Vector2.ZERO           # degrees a second
	var lens: Camera3D
	var lens_rest := Basis.IDENTITY

	var stage: Control
	var picture: ShaderMaterial
	var stamp: Label
	var room: SubViewport
	var screen: SubViewport
	var rows: Array[Label] = []
	var glow: OmniLight3D
	var reader: Person
	var writer: Person
	var tablet: Node3D
	var pen: Node3D
	var clean := false                     # it cut in on one frame, and will cut out on one
	var over_it := 0.0                     # how far the other one is leaning in
	var panels: Array[ShaderMaterial] = []
	var panel_shader: Shader

	func _ready() -> void:
		layer = 5                          # under the HUD, over the world
		visible = false
		_build_screen()
		_build_room()
		_build_picture()
		_pose(0.0)
		_show_rows()
		# drawn once now, so nothing has to be compiled at the moment it cuts in
		screen.render_target_update_mode = SubViewport.UPDATE_ONCE
		room.render_target_update_mode = SubViewport.UPDATE_ONCE

	func _process(dt: float) -> void:
		if not on:
			return
		var full := get_viewport().get_visible_rect().size
		var fit := minf(full.x / SIZE.x, full.y / SIZE.y)
		stage.scale = Vector2.ONE * fit
		stage.position = (full - Vector2(SIZE) * fit) * 0.5
		t += dt
		since += dt
		_steer(dt)
		if not entries.is_empty():
			typed = minf(typed + dt * rate, entries[-1].length())
		doing_t += dt
		if doing == "read":
			tense = minf(1.0, tense + dt / TENSE_TIME)
		elif doing == "idle":
			tense = maxf(0.0, tense - dt)
		if not looking():
			calm += dt
		if since < FRAME:
			return
		var step := FRAME * floorf(since / FRAME + 0.001)
		since = maxf(0.0, since - step)
		frame += 1
		_pose(step)
		_aim()
		_show_rows()
		var s := CLOCK_START + int(t)
		stamp.text = "%s   %02d:%02d:%02d" % [CAMERA_ID, s / 3600, s / 60 % 60, s % 60]
		# while he reads: the lamp goes down, the screen comes up on his face, and one
		# after another the machines behind the glass go dark
		glow.light_energy = 0.85 + 0.75 * tense + 0.06 * sin(calm * 13.0) * sin(calm * 3.1)
		# and in the picture where he has found you, the lamp is not on him any more
		lamp.light_energy = lerpf(1.5, 0.95, tense) if not looking() else 0.22
		for p in panels:
			p.set_shader_parameter("clock", calm)
			p.set_shader_parameter("hush", tense)
		picture.set_shader_parameter("held", float(frame % 1000))
		picture.set_shader_parameter("lost", lost)
		screen.render_target_update_mode = SubViewport.UPDATE_ONCE
		room.render_target_update_mode = SubViewport.UPDATE_ONCE

	## His eyes are on the lens.
	func looking() -> bool:
		return doing == "look_up" and doing_t >= CONTACT - 0.012

	## Speeds up, runs, and slows in time to stop where it was sent. It stays there.
	func _steer(dt: float) -> void:
		var way := pan_to - pan_at
		var far := way.length()
		var want := Vector2.ZERO
		if far > 0.02:
			want = way / far * minf(PAN_SPEED, minf(sqrt(2.0 * PAN_PUSH * far) * 0.7, far * 8.0))
		pan_move = pan_move.move_toward(want, PAN_PUSH * dt)
		pan_at = (pan_at + pan_move * dt).clamp(PAN_MIN, PAN_MAX)

	func _aim() -> void:
		lens.fov = FOV - 2.5 * smoothstep(0.0, 1.0, tense)
		lens.basis = Basis(Vector3.UP, deg_to_rad(pan_at.x)) * lens_rest * Basis(Vector3.RIGHT, deg_to_rad(pan_at.y))

	func _level() -> void:
		pan_to = Vector2.ZERO
		pan_at = Vector2.ZERO
		pan_move = Vector2.ZERO
		_aim()

	# ----- what the world calls -----

	func pan(relative: Vector2) -> void:
		if on:
			pan_to = (pan_to - relative * PAN_PIXEL).clamp(PAN_MIN, PAN_MAX)

	func cut_in() -> void:
		token += 1
		var mine := token
		on = true
		visible = true
		_level()
		lost = 1.0
		since = FRAME
		for value: float in [1.0, 0.8, 0.25, 0.5, 0.0]:
			lost = value
			await get_tree().create_timer(0.11, false).timeout
			if mine != token:
				return

	## No interference: the next picture anybody sees is this one.
	func cut_clean() -> void:
		cut_now()
		on = true
		visible = true
		clean = true
		_process(FRAME)
		picture.set_shader_parameter("lost", 0.0)

	func cut_out() -> void:
		if not on:
			return
		if clean:
			cut_now()
			return
		token += 1
		var mine := token
		for value: float in [0.4, 1.0, 1.0]:
			lost = value
			await get_tree().create_timer(0.1, false).timeout
			if mine != token:
				return
		cut_now()

	func cut_now() -> void:
		token += 1
		on = false
		visible = false
		lost = 0.0
		t = 0.0
		calm = 0.0
		tense = 0.0
		entries.clear()
		_level()
		clean = false
		over_it = 0.0
		act("idle")
		for l in lamps:
			l.visible = true
		_people(true)
		for p: Person in [reader, writer]:
			p.lean = 0.05
			p.twist = 0.0
			p.yaw = 0.0
			p.pitch = -0.1
			p.roll = 0.0

	## In, or gone home. Their chairs stay.
	func _people(here: bool) -> void:
		for p: Person in [reader, writer]:
			for c: Node3D in p.root.get_children():
				if not c in p.chair:
					c.visible = here
		tablet.visible = here
		pen.visible = here
		for c in other_chair:
			c.visible = not here

	func type_line(text: String, seconds: float) -> void:
		if text.is_empty():
			entries.clear()
			return
		entries.append(text)
		if entries.size() > ROWS:
			entries.remove_at(0)
		typed = 0.0 if seconds > 0.0 else float(text.length())
		rate = text.length() / maxf(seconds, 0.01)

	func act(what: String) -> void:
		if what == "lamp_off":
			for l in lamps:
				l.visible = false
			return
		if what == "leave":
			_people(false)
			return
		if what == "look_up" and doing == "look_up":
			return
		doing = what if what in ["read", "look_up", "type", "lean"] else "idle"
		doing_t = 0.0
		if doing == "look_up":
			since = 0.0            # so the next picture is exactly one frame from now, and he is in it
			snap_from = PackedFloat32Array([reader.lean, reader.twist, reader.yaw, reader.pitch, reader.roll])

	# ----- their monitor -----

	func _show_rows() -> void:
		var out := PackedStringArray()
		for i in entries.size():
			var line := ""
			var shown := int(typed) if i == entries.size() - 1 else 100000
			for word in entries[i].split(" "):
				if line.length() + word.length() + 1 > COLUMNS and not line.is_empty():
					out.append(line.left(maxi(shown, 0)))
					shown -= line.length() + 1
					line = ""
				line += word if line.is_empty() else " " + word
			if shown >= 0:
				out.append(line.left(shown))
		if frame % 10 < 5 or looking() or (not entries.is_empty() and typed < entries[-1].length()):
			if out.is_empty():
				out.append("")
			out[-1] = out[-1] + "█"
		for i in ROWS:
			var at := out.size() - mini(out.size(), ROWS) + i
			rows[i].text = out[at] if at < out.size() else ""
			rows[i].modulate.a = 1.0 if at >= out.size() - 1 else 0.72

	func _build_screen() -> void:
		screen = SubViewport.new()
		screen.size = Vector2i(896, 504)
		screen.disable_3d = true
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(screen)
		var back := ColorRect.new()
		back.color = Color("#0d1a24")
		back.size = Vector2(896, 504)
		screen.add_child(back)
		var bar := ColorRect.new()
		bar.color = Color("#2b4557")
		bar.size = Vector2(896, 62)
		screen.add_child(bar)
		_text(screen, "TRACE", 32, Vector2(24, 9), Color("#cfe6f2"))
		for i in ROWS:
			rows.append(_text(screen, "", 36, Vector2(20, 96 + i * 76), Color("#eaf6ff")))

	func _text(parent: Node, text: String, size: int, at: Vector2, color: Color) -> Label:
		var l := Label.new()
		l.text = text
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", color)
		l.position = at
		parent.add_child(l)
		return l

	func _build_picture() -> void:
		var black := ColorRect.new()
		black.color = Color.BLACK
		black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(black)
		stage = Control.new()
		stage.size = SIZE
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stage)
		var rect := ColorRect.new()
		rect.size = SIZE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = PICTURE_SHADER
		picture = ShaderMaterial.new()
		picture.shader = sh
		picture.set_shader_parameter("feed", room.get_texture())
		rect.material = picture
		stage.add_child(rect)
		stamp = _text(stage, "", 22, Vector2(34, 24), Color(0.93, 0.96, 0.92, 0.9))
		stamp.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		stamp.add_theme_constant_override("outline_size", 5)

	# ----- the office -----

	func _build_room() -> void:
		room = SubViewport.new()
		room.size = SIZE
		room.own_world_3d = true
		room.msaa_3d = Viewport.MSAA_2X
		room.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(room)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color.BLACK
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#8fa6b5")
		env.ambient_light_energy = 0.14
		var we := WorldEnvironment.new()
		we.environment = env
		room.add_child(we)
		var cam := Camera3D.new()
		cam.fov = FOV
		cam.near = 0.1
		cam.far = 20.0
		room.add_child(cam)
		cam.look_at_from_position(LENS_AT, LENS_TO)
		cam.rotate_object_local(Vector3.BACK, 0.025)      # nobody levelled it
		cam.current = true
		lens = cam
		lens_rest = cam.basis

		# a lamp over the desk, a weaker one behind, and the display
		lamp = _lamp(Color("#e6f1f6"), 1.5, 58.0, Vector3(0.15, 2.75, -0.1), Vector3(-0.25, 0.0, -0.55), true)
		lamps = [lamp, _lamp(Color("#c9dcea"), 0.8, 50.0, Vector3(1.6, 2.75, -1.5), Vector3(0.9, 0.6, -0.9), false)]
		glow = OmniLight3D.new()
		glow.light_color = Color("#9cc8e8")
		glow.omni_range = 2.6
		room.add_child(glow)
		glow.position = SCREEN_AT + Basis(Vector3.UP, SCREEN_YAW) * Vector3(0, -0.05, 0.4)

		var bounce := OmniLight3D.new()        # what the desk gives back, under chins and sleeves
		bounce.light_color = Color("#a8bccb")
		bounce.light_energy = 0.4
		bounce.omni_range = 1.7
		bounce.position = Vector3(-0.1, 0.82, -0.15)
		room.add_child(bounce)
		lamps.append(bounce)

		var dark := Color("#1c2024")
		var steel := Color("#596168")
		var pale := Color("#6a7278")
		var ground := PlaneMesh.new()
		ground.size = Vector2(12, 12)
		var tiles := ShaderMaterial.new()
		tiles.shader = Shader.new()
		tiles.shader.code = FLOOR_SHADER
		_add(ground, dark).material_override = tiles
		_box(Vector3(0.1, 5, 5), Vector3(-2.35, 2.5, 0.75), Color("#737b80"))
		_box(Vector3(0.03, 0.1, 5), Vector3(-2.29, 0.05, 0.75), dark)

		# glass, and the hall the machines are in
		for x: float in [-2.3, -1.0, 0.75, 2.3]:
			_box(Vector3(0.05, 5, 0.07), Vector3(x, 2.5, -1.7), dark)
		_box(Vector3(5, 0.07, 0.07), Vector3(0, 0.12, -1.7), dark)
		_box(Vector3(5, 0.12, 0.08), Vector3(0, 2.62, -1.7), dark)
		var glass := _box(Vector3(5, 2.6, 0.01), Vector3(0, 1.4, -1.7), Color(0.55, 0.72, 0.8, 0.05))
		(glass.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(glass.material_override as StandardMaterial3D).roughness = 0.1
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for x: float in [-3.9, -2.0, -0.1, 1.8]:
			for i in 6:
				var at := Vector3(x, 1.05, -2.75 - i * 0.72)
				_box(Vector3(0.8, 2.1, 0.68), at, Color("#30383f"))
				_panel(4, Vector2(0.66, 2.0), Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(0.405, 0, 0)), 1.0 - i * 0.12)
			_panel(4, Vector2(0.76, 2.0), Transform3D(Basis.IDENTITY, Vector3(x, 1.05, -2.405)), 0.55)

		for z: float in [-2.9, -5.2]:
			for x: float in [-1.0, 0.9]:
				var haze := OmniLight3D.new()
				haze.light_color = Color("#5b8fd0")
				haze.light_energy = 0.9
				haze.omni_range = 2.6
				haze.position = Vector3(x, 2.3, z)
				room.add_child(haze)

		# in here: one rack, and printouts in a row
		_box(Vector3(0.62, 2.0, 0.7), Vector3(-1.98, 1.0, -1.25), Color("#24292d"))
		_panel(4, Vector2(0.62, 1.9), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1.665, 1.0, -1.25)), 1.0)
		for i in 6:
			_panel(3, Vector2(0.21, 0.297), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.295, 1.72 - 0.34 * (i / 3), -0.42 + 0.26 * (i % 3))), 1.0 + i)

		# the console
		_box(Vector3(2.55, 0.035, 0.86), Vector3(-0.5, 0.735, -1.05), pale)
		_box(Vector3(2.55, 0.05, 0.02), Vector3(-0.5, 0.695, -0.63), steel)
		_box(Vector3(2.5, 0.5, 0.03), Vector3(-0.5, 0.46, -1.42), dark)
		for x: float in [-1.73, 0.73]:
			_box(Vector3(0.05, 0.72, 0.76), Vector3(x, 0.36, -1.05), steel)
		_box(Vector3(0.44, 0.016, 0.14), Vector3(-0.4, 0.76, -0.8), dark).rotation.y = 0.1
		_box(Vector3(0.42, 0.006, 0.115), Vector3(-0.4, 0.77, -0.803), Color("#3c4348")).rotation.y = 0.1
		_box(Vector3(0.062, 0.026, 0.105), Vector3(-0.06, 0.765, -0.77), dark)
		_box(Vector3(0.17, 0.014, 0.24), Vector3(0.36, 0.76, -0.82), Color("#2b3f52")).rotation.y = -0.12

		# the display, on an arm, and three smaller ones
		var stand := Basis(Vector3.UP, SCREEN_YAW)
		_box(Vector3(0.09, 1.0, 0.05), Vector3(SCREEN_AT.x, 1.2, SCREEN_AT.z - 0.12), dark)
		_box(Vector3(SCREEN_SIZE.x + 0.025, SCREEN_SIZE.y + 0.025, 0.035), SCREEN_AT - stand.z * 0.02, dark).basis = stand
		var lit := StandardMaterial3D.new()
		lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lit.albedo_texture = screen.get_texture()
		var face := QuadMesh.new()
		face.size = SCREEN_SIZE
		var node := MeshInstance3D.new()
		node.mesh = face
		node.material_override = lit
		node.transform = Transform3D(stand, SCREEN_AT)
		room.add_child(node)
		_side_screen(2, Vector3(-1.3, 1.55, -0.98), 0.72)
		_side_screen(0, Vector3(-1.3, 1.16, -0.98), 0.72)
		_side_screen(1, Vector3(0.42, 0.95, -1.22), 0.1)

		reader = _person(Vector3(-0.5, 0, -0.27), -0.3, 0.5, Color("#2a211b"), 0.0)
		# plain dark eyes, there from the picture where they are on you. Matt: they give off nothing, and nothing shows in them
		for x: float in [-0.027, 0.027]:
			var ball := SphereMesh.new()
			ball.radius = 0.0105
			ball.height = 0.021
			var eye := _add(ball, Color("#17100d"), reader.head)
			(eye.material_override as StandardMaterial3D).roughness = 1.0
			(eye.material_override as StandardMaterial3D).metallic_specular = 0.0
			eye.position = Vector3(x, 0.013, -0.083)
			eye.visible = false
			eyes.append(eye)
		# in that one picture a little of the lamp is on the side of his face the screen does not reach, or one eye is lost.
		# On his head and nothing else
		for n: Node in reader.head.get_children():
			if n is VisualInstance3D:
				(n as VisualInstance3D).layers = 1 | FACE_LAYER
		face_light = _lamp(Color("#e6f1f6"), 0.6, 30.0, Vector3(-0.35, 2.3, 1.0), Vector3(-0.5, 1.2, -0.45), false)
		face_light.light_cull_mask = FACE_LAYER
		face_light.light_specular = 0.0
		face_light.visible = false
		writer = _person(Vector3(1.0, 0, -1.02), 1.02, 0.93, Color("#33241a"), 1.0)
		# the other one's, pushed back. She is always standing, so it is only seen when she is not there
		var spare := Node3D.new()
		spare.position = Vector3(0.72, 0, -0.62)
		spare.rotation.y = 0.9
		spare.visible = false
		room.add_child(spare)
		for c: Node in reader.chair:
			spare.add_child(c.duplicate())
		other_chair = [spare]
		tablet = _box(Vector3(0.19, 0.27, 0.012), Vector3.ZERO, dark)
		var page := _panel(0, Vector2(0.17, 0.24), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.008)), 0.8)
		page.reparent(tablet, false)
		pen = _box(Vector3(0.008, 0.008, 0.13), Vector3.ZERO, Color("#d9dcd8"))

	func _lamp(color: Color, energy: float, wide: float, at: Vector3, to: Vector3, shadow: bool) -> SpotLight3D:
		var l := SpotLight3D.new()
		l.light_color = color
		l.light_energy = energy
		l.spot_range = 5.0
		l.spot_angle = wide
		l.spot_attenuation = 0.8
		l.shadow_enabled = shadow
		l.shadow_blur = 2.0
		room.add_child(l)
		l.look_at_from_position(at, to, Vector3.FORWARD)
		return l

	func _panel(kind: int, size: Vector2, at: Transform3D, bright: float) -> MeshInstance3D:
		if not panel_shader:
			panel_shader = Shader.new()
			panel_shader.code = PANEL_SHADER
		var m := ShaderMaterial.new()
		m.shader = panel_shader
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("bright", bright)
		panels.append(m)
		var q := QuadMesh.new()
		q.size = size
		var node := MeshInstance3D.new()
		node.mesh = q
		node.material_override = m
		node.transform = at
		room.add_child(node)
		return node

	func _side_screen(kind: int, at: Vector3, yaw: float) -> void:
		var turn := Basis(Vector3.UP, yaw)
		_box(Vector3(0.6, 0.35, 0.03), at - turn.z * 0.018, Color("#1c2024")).basis = turn
		_box(Vector3(0.04, 0.5, 0.03), at - turn.z * 0.05 - Vector3(0, 0.2, 0), Color("#1c2024"))
		_panel(kind, Vector2(0.58, 0.33), Transform3D(turn, at), 0.75)

	func _paint(color: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		m.metallic_specular = 0.25
		return m

	func _add(mesh: Mesh, color: Color, parent: Node = null) -> MeshInstance3D:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = _paint(color)
		(parent if parent else room).add_child(node)
		return node

	func _box(size: Vector3, at: Vector3, color: Color, parent: Node = null) -> MeshInstance3D:
		var b := BoxMesh.new()
		b.size = size
		var node := _add(b, color, parent)
		node.position = at
		return node

	func _can(radius: float, tall: float, at: Vector3, color: Color, parent: Node = null) -> MeshInstance3D:
		var c := CylinderMesh.new()
		c.top_radius = radius
		c.bottom_radius = radius
		c.height = tall
		c.radial_segments = 20
		var node := _add(c, color, parent)
		node.position = at
		return node

	## A smooth skin over rings. Each ring is [centre, half width, half depth].
	func _tube(mesh: ArrayMesh, rings: Array, side := Vector3.RIGHT, folds := 0.0) -> void:
		const AROUND := 24
		const BETWEEN := 4
		var pos := PackedVector3Array()
		var nor := PackedVector3Array()
		var idx := PackedInt32Array()
		var n := (rings.size() - 1) * BETWEEN + 1
		var mid := PackedVector3Array()
		var rad := PackedVector2Array()
		for i in n:
			var k := mini(i / BETWEEN, rings.size() - 2)
			var f := float(i - k * BETWEEN) / BETWEEN
			var a: Array = rings[maxi(k - 1, 0)]
			var b: Array = rings[k]
			var c: Array = rings[k + 1]
			var d: Array = rings[mini(k + 2, rings.size() - 1)]
			mid.append((b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], f))
			rad.append(Vector2(maxf(0.001, cubic_interpolate(b[1], c[1], a[1], d[1], f)), maxf(0.001, cubic_interpolate(b[2], c[2], a[2], d[2], f))))
		for i in n:
			var along := (mid[mini(i + 1, n - 1)] - mid[maxi(i - 1, 0)]).normalized()
			var x := (side - along * side.dot(along)).normalized()
			var z := x.cross(along)
			var slope := (rad[mini(i + 1, n - 1)] - rad[maxi(i - 1, 0)]).length() * signf(rad[mini(i + 1, n - 1)].x - rad[maxi(i - 1, 0)].x)
			slope /= maxf(0.001, mid[mini(i + 1, n - 1)].distance_to(mid[maxi(i - 1, 0)]))
			for j in AROUND + 1:
				var q := TAU * j / AROUND
				# cloth: folds that deepen toward the first ring, the hem
				var deep := folds * pow(1.0 - float(i) / (n - 1), 1.5)
				var wave := sin(q * 7.0 + i * 0.12) * 0.6 + sin(q * 4.0 + 1.3) * 0.4
				var turn := -(cos(q * 7.0 + i * 0.12) * 4.2 + cos(q * 4.0 + 1.3) * 1.6) * deep
				pos.append(mid[i] + (x * cos(q) * rad[i].x + z * sin(q) * rad[i].y) * (1.0 + deep * wave))
				nor.append((x * cos(q) / rad[i].x + z * sin(q) / rad[i].y).normalized() - along * slope + (z * cos(q) - x * sin(q)) * turn)
				nor[-1] = nor[-1].normalized()
		for i in n - 1:
			for j in AROUND:
				var a := i * (AROUND + 1) + j
				var b := a + AROUND + 1
				idx.append_array([a, a + 1, b, a + 1, b + 1, b])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = nor
		arrays[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	## Skull, jaw, a nose, sockets, hair. The face looks along -Z.
	func _skull(hair: Color, long_hair: float) -> ArrayMesh:
		const UP := 36
		const AROUND := 48
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in UP + 1:
			var v := PI * i / UP
			for j in AROUND + 1:
				var h := TAU * j / AROUND + PI     # 0 = face, so the seam is at the back
				var d := Vector3(-sin(h) * sin(v), cos(v), -cos(h) * sin(v))
				var low := smoothstep(0.1, -0.9, d.y)
				var front := smoothstep(0.1, 0.95, -d.z)
				var p := Vector3(d.x * lerpf(0.076, 0.056, low), d.y * 0.116, d.z * lerpf(0.098, 0.078 + 0.014 * front, low))
				var bump := func(x: float, y: float, w: float, tall: float) -> float:
					return front * exp(-pow((d.x - x) / w, 2.0) - pow((d.y - y) / tall, 2.0))
				p.z -= 0.013 * bump.call(0.0, -0.18, 0.13, 0.16)
				var socket: float = bump.call(0.34, 0.13, 0.24, 0.11) + bump.call(-0.34, 0.13, 0.24, 0.11)
				p.z += 0.009 * socket
				var skin := Color("#b98f77")
				skin = skin.lerp(Color("#2e1d17"), clampf(socket * 0.8, 0.0, 0.8))
				skin = skin.lerp(Color("#4a3026"), 0.45 * front * exp(-pow((d.y - 0.17) / 0.11, 2.0)))
				skin = skin.lerp(Color("#7a4f42"), 0.45 * clampf(bump.call(0.0, -0.52, 0.2, 0.04), 0.0, 1.0))
				# hair: everything behind a line that runs over the brow and down past the ears
				var line := maxf(d.y - 0.52, (d.z + 0.12) * 0.9 - maxf(0.0, -0.02 - d.y) * lerpf(2.6, 0.5, long_hair))
				var hairy := smoothstep(0.0, 0.07, line)
				p += p.normalized() * hairy * (0.011 + 0.008 * long_hair + 0.003 * sin(h * 11.0 + d.y * 7.0))
				st.set_color(skin.lerp(hair, hairy))
				st.set_smooth_group(0)
				st.add_vertex(p)
		for i in UP:
			for j in AROUND:
				var a := i * (AROUND + 1) + j
				var b := a + AROUND + 1
				for k: int in [a, a + 1, b, a + 1, b + 1, b]:
					st.add_index(k)
		st.generate_normals()
		return st.commit()

	func _person(at: Vector3, yaw: float, hip: float, hair: Color, long_hair: float) -> Person:
		var coat := Color("#a4abae")
		var trousers := Color("#22262c")
		var p := Person.new()
		p.hip = hip
		p.root = Node3D.new()
		p.root.position = at
		p.root.rotation.y = yaw
		room.add_child(p.root)
		p.body = Node3D.new()
		p.body.position = Vector3(0, hip, 0.04)
		p.root.add_child(p.body)
		var legs := ArrayMesh.new()
		if hip < 0.7:
			# the chair
			var chair := Color("#1d2124")
			_box(Vector3(0.48, 0.06, 0.46), Vector3(0, 0.42, 0), chair, p.root)
			var back := ArrayMesh.new()
			_tube(back, [[Vector3(0, 0.5, 0.215), 0.1, 0.01], [Vector3(0, 0.54, 0.215), 0.19, 0.02], [Vector3(0, 0.72, 0.215), 0.215, 0.022], [Vector3(0, 0.88, 0.225), 0.19, 0.02], [Vector3(0, 0.92, 0.23), 0.1, 0.01]])
			_add(back, chair, p.root)
			_can(0.03, 0.4, Vector3(0, 0.2, 0), chair, p.root)
			for i in 5:
				_box(Vector3(0.05, 0.035, 0.3), Vector3(sin(i * TAU / 5), 0.16, cos(i * TAU / 5)) * Vector3(0.15, 0.3, 0.15), chair, p.root).rotation.y = i * TAU / 5
			p.chair = p.root.get_children().filter(func(c: Node) -> bool: return c != p.body)
			for x: float in [-0.1, 0.1]:
				_tube(legs, [[Vector3(x, 0.52, 0.02), 0.08, 0.075], [Vector3(x * 1.1, 0.53, -0.2), 0.078, 0.072], [Vector3(x * 1.1, 0.52, -0.4), 0.062, 0.06], [Vector3(x * 1.1, 0.3, -0.44), 0.052, 0.055], [Vector3(x * 1.1, 0.06, -0.42), 0.04, 0.045]])
			# the coat, lying over the lap
			var lap := ArrayMesh.new()
			_tube(lap, [[Vector3(0, 0.51, -0.37), 0.19, 0.095], [Vector3(0, 0.515, -0.34), 0.215, 0.115], [Vector3(0, 0.53, -0.16), 0.205, 0.12], [Vector3(0, 0.55, 0.05), 0.175, 0.12]], Vector3.RIGHT, 0.035)
			_add(lap, coat, p.root)
		else:
			for x: float in [-0.085, 0.085]:
				_tube(legs, [[Vector3(x * 1.2, 0.03, 0.02), 0.05, 0.05], [Vector3(x * 1.2, 0.3, 0.03), 0.055, 0.06], [Vector3(x, 0.8, 0.02), 0.075, 0.08]])
				_box(Vector3(0.085, 0.06, 0.25), Vector3(x * 1.2, 0.03, -0.03), Color("#101214"), p.root)
		_add(legs, trousers, p.root)
		# trunk, leaning and turning about the hips
		var trunk := ArrayMesh.new()
		var cut: Array = [[Vector3(0, -0.04, 0), 0.16, 0.12]]
		if hip > 0.7:
			cut = [[Vector3(0, -0.46, 0.0), 0.205, 0.17], [Vector3(0, -0.3, 0.0), 0.198, 0.158], [Vector3(0, -0.1, 0), 0.182, 0.14]]
		_tube(trunk, cut + [[Vector3(0, 0.08, 0), 0.163, 0.123], [Vector3(0, 0.25, 0.01), 0.165, 0.118], [Vector3(0, 0.38, 0.015), 0.19, 0.118], [Vector3(0, 0.47, 0.015), 0.198, 0.1], [Vector3(0, 0.525, 0.01), 0.15, 0.085], [Vector3(0, 0.555, 0.005), 0.095, 0.07]], Vector3.RIGHT, 0.075 if hip > 0.7 else 0.05)
		_add(trunk, coat, p.body)
		# collar turned down over the coat, a dark shirt in the opening, a badge
		var collar := ArrayMesh.new()
		_tube(collar, [[Vector3(0, 0.52, 0.012), 0.105, 0.09], [Vector3(0, 0.55, 0.012), 0.092, 0.08], [Vector3(0, 0.585, 0.014), 0.07, 0.066]])
		_add(collar, coat.lightened(0.12), p.body)
		var shirt := ArrayMesh.new()
		_tube(shirt, [[Vector3(0, 0.3, -0.1), 0.004, 0.01], [Vector3(0, 0.4, -0.095), 0.028, 0.012], [Vector3(0, 0.5, -0.072), 0.05, 0.016], [Vector3(0, 0.575, -0.03), 0.058, 0.04]])
		_add(shirt, Color("#26333f"), p.body)
		_box(Vector3(0.055, 0.08, 0.004), Vector3(-0.09, 0.33, -0.112), Color("#e6eaea"), p.body)
		_add(p.sleeves, coat, p.root)
		# neck and head
		p.head = Node3D.new()
		p.root.add_child(p.head)
		var skull := _add(_skull(hair, long_hair), Color.WHITE, p.head)
		(skull.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
		(skull.material_override as StandardMaterial3D).vertex_color_is_srgb = true
		for x: float in [-0.077, 0.077]:
			if long_hair < 0.5:
				var ear := SphereMesh.new()
				ear.radius = 0.02
				ear.height = 0.05
				var e := _add(ear, Color("#a87e68"), p.head)
				e.position = Vector3(x, -0.005, 0.008)
				e.scale.x = 0.5
		if long_hair > 0.5:
			var knot := SphereMesh.new()
			knot.radius = 0.045
			knot.height = 0.08
			_add(knot, hair, p.head).position = Vector3(0, -0.005, 0.115)
		var neck := ArrayMesh.new()
		_tube(neck, [[Vector3(0, -0.16, 0.03), 0.052, 0.052], [Vector3(0, -0.1, 0.022), 0.047, 0.05], [Vector3(0, -0.03, 0.015), 0.047, 0.05]])
		_add(neck, Color("#a87e68"), p.head)
		for i in 2:
			var palm := SphereMesh.new()
			palm.radius = 0.045
			palm.height = 0.09
			var hand := _add(palm, Color("#b48a73"), p.root)
			hand.scale = Vector3(0.85, 0.5, 1.15)
			p.hands.append(hand)
		return p

	# ----- how they move -----

	func _pose(dt: float) -> void:
		var ease_to := func(rate_of: float) -> float: return 1.0 - exp(-dt * rate_of) if dt > 0.0 else 1.0
		# the one at the console
		var lean := 0.05 + 0.008 * sin(t * 0.6)
		var twist := 0.0
		var aside := smoothstep(0.86, 0.95, sin(t * 0.41 + 0.4))        # a look at the other screens
		var yaw := 0.03 * sin(t * 0.37) + 0.62 * aside
		var pitch := -0.03 + 0.015 * sin(t * 0.9) - 0.22 * smoothstep(0.8, 0.95, sin(t * 0.67 + 2.0))
		var speed := 4.0
		var busy := smoothstep(-0.1, 0.2, sin(t * 0.8)) * (1.0 - aside)
		if doing == "read":
			lean = 0.24
			yaw = 0.0
			pitch = 0.1
			speed = 2.2
			busy = 0.0
		elif doing in ["type", "lean"]:
			# head down over the keys, and it does not look away from what it is writing
			lean = 0.13 + 0.006 * sin(t * 0.8)
			yaw = 0.0
			pitch = -0.1 + 0.02 * sin(t * 1.7)
			busy = 1.7 * smoothstep(-0.92, -0.7, sin(t * 1.9)) if doing == "type" else 0.0
		over_it = move_toward(over_it, float(doing == "lean"), dt / 0.9)
		reader.root.force_update_transform()
		if doing == "look_up":
			busy = 0.0
			_snap()
		else:
			var k: float = ease_to.call(speed)
			reader.lean = lerpf(reader.lean, lean, k)
			reader.twist = lerpf(reader.twist, twist, k)
			reader.yaw = lerpf(reader.yaw, yaw, k)
			reader.pitch = lerpf(reader.pitch, pitch, k)
			reader.roll = lerpf(reader.roll, 0.0, k)
		for e in eyes:
			e.visible = looking()
		face_light.visible = looking()
		var here := reader.root.global_transform.affine_inverse()
		var tap := func(n: float) -> Vector3: return Vector3(0.02 * sin(t * 2.1 + n), 0.008 * absf(sin(t * 11.0 + n * 2.0)), 0.01 * sin(t * 3.3 + n)) * busy
		_place(reader, here * (Vector3(-0.52, 0.795, -0.77) + tap.call(0.0)), here * (Vector3(-0.29, 0.795, -0.75) + tap.call(1.7)))

		# the one on their feet, who takes notes whatever happens
		var glance := smoothstep(0.72, 0.86, sin(t * 0.52 + 3.6)) if not doing in ["look_up", "type", "lean"] else 0.0
		var near := smoothstep(0.0, 1.0, over_it)              # to read it over the other one's shoulder
		writer.lean = lerpf(0.04 + 0.006 * sin(t * 0.7), 0.56, near)
		writer.yaw = lerpf(0.05 * sin(t * 0.3) + 0.25 * glance, 0.3, near)
		writer.pitch = lerpf(lerpf(-0.62 + 0.02 * sin(t * 0.8), -0.12, glance), -0.2, near)
		var held := Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, -0.85), Vector3(-0.03, writer.hip + 0.26 + 0.004 * sin(t * 1.1), -0.33))
		var line := fmod(t * 0.35, 1.0)
		var on_page := Vector3(lerpf(-0.05, 0.05, line) + 0.004 * sin(t * 14.0), 0.06 - 0.02 * fmod(floor(t * 0.35), 5.0) + 0.005 * sin(t * 17.0), 0.012 + 0.03 * glance)
		var nib := held * on_page
		var hand := nib + Vector3(0.045, 0.035, 0.055)
		_place(writer, held * Vector3(-0.095, -0.06, -0.02), hand)
		tablet.transform = writer.root.global_transform * held
		pen.transform = writer.root.global_transform * Transform3D(Basis.looking_at(nib - hand, Vector3.UP), nib.lerp(hand, 0.62))

	## There is no picture of the head moving: in one it is reading, in the next it has you. The shoulders do not come with it
	## and the hands stay on the keys: it is a little further than a neck goes. Then nothing.
	func _snap() -> void:
		var k := 1.0 if looking() else 0.0
		if eyes[0].visible:
			return
		for i in 6:        # where the head is depends on where it looks
			var to := reader.root.global_transform.affine_inverse() * LENS_AT - reader.head.position
			var turn := atan2(-to.x, -to.z)
			reader.lean = lerpf(snap_from[0], 0.2, k)
			reader.twist = lerpf(snap_from[1], turn * 0.14, k)
			reader.yaw = lerpf(snap_from[2], turn, k)
			reader.pitch = lerpf(snap_from[3], asin(to.normalized().y), k)
			reader.roll = lerpf(snap_from[4], 0.13, k)
			_carry(reader)

	func _carry(p: Person) -> void:
		p.body.basis = Basis(Vector3.UP, p.twist) * Basis(Vector3.RIGHT, -p.lean)
		p.head.basis = Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, p.pitch) * Basis(Vector3.BACK, p.roll)
		p.head.position = p.body.transform * Vector3(0, 0.6, -0.01) + p.head.basis * Vector3(0, 0.115, -0.02)

	func _place(p: Person, left: Vector3, right: Vector3) -> void:
		_carry(p)
		p.sleeves.clear_surfaces()
		var ends: Array[Vector3] = [left, right]
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var a := p.body.transform * Vector3(0.165 * side, 0.455, 0.0)
			var to := ends[i] - a
			var far := clampf(to.length(), 0.12, 0.555)
			var way := to.normalized()
			var hand := a + way * far
			var along := (0.3 * 0.3 - 0.26 * 0.26 + far * far) / (2.0 * far)
			var off := sqrt(maxf(0.0, 0.09 - along * along))
			var pole := Vector3(0.45 * side, -1.0, 0.3)
			pole = (pole - way * pole.dot(way)).normalized()
			var elbow := a + way * along + pole * off
			var wrist := hand - (hand - elbow).normalized() * 0.045
			_tube(p.sleeves, [[a.lerp(elbow, -0.1), 0.02, 0.02], [a.lerp(elbow, 0.02), 0.052, 0.054], [a.lerp(elbow, 0.5), 0.05, 0.052], [elbow, 0.044, 0.046], [elbow.lerp(wrist, 0.5), 0.04, 0.042], [wrist, 0.03, 0.032]], Vector3(0.3, 0.2, 1.0).normalized())
			p.hand_at[i] = hand
			p.hands[i].transform = Transform3D(Basis.looking_at((hand - elbow).normalized(), Vector3(0.05, 1, 0.05).normalized()).scaled_local(Vector3(0.85, 0.5, 1.15)), hand)


## A picture on one of their cameras: the same ruined video as the lab, over whatever a
## viewport is looking at. Held for a tenth of a second each, unless it has to be live.
class Feed extends CanvasLayer:
	const FRAME := 0.1
	const SIZE := Vector2i(1280, 720)

	var font: Font
	var title := ""
	var on := false
	var live := false
	var token := 0
	var frame := 0
	var since := 0.0
	var t := 0.0
	var lost := 0.0
	var stage: Control
	var picture: ShaderMaterial
	var stamp: Label
	var room: SubViewport
	var lens: Camera3D

	func _ready() -> void:
		layer = 5
		visible = false
		room = SubViewport.new()
		room.size = SIZE
		room.msaa_3d = Viewport.MSAA_2X
		room.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(room)
		lens = Camera3D.new()
		room.add_child(lens)
		_build()
		var black := ColorRect.new()
		black.color = Color.BLACK
		black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(black)
		stage = Control.new()
		stage.size = SIZE
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stage)
		var rect := ColorRect.new()
		rect.size = SIZE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = CameraRoom.PICTURE_SHADER
		picture = ShaderMaterial.new()
		picture.shader = sh
		picture.set_shader_parameter("feed", room.get_texture())
		rect.material = picture
		stage.add_child(rect)
		stamp = Label.new()
		stamp.add_theme_font_override("font", font)
		stamp.add_theme_font_size_override("font_size", 22)
		stamp.add_theme_color_override("font_color", Color(0.93, 0.96, 0.92, 0.9))
		stamp.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		stamp.add_theme_constant_override("outline_size", 5)
		stamp.position = Vector2(34, 24)
		stage.add_child(stamp)
		# drawn once now, so nothing has to be compiled at the moment it cuts in
		room.render_target_update_mode = SubViewport.UPDATE_ONCE

	func _process(dt: float) -> void:
		if not on:
			return
		var full := get_viewport().get_visible_rect().size
		var fit := minf(full.x / SIZE.x, full.y / SIZE.y)
		stage.scale = Vector2.ONE * fit
		stage.position = (full - Vector2(SIZE) * fit) * 0.5
		t += dt
		since += dt
		_advance(dt)
		if since < FRAME:
			return
		since = fmod(since, FRAME)
		frame += 1
		var s := CameraRoom.CLOCK_START + int(t)
		stamp.text = "%s   %02d:%02d:%02d" % [title, s / 3600, s / 60 % 60, s % 60]
		picture.set_shader_parameter("held", float(frame % 1000))
		picture.set_shader_parameter("lost", lost)
		if not live:
			room.render_target_update_mode = SubViewport.UPDATE_ONCE

	func cut_in() -> void:
		token += 1
		var mine := token
		on = true
		visible = true
		since = FRAME
		if live:
			room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_begin()
		for value: float in [1.0, 0.8, 0.25, 0.5, 0.0]:
			lost = value
			await get_tree().create_timer(0.11, false).timeout
			if mine != token:
				return

	func cut_out() -> void:
		if not on:
			return
		token += 1
		var mine := token
		for value: float in [0.4, 1.0, 1.0]:
			lost = value
			await get_tree().create_timer(0.1, false).timeout
			if mine != token:
				return
		cut_now()

	func cut_now() -> void:
		token += 1
		on = false
		visible = false
		lost = 0.0
		t = 0.0
		room.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_end()

	func _build() -> void:
		pass

	func _begin() -> void:
		pass

	func _advance(_dt: float) -> void:
		pass

	func _end() -> void:
		pass


## Camera 2. One desk and one person, seven hundred times. Nothing in it is lit by a real
## light: each of them carries the glow of their own screen in the shader, so the whole
## hall is a handful of draw calls, ten times a second.
class DeskHall extends Feed:
	const ROWS := 44
	const COLS := 8                        # each side of the aisle
	const ROW_STEP := 2.0
	const COL_STEP := 2.35
	const AISLE := 1.9
	const NEAR_ROWS := 4                   # these are modelled better
	const LENS_AT := Vector3(0, 4.3, 1.3)
	const NECK := Vector3(0.15, 1.15, 0.0)
	const TEXT_COLS := 14
	const TEXT_ROWS := 4
	const LIFT := 0.4                      # seconds for every head to come up
	const PAN_LIMIT := Vector2(16.0, 7.0)
	const ALREADY := Vector2i(12, 0)       # row, column: this one was looking before you were

	const BODY_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float clock = 0.0;
uniform float busy = 1.0;
uniform float lift = 0.0;
uniform float went = 0.0;
uniform float is_head = 0.0;
uniform float solo = 0.0;
uniform float sheen = 1.0;
varying vec3 local;
varying vec3 normal_local;
varying vec3 normal_world;
varying float kind;
varying float up;
varying float seed;
mat3 about_y(float a) { return mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a))); }
mat3 about_z(float a) { return mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0)); }
void vertex() {
	seed = fract(INSTANCE_CUSTOM.b);
	kind = COLOR.a;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	up = 0.0;
	if (is_head > 0.5) {
		float always = step(1.0, INSTANCE_CUSTOM.b);
		up = max(always, lift * (1.0 - smoothstep(INSTANCE_CUSTOM.a, INSTANCE_CUSTOM.a + 0.04, went)));
		float bob = busy * (1.0 - up) * (0.05 * sin(clock * (1.1 + seed) + seed * 40.0) + 0.02 * sin(clock * 6.0 + seed * 90.0));
		mat3 turn = about_y(-INSTANCE_CUSTOM.r * up) * about_z(mix(-0.5 - 0.15 * seed + bob, INSTANCE_CUSTOM.g, up));
		// what comes back out of an eye is never smaller than you can see
		if (kind < 0.1) {
			float off = length((MODELVIEW_MATRIX * vec4(v, 1.0)).xyz);
			v += vec3(0.0, UV2 * (0.0085 * max(1.0, off / 5.0)));
		}
		v = turn * v + vec3(0.15, 1.15, 0.0);
		n = turn * n;
	} else if (kind > 0.4 && kind < 0.6) {
		v.y += busy * 0.012 * abs(sin(clock * (15.0 + 6.0 * seed) + seed * 70.0 + v.z * 9.0));
	}
	VERTEX = v;
	local = v;
	normal_local = n;
	normal_world = normalize(mat3(MODEL_MATRIX) * n);
}
void fragment() {
	float off = length(VERTEX);
	vec3 haze = vec3(0.0045, 0.0085, 0.0115);
	vec3 c = COLOR.rgb;
	if (kind > 0.1 && kind < 0.3) {
		c *= 1.0;
	} else if (is_head > 0.5 && kind < 0.1) {
		if (up < 0.95) discard;
		c = vec3(0.8, 1.0, 0.95) * mix(0.75, 1.6, clamp(off / 25.0, 0.0, 1.0));
	} else {
		if (is_head > 0.5) c *= mix(0.75, 1.1, fract(seed * 7.0));
		float lit = 0.05 + 0.12 * max(normal_world.y, 0.0) + (0.045 + 0.12 * up) * max(normal_world.z, 0.0);
		vec3 to = vec3(0.66, 1.2, -0.12) - local;
		float d2 = dot(to, to);
		float own = max(dot(normal_local, to / sqrt(d2)) * 0.85 + 0.15, 0.0) / (0.35 + d2 * 2.4) * (1.0 - solo);
		c *= vec3(0.85, 0.95, 1.0) * lit * 1.6 + vec3(0.5, 0.82, 1.0) * own * 0.85 * sheen;
	}
	ALBEDO = mix(haze, c, exp(-off * 0.026));
}
"

	const SCREEN_SHADER := "
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D words : filter_linear, repeat_disable;
uniform float rolled = 0.0;
uniform float said = -1.0;          // seconds since the first one began to write it. Below 0: nothing
uniform float letters = 0.0;
uniform float pace = 26.0;
uniform float back = -1.0;          // seconds since they went back to work
varying vec4 own;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
void vertex() {
	own = INSTANCE_CUSTOM;
}
void fragment() {
	float off = length(VERTEX);
	vec2 uv = UV;
	vec3 c = vec3(0.012, 0.03, 0.044);
	float mine = said - own.r;
	bool saying = said >= 0.0 && mine >= 0.0 && !(back > own.g * 1.6);
	if (saying) {
		vec2 grid = vec2(14.0, 4.0);
		vec2 cell = floor(uv * grid);
		float n = cell.y * grid.x + cell.x;
		float out_to = min(mine * pace, letters);
		float ink = texture(words, uv).r * step(n + 1.0, out_to);
		float block = step(abs(n - floor(out_to)), 0.1) * step(out_to, letters - 0.5);
		c += vec3(0.75, 0.93, 1.0) * max(ink, block * 0.8);
		c += vec3(0.05, 0.085, 0.1) * (0.45 + exp(-mine * 3.0) * 3.0);
	} else {
		float rows = 11.0;
		float y = uv.y * rows + floor(rolled * (0.7 + own.g) + own.g * 50.0);
		float row = floor(y);
		float len = 0.2 + 0.7 * hash(vec2(row, own.g * 91.0));
		float word = step(0.25, hash(vec2(floor(uv.x * 26.0), row + own.g * 37.0)));
		float ink = word * step(uv.x, len) * step(0.06, uv.x) * step(0.4, fract(y)) * step(fract(y), 0.8);
		c += vec3(0.33, 0.6, 0.72) * mix(ink, 0.2, smoothstep(9.0, 22.0, off));
	}
	c *= 1.0 - 0.25 * step(0.5, uv.y) * 0.0;
	ALBEDO = mix(vec3(0.0045, 0.0085, 0.0115), c, exp(-off * 0.02));
}
"

	var bodies: Array[ShaderMaterial] = []
	var heads: Array[ShaderMaterial] = []
	var screens: ShaderMaterial
	var words: SubViewport
	var cells: Array[Label] = []
	var line := ""
	var busy := true
	var clock := 0.0
	var said := -1.0
	var said_for := 0.0
	var lift := 0.0
	var lift_to := 0.0
	var went := 0.0
	var went_rate := 0.0
	var back := -1.0
	var pan_to := Vector2.ZERO
	var pan_at := Vector2.ZERO
	var pan_move := Vector2.ZERO
	var screen_mm: MultiMesh
	var delays := PackedFloat32Array()
	var seeds := PackedFloat32Array()

	# ----- one of them -----

	class Shape:
		var pos := PackedVector3Array()
		var nor := PackedVector3Array()
		var col := PackedColorArray()
		var off := PackedVector2Array()

		func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, color: Color) -> void:
			pos.append_array([a, b, c])
			nor.append_array([na, nb, nc])
			col.append_array([color, color, color])
			off.append_array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

		func box(size: Vector3, at: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
			for axis in 3:
				for s: float in [-1.0, 1.0]:
					var n := Vector3.ZERO
					n[axis] = s
					var u := Vector3.ZERO
					u[(axis + 1) % 3] = 1.0
					var v := Vector3.ZERO
					v[(axis + 2) % 3] = 1.0
					var h := size * 0.5
					var p := func(a: float, b: float) -> Vector3: return at + turn * ((n + u * a + v * b) * h)
					var m := turn * n
					tri(p.call(-1, -1), p.call(1, -1), p.call(1, 1), m, m, m, color)
					tri(p.call(-1, -1), p.call(1, 1), p.call(-1, 1), m, m, m, color)

		## A skin over rings: [centre, half width across, half width along].
		func tube(rings: Array, around: int, color: Color, side := Vector3.BACK) -> void:
			var at: Array[PackedVector3Array] = []
			var out: Array[PackedVector3Array] = []
			for i in rings.size():
				var mid: Vector3 = rings[i][0]
				var along := ((rings[mini(i + 1, rings.size() - 1)][0] as Vector3) - (rings[maxi(i - 1, 0)][0] as Vector3)).normalized()
				var x := (side - along * side.dot(along)).normalized()
				var z := x.cross(along)
				var ps := PackedVector3Array()
				var ns := PackedVector3Array()
				for j in around + 1:
					var q := TAU * j / around
					ps.append(mid + x * cos(q) * float(rings[i][1]) + z * sin(q) * float(rings[i][2]))
					ns.append((x * cos(q) / maxf(rings[i][1], 0.01) + z * sin(q) / maxf(rings[i][2], 0.01)).normalized())
				at.append(ps)
				out.append(ns)
			for i in rings.size() - 1:
				for j in around:
					tri(at[i][j], at[i][j + 1], at[i + 1][j], out[i][j], out[i][j + 1], out[i + 1][j], color)
					tri(at[i][j + 1], at[i + 1][j + 1], at[i + 1][j], out[i][j + 1], out[i + 1][j + 1], out[i + 1][j], color)

		## The face is toward +x. Origin: where it turns on the neck.
		func skull(up: int, around: int) -> void:
			var at := func(i: int, j: int) -> Array:
				var v := PI * i / up
				var h := TAU * j / around
				var d := Vector3(cos(h) * sin(v), cos(v), sin(h) * sin(v))
				var low := smoothstep(0.1, -0.9, d.y)
				var front := smoothstep(0.1, 0.95, d.x)
				var p := Vector3(d.x * lerpf(0.098, 0.084, low), d.y * 0.118, d.z * lerpf(0.077, 0.057, low))
				p.x += 0.014 * front * exp(-pow(d.z / 0.15, 2.0) - pow((d.y + 0.18) / 0.18, 2.0))
				var socket := front * (exp(-pow((d.z - 0.34) / 0.24, 2.0) - pow((d.y - 0.13) / 0.13, 2.0)) + exp(-pow((d.z + 0.34) / 0.24, 2.0) - pow((d.y - 0.13) / 0.13, 2.0)))
				p.x -= 0.009 * socket
				var skin := Color(0.5, 0.31, 0.22).lerp(Color(0.035, 0.018, 0.014), clampf(socket * 0.95, 0.0, 0.95))
				skin = skin.lerp(Color(0.16, 0.07, 0.055), 0.5 * front * exp(-pow((d.y + 0.52) / 0.06, 2.0) - pow(d.z / 0.25, 2.0)))
				var hair := smoothstep(0.0, 0.1, maxf(d.y - 0.55, (-d.x + 0.05) * 0.9 - maxf(0.0, -0.05 - d.y) * 2.0))
				p += p.normalized() * hair * 0.011
				return [p + Vector3(0.025, 0.135, 0), skin.lerp(Color(0.028, 0.02, 0.016), hair), (d / Vector3(0.098, 0.118, 0.077)).normalized()]
			for i in up:
				for j in around:
					var q := [at.call(i, j), at.call(i, j + 1), at.call(i + 1, j), at.call(i + 1, j + 1)]
					for t: Array in [[0, 1, 2], [1, 3, 2]]:
						for k: int in t:
							pos.append(q[k][0])
							nor.append(q[k][2])
							col.append(q[k][1])
							off.append(Vector2.ZERO)
			tube([[Vector3(-0.005, -0.09, 0), 0.05, 0.052], [Vector3(0, 0.06, 0), 0.047, 0.05]], 8, Color(0.42, 0.26, 0.19))
			for z: float in [-0.028, 0.028]:
				for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
					pos.append(Vector3(0.118, 0.149, z))
					nor.append(Vector3.RIGHT)
					col.append(Color(1, 1, 1, 0.0))
					off.append(c)

		func done() -> ArrayMesh:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = pos
			arrays[Mesh.ARRAY_NORMAL] = nor
			arrays[Mesh.ARRAY_COLOR] = col
			arrays[Mesh.ARRAY_TEX_UV2] = off
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			return mesh

	const FACE_AT := Vector3(0.74, 1.16, -0.34)
	const FACE_SIZE := Vector2(0.92, 0.55)

	## Somebody at a desk, facing +x, without their head.
	func _somebody(fine: bool) -> ArrayMesh:
		var s := Shape.new()
		var n := 14 if fine else 6
		var coat := Color(0.5, 0.55, 0.57)
		var dark := Color(0.035, 0.042, 0.05)
		var wood := Color(0.17, 0.19, 0.2)
		s.box(Vector3(0.78, 0.035, 1.5), Vector3(0.78, 0.735, 0), wood)
		for z: float in [-0.7, 0.7]:
			s.box(Vector3(0.7, 0.72, 0.03), Vector3(0.8, 0.36, z), dark)
		s.box(Vector3(0.03, 0.4, 1.4), Vector3(1.12, 0.5, 0), dark)
		var turn := Basis(Vector3.UP, atan2(-0.3, 0.95))
		s.box(Vector3(FACE_SIZE.x + 0.04, FACE_SIZE.y + 0.04, 0.03), FACE_AT - turn.z * 0.02, dark, turn)
		s.box(Vector3(0.05, 0.4, 0.04), Vector3(FACE_AT.x, 0.9, FACE_AT.z - 0.05), dark)
		# chair
		s.box(Vector3(0.45, 0.06, 0.47), Vector3(-0.02, 0.43, 0), dark)
		s.box(Vector3(0.05, 0.42, 0.42), Vector3(-0.23, 0.76, 0), dark, Basis(Vector3.BACK, 0.12))
		s.box(Vector3(0.05, 0.42, 0.05), Vector3(-0.02, 0.2, 0), dark)
		if fine:
			s.box(Vector3(0.15, 0.016, 0.43), Vector3(0.52, 0.76, 0.0), dark)
			s.box(Vector3(0.21, 0.004, 0.297), Vector3(0.62, 0.755, 0.52), Color(0.4, 0.42, 0.42), Basis(Vector3.UP, 0.2))
			s.tube([[Vector3(0.75, 0.755, 0.33), 0.036, 0.036], [Vector3(0.75, 0.85, 0.33), 0.04, 0.04]], 10, Color(0.35, 0.36, 0.34))
		# legs, trunk, arms
		for z: float in [-0.1, 0.1]:
			s.tube([[Vector3(0, 0.52, z), 0.08, 0.08], [Vector3(0.4, 0.52, z * 1.1), 0.065, 0.065], [Vector3(0.45, 0.45, z * 1.1), 0.06, 0.06], [Vector3(0.42, 0.05, z * 1.1), 0.045, 0.045]], maxi(5, n / 2), Color(0.03, 0.034, 0.042))
		s.tube([[Vector3(-0.02, 0.44, 0), 0.19, 0.14], [Vector3(-0.01, 0.6, 0), 0.165, 0.125], [Vector3(0.03, 0.8, 0), 0.175, 0.12], [Vector3(0.08, 0.95, 0), 0.2, 0.115], [Vector3(0.105, 1.03, 0), 0.195, 0.095], [Vector3(0.125, 1.09, 0), 0.12, 0.08], [Vector3(0.135, 1.13, 0), 0.062, 0.062]], n, coat)
		for z: float in [-1.0, 1.0]:
			var a := Vector3(0.095, 1.0, 0.185 * z)
			var b := Vector3(0.2, 0.79, 0.27 * z)
			var c := Vector3(0.47, 0.8, 0.1 * z)
			s.tube([[a + Vector3(-0.01, 0.04, 0), 0.03, 0.03], [a, 0.06, 0.06], [b, 0.05, 0.05], [b.lerp(c, 0.2), 0.046, 0.046], [c, 0.034, 0.034]], maxi(5, n / 2), coat)
			var skin := Color(0.45, 0.28, 0.2, 0.5)
			s.tube([[c, 0.026, 0.018], [c + Vector3(0.05, -0.005, 0), 0.042, 0.02], [c + Vector3(0.1, -0.02, 0), 0.035, 0.014], [c + Vector3(0.13, -0.025, 0), 0.012, 0.006]], maxi(5, n / 2), skin)
		return s.done()

	func _shade(code: String) -> ShaderMaterial:
		var sh := Shader.new()
		sh.code = code
		var m := ShaderMaterial.new()
		m.shader = sh
		return m

	func _crowd(mesh: Mesh, at: Array[Transform3D], own: Array[Color], mat: Material) -> MultiMesh:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true           # without these the Compatibility renderer multiplies by nothing
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i])
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, own[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.custom_aabb = AABB(Vector3(-60, -1, -200), Vector3(120, 12, 260))
		room.add_child(node)
		return mm

	func _build() -> void:
		title = "CAM 02  READING FLOOR"
		room.own_world_3d = true
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.0045, 0.0085, 0.0115).linear_to_srgb()
		var we := WorldEnvironment.new()
		we.environment = env
		room.add_child(we)
		lens.fov = 50.0
		lens.near = 0.1
		lens.far = 160.0
		lens.current = true
		_aim()

		words = SubViewport.new()
		words.size = Vector2i(TEXT_COLS * 48, TEXT_ROWS * 96)
		words.disable_3d = true
		words.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(words)
		var back_of := ColorRect.new()
		back_of.color = Color.BLACK
		back_of.size = words.size
		words.add_child(back_of)
		for i in TEXT_COLS * TEXT_ROWS:
			var l := Label.new()
			l.add_theme_font_override("font", font)
			l.add_theme_font_size_override("font_size", 74)
			l.size = Vector2(48, 96)
			l.position = Vector2(i % TEXT_COLS * 48, i / TEXT_COLS * 96)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			words.add_child(l)
			cells.append(l)

		var rng := RandomNumberGenerator.new()
		rng.seed = 412
		var here: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
		var own: Array = [[] as Array[Color], [] as Array[Color]]
		var face: Array[Transform3D] = []
		var face_own: Array[Color] = []
		var far := PackedFloat32Array()
		var few := 0
		for row in ROWS:
			for i in COLS * 2:
				var side := -1.0 if i % 2 == 0 else 1.0
				var column := i / 2
				var at := Vector3(side * (AISLE + COL_STEP * column), 0, -1.9 - ROW_STEP * row)
				# the ones on the right are the ones on the left in a mirror
				var turn := Basis(Vector3(-side, 0, 0), Vector3.UP, Vector3.BACK)
				var jitter := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
				var where := Transform3D(turn, at + jitter)
				var to := where.affine_inverse() * LENS_AT - NECK - Vector3(0, 0.14, 0)
				var turned := atan2(to.z, to.x)
				var raised := atan2(to.y, Vector2(to.x, to.z).length())
				var order := 0.58 + 0.38 * rng.randf()
				if row == 1 and i == 0:
					order = 0.0
				elif row < 7 and few < 8 and rng.randf() < 0.12:
					few += 1
					order = 0.2 + 0.035 * few
				var seed_of := rng.randf() * 0.98
				if Vector2i(row, i) == ALREADY:
					seed_of += 1.0
				var lod := 0 if row < NEAR_ROWS else 1
				here[lod].append(where)
				own[lod].append(Color(turned, raised, seed_of, order))
				var p := where * FACE_AT
				var normal := (turn * Vector3(-0.3, 0, 0.95)).normalized()
				face.append(Transform3D(Basis(Vector3.UP.cross(normal), Vector3.UP, normal), p + normal * 0.002))
				far.append(p.distance_to(LENS_AT) + (1.6 if side > 0.0 else 0.0))
				seeds.append(rng.randf())
				face_own.append(Color(0, seeds[-1], 0, 0))
		for lod in 2:
			var body := _shade(BODY_SHADER)
			_crowd(_somebody(lod == 0), here[lod], own[lod], body)
			bodies.append(body)
			var head := _shade(BODY_SHADER)
			head.set_shader_parameter("is_head", 1.0)
			var s := Shape.new()
			s.skull(22 if lod == 0 else 7, 30 if lod == 0 else 10)
			_crowd(s.done(), here[lod], own[lod], head)
			heads.append(head)
		screens = _shade(SCREEN_SHADER)
		screens.set_shader_parameter("words", words.get_texture())
		var quad := QuadMesh.new()
		quad.size = FACE_SIZE
		screen_mm = _crowd(quad, face, face_own, screens)
		# when each of them starts to write it: the nearest, then the next, then everyone
		var order_of := range(far.size())
		order_of.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b])
		delays.resize(far.size())
		for k in order_of.size():
			delays[order_of[k]] = 0.0 if k == 0 else 0.34 if k == 1 else 0.5 if k == 2 else 0.6 + 0.4 * pow((far[order_of[k]] - far[order_of[3]]) / (far[order_of[-1]] - far[order_of[3]]), 0.7)

		# a floor, and lamps running away over it
		var hall := Shape.new()
		var tiles := Color(0.075, 0.085, 0.09)
		hall.box(Vector3(60, 0.02, 130), Vector3(0, -0.01, -58), tiles)
		hall.box(Vector3(60, 0.02, 130), Vector3(0, 6.4, -58), Color(0.03, 0.035, 0.04))
		for r in 22:
			for x: float in [-13.6, -8.2, -2.8, 2.8, 8.2, 13.6]:
				hall.box(Vector3(0.16, 0.03, 1.9), Vector3(x, 6.36, -2.0 - r * 4.0), Color(0.24, 0.31, 0.32, 0.2))
		for r in 11:
			for x: float in [-10.9, 10.9]:
				hall.box(Vector3(0.45, 6.4, 0.45), Vector3(x, 3.2, -7.0 - r * 8.0), Color(0.2, 0.22, 0.23))
		var node := MeshInstance3D.new()
		node.mesh = hall.done()
		var solo := _shade(BODY_SHADER)
		solo.set_shader_parameter("solo", 1.0)
		node.material_override = solo
		room.add_child(node)

	# ----- what the world calls -----

	func _begin() -> void:
		_rest()

	func _end() -> void:
		_rest()

	func _rest() -> void:
		busy = true
		clock = 0.0
		said = -1.0
		back = -1.0
		lift = 0.0
		lift_to = 0.0
		went = 0.0
		went_rate = 0.0
		pan_to = Vector2.ZERO
		pan_at = Vector2.ZERO
		pan_move = Vector2.ZERO
		_send()

	func write(text: String, seconds: float) -> void:
		line = text
		back = -1.0
		if text == "":
			said = -1.0
			return
		var out := PackedStringArray()
		var row := ""
		for word in text.split(" "):
			if row.length() + word.length() + 1 > TEXT_COLS and row != "":
				out.append(row)
				row = ""
			row += word if row == "" else " " + word
		out.append(row)
		var last := 0
		for i in cells.size():
			var r := i / TEXT_COLS
			var c := i % TEXT_COLS
			cells[i].text = out[r][c] if r < out.size() and c < out[r].length() else ""
			if cells[i].text != "":
				last = i + 1
		words.render_target_update_mode = SubViewport.UPDATE_ONCE
		said = 0.0
		said_for = maxf(seconds, 1.0)
		screens.set_shader_parameter("letters", float(last))
		# the first one takes a third of the time; everyone after that is as fast
		screens.set_shader_parameter("pace", last / (said_for * 0.3))
		for i in delays.size():
			screen_mm.set_instance_custom_data(i, Color(delays[i] * said_for * 0.7, seeds[i], 0, 0))

	func pan(relative: Vector2) -> void:
		pan_to = (pan_to - relative * CameraRoom.PAN_PIXEL).clamp(-PAN_LIMIT, PAN_LIMIT)

	func _aim() -> void:
		lens.position = LENS_AT
		lens.rotation = Vector3(deg_to_rad(-18.0 + pan_at.y), deg_to_rad(pan_at.x), 0.012)

	func _advance(dt: float) -> void:
		if busy:
			clock += dt
		if said >= 0.0:
			said += dt
		if back >= 0.0:
			back += dt
		lift = move_toward(lift, lift_to, dt / LIFT)
		if went_rate > 0.0:
			went += dt * went_rate
			if went >= 1.05:
				lift = 0.0
				lift_to = 0.0
				went = 0.0
				went_rate = 0.0
		var way := pan_to - pan_at
		var want := way.limit_length(1.0) * minf(CameraRoom.PAN_SPEED, sqrt(2.0 * CameraRoom.PAN_PUSH * way.length()) * 0.7) if way.length() > 0.02 else Vector2.ZERO
		pan_move = pan_move.move_toward(want, CameraRoom.PAN_PUSH * dt)
		pan_at += pan_move * dt
		_aim()
		_send()

	func _send() -> void:
		var up := smoothstep(0.0, 1.0, lift)
		for m: ShaderMaterial in bodies + heads:
			m.set_shader_parameter("clock", clock)
			m.set_shader_parameter("busy", float(busy))
			m.set_shader_parameter("lift", up)
			m.set_shader_parameter("went", went)
		screens.set_shader_parameter("rolled", clock)
		screens.set_shader_parameter("said", said)
		screens.set_shader_parameter("back", back)


## Camera 3. No set: it is the hall itself, looked at from up in a corner. So whatever is
## true of the hall is true in the picture, and the one at the screen can only be you.
class SelfCam extends Feed:
	const LENS_AT := Vector3(-1.5, 8.3, -48.2)

	func _build() -> void:
		title = "CAM 03  LAB 2"
		live = true                    # the head has to answer your hand at once
		lens.near = 0.1
		lens.far = 120.0
		lens.fov = 27.0
		lens.current = true


## A standing column of their light and the pool under it.
class Column:
	var shaft: MeshInstance3D
	var shaft_mat: ShaderMaterial
	var disc: MeshInstance3D
	var disc_mat: ShaderMaterial
	var tall := 9.0

	func off() -> void:
		shaft.visible = false
		disc.visible = false

	func show_at(at: Vector3, light: float, falls := 0.0) -> void:
		shaft.visible = light > 0.0
		disc.visible = light > 0.0 and falls < 0.5
		shaft.position = Vector3(at.x, tall * 0.5, at.z)
		shaft_mat.set_shader_parameter("amount", 1.6 * light)
		shaft_mat.set_shader_parameter("falls", falls)
		disc.position = Vector3(at.x, 0.012, at.z)
		disc_mat.set_shader_parameter("at_you", Vector3(at.x, 0, at.z))
		disc_mat.set_shader_parameter("amount", 2.2 * light)


## One thing you said, hanging where you said it.
class Said:
	var label: Label3D
	var text := ""
	var goes := 0.0        # when, 0..1 of the whole
	var right := true      # its far end is the right one
	var home := Vector3.ZERO


class RowWord:
	var letters: Array[Label3D] = []
	var at := PackedFloat32Array()      # where along the row each letter is, in places
	var age := 0.0


var camera: Camera3D
var gaze_on := false
var remains_on := false

var _clock := 0.0
var _env: Environment
var _screen_blend := false          # Compatibility: blending happens in screen colours
var _fog_scale := 1.0
var _fog_tween: Tween
var _fogged: Array[ShaderMaterial] = []    # materials that fade themselves
var _font: SystemFont
var _shaders := {}

var _wake: Wire
var _path: Wire
var _glitch := 0.0

var _gaze_mm: MultiMesh
var _gaze_mat: ShaderMaterial
var _gaze_seen := {}
var _gaze_born := PackedFloat32Array()
var _gaze_in_door := PackedFloat32Array()
var _gaze_settled := 0                     # lights before this one have finished arriving
var _gaze_dup := 0
var _gaze_acc := 0.0
var _gaze_trickle := 0.0
var _gaze_opacity := 1.0
var _gaze_opacity_to := 1.0
var _gaze_door := 1.0
var _last_view := Quaternion.IDENTITY
var _has_last_view := false

var _floor: Node3D
var _floor_on := false
var _path_floor: Node3D             # stays hidden until there is a path

var _remains: Array[Remain] = []
var _place_ring: MeshInstance3D
var _place_mat: ShaderMaterial
var _place_label: TypedLabel
var _place_sent := false

var _marker: Node3D
var _marker_mat: ShaderMaterial
var _marker_ring_mat: ShaderMaterial

var _under: Array[UnderLight] = []
var _path_open := false

var _serif: SystemFont
var _clarity := 1.0
var _clarity_tween: Tween

var _place_pos := PLACE_POS
var _occupied := false

var _sign: Node3D
var _sign_letters: Array[Label3D] = []      # one each: TextMesh cannot build an a or an e in this font
var _sign_half := 1.0
var _sign_on := false
var _sign_p := 0.0
var _sign_opacity := 0.0

var _peds: Array[Pedestal] = []
var _ped_on := false
var _ped_rise := 0.0
var _ped_legible := false
var _ped_settle := 0.0
var _ped_settle_rate := 1.0
var _ped_hot := -1

var _door: Node3D
var _door_leaf: MeshInstance3D
var _door_mat: ShaderMaterial
var _door_halo_mat: ShaderMaterial
var _door_spill_mat: ShaderMaterial
var _door_frame_mat: ShaderMaterial
var _door_label: Label3D
var _door_on := false
var _door_open := 0.0
var _door_glow := 0.3
var _door_lean := 0.0
var _door_tween: Tween

var _offered: Array[Offered] = []
var _ending := false
var _ending_t := 0.0
var _ending_slot := 0.0
var _rising: Array[UnderLight] = []
var _surfacing: Array[Surfacing] = []
var _typing := false

var _watch := 0.0
var _watch_tween: Tween
var _watch_dome: MeshInstance3D
var _watch_mat: ShaderMaterial
var _watch_yaw := 0.0
var _pool: MeshInstance3D
var _pool_mat: ShaderMaterial

var _cam: CameraRoom

var _living := false                       # 12 is up, and in the way
var _living_root: Node3D
var _living_core: Node3D
var _living_body: Node3D
var _living_points: ShaderMaterial
var _living_lines: ShaderMaterial
var _living_face: ShaderMaterial
var _living_clock := 0.0
var _living_shown := 0.0
var _living_near_sent := false
var _living_yaw := 0.0                     # of the head
var _living_body_yaw := 0.0
var _living_turned := 0.0                  # seconds into the turn; below 0 = not asked yet
var _living_turn_for := 1.6
var _living_turn_from := 0.0
var _living_stir := 0.0
var _living_end := -1.0                    # seconds into its end; below 0 = alive
var _living_end_for := 4.0
var _living_died := false                  # it went in front of you, and faces where you stood
var _tight_shown := {}
var _solid: MeshInstance3D                 # the walls of the narrow part: the only ones you cannot see through
var _shaft: MeshInstance3D
var _shaft_mat: ShaderMaterial
var _shaft_disc: ShaderMaterial
var _shaft_floor: MeshInstance3D

var _gaze_state := "away"
var _gaze_left := 0.0                      # seconds until it arrives
var _gaze_far := 0.0                       # how far off it is
var _gaze_amount := 0.0
var _gaze_fade := 0.5
var _gaze_pinned := 0.0
var _gaze_floor: MeshInstance3D
var _gaze_walls: Array[MeshInstance3D] = []
var _gaze_ahead := Vector2(0, -1)
var _gaze_mats: Array[ShaderMaterial] = []

var _area_on := false
var _area_shown := 0.0
var _area_clear := 0.0
var _area_root: Node3D
var _area_mats: Array[ShaderMaterial] = []

var _term_on := false
var _term: Node3D
var _term_reach := 0.0                     # asked for
var _term_drain := 0.0                     # shown: letting go, it takes a moment to come back
var _term_kit: ShaderMaterial
var _term_screen: ShaderMaterial
var _term_spill: ShaderMaterial
var _term_drains: Array[ShaderMaterial] = []
var _term_motes: Node3D

var _from_wall := false                    # "returning" starts next door, not all round you
var _hunt_from := Vector3.ZERO
var _spot_on := 0.0
var _spot_looks := Vector3.ZERO            # x, z, how hard
var _nw_root: Node3D
var _nf_t := -1.0                          # seconds into the flare; below 0 = none
var _nf_for := 1.6
var _nf := 0.0                             # how bright, now
var _nf_spent := false                     # and what it cost
var _nf_glow: MeshInstance3D
var _nf_glow_mat: ShaderMaterial
var _nf_wall_mat: ShaderMaterial
var _nf_wall: MeshInstance3D
var _thrown: MeshInstance3D
var _thrown_mat: ShaderMaterial
var _night_on := false
var _night := 0.0
var _catch: Wisp
var _catch_now := ""                       # "", "roll", "rest", "back", "burn"
var _catch_t := 0.0
var _catch_for := 2.4
var _catch_from := Vector3.ZERO
var _catch_to := Vector3.ZERO
var _catch_over := Vector3.ZERO
var _catch_at := Vector3.ZERO
var _catch_cover := 0.0                    # you are standing on it
var _catch_glow: MeshInstance3D
var _catch_glow_mat: ShaderMaterial
var _catch_ash: MeshInstance3D
var _catch_ash_mat: ShaderMaterial
var _next_hurt := 0.0                      # seconds it stays small for
var _sweep_on := false
var _sweep_x := 0.0
var _sweep_speed := 0.0
var _sweep_held := false
var _sweep_root: Node3D
var _sweep_mat: ShaderMaterial
var _sweep_sheets: Node3D
var _gift: Node3D                          # the word at the wall
var _gift_label: Label3D
var _gift_halo: ShaderMaterial
var _gift_give: MeshInstance3D
var _gift_mat: ShaderMaterial
var _gift_age := 0.0
var _gift_to := 0.0                        # how far E is held
var _gift_shown := 0.0
var _gift_go := -1.0
var _gift_for := 3.0
var _gift_from := Vector3.ZERO
var _come: Wisp                            # and the one that comes back
var _come_word := ""
var _come_t := 0.0
var _come_for := 2.6
var _come_from := Vector3.ZERO
var _come_to := Vector3.ZERO
var _come_label: Label3D
var _rev_on := false
var _rev_rise := 0.0
var _rev: Array[Pedestal] = []
var _rev_next: Array[ShaderMaterial] = []
var _rev_next_labels: Array[Label3D] = []
var _rev_root: Node3D
var _choose_index := -1
var _choose_t := 0.0
var _choose_for := 2.2
var _choose_from := Vector3.ZERO
var _white: ColorRect                      # morning
var _white_now := 0.0
var _nb_dead := false
var _light_from := NEXT_MIDDLE             # where the light set out from, on its way to you
var _wait_t := 0.0                        # it has stopped on the way
var _wait_for := 1.0
var _wait_round := 0.0
var _wait_speed := 1.0                    # and how fast it had been coming
var _came_on := false
var _look := Vector4(0, 0, 0, -1)         # its look, while it waits: from (x, z), which way
var _look_on := 0.0
var _look_felt := 0.0
var _look_mat: ShaderMaterial
var _look_sheets: MeshInstance3D
var _out := 0.0                           # the way out: how far open
var _out_to := 0.0
var _out_rate := 1.0
var _out_auto := false
var _out_node: MeshInstance3D
var _out_mat: ShaderMaterial
var _out_way: MeshInstance3D
var _out_way_mat: ShaderMaterial
var _roomy: Array[ShaderMaterial] = []    # every shader that knows where the floor ends
var _tall_lights: Array[ShaderMaterial] = []   # and every one that stands in the air
var _count_text := ""
var _count_label: Label3D
var _red: Wisp                            # what was left of next door
var _red_now := ""                        # "", "come", "rest", "rise", "send", "there", "out"
var _red_t := 0.0
var _red_for := 1.0
var _red_from := Vector3.ZERO
var _red_to := Vector3.ZERO
var _red_at := Vector3.ZERO
var _red_roll := Vector3.ZERO
var _red_glow: MeshInstance3D
var _red_glow_mat: ShaderMaterial
var _clear_sheet: MeshInstance3D
var _clear_mat: ShaderMaterial
var _search_held := 0.0
var _stalk_side := 1.0
var _stalk_t := 0.0
var _stalk := 0                           # 1 to come, 2 on its way, 3 standing there, 4 going back
var _desks: DeskHall
var _selfcam: SelfCam
var _main_mask := 0
var _me_root: Node3D
var _me_core: Node3D
var _me_body: Node3D
var _me_points: ShaderMaterial
var _me_beam_mat: ShaderMaterial
var _me_pool: MeshInstance3D
var _me_pool_mat: ShaderMaterial
var _me_shaft: MeshInstance3D
var _me_shaft_mat: ShaderMaterial
var _me_disc: MeshInstance3D
var _me_disc_mat: ShaderMaterial
var _me_yaw := 0.0
var _me_body_yaw := 0.0
var _me_look := Vector2.ZERO
var _me_moved := 0.0
var _me_moves := 0
var _me_still := 0.0
var _me_t := 0.0
var _ml_on := false                       # the light behind you in the picture
var _ml_t := 0.0
var _ml_for := 1.0
var _ml_from := Vector3.ZERO
var _ml_at := Vector3.ZERO
var _fin: Wire                            # the hall for the ending: whole lines, one after another
var _fin_on := false
var _fin_p := 1.0
var _fin_to := 1.0
var _fin_rate := 0.0
var _undrawn := false                     # what stands in the hall is not there
var _gray := 1.0                          # how much of their light hangs in the air
var _gray_to := 1.0
var _rl := 1.0                            # how hard they are looking
var _rl_to := 1.0
var _rl_rate := 1.0
var _lean_t := -1.0
var _lean_for := 1.0
var _nb_clear := false                    # next door has been emptied
var _rooms_root: Node3D
var _rooms := 0.0                         # how many of the others can be seen: 0..5
var _rooms_to := 0.0
var _rooms_rate := 1.0
var _room_mats: Array[ShaderMaterial] = []
var _room_light_mat: ShaderMaterial
var _depth_mat: ShaderMaterial
var _depth: MeshInstance3D
var _depth_mesh: ArrayMesh
var _far: MeshInstance3D                  # what somebody else is looking at
var _far_mat: ShaderMaterial
var _far_t := -1.0
var _far_for := 10.0
var _far_amount := 1.0
var _far_out := 0.0
var _x: Wisp                              # next door, crossing
var _x_now := ""                          # "", "way", "you", "under", "go", "end"
var _x_part := 0.0
var _x_from := 0.0
var _x_to := 0.0
var _x_t := 0.0
var _x_for := 1.0
var _x_at := Vector3.ZERO
var _x_start := Vector3.ZERO
var _x_still := false
var _x_light := 1.0
var _x_col: Column
var _sq_col: Column                       # your square, seen from next door
var _sq_amount := 0.0
var _sq_to := 0.0
var _sq_rate := 1.0
var _bye: Node3D
var _bye_label: Label3D
var _bye_halo: ShaderMaterial
var _bye_age := 0.0
var _bye_to := 0.0
var _bye_shown := 0.0
var _bye_go := -1.0
var _bye_for := 3.0
var _bye_stays := false
var _bye_from := Vector3.ZERO
var _said: Array[Said] = []               # everything you said, hanging round you
var _said_t := -1.0
var _said_for := 8.0
var _said_age := 0.0
var _row: Array[RowWord] = []
var _ur_read: UnderLight = null            # the last one that got its word back
var _one_yellow := 0.0                     # 1: next door's own light is among yours
var _row_basis := Transform3D.IDENTITY
var _row_n := 0
var _row_t := -1.0
var _row_each := 0.9
var _row_ember: MeshInstance3D
var _row_ember_mat: ShaderMaterial
var _cl_nodes: Array[MeshInstance3D] = []
var _cl_mats: Array[ShaderMaterial] = []
var _cl_age := PackedFloat32Array()       # below 0: not come on
var _cl_seen := PackedFloat32Array()
var _cl_left := 1.0
var _cl_out := 0.0
var _nd_on := false                       # the wall next door is open
var _nd_frame: MeshInstance3D
var _nd_p := 0.0                          # how far it has gone, 0..1
var _nd_light := 0.0
var _nd_wall: MeshInstance3D              # the wall itself, for when the hall is not drawn
var _nd_floor: MeshInstance3D
var _nd_floor_mat: ShaderMaterial
var _nd_back: MeshInstance3D
var _nd_back_mat: ShaderMaterial
var _nd_rest: MeshInstance3D              # where its light used to rest
var _nd_rest_mat: ShaderMaterial
var _lp_cam: Camera3D                     # the last picture
var _lp_t := -1.0
var _lp_times := Vector3(8, 4, 10)
var _lp_mat: ShaderMaterial
var _lp_red_mat: ShaderMaterial
var _lp_root: Node3D
var _lp_reds: MeshInstance3D
var _lp_next: MeshInstance3D
var _lp_from := Transform3D.IDENTITY
var _os_on := false                       # outside
var _os_root: Node3D
var _os_mm: MultiMesh
var _os_mat: ShaderMaterial
var _os_n := 0
var _os_total := 0
var _os_born := PackedFloat32Array()
var _os_aged := 0
var _os_acc := 0.0
var _os_view := Quaternion.IDENTITY
var _os_step := Vector3.ZERO
var _os_depth: MeshInstance3D
var _os_depth_mat: ShaderMaterial
var _os_back: Node3D
var _os_back_on := false
var _os_alive := false
var _os_room_mats: Array[ShaderMaterial] = []
var _os_next: MeshInstance3D
var _os_next_mat: ShaderMaterial
var _os_mine: MeshInstance3D
var _os_mine_mat: ShaderMaterial
var _os_col: Column
var _os_shut_t := -1.0
var _os_shut_for := 9.0
var _os_blink := -10.0
var _os_mask := 0
var _left: Array[Remain] = []             # yours, wherever you were shut off. Nothing clears these but clear_left_remains
var _left_shown := 0.0
var _shut_t := -1.0                       # you, being shut off. Below 0: not
var _shut_for := 3.0
var _shut_mat: ShaderMaterial
var _shut: ColorRect
var _uf_on := false                       # your hidden lights keep to your feet
var _uf_at := Vector3.ZERO
var _uf_shown := 0.0
var _uf_ahead := Vector3.FORWARD
var _search_bars: Array[SearchBar] = []
var _search_fastest: Array[float] = []
var _search_t := -1.0                     # below 0: nobody is looking
var _search_for := 0.0
var _search_shown := 0.0
var _search_fade := 0.4
var _search_touch := 0.0
var _search_mat: ShaderMaterial
var _search_plane: MeshInstance3D
var _search_mine_mat: ShaderMaterial
var _search_mine: MeshInstance3D
var _search_beyond: Array[MeshInstance3D] = []     # the same on the far side of each bar
var _search_rise: Array[ShaderMaterial] = []    # below and above the floor, bar by bar
var _search_rises: Array[MeshInstance3D] = []
var _sn_t := -1.0                         # the same next door
var _sn_for := 0.0
var _sn_mat: ShaderMaterial
var _sn_plane: MeshInstance3D
var _sn_rise: ShaderMaterial
var _sn_sheets: MeshInstance3D
var _next_under_nodes: Array[MeshInstance3D] = []
var _next_under_home: Array[Vector3] = []
var _nb_end := -1.0                        # seconds into it; below 0 = not now
var _nb_front := 1000.0                    # dark above this
var _nb_shaft: MeshInstance3D
var _nb_shaft_mat: ShaderMaterial
var _next_unders: Array[ShaderMaterial] = []
var _hung: Array[Hung] = []
var _shed_mesh: ArrayMesh
var _rings: Array[Array] = []               # [node, material, age 0..1]
var _hung_leave := 0.0                     # seconds left to go in; 0 = staying
var _hung_leave_for := 0.4
var _labs_on := false
var _labs := 0.0
var _lab_one: Label3D
var _lab_two: Label3D
var _known := false                        # it has spoken, or played: from then on it has its own colour
var _known_shown := 0.0
var _nb_new := false                       # somebody else is in there now: it never has that colour
var _say_t := -1.0                         # seconds into what it is saying; below 0 = nothing
var _say_for := 1.2
var _say_seed := 0.0
var _say_mat: ShaderMaterial
var _say_floor: MeshInstance3D
var _trade_on := false
var _trade_shown := 0.0
var _trade: Node3D
var _spot_from := Vector3.ZERO             # where it left you
var _spot_for := 1.0
var _spot_at := Vector3.ZERO
var _spot_floor: MeshInstance3D
var _spot_mat: ShaderMaterial
var _spot_walls: Array[MeshInstance3D] = []
var _spot_wall_mats: Array[ShaderMaterial] = []
var _nw_level := 0.0                       # them, on next door
var _nw_to := 0.0
var _nw_rate := 0.0
var _nw_mat: ShaderMaterial
var _nw_wash: ShaderMaterial
var _panes_mat: ShaderMaterial
var _nb_sign: Label3D
var _nb_sign_text := ""
var _nb_values := PackedStringArray()
var _nb_labels: Array[Label3D] = []
var _nb_peds: Array[ShaderMaterial] = []
var _nb_task := 0.0                        # how much of its question is up
var _nb_puddle: MeshInstance3D
var _nb_puddle_mat: ShaderMaterial
var _nb_flutter := false
var _help: Wisp
var _help_index := -1
var _help_t := 0.0
var _help_for := 2.6
var _help_out := 0.0                       # seconds to go out in; 0 = it is staying
var _help_light := 0.0
var _help_landed := false
var _help_ripple := 9.0
var _help_ripple_node: MeshInstance3D
var _help_ripple_mat: ShaderMaterial
var _sent: Wisp
var _sent_index := -1                      # going to, or resting under
var _sent_t := 0.0
var _sent_for := 1.2
var _sent_from := Vector3.ZERO
var _give := 0.0
var _give_shown := 0.0
var _give_index := -1
var _give_mat: ShaderMaterial
var _give_node: MeshInstance3D
var _give_ball: MeshInstance3D
var _give_ball_mat: ShaderMaterial
var _give_puddle: MeshInstance3D
var _give_puddle_mat: ShaderMaterial

var _next_door: Node3D
var _next_light: Node3D
var _next_mats: Array[ShaderMaterial] = []  # light, its wires, the wash on the hall floor
var _next_on := false
var _next_shown := 0.0
var _next_blinks := PackedFloat32Array()   # on _clock
var _under_hot: UnderLight
var _under_hot_for := 0.0
var _under_dim := 1.0                      # the others shrink back while one is taken
var _name_basis := Basis.IDENTITY          # how you looked in the last frame
var _name_turn := Vector3.ZERO             # and how fast you are turning
var _name_off: Array[Rect2] = []           # what is written on the screen: no name under it
var _name_off_age := PackedFloat32Array()  # how long each of them has been there

var _thought_mm: MultiMesh
var _thought_mat: ShaderMaterial
var _thoughts: Array[Vector3] = []
var _thought_born := PackedFloat32Array()
var _thought_end := PackedFloat32Array()   # on _clock; 0 = staying
var _thoughts_going := 0                   # how many of the oldest are on their way out
var _thoughts_done_at := 0.0

var _sky: MeshInstance3D
var _sky_mat: ShaderMaterial
var _sky_on := false
var _sky_opacity := 0.0
var _sky_clock := 0.0

var _beyond: Node3D
var _beyond_rooms: MultiMesh
var _beyond_lights: MeshInstance3D
var _beyond_mats: Array[ShaderMaterial] = []
var _beyond_t := -1.0                      # seconds into the glimpse; below 0 = none
var _beyond_len := 0.0

var _more: Node3D                          # what the second half adds: world_more.gd
var _out_z := OUT_Z                        # where the black begins now
var _hole := Vector2.ZERO                  # what is missing from the far wall: half as wide, as high
var _fw := 0.0                             # the far wall: how far it has slid open
var _fw_from := 0.0
var _fw_to := 0.0
var _fw_t := 1.0
var _fw_for := 1.0
var _fw_frame: MeshInstance3D
var _fw_frame_mat: ShaderMaterial
var _way_on := false                       # and you may go out through it
var _way := 0.0
var _way_rate := 0.5
var _square_only := false
var _night_rate := 1.0 / 1.6
var _nb_still := false                     # next door: it does not so much as breathe
var _nb_white := false                     # it is one of the others, or is just being made one
var _nb_edge_t := -1.0                     # seconds into that; below 0 = nothing is changing
var _nb_edge_for := 1.0
var _nb_two: MeshInstance3D                # its light, while it is two colours
var _nb_two_mat: ShaderMaterial
var _its_was := Color.BLACK
var _nb_mid := false                       # in the exact middle of its room, or going there
var _nb_mid_t := 0.0
var _nb_mid_for := 1.0
var _nb_mid_from := Vector3.ZERO
var _nb_lies_on := false                   # on the floor, against the wall
var _nb_lies := 0.0
var _nb_lies_rate := 1.0
var _nb_lies_from := Vector3.ZERO
var _nb_lies_at := Vector3.ZERO
var _nb_left := false                      # it has come through. It is not in there any more
var _nf_stays := false                     # it came up, and stays up
var _nf_up := 0.0
var _nr_dark_on := false                   # its room
var _nr_dark := 0.0
var _catch_how := ""                       # "", "far", "exact", "back", "out"
var _catch_white := false
var _catch_part := Vector2(0.5, 0.64)      # of a throw: when it stops, when it turns round
var _catch_star: MeshInstance3D            # it, from very far away
var _catch_star_mat: ShaderMaterial
var _spot_wide := GAZE_ON
var _wall_spot := Vector3(-HALL_X, 0, -61.6)
var _white_dot: ColorRect                  # what rolls on through the white of morning
var _white_dot_mat: ShaderMaterial
var _ped_looked := false                   # each is readable once it has been looked at
var _ped_each := PackedFloat32Array([0, 0, 0, 0])
var _un_on := true                         # the words beside your hidden lights
var _un := 1.0
var _ur := ""                              # they lie in a row: "", "wall", "ahead"
var _ur_t := 0.0
var _ur_for := 1.5
var _ur_from := Vector3.ZERO
var _uo_t := -1.0                          # they are going out
var _uo_each := 0.5
var _said_shown := true
var _area_snap := false                    # after a cut the square is as it should be, at once
var _os_where := "all"
var _os_ahead := Vector3.FORWARD
var _words_where := "wall"

var _hall: Wire                            # the hall on its own, for the corridor that follows
var _trail: MeshInstance3D
var _dust: MeshInstance3D
var _trail_mats: Array[ShaderMaterial] = []
var _follow := false
var _presence := PackedFloat32Array()
var _visited := PackedFloat32Array()


func _ready() -> void:
	_screen_blend = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New", "monospace"])
	_font.generate_mipmaps = true
	_serif = SystemFont.new()
	_serif.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
	_serif.generate_mipmaps = true
	_serif.fallbacks = [_font]
	_build_environment()
	_wake = _make_wire(_wake_segs())
	_path = _make_wire(_corridor_segs() + _hall_segs())
	_build_trail()
	_build_gaze()
	_build_floor()
	for i in REMAIN_POS.size():
		_remains.append(_make_remain(i))
	_build_place()
	_build_marker()
	_build_sign()
	_build_pedestals()
	_build_door()
	_build_thoughts()
	_build_sky()
	_build_beyond()
	_build_watch()
	_build_solid()
	_build_living()
	_build_the_gaze()
	_build_next_door()
	_build_area()
	_build_terminal()
	_build_trade()
	_build_night()
	_build_search()
	_build_chapter_four()
	_build_chapter_five()
	_cam = CameraRoom.new()
	_cam.font = _font
	add_child(_cam)
	_more = More.new()
	add_child(_more)
	_more.build(self)
	reset()


func _process(dt: float) -> void:
	_clock += dt
	_wake.update(dt)
	_path.update(dt)
	_hall.update(dt)
	_update_glitch()

	_gaze_opacity = move_toward(_gaze_opacity, _gaze_opacity_to, dt * 0.4)
	_gaze_mat.set_shader_parameter("opacity", minf(1.0, _gaze_opacity * lerpf(1.0, _clarity, 0.7)))
	_age_gaze()
	_gaze_door = move_toward(_gaze_door, 0.0 if _path_open else 1.0, dt * 0.7)
	_gaze_mat.set_shader_parameter("doorway", _gaze_door)

	_fade_floor(_floor, _floor_on, dt)
	_fade_floor(_path_floor, _floor_on and _path_open and not (_fin_on and _fin_p < 0.3), dt)
	if _marker.visible:
		_set_marker_light(0.85 + 0.2 * sin(_clock * 2.2))
	_update_sign(dt)
	_update_pedestals(dt)
	_update_door(dt)
	_update_offer(dt)
	_update_hung(dt)
	_update_rings(dt)
	_update_thoughts()
	_update_sky(dt)
	_update_beyond(dt)
	_update_surfacing(dt)
	_update_watch(dt)
	_night = move_toward(_night, 1.0 if _night_on else 0.0, dt * _night_rate)
	_update_nb_end(dt)
	_update_next_door(dt)
	_update_the_gaze(dt)
	_update_trade(dt)
	_update_catch(dt)
	_update_sweep(dt)
	_update_gifts(dt)
	_update_review(dt)
	_white_now = move_toward(_white_now, 0.0, dt / 1.3)
	_white.visible = _white_now > 0.0
	_white.color.a = _white_now * _white_now
	_update_white_dot()
	_run_search(dt)
	_update_search_next(dt)
	_update_outside(dt)
	_update_red(dt)
	_update_self(dt)
	_update_finale(dt)
	_update_area(dt)
	_update_terminal(dt)
	_more.tick(dt)
	_update_living(dt)
	_update_left(dt)
	_update_shut(dt)
	_update_typing()

	if not _has_camera():
		_has_last_view = false
		return
	var eye := camera.global_position
	var fwd := -camera.global_basis.z.normalized()
	_update_gaze(dt, eye, fwd)
	for i in _remains.size():
		_update_remain(i, dt, eye, fwd)
	_update_place(dt, eye)
	_update_under(dt, eye)
	_update_rising(dt, eye, fwd)
	_update_trail(dt, eye, fwd)


# ---------- public ----------

func reset(keep_under: bool = false) -> void:
	names_keep_off([])
	gaze_on = false
	remains_on = false
	_path_open = false
	set_glitch(0.0)
	set_fog(1.0, 0.0)
	set_clarity(1.0, 0.0)
	_wake.hide()
	_path.hide()
	_hall.hide()
	_set_follow(false)

	_thoughts.clear()
	_thought_born.clear()
	_thought_end.clear()
	_thoughts_going = 0
	_thought_mm.visible_instance_count = 0
	_beyond_t = -1.0
	_beyond.visible = false
	if not keep_under:
		_sky_on = false
		_sky_opacity = 0.0

	_gaze_seen.clear()
	_gaze_born.clear()
	_gaze_in_door.clear()
	_gaze_settled = 0
	_gaze_mm.visible_instance_count = 0
	_gaze_dup = 0
	_gaze_acc = 0.0
	_gaze_trickle = 0.0
	_gaze_opacity = 1.0
	_gaze_opacity_to = 1.0
	_gaze_door = 1.0

	_floor_on = false
	_fade_floor(_floor, false, 0.0)
	_fade_floor(_path_floor, false, 0.0)

	for i in TWELVE:
		_remains[i].closer_to = 0.0
		_stand_closer(i, 0.0)
	for r in _remains:
		r.attention = 0.0
		r.seen_sent = false
		r.read_sent = false
		r.core.rotation.y = r.home_yaw
		r.label.rewind()
		_apply_attention(r)
	_occupied = false
	_move_place(PLACE_POS)
	_place_sent = false
	_place_label.rewind()
	_place_ring.visible = false
	_place_mat.set_shader_parameter("opacity", 0.0)

	set_marker(false)

	_sign_on = false
	_sign_p = 0.0
	_sign_opacity = 0.0
	_ped_on = false
	_ped_rise = 0.0
	_ped_legible = false
	_ped_settle = 0.0
	_ped_hot = -1
	_door_on = false
	_door_open = 0.0
	door_glow(0.3, 0.0)
	_update_sign(0.0)
	_update_pedestals(0.0)
	_update_door(0.0)

	_clear_offer()
	_clear_hung()
	_clear_rings()
	_clear_search()
	_clear_more()
	set_night(false)
	_night = 0.0
	_catch_now = ""
	_next_hurt = 0.0
	_known = false
	_known_shown = 0.0
	neighbour_new(false)
	_sweep_on = false
	_clear_gift()
	_come_word = ""
	if _come_label:
		_come_label.queue_free()
		_come_label = null
	set_review(false)
	_rev_rise = 0.0
	_white_now = 0.0
	_nb_dead = false
	_nb_end = -1.0
	_nb_front = 1000.0
	_nb_shaft.visible = false
	set_lab_names(false)
	_labs = 0.0
	_say_t = -1.0
	for u in _rising:
		_free_under(u)
	_rising.clear()
	for f in _surfacing:
		_free_surfacing(f)
	_surfacing.clear()
	set_watch(0.0, 0.0)
	set_living(false)
	gaze("away", 0.0)
	_more.clear()
	set_neighbour(false)
	set_trade(false)
	_nf_t = -1.0
	_nf = 0.0
	_nf_spent = false
	_trade_shown = 0.0
	_update_trade(0.0)
	set_work_area(false)
	_area_shown = 0.0
	_area_clear = 0.0
	_update_area(0.0)
	set_terminal(false)
	_update_terminal(0.0)
	_next_shown = 0.0
	_update_next_door(0.0)
	_update_the_gaze(0.0)
	_update_catch(0.0)
	_update_sweep(0.0)
	_update_gifts(0.0)
	_update_review(0.0)
	_white.visible = false
	shut_down_self(0.0)
	_light_from = NEXT_MIDDLE
	_came_on = false
	_update_living(0.0)
	_cam.cut_now()
	_desks.cut_now()
	_ml_on = false
	_leave_self()
	_me_root.visible = false
	_me_pool.visible = false
	_update_self(0.0)
	_out_auto = false
	_out_ask(0.0, 0.0)
	next_count("")
	_red_now = ""
	_update_red(0.0)
	_clear_finale()
	visible = true
	_update_typing()
	_under_hot = null
	if not keep_under:
		for u in _under:
			_free_under(u)
		_under.clear()


func first_light() -> void:
	_add_gaze_point(Vector3i(0, 2, -5))


func fill_gaze() -> void:
	var guard := 0
	while _gaze_seen.size() < 120 and guard < 2000:
		guard += 1
		_cast_gaze(Vector3(0, EYE, 0), randf() * TAU, randf_range(-1.0, 1.0))
	_gaze_dup = 0


## How many you have looked into being, in the first minute or the one like it.
func get_gaze_count() -> int:
	return _more.first_seen.size() if _more.first_on else _gaze_seen.size()


func reveal_wake(seconds: float) -> void:
	_wake.reveal(seconds)
	gaze_on = false
	_gaze_opacity_to = 0.6
	if seconds <= 0.0:
		_gaze_opacity = 0.6


func show_floor() -> void:
	_floor_on = true
	_sky_on = true


func reveal_path(seconds: float, follow: bool = false) -> void:
	_set_follow(follow)
	_path.reveal(seconds)         # when following, it only keeps the time
	_path_open = true
	if seconds <= 0.0:
		_gaze_door = 0.0


func set_remain_label(index: int, lines: PackedStringArray) -> void:
	if index >= 0 and index < _remains.size():
		_remains[index].label.set_lines(lines)


func set_place_label(lines: PackedStringArray) -> void:
	_place_label.set_lines(lines)


func remain_position(index: int) -> Vector3:
	index = clampi(index, 0, REMAIN_POS.size() - 1)
	return _remains[index].pos if index < TWELVE and index < _remains.size() else REMAIN_POS[index]


## 9, 10 and 11 stand half a step nearer the middle of the corridor. Each is back in its
## own place once you are past it. None of them is ever seen to move.
func remains_closer(on: bool) -> void:
	for i in TWELVE:
		_remains[i].closer_to = CLOSER if on else 0.0
		_update_closer(i)


func set_marker(on: bool, x: float = 0.0, z: float = -58.0) -> void:
	_marker.visible = on
	_marker.position = Vector3(x, 0, z)


func near_marker() -> bool:
	if not _marker.visible or not _has_camera():
		return false
	return _flat_distance(camera.global_position, _marker.position) < 1.9


func walkable(x: float, z: float) -> bool:
	if _os_on:
		return _more.near_walkable(x, z)
	if _square_only and _in_square() and not WORK_AREA.has_point(Vector2(x, z)):
		return false
	if absf(x) <= 4.6 and absf(z) <= 4.6:
		return true
	if not _path_open:
		return false
	if _on_path(x, z, 0.4, 0.25):
		return not _living or _in_front_of_living(x, z)
	if absf(x) <= 10.6 and z >= -68.6 and z <= -47.4:
		return true
	if _nd_on or _has_camera() and camera.global_position.x < -11.0:
		if x < -10.0 and x > -13.2 and z > ND_Z0 + 0.4 and z < ND_Z1 - 0.4:
			return true
		if x > -20.1 and x < -12.9 and z > -67.6 and z < -60.4:
			return true
	if absf(x) <= 1.7 and z < -68.0 and z > _out_z - 12.0:
		if not _more.way_open(z):
			return false
		return _out >= 0.5 or _way_on and _fw >= 0.5 or _has_camera() and camera.global_position.z < HALL_Z0 + 0.4
	# the door; it also stays walkable around you if it goes out while you are in it
	if _in_door_zone(x, z):
		return _door_on or (_has_camera() and camera.global_position.x > 10.6 \
			and _in_door_zone(camera.global_position.x, camera.global_position.z))
	return false


## On the floor of the corridor, this far in from its walls (where wide, where narrow).
func _on_path(x: float, z: float, wide: float, tight: float) -> bool:
	var n := NARROW - tight
	if z <= -5.0 + wide + 0.1 and z >= NARROW_FROM:
		return absf(x) <= 2.0 - wide
	if z < NARROW_FROM and z >= NARROW_AT:
		var k := (NARROW_FROM - z) / (NARROW_FROM - NARROW_AT)
		return absf(x) <= lerpf(2.0 - wide, n, k)
	if absf(x) <= n and z >= PATH[1].z - n and z <= NARROW_AT:
		return true
	if absf(z - PATH[1].z) <= n and x >= -n and x <= PATH[2].x + n:
		return true
	if absf(x - PATH[2].x) <= n and z >= PATH[3].z - n and z <= PATH[2].z + n:
		return true
	if absf(z - PATH[3].z) <= n and x >= 1.0 and x <= PATH[3].x + n:
		return true
	return absf(x) <= 2.0 - wide and z <= ANTE_Z - wide and z >= CORRIDOR_END - 0.6


## 12 fills the passage. If you are somehow past it already, you are not walled in.
func _in_front_of_living(x: float, z: float) -> bool:
	var limit := LIVING_POS.x - 0.85
	if _has_camera():
		var eye := camera.global_position
		if _path_at(eye) > _path_at(LIVING_POS) - 0.8:
			return true
	return z > PATH[1].z + NARROW or x < limit and z > PATH[1].z - NARROW


## How far along PATH the nearest point of it is.
func _path_at(at: Vector3) -> float:
	var best := INF
	var out := 0.0
	var gone := 0.0
	for i in PATH.size() - 1:
		var a := PATH[i]
		var d := PATH[i + 1] - a
		var k := clampf((at - a).dot(d) / d.length_squared(), 0.0, 1.0)
		var off := _flat_distance(at, a + d * k)
		if off < best - 0.001:
			best = off
			out = gone + d.length() * k
		gone += d.length()
	return out


func _path_point(s: float) -> Vector3:
	for i in PATH.size() - 1:
		var n := PATH[i].distance_to(PATH[i + 1])
		if s <= n:
			return PATH[i].lerp(PATH[i + 1], s / n)
		s -= n
	return PATH[-1]


## Nothing solid between two spots on the floor. You can see through every wall here,
## so what is round a corner has to be held back until you could really see it.
func _clear_between(a: Vector3, b: Vector3) -> bool:
	var n := ceili(_flat_distance(a, b) / 0.35)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		if not (_on_path(p.x, p.z, 0.0, 0.0) or absf(p.x) <= 5.0 and absf(p.z) <= 5.0 \
				or absf(p.x) <= HALL_X and p.z >= HALL_Z0 and p.z <= HALL_Z1):
			return false
	return true


func _in_door_zone(x: float, z: float) -> bool:
	return x >= 10.5 and x <= 12.5 and absf(z - DOOR_POS.z) <= 0.65


func obstacles() -> Array:
	var out := []
	if _os_on:
		return out
	for i in _remains.size():
		if _remains[i].attention > 0.0:
			# in the narrow part you can only just get by
			out.append(Vector3(_remains[i].pos.x, _remains[i].pos.z, 0.75 if i < TWELVE else 0.4))
	for r in _left:
		out.append(Vector3(r.pos.x, r.pos.z, 0.45))      # room to get by: it may be in the way
	if _living:
		out.append(Vector3(LIVING_POS.x, LIVING_POS.z, 0.75))
	if _term_on or _more.sheet_on:
		out.append(Vector3(TERMINAL_POS.x, TERMINAL_POS.z, 0.6))
	if _more.answers_on:
		for at: Vector3 in More.ANSWER_AT:
			out.append(Vector3(at.x, at.z, 0.6))
	if _ped_on or _rev_on:
		for x in (REV_X if _rev_on else PED_X):
			out.append(Vector3(x, PED_Z, 0.6))
	return out


## yellow: it is next door's, among yours. If a word you were holding is that word and has
## just gone under, or is going, it is that light, and there is only ever one.
func add_under_light(word: String, yellow: bool = false) -> void:
	if yellow:
		for h in _hung:
			if h.sink >= 0.0 and h.sink < h.sink_for and h.word.to_lower() == word.to_lower():
				h.yellow = true
				return
		for u in _under:
			if u.word.to_lower() == word.to_lower():
				_make_yellow(u)
				return
	var at := Vector3(0, 1.2, -1.4)
	if _has_camera():
		var yaw := _yaw_of(-camera.global_basis.z)
		at = camera.global_position + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.4
		at.y = camera.global_position.y - 0.35
	var made := _spawn_under(word, at)
	if yellow:
		_make_yellow(made)


func _make_yellow(u: UnderLight) -> void:
	u.yellow = true
	u.concept = true
	u.tint = COL_NEXT


func _spawn_under(word: String, at: Vector3) -> UnderLight:
	var u := UnderLight.new()
	u.word = word
	u.start_y = at.y
	u.root = Node3D.new()
	u.root.position = at
	add_child(u.root)

	u.mat = _material("glow", GLOW_SHADER, COL_WIRE)
	u.mat.set_shader_parameter("opacity", 0.0)
	u.mat.render_priority = LAYER_LIGHT
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	u.quad = _mesh_node(quad, u.mat, u.root)

	u.label = Label3D.new()
	u.label.font = _font
	u.label.font_size = 48
	u.label.pixel_size = 0.0016
	u.label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	u.label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	u.label.outline_size = 0
	u.label.text = word.to_lower()
	u.label.offset = Vector2(0, -78)
	u.label.modulate = Color(COL_WIRE, 0.0)
	u.label.render_priority = LAYER_LIGHT
	u.root.add_child(u.label)
	_under.append(u)
	return u


func _free_under(u: UnderLight) -> void:
	u.root.queue_free()
	if u.ripple:
		u.ripple.queue_free()
		u.ripple = null


func path_points() -> PackedVector3Array:
	return PackedVector3Array(PATH)


func set_living(on: bool) -> void:
	_living = on
	_living_end = -1.0
	_living_died = false
	_living_near_sent = false
	_living_turned = -1.0
	_living_yaw = PI * 0.5             # facing on down the corridor, away from you
	_living_body_yaw = PI * 0.5
	_living_stir = 0.0
	_living_shown = 0.0
	_living_root.position = LIVING_POS
	var r := _remains[TWELVE]
	r.attention = 0.0
	r.seen_sent = false
	r.read_sent = false
	r.label.rewind()
	r.root.position = r.pos
	_apply_attention(r)


func living_position() -> Vector3:
	return LIVING_POS


func living_turn(seconds: float = 1.6) -> void:
	if not _living or _living_end >= 0.0:
		return
	_living_turn_for = maxf(seconds, 0.05)
	_living_turn_from = _living_yaw
	_living_turned = 0.0
	while _living and _living_end < 0.0 and _living_turned < _living_turn_for:
		await get_tree().process_frame


func living_speak(seconds: float = 1.2) -> void:
	_living_stir = maxf(seconds, 0.0)


## Everything about it stops in the same frame. No remain_seen or remain_read comes
## from this: the caller is already here, and gets it back when the label is out.
func living_end(lines: PackedStringArray, seconds: float = 4.0) -> void:
	if not _living or _living_end >= 0.0:
		return
	_living_end = 0.0
	_living_end_for = maxf(seconds, 0.5)
	_living_stir = 0.0
	var r := _remains[TWELVE]
	r.label.set_lines(lines)
	while _living_end >= 0.0:
		await get_tree().process_frame


func place_position() -> Vector3:
	return _place_pos


func near_place() -> bool:
	return _path_open and _has_camera() and _flat_distance(camera.global_position, _place_pos) < 0.7


func gaze(state: String, seconds: float = 1.0) -> void:
	var you := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	var out_there := _spot_on > 0.0 and not _gaze_state in ["on", "both"]
	if _trade_on and state == "leaving":
		_spot_from = you
	elif state == "hunting":
		# from wherever it is. Out of nowhere, it is the far end of the hall
		_hunt_from = _spot_at
		if _ml_on:
			_hunt_from = _ml_at         # the one in the picture
		elif not out_there:
			_hunt_from = Vector3(-4, 0, -49)
			for far: Vector3 in [Vector3(5, 0, -49), Vector3(0, 0, -67)]:
				if _flat_distance(far, you) > _flat_distance(_hunt_from, you) + 4.0:
					_hunt_from = far
	elif state == "turned":
		_spot_from = _spot_at if out_there else you
	elif state == "returning" and _gaze_state != "waiting":
		_from_wall = _trade_on or _gaze_state == "turned" or _nw_level > 0.0
	var waited := _gaze_state == "waiting"
	if state == "waiting":
		if _gaze_state == "returning":
			_light_from = _spot_at
			_wait_speed = maxf((_flat_distance(_spot_at, you) - GAZE_ON) / maxf(_gaze_left, 0.05), 0.2)
			_wait_t = 0.0
			_wait_round = 0.0
			_wait_for = maxf(seconds, 0.1)
			_gaze_state = "waiting"
		elif waited:
			_wait_for = _wait_t + maxf(seconds, 0.1)
		return
	_ml_on = false
	_came_on = waited and state == "returning"
	if state == "returning" and not waited:
		_light_from = NEXT_MIDDLE
	var was_both := _gaze_state == "both"
	if state == "leaving" and was_both:
		_spot_from = you                # yours goes over to join theirs
	elif was_both and state != "both":
		_nw_to = 0.0
		_nw_rate = 4.0
	_spot_wide = GAZE_ON
	_gaze_state = state if state in ["returning", "on", "both", "hunting", "turned"] or state == "leaving" and (_trade_on or was_both) else "away"
	match _gaze_state:
		"returning":
			_gaze_left = maxf(seconds, 0.05)
			_gaze_fade = 0.25
			_spot_for = _gaze_left
			_gaze_far = GAZE_ON + minf(_gaze_left * GAZE_SPEED, GAZE_FAR)
		"leaving", "hunting", "turned":
			_gaze_left = maxf(seconds, 0.05)
			_spot_for = _gaze_left
		"both":
			_gaze_left = 0.0
			_gaze_far = GAZE_ON
			_nw_level = 1.0
			_nw_to = 1.0
			if not was_both:
				_white_now = 1.0
				_white.visible = true          # in this frame, also when this one has been worked out already
				_white.color.a = 1.0
				_update_white_dot.call_deferred()
		"on":
			_gaze_left = 0.0
			_gaze_far = GAZE_ON
		_:
			_gaze_fade = clampf(seconds, 0.0, 2.0) * 0.6 if state == "leaving" else maxf(seconds, 0.0) * 0.6
			if seconds <= 0.0:
				_gaze_amount = 0.0
				_gaze_pinned = 0.0


func set_neighbour(on: bool) -> void:
	_next_on = on
	if not on:
		_next_blinks.clear()


func neighbour_blink(times: int = 1) -> void:
	if _nb_dead:
		return
	# it waits a moment first, as if making sure
	for i in times:
		_next_blinks.append(_clock + 0.35 + 0.55 * i)


func neighbour_position() -> Vector3:
	return _next_light.position


func set_trade(on: bool) -> void:
	_trade_on = on
	if on:
		return
	if _gaze_state == "leaving":
		_gaze_state = "away"
		_gaze_amount = 0.0
	_from_wall = false
	_nw_level = 0.0
	_nw_to = 0.0
	_nb_values.clear()
	_nb_sign_text = ""
	_nb_task = 0.0
	_nb_flutter = false
	_help_index = -1
	_help_light = 0.0
	_help_ripple = 9.0
	_sent_index = -1
	_give = 0.0
	_give_shown = 0.0
	_give_index = -1


func neighbour_task(sign: String, values: PackedStringArray) -> void:
	if not _trade_on:
		return
	_nb_task = 0.0
	_sent_index = -1
	_give = 0.0
	_nb_sign_text = sign
	_nb_values = values.duplicate() if sign != "" else PackedStringArray()
	_nb_sign.text = sign
	_fit(_nb_sign, 0.0075, 7.0)
	for i in 4:
		_nb_labels[i].text = _nb_values[i] if i < _nb_values.size() else ""
		_fit(_nb_labels[i], 0.0062, 1.65)


func _fit(l: Label3D, pixel: float, wide: float) -> void:
	l.pixel_size = minf(pixel, wide / maxf(1.0, _font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x))


func neighbour_watch(level: float, seconds: float = 0.6) -> void:
	# without trading, only once it has been turned that way
	if not _trade_on and _gaze_state != "turned" and _nw_level <= 0.0 and _nw_to <= 0.0:
		return
	_nw_to = clampf(level, 0.0, 1.0)
	_nw_rate = absf(_nw_to - _nw_level) / maxf(seconds, 0.001)


## As bright as something that small can be. Afterwards it is dimmer than it was, and
## stays that way until reset().
## stays: brighter than it has ever been, and it does not go down again.
func neighbour_flare(seconds: float = 1.6, stays: bool = false) -> void:
	if _nb_dead or not _next_on and not _trade_on:
		return
	_nf_t = 0.0
	_nf_for = maxf(seconds, 0.3)
	_nf_spent = not stays
	_nf_stays = stays
	_known = _known or stays


## Its light answers every line it says. If they are in there, only the light moves.
func neighbour_speak(seconds: float = 1.2) -> void:
	if _nb_dead or not _next_on and not _trade_on:
		return
	_say_t = 0.0
	_known = true
	_say_for = maxf(seconds, 0.3)
	_say_seed = fposmod(_say_seed + 1.9, TAU)


## Not the one you knew. It is white, whatever it says or does, and so is all it lights.
func neighbour_new(on: bool = true) -> void:
	_nb_new = on
	_recolor()


## Its colour, as it is now. While that is changing it is still the old one, on the floor.
func _its() -> Color:
	return COL_INK if _nb_new or _nb_white == (_nb_edge_t < 0.0) else COL_NEXT


func _recolor() -> void:
	var color := _its()
	if color == _its_was:
		return
	_its_was = color
	for m: ShaderMaterial in [_say_mat, _panes_mat, _nb_puddle_mat, _help_ripple_mat, _nf_wall_mat, _nf_glow_mat] + _help.mats:
		m.set_shader_parameter("color", color)
	_thrown_mat.set_shader_parameter("warm_color", color)


## seconds 0: it is night, or day, in this frame.
func set_night(on: bool, seconds: float = 1.6) -> void:
	_night_on = on
	_night_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_night = 1.0 if on else 0.0
		if not _more.answers_on:
			_more.answers_rise = 0.0
		_now()


## Its light, rolled to you under the glass. It goes too far: 1.4 m, and 3.5 m more for
## every second over 2.4, so a throw that goes much too far is simply a longer one.
## how: "far", three to four metres too far. "exact": white, straight, one speed, and it stops
## dead. "back": white and too far, and it turns yellow while it hurries back.
func catch_roll(to: Vector3, seconds: float = 2.4, how: String = "") -> void:
	if _nb_dead or not _next_on and not _trade_on:
		return
	_catch_now = "roll"
	_catch_how = how
	_catch_white = how == "exact"
	_known = true
	_catch_t = 0.0
	_catch_for = maxf(seconds, 0.4)
	_catch_to = Vector3(clampf(to.x, -10.0, 9.4), CATCH_Y, clampf(to.z, -68.0, -48.5))
	_catch_from = Vector3(-11.8, CATCH_Y, clampf(lerpf(_next_light.position.z, _catch_to.z, 0.3), -67.0, -61.0))
	var too_far := 1.4 + 3.5 * maxf(0.0, seconds - 2.4)
	_catch_part = Vector2(0.5, 0.64)
	if how in ["far", "back"]:
		too_far = 3.5
	if how == "back":
		_catch_part = Vector2(0.38, 0.64)
	var way := (_catch_to - _catch_from).normalized()
	if how in ["far", "back"]:
		# if there is no room for it on the far side, it goes past you up the hall instead
		var past := _catch_to + way * too_far
		if past.x > 10.4 or past.z > -47.8 or past.z < -68.4:
			way = (way + Vector3(0, 0, -1.2 if _catch_to.z > -60.0 else 1.2)).normalized()
	var past := _catch_to + way * too_far
	_catch_over = Vector3(clampf(past.x, -10.4, 10.4), CATCH_Y, clampf(past.z, -68.4, -47.8))
	_catch_at = _catch_from
	_catch_cover = 0.0
	_catch.jump(_catch_from)
	if seconds <= 0.0:
		_catch_rest(_catch_to, _catch_white)
		return
	while _catch_now == "roll" and is_inside_tree():
		await get_tree().process_frame


## It lies there, and nobody saw it come.
func catch_place(at: Vector3, white: bool = false) -> void:
	_catch_how = ""
	_known = true
	_catch_rest(Vector3(at.x, CATCH_Y, at.z), white)


func _catch_rest(at: Vector3, white: bool) -> void:
	_catch_now = "rest"
	_catch_white = white
	_catch_t = 0.0
	_catch_to = at
	_catch_at = at
	_catch_cover = 0.0
	_catch.jump(at)
	_now()


## From behind you, past you, up the hall and out, much too far, into the black. It hurries
## back and waits in the opening, where you can see it from anywhere in the hall. When you come
## it rolls on ahead of you, up the way, and waits again at the edge.
func catch_out(seconds: float = 5.0) -> void:
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	_known = true
	_catch_now = "out"
	_catch_how = "out"
	_catch_white = false
	_catch_t = 0.0
	_catch_for = maxf(seconds, 0.4)
	_catch_from = Vector3(clampf(eye.x - 1.6, -10.0, 9.4), CATCH_Y, minf(eye.z + 5.0, -47.8))
	_catch_to = IN_THE_OPENING
	_catch_over = Vector3(0, CATCH_Y, maxf(HALL_Z0 - 8.0, _out_z + 1.0))
	_catch_at = _catch_from
	_catch_cover = 0.0
	_catch.jump(_catch_from)
	if seconds <= 0.0:
		_catch_now = "door"
		_catch_at = _catch_to
		_catch.jump(_catch_to)
		_now()
		return
	while _catch_now == "out" and is_inside_tree():
		await get_tree().process_frame


## You are nearly there, so it goes on.
func _catch_ahead() -> void:
	_catch_now = "ahead"
	_catch_t = 0.0
	_catch_from = _catch_at
	_catch_to = Vector3(0, CATCH_Y, _out_z + 1.2)
	_catch_over = _catch_to + Vector3(0, 0, -1.9)
	_catch_for = clampf(_catch_from.distance_to(_catch_to) / 10.0, 2.4, 9.0)
	_ring_at(Vector3(_catch_at.x, 0, _catch_at.z), _its())


## Past you, then up the hall, and out through the opening. It never goes through you or a wall.
func _out_way_at(u: float) -> Vector3:
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	var beside := Vector3(_catch_from.x + 0.75, CATCH_Y, minf(eye.z, _catch_from.z - 1.0) - 0.4)
	if u < 0.2:
		var k := u / 0.2
		return _catch_from.lerp(beside, k * (0.55 + 0.45 * k))
	if u < 0.76:
		var k := (u - 0.2) / 0.56
		var f := 0.4 * k + 0.6 * smoothstep(0.0, 1.0, k)
		var through := Vector3(0, CATCH_Y, HALL_Z0 - 0.5)
		var bend := Vector3(0, CATCH_Y, HALL_Z0 + 2.5)
		var first := beside.distance_to(bend) * 0.9 + 2.0
		var all := first + through.distance_to(_catch_over)
		if f * all < first:
			return beside.bezier_interpolate(beside.lerp(bend, 0.667), through.lerp(bend, 0.667), through, f * all / first)
		return through.lerp(_catch_over, (f * all - first) / maxf(all - first, 0.01))
	if u < 0.86:
		return _catch_over
	return _catch_over.lerp(_catch_to, smoothstep(0.0, 1.0, (u - 0.86) / 0.13))


func catch_resting() -> bool:
	return _catch_now in ["rest", "door", "edge"]


func catch_position() -> Vector3:
	return Vector3(_catch_at.x, 0, _catch_at.z)


## Standing over it: close enough to send it back, and to hide it.
func near_catch() -> bool:
	if _catch_now == "edge" and _more.way_blocked and _has_camera():
		# you cannot get any nearer, so anywhere on the road beside it will do
		return absf(camera.global_position.z - _catch_at.z) < 0.9 and absf(camera.global_position.x) < 2.0
	return _catch_now in ["rest", "edge"] and _has_camera() and _flat_distance(camera.global_position, _catch_at) < 0.9


func catch_return(seconds: float = 1.4) -> void:
	if not _catch_now in ["rest", "roll", "out", "door", "ahead", "edge"]:
		return
	if seconds <= 0.0:
		_catch_now = ""
		_now()
		return
	_catch_now = "back"
	_catch_t = 0.0
	_catch_for = maxf(seconds, 0.2)
	_catch_from = _catch_at
	_ring_at(_catch_at, _its())
	while _catch_now == "back" and is_inside_tree():
		await get_tree().process_frame


func catch_burn() -> void:
	if not _catch_now in ["rest", "roll", "back"]:
		return
	_catch_now = "burn"
	_catch_t = 0.0
	_next_hurt = 5.0
	_ring_at(_catch_at, COL_FLAG)


func sweep(seconds: float = 9.0) -> void:
	_sweep_on = true
	_sweep_held = false
	_sweep_x = SWEEP_FROM
	_sweep_speed = (SWEEP_FROM - SWEEP_TO) / maxf(seconds, 0.5)


func sweep_on_player() -> bool:
	return _sweep_on and _has_camera() and absf(camera.global_position.x - _sweep_x) < SWEEP_HALF


## The same question about its light on your floor.
func sweep_on_catch() -> bool:
	return _sweep_on and _catch_now != "" and absf(_catch_at.x - _sweep_x) < SWEEP_HALF


func sweep_hold(on: bool) -> void:
	_sweep_held = on


## How long gaze("returning", ...) should take after gaze("waiting", ...), to come on as
## fast as it was coming before, wherever you have walked in the meantime.
func gaze_rest() -> float:
	if _gaze_state != "waiting" or not _from_wall:
		return maxf(_gaze_left, 0.3)
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	return maxf((_flat_distance(_light_from, eye) - GAZE_ON) / _wait_speed, 0.3)


## You are shut off. The light comes down on you, and then everything you can see goes
## out, from the top. It stays black until reset() or shut_down_self(0.0).
func shut_down_self(seconds: float = 3.0) -> void:
	_shut_t = 0.0 if seconds > 0.0 else -1.0
	_shut_for = maxf(seconds, 0.1)
	_update_shut(0.0)


## You, where they caught you, for the rest of the game.
func leave_remains(at: Vector3, lines: PackedStringArray, yaw: float = 0.0) -> void:
	var r := _make_remain(50 + _left.size(), _standing_room(at))
	r.home_yaw = yaw
	r.core.rotation.y = yaw
	r.attention = 1.0
	r.label.set_lines(lines)
	r.label.scale = Vector3.ONE * LEFT_LABEL
	r.label.start()
	r.label.tick(100.0)                # it was written while you were still there to hear it
	_left.append(r)
	r.label.position.y = _label_room(r)
	_show_left(r, _left_shown)


func clear_left_remains() -> void:
	for r in _left:
		r.root.queue_free()
		r.label.queue_free()
	_left.clear()


## As near to where it happened as somebody can stand without being on top of somebody
## else, on the place where you wake, or in the way of what you have to use.
func _standing_room(at: Vector3) -> Vector3:
	at.y = 0.0
	var best := at
	var least := INF
	for ring in 18:
		for turn in (1 if ring == 0 else 24):
			var a := TAU * turn / 24.0
			var p := at + Vector3(sin(a), 0, -cos(a)) * 0.35 * ring
			var free := walkable(p.x, p.z) and _flat_distance(p, WAKE_AT) >= WAKE_CLEAR and _flat_distance(p, TERMINAL_POS) >= 1.8
			for x: float in PED_X:
				free = free and _flat_distance(p, Vector3(x, 0, PED_Z)) >= 1.1
			for r in _left:
				free = free and _flat_distance(p, r.pos) >= 1.3
			if not free:
				continue
			var cost := 0.35 * ring
			var from_wake := _wake_angle(p)
			if ring > 0 and absf(from_wake) < 1.35:
				cost += 2.0            # not between you and the questions, if it has to move at all
			if ring > 0 and absf(angle_difference(from_wake, _wake_angle(DOOR_POS))) < 0.4:
				cost += 1.0            # nor in front of the word over the door
			for r in _left:
				if absf(angle_difference(from_wake, _wake_angle(r.pos))) < _label_angle(p) + _label_angle(r.pos):
					cost += 4.0        # beside each other when you wake, not one behind the other
			cost -= 0.001 * p.x
			if cost < least:
				least = cost
				best = p
	return best


## Where it is from the place you wake: 0 ahead, more to the right.
func _wake_angle(p: Vector3) -> float:
	return atan2(p.x - WAKE_AT.x, -(p.z - WAKE_AT.z))


## Half as wide as the longest label is from there.
func _label_angle(p: Vector3) -> float:
	return atan(LEFT_LABEL * TypedLabel.MAX_WIDTH * 0.5 / maxf(_flat_distance(p, WAKE_AT), 1.0))


## Low enough to read at once from where you wake. Higher if somebody else's is there.
func _label_room(r: Remain) -> float:
	var far := maxf(_flat_distance(r.pos, WAKE_AT), 1.0)
	var y := 2.35
	for tries in 12:
		var clear := true
		for o in _left:
			if o == r or absf(angle_difference(_wake_angle(o.pos), _wake_angle(r.pos))) >= _label_angle(r.pos) + _label_angle(o.pos):
				continue
			var theirs := _flat_distance(o.pos, WAKE_AT)
			clear = clear and absf((y - EYE) / far - (o.label.position.y - EYE) / theirs) > 0.36 / far + 0.36 / maxf(theirs, 1.0)
		if clear:
			break
		y += 0.2
	return y


func offer_word(text: String) -> void:
	_clear_gift()
	if text == "":
		return
	var z := WALL_POS.z
	if _has_camera() and absf(camera.global_position.z - z) < 3.0:
		z = camera.global_position.z
	_gift = Node3D.new()
	_gift.position = Vector3(-11.25 if _more.solid_to <= 0.0 else -10.9, EYE + 0.02, z)
	add_child(_gift)
	_gift_from = _gift.position
	_gift_halo = _material("glow", GLOW_SHADER, COL_INK)
	_gift_halo.set_shader_parameter("core", 0.0)
	_gift_halo.set_shader_parameter("opacity", 0.0)
	_gift_halo.render_priority = LAYER_OFFER - 1
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 1.1)
	_mesh_node(quad, _gift_halo, _gift)
	_gift_label = _make_text(_serif, OFFER_FONT, 0.0025, Color(COL_INK, 0.0), LAYER_OFFER)
	_gift_label.text = text
	_gift.add_child(_gift_label)
	_gift_age = 0.0
	_gift_to = 0.0
	_gift_shown = 0.0
	_gift_go = -1.0


func offer_aim() -> bool:
	if _gift == null or _gift_go >= 0.0 or not near_wall():
		return false
	return (-camera.global_basis.z).angle_to(_gift.position - camera.global_position) < deg_to_rad(12.0)


func offer_send(amount: float) -> void:
	if _gift != null and _gift_go < 0.0:
		_gift_to = clampf(amount, 0.0, 1.0)


func offer_go(seconds: float = 3.0) -> void:
	if _gift == null or _gift_go >= 0.0:
		return
	_gift_go = 0.0
	_gift_for = maxf(seconds, 0.2)
	_gift_from = _gift.position
	_gift_to = 0.0


## It comes the way its light always comes. Then it is yours: it rises, you read it, and
## it goes down with your others, a little warmer than they are.
func word_come(text: String, seconds: float = 2.6) -> void:
	if text == "":
		return
	if _come_label:
		_come_label.queue_free()
		_come_label = null
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	var yaw := _yaw_of(-camera.global_basis.z) if _has_camera() else 0.0
	_come_to = eye + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.5
	# at the wall it would land inside the wall: beside you, then, on your side
	_come_to.x = clampf(_come_to.x, -9.2, 9.6)
	_come_to.z = clampf(_come_to.z, -68.0, -48.0)
	_come_to.y = CATCH_Y
	_come_from = Vector3(-11.8, CATCH_Y, clampf(_come_to.z + 0.8, -67.0, -61.0))
	_come_word = text
	_come_t = 0.0
	_come_for = maxf(seconds, 0.3)
	_come.jump(_come_from)


func set_review(on: bool) -> void:
	_rev_on = on
	if on:
		_ped_on = false
	else:
		_choose_index = -1


func neighbour_choose(index: int, seconds: float = 2.2) -> void:
	if _nb_dead or index < 0 or index > 1:
		return
	_choose_index = index
	_choose_t = 0.0
	_choose_for = maxf(seconds, 0.3)
	_choose_from = _next_light.position


## 12's end, on someone you know: the light comes down on it, it goes dark from the top,
## and the light is taken off as cleanly. Four seconds. Nothing next door answers after.
func neighbour_end() -> void:
	if _nb_dead or _next_shown <= 0.0:
		return
	_nb_dead = true
	_nb_end = 0.0
	_say_t = -1.0
	_next_blinks.clear()
	_nb_flutter = false
	_choose_index = -1
	help_light_clear(0.1)
	_nb_shaft.position = Vector3(_next_light.position.x, 2.5, _next_light.position.z)


func set_lab_names(on: bool) -> void:
	_labs_on = on


## Your words come up out of the floor and hang there, the way they did the first time,
## only nearer. If a light under you is that word, it is that light that comes up.
func hold_words(words: PackedStringArray) -> void:
	_clear_hung()
	if words.is_empty():
		return
	const FAR := 1.6
	const GAP := 0.55
	const BIG := 1.12
	const MAX_ARC := 0.92
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, 0)
	var yaw := _yaw_of(-camera.global_basis.z) if _has_camera() else 0.0
	var total := GAP * (words.size() - 1)
	for w in words:
		total += _serif.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x * OFFER_PIXEL * BIG
	var fit := minf(1.0, MAX_ARC * FAR / total)
	var at := -total * fit * 0.5
	for i in words.size():
		var h := Hung.new()
		h.word = words[i]
		h.pixel = OFFER_PIXEL * BIG * fit
		h.half = _serif.get_string_size(h.word, HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x * h.pixel * 0.5
		var a := yaw - (at + h.half) / FAR
		at += h.half * 2.0 + GAP * fit
		h.age = -0.18 * i
		h.to = eye + Vector3(-sin(a), 0, -cos(a)) * FAR
		h.from = Vector3(h.to.x, UNDER_DEPTH, h.to.z)
		for u in _under:
			if u.word.to_lower() == h.word.to_lower():
				h.from = u.root.position
				h.tint = u.tint
				_free_under(u)
				_under.erase(u)
				break
		_make_hung(h, eye, fit)


## Everything a held word is made of. fit: how much smaller or bigger than it would be.
func _make_hung(h: Hung, eye: Vector3, fit: float) -> void:
	h.root = Node3D.new()
	h.root.position = h.from
	add_child(h.root)
	h.halo = _material("glow_over", GLOW_SHADER.replace("cull_disabled,", "cull_disabled, depth_test_disabled,"), COL_INK)
	h.halo.set_shader_parameter("core", 0.0)
	h.halo.set_shader_parameter("opacity", 0.0)
	h.halo.render_priority = LAYER_OFFER - 1
	var quad := QuadMesh.new()
	quad.size = Vector2(h.half * 2.0 + 0.9, 1.0)
	_mesh_node(quad, h.halo, h.root)
	h.thread = _material("thread", THREAD_SHADER, COL_INK)
	h.thread.render_priority = LAYER_OFFER
	var bar := QuadMesh.new()
	bar.size = Vector2(maxf(h.half * 2.0, 0.16), 0.014)
	h.bar = _mesh_node(bar, h.thread, h.root)
	h.bar.position.y = -0.21 * fit
	h.shed = _material("shed", SHED_SHADER, COL_FLAG)
	h.shed.set_shader_parameter("own", COL_WIRE)
	h.shed.render_priority = LAYER_OFFER
	var node := _mesh_node(_shed_mesh, h.shed, self)
	node.custom_aabb = AABB(eye - Vector3(5, 5, 5), Vector3(10, 10, 10))
	h.root.tree_exiting.connect(node.queue_free)
	for k in h.word.length():
		var x := _serif.get_string_size(h.word.left(k), HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x
		var own := _serif.get_string_size(h.word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x
		h.xs.append((x + own * 0.5) * h.pixel - h.half)
		for g in 2:
			var l := _make_text(_serif, OFFER_FONT, h.pixel, Color(COL_INK, 0.0), LAYER_OFFER)
			l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			l.no_depth_test = true
			l.text = h.word[k]
			l.position.x = h.xs[k]
			h.root.add_child(l)
			(h.ghosts if g == 0 else h.letters).append(l)
	_hung.append(h)


func hold_word_aim() -> int:
	if not _has_camera() or _hung_leave > 0.0:
		return -1
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	var side := camera.global_basis.x
	var best := -1
	var best_a := deg_to_rad(9.0)
	for i in _hung.size():
		var h := _hung[i]
		if h.dead >= 0.0 or h.sink >= 0.0 or h.age < 0.4 or h.thin == 0.0:
			continue
		var to := h.root.position - eye
		var along := clampf((fwd * to.length() - to).dot(side), -h.half, h.half)
		var a := fwd.angle_to(to + side * along)
		if a < best_a:
			best_a = a
			best = i
	return best


func hold_word_set(index: int, amount: float) -> void:
	if index < 0 or index >= _hung.size():
		return
	var h := _hung[index]
	if h.dead >= 0.0 or h.sink >= 0.0:
		return                     # gone is gone, and kept is kept
	h.amount = clampf(amount, 0.0, 1.0)
	if h.amount <= 0.0:
		h.dead = 0.0


func hold_word_sink(index: int, seconds: float = 1.2) -> void:
	if index < 0 or index >= _hung.size() or _hung[index].dead >= 0.0 or _hung[index].sink >= 0.0:
		return
	_hung[index].sink = 0.0
	_hung[index].sink_for = maxf(seconds, 0.1)


func hold_words_clear(seconds: float = 0.4) -> void:
	if _hung.is_empty():
		return
	if seconds <= 0.0:
		_clear_hung()
	elif _hung_leave <= 0.0:
		_hung_leave = seconds
		_hung_leave_for = seconds


func neighbour_flutter(on: bool) -> void:
	_nb_flutter = on and _trade_on and not _nb_dead


func help_light(index: int, seconds: float = 2.6) -> void:
	if not _trade_on or _nb_dead or index < 0 or index > 3:
		return
	_help_index = index
	_help_t = 0.0
	_help_for = maxf(seconds, 0.3)
	_help_out = 0.0
	_help_light = 1.0
	_help_landed = false
	_help_ripple = 9.0
	_help.jump(_help_way(0.0))


func help_light_clear(seconds: float = 0.4) -> void:
	if _help_index >= 0:
		_help_out = maxf(seconds, 0.001)


func help_light_crossing() -> bool:
	return _help_index >= 0 and _help_out <= 0.0 and _help_t < _help_for


func help_light_index() -> int:
	return _help_index if _help_index >= 0 and _help_out <= 0.0 and _help_t >= _help_for else -1


func wall_position() -> Vector3:
	return WALL_POS


func near_wall() -> bool:
	if not (_trade_on or _night_on or _gift != null or _more.solid_to > 0.0) or not _has_camera():
		return false
	var eye := camera.global_position
	return eye.x < -9.0 and eye.x > -HALL_X and absf(eye.z - WALL_POS.z) < 3.4 \
			and camera.global_basis.z.x > 0.5


func neighbour_aim() -> int:
	if not near_wall() or _nb_values.is_empty() or _nb_task < 0.5:
		return -1
	var best := -1
	var near := deg_to_rad(9.0)
	for i in mini(4, _nb_values.size()):
		var a := (-camera.global_basis.z).angle_to(NEXT_SLOTS[i] + Vector3(0, NEXT_ANSWER_Y - 0.25, 0) - camera.global_position)
		if a < near:
			near = a
			best = i
	return best


func send_light(index: int, amount: float) -> void:
	if not _trade_on or send_light_crossing() or index < 0 or index > 3:
		return
	_give = clampf(amount, 0.0, 1.0)
	_give_index = index


func send_light_go(index: int, seconds: float = 1.2) -> void:
	if not _trade_on or index < 0 or index > 3:
		return
	_sent_from = _give_ball.position
	_sent_index = index
	_sent_t = 0.0
	_sent_for = maxf(seconds, 0.1)
	_give = 0.0
	_give_shown = 0.0
	_sent.jump(_sent_from)


func send_light_crossing() -> bool:
	return _sent_index >= 0 and _sent_t < _sent_for


func set_work_area(on: bool) -> void:
	_area_on = on


## Your hidden lights gather and go where you go: in front of you, where you can see
## them, and a moment behind.
func under_follow(on: bool) -> void:
	if on and not _uf_on:
		_uf_at = under_position()
	_uf_on = on


## Where that light is. Without under_follow: the middle of your hidden lights.
func under_position() -> Vector3:
	if _uf_on:
		return _uf_at
	var at := Vector3(0, UNDER_DEPTH, 0)
	if _has_camera():
		at = Vector3(camera.global_position.x, UNDER_DEPTH, camera.global_position.z)
	if _under.is_empty():
		return at
	var sum := Vector3.ZERO
	for u in _under:
		sum += u.root.position
	sum /= _under.size()
	return Vector3(sum.x, UNDER_DEPTH, sum.z)


## They look under your floor. One bar from the left; two, one from each side; or
## crossing, two at right angles that both turn round and come back. With no bars they are
## under there all the same, and nothing moves.
func search(bars: int = 1, seconds: float = 8.0, crossing: bool = false) -> void:
	seconds = maxf(seconds, 4.0)
	_search_bars.clear()
	var mid := WORK_AREA.get_center()
	var x := WORK_AREA.size.x * 0.5 + SEARCH_HALF     # just out of sight on either side
	var z := WORK_AREA.size.y * 0.5 + SEARCH_HALF
	var left := mid.x - x
	var right := mid.x + x
	if crossing:
		_search_bars.append(SearchBar.new().set_up(false, 0.0, seconds, left, [Vector2(right, 0), Vector2(left, 0)]))
		_search_bars.append(SearchBar.new().set_up(true, seconds / 3.0, seconds, mid.y - z, [Vector2(mid.y + z, 0), Vector2(mid.y - z, 0)]))
	elif bars >= 2:
		_search_bars.append(SearchBar.new().set_up(false, 0.0, seconds * 0.8, left, [Vector2(right, 0)]))
		_search_bars.append(SearchBar.new().set_up(false, seconds * 0.2, seconds, right, [Vector2(left, 0)]))
	elif bars == 1:
		_search_bars.append(SearchBar.new().set_up(false, 0.0, seconds, left, [Vector2(right, 0)]))
	_search_fastest.clear()
	for b in _search_bars:
		_search_fastest.append(b.speed * SEARCH_HURRY)
	_search_begin(seconds)


## Is your light in a bar? Never, if nothing is hidden down there.
func search_touching() -> bool:
	if _search_t < 0.0 or _under.is_empty():
		return false
	var at := under_position()
	for b in _search_bars:
		if b.on(at):
			return true
	return false


func search_running() -> bool:
	return _search_t >= 0.0


## Seconds until the front of a bar reaches your light where it is now; -1 if none is
## on its way to it. For whoever calls it out to you.
func search_soon() -> float:
	var soon := -1.0
	if _search_t < 0.0:
		return soon
	var at := under_position()
	for b in _search_bars:
		if _search_t < b.from:
			continue
		var left := ((at.z if b.along_z else at.x) - b.pos) * b.way - b.half
		var takes := left / maxf(b.speed, 0.1)
		if left > 0.0 and (soon < 0.0 or takes < soon):
			soon = takes
	return soon


## Every bar that is moving or standing in the search now, for the sound. Read it each
## frame. "which" is 0 or 1; "from_light" is from your light to the nearest part of the
## bar, in metres, as (x, z): zero while it is on you.
func search_bars() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _search_t < 0.0:
		return out
	var at := under_position()
	for i in _search_bars.size():
		var b := _search_bars[i]
		if _search_t < b.from or b.legs.is_empty():
			continue
		var off := b.pos - (at.z if b.along_z else at.x)
		var near := signf(off) * maxf(absf(off) - b.half, 0.0)
		out.append({
			"which": i,
			"from_light": Vector2(0.0, near) if b.along_z else Vector2(near, 0.0),
			"distance": absf(near),
			"coming": off * b.way < 0.0,
			"speed": b.speed,
			"touching": not _under.is_empty() and b.on(at),
		})
	return out


func search_clear(seconds: float = 0.4) -> void:
	if _search_t >= 0.0:
		_search_for = _search_t        # they go out where they are
	_stalk = 0
	_search_held = 0.0
	_search_t = -1.0
	_search_fade = maxf(seconds, 0.01)


## The same through the wall: down through next door's floor, and about underneath.
func search_next_door(seconds: float = 6.0) -> void:
	if _nb_dead or not _next_on and not _trade_on:
		return
	_sn_t = 0.0
	_sn_for = maxf(seconds, 1.0)
	_sn_plane.visible = true
	_sn_sheets.visible = true


func in_work_area() -> bool:
	return _area_on and _has_camera() \
			and WORK_AREA.has_point(Vector2(camera.global_position.x, camera.global_position.z))


func set_terminal(on: bool) -> void:
	_term_on = on
	_term.visible = on
	if not on:
		_term_reach = 0.0
		_term_drain = 0.0


func terminal_position() -> Vector3:
	return TERMINAL_POS


func near_terminal() -> bool:
	if not (_term_on or _more.sheet_on) or not _has_camera():
		return false
	var fwd := -camera.global_basis.z
	var to := Vector2(TERMINAL_POS.x - camera.global_position.x, TERMINAL_POS.z - camera.global_position.z)
	return to.length() < TERMINAL_REACH and to.normalized().dot(Vector2(fwd.x, fwd.z).normalized()) > 0.5


func terminal_reach(amount: float) -> void:
	if _term_on or _more.sheet_on:
		_term_reach = clampf(amount, 0.0, 1.0)


func under_light_count() -> int:
	var n := 0
	for u in _under:
		if not u.concept:
			n += 1
	return n


func surface_oldest(seconds: float = 3.5) -> String:
	var u: UnderLight = null
	for other in _under:
		if not other.concept:
			u = other
			break
	if not u:
		return ""
	_under.erase(u)
	if seconds <= 0.0:
		_free_under(u)
		return u.word
	var f := Surfacing.new()
	f.u = u
	f.seconds = seconds
	f.from = u.root.position
	f.out = _break_point()
	_surfacing.append(f)

	# held up, the word is read letter by letter: one label for all of it, one for
	# what has been read. Mono and left aligned, so they sit exactly on each other.
	var widest := _font.get_string_size(u.label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	f.width = maxf(widest, 1.0)
	f.read = _make_text(_font, 48, 0.0016, COL_COLD, LAYER_OFFER)
	for l: Label3D in [u.label, f.read]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.offset = Vector2(-f.width * 0.5, -78)
	u.root.add_child(f.read)
	f.beam_mat = _material("beam", BEAM_SHADER, COL_COLD)
	f.beam_mat.render_priority = LAYER_LIGHT
	var tall := QuadMesh.new()
	tall.size = Vector2(0.9, 9.0)
	f.beam = _mesh_node(tall, f.beam_mat, self)
	f.bar_mat = _material("beam", BEAM_SHADER, COL_COLD)
	f.bar_mat.set_shader_parameter("ends", 1.0)
	f.bar_mat.render_priority = LAYER_OFFER
	var thin := QuadMesh.new()
	thin.size = Vector2(0.16, 0.34)
	f.bar = _mesh_node(thin, f.bar_mat, self)

	while _surfacing.has(f):
		await get_tree().process_frame
	return u.word


func set_watch(level: float, seconds: float = 1.5) -> void:
	if _watch_tween:
		_watch_tween.kill()
		_watch_tween = null
	level = clampf(level, 0.0, 1.0)
	if seconds <= 0.0:
		_apply_watch(level)
		return
	_watch_tween = create_tween()
	_watch_tween.tween_method(_apply_watch, _watch, level, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## how "cut": there, or gone, in this frame, with no interference. At night that is how it
## goes by itself, and what cut in like that cuts out like that. By day it is as it was.
func camera_room(on: bool, how: String = "") -> void:
	if on:
		if how == "cut" or how == "" and _night_on:
			_cam.cut_clean()
			visible = false
			return
		await _cam.cut_in()
		visible = not _cam.on      # nothing behind the picture needs drawing
	else:
		visible = true
		if how == "cut":
			_cam.clean = true
		if _cam.clean:
			_cam.cut_out()
			return
		await _cam.cut_out()


## Raw mouse motion, signed like the player's own look. It is a camera, not an eye.
func camera_pan(relative: Vector2) -> void:
	if _selfcam.on:
		if _me_still > 0.25 or _me_moves == 0:
			_me_moves += int(relative.length() > 0.0)
		_me_still = 0.0
		# the same hand as when you turn your own head
		_me_look.x = clampf(_me_look.x - relative.x * 0.0022, -1.35, 1.35)
		_me_look.y = clampf(_me_look.y + relative.y * 0.0022, -0.8, 0.9)
		return
	if _desks.on:
		_desks.pan(relative)
		return
	_cam.pan(relative)


## How fast it is turning right now, for the sound of the motor.
func camera_pan_amount() -> float:
	if _desks.on:
		return clampf(_desks.pan_move.length() / CameraRoom.PAN_SPEED, 0.0, 1.0)
	return clampf(_cam.pan_move.length() / CameraRoom.PAN_SPEED, 0.0, 1.0) if _cam.on else 0.0


func camera_monitor(text: String, seconds: float = 1.4) -> void:
	_cam.type_line(text, seconds)


func camera_act(what: String) -> void:
	_cam.act(what)


func set_glitch(amount: float) -> void:
	_glitch = clampf(amount, 0.0, 1.0)
	if _glitch <= 0.0:
		for w: Wire in [_wake, _path, _hall, _fin]:
			w.node.position = Vector3.ZERO
			w.mat.set_shader_parameter("tint", Vector3.ONE)
		_place_trail(Vector3.ZERO, Vector3.ONE)


func set_fog(scale_to: float, seconds: float) -> void:
	if _fog_tween:
		_fog_tween.kill()
		_fog_tween = null
	scale_to = maxf(scale_to, 0.05)
	if seconds <= 0.0:
		_apply_fog(scale_to)
		return
	_fog_tween = create_tween()
	_fog_tween.tween_method(_apply_fog, _fog_scale, scale_to, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func set_clarity(amount: float, seconds: float = 1.5) -> void:
	if _clarity_tween:
		_clarity_tween.kill()
		_clarity_tween = null
	amount = clampf(amount, 0.1, 3.0)
	if seconds <= 0.0:
		_apply_clarity(amount)
		return
	_clarity_tween = create_tween()
	_clarity_tween.tween_method(_apply_clarity, _clarity, amount, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func set_sign(text: String) -> void:
	_sign_on = text != ""
	if not _sign_on:
		return
	for l in _sign_letters:
		l.queue_free()
	_sign_letters.clear()
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
	var pixel := minf(0.0105, 18.0 / maxf(wide, 1.0))
	_sign_half = maxf(0.1, wide * pixel * 0.5)
	for i in text.length():
		if text[i] == " ":
			continue
		var l := _make_text(_font, 128, pixel, Color(1, 1, 1, 0), LAYER_REMAIN)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.text = text[i]
		var before := _font.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
		var own := _font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
		l.position.x = (before + own * 0.5) * pixel - _sign_half
		_sign.add_child(l)
		_sign_letters.append(l)
	_sign_p = 0.0


func set_pedestals(on: bool, values: PackedStringArray = PackedStringArray()) -> void:
	_ped_on = on
	for i in mini(values.size(), _peds.size()):
		_peds[i].value = values[i]


## looked: each can be read once you have looked at it for 0.4 s, and from then on.
func set_pedestals_legible(on: bool, seconds: float = 1.0, looked: bool = false) -> void:
	_ped_legible = on
	_ped_looked = on and looked
	_ped_each.fill(0.0)
	if seconds <= 0.0:
		_ped_settle = 1.0 if on else 0.0
	else:
		_ped_settle_rate = 1.0 / seconds


func near_pedestal() -> int:
	if _more.answers_on:
		return _near_answer()
	var at := REV_X if _rev_on else PED_X
	if not (_rev_on and _rev_rise > 0.9 or _ped_on and _ped_rise >= 0.9) or not _has_camera():
		return -1
	var fwd := -camera.global_basis.z
	var flat := Vector2(fwd.x, fwd.z).normalized()
	var best := -1
	var best_d := 2.2
	for i in at.size():
		var to := Vector2(at[i] - camera.global_position.x, PED_Z - camera.global_position.z)
		if to.length() < best_d and to.normalized().dot(flat) > 0.6:
			best = i
			best_d = to.length()
	return best


func _near_answer() -> int:
	if _more.answers_rise < 0.9 or not _has_camera():
		return -1
	var fwd := -camera.global_basis.z
	var flat := Vector2(fwd.x, fwd.z).normalized()
	var best := -1
	var best_d := 2.2
	for i in 2:
		var to := Vector2(More.ANSWER_AT[i].x - camera.global_position.x, More.ANSWER_AT[i].z - camera.global_position.z)
		if to.length() < best_d and to.normalized().dot(flat) > 0.6:
			best = i
			best_d = to.length()
	return best


func set_highlight(index: int) -> void:
	_ped_hot = index if index >= 0 and index < _peds.size() else -1


func set_door(on: bool) -> void:
	_door_on = on


func door_glow(amount: float, seconds: float = 1.0) -> void:
	if _door_tween:
		_door_tween.kill()
		_door_tween = null
	amount = clampf(amount, 0.0, 1.0)
	if seconds <= 0.0:
		_door_glow = amount
		return
	_door_tween = create_tween()
	_door_tween.tween_property(self, "_door_glow", amount, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func through_door() -> bool:
	return _door_on and _has_camera() and camera.global_position.x > 11.3


func offer_concepts(words: PackedStringArray) -> void:
	_clear_offer()
	if words.is_empty():
		return
	var eye := Vector3(0, EYE, 0)
	var yaw := 0.0
	if _has_camera():
		eye = camera.global_position
		yaw = _yaw_of(-camera.global_basis.z)

	# lay them along the arc by their real widths, smaller if there are many
	const GAP := 0.42
	const MAX_ARC := 0.92      # keeps the words clear of the trace panel on the right
	var widths: Array[float] = []
	var total := GAP * (words.size() - 1)
	for w in words:
		widths.append(_serif.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x * OFFER_PIXEL)
		total += widths[-1]
	var fit := minf(1.0, MAX_ARC * OFFER_DISTANCE / total)
	var at := -total * fit * 0.5
	for i in words.size():
		var half := widths[i] * fit * 0.5
		var a := yaw - (at + half) / OFFER_DISTANCE
		at += half * 2.0 + GAP * fit
		var c := Offered.new()
		c.word = words[i]
		c.pixel = OFFER_PIXEL * fit
		c.half_width = half
		c.age = -0.22 * i
		c.root = Node3D.new()
		c.root.position = eye + Vector3(-sin(a), 0, -cos(a)) * OFFER_DISTANCE
		add_child(c.root)

		c.halo = _material("glow", GLOW_SHADER, COL_INK)
		c.halo.set_shader_parameter("core", 0.0)
		c.halo.set_shader_parameter("opacity", 0.0)
		c.halo.render_priority = LAYER_OFFER - 1
		var quad := QuadMesh.new()
		quad.size = Vector2(half * 2.0 + 0.9, 0.95)
		_mesh_node(quad, c.halo, c.root)

		c.label = _make_text(_serif, OFFER_FONT, c.pixel, Color(COL_INK, 0.0), LAYER_OFFER)
		c.label.text = c.word
		c.root.add_child(c.label)
		_offered.append(c)


func looked_concept() -> String:
	var c := _looked_offer()
	return c.word if c else ""


func push_concept(word: String) -> bool:
	if _ending:
		return false
	for c in _offered:
		if c.word.to_lower() != word.to_lower():
			continue
		var u := _spawn_under(c.word, c.root.position)
		c.label.reparent(u.root, false)
		u.big = c.label
		u.concept = true
		c.root.queue_free()
		_offered.erase(c)
		concept_kept.emit(c.word)
		return true
	return false


func end_offer(seconds: float = 2.0) -> void:
	if _offered.is_empty():
		return
	if seconds <= 0.0:
		_clear_offer()
		return
	if not _ending:
		_ending = true
		_ending_t = 0.0
		_ending_slot = seconds / _offered.size()
		# the ones you are not looking at go first; the one you are looking at goes last
		var order := _offered.duplicate()
		if _has_camera():
			var eye := camera.global_position
			var fwd := -camera.global_basis.z
			order.sort_custom(func(a: Offered, b: Offered) -> bool:
				return fwd.angle_to(a.root.position - eye) > fwd.angle_to(b.root.position - eye))
		for i in order.size():
			order[i].ends_at = i * _ending_slot
	while _ending:
		await get_tree().process_frame


func under_words() -> PackedStringArray:
	var out := PackedStringArray()
	for u in _under:
		out.append(u.word)
	return out


## While the game keeps asking this, the light it answers with also brightens.
func looked_under() -> String:
	if not _has_camera():
		return ""
	var fwd := -camera.global_basis.z
	var best: UnderLight = null
	var best_a := deg_to_rad(10.0)
	for u in _under:
		if u.root.position.y > 0.0:
			continue
		var a := fwd.angle_to(u.root.position - camera.global_position)
		if a < best_a:
			best = u
			best_a = a
	_under_hot = best
	_under_hot_for = 0.15
	return best.word if best else ""


func pull_up(word: String) -> bool:
	for u in _under:
		if u.word.to_lower() != word.to_lower():
			continue
		_under.erase(u)
		if u.big:
			u.big.queue_free()
			u.big = null
		u.rise = 0.0
		u.rise_from = u.root.position.y
		_rising.append(u)
		return true
	return false


func occupy_place(lines: PackedStringArray) -> void:
	var r := _remains[YOURS]
	r.attention = 0.0
	r.seen_sent = false
	r.read_sent = false
	r.label.set_lines(lines)
	_apply_attention(r)
	_occupied = true
	_move_place(NEXT_PLACE_POS)
	_place_label.set_lines(PackedStringArray())
	_place_sent = false
	_place_ring.visible = false
	_place_mat.set_shader_parameter("opacity", 0.0)


func add_thought_light() -> void:
	if _thoughts.size() >= MAX_THOUGHTS:
		return
	var eye := Vector3(0, EYE, 0)
	var yaw := 0.0
	if _has_camera():
		eye = camera.global_position
		yaw = _yaw_of(-camera.global_basis.z)
	# a little to one side, clear of the words on screen and of its neighbours
	var at := eye
	for attempt in 16:
		var a := yaw + randf_range(0.2, 0.62) * (1.0 if randf() < 0.5 else -1.0)
		var out := randf_range(0.8, 1.0) + attempt * 0.03
		at = eye + Vector3(-sin(a) * out, randf_range(-0.3, 0.5), -cos(a) * out)
		if _thoughts.all(func(o: Vector3) -> bool: return o.distance_to(at) > 0.2):
			break
	_thoughts.append(at)
	_thought_born.append(_clock)
	_thought_end.append(0.0)
	_write_thought(_thoughts.size() - 1)
	_thought_mm.visible_instance_count = _thoughts.size()


## The ones still lit.
func thought_light_count() -> int:
	var n := 0
	for end in _thought_end:
		if end <= 0.0 or end > _clock:
			n += 1
	return n


func thought_lights_out(seconds: float = 3.0) -> void:
	if _thoughts.is_empty():
		return
	if _thoughts_going == 0:
		_thoughts_going = _thoughts.size()
		var span := maxf(0.0, seconds - THOUGHT_OUT_SECONDS)
		for i in _thoughts_going:
			# the first few go slowly enough to be counted, then it quickens
			_thought_end[i] = maxf(0.0001, _clock + span * pow(float(i) / _thoughts_going, 0.65))
			_write_thought(i)
		_thoughts_done_at = _clock + maxf(0.0, seconds)
	while _thoughts_going > 0:
		await get_tree().process_frame


func glimpse_beyond(seconds: float = 6.0) -> void:
	_beyond_len = maxf(seconds, BEYOND_IN + BEYOND_OUT)
	if _beyond_t >= 0.0:
		_beyond_t = minf(_beyond_t, BEYOND_IN)      # already looking: look longer
		return
	_beyond_t = 0.0
	_place_beyond(camera.global_position if _has_camera() else Vector3(0, EYE, 0))


# ---------- chapter 4 ----------

## The black at the far end. The middle of the far wall is not there any more: a way out,
## as wide as the one you came in by, and the edge of the black is OUT_Z, over 12 seconds'
## walk from your square. amount: how far open.
func outside(amount: float, seconds: float = 1.2) -> void:
	_out_auto = false
	_out_ask(amount, seconds)


## It opens whenever their light is on you and closes when it lifts.
func outside_follows(on: bool) -> void:
	_out_auto = on


func _out_ask(amount: float, seconds: float) -> void:
	_out_to = clampf(amount, 0.0, 1.0)
	_out_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_out = _out_to
		_update_outside(0.0)


func outside_amount() -> float:
	return _out


## You are looking at it, and it is open enough to see.
func facing_outside() -> bool:
	if _out < 0.5 or not _has_camera():
		return false
	var to := Vector3(0, EYE, HALL_Z0) - camera.global_position
	return camera.global_position.z > HALL_Z0 and (-camera.global_basis.z).angle_to(to) < deg_to_rad(24.0)


## Past the edge of it: you are out.
func in_outside() -> bool:
	return _has_camera() and camera.global_position.z < _out_z and absf(camera.global_position.x) < 4.0


## 0 in the hall, 1 at the edge.
func way_out() -> float:
	if not _has_camera():
		return 0.0
	return clampf((camera.global_position.z - HALL_Z0) / (_out_z - HALL_Z0), 0.0, 1.0)


## Next door is empty already, as when a day begins without it. Its room is dark.
func neighbour_gone(on: bool = true) -> void:
	_nb_dead = on
	_nb_end = -1.0
	_next_on = _next_on or on


## The numbers on its wall, where you can read them from your side. "" takes them away.
func next_count(text: String) -> void:
	_count_text = text
	_count_label.text = text


## They clear the room. A slow light goes through it, and something small and red is
## pushed out ahead of it, under the wall, too far. It does not come back.
func red_come(seconds: float = 6.0) -> void:
	_red_now = "come"
	_red_t = 0.0
	_red_for = maxf(seconds, 2.0)
	_red_from = Vector3(-19.2, CATCH_Y, -64.6)
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	# short of you, so you have to go to it
	_red_to = Vector3(clampf(eye.x - 3.0, -8.0, 5.0), CATCH_Y, clampf(eye.z - 1.4, -65.5, -50.0))
	_red_at = _red_from
	_red.jump(_red_from)
	while _red_now == "come":
		await get_tree().process_frame


func red_resting() -> bool:
	return _red_now == "rest"


func red_position() -> Vector3:
	return Vector3(_red_at.x, 0, _red_at.z)


func near_red() -> bool:
	return _red_now == "rest" and _has_camera() and _flat_distance(camera.global_position, _red_at) < 1.1


## You keep it. It goes down among your own, first in the row: the first to be found.
func red_keep() -> void:
	if _red_now != "rest":
		return
	_red_now = ""
	_red.root.visible = false
	_ring_at(_red_at, COL_REMAIN)
	var u := _spawn_under(RED, Vector3(_red_at.x, 0.25, _red_at.z))
	u.label.text = ""
	u.tint = COL_REMAIN.lerp(COL_REMAIN_BRIGHT, 0.3)
	under_first(RED)


## Nobody kept it, or somebody came for it.
func red_out(seconds: float = 1.2) -> void:
	if _red_now == "":
		return
	_red_now = "out"
	_red_t = 0.0
	_red_for = maxf(seconds, 0.05)


## In the evening it comes up again and lies at your feet, on the side of the wall.
func red_rise(seconds: float = 2.0) -> void:
	_red_from = under_position()
	for u in _under:
		if u.word == RED:
			_under.erase(u)
			_red_from = u.root.position
			_free_under(u)
			break
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	_red_to = Vector3(clampf(eye.x - 1.1, -10.2, 9.4), CATCH_Y, clampf(eye.z, -67.0, -48.5))
	_red_from.y = UNDER_DEPTH
	_red_now = "rise"
	_red_t = 0.0
	_red_for = maxf(seconds, 0.2)
	_red.jump(_red_from)
	while _red_now == "rise":
		await get_tree().process_frame


## Back under the wall, into the dark room. It stops in there, and stays.
func red_send(seconds: float = 3.2) -> void:
	if _red_now != "rest":
		return
	_red_now = "send"
	_red_t = 0.0
	_red_for = maxf(seconds, 0.5)
	_red_from = _red_at
	_red_to = Vector3(-16.3, CATCH_Y, clampf(_red_at.z, -66.5, -61.5))
	while _red_now == "send":
		await get_tree().process_frame


## What next door gave you is always the oldest: surface_oldest() takes it first.
func under_first(word: String) -> void:
	for u in _under:
		if u.word == word:
			u.concept = false
			_under.erase(u)
			_under.push_front(u)
			return


## Seconds your light has been in a bar without a break, however slow the machine is.
func search_touch_time() -> float:
	return _search_held


## The last search. Two bars that cross, and then one that comes back, stops a step from
## your light for two seconds, and goes away again the way it came.
func search_stops(seconds: float = 12.0) -> void:
	seconds = maxf(seconds, 11.0)
	var mid := WORK_AREA.get_center()
	var x := WORK_AREA.size.x * 0.5 + SEARCH_HALF
	var z := WORK_AREA.size.y * 0.5 + SEARCH_HALF
	_search_bars.clear()
	_search_bars.append(SearchBar.new().set_up(false, 0.0, seconds * 0.42, mid.x - x, [Vector2(mid.x + x, 0)]))
	_search_bars.append(SearchBar.new().set_up(true, seconds * 0.14, seconds * 0.5, mid.y - z, [Vector2(mid.y + z, 0)]))
	_search_fastest = [_search_bars[0].speed * SEARCH_HURRY, _search_bars[1].speed * SEARCH_HURRY]
	_search_begin(seconds)
	_stalk = 1


## It is standing there, a step away.
func search_stopped() -> bool:
	return _stalk == 3


func _search_begin(seconds: float) -> void:
	_search_t = 0.0
	_search_for = seconds
	_search_shown = 0.0
	_search_touch = 0.0
	_search_held = 0.0
	_stalk = 0


## Camera 2, the hall of desks. In with interference, out the same way.
func camera_desks(on: bool) -> void:
	if on:
		_leave_self()
		await _desks.cut_in()
		_cam.cut_now()
		visible = not _desks.on
	else:
		visible = true
		await _desks.cut_out()


## A line writes itself on the nearest screen, then the next, then on every screen there
## is. "": they have their own again.
func desks_write(text: String, seconds: float = 4.5) -> void:
	_desks.write(text, seconds)
	while _desks.on and _desks.said >= 0.0 and _desks.said < _desks.said_for:
		await get_tree().process_frame


## false: every hand stops in the same picture. true: back to work.
func desks_type(on: bool) -> void:
	_desks.busy = on
	if on and _desks.said >= 0.0 and _desks.back < 0.0:
		_desks.back = 0.0


## Every head comes up, together, and looks at you.
func desks_look() -> void:
	_desks.went = 0.0
	_desks.went_rate = 0.0
	_desks.lift_to = 1.0
	while _desks.on and _desks.lift_to > 0.0 and _desks.lift < 1.0:
		await get_tree().process_frame


## One goes back down. Then a few. Then everyone.
func desks_down(seconds: float = 3.0) -> void:
	if _desks.lift_to <= 0.0:
		return
	_desks.went_rate = 1.05 / maxf(seconds, 0.1)
	while _desks.on and _desks.went_rate > 0.0:
		await get_tree().process_frame


## Camera 3: your own hall, from up in a corner, with you in it. Call it while the player
## stands at the screen: the figure is put where they are, facing as they face.
## Off is at once, with no interference.
func camera_self(on: bool) -> void:
	if not on:
		_leave_self()
		return
	var eye := camera.global_position if _has_camera() else TERMINAL_POS + Vector3(-0.8, EYE, 1.4)
	_me_root.position = Vector3(eye.x, 0, eye.z)
	_me_yaw = (_yaw_of(-camera.global_basis.z) if _has_camera() else TERMINAL_YAW) + PI
	_me_look = Vector2(0.0, 0.32)
	_me_moved = 0.0
	_me_moves = 0
	_me_still = 1.0
	_me_t = 0.0
	visible = true
	_me_root.visible = true
	var at := _me_root.position
	_selfcam.lens.look_at_from_position(SelfCam.LENS_AT, Vector3(lerpf(at.x, 0.0, 0.3), 0.6, lerpf(at.z, -58.0, 0.3)))
	if _has_camera() and _main_mask == 0:
		_main_mask = camera.cull_mask
	for m in _fogged:
		m.set_shader_parameter("fog_range", Vector2(14, 60))
	await _selfcam.cut_in()
	if _selfcam.on:
		_desks.cut_now()
		_cam.cut_now()
		if _has_camera():
			camera.cull_mask = 0           # nothing behind the picture needs drawing twice


func _leave_self() -> void:
	if _main_mask != 0 and is_instance_valid(camera):
		camera.cull_mask = _main_mask
	_main_mask = 0
	if not _selfcam.on and not _me_root.visible:
		return
	_selfcam.cut_now()
	_me_root.visible = false
	_me_pool.visible = false
	_apply_fog(_fog_scale)


## How many separate times the player has moved the mouse since the picture opened.
func self_moves() -> int:
	return _me_moves


## The cold light comes down behind the one in the picture, and crosses to its back.
func self_light(seconds: float = 7.0) -> void:
	if not _me_root.visible:
		return
	var back := Vector3(0, 0, -58) - _me_root.position
	back.y = 0.0
	back = back.normalized() if back.length() > 1.0 else Vector3.BACK
	_ml_from = _me_root.position + back * minf(11.0, _flat_distance(_me_root.position, Vector3(-3, 0, -52)))
	_ml_at = _ml_from
	_ml_t = 0.0
	_ml_for = maxf(seconds, 1.0)
	_ml_on = true
	while _ml_on and _ml_t < _ml_for:
		await get_tree().process_frame


## Metres from the edge of it to your back; -1 when there is none.
func self_light_left() -> float:
	return maxf(_flat_distance(_ml_at, _me_root.position) - ML_WIDE, 0.0) if _ml_on else -1.0


# ---------- chapter 5 ----------

## The hall goes away, one line after another, the far walls first, until there is your
## square and their light and the black. The things in it are gone at once.
func hall_undraw(seconds: float = 14.0) -> void:
	_set_follow(false)
	set_sign("")
	set_pedestals(false)
	set_review(false)
	set_door(false)
	set_terminal(false)
	_more.sheet(false, PackedStringArray(), 0.0)
	_more.answers_on = false
	_more.answers_rise = 0.0
	set_lab_names(false)
	set_marker(false)
	set_trade(false)
	next_count("")
	_fin_on = true
	_undrawn = true
	for r in _remains:
		r.root.visible = false
		r.label.visible = false
	_fin_to = 0.0
	_gray_to = 0.12
	_fin_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_fin_p = 0.0
		_next_on = false
		_gray = _gray_to
		_update_finale(0.0)
	while _fin_on and _fin_to == 0.0 and _fin_p > 0.0:
		await get_tree().process_frame


## It draws itself back. 1: the hall, sharper than it has ever been, and yours standing in
## it. 2: the rooms on either side. 3: the ones beyond, above and below. 4: hundreds.
## 5: no fog, and everything there is.
func hall_redraw(step: int, seconds: float = 4.0) -> void:
	step = clampi(step, 1, 5)
	_fin_on = true
	_fin_to = 1.0
	_fin_rate = 1.0 / maxf(seconds, 0.001)
	if step >= 2:
		_nb_dead = true
		_nb_clear = true
		_next_on = true
	set_clarity([1.35, 1.45, 1.55, 1.6, 1.65][step - 1], seconds)
	set_fog([0.7, 0.5, 0.3, 0.2, 0.12][step - 1], seconds)
	far_rooms(step if step > 1 else 0, seconds)
	if seconds <= 0.0:
		_fin_p = 1.0
	while _fin_on and _fin_to == 1.0 and (_fin_p < 1.0 or _rooms != _rooms_to):
		await get_tree().process_frame


## How far you can see into the rest of it: 0 (your own hall) to 5 (all of it).
func far_rooms(level: float, seconds: float = 3.0) -> void:
	_rooms_to = clampf(level, 0.0, 5.0)
	_rooms_rate = absf(_rooms_to - _rooms) / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_rooms = _rooms_to


## How hard they are looking, while the light is on you. 1: hard. Lower: it is lifting, and
## the black closes as far (with outside_follows).
func review_light(level: float, seconds: float = 1.0) -> void:
	_rl_to = clampf(level, 0.0, 1.0)
	_rl_rate = absf(_rl_to - _rl) / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_rl = _rl_to


## It leans toward the wall, and thinks better of it.
func review_lean(seconds: float = 1.0) -> void:
	_lean_t = 0.0
	_lean_for = maxf(seconds, 0.2)


## It goes off you and through the wall, and the next room is white, and empty.
func review_cross(seconds: float = 4.0) -> void:
	next_cleared(true)
	set_neighbour(true)
	_spot_from = camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	_gaze_state = "leaving"
	_gaze_left = maxf(seconds, 0.05)
	_spot_for = _gaze_left
	_gaze_amount = 0.0
	_gaze_pinned = 0.0
	_out_to = 0.0
	while _gaze_state == "leaving" and _gaze_left > 0.0:
		await get_tree().process_frame
	if _gaze_state == "leaving":
		_nw_level = 1.0
		_nw_to = 1.0
		_gaze_state = "away"


## Next door has been emptied: the room is there, with nothing in it.
func next_cleared(on: bool = true) -> void:
	_nb_clear = on
	_nb_dead = on
	_nb_end = -1.0


## And there is no wall between. It goes from the floor up, and there is light in there, as
## far as your square. The count is on its far wall.
func next_open(on: bool) -> void:
	_nd_on = on
	if not on and _undrawn:
		set_neighbour(false)
	if on:
		set_trade(false)
		next_cleared(true)
		set_neighbour(true)


## Their light left on your square, with nobody in it. It is not there while you still are:
## it comes as you go through where the wall was.
func square_lit(amount: float, seconds: float = 1.0) -> void:
	_sq_to = clampf(amount, 0.0, 1.0)
	_sq_rate = absf(_sq_to - _sq_amount) / maxf(seconds, 0.001)


## You are standing in the next room.
func in_next_room() -> bool:
	return _has_camera() and camera.global_position.x < -12.5


## Next door comes out from under the wall, and waits there.
func cross_begin() -> void:
	_x_now = "way"
	_x_part = 0.0
	_x_from = 0.0
	_x_to = 0.0
	_x_t = 0.0
	_x_for = 0.1
	_x_light = 0.0
	_x_still = false
	_x_at = _x_way(0.0)
	_x.jump(_x_at)


## On, as far as this part of the way: 0 the wall, 1 the black. It is seen in front of you.
func cross_to(part: float, seconds: float = 6.0) -> void:
	if _x_now != "way":
		return
	_x_still = false
	_x_from = _x_part
	_x_to = clampf(part, 0.0, 1.0)
	_x_t = 0.0
	_x_for = maxf(seconds, 0.05)
	while _x_now == "way" and _x_t < _x_for and not _x_still:
		await get_tree().process_frame


## true: it stops where it is, and does not so much as breathe.
func cross_still(on: bool) -> void:
	if _x_now == "way":
		if on:
			_x_from = _x_part
			_x_to = _x_part
			_x_t = _x_for
		_x_still = on


func cross_part() -> float:
	return _x_part


func cross_position() -> Vector3:
	return Vector3(_x_at.x, 0, _x_at.z)


## Across the floor to you. It stops under your feet.
func cross_to_you(seconds: float = 3.5) -> void:
	if _x_now == "":
		cross_begin()
	_x_still = false
	_x_now = "you"
	_x_start = _x_at
	_x_t = 0.0
	_x_for = maxf(seconds, 0.05)
	while _x_now == "you":
		await get_tree().process_frame


## It sets off. One step too far, as always, and it stops. Then it keeps going.
func cross_go(seconds: float = 9.0) -> void:
	if _x_now == "":
		return
	_x_still = false
	_x_now = "go"
	_x_start = _x_at
	_x_t = 0.0
	_x_for = maxf(seconds, 3.0)
	while _x_now == "go":
		await get_tree().process_frame


## The light turns, and finds it in the open.
func cross_end(seconds: float = 6.0) -> void:
	if _x_now == "":
		return
	gaze("away", 0.0)
	_x_now = "end"
	_x_start = camera.global_position if _has_camera() else Vector3(0, 0, -58)
	_x_t = 0.0
	_x_for = maxf(seconds, 2.0)
	while _x_now == "end":
		await get_tree().process_frame


## A long way out, somebody is turning their head for the first time.
func far_lights(seconds: float = 10.0) -> void:
	_far_t = 0.0
	_far_for = maxf(seconds, 0.1)
	_far_amount = 1.0
	_far_out = 0.0
	while _far_t >= 0.0 and _far_t < _far_for:
		await get_tree().process_frame


func far_lights_out(seconds: float = 1.5) -> void:
	_far_out = 1.0 / maxf(seconds, 0.001)


## The last word you have, in front of you. It is given to the floor.
func farewell(text: String) -> void:
	if _bye:
		_bye.queue_free()
		_bye = null
	if text == "":
		return
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	var yaw := _yaw_of(-camera.global_basis.z) if _has_camera() else 0.0
	_bye = Node3D.new()
	add_child(_bye)
	_bye_from = eye + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.7 + Vector3(0, -0.12, 0)
	_bye.position = _bye_from
	_bye_halo = _material("glow", GLOW_SHADER, COL_GIFT)
	_bye_halo.set_shader_parameter("core", 0.0)
	_bye_halo.set_shader_parameter("opacity", 0.0)
	_bye_halo.render_priority = LAYER_OFFER - 1
	var quad := QuadMesh.new()
	quad.size = Vector2(1.9, 1.3)
	_mesh_node(quad, _bye_halo, _bye)
	_bye_label = _make_text(_serif, OFFER_FONT, 0.0025, Color(COL_INK, 0.0), LAYER_OFFER)
	_bye_label.text = text
	_bye.add_child(_bye_label)
	_bye_age = 0.0
	_bye_to = 0.0
	_bye_shown = 0.0
	_bye_go = -1.0
	_bye_stays = false


## The player is looking down, at the floor.
func farewell_aim() -> bool:
	return _bye != null and _bye_go < 0.0 and _has_camera() and -camera.global_basis.z.y < -0.57


func farewell_send(amount: float) -> void:
	_bye_to = clampf(amount, 0.0, 1.0)


## Down through the floor. stays: it lies there, and is not gone.
func farewell_go(seconds: float = 3.0, stays: bool = false) -> void:
	if _bye == null or _bye_go >= 0.0:
		return
	_bye_go = 0.0
	_bye_for = maxf(seconds, 0.1)
	_bye_from = _bye.position
	_bye_stays = stays
	while _bye != null and _bye_go >= 0.0 and _bye_go < _bye_for:
		await get_tree().process_frame


## Everything you said, in the air round you.
## shown false: it is all there, and nobody sees it until it burns.
func words_hang(lines: PackedStringArray, shown: bool = true) -> void:
	_clear_said()
	_said_shown = shown
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	var yaw := _yaw_of(-camera.global_basis.z) if _has_camera() else 0.0
	for i in lines.size():
		var w := Said.new()
		w.text = lines[i]
		# evenly round, the longest way from the last one, and never where the row will be
		var a := wrapf(TAU * 0.381966 * i + 0.62, -PI, PI)
		var up := lerpf(-0.22, 0.62, fposmod(i * 0.7548777, 1.0))
		if absf(a) < 0.62 and absf(up) < 0.24:
			up = 0.3 + absf(up)
		# nor in front of the way out
		if not shown and absf(angle_difference(yaw + a, _yaw_of(Vector3(-eye.x, 0, HALL_Z0 - eye.z)))) < 0.46:
			up = maxf(0.52, 0.3 + absf(up))
		var far := lerpf(3.2, 6.5, fposmod(i * 0.5698403, 1.0))
		w.home = eye + Vector3(-sin(yaw + a) * cos(up), sin(up), -cos(yaw + a) * cos(up)) * far
		w.home.y = maxf(w.home.y, 0.35)
		w.right = a < 0.0
		w.goes = clampf(1.0 - (absf(a) + 0.25 * absf(up)) / (PI + 0.155), 0.0, 1.0)
		w.label = _make_text(_font, 64, 0.0024 * lerpf(1.0, 1.35, (far - 3.2) / 3.3), Color(COL_INK, 0.0), LAYER_OFFER)
		w.label.text = w.text
		w.label.position = w.home
		add_child(w.label)
		_said.append(w)
	_said_t = -1.0
	_said_age = 0.0


## They go, from the far edges in: what is behind you first, what is in front of you last.
func words_burn(seconds: float = 9.0) -> void:
	if _said.is_empty():
		return
	_said_t = 0.0
	_said_for = maxf(seconds, 0.5)
	while not _said.is_empty() and _said_t >= 0.0:
		await get_tree().process_frame


func words_left() -> int:
	return _said.size()


## The one the player is looking at, or "". It can be held on to. It does not help.
func words_aimed() -> String:
	if not _has_camera():
		return ""
	var best := deg_to_rad(9.0)
	var text := ""
	for w in _said:
		var off := (-camera.global_basis.z).angle_to(w.label.position - camera.global_position)
		if off < best:
			best = off
			text = w.text
	return text


## One more number, small, in a row in front of you. "" leaves a place empty.
func row_add(text: String) -> void:
	if _row_n == 0:
		_clear_row()
		var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
		var yaw := _yaw_of(-camera.global_basis.z) if _has_camera() else 0.0
		_row_basis = Transform3D(Basis(Vector3.UP, yaw), eye + Vector3(-sin(yaw), 0, -cos(yaw)) * 2.7 + Vector3(0, -0.06, 0))
	var place := _row_n
	_row_n += 1
	if text == "":
		return
	const PIXEL := 0.00165
	var w := RowWord.new()
	var wide := _serif.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	for i in text.length():
		var x := _serif.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		var own := _serif.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		var along := (place - (ROW_PLACES - 1) * 0.5) * ROW_PITCH + (x + own * 0.5 - wide * 0.5) * PIXEL
		var l := _make_text(_serif, 96, PIXEL, Color(COL_INK, 0.0), LAYER_OFFER)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.text = text[i]
		l.basis = _row_basis.basis
		l.position = _row_basis * Vector3(along, 0, 0)
		add_child(l)
		w.letters.append(l)
		w.at.append(along / ROW_PITCH + (ROW_PLACES - 1) * 0.5 + 0.5)
	_row.append(w)


## They go from the left, at one pace. The pace is the same over the empty place.
func row_burn(each: float = 0.9) -> void:
	if _row_n == 0:
		return
	_row_t = 0.0
	_row_each = maxf(each, 0.05)
	while _row_t >= 0.0 and _row_t < _row_each * _row_n + 0.5:
		await get_tree().process_frame


## Where the burning is, in places from the left: 5.0 to 6.0 is the sixth.
func row_burning() -> float:
	return _row_t / _row_each if _row_t >= 0.0 else -1.0


## Lights on the far wall, to be counted. index 0..6, from the left.
func count_light(index: int) -> void:
	if index >= 0 and index < _cl_age.size() and _cl_age[index] < 0.0:
		_cl_age[index] = 0.0
		_cl_seen[index] = 0.0
		_cl_left = 1.0
		_cl_out = 0.0


## It has been looked at, for as long as it takes to count it.
func count_light_seen(index: int) -> bool:
	return index >= 0 and index < _cl_seen.size() and _cl_seen[index] >= 0.25


func count_lights_clear(seconds: float = 0.8) -> void:
	_cl_out = 1.0 / maxf(seconds, 0.001)


## Up out of the room, through the ceiling. Two rooms with a light in each, and the
## corridor with everyone still standing in it. Hold. Then back, and there are hundreds.
func last_picture(rise: float = 8.0, hold: float = 4.0, back: float = 10.0) -> void:
	_lp_times = Vector3(maxf(rise, 0.1), hold, maxf(back, 0.1))
	_lp_from = camera.global_transform if _has_camera() else Transform3D(Basis.IDENTITY, Vector3(0, EYE, -58))
	_lp_t = 0.0
	_lp_cam.global_transform = _lp_from
	_lp_cam.make_current()
	var spots := PackedVector3Array()
	var uv := PackedVector2Array()
	for at: Vector3 in REMAIN_POS:
		spots.append(at + Vector3(0, EYE, 0))
		uv.append(Vector2(0, 1))
	for r in _left:
		spots.append(r.pos + Vector3(0, EYE, 0))
		uv.append(Vector2(0, 1))
	_lp_reds.mesh = _array_mesh(Mesh.PRIMITIVE_POINTS, spots, uv)
	set_fog(0.07, rise)
	set_neighbour(true)
	while _lp_t >= 0.0 and _lp_t < _lp_times.x + _lp_times.y + _lp_times.z:
		await get_tree().process_frame


func _leave_picture() -> void:
	if _lp_t >= 0.0 and is_instance_valid(camera) and camera.is_inside_tree():
		camera.make_current()
	_lp_t = -1.0
	_lp_root.visible = false


## You walked into the black yourself. Nothing of the hall is left, and there is a light
## wherever you look, for as long as you look.
func outside_begin() -> void:
	outside_end()
	_more.first_off()
	_os_on = true
	_os_root.visible = true
	_os_back.visible = false
	_os_n = 0
	_os_total = 0
	_os_born.clear()
	_os_aged = 0
	_os_mm.visible_instance_count = 0
	_os_acc = 0.0
	if _has_camera():
		_os_view = camera.global_basis.get_rotation_quaternion()
		_os_step = camera.global_position
		_leave_self()
		_os_mask = camera.cull_mask
		camera.cull_mask = OUTSIDE_LAYER


func outside_end() -> void:
	if _os_mask != 0 and is_instance_valid(camera):
		camera.cull_mask = _os_mask
	_os_mask = 0
	_os_on = false
	_os_root.visible = false
	_os_where = "all"
	if _more:
		_more.rows_on = false
		_more.near_off()
	_os_back_on = false
	_os_shut_t = -1.0


## How many lights there have been.
func outside_lights() -> int:
	return _os_total


## Two small rooms, a long way back toward where you came from. alive: next door is out on
## the open floor in front of them. Otherwise its room is dark, and yours is still lit.
func outside_behind(alive: bool) -> void:
	var you := camera.global_position if _has_camera() else Vector3(0, EYE, OUT_Z)
	_os_back_on = true
	_os_alive = alive
	_os_back.position = Vector3(you.x, 0, you.z + OUTSIDE_BACK)
	_os_shut_t = -1.0


## Its note: it is a little brighter for as long as that lasts.
func outside_blink() -> void:
	_os_blink = _clock


func outside_seen_behind() -> bool:
	if not _os_back_on or not _has_camera():
		return false
	var at := _os_next.global_position if _os_alive else _os_back.global_position
	return (-camera.global_basis.z).angle_to(at - camera.global_position) < deg_to_rad(12.0)


## Alive: their light comes off your empty room, takes its time, and finds it. Gone: the
## light in your room goes out.
func outside_shut(seconds: float = 9.0) -> void:
	_os_shut_t = 0.0
	_os_shut_for = maxf(seconds, 0.5)
	while _os_on and _os_shut_t >= 0.0 and _os_shut_t < _os_shut_for:
		await get_tree().process_frame


func _clear_said() -> void:
	for w in _said:
		w.label.queue_free()
	_said.clear()
	_said_t = -1.0


func _clear_row() -> void:
	for w in _row:
		for l in w.letters:
			l.queue_free()
	_row.clear()
	_row_n = 0
	_row_t = -1.0
	_row_ember.visible = false


## What stands here is here again.
func _draw_back() -> void:
	if not _undrawn:
		return
	_undrawn = false
	for r in _remains:
		_apply_attention(r)
		r.label.visible = true


func _clear_finale() -> void:
	_leave_picture()
	outside_end()
	_fin_on = false
	_fin_p = 1.0
	_fin_to = 1.0
	_draw_back()
	_gray = 1.0
	_gray_to = 1.0
	_rl = 1.0
	_rl_to = 1.0
	_lean_t = -1.0
	_nb_clear = false
	_nd_on = false
	_nd_p = 0.0
	_rooms = 0.0
	_rooms_to = 0.0
	_far_t = -1.0
	_x_now = ""
	_sq_amount = 0.0
	_sq_to = 0.0
	farewell("")
	_clear_said()
	_clear_row()
	for i in _cl_age.size():
		_cl_age[i] = -1.0
		_cl_seen[i] = 0.0
	_cl_left = 1.0
	_cl_out = 0.0
	_update_finale(0.0)


# ---------- the second half ----------
# docs/PART15_world.md has all of it. With 0 seconds everything here is done in the same frame.

## What has just been said is so already in this frame: nothing moves on, everything is shown.
func _now() -> void:
	if _more == null or not _more.is_inside_tree():
		return
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	_update_pedestals(0.0)
	_update_hung(0.0)
	_update_next_door(0.0)
	_update_the_gaze(0.0)
	_update_outside(0.0)
	_update_trade(0.0)
	_update_catch(0.0)
	_update_review(0.0)
	_update_finale(0.0)
	_update_area(0.0)
	_update_terminal(0.0)
	_more.tick(0.0)
	_update_under(0.0, eye)


func _clear_more() -> void:
	_way_on = false
	_way = 0.0
	_fw = 0.0
	_fw_from = 0.0
	_fw_to = 0.0
	_fw_t = _fw_for
	far_way(HALL_Z0 - OUT_Z)
	_square_only = false
	_nb_still = false
	_nb_white = false
	_nb_edge_t = -1.0
	_nb_mid = false
	_nb_lies_on = false
	_nb_lies = 0.0
	_nb_left = false
	_nf_stays = false
	_nf_up = 0.0
	_nr_dark_on = false
	_nr_dark = 0.0
	_catch_how = ""
	_catch_white = false
	_ped_looked = false
	_un_on = true
	_un = 1.0
	_ur = ""
	_ur_read = null
	_uo_t = -1.0
	_one_yellow = 0.0
	for u in _under:
		u.out_at = -1.0
		u.letters = -1
	_said_shown = true
	_os_where = "all"
	_words_where = "wall"
	_white_now = 0.0
	_white_dot.visible = false


func _in_square() -> bool:
	return _has_camera() and WORK_AREA.has_point(Vector2(camera.global_position.x, camera.global_position.z))


## Its walls, covered in small 0s and 1s. They are there from the start; false: bare.
func next_marks(on: bool, seconds: float = 0.0) -> void:
	_more.marks_on = on
	_more.marks_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_more.marks_p = float(on)
		_now()


## Its light keeps as still as a light can.
func next_still(on: bool) -> void:
	_nb_still = on


## Everything of next door turns white. With seconds: from the top down, a level edge, white
## above it and yellow under it. What it lights turns when the edge gets to the floor.
func next_white(on: bool, seconds: float = 0.0) -> void:
	if not on:
		_nb_mid = false
	_nf_stays = _nf_stays and not on
	if on == _nb_white and seconds > 0.0:
		return
	_known = true
	_known_shown = 1.0
	_nb_white = on
	_nb_edge_for = maxf(seconds, 0.001)
	_nb_edge_t = 0.0 if seconds > 0.0 else -1.0
	if seconds <= 0.0:
		_now()


## To the exact middle of its room. One line, one speed, and it stops there.
func next_middle(seconds: float = 1.2) -> void:
	_choose_index = -1
	_nb_lies_on = false
	_nb_mid = true
	_nb_mid_t = 0.0 if seconds > 0.0 else 1.0
	_nb_mid_for = maxf(seconds, 0.001)
	_nb_mid_from = _next_light.position
	if seconds <= 0.0:
		_now()
		return
	while _nb_mid and _nb_mid_t < _nb_mid_for and is_inside_tree():
		await get_tree().process_frame


## Its light goes down to the floor, against the wall between you, and is half as bright.
func neighbour_lies(on: bool, seconds: float = 2.0) -> void:
	if on and not _nb_lies_on:
		_nb_mid = false
		_nf_stays = false
		_nb_lies = 0.0
		_nb_lies_from = _next_light.position
		_nb_lies_at = Vector3(-12.95, 0.36, clampf(_next_light.position.z, -66.5, -61.5))
	_nb_lies_on = on
	_nb_lies_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_nb_lies = float(on)
		_now()


## One of its own goes down under its floor, and stays there.
func next_under(on: bool, seconds: float = 1.2) -> void:
	_more.next_under(on, seconds)
	if seconds <= 0.0:
		_now()


func next_room_dark(on: bool) -> void:
	_nr_dark_on = on


## Solid: a wall, like the others. There is nothing behind it that anybody could see.
func left_wall(solid: bool, seconds: float = 0.0) -> void:
	_more.solid_to = float(solid)
	_more.solid_rate = 1.0 / maxf(seconds, 0.001)
	if _gift and _gift_go < 0.0:
		_gift_from.x = -10.9 if solid else -11.25
	if seconds <= 0.0:
		_more.solid = _more.solid_to
		_now()


## A line of its light under the wall.
func wall_line(level: float, seconds: float = 1.0) -> void:
	_more.line_to = clampf(level, 0.0, 1.0)
	_more.line_rate = absf(_more.line_to - _more.line) / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_more.line = _more.line_to
		_now()


## The hall is back, all of it, in this frame, as it is by day: the floor, your square, next
## door's room, both names, and what goes between you. Nothing under your floor has changed.
func hall_whole() -> void:
	_fin_on = false
	_fin_p = 1.0
	_fin_to = 1.0
	_fin_rate = 0.0
	_draw_back()
	_path_open = true
	_floor_on = true
	_path.node.visible = true
	_gray = 1.0
	_gray_to = 1.0
	set_night(false, 0.0)
	_nb_dead = false
	_nb_end = -1.0
	_nb_clear = false
	_nb_left = false
	_next_on = true
	_next_shown = 1.0
	_labs_on = true
	_labs = 1.0
	_trade_on = true
	_trade_shown = 1.0
	_area_on = true
	_area_shown = 1.0
	_fade_floor(_floor, true, 10.0)
	_fade_floor(_path_floor, true, 10.0)
	_area_snap = true
	_now()


# their light

## How hard it presses: 0, as it lies there today, to 1, a circle a metre across. Coming down
## to less than 0.3 it is getting off you.
func gaze_press(amount: float, seconds: float) -> void:
	_more.gaze_press(amount, seconds)


## On both rooms at once. No white, no flash: it is simply on both of you.
func gaze_rooms(on: bool, seconds: float) -> void:
	if on:
		_ml_on = false
		_gaze_state = "both"
		_gaze_left = 0.0
		_gaze_far = GAZE_ON
		_nw_to = 1.0
		_nw_rate = 1.0 / maxf(seconds, 0.001)
		_rl = 0.0
		_rl_to = 1.0
		_rl_rate = _nw_rate
		if seconds <= 0.0:
			_rl = 1.0
			_nw_level = 1.0
	elif _gaze_state == "both":
		gaze("on" if seconds < 0.0 else "away", maxf(seconds, 0.0))
		_nw_to = 0.0
		_nw_rate = 1.0 / maxf(seconds, 0.001)
		if seconds <= 0.0:
			_nw_level = 0.0
	if seconds <= 0.0:
		_now()


## It goes as far as the wall between you, and stands there. It is on neither of you.
func gaze_wall(seconds: float) -> void:
	_spot_from = camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	_wall_spot = Vector3(-HALL_X, 0, clampf(_spot_from.z, -62.5, -61.0))
	_gaze_state = "wall"
	_gaze_left = maxf(seconds, 0.0)
	_spot_for = maxf(seconds, 0.001)
	_gaze_amount = 0.0
	_gaze_pinned = 0.0
	_nw_to = 0.0
	_nw_rate = 2.0
	if seconds <= 0.0:
		_nw_level = 0.0
		_now()


## Down on the word that came up out of the floor, and there it stays.
func gaze_word(seconds: float) -> void:
	var at := Vector3(0, 0, -61)
	if not _hung.is_empty():
		at = _hung[0].to
		if _hung[0].thins and _has_camera():
			at = camera.global_position.lerp(at, _more.wall_near(camera.global_position))
	_more.gaze_word(at, seconds)


## Down through your floor, all the way. Then it is not up here any more.
func gaze_down(seconds: float) -> void:
	_more.gaze_down(seconds)
	if seconds <= 0.0:
		_now()


# the far wall, and the way out

## It slides open from the middle. Behind it there is nothing. It can stand still anywhere.
func far_wall(open: float, seconds: float = 1.5) -> void:
	_fw_from = _fw
	_fw_to = clampf(open, 0.0, 1.0)
	_fw_t = 0.0
	_fw_for = maxf(seconds, 0.001)
	if seconds <= 0.0:
		_fw = _fw_to
		_fw_t = _fw_for
		_now()


## You may go. While this is off nobody gets out, however far the wall is open.
func way(on: bool, seconds: float = 2.0) -> void:
	_way_on = on
	_way_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		_way = float(on)
		_now()


## How far it is from the wall to the edge of the black.
func far_way(length: float) -> void:
	_out_z = HALL_Z0 - clampf(length, 4.0, 126.0)
	for m in _roomy:
		m.set_shader_parameter("way_edge", _out_z)
	_out_way_mat.set_shader_parameter("edge", _out_z)


func way_edge() -> Vector3:
	return Vector3(0, 0, _out_z)


## 0 in your square, 1 at the edge.
func way_part() -> float:
	if not _has_camera():
		return 0.0
	return clampf((camera.global_position.z - WORK_AREA.position.y) / (_out_z - WORK_AREA.position.y), 0.0, 1.0)


# next door

## It comes through the wall. It is as tall as you are, and it is never still.
func tall_come(seconds: float = 4.0) -> void:
	_nb_left = true
	_known = true
	await _more.tall_come(seconds)


func tall_past(seconds: float) -> void:
	await _more.tall_past(seconds)


## Along the hall: 0 beside you, 1 the edge.
func tall_to(part: float, seconds: float) -> void:
	await _more.tall_to(part, seconds)


func tall_turn() -> void:
	_more.tall_turn()


func tall_back() -> void:
	await _more.tall_back()


func tall_edge() -> void:
	await _more.tall_edge()


func tall_go(seconds: float) -> void:
	_nb_left = true
	await _more.tall_go(seconds)


## From the edge: one step too far, over it. A stop. Then back, all the way, and it stands in front of
## you, behind the big word. Your square is yellow for as long as it does. The lights, the rooms and the signs
## round the hall make way for it as it comes, and stay away until reset().
func tall_return(seconds: float = 5.0) -> void:
	_nb_left = true
	await _more.tall_return(seconds)


func tall_position() -> Vector3:
	return _more.tall_position()


## Up to six short lines round it, facing you. lines_go() takes the first one first.
func lines_round(lines: PackedStringArray, seconds: float = 1.2) -> void:
	_more.lines_round(lines, seconds)


func lines_go(seconds: float = 8.0) -> void:
	await _more.lines_go(seconds)


## The corners of those lines, in the world, for whoever has to keep off them. None: [].
func lines_points() -> Array:
	return _more.lines_points()


## Its light gets up and is as tall as you, inside its own room, and comes to the wall. The wall is
## clear for as long as it stands there, and it is opposite you wherever you go along it.
func next_stands(on: bool, seconds: float = 2.5) -> void:
	await _more.next_stands(on, seconds)


## While on, nobody goes further than the small light at the edge.
func way_block(on: bool) -> void:
	_more.way_blocked = on


## From the edge, looking back: yours, dark, and next door's, with next door in their light.
func rooms_behind(on: bool, seconds: float = 1.5) -> void:
	_more.rooms_behind(on, seconds)


## Yellow light comes up the road from behind you, passes you, and is gone.
func way_glow(seconds: float = 2.5) -> void:
	_more.way_glow(seconds)


## 0: only yours. 1: one on either side. 2: and the ones beyond those. 3: all of them.
func rooms(step: int, seconds: float) -> void:
	_more.rooms(step, seconds)


func rooms_go(seconds: float) -> void:
	_more.rooms_go(seconds)


# LAB 1 and LAB 2, at the wall

## They come up out of the floor, and go back down. After a cut (set_night with 0 seconds) they
## are simply not there any more.
func answers(on: bool, seconds: float = 1.3) -> void:
	_more.answers_on = on
	_more.answers_rate = 1.0 / maxf(seconds, 0.001)
	_ped_hot = -1
	if on:
		_ped_on = false
	else:
		_choose_index = -1
	if seconds <= 0.0:
		_more.answers_rise = float(on)
		_now()


func answer_looked() -> int:
	return _more.answer_looked()


## You are in your square, and there you stay.
func square_only(on: bool) -> void:
	_square_only = on


# their screen

func sheet(on: bool, lines: PackedStringArray = PackedStringArray(), seconds: float = 1.0) -> void:
	if not on:
		_term_reach = 0.0
		_term_drain = 0.0 if seconds <= 0.0 else _term_drain
	_more.sheet(on, lines, seconds)


func sheet_open(on: bool, seconds: float = 0.6) -> void:
	_more.sheet_open(on, seconds)


func sheet_near() -> bool:
	return _more.sheet_near()


# outside

func rows(yaw: float, seconds: float = 3.0) -> void:
	_os_ahead = Vector3(-sin(yaw), 0, -cos(yaw)) if _os_where == "all" else _os_ahead
	_more.rows(yaw, seconds)


func rows_seen() -> bool:
	return _more.rows_seen()


## Where the yellow one is. After rows_middle it is where it was, and nothing shows it.
func rows_place() -> Vector3:
	return _more.rows_place()


func rows_light(on: bool) -> void:
	_more.rows_beam_on = on


func rows_flare() -> void:
	_more.rows_flare()


func rows_white(seconds: float) -> void:
	_more.rows_white(seconds)


func rows_middle(seconds: float) -> void:
	_more.rows_middle(seconds)


## In that direction: next door's room, as close as it was at the wall, and next door in it.
func near_rows(yaw: float, seconds: float = 2.0) -> void:
	_more.near_rows(yaw, seconds)


func near_rows_seen() -> bool:
	return _more.near_rows_seen()


## As bright as it can be, and it stays so.
func near_bright(seconds: float = 1.2) -> void:
	_more.near_bright(seconds)


## Yellow to white, from the top down.
func near_white(seconds: float = 4.0) -> void:
	await _more.near_white(seconds)


## Only a light now. Straight to the exact middle of its room.
func near_middle(seconds: float = 2.0) -> void:
	await _more.near_middle(seconds)


## All of them go away from you, until there are hundreds of small white lights, and nobody can say which it was.
func rows_away(seconds: float = 7.0) -> void:
	await _more.rows_away(seconds)


## "behind": from now on they only come behind you, as you are standing at this moment.
func outside_lights_where(where: String) -> void:
	_os_where = where
	if _has_camera():
		var yaw := _yaw_of(-camera.global_basis.z)
		_os_ahead = Vector3(-sin(yaw), 0, -cos(yaw))


# the first minute, once more

func first_lights(on: bool, rate: float = 6.0) -> void:
	_more.first_lights(on, rate)


func last_light(seconds: float = 2.6) -> void:
	await _more.last_light(seconds)


func lights_hold(on: bool) -> void:
	_more.held = on


## A yellow one that you did not look into being: too far, a stop, and back to your left. There it waits.
func last_light_left(seconds: float = 2.0) -> void:
	await _more.last_light_left(seconds)


func last_light_looked() -> bool:
	return _more.last_light_looked()


## You did not turn to it: it comes to where you look.
func last_light_come(seconds: float = 1.2) -> void:
	await _more.last_light_come(seconds)


## It is this word now, right where it is.
func last_light_word(text: String, seconds: float = 0.5) -> void:
	_more.last_light_word(text, seconds)


# words

## Up out of the floor, bigger than any before it, between you and the way out. With before_you, and if you
## are looking somewhere else than at the way out: in the middle of what you see at that moment.
func word_rise(text: String, seconds: float = 0.6, before_you: bool = false) -> void:
	_clear_hung()
	if text == "":
		return
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	_more.word_place(before_you)
	var out: Vector3 = _more._word_ahead(eye)
	var h := Hung.new()
	h.word = text
	h.pixel = 0.0074
	h.half = _serif.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x * h.pixel * 0.5
	h.to = Vector3(eye.x, 1.06, eye.z) + out * 2.7          # low enough to see over it who is behind
	h.from = Vector3(h.to.x, UNDER_DEPTH, h.to.z)
	h.up_for = maxf(seconds, 0.001)
	_make_hung(h, eye, h.pixel / (OFFER_PIXEL * 1.12))
	_more.thin_letters(h)
	if seconds <= 0.0:
		h.age = 1.0
		_now()


## The word of word_rise() gets thinner: 1 as it stands, 0 gone. All its letters together, and they stay white.
## Nothing breaks off it, that is what hold_word_set() does.
func word_thin(amount: float) -> void:
	for h in _hung:
		if h.thins:
			h.thin = clampf(amount, 0.0, 1.0)


## Its first letter: 1, a capital twice as tall as the others. 0: as it was.
func hold_word_grow(index: int, amount: float, seconds: float) -> void:
	if index < 0 or index >= _hung.size():
		return
	var h := _hung[index]
	h.grow_from = h.grow
	h.grow_to = clampf(amount, 0.0, 1.0)
	h.grow_t = 0.0
	h.grow_for = maxf(seconds, 0.001)
	if seconds <= 0.0:
		h.grow = h.grow_to
		h.grow_for = 0.0
		_now()
		return
	while _hung.has(h) and h.grow_for > 0.0 and is_inside_tree():
		await get_tree().process_frame


## Out of the wall and down through the floor, to the light it was missing from.
func word_down(text: String, to_word: String, seconds: float = 2.6) -> void:
	await _more.word_down(text, _under_named(to_word), seconds)


func _under_named(word: String) -> UnderLight:
	for u in _under:
		if u.word.to_lower() == word.to_lower():
			return u
	return null


# your hidden lights

func under_names(on: bool) -> void:
	_un_on = on
	if not on:
		_un = 0.0
	if on:
		for u in _under:
			u.letters = -1


## "wall": in a row at the foot of the left wall. "ahead": in a row from your feet to the far
## wall. "": round your feet again.
func under_row(where: String, seconds: float = 1.5) -> void:
	_ur = where if where in ["wall", "ahead"] else ""
	_ur_read = null
	_more.creep_waits(_ur == "ahead" and seconds > 0.0)
	_ur_t = 0.0 if seconds > 0.0 else 1.0
	_ur_for = maxf(seconds, 0.001)
	_ur_from = camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	for u in _under:
		u.row_from = u.root.position
		if seconds <= 0.0:
			u.age = maxf(u.age, SINK_SECONDS + 1.5)
	if seconds <= 0.0:
		_now()


## What is written on the screen, every frame, as Rect2 in the pixels of Camera3D.unproject_position.
## A name round your feet gives way to it. Nothing there: an empty array.
func names_keep_off(rects: Array) -> void:
	var there: Array[Rect2] = []
	var ages := PackedFloat32Array()
	for r: Rect2 in rects:
		if not r.has_area():
			continue
		var age := 0.0
		for k in _name_off.size():
			# the same words as in the last frame, though next door's move as you turn
			var was := _name_off[k]
			if was.grow(6.0).encloses(r) or was.size.distance_to(r.size) < 6.0 and was.position.distance_to(r.position) < 90.0:
				age = maxf(age, _name_off_age[k])
		there.append(r)
		ages.append(age)
	_name_off = there
	_name_off_age = ages


## What the HUD's words are never on, for hud.words_keep_off(): in the pixels of Camera3D.unproject_position(),
## each always at the same index, and without area while it is not there or behind you.
## 0: next door's head and shoulders, where it stands close. 1: the big word, its letters. 2 to 7: the lines of
## lines_round(). 8, 9: the two rooms of rooms_behind(), yours and next door's.
func keep_off_rects() -> Array:
	return _more.keep_off_rects()


## All of next door, from head to foot. No area when it is not close.
func keep_off_whole() -> Rect2:
	return _more.keep_off_whole()


## Where the lights of the row at the wall lie, for hud.keep_clear_from(). No row there: empty.
func under_row_points() -> Array:
	if _ur != "wall":
		return []
	return _under.map(func(u: UnderLight) -> Vector3: return _row_place(u) + Vector3(0, UNDER_DEPTH, 0))


## The word is back beside the light you are looking at: next door reads out one of them, and
## you may have been looking at any. Never the yellow one, and never one that has its word.
func under_name_back(word: String, seconds: float = 1.2) -> void:
	var its := _under_named(word)
	if its == null or its.yellow:
		return
	var u := its
	if _has_camera():
		var best := INF
		for other in _under:
			if other.yellow or other.named or other.hole or other.letters >= 0 or its.named:
				continue
			var off := (-camera.global_basis.z).angle_to(other.root.position - camera.global_position)
			if off < best:
				best = off
				u = other
	if u != its:
		its.word = u.word
		u.word = word
		_show_name(its)
	u.letters = 0 if seconds > 0.0 else -1
	u.named = seconds <= 0.0
	if seconds <= 0.0:
		_ur_read = u
		_now()
		return
	var t := 0.0
	var last := _clock
	while _under.has(u) and u.letters >= 0 and is_inside_tree():
		t += _clock - last
		last = _clock
		u.letters = mini(int(t / seconds * (word.length() + 1)), word.length())
		if t >= seconds:
			u.letters = -1
			u.named = true
			_ur_read = u
			break
		await get_tree().process_frame


## What it was called is gone, and there is a line where it stood.
func under_hole(word: String, on: bool) -> void:
	var u := _under_named(word)
	if u:
		u.hole = on
		_show_name(u)


## Up through the floor, past your face, and away over your head.
func under_rise(word: String, seconds: float = 2.2) -> void:
	var u := _under_named(word)
	if u:
		await _more.under_rise(u, seconds)


## The ones that are left go out one at a time. The yellow one is last.
func under_out(seconds: float) -> void:
	if _under.is_empty():
		return
	if seconds <= 0.0:
		for u in _under:
			_free_under(u)
		_under.clear()
		_uo_t = -1.0
		return
	var order: Array[UnderLight] = []
	for u in _under:
		if not u.yellow:
			order.append(u)
	for u in _under:
		if u.yellow:
			order.append(u)
	_uo_each = minf(0.6, seconds / order.size())
	for i in order.size():
		order[i].out_at = (seconds - _uo_each) * (float(i) / maxf(order.size() - 1, 1) if order.size() > 1 else 1.0)
	_uo_t = 0.0


## One thin line under the floor, as wide as the hall, from the far wall toward you. It stops
## a step from the yellow one.
func search_creep(seconds: float = 8.0) -> void:
	await _more.search_creep(seconds)


func search_back(seconds: float = 3.0) -> void:
	await _more.search_back(seconds)


## Where what next door says belongs now: "wall", "tall" or "way", "stands" when it stands at the wall,
## "near" outside. With the last three it is over its head, or beside it, and never on it.
func words_from(where: String) -> void:
	_words_where = where
	_more.words_beside = false


func words_at() -> Vector3:
	if _words_where == "stands" and _more.back_fig.visible and _more.back_p > 0.3:
		return _more.by_head(_more.back_place(), _more.BACK_TALL)      # you look back at it from the edge
	if _words_where == "stands" and _more._stands():
		return _more.by_head(_more.tall_at, _more.tall_big, true)       # over it is LAB 1
	if _words_where == "near" and _more.near_on:
		return _more.by_head(_more.near_place(), 1.0)
	if _words_where == "tall" and _more.tall_near:
		return _more.by_head(_more.tall_at, 1.12)
	if _words_where == "tall" and _more.tall_now != "":
		return _clear_over(tall_position() + Vector3(0, 0.2, 0))
	if _words_where == "way" and _catch_now != "":
		return _clear_over(Vector3(_catch_at.x, 0.35, _catch_at.z))
	return Vector3(-HALL_X, 1.35, _next_light.position.z)


## For hud.spare_light(): its light is there, where its words are. Not when it is tall or on the way: there the words are clear of it.
func next_light_seen() -> bool:
	return _words_where == "wall" and _more.solid < 0.5 and _next_light.is_visible_in_tree()


## So far above it, from here, that a line of words with the dark round it does not touch it.
func _clear_over(at: Vector3) -> Vector3:
	var far := 4.0
	if _has_camera():
		far = maxf(-(camera.global_transform.affine_inverse() * at).z, _flat_distance(camera.global_position, at) * 0.6)
	return at + Vector3(0, 0.17 * maxf(far, 0.5), 0)


# ---------- each frame ----------

func _write_thought(i: int) -> void:
	_thought_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _thoughts[i]))
	_age_thought(i)


func _age_thought(i: int) -> void:
	var gone := maxf(0.0, _clock - _thought_end[i]) if _thought_end[i] > 0.0 else 0.0
	_thought_mm.set_instance_custom_data(i, Color(minf(_clock - _thought_born[i], 6.0), minf(gone, 4.0), 0, 0))


func _update_thoughts() -> void:
	_thought_mat.set_shader_parameter("clock", _clock)
	for i in _thoughts.size():
		if i < _thoughts_going or _clock - _thought_born[i] < 6.5:
			_age_thought(i)
	if _thoughts_going == 0 or _clock < _thoughts_done_at:
		return
	# thoughts from while they were going out stay
	_thoughts = _thoughts.slice(_thoughts_going)
	_thought_born = _thought_born.slice(_thoughts_going)
	_thought_end = _thought_end.slice(_thoughts_going)
	_thoughts_going = 0
	for i in _thoughts.size():
		_write_thought(i)
	_thought_mm.visible_instance_count = _thoughts.size()


func _update_sky(dt: float) -> void:
	_sky_opacity = move_toward(_sky_opacity, 1.0, dt / 4.0) if _sky_on else 0.0
	_sky.visible = _sky_opacity > 0.0
	_sky_mat.set_shader_parameter("opacity", smoothstep(0.0, 1.0, _sky_opacity) * (1.0 - 0.85 * _term_drain))
	if _gaze_state in ["away", "leaving", "turned"]:
		_sky_clock += dt            # they all go still while it is near
	_sky_mat.set_shader_parameter("clock", _sky_clock)


func _update_beyond(dt: float) -> void:
	if _beyond_t < 0.0:
		return
	_beyond_t += dt
	if _beyond_t >= _beyond_len:
		_beyond_t = -1.0
		_beyond.visible = false
		return
	_beyond.visible = true
	var amount := smoothstep(0.0, BEYOND_IN, _beyond_t) * (1.0 - smoothstep(_beyond_len - BEYOND_OUT, _beyond_len, _beyond_t))
	# the nearest first, then further and further out
	var front := 20.0 + 190.0 * smoothstep(0.0, BEYOND_IN * 1.6, _beyond_t)
	for m in _beyond_mats:
		m.set_shader_parameter("amount", amount)
		m.set_shader_parameter("front", front)


func _set_follow(on: bool) -> void:
	_follow = on
	_path.unseen = on
	_path.apply()
	_trail.visible = on
	_dust.visible = on
	_presence.fill(0.0)
	_visited.fill(0.0)
	_send_trail()


func _send_trail() -> void:
	for m in _trail_mats:
		m.set_shader_parameter("presence", _presence)
	_trail_mats[1].set_shader_parameter("visited", _visited)


func _place_trail(at: Vector3, tint: Vector3) -> void:
	_trail.position = at
	_dust.position = at
	for m in _trail_mats:
		m.set_shader_parameter("tint", tint)


func _update_trail(dt: float, eye: Vector3, fwd: Vector3) -> void:
	if not _follow:
		return
	var along := _path_at(eye)
	if _hall.p <= 0.0 and along > PATH_LENGTH - HALL_NEAR:
		_hall.reveal(3.2)
	var flat := Vector2(fwd.x, fwd.z).normalized()
	for i in TRAIL_CELLS:
		var at := _path_point(i)
		var to := Vector2(at.x - eye.x, at.z - eye.z)
		if i < 26:
			to.x *= 0.5
		var d := to.length()
		var facing := smoothstep(0.1, 0.8, flat.dot(to.normalized())) if d > 0.5 else 1.0
		var reach := lerpf(TRAIL_NEAR, TRAIL_AHEAD, facing)
		var want := 1.0 - smoothstep(reach - 2.5, reach + 0.5, d)
		# round a corner there is nothing yet, but for the first step of it
		if want > 0.0 and absf(i - along) > 2.0 and (i > 29 or along > 29.0) and not _clear_between(eye, at):
			want = 0.0
		# it comes nearest first, and lets go more slowly than it came
		var rate := lerpf(2.4, 0.9, clampf(d / TRAIL_AHEAD, 0.0, 1.0)) if want > _presence[i] else 0.45
		_presence[i] = move_toward(_presence[i], want, dt * rate)
		_visited[i] = maxf(_visited[i], _presence[i])
	_send_trail()
	_trail_mats[1].set_shader_parameter("clock", _clock)


## While it stands there the words sink a little, and come up white where its look is on them.
func _looked(at: Vector3) -> float:
	if _look_felt <= 0.0:
		return 1.0
	var to := Vector2(at.x - _look.x, at.z - _look.y)
	var way := Vector2(_look.z, _look.w)
	var along := to.dot(way)
	var wide := 1.3 + maxf(along, 0.0) * 0.17
	var on := (1.0 - smoothstep(wide - 0.3, wide + 0.1, absf(to.cross(way)))) * float(along > 0.0) * minf(_look_on, 1.0)
	return lerpf(1.0, lerpf(0.5, 1.0, on), minf(_look_felt, 1.0))


func _update_sign(dt: float) -> void:
	_sign_opacity = move_toward(_sign_opacity, 1.0 if _sign_on else 0.0, dt / 0.6)
	if _sign_on:
		_sign_p = minf(1.0, _sign_p + dt / 1.4)
	_sign.visible = _sign_opacity > 0.0
	var lit := _sign_opacity * clampf(_clarity, 0.6, 1.0)
	for l in _sign_letters:
		var along := l.position.x / _sign_half * 0.5 + 0.5
		l.modulate = Color(COL_WIRE.lerp(Color.WHITE, 0.75), _alpha(lit * _looked(l.global_position) * (1.0 - smoothstep(_sign_p * 1.2 - 0.2, _sign_p * 1.2, along))))


func _update_pedestals(dt: float) -> void:
	_ped_rise = move_toward(_ped_rise, 1.0 if _ped_on else 0.0, dt / 1.3)
	_ped_settle = move_toward(_ped_settle, 1.0 if _ped_legible else 0.0, dt * _ped_settle_rate)
	var y := lerpf(-1.3, 0.0, smoothstep(0.0, 1.0, _ped_rise))
	var bright := lerpf(1.0, _clarity, 0.8)
	if _ped_looked:
		_look_at_pedestals(dt)
	for i in _peds.size():
		var p := _peds[i]
		p.root.visible = _ped_rise > 0.0
		if not p.root.visible:
			continue
		p.root.position.y = y
		var settle := smoothstep(0.4, 0.75, _ped_each[i]) if _ped_looked else _ped_settle
		var sharp := smoothstep(0.4, 1.0, settle)
		var hot := i == _ped_hot
		var dim := 1.0 if _ped_hot < 0 else (1.0 if hot else 0.35)
		var lit := _help_light if i == help_light_index() else 0.0
		p.mat.set_shader_parameter("color", Color.WHITE if hot else COL_WIRE.lerp(COL_INK if _nb_new else COL_NEXT, 0.75 * lit))
		var look := _looked(p.root.position)
		p.mat.set_shader_parameter("energy", (1.5 if hot else 0.95) * bright * (look if look < 1.0 or _look_on <= 0.0 else 2.2))
		p.mat.set_shader_parameter("opacity", dim)
		p.beam_mat.set_shader_parameter("opacity", (0.5 + 0.2 * sin(_clock * 3.0)) if hot else 0.0)

		# every character is noise until its turn to settle
		var n := p.value.length()
		if settle <= 0.0:
			n = maxi(2, n)
		var text := ""
		for k in n:
			if settle >= 1.0 or settle > 0.35 + 0.6 * (k + 1.0) / (n + 1.0):
				text += p.value[k]
			else:
				text += _glyph(PED_GLYPHS, k + i * 17, int(_clock * 13.0 + k * 0.5 + i * 0.3))
		if p.label.text != text:
			p.label.text = text
		_keep_size(p.label, 0.0068, 1.85, 3.2)
		var haze := 0.42 + 0.2 * sin(_clock * 23.0 + i * 2.1) * sin(_clock * 7.3 + i)
		var c := COL_WIRE.lerp(Color.WHITE if hot else COL_INK, sharp)
		c.a = _alpha(lerpf(haze, 1.0, sharp) * dim * smoothstep(0.75, 1.0, _ped_rise) * look)
		p.label.modulate = c


## A word that stands in the hall does not get bigger on the screen once you are nearer than
## this. It also comes down a little, or it would be over your head.
func _keep_size(l: Label3D, pixel: float, y: float, from: float) -> void:
	var k := 1.0
	if _has_camera():
		k = clampf(_flat_distance(camera.global_position, l.global_position) / from, 0.1, 1.0)
	var size := pixel * k
	if l.pixel_size != size:
		l.pixel_size = size
		l.position.y = EYE + (y - EYE) * k + 0.14 * (1.0 - k)


## Seconds each has been looked at. Once is enough.
func _look_at_pedestals(dt: float) -> void:
	if not _has_camera() or _ped_rise < 0.8:
		return
	var best := -1
	var least := deg_to_rad(9.0)
	for i in _peds.size():
		var a := (-camera.global_basis.z).angle_to(_peds[i].label.global_position - camera.global_position)
		if a < least:
			least = a
			best = i
	for i in _peds.size():
		if i == best or _ped_each[i] >= 0.4:
			_ped_each[i] += dt
		else:
			_ped_each[i] = 0.0


func _update_door(dt: float) -> void:
	_door_open = move_toward(_door_open, 1.0 if _door_on else 0.0, dt / 1.6)
	_door.visible = _door_open > 0.0
	if not _door.visible:
		return
	var open := smoothstep(0.0, 1.0, _door_open)
	# an uneven breath, never quite repeating
	var breath := 1.0 + 0.05 * sin(_clock * 0.9) + 0.03 * sin(_clock * 2.3 + 1.0)
	var g := clampf(_door_glow * breath, 0.0, 1.0)
	_door_leaf.scale.x = maxf(0.02, open)
	_door_mat.set_shader_parameter("glow", g)
	_door_halo_mat.set_shader_parameter("opacity", open * lerpf(0.03, 0.55, g))
	_door_spill_mat.set_shader_parameter("opacity", open * lerpf(0.04, 0.6, g))
	_door_spill_mat.set_shader_parameter("reach", lerpf(3.0, 9.5, g))
	_door_spill_mat.set_shader_parameter("near_width", DOOR_W * open)
	_door_frame_mat.set_shader_parameter("opacity", open * lerpf(0.45, 1.0, g))
	_door_label.modulate.a = _alpha(open * lerpf(0.55, 1.0, g))
	if _has_camera():
		var toward := clampf(camera.global_position.z - DOOR_POS.z, -3.0, 3.0)
		_door_lean = lerpf(_door_lean, toward, 1.0 - exp(-dt * 0.8))
		_door_spill_mat.set_shader_parameter("lean", _door_lean)


func _looked_offer() -> Offered:
	if _ending or not _has_camera():
		return null
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	var side := camera.global_basis.x
	var best: Offered = null
	var best_a := INF
	for c in _offered:
		var to := c.root.position - eye
		var a := fwd.angle_to(to)
		# long words count along their whole width, not only at the middle
		var reach := clampf((fwd * to.length() - to).dot(side), -c.half_width, c.half_width)
		if (a < deg_to_rad(7.0) or fwd.angle_to(to + side * reach) < deg_to_rad(3.0)) and a < best_a:
			best = c
			best_a = a
	return best


func _clear_hung() -> void:
	_more.word_way = Vector3.ZERO
	for h in _hung:
		if is_instance_valid(h.root):
			h.root.queue_free()
	_hung.clear()
	_hung_leave = 0.0


func _update_hung(dt: float) -> void:
	_more.word_patch.visible = false
	if _hung.is_empty():
		return
	var there := 1.0
	if _hung_leave > 0.0:
		_hung_leave -= dt
		if _hung_leave <= 0.0:
			_clear_hung()
			return
		there = _hung_leave / _hung_leave_for
	var aim := hold_word_aim()
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, 0)
	var low_by: float = _more.word_low()         # next door is back, and stands behind it
	_more.word_patch.visible = low_by > 0.0 and is_instance_valid(_hung[0].root)
	if _more.word_patch.visible:
		_more.word_patch.global_transform = _hung[0].root.global_transform
		_more.word_patch_mat.set_shader_parameter("amount", _cover(0.8 * low_by * _hung[0].shown * there))
	for i in _hung.size():
		var h := _hung[i]
		if not is_instance_valid(h.root) or h.root.is_queued_for_deletion():
			continue
		h.age += dt
		h.hot = move_toward(h.hot, 1.0 if i == aim else 0.0, dt * 5.0)
		if h.grow_for > 0.0:
			h.grow_t += dt
			h.grow = lerpf(h.grow_from, h.grow_to, smoothstep(0.0, 1.0, clampf(h.grow_t / h.grow_for, 0.0, 1.0)))
			if h.grow_t >= h.grow_for:
				h.grow_for = 0.0
		var n := h.word.length()
		if h.sink >= 0.0:
			# it is let be: everything that is missing comes back, and down it goes
			h.sink += dt
			h.amount = maxf(h.amount, smoothstep(0.0, 0.55, h.sink / h.sink_for))
			if h.sink >= h.sink_for:
				var u := _spawn_under(h.word, h.root.position)
				u.concept = true
				u.tint = h.tint
				if h.yellow:
					_make_yellow(u)
				u.big = _make_text(_serif, OFFER_FONT, h.pixel, COL_INK, LAYER_OFFER)
				u.big.text = h.word
				u.root.add_child(u.big)
				h.root.queue_free()
				continue
		var was := h.shown
		h.shown = h.amount if h.dead < 0.0 else 0.0
		if dt > 0.0:
			h.rate = lerpf(h.rate, (h.shown - was) / dt, 1.0 - exp(-dt * 9.0))
		if h.dead >= 0.0:
			h.dead += dt
			if h.dead > 1.4:
				h.root.queue_free()
				continue
		var age := h.age * 1.1 / h.up_for
		var up := smoothstep(0.0, 1.0, clampf(age / 1.1, 0.0, 1.0))
		var pos := h.from.lerp(h.to, up)
		pos.y = lerpf(h.from.y, h.to.y, up) + 0.02 * sin(_clock * 0.8 + i * 1.7)
		if not h.wet and pos.y > 0.0:
			h.wet = true
			_ring_at(pos)
		if low_by > 0.0:
			var under: Vector3 = _more._word_ahead(eye) * 2.2
			pos = pos.lerp(Vector3(eye.x + under.x, 0.832, eye.z + under.z), low_by)      # and over the line with the key
		var by := 1.0
		if h.thins:
			by = _more.wall_near(eye)                # a wall is there: nearer and smaller, it looks the same
			pos = eye + (pos - eye) * by
		h.root.position = pos
		if pos.distance_to(eye) > 0.1:
			h.root.basis = Basis.looking_at(pos - eye, Vector3.UP) if absf((pos - eye).normalized().y) < 0.98 else h.root.basis.orthonormalized()
			if low_by > 0.0:
				h.root.basis = h.root.basis.scaled(Vector3.ONE * lerpf(1.0, 0.5, low_by))
			if by < 1.0:
				h.root.basis = h.root.basis.scaled(Vector3.ONE * by)
		var seen := smoothstep(0.1, 0.8, age) * there
		var losing := clampf(-h.rate * 7.0, 0.0, 1.0)
		var low := 1.0 - smoothstep(0.0, 0.6, h.shown)
		# gone: it flares once, comes apart and drops, and leaves nothing
		var burst := 1.0 - smoothstep(0.0, 0.7, h.dead) if h.dead >= 0.0 else 0.0
		for k in n:
			var st := clampf(h.shown * n - k, 0.0, 1.0)
			var l := h.letters[k]
			var g := h.ghosts[k]
			var shake := losing * (0.004 + 0.012 * low) + (1.0 - st) * 0.012 * float(st > 0.0)
			l.position = Vector3(h.xs[k] + shake * sin(_clock * 53.0 + k * 2.1), shake * sin(_clock * 47.0 + k * 4.7) + 0.05 * (1.0 - st) * losing, 0)
			var text := h.word[k]
			if st < 0.75 and h.rate < 0.0:
				text = _glyph(WORD_GLYPHS, k + i * 29, int(_clock * 18.0))
			if l.text != text:
				l.text = text
			var c := COL_INK.lerp(COL_FLAG if h.rate <= 0.0 else COL_WIRE, 1.0 - st)
			c = c.lerp(COL_FLAG, 0.35 * losing * low)
			l.modulate = Color(c, _alpha(seen * smoothstep(0.0, 0.5, st) * lerpf(0.8, 1.0, h.hot)))
			l.pixel_size = h.pixel * lerpf(1.0, 1.07, h.hot)
			if h.grow > 0.0:
				_grow(h, k, l)
			if h.dead >= 0.0:
				var fall := h.dead * h.dead
				g.position = Vector3(h.xs[k] * (1.0 + 0.5 * h.dead) + 0.02 * sin(k * 9.1), -fall * (0.5 + 0.35 * sin(k * 5.3)), 0)
				g.rotation.z = h.dead * sin(k * 3.7 + 1.0) * 1.2
				g.modulate = Color(COL_FLAG.lerp(COL_REMAIN, smoothstep(0.0, 0.5, h.dead)), _alpha(burst * there))
			else:
				g.modulate = Color(COL_REMAIN, _alpha(0.16 * (1.0 - smoothstep(0.0, 0.5, st)) * seen))
		var tone := COL_INK.lerp(COL_FLAG, maxf(losing * 0.8, low * 0.6))
		if h.rate > 0.02:
			tone = COL_WIRE.lerp(COL_INK, 0.4)
		h.thread.set_shader_parameter("color", tone)
		h.thread.set_shader_parameter("amount", h.shown)
		# with next door behind it the line goes: just under it there is the line with the key
		h.thread.set_shader_parameter("opacity", seen * lerpf(0.8, 1.3, h.hot) * (1.0 - low_by) * (1.0 if h.dead < 0.0 else 0.0))
		h.halo.set_shader_parameter("color", tone if h.dead < 0.0 else COL_FLAG)
		var beat := 0.5 + 0.5 * sin(_clock * lerpf(5.0, 13.0, low))
		h.halo.set_shader_parameter("opacity", seen * (0.12 + 0.7 * h.hot + losing * low * beat * 0.8) if h.dead < 0.0 else there * 2.4 * (1.0 - smoothstep(0.0, 0.35, h.dead)))
		var bite := -h.half + 2.0 * h.half * h.shown
		h.shed.set_shader_parameter("edge", h.root.position + h.root.basis.x * bite)
		h.shed.set_shader_parameter("clock", fposmod(_clock, 1000.0))
		h.shed.set_shader_parameter("flow", (clampf(h.rate * 7.0, -1.0, 1.0) if absf(h.rate) > 0.015 else 0.0) if h.dead < 0.0 else -1.0)
		h.shed.set_shader_parameter("opacity", seen if h.dead < 0.0 else burst)
		if h.thin >= 0.0:
			_more.thin_word(h, seen * lerpf(0.8, 1.0, h.hot))


## The first letter is a capital, and twice as tall as the rest, on the same line.
func _grow(h: Hung, k: int, l: Label3D) -> void:
	var capital := h.word[0].to_upper()
	var tall := lerpf(0.72, 1.46, h.grow)
	var own := _serif.get_string_size(h.word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x * h.pixel
	var wide := _serif.get_string_size(capital, HORIZONTAL_ALIGNMENT_LEFT, -1, OFFER_FONT).x * h.pixel * tall
	var more := lerpf(0.0, wide - own, smoothstep(0.0, 0.25, h.grow))
	if k > 0:
		l.position.x += more * 0.5
		return
	if l.text == h.word[0]:
		l.text = capital
	l.pixel_size *= tall
	l.position.y += (_serif.get_ascent(OFFER_FONT) - _serif.get_descent(OFFER_FONT)) * 0.5 * h.pixel * (tall - 1.0)


## A ring on the floor where something came through it.
func _ring_at(at: Vector3, color := COL_WIRE) -> void:
	var m := _material("ripple", RIPPLE_SHADER, color)
	m.render_priority = LAYER_LIGHT
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.8, 1.8)
	var node := _mesh_node(plane, m, self)
	node.position = Vector3(at.x, 0.011, at.z)
	_rings.append([node, m, 0.0])


func _update_rings(dt: float) -> void:
	for ring: Array in _rings.duplicate():
		ring[2] += dt / 1.4
		(ring[1] as ShaderMaterial).set_shader_parameter("age", minf(ring[2], 1.0))
		if ring[2] >= 1.0:
			(ring[0] as Node).queue_free()
			_rings.erase(ring)


func _clear_rings() -> void:
	for ring: Array in _rings:
		(ring[0] as Node).queue_free()
	_rings.clear()


## How loud it is, t seconds into a line. VOICE_SHADER draws the same thing on the floor.
func _voice(t: float) -> float:
	if t < 0.0 or t > _say_for:
		return 0.0
	var said := smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(_say_for - 0.2, _say_for, t))
	return said * (0.35 + 0.65 * pow(absf(sin(t * 15.0 + _say_seed)), 2.0) * (0.55 + 0.45 * sin(t * 3.7 + _say_seed * 2.0)))


func _update_offer(dt: float) -> void:
	if _offered.is_empty():
		return
	if _ending:
		_ending_t += dt
	var looked := _looked_offer()
	var left := 0
	for i in _offered.size():
		var c := _offered[i]
		c.age += dt
		c.hot = move_toward(c.hot, 1.0 if c == looked else 0.0, dt * 4.0)
		c.label.position.y = 0.025 * sin(_clock * 0.8 + i * 1.7)
		if _ending and _ending_t >= c.ends_at:
			var k := (_ending_t - c.ends_at) / _ending_slot
			if k < 1.0:
				left += 1
			_rewrite(c, clampf(k, 0.0, 1.0), i)
			continue
		left += 1
		var arrive := smoothstep(0.0, 0.7, c.age)
		c.label.modulate.a = _alpha(arrive * lerpf(0.66, 1.0, c.hot))
		c.label.pixel_size = c.pixel * lerpf(1.0, 1.1, c.hot)
		c.halo.set_shader_parameter("opacity", arrive * lerpf(0.1, 1.1, c.hot))
	if _ending and left == 0:
		_clear_offer()


## One word being taken, k 0..1. It holds still and is itself for a moment, then
## its letters are replaced one by one, it reddens, and it is erased.
func _rewrite(c: Offered, k: float, seed_at: int) -> void:
	var n := c.word.length()
	var taken := int(ceilf(smoothstep(0.08, 0.6, k) * n))
	var erased := int(ceilf(clampf((k - 0.76) / 0.2, 0.0, 1.0) * n))
	var text := ""
	for i in n:
		if i < erased:
			text += " "
		elif i < taken:
			text += _glyph(WORD_GLYPHS, i + seed_at * 29, int(_clock * 16.0))
		else:
			text += c.word[i]
	if c.label.text != text:
		c.label.text = text
	var red := smoothstep(0.1, 0.55, k)
	var col := COL_INK.lerp(COL_FLAG, red)
	col.a = _alpha(lerpf(0.9, 0.75, smoothstep(0.7, 1.0, k))) if k < 1.0 else 0.0
	c.label.modulate = col
	c.halo.set_shader_parameter("color", col)
	c.halo.set_shader_parameter("opacity", 0.6 * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.7, 0.96, k)))


func _clear_offer() -> void:
	for c in _offered:
		c.root.queue_free()
	_offered.clear()
	_ending = false


func _update_rising(dt: float, eye: Vector3, fwd: Vector3) -> void:
	var yaw := _yaw_of(fwd)
	var ahead := eye + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.4
	for u: UnderLight in _rising.duplicate():
		u.rise += dt
		var k := clampf(u.rise / RISE_SECONDS, 0.0, 1.0)
		var pos := u.root.position
		var was := pos.y
		var pull := 1.0 - exp(-dt * 3.0 * smoothstep(0.0, 0.5, k))
		pos.x = lerpf(pos.x, ahead.x, pull)
		pos.z = lerpf(pos.z, ahead.z, pull)
		pos.y = lerpf(u.rise_from, eye.y - 0.35, smoothstep(0.0, 1.0, k))
		if was <= 0.0 and pos.y > 0.0:
			_start_ripple(u, pos)
		u.root.position = pos
		_layer_under(u, pos.y <= 0.0)

		# at chest height it opens, is read for a moment, and is gone
		var gone := clampf((u.rise - RISE_SECONDS) / DISSOLVE_SECONDS, 0.0, 1.0)
		var up := smoothstep(0.5, 1.0, k)
		var fade := 1.0 - smoothstep(0.25, 1.0, gone)
		(u.quad.mesh as QuadMesh).size = Vector2.ONE * (0.9 + 0.5 * up + 1.3 * gone)
		u.mat.set_shader_parameter("opacity", 1.7 * fade)
		u.mat.set_shader_parameter("core", lerpf(1.1, 0.3, up))
		u.label.pixel_size = lerpf(0.0016, 0.0026, up) * (1.0 + 0.25 * gone)
		u.light = _alpha(lerpf(0.75, 1.0, up) * fade)
		u.label.modulate = Color(_tint_of(u).lerp(COL_INK, up * (1.0 if u.tint == COL_WIRE else 0.4)), u.light * _room(u))
		_tick_ripple(u, dt)
		if gone >= 1.0:
			_free_under(u)
			_rising.erase(u)


func _update_living(dt: float) -> void:
	_living_root.visible = _living and remains_on and _path_open
	_shaft.visible = false
	_shaft_floor.visible = false
	if _has_camera():
		_tight_labels(camera.global_position, dt)
	if not _living:
		return
	var eye := Vector3(0, EYE, 0)
	var seen := false
	if _has_camera():
		eye = camera.global_position
		seen = _living_root.visible and _clear_between(eye, LIVING_POS)
	_living_shown = move_toward(_living_shown, 1.0 if seen or _living_end >= 0.0 else 0.0, dt / 0.45)
	if seen and not _living_near_sent and _living_end < 0.0 and _flat_distance(eye, LIVING_POS) < 2.9 \
			and _in_view(LIVING_POS + Vector3(0, EYE, 0), 0.2):
		_living_near_sent = true
		living_near.emit()

	var hit := 0.0
	var front := 10.0
	var release := 0.0
	var k := 0.0
	if _living_end < 0.0:
		_living_clock += dt
		_living_stir = maxf(0.0, _living_stir - dt)
		if _living_turned >= 0.0:
			# the head comes first, then the shoulders, then it keeps its eyes on you
			_living_turned += dt
			var to := atan2(eye.x - LIVING_POS.x, eye.z - LIVING_POS.z)
			var t := _living_turned / _living_turn_for
			if t < 1.0:
				_living_yaw = lerp_angle(_living_turn_from, to, smoothstep(0.0, 0.7, t))
				_living_body_yaw = lerp_angle(_living_turn_from, to, smoothstep(0.25, 1.0, t))
			else:
				_living_yaw = lerp_angle(_living_yaw, to, 1.0 - exp(-dt * 5.0))
				_living_body_yaw = lerp_angle(_living_body_yaw, to, 1.0 - exp(-dt * 1.2))
	else:
		_living_end += dt
		k = _living_end / _living_end_for
		hit = 1.0 - smoothstep(0.52, 0.6, k)
		front = lerpf(2.3, -0.1, clampf((k - 0.16) / 0.3, 0.0, 1.0))
		release = clampf((k - 0.5) / 0.16, 0.0, 1.0)

	# small movements of somebody standing and waiting
	var t := _living_clock
	var idle := 0.25 * smoothstep(0.6, 0.9, sin(t * 0.43)) - 0.2 * smoothstep(0.7, 0.95, sin(t * 0.31 + 2.0))
	if _living_turned >= 0.0:
		idle = 0.0
	_living_core.rotation = Vector3(0.1 + 0.05 * sin(t * 0.9) if _living_turned < 0.0 else 0.03 * sin(t * 0.9), _living_yaw + idle, 0.05 * sin(t * 0.37) + (0.12 if _living_turned >= 0.0 else 0.0))
	_living_core.position = Vector3(0.012 * sin(t * 0.7), EYE + 0.012 * sin(t * 1.1), 0.01 * sin(t * 0.5))
	_living_body.rotation = Vector3(0, _living_body_yaw, 0.012 * sin(t * 0.7))

	# afterwards it lets go: what held it up falls out of it and it comes to rest at the wall
	var ease_out := release * release * (3.0 - 2.0 * release)
	_living_root.position = LIVING_POS.lerp(REMAIN_POS[TWELVE], ease_out)
	_living_core.scale = Vector3.ONE * lerpf(0.6, 1.0, ease_out)
	var r := _remains[TWELVE]
	if release > 0.0:
		r.root.visible = true
		r.core.rotation.y = _living_core.rotation.y
		r.root.position = _living_root.position
		r.line_mat.set_shader_parameter("opacity", ease_out)
		r.point_mat.set_shader_parameter("progress", ease_out)
	_living_points.set_shader_parameter("clock", _living_clock)
	_living_points.set_shader_parameter("stir", smoothstep(0.0, 0.25, _living_stir))
	_living_points.set_shader_parameter("release", release)
	for m: ShaderMaterial in [_living_points, _living_lines]:
		m.set_shader_parameter("hit", hit)
		m.set_shader_parameter("front", front)
	_living_points.set_shader_parameter("opacity", _living_shown)
	_living_lines.set_shader_parameter("opacity", _living_shown * (1.0 - ease_out) * (1.0 + 0.5 * smoothstep(0.0, 0.25, _living_stir)))
	# where it looks out from. You only see it when it is looking at you.
	var face := (_living_core.global_basis.z.normalized()).dot((eye - _living_core.global_position).normalized())
	_living_face.set_shader_parameter("opacity", 0.0 if _living_end >= 0.0 else _living_shown * 1.1 * smoothstep(0.55, 1.0, face) * (0.85 + 0.15 * sin(t * 1.3) + 0.5 * smoothstep(0.0, 0.25, _living_stir) * sin(t * 15.0)))

	if _living_end < 0.0:
		return
	# the light comes down on it in three frames, and is taken off as cleanly
	var falls := lerpf(NARROW_H, 0.0, clampf(_living_end / 0.07, 0.0, 1.0))
	_shaft.visible = k < 0.6
	_shaft_floor.visible = k < 0.6 and falls <= 0.0
	_shaft_mat.set_shader_parameter("falls", falls)
	if k >= 0.5 and r.label.can_start():
		r.label.start()
	var told := r.label.tick(dt) or r.label.lines.is_empty()
	if k >= 1.0 and told:
		_living = false
		_living_end = -1.0
		_living_died = true
		_living_root.visible = false
		r.root.position = r.pos
		r.attention = 1.0
		r.seen_sent = true
		r.read_sent = true
		_apply_attention(r)


func _tight_labels(eye: Vector3, dt: float) -> void:
	for i in [TWELVE, YOURS, -1]:
		var l: TypedLabel = _place_label if i < 0 else _remains[i].label
		if l.t < 0.0:
			continue
		var at := LIVING_POS if i == TWELVE else PLACE_POS if i == YOURS else _place_pos
		var d := _flat_distance(eye, l.position)
		var want := 1.0 if _clear_between(eye, at) and d < 9.0 else 0.0
		if i >= 0 and not _living:
			want *= smoothstep(0.9, 1.4, d)     # not in your face as you squeeze by
		_tight_shown[i] = move_toward(_tight_shown.get(i, 1.0), want, dt * 4.0)
		l.keep_readable(eye, TIGHT_LABEL_Y, _tight_shown[i])


func _update_the_gaze(dt: float) -> void:
	if _gaze_state == "away":
		_gaze_amount = 0.0 if _gaze_fade <= 0.0 else move_toward(_gaze_amount, 0.0, dt / _gaze_fade)
		_gaze_pinned = move_toward(_gaze_pinned, 0.0, dt / maxf(_gaze_fade, 0.01))
		_gaze_far += dt * 14.0
	else:
		_gaze_amount = move_toward(_gaze_amount, 1.0, dt / 0.25) if _gaze_state in ["returning", "waiting"] else 1.0
		if _gaze_state == "waiting":
			_wait_t += dt
		else:
			_gaze_left = maxf(0.0, _gaze_left - dt)
		if _gaze_state == "returning":
			_gaze_far = GAZE_ON + minf(_gaze_left * GAZE_SPEED, GAZE_FAR)
		elif _gaze_state == "waiting":
			_gaze_far = GAZE_ON + minf(_gaze_left * GAZE_SPEED, GAZE_FAR) + _wait_settle() + 0.05 * sin(_wait_t * 2.1)
		# it does not fade onto you. It lands.
		_gaze_pinned = 1.0 if _gaze_state in ["on", "both"] else 0.0
		if not _gaze_state in ["on", "both"] and (not _gaze_state in ["returning", "waiting"] or _from_wall):
			_gaze_amount = 0.0         # with two rooms it travels instead: _update_spot
	var on := _gaze_amount > 0.0
	_gaze_floor.visible = on and _floor_on
	for w in _gaze_walls:
		w.visible = on
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, 0)
	var pressed: float = _more.press * (1.0 - _more.lift) * _gaze_pinned
	var held: float = lerpf(1.0, _rl, _gaze_pinned) * lerpf(1.0, 0.22, _more.lift * _gaze_pinned) * _more.light_left()
	var edge := Vector4(eye.x, eye.z, _gaze_far if _gaze_pinned < 0.5 else 0.0, _gaze_amount * held)
	for m: ShaderMaterial in [_wake.mat, _path.mat, _hall.mat, _fin.mat, _trail_mats[0], _trail_mats[1]]:
		m.set_shader_parameter("gaze_edge", edge)
		m.set_shader_parameter("gaze_dim", _gaze_pinned)
	if not on:
		return
	if _has_camera():
		var yaw := _yaw_of(-camera.global_basis.z)
		_gaze_ahead = _gaze_ahead.lerp(Vector2(-sin(yaw), -cos(yaw)), 1.0 - exp(-dt * 6.0)).normalized()
	if _lean_t >= 0.0:
		var lean := sin(PI * clampf(_lean_t / _lean_for, 0.0, 1.0))
		eye += Vector3(WALL_POS.x - eye.x, 0, WALL_POS.z - eye.z).normalized() * 1.7 * lean
	var wider := 1.8 * (1.0 - held)
	var ring := lerpf(_gaze_far, 0.55, pressed)       # a metre across, when it presses as hard as it can
	_gaze_floor.position = Vector3(eye.x, 0.008, eye.z)
	for i in 2:
		var wide := ring + wider + GAZE_WIDE * i * lerpf(1.0, 0.16, pressed)
		_gaze_walls[i].position = Vector3(eye.x, HALL_H * 0.5, eye.z)
		_gaze_walls[i].scale = Vector3(wide, 1.0, wide)
	for m in _gaze_mats:
		m.set_shader_parameter("path", 1.0 if _path_open else 0.0)
		m.set_shader_parameter("amount", _gaze_amount * held * (1.0 + (-0.86 if m != _gaze_mats[0] else 2.6) * pressed) * (lerpf(1.0, 0.7, _gaze_pinned) * _gray if m != _gaze_mats[0] else 1.0 - 0.97 * _search_shown))
	_gaze_mats[0].set_shader_parameter("at_you", eye)
	_gaze_mats[0].set_shader_parameter("radius", ring + wider)
	_gaze_mats[0].set_shader_parameter("pinned", _gaze_pinned)
	_gaze_mats[0].set_shader_parameter("ahead", _gaze_ahead)


func _update_trade(dt: float) -> void:
	_trade_shown = move_toward(_trade_shown, 1.0 if _trade_on else 0.0, dt / 1.2) if _trade_on else 0.0
	_trade.visible = _trade_on
	_nw_level = move_toward(_nw_level, _nw_to, dt * _nw_rate)
	_nw_root.visible = _nw_level > 0.0
	var through: float = (1.0 - _more.solid) * _more.light_left()
	_nw_mat.set_shader_parameter("level", _nw_level * lerpf(1.0, 0.45, maxf(_rev_rise, _more.answers_rise)) * through)
	_nw_wash.set_shader_parameter("opacity", _nw_level * 0.28 * through)
	_update_spot(dt)
	if not _trade_on:
		return
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	var near := smoothstep(9.0, 2.5, _flat_distance(eye, WALL_POS))
	_panes_mat.set_shader_parameter("opacity", _trade_shown * (0.055 + 0.03 * near) * (1.0 - _nw_level) * float(not _nb_dead) * (1.0 - _more.solid) * (1.0 - _nr_dark))

	# its question
	_nb_task = move_toward(_nb_task, 1.0 if not _nb_values.is_empty() else 0.0, dt / 0.5)
	var aim := _give_index if _give > 0.0 else neighbour_aim()
	var read: float = lerpf(0.3, 1.0, near) * _nb_task * lerpf(1.0, 0.45, _nw_level) * (1.0 - maxf(_rev_rise, _more.answers_rise)) * (1.0 - _nr_dark)
	_nb_sign.modulate = Color(COL_INK, _alpha(read * float(_nb_front > 3.75)))
	read *= float(_nb_front > NEXT_ANSWER_Y)
	for i in 4:
		var hot := i == aim
		var given := i == _sent_index and not send_light_crossing()
		var c := COL_WIRE if given else COL_INK
		_nb_labels[i].modulate = Color(Color.WHITE if hot else c, _alpha(read * (1.0 if hot or aim < 0 else 0.4)))
		_nb_labels[i].scale = Vector3.ONE * lerpf(_nb_labels[i].scale.x, 1.18 if hot else 1.0, 1.0 - exp(-dt * 14.0))
		_nb_peds[i].set_shader_parameter("energy", (1.7 if hot or given else 0.8) * lerpf(0.45, 1.0, near) * _trade_shown * (1.0 - maxf(_rev_rise, _more.answers_rise)) * (1.0 - _nr_dark))
		_dark(_nb_peds[i])
		_nb_peds[i].set_shader_parameter("color", Color.WHITE if hot else COL_WIRE)

	_update_help(dt)
	_update_give(dt, eye)


## Where their light is when it is not on you. It is one light, so it has to cross.
## Something that heavy does not stop at once.
func _wait_settle() -> float:
	return -0.3 * exp(-_wait_t * 4.5) * sin(_wait_t * 11.0)


func _update_spot(_dt: float) -> void:
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	eye.y = 0.0
	var amount := _nw_level
	var dim := 1.0
	_look_on = 0.0
	_look_felt = 0.0
	_spot_at = NEXT_MIDDLE
	_spot_looks.z = 0.0
	if _from_wall and _gaze_state == "returning":
		# its edge touches you when the time is up, however you have moved
		var way := _light_from - eye
		way.y = 0.0
		var far := way.length()
		_spot_at = eye + way / maxf(far, 0.01) * lerpf(minf(GAZE_ON, far), far, _gaze_left / _spot_for)
		amount = 1.0
		if _came_on:
			# it was looking at you when it made up its mind
			var gone := 1.0 - smoothstep(0.0, 0.7, _spot_for - _gaze_left)
			var there := (eye - Vector3(_look.x, 0, _look.y)).normalized()
			_look.z = there.x
			_look.w = there.z
			_look_on = WAIT_LOOK * gone
			_look_felt = gone
	elif _from_wall and _gaze_state == "waiting":
		# It pulls up short and rocks, and dims, as if listening. Then it looks: along the
		# far wall, across the question, over the answers, over you and past. It stops,
		# comes back, and stays on you
		var u := clampf(_wait_t / _wait_for, 0.0, 1.0)
		if WAIT_ROUND != 0.0:
			var round_by := WAIT_ROUND * (smoothstep(0.25, 0.8, u) - _wait_round)
			_wait_round += round_by / WAIT_ROUND
			_light_from = eye + (_light_from - eye).rotated(Vector3.UP, round_by)
		var away := (_light_from - eye).normalized() if _flat_distance(_light_from, eye) > 0.1 else Vector3.LEFT
		_spot_at = _light_from + away * _wait_settle()
		_spot_at.y = 0.0
		# what looks is somewhere in there, and it shifts to see better: the shadows move
		var from := _spot_at + away.cross(Vector3.UP).normalized() * lerpf(-1.9, 1.9, smoothstep(0.12, 0.9, u))
		var at_you := (eye - from).normalized()
		var at_wall := (Vector3(maxf(from.x + 1.0, -9.5), 0, HALL_Z0) - from).normalized()
		var first := at_you.signed_angle_to(at_wall, Vector3.UP)
		var off := lerpf(first, -0.4 * signf(first), smoothstep(0.14, 0.64, u))
		off = lerpf(off, 0.0, smoothstep(0.76, 0.88, u)) + 0.012 * sin(_wait_t * 5.0) * sin(_wait_t * 1.7)
		var there := at_you.rotated(Vector3.UP, off)
		_look = Vector4(from.x, from.z, there.x, there.z)
		_look_felt = smoothstep(0.0, 0.05, u) * (0.85 + 0.15 * sin(_wait_t * 9.0) * sin(_wait_t * 3.1))
		_look_on = WAIT_LOOK * smoothstep(0.1, 0.16, u) * lerpf(1.0, 1.5, smoothstep(0.84, 0.92, u))
		dim = lerpf(1.0, 0.62 + 0.1 * sin(_wait_t * 9.0) * sin(_wait_t * 3.1), smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.76, 0.88, u)))
		amount = 1.0
	elif _gaze_state == "leaving":
		# off you at once, then across the hall at a walk
		var from := Vector3(_spot_from.x, 0, _spot_from.z)
		var to: Vector3 = _more.tall_p if _more.stands_light() > 0.0 else NEXT_MIDDLE     # if it has got up, it stands at the wall
		var far := from.distance_to(to)
		var gone := _spot_for - _gaze_left
		var lift := minf(GAZE_ON + 0.4, far)
		var up := minf(0.45, _spot_for * 0.2)
		var on := smoothstep(0.0, up, gone) * lift + (far - lift) * clampf((gone - up) / maxf(_spot_for - up, 0.01), 0.0, 1.0)
		_spot_at = from.move_toward(to, on)
		amount = 1.0
		dim = lerpf(1.0, 0.45, _more.stands_light() * smoothstep(0.4, 1.0, gone / maxf(_spot_for, 0.01)))      # and it is still yellow in there
	elif _gaze_state == "hunting":
		# straight at you, wherever you go. Fast, then sure of you
		var way := _hunt_from - eye
		way.y = 0.0
		var far := way.length()
		_spot_at = eye + way / maxf(far, 0.01) * lerpf(minf(GAZE_ON, far), far, pow(_gaze_left / _spot_for, 1.4))
		var there := (eye - _spot_at).normalized()
		_spot_looks = Vector3(there.x, there.z, 1.0)
		amount = 1.0
	elif _gaze_state == "turned":
		# it stops dead, still looking at you. Then it looks round. Then it goes
		var from := Vector3(_spot_from.x, 0, _spot_from.z)
		var gone := _spot_for - _gaze_left
		var still := minf(0.5, _spot_for * 0.25)      # the sound waits exactly this long too
		var at_you := (eye - from).normalized() if from.distance_to(eye) > 0.1 else Vector3.RIGHT
		var at_them := (NEXT_MIDDLE - from).normalized()
		var swing := at_you.signed_angle_to(at_them, Vector3.UP) * smoothstep(0.0, 1.0, clampf((gone / still - 0.4) / 0.6, 0.0, 1.0))
		var there := at_you.rotated(Vector3.UP, swing)
		var k := clampf((gone - still) / (_spot_for - still), 0.0, 1.0)
		_spot_at = from.lerp(NEXT_MIDDLE, k * k * (1.6 - 0.6 * k))
		_spot_looks = Vector3(there.x, there.z, 1.0 - smoothstep(0.75, 1.0, k))
		amount = 1.0
	elif _gaze_state == "wall":
		# off you, and as far as the wall. It stands on the line itself, on neither side
		var k := smoothstep(0.0, 1.0, clampf(1.0 - _gaze_left / _spot_for, 0.0, 1.0))
		_spot_at = Vector3(_spot_from.x, 0, _spot_from.z).lerp(_wall_spot, k)
		_spot_wide = lerpf(GAZE_ON, 1.1, k)
		amount = 1.0
	if _nb_end >= 0.0:
		amount = 0.0
	_thrown_mat.set_shader_parameter("look", _look)
	_thrown_mat.set_shader_parameter("looks", Vector2(_look_on, _look_felt))
	_thrown_mat.set_shader_parameter("peds", smoothstep(0.7, 1.0, _ped_rise))
	_look_sheets.visible = _look_on > 0.0
	_look_mat.set_shader_parameter("look", _look)
	_look_mat.set_shader_parameter("amount", _look_on)
	_spot_on = amount
	_spot_mat.set_shader_parameter("looks", _spot_looks)
	var thrown := _spot_looks.z * amount
	_thrown.visible = thrown > 0.0 or _nf > 0.0 or _look_felt > 0.0
	_thrown_mat.set_shader_parameter("you", eye)
	# how much of that look is still on you
	var to_you := (eye - _spot_at).normalized()
	thrown *= smoothstep(0.7, 0.98, to_you.x * _spot_looks.x + to_you.z * _spot_looks.y)
	_thrown_mat.set_shader_parameter("cold", Vector4(_spot_at.x, 0.55, _spot_at.z, thrown))
	_thrown_mat.set_shader_parameter("warm", Vector4(_next_light.position.x, 1.3, _next_light.position.z, _nf * (1.0 - _more.solid)))
	amount *= _more.light_left()
	if _gaze_state != "wall":
		_spot_wide = GAZE_ON
	var on_wires := Vector4(_spot_at.x, _spot_at.z, _spot_wide, amount)
	for m: ShaderMaterial in [_wake.mat, _path.mat, _hall.mat, _fin.mat, _trail_mats[0], _trail_mats[1], _next_mats[1]]:
		m.set_shader_parameter("gaze_spot", on_wires)
	_spot_floor.visible = amount > 0.0 and _floor_on
	for i in 2:
		_spot_walls[i].visible = amount > 0.0
		_spot_walls[i].position = Vector3(_spot_at.x, HALL_H * 0.5, _spot_at.z)
		_spot_walls[i].scale = Vector3(_spot_wide / GAZE_ON, 1.0, _spot_wide / GAZE_ON)
		_spot_wall_mats[i].set_shader_parameter("amount", amount * dim * lerpf(1.0, 0.4, _rev_rise))
		_spot_wall_mats[i].set_shader_parameter("path", 1.0 if _path_open else 0.0)
	_spot_mat.set_shader_parameter("amount", amount * dim * (1.0 - 0.97 * _search_shown))    # the bars are what to look at
	_spot_mat.set_shader_parameter("spot", Vector3(_spot_at.x, _spot_at.z, _spot_wide))
	_spot_mat.set_shader_parameter("you", eye)
	_spot_mat.set_shader_parameter("path", 1.0 if _path_open else 0.0)


## The way it comes: looks out from under the wall, runs, goes one too far, stops dead,
## sees it, hurries back in little steps. u: 0..1 of the whole.
func _help_way(u: float) -> Vector3:
	var x := PED_X[_help_index]
	var over := x + (4.0 if _help_index < 3 else 3.4)
	var y := UNDER_DEPTH * 0.55
	if u < 0.14:
		var k := u / 0.14
		return Vector3(lerpf(-11.7, -10.3, 1.0 - pow(1.0 - k, 3.0)), y - 0.2 * (1.0 - k), -62.9)
	if u < 0.54:
		var k := (u - 0.14) / 0.4
		var f := 0.35 * k * k + 0.65 * (1.0 - pow(1.0 - k, 2.0))
		return Vector3(lerpf(-10.3, over, f), y + 0.13 * absf(sin(k * PI * 5.0)) * (1.0 - k), lerpf(-62.9, PED_Z, f) + 1.5 * sin(PI * f))
	if u < 0.71:
		# oh
		var k := (u - 0.54) / 0.17
		return Vector3(over + 0.12 * sin(k * TAU) * (1.0 - k), y + 0.24 * sin(PI * minf(1.0, k * 1.7)), PED_Z)
	if u < 0.94:
		var k := (u - 0.71) / 0.23
		var f := smoothstep(0.0, 1.0, k)
		return Vector3(lerpf(over, x - 0.22, f), y + 0.1 * absf(sin(k * PI * 6.0)), PED_Z + 1.0 * sin(PI * f))
	var k := (u - 0.94) / 0.06
	return Vector3(lerpf(x - 0.22, x, smoothstep(0.0, 1.0, k)), y, PED_Z)


func _update_help(dt: float) -> void:
	_help_ripple += dt
	_help_ripple_node.visible = _help_ripple < 1.1
	_help_ripple_mat.set_shader_parameter("age", clampf(_help_ripple / 1.1, 0.0, 1.0))
	if _help_index < 0:
		_help.root.visible = false
		return
	_help_t += dt
	var u := clampf(_help_t / _help_for, 0.0, 1.0)
	var at := _help_way(u)
	var size := 1.0
	if u >= 1.0:
		if not _help_landed:
			_help_landed = true
			_help_ripple = 0.0
			_help_ripple_node.position = Vector3(at.x, 0.01, at.z)
		# waiting to see if you take it. It cannot keep quite still
		var t := _help_t - _help_for
		at += Vector3(0.09 * sin(t * 1.7), 0.07 * absf(sin(t * 2.6)) * (0.4 + 0.6 * smoothstep(0.55, 0.8, sin(t * 0.9))), 0.13 + 0.05 * sin(t * 1.1))
		size = 1.12 + 0.08 * sin(t * 2.2)
	elif u > 0.54 and u < 0.71:
		size = 1.0 + 0.45 * sin(PI * (u - 0.54) / 0.17)
	if _help_out > 0.0:
		_help_light = move_toward(_help_light, 0.0, dt / _help_out)
		if _help_light <= 0.0:
			_help_index = -1
	_help.move(at, dt, _help_light * smoothstep(0.0, 0.05, u), size)


func _update_give(dt: float, eye: Vector3) -> void:
	_give_shown = maxf(_give, move_toward(_give_shown, _give, dt * 3.0))
	_give_node.visible = _give_shown > 0.0
	_give_ball.visible = _give_shown > 0.0
	_give_puddle.visible = _give_shown > 0.0
	var side := clampf(eye.z, -67.0, -61.0)
	if _give_index >= 0:
		side = lerpf(side, NEXT_SLOTS[_give_index].z, 0.1)
	_give_ball.position = Vector3(-10.93, 1.12 + 0.03 * sin(_clock * 1.6), side)
	_give_ball.scale = Vector3.ONE * (0.35 + 0.9 * _give_shown)
	var warm := COL_WIRE.lerp(Color("#ffcf94"), 0.9 * _give_shown)
	_give_ball_mat.set_shader_parameter("color", warm)
	_give_ball_mat.set_shader_parameter("opacity", 1.15 * _give_shown)
	_give_puddle.position = Vector3(-10.6, 0.008, side)
	_give_puddle_mat.set_shader_parameter("color", warm)
	_give_puddle_mat.set_shader_parameter("opacity", 0.13 * _give_shown)
	_give_mat.set_shader_parameter("to", _give_ball.position)
	_give_mat.set_shader_parameter("clock", fposmod(_clock, 1000.0))
	_give_mat.set_shader_parameter("reach", _give_shown)

	if _sent_index < 0:
		_sent.root.visible = false
		return
	_sent_t += dt
	var u := clampf(_sent_t / _sent_for, 0.0, 1.0)
	var end := NEXT_SLOTS[_sent_index] + Vector3(0, UNDER_DEPTH * 0.4, 0)
	var foot := Vector3(-11.3, UNDER_DEPTH * 0.7, _sent_from.z)
	var at := end
	if u < 0.24:
		var k := u / 0.24
		at = Vector3(lerpf(_sent_from.x, foot.x, k), lerpf(_sent_from.y, foot.y, k * k), foot.z)
	elif u < 1.0:
		var k := smoothstep(0.0, 1.0, (u - 0.24) / 0.76)
		at = foot.lerp(end, k)
	else:
		at.y += 0.04 * sin((_sent_t - _sent_for) * 1.6)
	# it goes warm, and is yours again by the time it lies there
	var tint := COL_WIRE.lerp(Color("#ffcf94"), 0.9 * (1.0 - smoothstep(0.35, 1.0, u)))
	for m in _sent.mats:
		m.set_shader_parameter("color", tint)
	_sent.puddle_mat.set_shader_parameter("color", tint)
	_sent.move(at, dt, 1.0, 1.0)


## Out from under the wall, too far, oh, and back. u: 0..1. Shared by everything it sends.
func _too_far(from: Vector3, over: Vector3, to: Vector3, u: float) -> Vector3:
	var side := (over - from).cross(Vector3.UP).normalized()
	if u < 0.5:
		var k := u / 0.5
		var f := 1.0 - (1.0 - k) * (1.0 - k)
		return from.lerp(over, f) + side * 0.5 * sin(PI * f)
	if u < 0.64:
		var k := (u - 0.5) / 0.14
		return over + side * 0.1 * sin(k * TAU) * (1.0 - k)
	return over.lerp(to, smoothstep(0.0, 1.0, (u - 0.64) / 0.34)) - side * 0.25 * sin(PI * clampf((u - 0.64) / 0.34, 0.0, 1.0))


## White, straight, and it stops where it was sent. Then the other way of doing it.
func _roll(u: float) -> Vector3:
	if _catch_how == "exact":
		return _catch_from.lerp(_catch_to, u)
	if _catch_how != "back":
		return _too_far(_catch_from, _catch_over, _catch_to, u)
	var out := _catch_part.x
	var turns := _catch_part.y
	if u < out:
		return _catch_from.lerp(_catch_over, 1.0 - pow(1.0 - u / out, 1.7))
	if u < turns:
		return _catch_over
	# oh. Quickly, in little runs
	var k := (u - turns) / (1.0 - turns)
	var side := (_catch_over - _catch_from).cross(Vector3.UP).normalized()
	return _catch_over.lerp(_catch_to, clampf(smoothstep(0.0, 1.0, k) + 0.035 * sin(k * TAU * 3.0), 0.0, 1.0)) - side * 0.3 * sin(PI * k)


## Back to the wall. From outside it has to come in by the way out first.
func _way_home(k: float, foot: Vector3) -> Vector3:
	if _catch_from.z >= HALL_Z0:
		return _catch_from.lerp(foot, k)
	var door := Vector3(0, CATCH_Y, HALL_Z0 + 1.5)
	var first := _catch_from.distance_to(door)
	var all := first + door.distance_to(foot)
	if k * all < first:
		return _catch_from.lerp(door, k * all / first)
	return door.lerp(foot, (k * all - first) / maxf(all - first, 0.01))


## How much of something out there can be seen from where you are: only through the way out.
func _seen_outside(at: Vector3) -> float:
	if at.z >= HALL_Z0 or not _has_camera() or camera.global_position.z <= HALL_Z0:
		return 1.0
	var eye := camera.global_position
	var x := lerpf(eye.x, at.x, (HALL_Z0 - eye.z) / (at.z - eye.z))
	return smoothstep(_hole.x + 0.05, _hole.x - 0.15, absf(x)) if _hole.x > 0.0 else 0.0


func _update_catch(dt: float) -> void:
	_catch_glow.visible = _catch_now != ""
	_catch_ash.visible = _catch_now == "burn"
	_catch_star.visible = false
	if _catch_now == "":
		_more.door_lamp(Vector3.ZERO, 0.0, COL_NEXT)
		_catch.root.visible = false
		return
	_catch_t += dt
	var u := clampf(_catch_t / _catch_for, 0.0, 1.0)
	var light := 1.0
	var glow := 0.5
	var size := 1.0
	var tint := COL_INK if _catch_white else _its()
	var at := _catch_at
	match _catch_now:
		"roll":
			at = _roll(u)
			# something on it goes round as it rolls
			light = 0.9 + 0.3 * sin(at.distance_to(_catch_from) * 5.0)
			if _catch_how == "exact":
				light = 1.05
			elif u > _catch_part.x and u < _catch_part.y:
				size = 1.0 + 0.4 * sin(PI * (u - _catch_part.x) / (_catch_part.y - _catch_part.x))
			if _catch_how == "back":
				# it is white, and stands there. On the way back it remembers
				var k := smoothstep(0.0, 0.8, (u - _catch_part.y) / (1.0 - _catch_part.y))
				tint = COL_INK.lerp(COL_NEXT, k)
				light = lerpf(1.05, light + 0.35 * sin(PI * k), k)
				if u <= _catch_part.y:
					size = 1.0
			_catch_at = at
			if u >= 1.0:
				_catch_now = "rest"
				_catch_t = 0.0
				if _catch_how != "exact":
					_ring_at(at, tint)
		"rest":
			var t := _catch_t
			at = _catch_to + Vector3(0.05 * sin(t * 1.9), 0.05 * absf(sin(t * 2.8)) * smoothstep(0.3, 0.8, sin(t * 0.9)), 0.05 * sin(t * 1.3))
			_catch_at = _catch_to
			glow = 0.8 + 0.2 * sin(t * 2.4)
			size = 1.1
			if _catch_white:
				at = _catch_to              # and there it is, and nothing about it moves
				glow = 0.8
				light = 1.05
				size = 1.0
		"out":
			at = _out_way_at(u)
			light = 1.1 + 0.25 * sin(at.distance_to(_catch_from) * 3.0)
			glow = 1.5
			_catch_at = at
			if u >= 1.0:
				_catch_now = "door"
				_catch_t = 0.0
		"ahead":
			if u < 0.82:
				var k := u / 0.82
				at = _catch_from.lerp(_catch_over, 0.35 * k + 0.65 * smoothstep(0.0, 1.0, k))
			else:
				at = _catch_over.lerp(_catch_to, smoothstep(0.0, 1.0, (u - 0.88) / 0.12))
			light = 1.15 + 0.25 * sin(at.distance_to(_catch_from) * 2.0)
			glow = 1.5
			_catch_at = at
			if u >= 1.0:
				_catch_now = "edge"
				_catch_t = 0.0
		"door", "edge":
			var t := _catch_t
			if _catch_now == "door" and t > 0.4 and _has_camera() \
					and (_flat_distance(camera.global_position, _catch_to) < 4.2 or camera.global_position.z < HALL_Z0 + 0.8):
				_catch_ahead()
				t = 0.0
			var still := _catch_at if _catch_now == "ahead" else _catch_to
			at = still + Vector3(0.16 * sin(t * 1.9), 0.12 * absf(sin(t * 2.8)), 0.12 * sin(t * 1.3))
			_catch_at = still
			light = 1.15 + 0.15 * sin(t * 2.4)
			glow = 1.4 + 0.2 * sin(t * 2.4)
		"back" when _more.back_on:
			# all the way back, and nothing else moves
			at = _more.back_way(_catch_from, u)
			tint = COL_WIRE.lerp(tint, smoothstep(0.0, 0.8 / _catch_for, u))
			light = 1.35 + 0.2 * sin(at.distance_to(_catch_from) * 1.4) * (1.0 - u)
			glow = 1.5 * (1.0 - u)
			_catch_at = at
			if u >= 1.0:
				_catch_now = "kept"
				_catch_t = 0.0
				_more.back_got = 0.0
		"kept":
			# it has got there, and there it stays
			at = _more.back_way(_catch_from, 1.0) + Vector3(0.1 * sin(_catch_t * 1.3), 0.12 * sin(_catch_t * 1.9), 0)
			light = 1.35
			glow = 0.0
			_catch_at = at
			if _more.back_p <= 0.0:
				_catch_now = ""
				_catch.root.visible = false
				return
		"back":
			var foot := Vector3(-12.0, CATCH_Y, clampf(_catch_from.z, -66.5, -61.5))
			if u < 0.75:
				var k := u / 0.75
				at = _way_home(k * k * 0.55 + k * 0.45, foot)
			else:
				at = foot.lerp(_next_light.position, smoothstep(0.0, 1.0, (u - 0.75) / 0.25))
			# there is some of you on it. On a long way back it has worn off after half a second
			tint = COL_WIRE.lerp(tint, smoothstep(0.0, 0.8 if _catch_for <= 2.0 else 0.6 / _catch_for, u))
			light = 1.5 - 0.5 * u
			glow = 1.0 - u
			_catch_at = at
			if u >= 1.0:
				_catch_now = ""
				_catch.root.visible = false
				_next_blinks.append(_clock)       # got it
				return
		"burn":
			tint = COL_NEXT.lerp(COL_FLAG, smoothstep(0.0, 0.15, _catch_t))
			light = 2.6 * (1.0 - smoothstep(0.1, 0.8, _catch_t))
			glow = 1.6 * (1.0 - smoothstep(0.05, 0.6, _catch_t))
			size = 1.0 + 1.2 * smoothstep(0.0, 0.2, _catch_t)
			_catch_ash_mat.set_shader_parameter("edge", Vector3(at.x, 0.12, at.z))
			_catch_ash_mat.set_shader_parameter("clock", fposmod(_clock, 1000.0))
			_catch_ash_mat.set_shader_parameter("opacity", 1.0 - smoothstep(0.7, 1.8, _catch_t))
			if _catch_t > 1.8:
				_catch_now = ""
				_catch.root.visible = false
				return
	# a long way off it is still something you can see
	var home: bool = _catch_now == "kept" or _catch_now == "back" and _more.back_on
	var beyond := at.z < HALL_Z0 or home
	var far := _flat_distance(camera.global_position, at) if _has_camera() else 0.0
	_more.door_lamp(at, light if (beyond or _catch_now == "out") and not home else 0.0, tint)
	if beyond and not home:
		at.y += 0.36 * smoothstep(0.0, 0.4, HALL_Z0 - at.z)      # there is no glass out there. It lies on the ground
	if _catch_now in ["out", "ahead", "edge"] or beyond:
		var seen := _seen_outside(at)
		size *= maxf(1.0, far / 26.0)
		light *= seen
		glow *= maxf(1.0, far / 26.0)
		# whoever walks a hundred metres to it can see it the whole way
		_catch_star.visible = far > 9.0 and seen > 0.0
		_catch_star.position = at + Vector3(0, 0.25 + far * 0.004, 0)
		_catch_star_mat.set_shader_parameter("grow", 0.6 + far * 0.17)
		_catch_star_mat.set_shader_parameter("color", tint)
		_catch_star_mat.set_shader_parameter("opacity", 1.5 * light * smoothstep(9.0, 24.0, far))
		if _catch_now == "door":
			_catch_star.visible = seen > 0.0
			_catch_star_mat.set_shader_parameter("grow", 1.6 + far * 0.12)
			_catch_star_mat.set_shader_parameter("opacity", 1.3 * light)
	if home:
		# one thing to follow with your eyes: as large as it needs to be, and with the figure at the end
		size = maxf(1.0, far / 15.0)
		_catch_star.visible = true
		_catch_star.position = at
		_catch_star_mat.set_shader_parameter("grow", 0.5 + far * 0.15)
		_catch_star_mat.set_shader_parameter("opacity", light * (1.0 if _catch_now == "back" else 0.7))
	var wide := 1.0
	if beyond and _has_camera() and camera.global_position.z > HALL_Z0:
		wide = 1.0 - minf(1.0, _more.door_light * 1.5)     # the opening has its own light on the ground, and that one stops at the wall
	var layer := 10 if home else LAYER_LIGHT if beyond else LAYER_UNDER
	if _catch.mats[0].render_priority != layer:
		_catch_star_mat.render_priority = 10 if home else LAYER_LIGHT
		_catch_glow_mat.render_priority = 10 if home else 0
		for m in _catch.mats:
			m.render_priority = layer
		_catch_glow.sorting_offset = 500.0 if beyond else 0.0      # out there it lies on what is black
		_catch.puddle.sorting_offset = _catch_glow.sorting_offset
	# under your feet it cannot be seen: the floor all round you goes dark at once
	_catch_cover = move_toward(_catch_cover, 1.0 if near_catch() and _catch_now == "rest" else 0.0, dt * 9.0)
	for m in _catch.mats:
		m.set_shader_parameter("color", tint)
	_catch.puddle_mat.set_shader_parameter("color", tint)
	_catch.move(at, dt, light * lerpf(1.0, 0.22, _catch_cover), size * lerpf(1.0, 0.6, _catch_cover))
	_catch_glow.position = Vector3(at.x, 0.0072, at.z)
	_catch_glow_mat.set_shader_parameter("color", tint)
	_catch_glow_mat.set_shader_parameter("opacity", 0.12 * glow * (1.0 - _catch_cover) * (_seen_outside(at) if beyond else 1.0) * wide)
	if wide < 1.0:
		_catch.puddle_mat.set_shader_parameter("opacity", 0.0)


## Morning is white all over, and it is still on its way home. It is drawn on the white, on the
## spot where it is, and goes as the white goes: then you can see it itself.
func _update_white_dot() -> void:
	var on := _white_now > 0.0 and _has_camera() and _catch_now != "" and _catch_now != "burn"
	if on:
		on = not camera.is_position_behind(_catch_at)
	_white_dot.visible = on
	if not on:
		return
	var view := camera.get_viewport().get_visible_rect().size
	var far := maxf(-(camera.global_transform.affine_inverse() * _catch_at).z, 0.1)
	var pixels := view.y * 0.5 / tan(deg_to_rad(camera.fov) * 0.5) / far
	var wide := maxf(0.62 * pixels, 64.0)
	_white_dot.size = Vector2(wide, wide) * 2.0
	_white_dot.position = camera.unproject_position(_catch_at) - _white_dot.size * 0.5
	var tint := COL_INK if _catch_white else _its()
	_white_dot_mat.set_shader_parameter("tint", Color.from_hsv(tint.h, 0.0 if _catch_white else 0.82, 0.96 if not _catch_white else 0.6))
	_white_dot_mat.set_shader_parameter("amount", _white.color.a)


## The search runs in small even steps, so a slow or stuttering machine is as fair as a
## fast one: when a frame is late, everything down there waits for you, up to a point.
func _run_search(dt: float) -> void:
	if _search_t < 0.0 and not _uf_on:
		_update_search(dt)
		return
	var left := minf(dt, 0.1)
	while left > 0.0:
		var step := minf(left, 1.0 / 60.0)
		left -= step
		_step_search(step)
	_update_search(dt)


func _step_search(dt: float) -> void:
	if _uf_on:
		var to := _follow_place()
		if _flat_distance(_uf_at, to) > 12.0:      # you were put somewhere else
			_uf_at = to
		_uf_at = _uf_at.move_toward(_uf_at.lerp(to, 1.0 - exp(-dt / FOLLOW_LAG)), FOLLOW_FASTEST * dt)
	if _search_t >= 0.0:
		_search_t += dt
		var here := under_position()
		for i in _search_bars.size():
			var b := _search_bars[i]
			b.update(_search_t, dt, not _under.is_empty() and b.on(here), _search_fastest[i])
		_step_stalk(here, dt)
		_search_held = _search_held + dt if search_touching() else 0.0
		# a bar that stopped to feel something may be a little late
		var done := _search_bars.all(func(b: SearchBar) -> bool: return b.legs.is_empty()) and _stalk == 0
		if _search_bars.is_empty():
			done = _search_t >= _search_for
		if _search_t >= _search_for + (SEARCH_LATE if _stalk == 0 else 12.0) or done:
			_search_t = -1.0
			_search_fade = 0.4


## The bar that comes back and stops. It never closes the last step: if you go to it, it
## backs away, and there is always all of the square on the other side of you.
func _step_stalk(you: Vector3, dt: float) -> void:
	if _stalk == 0:
		return
	var b := _search_bars[0]
	if _stalk == 1:
		if not (b.legs.is_empty() and _search_bars[1].legs.is_empty()):
			return
		# from the nearer side, so it does not take for ever
		var x := WORK_AREA.size.x * 0.5 + SEARCH_HALF
		var side := 1.0 if you.x >= 0.0 else -1.0
		var home := WORK_AREA.get_center().x + side * x
		b = SearchBar.new().set_up(false, _search_t + 0.5, _search_t + 4.0, home, [Vector2(you.x + side * STALK_STOPS, 0)])
		b.speed = 2.6
		_search_bars[0] = b
		_search_fastest[0] = 2.6
		_stalk_side = side
		_stalk_t = 0.0
		_stalk = 2
		return
	var stop := you.x + _stalk_side * STALK_STOPS
	if _stalk == 2 or _stalk == 3:
		stop = maxf(stop, b.pos) if _stalk_side > 0.0 and _stalk == 3 else minf(stop, b.pos) if _stalk == 3 else stop
		b.legs = [Vector2(stop, 9.0)]
		b.way = -_stalk_side
		b.to = _search_t + maxf(absf(b.pos - stop) / 2.6, 0.05)
		if absf(b.pos - stop) < 0.02 and _stalk == 2:
			_stalk = 3
		if _stalk == 3:
			_stalk_t += dt
			if _stalk_t >= 2.0:
				_stalk = 4
				b.way = _stalk_side
				var home := WORK_AREA.get_center().x + _stalk_side * (WORK_AREA.size.x * 0.5 + SEARCH_HALF)
				b.legs = [Vector2(home, 0)]
				b.to = _search_t + maxf(absf(home - b.pos) / 2.6, 0.05)
	elif b.legs.is_empty():
		_stalk = 0


## Your light, a step behind your feet, and the bars.
func _update_search(dt: float) -> void:
	_uf_shown = move_toward(_uf_shown, float(_uf_on), dt / 0.6)
	if _search_t >= 0.0:
		_search_shown = move_toward(_search_shown, 1.0, dt / 0.4)
	else:
		_search_shown = move_toward(_search_shown, 0.0, dt / _search_fade)
	_search_touch = move_toward(_search_touch, 1.0 if search_touching() else 0.0, dt / (SEARCH_FOUND if search_touching() else 0.25))

	var seen := _uf_shown > 0.0 or _search_shown > 0.0
	_search_plane.visible = seen
	_search_mine.visible = _uf_shown > 0.0 and not _under.is_empty()
	for i in _search_rises.size():
		_search_rises[i].visible = _search_shown > 0.0 and i / 2 < _search_bars.size()
	if not seen:
		for m in _search_beyond:
			m.visible = false
		return
	var power := Vector2.ZERO
	var beyond := Vector2.ZERO
	var at := under_position()
	var t := _search_t if _search_t >= 0.0 else _search_for
	for i in _search_bars.size():
		var b := _search_bars[i]
		var on := _search_shown * smoothstep(b.from, b.from + 0.3, t)
		var where := b.as_uniform()
		power[i] = on
		var left := ((at.z if b.along_z else at.x) - b.pos) * b.way
		var there := b.beyond(at)
		beyond[i] = _uf_shown * float(WORK_AREA.has_point(Vector2(there.x, there.z)) and not _under.is_empty()) * on * (1.0 - smoothstep(2.2, 3.6, left)) * smoothstep(-b.half - 0.3, -b.half + 0.2, left)
		_search_mat.set_shader_parameter("bar_a" if i == 0 else "bar_b", where)
		for k in 2:
			_search_rise[i * 2 + k].set_shader_parameter("bar", where)
			_search_rise[i * 2 + k].set_shader_parameter("power", on * (1.0 + 1.2 * _search_touch))
	var tint := _under_tint()
	for i in 2:
		_search_beyond[i].visible = beyond[i] > 0.0
		if beyond[i] > 0.0:
			var b := _search_bars[i]
			var mat: ShaderMaterial = _search_beyond[i].material_override
			mat.set_shader_parameter("color", tint)
			mat.set_shader_parameter("where", b.beyond(at))
			mat.set_shader_parameter("amount", beyond[i])
	_search_mat.set_shader_parameter("power", power)
	_search_mat.set_shader_parameter("about", _search_shown * float(_search_bars.is_empty()) * (0.75 + 0.25 * sin(_clock * 0.9)))
	_search_mat.set_shader_parameter("beyond", beyond)
	_search_mat.set_shader_parameter("mine", Vector2(at.x, at.z))
	_search_mat.set_shader_parameter("mine_color", tint)
	_search_mat.set_shader_parameter("mine_on", _uf_shown * float(not _under.is_empty()))
	_search_mat.set_shader_parameter("touch", _search_touch)
	_search_mine_mat.set_shader_parameter("color", tint)
	_search_mine_mat.set_shader_parameter("where", at)
	_search_mine_mat.set_shader_parameter("amount", _uf_shown)
	_search_mine_mat.set_shader_parameter("touch", _search_touch)


## The colour of what was given to you, if anything was.
func _under_tint() -> Color:
	var tint := COL_WIRE
	for u in _under:
		if u.tint != COL_WIRE:
			tint = u.tint
	return tint


## Where your light wants to be: a step in front of you, and never off the square while
## you are on it.
func _follow_place() -> Vector3:
	if not _has_camera():
		return Vector3(0, UNDER_DEPTH, 0)
	var eye := camera.global_position
	# looking straight down there is no forward: keep the last one
	var fwd := -camera.global_basis.z
	if Vector2(fwd.x, fwd.z).length() > 0.05:
		_uf_ahead = Vector3(fwd.x, 0, fwd.z).normalized()
	var to := Vector3(eye.x, UNDER_DEPTH, eye.z) + _uf_ahead * FOLLOW_AHEAD
	if WORK_AREA.has_point(Vector2(eye.x, eye.z)):
		var a := WORK_AREA.grow(-0.1)     # close to the edge, so there is room behind a bar coming in
		to.x = clampf(to.x, a.position.x, a.end.x)
		to.z = clampf(to.z, a.position.y, a.end.y)
	return to


## Next door: it comes down through the room, through the floor, and goes about
## underneath. The two lights down there keep out of its way.
func _update_search_next(dt: float) -> void:
	if _sn_t < 0.0:
		return
	_sn_t += dt
	var k := _sn_t / _sn_for
	if k >= 1.0 or _nb_dead:
		_clear_search_next()
		return
	var room := NEIGHBOUR_ROOM
	var down := smoothstep(0.0, 0.26, k)
	var y := lerpf(room.end.y - 0.3, UNDER_DEPTH, down)
	# along, back, and it stops a moment over where they were
	var z0 := room.position.z + 1.2
	var z1 := room.end.z - 0.9
	var z := lerpf(z0, z1, smoothstep(0.28, 0.56, k))
	z = lerpf(z, NEXT_MIDDLE.z + 0.4, smoothstep(0.64, 0.86, k))
	var way := -1.0 if k > 0.6 else 1.0
	var on := smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.88, 1.0, k))
	var where := Vector4(z, SEARCH_HALF, 1.0, way)
	_sn_plane.position.y = y
	_sn_mat.render_priority = LAYER_UNDER if y < 0.0 else LAYER_LIGHT
	_sn_mat.set_shader_parameter("bar_a", where)
	_sn_mat.set_shader_parameter("power", Vector2(on * 1.5, 0))
	_sn_rise.set_shader_parameter("bar", where)
	_sn_rise.set_shader_parameter("lift", y - UNDER_DEPTH)
	_sn_rise.set_shader_parameter("power", on * 1.6 * smoothstep(0.2, 0.3, k))
	# some of it falls under the wall and onto your floor. It is gone before theirs is
	_more.spill(z, smoothstep(0.12, 0.24, k) * (1.0 - smoothstep(0.78, 0.88, k)))
	for i in _next_under_nodes.size():
		var home := _next_under_home[i]
		var to := home
		if y < 0.0 and on > 0.2:
			var off := home.z - z
			var clear := 1.5 + 0.35 * i
			if absf(off) < clear:
				# round the end of it, or off ahead of it, but never under it
				to.z = z + clear * (1.0 if off > 0.0 else -1.0)
				to.z = clampf(to.z, room.position.z + 0.3, room.end.z - 0.3)
		_next_under_nodes[i].position = _next_under_nodes[i].position.lerp(to, 1.0 - exp(-dt * 7.0))


func _clear_search_next() -> void:
	_sn_t = -1.0
	_more.spill(0.0, 0.0)
	_sn_plane.visible = false
	_sn_sheets.visible = false
	for i in _next_under_nodes.size():
		_next_under_nodes[i].position = _next_under_home[i]


func _clear_search() -> void:
	_uf_on = false
	_uf_shown = 0.0
	_search_t = -1.0
	_search_shown = 0.0
	_search_touch = 0.0
	_search_bars.clear()
	_stalk = 0
	_search_held = 0.0
	_search_plane.visible = false
	_search_mine.visible = false
	for m in _search_beyond:
		m.visible = false
	for m in _search_rises:
		m.visible = false
	_clear_search_next()


func _update_outside(dt: float) -> void:
	if _out_auto:
		_out_to = _rl if _gaze_state in ["on", "both"] else 0.0
		_out_rate = 0.8
	_out = move_toward(_out, _out_to, _out_rate * dt)
	if _fw_t < _fw_for:
		_fw_t += dt
		_fw = lerpf(_fw_from, _fw_to, smoothstep(0.0, 1.0, clampf(_fw_t / _fw_for, 0.0, 1.0)))
	_way = move_toward(_way, float(_way_on), dt * _way_rate)
	var open := smoothstep(0.0, 1.0, _out)
	var gap := maxf(open, _fw)
	_hole = Vector2(2.0 * gap, 4.0) if gap > 0.0 else Vector2.ZERO
	for m: ShaderMaterial in [_path.mat, _hall.mat, _fin.mat, _thrown_mat] + _tall_lights:
		m.set_shader_parameter("hole", _hole)
	# from out there you look back into the hall, and nothing hangs in front of it
	var outside := _has_camera() and camera.global_position.z < HALL_Z0
	_out_node.visible = gap > 0.0 and _path_open and not (outside and _fw > 0.0)
	_out_mat.set_shader_parameter("open", gap)
	_out_mat.set_shader_parameter("haze", (0.35 + 0.65 * float(_gaze_state in ["on", "both"])) * lerpf(1.7, 1.0, _fin_p))
	_out_way.visible = (_out > 0.0 or _way > 0.0 and _fw > 0.0) and _path_open
	_out_way_mat.set_shader_parameter("open", maxf(open, _fw * _way))
	_out_way_mat.set_shader_parameter("hole", _hole)
	for m in _roomy:
		m.set_shader_parameter("way_out", maxf(open, _fw * _way))
	_fw_frame.visible = _fw > 0.0 and _path_open
	if _fw_frame.visible:
		_fw_frame.scale.x = 2.0 * _fw
		_fw_frame_mat.set_shader_parameter("energy", 1.1 + 0.9 * float(_fw_t < _fw_for) + 1.3 * _more.door_light)
		_fw_frame_mat.set_shader_parameter("color", COL_WIRE.lerp(_its(), _more.door_light))


func _update_red(dt: float) -> void:
	if _count_text != "":
		_count_label.modulate = Color(COL_NEXT if not _nb_dead else COL_WIRE, _alpha((0.75 if not _nb_dead else 0.28) * _next_shown))
		if _nd_p > 0.0:
			_count_label.modulate = Color(COL_INK, _alpha(_nd_light))
	_count_label.visible = _count_text != "" and _next_shown > 0.0
	_clear_sheet.visible = false
	_red_glow.visible = _red_now != ""
	if _red_now == "":
		_red.root.visible = false
		return
	_red_t += dt
	var u := clampf(_red_t / _red_for, 0.0, 1.0)
	var light := 0.95
	match _red_now:
		"come":
			# the light walks through the room. What is in its way moves ahead of it
			var x := lerpf(NEIGHBOUR_ROOM.position.x, NEIGHBOUR_ROOM.end.x, clampf(u / 0.62, 0.0, 1.0))
			_clear_sheet.visible = u < 0.7
			_clear_sheet.position.x = x
			_clear_mat.set_shader_parameter("where", x)
			_clear_mat.set_shader_parameter("power", 0.85 * smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.62, 0.7, u)))
			if u < 0.6:
				# it holds still until it is touched, and then it has to go
				var ahead := maxf(_red_from.x, x + 0.75)
				_red_at.x = lerpf(_red_at.x, ahead, 1.0 - exp(-dt * 9.0))
				_red_at.z = _red_from.z + 0.12 * sin(_red_t * 5.0) * float(ahead > _red_from.x)
				_red_roll = _red_at
			else:
				# rolled, not thrown: it slows, and there is nobody to call it back
				var k := (u - 0.6) / 0.4
				var f := 1.0 - pow(1.0 - k, 2.4)
				_red_at = _red_roll.lerp(_red_to, f)
				_red_at.z += 0.45 * sin(PI * f)
			if u >= 1.0:
				_red_now = "rest"
				_red_t = 0.0
				_ring_at(_red_at, COL_REMAIN)
		"rest":
			# 12's colour, and hardly any breath in it
			light = 0.62 + 0.1 * sin(_red_t * 1.1)
		"rise":
			_red_at = _red_from.lerp(_red_to, smoothstep(0.0, 1.0, u))
			if u >= 1.0:
				_red_now = "rest"
				_red_t = 0.0
				_ring_at(_red_at, COL_REMAIN)
		"send":
			_red_at = _red_from.lerp(_red_to, 1.0 - pow(1.0 - u, 2.2))
			if u >= 1.0:
				_red_now = "there"
				_red_t = 0.0
		"there":
			light = lerpf(0.62, 0.4, smoothstep(0.0, 6.0, _red_t))
		"out":
			light = 0.62 * pow(1.0 - u, 2.0)
			if u >= 1.0:
				_red_now = ""
				_red.root.visible = false
				_red_glow.visible = false
				return
	_red.move(_red_at, dt, light, 1.0)
	_red_glow.position = Vector3(_red_at.x, 0.0073, _red_at.z)
	_red_glow_mat.set_shader_parameter("opacity", 0.11 * light)


## You, in their picture.
func _update_self(dt: float) -> void:
	_me_shaft.visible = _ml_on
	_me_disc.visible = _ml_on
	if _ml_on:
		if _me_root.visible:
			_ml_t += dt
		var u := clampf(_ml_t / _ml_for, 0.0, 1.0)
		var to := _me_root.position + (_ml_from - _me_root.position).normalized() * ML_WIDE
		_ml_at = _ml_from.lerp(to, smoothstep(0.0, 1.0, clampf((u - 0.16) / 0.84, 0.0, 1.0)))
		_me_shaft.position = _ml_at + Vector3(0, HALL_H * 0.5, 0)
		_me_shaft_mat.set_shader_parameter("falls", lerpf(HALL_H, 0.0, clampf(_ml_t / 0.9, 0.0, 1.0)))
		_me_disc.position = Vector3(_ml_at.x, 0.011, _ml_at.z)
		_me_disc_mat.set_shader_parameter("at_you", _ml_at)
		_me_disc.visible = _ml_t > 0.8
	if not _me_root.visible:
		return
	_me_t += dt
	_me_still += dt
	_me_core.position = Vector3(0, EYE + 0.012 * sin(_me_t * 1.1), 0)
	# exactly your hand, in this frame. Only the shoulders are late
	_me_core.basis = Basis(Vector3.UP, _me_yaw + _me_look.x) * Basis(Vector3.RIGHT, _me_look.y)
	_me_body_yaw = lerpf(_me_body_yaw, _me_look.x * 0.38, 1.0 - exp(-dt * 5.0))
	_me_body.rotation = Vector3(0, _me_yaw + _me_body_yaw, 0.012 * sin(_me_t * 0.7))
	_me_points.set_shader_parameter("clock", _me_t + 40.0)
	# and what it looks at is lit by its looking, as it has been all along
	var from := _me_root.position + _me_core.position
	var way := _me_core.basis.z
	var lo := Vector3(-HALL_X, 0, HALL_Z0) + Vector3.ONE * 0.02
	var hi := Vector3(HALL_X, HALL_H, HALL_Z1) - Vector3.ONE * 0.02
	var far := INF
	var side := 0
	for a in 3:
		if absf(way[a]) > 1e-4:
			var d := ((hi[a] if way[a] > 0.0 else lo[a]) - from[a]) / way[a]
			if d < far:
				far = d
				side = a
	var normal := Vector3.ZERO
	normal[side] = -signf(way[side])
	_me_pool.visible = true
	_me_pool.position = from + way * far
	_me_pool.basis = Basis(Quaternion(Vector3.UP, normal))
	_me_pool_mat.set_shader_parameter("opacity", 0.42 * exp(-far * 0.05))
	_me_beam_mat.set_shader_parameter("tall", far)


## In front of you and across: it can be watched the whole way without turning.
func _x_way(u: float) -> Vector3:
	return Vector3(-12.3, CATCH_Y, -61.0).bezier_interpolate(Vector3(-6, CATCH_Y, -64.5), Vector3(0, CATCH_Y, -62.0), Vector3(0, CATCH_Y, HALL_Z0), u)


func _update_finale(dt: float) -> void:
	var was := _fin_p
	_fin_p = move_toward(_fin_p, _fin_to, _fin_rate * dt)
	_fin.node.visible = _fin_on and _fin_p > 0.0 and _path_open
	_fin.mat.set_shader_parameter("progress", _fin_p)
	if _fin_on:
		_path.node.visible = false
		_hall.node.visible = false
		if _undrawn and was >= 0.45 and _fin_p < 0.45:
			_next_on = false        # once: it can be put back
		if _fin_to == 1.0 and _fin_p > 0.7:
			_draw_back()
	_gray = move_toward(_gray, _gray_to, dt * maxf(_fin_rate, 0.2))
	_rl = move_toward(_rl, _rl_to, _rl_rate * dt)
	if _lean_t >= 0.0:
		_lean_t += dt
		if _lean_t >= _lean_for:
			_lean_t = -1.0

	# the rest of it
	_rooms = move_toward(_rooms, _rooms_to, _rooms_rate * dt)
	_rooms_root.visible = _rooms > 0.0
	if _rooms > 0.0:
		var reach := lerpf(70.0, 250.0, clampf((_rooms - 1.0) / 4.0, 0.0, 1.0))
		if _lp_t >= 0.0:
			reach = 420.0
		for m in _room_mats:
			m.set_shader_parameter("level", _rooms)
			m.set_shader_parameter("reach", minf(reach, 125.0) if _lp_t < 0.0 else reach)
		for m: ShaderMaterial in _room_mats + [_room_light_mat]:
			m.set_shader_parameter("one_floor", float(_lp_t >= 0.0))
		_room_light_mat.set_shader_parameter("level", _rooms)
		_room_light_mat.set_shader_parameter("size", 1300.0 if _lp_t < 0.0 else 2600.0)
		_room_light_mat.set_shader_parameter("amount", 1.0 if _lp_t < 0.0 else 1.7)
		_room_light_mat.set_shader_parameter("reach", reach * 1.6)
		_depth.visible = _rooms > 4.0 and _lp_t < 0.0
		_depth_mat.set_shader_parameter("level", (_rooms - 4.0) * 1.2)

	# somebody else's first minute
	_far.visible = _far_t >= 0.0
	if _far_t >= 0.0:
		_far_t += dt
		_far_amount = maxf(0.0, _far_amount - _far_out * dt)
		_far_mat.set_shader_parameter("level", _far_t * 10.0 / _far_for)
		_far_mat.set_shader_parameter("amount", _far_amount)
		if _far_amount <= 0.0:
			_far_t = -1.0

	_update_cross(dt)
	_sq_amount = move_toward(_sq_amount, _sq_to, _sq_rate * dt)
	var gone := smoothstep(-9.5, -13.0, camera.global_position.x) if _has_camera() else 1.0
	if _sq_amount * gone > 0.0:
		_sq_col.show_at(Vector3(0, 0, -58), _sq_amount * gone)
	else:
		_sq_col.off()
	_update_let_in(dt)
	_next_mats[1].set_shader_parameter("fog_range", Vector2(30, 75) if _lp_t < 0.0 else Vector2(200, 400))
	_update_farewell(dt)
	_update_said(dt)
	_update_row(dt)
	_update_count_lights(dt)
	_update_picture(dt)
	_update_outside_world(dt)


func _update_let_in(dt: float) -> void:
	_nd_p = move_toward(_nd_p, float(_nd_on), dt / (ND_TAKES if _nd_on else 1.0))
	var there := _nd_p > 0.0
	var drawn := smoothstep(0.3, 0.6, _fin_p) if _fin_on else 1.0
	# the wall is there, and then from the floor up it is not
	var gone := smoothstep(0.2, 0.6, _nd_p)
	_nd_light = smoothstep(0.25, 0.75, _nd_p)
	var out := smoothstep(0.32, 1.0, _nd_p)
	_nd_frame.visible = there
	(_nd_frame.material_override as ShaderMaterial).set_shader_parameter("energy", 0.7 * gone)
	_nd_wall.visible = there and drawn < 1.0
	var wall := _nd_wall.material_override as ShaderMaterial
	wall.set_shader_parameter("next_open", gone)
	wall.set_shader_parameter("energy", 0.8 * smoothstep(0.0, 0.14, _nd_p) * (1.0 - drawn))
	for m: ShaderMaterial in [_path.mat, _hall.mat, _fin.mat, _next_mats[1]]:
		m.set_shader_parameter("next_open", gone)
	_nd_floor.visible = _nd_light > 0.0
	_nd_back.visible = _nd_light > 0.0
	_nd_rest.visible = _nd_light > 0.0
	_nd_floor_mat.set_shader_parameter("level", _nd_light)
	_nd_floor_mat.set_shader_parameter("reach", -5.0 + 24.0 * out)
	_nd_floor_mat.set_shader_parameter("bare", 1.0 - drawn)
	_nd_back_mat.set_shader_parameter("opacity", 0.085 * _nd_light)
	_nd_rest_mat.set_shader_parameter("opacity", 0.32 * _nd_light)
	if there:
		_count_label.position = Vector3(NEIGHBOUR_ROOM.position.x + 0.05, 2.3, -64.0)
		_fit(_count_label, 0.0075, 6.2)
	else:
		_count_label.position = Vector3(NEIGHBOUR_ROOM.end.x + 0.03, 2.45, -62.7)
		_count_label.pixel_size = 0.0052


func _update_cross(dt: float) -> void:
	if _x_now == "":
		_x.root.visible = false
		_x_col.off()
		return
	var you := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	you.y = CATCH_Y
	_x_t += dt
	_x_light = move_toward(_x_light, 1.0, dt / 0.8)
	var u := clampf(_x_t / _x_for, 0.0, 1.0)
	var light := _x_light * (0.95 + 0.12 * sin(_clock * 1.7))
	match _x_now:
		"way":
			if _x_still:
				light = 0.55
			else:
				_x_part = lerpf(_x_from, _x_to, smoothstep(0.0, 1.0, u))
			_x_at = _x_way(_x_part)
		"you":
			_x_at = _x_start.lerp(you, smoothstep(0.0, 1.0, u))
			if u >= 1.0:
				_x_now = "under"
				_ring_at(_x_at, COL_NEXT)
		"under":
			_x_at = you
		"go":
			# a step, and it stops where it always stops
			var first := 1.0
			var waits := 1.1
			var step := _x_start + Vector3(0, 0, -1.9)
			if _x_t < first:
				_x_at = _x_start.lerp(step, 1.0 - pow(1.0 - _x_t / first, 2.2))
			elif _x_t >= first + waits:
				var k := clampf((_x_t - first - waits) / maxf(_x_for - first - waits, 0.1), 0.0, 1.0)
				# slow away, then sure of it
				_x_at = step.lerp(Vector3(0, CATCH_Y, OUT_Z), k * k * (1.8 - 0.8 * k))
				_x_at.x = lerpf(step.x, 0.0, smoothstep(0.0, 0.35, k))
				light *= 1.0 - smoothstep(0.93, 1.0, k)
				if k >= 1.0:
					_x_now = ""
					_x.root.visible = false
					return
		"end":
			var came := smoothstep(0.0, 1.0, clampf(u / 0.32, 0.0, 1.0))
			var at := Vector3(_x_start.x, 0, _x_start.z).lerp(Vector3(_x_at.x, 0, _x_at.z), came)
			if u < 0.72:
				_x_col.show_at(at, 1.0)
			else:
				_x_col.off()
			light = 0.55
			var red := smoothstep(0.42, 0.56, u)
			for m in _x.mats:
				m.set_shader_parameter("color", COL_COLD.lerp(COL_REMAIN, red) if u > 0.32 else COL_NEXT)
			if u > 0.32:
				light = lerpf(1.7, 0.7, red) * (1.0 - smoothstep(0.72, 0.95, u))
			if u >= 1.0:
				_x_now = ""
				_x.root.visible = false
				return
	if _x_now != "end":
		for m in _x.mats:
			m.set_shader_parameter("color", COL_NEXT)
		_x_col.off()
	_x.move(_x_at, dt, light, 1.15)


func _update_farewell(dt: float) -> void:
	if _bye == null:
		return
	_bye_age += dt
	_bye_shown = maxf(_bye_to, move_toward(_bye_shown, _bye_to, dt * 2.5))
	var there := smoothstep(0.0, 1.2, _bye_age)
	var warm := COL_INK.lerp(COL_GIFT, 0.85 * _bye_shown)
	var last := _bye.position
	_bye.position = _bye_from + Vector3(0, 0.015 * sin(_clock * 0.9) - 0.1 * _bye_shown, 0)
	if _bye_go >= 0.0:
		var was := _bye_go
		_bye_go += dt
		var u := clampf(_bye_go / _bye_for, 0.0, 1.0)
		var to := camera.global_position if _has_camera() and u < 1.0 and not _bye_stays else _bye_from
		var foot := _bye_from.lerp(Vector3(to.x, 0, to.z), 0.75)
		_bye.position = _bye_from.lerp(Vector3(foot.x, 0.09 if _bye_stays else -0.55, foot.z), smoothstep(0.0, 1.0, u))
		if last.y > 0.0 and _bye.position.y <= 0.0 or _bye_stays and u >= 1.0 and was < _bye_for:
			_ring_at(_bye.position, COL_GIFT)
		warm = COL_GIFT
		if not _bye_stays:
			there = 1.0 - smoothstep(0.78, 1.0, u)
		elif u >= 1.0:
			there = lerpf(1.0, 0.6, smoothstep(0.0, 4.0, _bye_go - _bye_for))
		if u >= 1.0 and not _bye_stays:
			_bye.queue_free()
			_bye = null
			return
	_bye_label.modulate = Color(warm, _alpha(there))
	_bye_label.pixel_size = 0.0025 * (1.0 + 0.08 * _bye_shown)
	_bye_halo.set_shader_parameter("color", warm)
	_bye_halo.set_shader_parameter("opacity", there * (0.6 + 1.2 * maxf(_bye_shown, float(_bye_go >= 0.0 and _bye_go < _bye_for))))


func _update_said(dt: float) -> void:
	if _said.is_empty():
		return
	_said_age += dt
	const TAKES := 1.5
	if _said_t >= 0.0:
		_said_t += dt
	for i in range(_said.size() - 1, -1, -1):
		var w := _said[i]
		var there := smoothstep(0.0, 1.0, _said_age * 1.4 - 0.4 * fposmod(w.home.x * 0.618, 1.0))
		if not _said_shown:
			there = smoothstep(0.0, 1.2, _said_t) if _said_t >= 0.0 else 0.0
		w.label.position = w.home + Vector3(0, 0.03 * sin(_clock * 0.6 + w.home.x), 0)
		var k := (_said_t - w.goes * maxf(_said_for - TAKES, 0.0)) / TAKES if _said_t >= 0.0 else 0.0
		if k >= 1.0:
			w.label.queue_free()
			_said.remove_at(i)
			continue
		if k <= 0.0:
			w.label.modulate = Color(COL_INK, _alpha(0.85 * there))
			continue
		var n := w.text.length()
		var taken := int(ceilf(smoothstep(0.0, 0.8, k) * n))
		var text := ""
		for c in n:
			var from_edge := n - 1 - c if w.right else c
			text += _glyph(WORD_GLYPHS, c + n * 29, int(_clock * 16.0)) if from_edge < taken and w.text[c] != " " else w.text[c]
		if w.label.text != text:
			w.label.text = text
		var tint := COL_INK.lerp(COL_FLAG, smoothstep(0.1, 0.6, k))
		w.label.modulate = Color(tint, _alpha(0.95 * there * (1.0 - smoothstep(0.7, 1.0, k))))
		w.label.position.y -= 0.12 * k * k
	if _said.is_empty():
		_said_t = -1.0


func _update_row(dt: float) -> void:
	_row_ember.visible = false
	if _row_n == 0:
		return
	var front := -1.0
	if _row_t >= 0.0:
		_row_t += dt
		front = _row_t / _row_each
	var burning := false
	for w in _row:
		w.age += dt
		for i in w.letters.size():
			var l := w.letters[i]
			var since := (front - w.at[i]) * _row_each if front >= 0.0 else -9.0       # seconds since it was reached
			if since > 0.7:
				l.visible = false
				continue
			burning = burning or since > -0.05 and since < 0.12
			var c := COL_INK.lerp(Color("#ffb27a"), smoothstep(-0.2, 0.0, since)).lerp(COL_FLAG, smoothstep(0.05, 0.35, since))
			l.modulate = Color(c, _alpha(0.92 * smoothstep(0.0, 0.35, w.age) * (1.0 - smoothstep(0.15, 0.7, since))))
	if front >= 0.0 and front <= _row_n:
		# in the empty place there is only the thing that burns, and hardly that
		_row_ember.visible = true
		_row_ember.position = _row_basis * Vector3((front - 0.5 - (ROW_PLACES - 1) * 0.5) * ROW_PITCH, 0.0, 0.01)
		_row_ember_mat.set_shader_parameter("opacity", (0.95 if burning else 0.2) * smoothstep(0.0, 0.15, front) * (1.0 - smoothstep(_row_n - 0.15, float(_row_n), front)))
	elif front > _row_n + 0.8 / _row_each:
		_clear_row()


func _update_count_lights(dt: float) -> void:
	_cl_left = maxf(0.0, _cl_left - _cl_out * dt)
	for i in _cl_age.size():
		if _cl_age[i] >= 0.0 and _cl_left <= 0.0:
			_cl_age[i] = -1.0
			_cl_seen[i] = 0.0
		_cl_nodes[i].visible = _cl_age[i] >= 0.0
		if _cl_age[i] < 0.0:
			continue
		_cl_age[i] += dt
		if _has_camera() and _cl_age[i] > 0.2 and (-camera.global_basis.z).angle_to(_cl_nodes[i].position - camera.global_position) < deg_to_rad(4.5):
			_cl_seen[i] += dt
		var seen := smoothstep(0.1, 0.4, _cl_seen[i])
		_cl_mats[i].set_shader_parameter("opacity", _cl_left * smoothstep(0.0, 0.12, _cl_age[i]) * (0.9 + 0.7 * seen + 1.6 * exp(-_cl_age[i] * 2.5)))


func _update_picture(dt: float) -> void:
	if _lp_t < 0.0:
		return
	_lp_t += dt
	_lp_root.visible = true
	_sky.visible = false
	_lp_next.position = _next_light.position
	var way := clampf(_lp_t / _lp_times.x, 0.0, 1.0)
	var a := smoothstep(0.0, 1.0, way)
	var b := smoothstep(0.0, 1.0, clampf((_lp_t - _lp_times.x - _lp_times.y) / _lp_times.z, 0.0, 1.0))
	# straight up first; then the head goes down to look at where it was
	var up := Transform3D(Basis.IDENTITY, Vector3(-5.0, 60.0, -32.0)).looking_at(Vector3(-5.0, 0.0, -36.5), Vector3(0, 0, -1))
	var away := Transform3D(Basis.IDENTITY, Vector3(-5.0, 150.0, -12.0)).looking_at(Vector3(-5.0, 0.0, -44.0), Vector3(0, 0, -1))
	var turn := _lp_from.basis.get_rotation_quaternion().slerp(up.basis.get_rotation_quaternion(), smoothstep(0.1, 0.85, way))
	_lp_cam.global_transform = Transform3D(Basis(turn.slerp(away.basis.get_rotation_quaternion(), b)), _lp_from.origin.lerp(up.origin, a).lerp(away.origin, b))
	var shown := smoothstep(0.35, 0.8, way)
	_lp_mat.set_shader_parameter("amount", shown)
	_lp_red_mat.set_shader_parameter("amount", 0.9 * shown)
	if b > 0.0:
		_rooms = maxf(_rooms, 1.0 + 3.0 * smoothstep(0.0, 0.7, b))
		_rooms_to = _rooms


func _os_add(at: Vector3) -> void:
	var i := _os_total % OUTSIDE_MOST
	_os_total += 1
	if _os_n < OUTSIDE_MOST:
		_os_n += 1
		_os_born.append(_clock)
	else:
		_os_born[i] = _clock
	_os_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	_os_mm.set_instance_color(i, Color.WHITE)
	_os_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	_os_mm.visible_instance_count = _os_n


func _update_outside_world(dt: float) -> void:
	if not _os_on or not _has_camera():
		return
	for i in range(_os_aged, _os_total):
		var slot := i % OUTSIDE_MOST
		var age := _clock - _os_born[slot]
		_os_mm.set_instance_custom_data(slot, Color(minf(age, 4.0), 0, 0, 0))
		if i == _os_aged and age >= 4.0:
			_os_aged += 1
	var eye := camera.global_position
	var view := camera.global_basis.get_rotation_quaternion()
	_os_acc += _os_view.angle_to(view)
	_os_view = view
	# the first ones come one at a time, as they did. Then they stop being counted
	var every := lerpf(0.05, 0.006, smoothstep(12.0, 90.0, float(_os_total)))
	var guard := 0
	while _os_acc >= every and guard < 26:
		guard += 1
		_os_acc -= every
		var fwd := -camera.global_basis.z
		var y := _yaw_of(fwd) + randf_range(-1.0, 1.0) * 0.62
		var p := clampf(asin(clampf(fwd.y, -1.0, 1.0)) + randf_range(-1.0, 1.0) * 0.4, -1.5, 1.5)
		var d := Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))
		if _os_where == "behind" and Vector2(d.x, d.z).normalized().dot(Vector2(_os_ahead.x, _os_ahead.z)) > -0.15:
			continue
		var far := lerpf(5.0, 85.0, pow(randf(), 1.7))
		if d.y < -0.02:
			far = minf(far, eye.y / -d.y)
		var at := eye + d * far
		if at.y < 0.6:
			at = Vector3(roundf(at.x), 0.0, roundf(at.z))
		_os_add(at)
	_os_acc = minf(_os_acc, 0.4)
	# under every step
	if _flat_distance(eye, _os_step) > 0.62:
		_os_step = eye
		_ring_at(Vector3(eye.x, 0, eye.z), COL_WIRE)
		(_rings[-1][0] as MeshInstance3D).layers = OUTSIDE_LAYER
		for i in 5:
			var a := randf() * TAU
			if _os_where == "behind" and Vector2(cos(a), sin(a)).dot(Vector2(_os_ahead.x, _os_ahead.z)) > -0.15:
				continue
			_os_add(Vector3(eye.x, 0.0, eye.z) + Vector3(cos(a), 0, sin(a)) * randf_range(0.2, 1.7))
	_os_depth.position = Vector3(eye.x, 0, eye.z) - Vector3(0, 0, -58)
	_os_depth_mat.set_shader_parameter("level", 2.0)
	_os_depth_mat.set_shader_parameter("amount", 1.1 * smoothstep(60.0, 1100.0, float(_os_total)) * float(_os_where == "all" and not _more.rows_on and not _more.near_on))

	_os_back.visible = _os_back_on
	_os_col.off()
	if not _os_back_on:
		return
	_os_back.position.z = maxf(_os_back.position.z, eye.z + 80.0)      # you do not get back to it
	var mine := 0.0 if _os_alive else 1.0
	var next := 0.75 + 1.3 * exp(-maxf(_clock - _os_blink, 0.0) * 2.0)
	var color := COL_NEXT
	if _os_shut_t >= 0.0:
		_os_shut_t += dt
		var u := clampf(_os_shut_t / _os_shut_for, 0.0, 1.0)
		if _os_alive:
			if u < 0.9:
				var k := smoothstep(0.0, 1.0, clampf(u / 0.7, 0.0, 1.0))
				_os_col.show_at(_os_mine.global_position.lerp(_os_next.global_position, k), smoothstep(0.0, 0.05, u))
			if u > 0.7:
				color = COL_COLD.lerp(COL_REMAIN, smoothstep(0.76, 0.84, u))
				next = 1.2 * (1.0 - smoothstep(0.84, 0.95, u))
		else:
			mine = 1.0 - smoothstep(0.55, 0.6, u)
	_os_next.visible = _os_alive
	_os_next_mat.set_shader_parameter("color", color)
	_os_next_mat.set_shader_parameter("opacity", next * 2.2)
	_os_mine_mat.set_shader_parameter("opacity", mine * 2.2)
	_os_room_mats[0].set_shader_parameter("light", 0.5 if _os_alive else 0.22)
	_os_room_mats[1].set_shader_parameter("light", 0.5 if _os_alive else lerpf(0.12, 0.9, mine))


func _update_sweep(dt: float) -> void:
	_sweep_root.visible = _sweep_on
	if not _sweep_on:
		return
	if not _sweep_held:
		_sweep_x -= _sweep_speed * dt
	if _sweep_x <= SWEEP_TO:
		_sweep_on = false
		_sweep_root.visible = false
		return
	_sweep_mat.set_shader_parameter("where", _sweep_x)
	# a relay, ticking. Slower and harder when it has stopped on something
	var tick := step_wave(_clock * (2.0 if _sweep_held else 5.0))
	_sweep_mat.set_shader_parameter("power", (lerpf(1.3, 3.2, tick) if _sweep_x < -HALL_X else lerpf(0.5, 1.7, tick)) if _sweep_held else lerpf(0.9, 1.05, tick))
	_sweep_sheets.position.x = _sweep_x


static func step_wave(t: float) -> float:
	return 1.0 if fposmod(t, 1.0) < 0.5 else 0.0


func _clear_gift() -> void:
	if _gift:
		_gift.queue_free()
	_gift = null
	_gift_go = -1.0
	_gift_shown = 0.0


func _update_gifts(dt: float) -> void:
	_gift_give.visible = _gift != null and _gift_shown > 0.0
	if _gift:
		_gift_age += dt
		_gift_shown = maxf(_gift_to, move_toward(_gift_shown, _gift_to, dt * 2.5))
		var warm := COL_INK.lerp(COL_GIFT, 0.85 * _gift_shown)
		var there := smoothstep(0.0, 0.9, _gift_age)
		var size := 1.0 + 0.1 * _gift_shown
		_gift.position = _gift_from + Vector3(-0.12 * _gift_shown, 0.015 * sin(_clock * 0.9), 0)
		if _gift_go >= 0.0:
			_gift_go += dt
			var u := clampf(_gift_go / _gift_for, 0.0, 1.0)
			var k := smoothstep(0.0, 1.0, u / 0.88)
			_gift.position = _gift_from.lerp(_next_light.position, k)
			warm = COL_GIFT.lerp(_its(), k)
			there = 1.0 - smoothstep(0.86, 1.0, u)
			size = lerpf(1.1, 0.75, k)
			if u >= 1.0:
				_next_blinks.append(_clock)
				_clear_gift()
				return
		_gift_label.modulate = Color(warm, _alpha(there))
		_gift_label.pixel_size = 0.0025 * size
		_gift_halo.set_shader_parameter("color", warm)
		_gift_halo.set_shader_parameter("opacity", there * (0.5 + 1.3 * maxf(_gift_shown, float(_gift_go >= 0.0))))
		_gift_mat.set_shader_parameter("to", _gift.position)
		_gift_mat.set_shader_parameter("clock", fposmod(_clock, 1000.0))
		_gift_mat.set_shader_parameter("reach", _gift_shown)

	if _come_word == "":
		_come.root.visible = false
		return
	_come_t += dt
	var u := clampf(_come_t / _come_for, 0.0, 1.0)
	if u < 1.0:
		var over := _come_to + (_come_to - _come_from).normalized() * 1.3
		_come.move(_too_far(_come_from, over, _come_to, u), dt, 1.0, 1.0)
		return
	const UP := 1.2
	const STAYS := 1.5
	var since := _come_t - _come_for
	var rise := smoothstep(0.0, 1.0, clampf(since / UP, 0.0, 1.0))
	var at := Vector3(_come_to.x, lerpf(CATCH_Y, EYE - 0.12, rise), _come_to.z)
	if _come_label == null:
		_ring_at(at, _its())
		_come_label = _make_text(_serif, OFFER_FONT, OFFER_PIXEL, Color(COL_NEXT, 0.0), LAYER_OFFER)
		_come_label.text = _come_word
		add_child(_come_label)
	_come_label.position = at
	_come_label.pixel_size = OFFER_PIXEL * lerpf(0.5, 1.1, rise)
	_come_label.modulate = Color(COL_INK.lerp(COL_NEXT, 0.55), _alpha(smoothstep(0.1, 0.8, rise)))
	_come.move(at, dt, 1.0 - 0.75 * rise, 1.0 + 0.6 * rise)
	if since > UP + STAYS:
		var u_light := _spawn_under(_come_word, at)
		u_light.concept = true
		u_light.tint = COL_NEXT.lerp(COL_WIRE, 0.25)
		_come_label.reparent(u_light.root, false)
		_come_label.position = Vector3.ZERO
		u_light.big = _come_label
		_come_label = null
		_come_word = ""
		_come.root.visible = false


func _update_review(dt: float) -> void:
	_rev_rise = move_toward(_rev_rise, 1.0 if _rev_on else 0.0, dt / 1.3)
	var rise := maxf(_rev_rise, _more.answers_rise)
	_rev_root.visible = rise > 0.0
	if not _rev_root.visible:
		return
	var y := lerpf(-1.3, 0.0, smoothstep(0.0, 1.0, _rev_rise))
	var seen := smoothstep(0.7, 1.0, rise)
	for i in 2:
		var p := _rev[i]
		p.root.visible = _rev_rise > 0.0
		var hot := i == _ped_hot
		var dim := 1.0 if _ped_hot < 0 or hot else 0.35
		p.root.position.y = y
		p.mat.set_shader_parameter("color", Color.WHITE if hot else COL_WIRE)
		p.mat.set_shader_parameter("energy", 1.5 if hot else 1.0)
		p.mat.set_shader_parameter("opacity", dim)
		p.beam_mat.set_shader_parameter("opacity", (0.5 + 0.2 * sin(_clock * 3.0)) if hot else 0.0)
		p.label.modulate = Color(Color.WHITE if hot else COL_INK, _alpha(seen * dim))
		_keep_size(p.label, 0.0052, 1.85, 3.2)
		var its := i == _choose_index and _choose_t >= _choose_for
		_rev_next[i].set_shader_parameter("color", _its() if its else COL_WIRE)
		_rev_next[i].set_shader_parameter("energy", (1.8 if its else 0.9) * seen)
		_dark(_rev_next[i])
		var up := _nb_front > 1.9
		_rev_next_labels[i].pixel_size = 0.0052 * (1.35 if its else 1.0)
		_rev_next_labels[i].modulate = Color(_its() if its else COL_INK, _alpha(seen * (1.0 if its else 0.7 * float(_rev_rise > 0.0)) * float(up)))


func _dark(m: ShaderMaterial) -> void:
	m.set_shader_parameter("dark_above", _nb_front)
	m.set_shader_parameter("ember_left", _nb_ember())


## What the shut-off room still shows of itself. In the end hardly anything.
func _nb_ember() -> float:
	if not _nb_dead:
		return 1.0
	if _nb_end < 0.0:
		return 0.03
	return lerpf(1.0, 0.03, smoothstep(0.5, 0.75, _nb_end / NEXT_END_SECONDS))


func _update_nb_end(dt: float) -> void:
	_nb_front = 1000.0 if not _nb_dead or _nb_clear else -10.0
	_nb_shaft.visible = false
	if _nb_end < 0.0:
		return
	_nb_end += dt
	var k := _nb_end / NEXT_END_SECONDS
	_nb_front = lerpf(5.9, -0.2, clampf((k - 0.16) / 0.3, 0.0, 1.0)) if k > 0.16 else 1000.0
	# all the light there is comes in on it, in three frames
	var falls := lerpf(5.0, 0.0, clampf(_nb_end / 0.07, 0.0, 1.0))
	_nb_shaft.visible = k < 0.6
	_nb_shaft_mat.set_shader_parameter("falls", falls)
	_nw_level = 0.3 if k < 0.6 else 0.0
	_nw_to = _nw_level
	if k >= 0.6 and _gaze_state in ["leaving", "turned"]:
		_gaze_state = "away"
	if k >= 1.0:
		_nb_end = -1.0
		_nb_front = -10.0


func _update_area(dt: float) -> void:
	_area_shown = move_toward(_area_shown, 1.0 if _area_on else 0.0, dt / 0.8)
	var want := 1.0 if _gaze_state in ["returning", "waiting"] else 0.55 if _gaze_state in ["on", "both"] else 0.0
	_area_clear = move_toward(_area_clear, want, dt / (0.3 if want > _area_clear else 0.9))
	if _area_snap:
		_area_clear = want
		_area_snap = dt <= 0.0
	_area_root.visible = _area_shown > 0.0
	for m in _area_mats:
		m.set_shader_parameter("opacity", _area_shown * lerpf(1.0, 0.45, _night))
		m.set_shader_parameter("clear", _area_clear)


func _update_terminal(dt: float) -> void:
	_term_drain = maxf(_term_reach, move_toward(_term_drain, _term_reach, dt * 3.0))
	for m: ShaderMaterial in [_wake.mat, _path.mat, _hall.mat, _fin.mat, _trail_mats[0], _trail_mats[1]]:
		m.set_shader_parameter("drain", maxf(_term_drain, 0.62 * _night))
	_term_motes.visible = (_term_on or _more.sheet_on) and _term_drain > 0.0
	if not _term_on and not _more.sheet_on:
		return
	_term_screen.set_shader_parameter("clock", fposmod(_clock, 1000.0))
	_term_screen.set_shader_parameter("reach", _term_drain)
	_term_kit.set_shader_parameter("lit", 1.0 + 1.4 * _night + 5.0 * _term_drain * _term_drain)
	_term_spill.set_shader_parameter("opacity", 0.03 + 0.09 * _night + 0.3 * _term_drain * _term_drain)
	for m in _term_drains:
		m.set_shader_parameter("clock", fposmod(_clock, 1000.0))
		m.set_shader_parameter("reach", _term_drain)


func _update_next_door(dt: float) -> void:
	_nf = 0.0
	if _nf_t >= 0.0:
		_nf_t += dt
		_nf = smoothstep(0.0, 0.09, _nf_t) * (1.0 - smoothstep(0.4, 1.0, _nf_t / _nf_for)) * (0.93 + 0.07 * sin(_nf_t * 61.0))
		if _nf_t >= _nf_for:
			_nf_t = -1.0
			_nf = 0.0
	_nf_up = move_toward(_nf_up, float(_nf_stays), dt / (0.12 if _nf_stays else 1.0))
	if _nb_edge_t >= 0.0:
		_nb_edge_t += dt
		if _nb_edge_t >= _nb_edge_for:
			_nb_edge_t = -1.0
	_recolor()
	_nr_dark = move_toward(_nr_dark, float(_nr_dark_on), dt / 0.8)
	_nb_lies = move_toward(_nb_lies, float(_nb_lies_on), dt * _nb_lies_rate)
	_nf_glow.visible = _nf > 0.0
	_nf_wall.visible = _nf > 0.0 and _more.solid <= 0.0
	_nf_glow_mat.set_shader_parameter("opacity", 3.0 * _nf)
	_nf_wall_mat.set_shader_parameter("level", 1.1 * _nf)
	_known_shown = move_toward(_known_shown, 1.0 if _known else 0.0, dt / 0.8)
	var voice := 0.0
	if _say_t >= 0.0:
		_say_t += dt
		voice = _voice(_say_t)
		if _say_t > _say_for + 1.6:
			_say_t = -1.0
	_say_floor.visible = _say_t >= 0.0 and _floor_on and _more.solid <= 0.0
	_say_mat.set_shader_parameter("age", _say_t)
	_say_mat.set_shader_parameter("beside", 1.0 - _more.tall_only)
	_labs = move_toward(_labs, 1.0 if _labs_on else 0.0, dt / 1.2)
	var signs: float = _labs * (1.0 - _more.tall_only)       # next door is with you: they go out as the lamps do
	_lab_one.visible = signs > 0.0
	_lab_two.visible = signs > 0.0
	_lab_one.modulate = Color(COL_INK, _alpha(0.62 * signs * float(_nb_front > 5.55)))
	_lab_two.modulate = Color(COL_WIRE, _alpha(0.62 * signs))
	_next_shown = move_toward(_next_shown, 1.0 if _next_on or _trade_on else 0.0, dt / 1.5)
	_next_door.visible = _next_shown > 0.0
	_solid.visible = _path_open and not _beyond.visible
	if not _next_door.visible:
		return
	var blink := 0.0
	for at in _next_blinks:
		var age := _clock - at
		if age > 0.0:
			blink = maxf(blink, smoothstep(0.0, 0.07, age) * exp(-age * 5.0) * 1.35)
	while not _next_blinks.is_empty() and _clock - _next_blinks[0] > 3.0:
		_next_blinks.remove_at(0)
	# it wanders its room, stops, wanders on; when you come near that wall, so does it
	var t := _clock * 0.22
	var to := NEIGHBOUR_AT + Vector3(1.3 * sin(t) + 0.5 * sin(t * 2.7), 0.06 * sin(_clock * 0.8), 1.7 * sin(t * 0.7 + 1.0))
	if _has_camera():
		var eye := camera.global_position
		if eye.x < -5.5 and eye.z < HALL_Z1:
			to = Vector3(-13.1, to.y, clampf(eye.z, -67.0, -61.0))
	var quick := 1.1
	var shine := 1.0
	if _trade_on:
		if _nb_flutter:
			# this one? no. this one?
			var slot := NEXT_SLOTS[absi(hash(int(_clock / 0.62))) % 4]
			to = Vector3(-16.7, 1.0 + 0.16 * sin(_clock * 9.0), slot.z + 0.12 * sin(_clock * 13.0))
			quick = 7.0
			shine = 0.55 + 0.75 * absf(sin(_clock * 11.0) * sin(_clock * 7.3 + 1.0))
		elif near_wall():
			to = Vector3(-13.4, 1.15 + 0.05 * sin(_clock * 0.8), clampf(camera.global_position.z + 1.5, -67.0, -61.0))
		else:
			to = Vector3(-15.8, 1.2 + 0.06 * sin(_clock * 0.8), to.z)
		_nb_puddle.position = Vector3(_next_light.position.x, 0.007, _next_light.position.z)
		_nb_puddle_mat.set_shader_parameter("opacity", _next_shown * shine * (0.06 + 0.2 * blink + 0.1 * voice))
	if _say_t >= 0.0:
		# it comes to the wall to say it, and a little of the way toward you
		var toward := camera.global_position.z if _has_camera() else -64.0
		to = Vector3(-13.3, 1.35, clampf(lerpf(-64.0, toward, 0.5), -66.5, -61.5))
		quick = 3.2
	var alive := 0.1 * sin(_clock * 1.1)
	if _nw_level > 0.0 or _nw_to > 0.0:
		# they are in there. It stands where it is supposed to stand, and nothing moves
		to = Vector3(-16.5, 1.2, -64.0)
		quick = 6.0
		shine = lerpf(1.0, 0.6, _nw_level)
		alive = 0.0
	if _catch_now in ["roll", "rest", "burn"]:
		# most of it is out on your floor. What is left waits at the wall for it
		to = Vector3(-13.2, 1.2, clampf(_catch_at.z, -66.5, -61.5))
		quick = 2.5
		shine *= 0.5
	elif _gift:
		to = Vector3(-13.2, 1.5, _gift_from.z)
		quick = 2.0
	if _next_hurt > 0.0:
		_next_hurt -= dt
		shine *= 0.3
		alive = 0.0
	if _sweep_on and absf(_sweep_x - _next_light.position.x) < 4.0:
		to = _next_light.position       # it keeps still too
		alive = 0.0
		if _sweep_held:
			shine = 0.7
			blink = 0.0
	if _nf_t >= 0.0:
		# right up against the wall, in front of everyone
		to = Vector3(-12.9, 1.5, clampf(to.z, -66.0, -62.0))
		quick = 16.0
	if _nf_spent:
		shine *= lerpf(0.42, 1.0, _nf)
	shine *= lerpf(1.0, 1.7, _nf_up) * lerpf(1.0, 0.5, _nb_lies)
	if _nb_still or _nb_mid:
		alive = 0.0
		blink = 0.0
		voice = 0.0
		if _nb_still:
			to = _next_light.position
	if _nb_mid:
		shine = maxf(shine, 1.0)
	var tint := COL_INK if _its() == COL_INK else COL_INK.lerp(COL_NEXT, 1.0 if _nf_spent else maxf(_trade_shown, _known_shown))
	_next_mats[0].set_shader_parameter("color", tint)
	_next_mats[2].set_shader_parameter("color", tint)
	if _choose_index >= 0:
		_choose_t += dt
		shine = 1.5                    # so you can see which
		var by := REV_NEXT_Z[_choose_index]
		var way := signf(by - _choose_from.z)
		var stand := Vector3(-16.9, 1.3, by)
		to = _too_far(_choose_from, Vector3(-16.9, 1.3, clampf(by + 1.5 * way, -67.7, -60.3)), stand, clampf(_choose_t / _choose_for, 0.0, 1.0))
		_next_light.position = to
	if _nb_dead:
		to = _next_light.position
	_next_light.position = _next_light.position.lerp(to, 1.0 - exp(-dt * quick))
	if _nb_lies_on:
		_next_light.position = _nb_lies_from.lerp(_nb_lies_at, smoothstep(0.0, 1.0, _nb_lies))
	if _nb_mid:
		# one speed, one line, and it stops
		_nb_mid_t += dt
		_next_light.position = _nb_mid_from.lerp(More.ROOM_MID, clampf(_nb_mid_t / _nb_mid_for, 0.0, 1.0))
	_say_mat.set_shader_parameter("from", Vector2(-12.5, _next_light.position.z))
	_say_mat.set_shader_parameter("lasts", _say_for)
	_say_mat.set_shader_parameter("seed", _say_seed)
	_next_mats[0].set_shader_parameter("opacity", _next_shown * shine * (0.62 + alive + 3.2 * blink + 2.0 * voice + 6.0 * _nf))
	_next_light.scale = Vector3.ONE * (1.0 + 0.22 * voice)
	_next_mats[1].set_shader_parameter("energy", _next_shown * ((0.22 if _nf_spent else 0.4) + 1.8 * blink + 3.0 * _nf))
	_next_mats[2].set_shader_parameter("opacity", _next_shown * (0.16 * blink + 0.13 * voice) * (1.0 - _more.solid))
	_dark(_next_mats[1])
	var from_out := _has_camera() and camera.global_position.z < HALL_Z0 and _way_on
	_next_mats[0].set_shader_parameter("grow", maxf(1.0, _flat_distance(camera.global_position, _next_light.position) / 13.0) if from_out else 1.0)
	if from_out:
		to = More.ROOM_MID + Vector3(0.5 * sin(_clock * 0.7), 0.3 * sin(_clock * 1.3), 0.4 * sin(_clock * 0.9))
		_next_light.position = _next_light.position.lerp(to, 1.0 - exp(-dt * 1.2))
		_next_mats[0].set_shader_parameter("opacity", _next_shown * 2.4)
	var unders := 0.5
	# two colours, with a level edge between them, going down
	_nb_two.visible = _nb_edge_t >= 0.0
	if _nb_two.visible:
		_nb_two_mat.set_shader_parameter("above", COL_INK if _nb_white else COL_NEXT)
		_nb_two_mat.set_shader_parameter("color", COL_NEXT if _nb_white else COL_INK)
		_nb_two_mat.set_shader_parameter("edge", _next_light.global_position.y + lerpf(0.98, -0.98, _nb_edge_t / _nb_edge_for))
		# it swells out of the light that is there, and goes back into it
		var k := _nb_edge_t / _nb_edge_for
		var much := smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.88, 1.0, k))
		var usual: float = _next_mats[0].get_shader_parameter("opacity")
		_nb_two_mat.set_shader_parameter("much", much)
		_nb_two_mat.set_shader_parameter("opacity", lerpf(usual, maxf(usual, _next_shown * 1.15), much))
		_next_mats[0].set_shader_parameter("opacity", 0.0)
	# out of there, in the dark
	var away: float = 1.0 if _nb_left else 0.0
	if away > 0.0 and _more.tall_now == "come":
		away = _more.tall_light
	away = maxf(away, _more.stands_light())
	if away > 0.0 or _nr_dark > 0.0:
		_next_mats[0].set_shader_parameter("opacity", _next_mats[0].get_shader_parameter("opacity") * (1.0 - maxf(away, _nr_dark)))
		_next_mats[1].set_shader_parameter("energy", _next_mats[1].get_shader_parameter("energy") * lerpf(1.0, 0.3, _nr_dark))
		_next_mats[2].set_shader_parameter("opacity", 0.0)
		_nb_puddle_mat.set_shader_parameter("opacity", 0.0)
		unders *= 1.0 - _nr_dark
	_more.marks_mat.set_shader_parameter("energy", _next_shown * _more.marks_p * lerpf(0.15, 0.6, _nw_level) * (1.0 - _nr_dark) * (1.0 - _more.tall_only) * float(not _nb_dead))
	if _more.tall_only > 0.0:
		# next door is with you: its room makes way as the others do. It is dark already, there are only the wires
		_next_mats[0].set_shader_parameter("opacity", _next_mats[0].get_shader_parameter("opacity") * (1.0 - _more.tall_only))
		_next_mats[1].set_shader_parameter("energy", _next_mats[1].get_shader_parameter("energy") * lerpf(1.0, 0.13, _more.tall_only))
	if _nb_dead:
		# white, then what 12 went, then nothing
		var over := _nb_end < 0.0
		var k := 1.0 if over else _nb_end / NEXT_END_SECONDS
		var red := _nb_front < 1.2
		_next_mats[0].set_shader_parameter("color", COL_REMAIN if red else COL_COLD)
		_next_mats[0].set_shader_parameter("opacity", 0.0 if over else (1.5 * (1.0 - smoothstep(0.42, 0.62, k)) if red else 1.8))
		_next_mats[1].set_shader_parameter("energy", 0.0 if over else 1.2)
		_next_mats[2].set_shader_parameter("opacity", 0.0)
		_nb_puddle_mat.set_shader_parameter("opacity", 0.0)
		unders = 0.5 * (1.0 - smoothstep(0.6, 0.72, k))
		if _nb_clear:
			_next_mats[1].set_shader_parameter("energy", _next_shown * (lerpf(0.75, 1.6, _nw_level) + 0.7 * _nd_light))
	for m in _next_unders:
		m.set_shader_parameter("opacity", unders)
	_nf_glow.position = _next_light.position


func _update_typing() -> void:
	var now := _sign_on and _sign_p < 1.0 or _place_label.typing
	for r in _remains:
		now = now or r.label.typing
	if now != _typing:
		_typing = now
		label_typing.emit(now)


func _free_surfacing(f: Surfacing) -> void:
	f.beam.queue_free()
	f.bar.queue_free()
	_free_under(f.u)


## Where the floor will break: in front of you, where you can see it, and on floor.
func _break_point() -> Vector3:
	var eye := Vector3(0, EYE, 0)
	var fwd := Vector3.FORWARD
	if _has_camera():
		eye = camera.global_position
		fwd = -camera.global_basis.z
	var down := clampf(-asin(clampf(fwd.y, -1.0, 1.0)) + deg_to_rad(20.0), deg_to_rad(19.5), deg_to_rad(80.0))
	var far := eye.y / tan(down)
	var yaw := _yaw_of(fwd)
	var way := Vector3(-sin(yaw), 0, -cos(yaw))
	while far > 0.5 and not walkable(eye.x + way.x * far, eye.z + way.z * far):
		far -= 0.2
	return Vector3(eye.x, UNDER_DEPTH, eye.z) + way * far


func _snatched(k: float) -> float:
	const AT := [0.0, 0.10, 0.24, 0.28, 0.62, 0.86, 1.0]
	const IS := [0.0, 0.24, 0.51, 0.53, 0.80, 0.86, 1.0]
	for i in range(1, AT.size()):
		if k <= AT[i]:
			return remap(k, AT[i - 1], AT[i], IS[i - 1], IS[i])
	return 1.0


func _update_surfacing(dt: float) -> void:
	_under_dim = move_toward(_under_dim, 1.0 if _surfacing.is_empty() else 0.3, dt * 1.5)
	if _surfacing.is_empty():
		return
	var view := Transform3D(Basis.IDENTITY, Vector3(0, EYE, 0))
	if _has_camera():
		view = camera.global_transform.orthonormalized()
	var held := view * (Vector3(0, 0.2, -1.0).normalized() * READ_DISTANCE)
	held.y = maxf(held.y, 0.25)
	for f: Surfacing in _surfacing.duplicate():
		var u := f.u
		f.t += dt
		var k := f.t / f.seconds
		if k < 1.0 and f.seconds < 2.6:
			# in a hurry it is snatched up, and most of the time goes to reading it
			k = lerpf(_snatched(k), k, clampf((f.seconds - 1.3) / 1.3, 0.0, 1.0))
		if k >= 1.0:
			_free_surfacing(f)
			_surfacing.erase(f)
			continue
		if k < 0.25:
			f.out = f.out.lerp(_break_point(), 1.0 - exp(-dt * 8.0))
		# it is dragged out along the underside, giving way in two pulls
		var a := clampf(k / 0.24, 0.0, 1.0)
		var drag := 0.12 * smoothstep(0.0, 0.2, a) + 0.88 * smoothstep(0.25, 1.0, a)
		var pos := f.from.lerp(f.out, drag)
		pos.y = lerpf(f.from.y, UNDER_DEPTH + 0.1, drag)
		# up through the floor, to be held where you are looking
		var b := clampf((k - 0.29) / 0.22, 0.0, 1.0)
		var lift := smoothstep(0.0, 1.0, b)
		pos = pos.lerp(held, lift * lift * (2.0 - lift))
		pos.y = lerpf(UNDER_DEPTH + 0.1, held.y, lift) if b > 0.0 else pos.y
		# read, and taken: gone upward
		var scan := clampf((k - 0.53) / 0.27, 0.0, 1.0)
		var gone := clampf((k - 0.86) / 0.14, 0.0, 1.0)
		pos.y += 5.0 * gone * gone * gone
		if not f.broke and pos.y > 0.0:
			f.broke = true
			_start_ripple(u, pos)
			u.ripple_mat.set_shader_parameter("color", COL_COLD)
			(u.ripple.mesh as PlaneMesh).size = Vector2(3.4, 3.4)
		u.root.position = pos
		_layer_under(u, pos.y <= 0.0)
		u.label.render_priority = LAYER_UNDER if pos.y <= 0.0 else LAYER_OFFER

		var up := smoothstep(0.2, 1.0, b)
		var fade := 1.0 - gone
		var flash := exp(-pow((k - 0.83) / 0.03, 2.0))
		u.mat.set_shader_parameter("color", COL_WIRE.lerp(COL_COLD, up))
		(u.quad.mesh as QuadMesh).size = Vector2.ONE * (0.9 + 0.7 * smoothstep(0.0, 1.0, a) * (1.0 - up) + 0.5 * up)
		u.mat.set_shader_parameter("opacity", (1.7 + 1.6 * smoothstep(0.0, 1.0, a) * (1.0 - 1.25 * up) + 1.5 * flash) * fade)
		u.mat.set_shader_parameter("core", lerpf(1.1, 0.7, up) * fade)
		_tick_ripple(u, dt)

		var pixel := lerpf(0.0016, minf(0.0030, 2.0 / f.width), up)
		var n := u.label.text.length()
		u.label.pixel_size = pixel
		f.read.pixel_size = pixel
		u.light = _alpha(0.75 * lerpf(1.0, 0.6, up) * (1.0 - smoothstep(0.0, 0.3, gone)))
		u.label.modulate = Color(COL_WIRE, u.light * _room(u))
		f.read.text = u.label.text.left(ceili(scan * n)) if scan > 0.0 else ""
		f.read.modulate = Color(COL_COLD.lerp(Color.WHITE, 0.4), _alpha(1.0 - smoothstep(0.0, 0.3, gone)))

		# the shaft comes down first, on the bare floor. Then what it wants is brought to it.
		var foot := pos - Vector3(0, 5.0 * gone * gone * gone, 0) if b > 0.0 else f.out
		f.beam.position = Vector3(foot.x, maxf(foot.y, 0.0) + 4.5, foot.z)
		f.beam.rotation.y = atan2(view.origin.x - pos.x, view.origin.z - pos.z)
		f.beam.visible = true
		f.beam_mat.set_shader_parameter("opacity", 0.5 * smoothstep(0.02, 0.14, k) * (1.0 + flash) * (1.0 - smoothstep(0.6, 1.0, gone)))
		f.bar.visible = scan > 0.0 and scan < 1.0
		f.bar.basis = view.basis
		f.bar.position = pos + view.basis * Vector3((scan - 0.5) * f.width * pixel, -78.0 * pixel, 0.01)
		f.bar_mat.set_shader_parameter("opacity", 0.9)


func _apply_watch(level: float) -> void:
	if _watch <= 0.0 and level > 0.0 and _has_camera():
		_watch_yaw = _yaw_of(-camera.global_basis.z)
		_pool.position = Vector3(camera.global_position.x, 0.005, camera.global_position.z)
	_watch = level
	_watch_dome.visible = level > 0.0
	_pool.visible = level > 0.0 and _floor_on
	_watch_mat.set_shader_parameter("level", level)
	_pool_mat.set_shader_parameter("level", level)
	for w: Wire in [_wake, _path, _hall, _fin]:
		w.mat.set_shader_parameter("cold", level)
	for m in _trail_mats:
		m.set_shader_parameter("cold", level)


## The light keeps you in the middle of it, a little late, and so does the lens.
func _update_watch(dt: float) -> void:
	if _watch <= 0.0 or not _has_camera():
		return
	var eye := camera.global_position
	_watch_dome.position = eye
	var late := 1.0 - exp(-dt * 1.6)
	_pool.position = _pool.position.lerp(Vector3(eye.x, 0.005, eye.z), late)
	_pool.visible = _floor_on
	_pool_mat.set_shader_parameter("path", 1.0 if _path_open else 0.0)
	_watch_yaw = lerp_angle(_watch_yaw, _yaw_of(-camera.global_basis.z), 1.0 - exp(-dt * 0.9))
	var tilt := 0.78 * smoothstep(0.2, 1.0, _watch)
	var yaw := Basis(Vector3.UP, _watch_yaw)
	_watch_mat.set_shader_parameter("lens", yaw * Vector3(0, cos(tilt), -sin(tilt)))
	_watch_mat.set_shader_parameter("across", yaw * Vector3.RIGHT)
	_watch_mat.set_shader_parameter("clock", _clock)


func _glyph(from: String, at: int, tick: int) -> String:
	return from[absi(hash(at * 7919 + tick * 104729)) % from.length()]


func _move_place(to: Vector3) -> void:
	_place_pos = to
	_place_ring.position = to + Vector3(0, 0.01, 0)
	_place_label.position = Vector3(to.x, TIGHT_LABEL_Y, to.z)


func _fade_floor(floor_node: Node3D, on: bool, dt: float) -> void:
	var mat: StandardMaterial3D = (floor_node.get_child(0) as MeshInstance3D).material_override
	mat.albedo_color.a = move_toward(mat.albedo_color.a, _cover(0.55), dt * 0.55) if on else 0.0
	floor_node.visible = on


func _update_glitch() -> void:
	if _glitch <= 0.0:
		return
	for w: Wire in [_wake, _path, _hall, _fin]:
		w.node.position = Vector3(randf() - 0.5, (randf() - 0.5) * 0.57, randf() - 0.5) * _glitch * 0.35
		var red := randf() < _glitch * 0.5
		w.mat.set_shader_parameter("tint", Vector3(2.2, 0.16, 0.08) if red else Vector3.ONE)
	_place_trail(_path.node.position, _path.mat.get_shader_parameter("tint"))


## Ages are sent as small numbers and only while they matter: browsers store
## per-light values at half precision, too coarse for a clock that keeps growing.
func _age_gaze() -> void:
	for i in range(_gaze_settled, _gaze_born.size()):
		var age := _clock - _gaze_born[i]
		_gaze_mm.set_instance_custom_data(i, Color(minf(age, 4.0), _gaze_in_door[i], 0, 0))
		if age >= 4.0 and i == _gaze_settled:
			_gaze_settled += 1


func _update_gaze(dt: float, eye: Vector3, fwd: Vector3) -> void:
	var view := camera.global_basis.get_rotation_quaternion()
	var turned := _last_view.angle_to(view) if _has_last_view else 0.0
	_last_view = view
	_has_last_view = true
	if not gaze_on:
		return
	_gaze_acc += turned
	_gaze_trickle += dt
	if _gaze_trickle > 0.7:
		_gaze_trickle = 0.0
		_gaze_acc += 0.06
	var guard := 0
	while _gaze_acc >= 0.05 and guard < 6:
		guard += 1
		_gaze_acc -= 0.05
		_cast_gaze(eye, _yaw_of(fwd), asin(clampf(fwd.y, -1.0, 1.0)))
	_gaze_acc = minf(_gaze_acc, 0.5)


## Puts a light where a ray from the eye meets the wall of the waking room.
func _cast_gaze(eye: Vector3, yaw: float, pitch: float) -> void:
	var spread := minf(PI, 0.3 + _gaze_dup * 0.15)
	var y := yaw + randf_range(-1.0, 1.0) * spread
	var p := clampf(pitch + randf_range(-1.0, 1.0) * spread * 0.8, -1.5, 1.5)
	var d := Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))
	var lo := Vector3(-5, 0, -5)
	var hi := Vector3(5, 6, 5)
	var o := eye.clamp(lo + Vector3.ONE * 0.1, hi - Vector3.ONE * 0.1)
	var t := INF
	for a in 3:
		if absf(d[a]) > 1e-5:
			t = minf(t, ((hi[a] if d[a] > 0.0 else lo[a]) - o[a]) / d[a])
	if _add_gaze_point(Vector3i((o + d * t).round().clamp(lo, hi))):
		_gaze_dup = 0
	else:
		_gaze_dup += 1


func _add_gaze_point(at: Vector3i) -> bool:
	var n := _gaze_seen.size()
	if _gaze_seen.has(at) or n >= MAX_GAZE:
		return false
	_gaze_seen[at] = true
	_gaze_mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(at)))
	var in_door := at.z == -5 and absi(at.x) < 2 and at.y > 0 and at.y < 4
	_gaze_born.append(_clock)
	_gaze_in_door.append(1.0 if in_door else 0.0)
	_gaze_mm.set_instance_custom_data(n, Color(0, _gaze_in_door[n], 0, 0))
	_gaze_mm.visible_instance_count = n + 1
	return true


func _update_closer(i: int) -> void:
	var r := _remains[i]
	var unseen := r.attention <= 0.0 or not _has_camera()
	if _has_camera():
		var eye := camera.global_position
		# all of it, and its label, behind your eyes: no turn of the head is quick enough
		var behind := camera.global_basis.z.dot(r.pos + Vector3(0, EYE, 0) - eye) > 1.2
		unseen = unseen or behind
		if r.closer > 0.0 and behind and eye.z < r.pos.z - 0.9:
			r.closer_to = 0.0
	if unseen and r.closer != r.closer_to:
		_stand_closer(i, r.closer_to)


func _stand_closer(i: int, by: float) -> void:
	var r := _remains[i]
	r.closer = by
	r.pos = REMAIN_POS[i] - Vector3(signf(REMAIN_POS[i].x) * by, 0, 0)
	r.root.position = r.pos
	r.label.position.x = r.pos.x


func _update_remain(i: int, dt: float, eye: Vector3, fwd: Vector3) -> void:
	if i == YOURS and not _occupied or i == TWELVE and _living:
		return
	if i < TWELVE:
		_update_closer(i)
	var r := _remains[i]
	var heart := r.pos + Vector3(0, EYE, 0)
	var to := heart - eye
	var dist := to.length()
	var angle := fwd.angle_to(to) if dist > 0.01 else 0.0

	if remains_on and r.attention < 1.0 and (i < TWELVE or dist < 16.0 and _clear_between(eye, PATH[1].lerp(PATH[2], 0.585) if i == TWELVE else PLACE_POS)):
		if dist < 3.0 or (dist < 16.0 and angle < deg_to_rad(14.0)):
			r.attention = minf(1.0, r.attention + dt / ATTENTION_SECONDS)
			_apply_attention(r)
	if r.attention >= 1.0 and not r.seen_sent:
		r.seen_sent = true
		remain_seen.emit(i)

	# It only ever turns while you are not looking at it.
	if not _in_view(heart, 1.2) and not (i == TWELVE and _living_died):
		r.core.rotation.y = atan2(eye.x - r.pos.x, eye.z - r.pos.z)

	if r.attention >= 1.0 and dist < 7.0 and r.label.can_start():
		var to_label := r.label.global_position - eye
		if minf(angle, fwd.angle_to(to_label)) < deg_to_rad(25.0):
			r.label.start()
	if not r.read_sent and r.label.tick(dt):
		r.read_sent = true
		remain_read.emit(i)
	elif r.read_sent and r.label.t >= 0.0:
		r.label.tick(dt)


## The ones you left. They are simply there, but like the others they turn to you only
## when you look away.
func _update_left(dt: float) -> void:
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, 0)
	var here := _path_open and _has_camera() and eye.z < -40.0 and not _undrawn
	_left_shown = move_toward(_left_shown, 1.0 if here else 0.0, dt / 0.5)
	for r in _left:
		_show_left(r, _left_shown)
		if not here:
			continue
		var heart := r.pos + Vector3(0, EYE, 0)
		if not _in_view(heart, 1.2):
			r.core.rotation.y = atan2(eye.x - r.pos.x, eye.z - r.pos.z)


func _show_left(r: Remain, shown: float) -> void:
	r.root.visible = shown > 0.0
	r.label.visible = shown > 0.0
	r.point_mat.set_shader_parameter("progress", clampf(shown * 2.0, 0.0, 1.0))
	r.line_mat.set_shader_parameter("opacity", shown)


func _update_shut(dt: float) -> void:
	_shut.visible = _shut_t >= 0.0
	if _shut_t < 0.0:
		return
	_shut_t += dt
	var k := clampf(_shut_t / _shut_for, 0.0, 1.0)
	_shut_mat.set_shader_parameter("hit", 0.55 * clampf(_shut_t / 0.07, 0.0, 1.0) * (1.0 - 0.75 * smoothstep(0.08, 0.5, k)))
	_shut_mat.set_shader_parameter("front", lerpf(-0.1, 1.45, pow(clampf((k - 0.16) / 0.8, 0.0, 1.0), 1.15)))
	_shut_mat.set_shader_parameter("over", smoothstep(0.95, 1.0, k))


func _apply_attention(r: Remain) -> void:
	r.root.visible = r.attention > 0.0
	r.point_mat.set_shader_parameter("progress", clampf(r.attention * 2.0, 0.0, 1.0))
	r.line_mat.set_shader_parameter("opacity", smoothstep(0.5, 1.0, r.attention))


## True if a ball of this radius touches what the camera can see.
func _in_view(at: Vector3, radius: float) -> bool:
	var p := camera.global_transform.affine_inverse() * at
	if -p.z < -radius:
		return false
	var size := camera.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var half := tan(deg_to_rad(camera.fov) * 0.5)
	var hy := half if camera.keep_aspect == Camera3D.KEEP_HEIGHT else half / aspect
	var hx := hy * aspect
	var depth := maxf(0.0, -p.z)
	# distance to a slanted side plane, not just the sideways distance
	return absf(p.x) <= depth * hx + radius * sqrt(1.0 + hx * hx) \
		and absf(p.y) <= depth * hy + radius * sqrt(1.0 + hy * hy)


func _update_place(dt: float, eye: Vector3) -> void:
	if not _path_open:
		return
	# the ring arrives as the drawing-in passes it, and once you could see that far
	var seen := not _living and _clear_between(eye, _place_pos)
	if _path.eased() > 0.6 and seen and not _place_ring.visible:
		_place_ring.visible = true
	if _place_ring.visible:
		var o: float = _place_mat.get_shader_parameter("opacity")
		_place_mat.set_shader_parameter("opacity", move_toward(o, 1.0, dt))
	if seen and _place_label.can_start() and _flat_distance(eye, _place_pos) < 6.0:
		_place_label.start()
	if _place_label.tick(dt) and not _place_sent:
		_place_sent = true
		place_read.emit()


func _update_under(dt: float, eye: Vector3) -> void:
	var n := _under.size()
	var ring := 0.0 if n == 1 else maxf(0.42, n * 0.13)
	_un = move_toward(_un, float(_un_on), dt / 0.4)
	_ur_t += dt
	if _uo_t >= 0.0:
		_uo_t += dt
		for u: UnderLight in _under.duplicate():
			if u.out_at >= 0.0 and _uo_t >= u.out_at + _uo_each:
				_under.erase(u)
				_free_under(u)
		n = _under.size()
		if n == 0:
			_uo_t = -1.0
	if _uf_on:
		ring = 0.0 if n == 1 else 0.17
	var picked := _pick_name() if _ur == "wall" else null
	_one_yellow = move_toward(_one_yellow, float(_under.any(func(o: UnderLight) -> bool: return o.yellow)), dt / 1.2)
	for i in n:
		var u := _under[i]
		u.age += dt
		var pos := u.root.position
		if u.age < SINK_SECONDS:
			var k := u.age / SINK_SECONDS
			pos.y = lerpf(u.start_y, UNDER_DEPTH, k * k * (3.0 - 2.0 * k))
		else:
			var a := TAU * i / n + 0.6
			var to := Vector3(eye.x + cos(a) * ring, 0, eye.z + sin(a) * ring)
			var settle := minf(1.0, (u.age - SINK_SECONDS) / 1.5)
			var pull := 1.0 - exp(-dt * (2.6 - 0.25 * (i % 4)) * settle)
			if _uf_on:
				to = Vector3(_uf_at.x + cos(a) * ring, 0, _uf_at.z + sin(a) * ring)
				pull = 1.0 - exp(-dt * 40.0 * settle)
			if _flat_distance(pos, to) > 12.0:      # you were put somewhere else
				pull = 1.0
			if _ur != "":
				to = _row_place(u)
				to = u.row_from.lerp(to, smoothstep(0.0, 1.0, clampf(_ur_t / _ur_for, 0.0, 1.0)))
				pull = 1.0
			pos.x = lerpf(pos.x, to.x, pull)
			pos.z = lerpf(pos.z, to.z, pull)
			pos.y = UNDER_DEPTH + 0.05 * sin((u.age - SINK_SECONDS) * 0.9)
		if u.root.position.y > 0.0 and pos.y <= 0.0:
			_start_ripple(u, pos)
		u.root.position = pos

		# under the floor it has to be drawn before the floor, so the floor dims it
		_layer_under(u, pos.y <= 0.0)
		u.hot = move_toward(u.hot, 1.0 if u == _under_hot and _under_hot_for > 0.0 or picked != null and u == picked else 0.0, dt * 4.0)
		var arrive := smoothstep(0.0, 0.5, u.age)
		var breath := 1.0 + 0.12 * sin(u.age * 1.3 + i)
		u.mat.set_shader_parameter("color", _tint_of(u))
		var left: float = _more.creep_shows(pos.z)
		if u.out_at >= 0.0 and _uo_t >= 0.0:
			left *= 1.0 - smoothstep(0.0, _uo_each, _uo_t - u.out_at)
		u.mat.set_shader_parameter("opacity", _under_dim * arrive * breath * lerpf(0.9, 1.7, smoothstep(0.3, -0.5, pos.y)) * (1.0 + 1.2 * u.hot) * left)
		var word_light := lerpf(0.75, 1.0, u.hot) * smoothstep(0.3, 1.0, u.age) * minf(left, 1.0)
		_show_name(u)
		word_light *= maxf(_un, float(u.named or u.letters >= 0))
		var shown := float(_ur == "wall" and (u.yellow or u == picked))
		u.shows = move_toward(u.shows, shown, dt / 0.25) if dt > 0.0 else shown
		if _ur == "wall":
			word_light = u.shows * smoothstep(0.3, 1.0, u.age) * minf(left, 1.0)
		if u.big:
			# the word it was goes down with it and dims into the light
			var gone := smoothstep(0.15, 1.0, u.age)
			u.mat.set_shader_parameter("core", 1.1 * gone)
			u.big.modulate = Color(COL_INK.lerp(_tint_of(u), gone), _alpha(1.0 - gone))
			u.big.pixel_size = OFFER_PIXEL * lerpf(1.1, 0.55, gone)
			word_light *= smoothstep(0.7, 1.2, u.age)
			if u.age > SINK_SECONDS:
				u.big.queue_free()
				u.big = null

		if n > 1 and u.tint == COL_WIRE:
			word_light *= 1.0 - _uf_shown      # too close together to read: only what was given to you
		u.light = _alpha(word_light)
		_tick_ripple(u, dt)
	if dt > 0.0:
		_show_names.call_deferred(dt)       # when you have turned too, before it is drawn
	else:
		_show_names(0.0)
	_under_hot_for -= dt


func _show_names(dt: float) -> void:
	_room_for_names(dt)
	for u in _rising:
		u.label.modulate.a = u.light * _room(u)
	for f: Surfacing in _surfacing:
		f.u.label.modulate.a = f.u.light * _room(f.u)
	for u in _under:
		u.label.modulate = Color(_tint_of(u), u.light * (1.0 if _ur == "wall" else _room(u)))


func _room(u: UnderLight) -> float:
	return smoothstep(0.0, 1.0, u.room)


## A name needs room to be read. Of two that would run into each other as you turn, the one nearer
## to the middle of your view stays, and the other is its light alone until there is room again.
## What is needed now goes first. Only round your feet: in a row they all have their place.
func _room_for_names(dt: float) -> void:
	var eye := camera.global_position if _has_camera() else Vector3(0, EYE, -58)
	var all: Array[UnderLight] = []
	for f: Surfacing in _surfacing:
		all.append(f.u)
	all.append_array(_rising)
	var rising := all.size()
	all.append_array(_under)

	# how you turn, and how each of them moves past you
	var now := camera.global_basis.orthonormalized() if _has_camera() else Basis.IDENTITY
	if dt > 0.0:
		var by := (now * _name_basis.inverse()).get_rotation_quaternion()
		var angle := by.get_angle()
		if angle > PI:
			angle -= TAU
		var turn := by.get_axis() * angle / dt if absf(angle) > 0.0001 else Vector3.ZERO
		if absf(angle) > 0.6:               # a cut, not a turn
			turn = Vector3.ZERO
			_name_turn = turn
		_name_turn = _name_turn.lerp(turn, 1.0 - exp(-dt * 30.0))
		_name_basis = now
	for u in all:
		var rel := u.root.position - eye
		if dt > 0.0:
			var vel := (rel - u.rel) / dt if u.rel.is_finite() else Vector3.ZERO
			u.vel = Vector3.ZERO if vel.length() > 12.0 else u.vel.lerp(vel, 1.0 - exp(-dt * 20.0))
			u.rel = rel

	for k in _name_off_age.size():
		_name_off_age[k] += dt
	if _ur != "" or all.size() < 2 and _name_off.is_empty() or not _has_camera():
		for u in all:
			u.kept = true
			u.room = move_toward(u.room, 1.0, dt / NAME_IN) if dt > 0.0 else 1.0
		return

	# where each name is on the screen: now, in the next frame, and a little later
	var steps := NAME_AHEAD.size() if dt > 0.0 else 1
	var when := PackedFloat32Array()
	var views: Array[Basis] = []
	var speed := _name_turn.length()
	for s in steps:
		when.append(0.0 if s == 0 else dt + NAME_AHEAD[s])
		var view := now
		if speed > 0.001:
			view = Basis(_name_turn / speed, speed * when[s]) * now
		views.append(view.inverse())
	var high := _font.get_height(48)
	var spots: Array[Rect2] = []
	var score := PackedFloat32Array()
	var order: Array[int] = []
	var near := false
	for i in all.size():
		var u := all[i]
		if u.wide_of != u.label.text:
			u.wide_of = u.label.text
			u.wide = _font.get_string_size(u.wide_of, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
		var pixel := u.label.pixel_size
		var size := Vector2(u.wide, high) * pixel
		var from := u.label.offset * pixel - size * 0.5
		if u.label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
			from.x += size.x * 0.5
		for s in steps:
			var p := views[s] * (u.root.position - eye + u.vel * when[s])
			if p.z > -0.2:
				spots.append(Rect2(1000.0 * (i + 1), 0, 0, 0))     # behind you
			else:
				spots.append(Rect2((Vector2(p.x, p.y) + from) / -p.z, size / -p.z))
				near = near or absf(p.x) < -2.6 * p.z and absf(p.y) < -1.1 * p.z
		var first := 0.0
		if i < rising:
			first = 40.0
		elif u == _under_hot and _under_hot_for > 0.0:
			first = 30.0
		elif u.letters >= 0:
			first = 20.0
		elif u.named or u.yellow or u.age < SINK_SECONDS:
			first = 10.0
		score.append(minf(spots[i * steps].get_center().length(), 9.0) - first - (NAME_HOLD if u.kept else 0.0) + (1.0 if not u.kept and u.room > 0.0 else 0.0))
		if u.light > 0.0:
			order.append(i)
	if not near:
		return                              # you are not looking down
	# what is written on the screen stays where it is, however you turn
	var walls: Array[int] = []
	if not _name_off.is_empty():
		var screen := camera.get_viewport().get_visible_rect().size
		var lens := camera.get_camera_projection()
		for r in _name_off:
			var a := (r.position / screen * 2.0 - Vector2.ONE) / Vector2(lens.x.x, -lens.y.y)
			var b := (r.end / screen * 2.0 - Vector2.ONE) / Vector2(lens.x.x, -lens.y.y)
			walls.append(all.size() + walls.size())
			for s in steps:
				spots.append(Rect2(a, b - a).abs())
	order.sort_custom(func(a: int, b: int) -> bool: return score[a] < score[b])

	# who has a place, in that order. One that is going goes all the way before it can have one again
	var stay: Array[int] = []
	var go: Array[int] = []
	for i in order:
		var none := func(j: int) -> bool: return _names_touch(spots, steps, i, j, all[i].kept, all[i].label.pixel_size) == steps
		if stay.all(none) and (i < rising or walls.all(none)):
			stay.append(i)
		else:
			go.append(i)
	for at in go.size():
		var i := go[at]
		var u := all[i]
		var soon := steps                   # until the two are too close, if the other can be seen
		var hard := false                   # they would be drawn on each other
		for j in stay + go.slice(0, at):    # two that are going must not meet on the way either
			if all[j].room > 0.0:
				var s := _names_touch(spots, steps, i, j, true, u.label.pixel_size)
				soon = mini(soon, s)
				hard = hard or s == 0 and spots[i * steps].grow(0.004).intersects(spots[j * steps])
		for j in walls if i >= rising else []:
			if _name_off_age[j - all.size()] > NAME_OUT:      # just written: there is time to go softly
				var s := _names_touch(spots, steps, i, j, true, u.label.pixel_size)
				soon = mini(soon, s)
				hard = hard or s == 0 and spots[i * steps].grow(0.004).intersects(spots[j * steps])
		u.kept = false
		if hard:
			u.room = 0.0
		elif dt > 0.0:
			var left := when[maxi(soon - 1, 0)] if soon < steps else NAME_OUT
			u.room = move_toward(u.room, 0.0, dt * maxf(1.0 / NAME_OUT, u.room / maxf(left, 0.07)))
	for i in stay:
		var u := all[i]
		u.kept = true
		if u.room == 0.0 and order.any(func(j: int) -> bool:
				var tight := not all[j].kept or speed < 0.1
				return j != i and all[j].room > 0.0 and _names_touch(spots, steps, i, j, tight, u.label.pixel_size) < steps):
			u.kept = false
			continue                        # the other one has to be gone first
		u.room = move_toward(u.room, 1.0, dt / NAME_IN)
	for i in all.size():
		if all[i].light <= 0.0:             # nobody sees it change
			all[i].kept = not (stay + walls).any(func(j: int) -> bool: return _names_touch(spots, steps, i, j, false, all[i].label.pixel_size) < steps)
			all[i].room = float(all[i].kept)


## The first of those moments in which the two are too close. Never: the number of moments.
func _names_touch(spots: Array[Rect2], steps: int, i: int, j: int, kept: bool, pixel: float) -> int:
	var gap := (NAME_GAP if kept else NAME_SLACK) * pixel / 2.6
	for s in mini(steps, NAME_STEPS) if kept else steps:
		if spots[i * steps + s].grow_individual(gap.x, gap.y, gap.x, gap.y).intersects(spots[j * steps + s]):
			return s
	return steps


## What was given to you is a little yellow. But once next door's own light lies among yours,
## that is the only yellow one.
func _tint_of(u: UnderLight) -> Color:
	return u.tint if u.yellow or u.word == RED else u.tint.lerp(COL_WIRE, _one_yellow)


## Its word, or as much of it as there is.
func _show_name(u: UnderLight) -> void:
	if u.word == RED:
		return
	var text := "____" if u.hole else u.word.to_lower()
	# in a row there is room for them to be bigger
	var pixel := 0.0016
	if _ur == "wall":
		_name_at_wall(u, text)
		return
	if _ur != "":
		var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
		pixel = clampf(1.5 / maxf(wide, 1.0), 0.0014, 0.0032)
	if u.letters >= 0:
		text = text.left(u.letters) + " ".repeat(maxi(0, text.length() - u.letters))
	if u.label.offset != Vector2(0, -78):
		u.label.offset = Vector2(0, -78)
	if u.label.text != text:
		u.label.text = text
	if not _surfacing.is_empty() or u.label.pixel_size == pixel:
		return
	u.label.pixel_size = pixel


## At the wall there is one name at a time, and it is as large as what next door says: under the
## light you look at, or else under the last one that got its word back. The yellow one has its
## name beside it, so the two are never on one line.
func _name_at_wall(u: UnderLight, text: String) -> void:
	var far := camera.global_position.distance_to(u.root.position) if _has_camera() else 4.0
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	if u.letters >= 0:
		text = text.left(u.letters) + " ".repeat(maxi(0, text.length() - u.letters))
	if u.label.text != text:
		u.label.text = text
	var off := Vector2(wide * 0.5 + 44.0, 0) if u.yellow else Vector2(0, -66)
	if u.label.offset != off:
		u.label.offset = off
	var pixel := far * minf(0.00105, 1.1 / maxf(wide, 1.0))
	if absf(u.label.pixel_size - pixel) > pixel * 0.03:
		u.label.pixel_size = pixel


func _pick_name() -> UnderLight:
	var least := deg_to_rad(9.0)
	var best: UnderLight = null
	for u in _under:
		if u.letters >= 0:
			_ur_read = u
			return u
		if u.yellow or not (_un_on or u.named or u.hole) or not _has_camera():
			continue
		var off := (-camera.global_basis.z).angle_to(u.root.position - camera.global_position)
		if off < least:
			least = off
			best = u
	return best if best else _ur_read


## Where it lies in the row. The yellow one is last at the wall, and first in front of you.
func _row_index(u: UnderLight) -> int:
	var i := 0
	for other in _under:
		if other == u:
			break
		if other.yellow == u.yellow:
			i += 1
	if u.yellow == (_ur == "wall"):
		for other in _under:
			i += int(other.yellow != u.yellow)
	return i


func _row_place(u: UnderLight) -> Vector3:
	var n := _under.size()
	var i := _row_index(u)
	if _ur == "wall":
		# all of it in one look, from where you stood when they went there
		var far := Vector2(_ur_from.x + 10.2, EYE).length()
		var half := minf(minf(0.4 * (n - 1), far * 0.92), 4.4)
		var mid := clampf(_ur_from.z, -68.2 + half, -48.0 - half)
		return Vector3(-10.2, 0, mid + half * (1.0 - 2.0 * i / maxf(n - 1, 1)))
	var each := minf(0.8, (_ur_from.z - 2.1 + 68.3) / maxf(n - 1, 1))
	return Vector3(_ur_from.x, 0, _ur_from.z - 2.1 - each * i)


func _layer_under(u: UnderLight, below: bool) -> void:
	u.mat.render_priority = LAYER_UNDER if below else LAYER_LIGHT
	u.label.render_priority = LAYER_UNDER if below else LAYER_LIGHT


func _tick_ripple(u: UnderLight, dt: float) -> void:
	if not u.ripple:
		return
	var age: float = u.ripple_mat.get_shader_parameter("age") + dt / 1.6
	u.ripple_mat.set_shader_parameter("age", age)
	if age >= 1.0:
		u.ripple.queue_free()
		u.ripple = null


func _start_ripple(u: UnderLight, at: Vector3) -> void:
	u.ripple_mat = _material("ripple", RIPPLE_SHADER, u.tint)
	u.ripple_mat.set_shader_parameter("age", 0.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.6, 1.6)
	u.ripple = _mesh_node(plane, u.ripple_mat, self)
	u.ripple.position = Vector3(at.x, 0.01, at.z)


# ---------- building ----------

func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	# Forward+ in 4.7.2 darkens this colour twice (#04060a comes out as #000001), so
	# there it is lifted once. Checked on pixels.
	_env.background_color = _stored(COL_VOID) if _screen_blend else COL_VOID.linear_to_srgb()
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = _stored(COL_VOID)
	_env.fog_light_energy = 1.0
	_env.fog_sun_scatter = 0.0
	_env.fog_sky_affect = 0.0
	_env.fog_density = 1.0
	_env.fog_depth_curve = 2.0 if _screen_blend else 1.0    # only text and floor use this fog
	_env.glow_enabled = true
	_env.glow_normalized = false
	_env.glow_intensity = 1.2
	for level: Array in [[0, 0.0], [1, 0.7], [2, 1.0], [3, 0.8], [4, 0.5], [5, 0.0], [6, 0.0]]:
		_env.set_glow_level(level[0], level[1])
	_env.glow_strength = 1.0
	_env.glow_bloom = 0.0
	_env.glow_hdr_threshold = 0.25
	_env.glow_hdr_scale = 2.0
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var node := WorldEnvironment.new()
	node.environment = _env
	add_child(node)


func _apply_fog(value: float) -> void:
	_fog_scale = value
	# dimness is held back so that 0.5 is felt but nothing in the room is lost
	var fog := Vector2(FOG_BEGIN, FOG_END) / value * pow(_clarity, 0.75 if _clarity > 1.0 else 0.4)
	_env.fog_depth_begin = fog.x
	_env.fog_depth_end = fog.y
	for m in _fogged:
		m.set_shader_parameter("fog_range", fog)


func _apply_clarity(value: float) -> void:
	_clarity = value
	var energy := WIRE_ENERGY * pow(value, 1.3 if value > 1.0 else 0.9)
	for w: Wire in [_wake, _path, _hall, _fin]:
		w.mat.set_shader_parameter("energy", energy)
	for m in _trail_mats:
		m.set_shader_parameter("energy", energy)
	_apply_fog(_fog_scale)


func _wake_segs() -> Array:
	var s := []
	for y: float in [0.0, 6.0]:
		_seg(s, -5, y, -5, 5, y, -5, 1)
		_seg(s, -5, y, 5, 5, y, 5, 1)
		_seg(s, -5, y, -5, -5, y, 5, 1)
		_seg(s, 5, y, -5, 5, y, 5, 1)
	for x: float in [-5.0, 5.0]:
		for z: float in [-5.0, 5.0]:
			_seg(s, x, 0, z, x, 6, z, 1)
	# ribs on the walls; the far wall has a doorway from x -2 to 2, 4 high
	for k: float in [-3.0, -1.0, 1.0, 3.0]:
		_seg(s, k, 0, 5, k, 6, 5, 0.38)
		_seg(s, k, 0.0 if absf(k) > 2.0 else 4.0, -5, k, 6, -5, 0.38)
		_seg(s, -5, 0, k, -5, 6, k, 0.38)
		_seg(s, 5, 0, k, 5, 6, k, 0.38)
	_doorway(s, -5)
	for k in range(-4, 5):
		_seg(s, k, 0, -5, k, 0, 5, 0.15)
		_seg(s, -5, 0, k, 5, 0, k, 0.15)
	for k in range(-4, 5, 2):
		_seg(s, k, 6, -5, k, 6, 5, 0.1)
		_seg(s, -5, 6, k, 5, 6, k, 0.1)
	return s


func _corridor_segs() -> Array:
	var s := []
	# wide past the first three: x -2..2, 4 high
	for x: float in [-2.0, 2.0]:
		for y: float in [0.0, 4.0]:
			_seg(s, x, y, -5, x, y, NARROW_FROM, 0.9)
			# then the walls and the ceiling come in
			_seg(s, x, y, NARROW_FROM, signf(x) * NARROW, minf(y, NARROW_H), NARROW_AT, 0.9)
	var z := -7.5
	while z >= NARROW_FROM + 1.0:
		_rib(s, Vector3(0, 0, z), Vector3.RIGHT, 2.0, 4.0)
		z -= 2.5
	_rib(s, Vector3(0, 0, NARROW_FROM), Vector3.RIGHT, 2.0, 4.0)
	_rib(s, Vector3(0, 0, NARROW_AT), Vector3.RIGHT, NARROW, NARROW_H)
	for x: float in [-1.0, 0.0, 1.0]:
		_seg(s, x, 0, -5, x, 0, NARROW_FROM, 0.12)
	_seg(s, 0, 0, NARROW_FROM, 0, 0, PATH[1].z, 0.12)

	# one person wide: each wall is a line of corners, floor and ceiling
	var n := NARROW
	for wall: Array in _narrow_walls(n):
		for i in wall.size() - 1:
			for y: float in [0.0, NARROW_H]:
				_seg(s, wall[i].x, y, wall[i].y, wall[i + 1].x, y, wall[i + 1].y, 0.9)
			if i > 0:
				_seg(s, wall[i].x, 0, wall[i].y, wall[i].x, NARROW_H, wall[i].y, 0.75)
	for k: float in [2.2, 3.8, 5.0]:
		_rib(s, Vector3(k, 0, PATH[1].z), Vector3.FORWARD, n, NARROW_H)
	for k: float in [-37.6, -39.4, -41.2]:
		_rib(s, Vector3(PATH[2].x, 0, k), Vector3.RIGHT, n, NARROW_H)
	_rib(s, Vector3(4.4, 0, PATH[3].z), Vector3.FORWARD, n, NARROW_H)
	_seg(s, 0, 0, PATH[1].z, PATH[2].x, 0, PATH[1].z, 0.12)
	_seg(s, PATH[2].x, 0, PATH[2].z, PATH[2].x, 0, PATH[3].z, 0.12)
	_seg(s, PATH[3].x, 0, PATH[3].z, 0, 0, PATH[3].z, 0.12)

	# and room again before the hall
	for y: float in [0.0, 4.0]:
		_seg(s, -2, y, ANTE_Z, 2, y, ANTE_Z, 0.9)
		_seg(s, -2, y, ANTE_Z, -2, y, CORRIDOR_END, 0.9)
		_seg(s, 2, y, ANTE_Z if y > 0.0 else PATH[3].z - n, 2, y, CORRIDOR_END, 0.9)
	for x: float in [-2.0, 2.0]:
		_seg(s, x, 0, ANTE_Z, x, 4, ANTE_Z, 0.75)
	_seg(s, 2, 0, PATH[3].z - n, 2, NARROW_H, PATH[3].z - n, 0.75)
	_seg(s, 2, NARROW_H, PATH[3].z - n, 2, NARROW_H, PATH[3].z + n, 0.75)
	for x: float in [-1.0, 0.0, 1.0]:
		_seg(s, x, 0, ANTE_Z, x, 0, CORRIDOR_END, 0.12)
	return s


## The two walls of the narrow part, seen from above.
func _narrow_walls(n: float) -> Array:
	var bx := PATH[2].x
	var az := PATH[1].z
	var bz := PATH[3].z
	return [
		[Vector2(-n, NARROW_AT), Vector2(-n, az - n), Vector2(bx - n, az - n), Vector2(bx - n, bz + n), Vector2(2, bz + n)],
		[Vector2(n, NARROW_AT), Vector2(n, az + n), Vector2(bx + n, az + n), Vector2(bx + n, bz - n), Vector2(2, bz - n)],
	]


## Everywhere else you see through the walls. Not here: what is round the corner has to
## be round the corner. Black, and only there to hide what is behind it.
func _build_solid() -> void:
	var pos := PackedVector3Array()
	var n := NARROW + 0.03
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		pos.append_array([a, b, c, a, c, d])
	for wall: Array in _narrow_walls(n):
		var side := signf(wall[0].x)
		var from := Vector3(side * 2.03, -0.06, NARROW_FROM)
		var to := Vector3(wall[0].x, -0.06, NARROW_AT)
		quad.call(from, to, to + Vector3(0, NARROW_H + 0.09, 0), from + Vector3(0, 4.09, 0))
		for i in wall.size() - 1:
			var a := Vector3(wall[i].x, -0.06, wall[i].y)
			var b := Vector3(wall[i + 1].x, -0.06, wall[i + 1].y)
			quad.call(a, b, b + Vector3(0, NARROW_H + 0.09, 0), a + Vector3(0, NARROW_H + 0.09, 0))
	# overhead
	var h := NARROW_H + 0.03
	quad.call(Vector3(-2.03, 4.03, NARROW_FROM), Vector3(2.03, 4.03, NARROW_FROM), Vector3(n, h, NARROW_AT), Vector3(-n, h, NARROW_AT))
	for c: Rect2 in [Rect2(-n, PATH[1].z - n, n * 2.0, NARROW_AT - PATH[1].z + n), Rect2(n, PATH[1].z - n, PATH[2].x, n * 2.0),
			Rect2(PATH[2].x - n, PATH[3].z - n, n * 2.0, PATH[2].z - PATH[3].z), Rect2(2, PATH[3].z - n, PATH[3].x - n - 2.0, n * 2.0)]:
		quad.call(Vector3(c.position.x, h, c.position.y), Vector3(c.end.x, h, c.position.y), Vector3(c.end.x, h, c.end.y), Vector3(c.position.x, h, c.end.y))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.albedo_color = _env.background_color
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	_solid = _mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, pos, uv), mat, self)


## A frame round the corridor: up one wall, over, down the other, and across the floor.
func _rib(s: Array, at: Vector3, side: Vector3, half: float, tall: float) -> void:
	var a := at - side * half
	var b := at + side * half
	var up := Vector3(0, tall, 0)
	for e: Array in [[a, a + up, 0.4], [a + up, b + up, 0.4], [b, b + up, 0.4], [a, b, 0.16]]:
		_seg(s, e[0].x, e[0].y, e[0].z, e[1].x, e[1].y, e[1].z, e[2])


func _hall_segs() -> Array:
	var s := []
	for y: float in [0.0, HALL_H]:
		_seg(s, -HALL_X, y, HALL_Z0, HALL_X, y, HALL_Z0, 1)
		_seg(s, -HALL_X, y, HALL_Z1, HALL_X, y, HALL_Z1, 1)
		_seg(s, -HALL_X, y, HALL_Z0, -HALL_X, y, HALL_Z1, 1)
		_seg(s, HALL_X, y, HALL_Z0, HALL_X, y, HALL_Z1, 1)
	for x: float in [-HALL_X, HALL_X]:
		for cz: float in [HALL_Z0, HALL_Z1]:
			_seg(s, x, 0, cz, x, HALL_H, cz, 1)
		for k in range(int(HALL_Z0) + 2, int(HALL_Z1) - 1, 2):
			_seg(s, x, 0, k, x, HALL_H, k, 0.33)
	_doorway(s, HALL_Z1)
	for k in range(-9, 10, 2):
		_seg(s, k, 0, HALL_Z0, k, HALL_H, HALL_Z0, 0.33)
		_seg(s, k, 0.0 if absi(k) > 2 else 4.0, HALL_Z1, k, HALL_H, HALL_Z1, 0.33)
	for k in range(-10, 11):
		_seg(s, k, 0, HALL_Z0, k, 0, HALL_Z1, 0.17 if k % 2 == 0 else 0.08)
	for k in range(int(HALL_Z0) + 1, int(HALL_Z1)):
		_seg(s, -HALL_X, 0, k, HALL_X, 0, k, 0.17 if k % 2 == 0 else 0.08)
	for k in range(-8, 9, 4):
		_seg(s, k, HALL_H, HALL_Z0, k, HALL_H, HALL_Z1, 0.08)
	for k in range(int(HALL_Z0) + 4, int(HALL_Z1) - 2, 4):
		_seg(s, -HALL_X, HALL_H, k, HALL_X, HALL_H, k, 0.08)
	return s


func _doorway(s: Array, z: float) -> void:
	_seg(s, -2, 0, z, -2, 4, z, 1)
	_seg(s, 2, 0, z, 2, 4, z, 1)
	_seg(s, -2, 4, z, 2, 4, z, 1)


## Adds one line as pieces of about a metre, so the reveal can travel along it.
func _seg(s: Array, x1: float, y1: float, z1: float, x2: float, y2: float, z2: float, bright: float) -> void:
	var a := Vector3(x1, y1, z1)
	var b := Vector3(x2, y2, z2)
	var n := maxi(1, ceili(a.distance_to(b)))
	for i in n:
		s.append([a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), bright])


## Lines from [from, to, brightness] entries. The reveal order is the distance
## from the origin, per vertex, so the light front runs along each line.
func _line_mesh(segs: Array, ordered: bool, origin := REVEAL_ORIGIN) -> ArrayMesh:
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var far := 0.001
	if ordered:
		for s: Array in segs:
			far = maxf(far, maxf(origin.distance_to(s[0]), origin.distance_to(s[1])))
	for s: Array in segs:
		for k in 2:
			var v: Vector3 = s[k]
			pos.append(v)
			uv.append(Vector2(origin.distance_to(v) / far if ordered else 0.0, 0))
			col.append(Color(s[2], 0, 0))
	return _array_mesh(Mesh.PRIMITIVE_LINES, pos, uv, col)


func _array_mesh(kind: Mesh.PrimitiveType, pos: PackedVector3Array, uv: PackedVector2Array, col := PackedColorArray(), uv2 := PackedVector2Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if not col.is_empty():
		arrays[Mesh.ARRAY_COLOR] = col
	if not uv2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(kind, arrays)
	return mesh


func _material(key: String, code: String, color: Color) -> ShaderMaterial:
	if not _shaders.has(key):
		var sh := Shader.new()
		var shared := SHOW + (ROOMS if "room_over" in code else "")
		sh.code = code.replace("shadows_disabled;\n", "shadows_disabled;\n" + shared)
		_shaders[key] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[key]
	m.set_shader_parameter("color", color)
	if "room_over" in code:
		_roomy.append(m)
	if key == "gaze_wall":
		_tall_lights.append(m)
	if key in ["line", "point", "gaze", "thought", "trail", "dust"]:
		_fogged.append(m)
	return m


func _mesh_node(mesh: Mesh, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _make_wire(segs: Array, origin := REVEAL_ORIGIN) -> Wire:
	var w := Wire.new()
	w.mat = _material("line", LINE_SHADER, COL_WIRE)
	w.mat.set_shader_parameter("energy", WIRE_ENERGY)
	w.node = _mesh_node(_line_mesh(segs, true, origin), w.mat, self)
	return w


func _build_thoughts() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.21, 0.21)
	_thought_mm = MultiMesh.new()
	_thought_mm.transform_format = MultiMesh.TRANSFORM_3D
	_thought_mm.use_custom_data = true
	_thought_mm.mesh = quad
	_thought_mm.instance_count = MAX_THOUGHTS
	_thought_mm.visible_instance_count = 0
	_thought_mat = _material("thought", THOUGHT_SHADER, COL_INK)
	_thought_mat.render_priority = LAYER_LIGHT
	_multi_node(_thought_mm, _thought_mat, self)


func _multi_node(multi: MultiMesh, mat: Material, parent: Node) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	parent.add_child(node)


func _build_sky() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 412
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	for i in SKY_LIGHTS:
		# more of them the deeper it gets
		var deep := lerpf(6.0, 40.0, sqrt(rng.randf()))
		pos.append(Vector3(rng.randf_range(-50, 50), -deep, rng.randf_range(-115, 48)))
		var near := 1.0 - (deep - 6.0) / 34.0
		# most are barely there, a few are not
		var bright := lerpf(0.3, 1.0, pow(rng.randf(), 5.0)) * lerpf(0.7, 1.0, near)
		uv.append(Vector2(rng.randf(), lerpf(0.12, 0.3, pow(rng.randf(), 2.0))))
		col.append(Color(bright, 1.0 if rng.randf() < 0.05 else 0.0, 0))
	_sky_mat = _material("sky", SKY_SHADER, COL_WIRE)
	_sky_mat.set_shader_parameter("ember", COL_REMAIN)
	# drawn over the floor and dimmed by hand, so the floor's edges do not show in it
	_sky_mat.render_priority = 0
	_sky = _mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, pos, uv, col), _sky_mat, self)


func _build_beyond() -> void:
	_beyond = Node3D.new()
	add_child(_beyond)
	var s := []
	for y: float in [0.0, 6.0]:
		for k: float in [-5.0, 5.0]:
			s.append([Vector3(-5, y, k), Vector3(5, y, k), 1.0])
			s.append([Vector3(k, y, -5), Vector3(k, y, 5), 1.0])
	for x: float in [-5.0, 5.0]:
		for z: float in [-5.0, 5.0]:
			s.append([Vector3(x, 0, z), Vector3(x, 6, z), 1.0])
	for x: float in [-2.0, 2.0]:
		s.append([Vector3(x, 0, -5), Vector3(x, 4, -5), 0.8])
	s.append([Vector3(-2, 4, -5), Vector3(2, 4, -5), 0.8])
	for k: float in [-3.0, -1.0, 1.0, 3.0]:
		s.append([Vector3(k, 0, -5), Vector3(k, 0, 5), 0.16])
		s.append([Vector3(-5, 0, k), Vector3(5, 0, k), 0.16])

	var n := (BEYOND_REACH * 2 + Vector3i.ONE)
	_beyond_rooms = MultiMesh.new()
	_beyond_rooms.transform_format = MultiMesh.TRANSFORM_3D
	_beyond_rooms.mesh = _line_mesh(s, false)
	_beyond_rooms.instance_count = n.x * n.y * n.z
	var room_mat := _material("beyond", BEYOND_SHADER, COL_WIRE)
	room_mat.render_priority = LAYER_UNDER
	_multi_node(_beyond_rooms, room_mat, _beyond)

	var light_mat := _material("beyond_light", BEYOND_LIGHT_SHADER, COL_INK)
	light_mat.render_priority = LAYER_UNDER
	_beyond_lights = MeshInstance3D.new()
	_beyond_lights.material_override = light_mat
	_beyond_lights.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	_beyond.add_child(_beyond_lights)
	_beyond_mats = [room_mat, light_mat]


## Lays the far rooms out around wherever you are, leaving out any that would
## stand inside your own.
func _place_beyond(eye: Vector3) -> void:
	var mine := AABB(Vector3(-HALL_X, 0, HALL_Z0), Vector3(HALL_X * 2.0, HALL_H, 5.0 - HALL_Z0)).grow(2.0)
	var home := Vector3i((eye / BEYOND_STEP).round())
	home.y = 0
	var count := 0
	var lights := PackedVector3Array()
	var uv := PackedVector2Array()
	for x in range(-BEYOND_REACH.x, BEYOND_REACH.x + 1):
		for y in range(-BEYOND_REACH.y, BEYOND_REACH.y + 1):
			for z in range(-BEYOND_REACH.z, BEYOND_REACH.z + 1):
				var cell := home + Vector3i(x, y, z)
				var at := Vector3(cell) * BEYOND_STEP
				var room := AABB(at + Vector3(-5, 0, -5), Vector3(10, 6, 10))
				if mine.intersects(room) or (_next_on or _trade_on) and NEIGHBOUR_ROOM.grow(1.0).intersects(room):
					continue
				if at.distance_to(eye) > 145.0:        # too far to show
					continue
				_beyond_rooms.set_instance_transform(count, Transform3D(Basis.IDENTITY, at))
				count += 1
				# the same rooms are lit every time you look
				if absi(hash(cell)) % 13 == 0:
					lights.append(at + Vector3(0, EYE, 0))
					uv.append(Vector2.ZERO)
	_beyond_rooms.visible_instance_count = count
	_beyond_lights.mesh = _array_mesh(Mesh.PRIMITIVE_POINTS, lights, uv) if not lights.is_empty() else null


## 12: the head is the same shape as the others' and hangs at the same height. What it
## has and they do not is everything below: shoulders, arms, a way of standing.
func _build_living() -> void:
	_living_root = Node3D.new()
	add_child(_living_root)
	_living_core = Node3D.new()
	_living_root.add_child(_living_core)
	_living_body = Node3D.new()
	_living_root.add_child(_living_body)
	_living_lines = _material("living_line", LIVING_LINE_SHADER, COL_WIRE)
	_living_points = _material("living", LIVING_SHADER, COL_WIRE)
	for m: ShaderMaterial in [_living_lines, _living_points]:
		m.set_shader_parameter("ember", COL_REMAIN)
		m.render_priority = LAYER_REMAIN

	var head := []
	_icosahedron(head, 0.38)
	_icosahedron(head, 0.15)
	_mesh_node(_line_mesh(head, false), _living_lines, _living_core)
	_living_face = _material("glow", GLOW_SHADER, COL_INK)
	_living_face.render_priority = LAYER_LIGHT
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75, 0.75)
	_mesh_node(quad, _living_face, _living_core).position = Vector3(0, 0, 0.2)

	# one hip lower than the other; the hands not quite still at its sides
	var limbs := [
		[Vector3(0, 1.4, 0), Vector3(0, 1.27, -0.01), 0.05], [Vector3(-0.27, 1.22, 0), Vector3(0.27, 1.24, 0), 0.05],
		[Vector3(0, 1.25, 0), Vector3(0.01, 0.86, 0), 0.085], [Vector3(-0.13, 0.85, 0), Vector3(0.14, 0.88, 0), 0.07],
		[Vector3(-0.27, 1.22, 0), Vector3(-0.36, 0.95, -0.03), 0.032], [Vector3(-0.36, 0.95, -0.03), Vector3(-0.33, 0.68, 0.08), 0.024],
		[Vector3(0.27, 1.24, 0), Vector3(0.37, 0.97, -0.02), 0.032], [Vector3(0.37, 0.97, -0.02), Vector3(0.35, 0.69, 0.09), 0.024],
		[Vector3(-0.12, 0.85, 0), Vector3(-0.12, 0.44, 0.05), 0.05], [Vector3(-0.12, 0.44, 0.05), Vector3(-0.13, 0.02, 0), 0.035],
		[Vector3(0.13, 0.88, 0), Vector3(0.17, 0.46, 0.06), 0.05], [Vector3(0.17, 0.46, 0.06), Vector3(0.19, 0.02, 0.07), 0.035],
	]
	var bones := []
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var used := {}
	for l: Array in limbs:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		bones.append([a, b, 0.55])
		for i in int(a.distance_to(b) * (130.0 + 900.0 * l[2])):
			var off := Vector3(rng.randfn(), rng.randfn(), rng.randfn() * 0.7) * float(l[2])
			# on a lattice, like the ones in the waking room
			var cell := ((a.lerp(b, rng.randf()) + off) / 0.055).round()
			if used.has(cell) or cell.y < 0.0:
				continue
			used[cell] = true
			pos.append(cell * 0.055)
			uv.append(Vector2(rng.randf(), rng.randf()))
	# and some about the head, further out
	for i in 70:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		pos.append(((Vector3(0, EYE, 0) + dir * rng.randf_range(0.24, 0.42)) / 0.055).round() * 0.055)
		uv.append(Vector2(rng.randf(), rng.randf()))
	_mesh_node(_line_mesh(bones, false), _living_lines, _living_body)
	var col := PackedColorArray()
	col.resize(pos.size())
	_mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, pos, uv, col), _living_points, _living_body)

	# the light that comes down on it
	_shaft_mat = _material("gaze_wall", GAZE_WALL_SHADER, COL_COLD)
	_shaft_mat.set_shader_parameter("free_top", NARROW_H)
	_shaft_mat.set_shader_parameter("amount", 1.7)
	_shaft_mat.render_priority = 0
	_shaft = _mesh_node(_tube_of_light(0.62, NARROW_H), _shaft_mat, self)
	_shaft.position = LIVING_POS + Vector3(0, NARROW_H * 0.5, 0)
	_shaft_disc = _material("gaze_floor", GAZE_FLOOR_SHADER, COL_COLD)
	_shaft_disc.set_shader_parameter("at_you", LIVING_POS)
	_shaft_disc.set_shader_parameter("ahead", Vector2(1, 0))
	_shaft_disc.set_shader_parameter("radius", 0.62)
	_shaft_disc.set_shader_parameter("amount", 1.3)
	_shaft_disc.set_shader_parameter("throws", 0.0)
	_shaft_disc.set_shader_parameter("pinned", 1.0)
	_shaft_disc.set_shader_parameter("path", 1.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.24, 1.24)
	_shaft_floor = _mesh_node(plane, _shaft_disc, self)
	_shaft_floor.position = LIVING_POS + Vector3(0, 0.01, 0)


func _tube_of_light(radius: float, tall: float) -> CylinderMesh:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = tall
	tube.radial_segments = 96
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	return tube


func _build_the_gaze() -> void:
	var on_floor := _material("gaze_floor", GAZE_FLOOR_SHADER, COL_COLD)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (GAZE_FAR + GAZE_ON + 2.0) * 2.0
	_gaze_floor = _mesh_node(plane, on_floor, self)
	_gaze_mats.append(on_floor)
	for i in 2:
		var wall := _material("gaze_wall", GAZE_WALL_SHADER, COL_COLD)
		wall.render_priority = LAYER_LIGHT
		_gaze_walls.append(_mesh_node(_tube_of_light(1.0, HALL_H), wall, self))
		_gaze_mats.append(wall)


func _build_search() -> void:
	var a := WORK_AREA
	var area := Vector4(a.position.x, a.position.y, a.end.x, a.end.y)
	_search_mat = _material("search", SEARCH_SHADER, COL_COLD)
	_search_mat.set_shader_parameter("area", area)
	_search_mat.render_priority = LAYER_UNDER
	var plane := PlaneMesh.new()
	plane.size = a.size + Vector2(4.6, 4.6)
	_search_plane = _mesh_node(plane, _search_mat, self)
	_search_plane.position = Vector3(a.get_center().x, UNDER_DEPTH, a.get_center().y)
	var halves := [_search_sheets(UNDER_DEPTH, 0.0), _search_sheets(0.0, 0.45)]
	var all := AABB(Vector3(-HALL_X * 2.0, -1, HALL_Z0), Vector3(HALL_X * 4.0, 8, HALL_Z1 - HALL_Z0))
	_search_mine_mat = _material("search_mine", SEARCH_MINE_SHADER, COL_WIRE)
	_search_mine_mat.set_shader_parameter("cold", COL_COLD)
	_search_mine_mat.render_priority = LAYER_LIGHT
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 2.6)
	quad.center_offset = Vector3(0, 0.5, 0)
	_search_mine = _mesh_node(quad, _search_mine_mat, self)
	_search_mine.custom_aabb = all
	for i in 2:
		var shape := _material("search_mine", SEARCH_MINE_SHADER, COL_WIRE)
		shape.set_shader_parameter("empty", 1.0)
		shape.render_priority = LAYER_LIGHT
		var node := _mesh_node(quad, shape, self)
		node.custom_aabb = all
		_search_beyond.append(node)
	for i in 2:
		for k in 2:
			var m := _material("search_rise", SEARCH_RISE_SHADER, COL_COLD)
			m.set_shader_parameter("area", area)
			m.render_priority = LAYER_UNDER if k == 0 else LAYER_LIGHT
			_search_rise.append(m)
			var node := _mesh_node(halves[k], m, self)
			node.custom_aabb = all
			_search_rises.append(node)

	var room := NEIGHBOUR_ROOM
	area = Vector4(room.position.x, room.position.z, room.end.x, room.end.z)
	_sn_mat = _material("search", SEARCH_SHADER, COL_COLD)
	_sn_mat.set_shader_parameter("area", area)
	plane = PlaneMesh.new()
	plane.size = Vector2(room.size.x, room.size.z)
	_sn_plane = _mesh_node(plane, _sn_mat, self)
	_sn_plane.position = room.get_center()
	_sn_rise = _material("search_rise", SEARCH_RISE_SHADER, COL_COLD)
	_sn_rise.set_shader_parameter("area", area)
	_sn_rise.render_priority = LAYER_LIGHT
	_sn_sheets = _mesh_node(_search_sheets(UNDER_DEPTH, 0.45), _sn_rise, self)
	_sn_sheets.custom_aabb = all


## The front and the back of a bar, from this height to that. The shader puts them in place.
func _search_sheets(low: float, high: float) -> ArrayMesh:
	var pos := PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		var p := Vector3(x, low, -1)
		var q := Vector3(x, low, 1)
		var up := Vector3(0, high - low, 0)
		pos.append_array([p, q, q + up, p, q + up, p + up])
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	return _array_mesh(Mesh.PRIMITIVE_TRIANGLES, pos, uv)


func _build_area() -> void:
	_area_root = Node3D.new()
	add_child(_area_root)
	var a := WORK_AREA
	for i in 2:
		var m := _material("area", AREA_SHADER, COL_WIRE)
		m.set_shader_parameter("area", Vector4(a.position.x, a.position.y, a.end.x, a.end.y))
		m.set_shader_parameter("upright", float(i))
		_area_mats.append(m)
	var plane := PlaneMesh.new()
	plane.size = a.size
	_mesh_node(plane, _area_mats[0], _area_root).position = Vector3(a.get_center().x, 0.006, a.get_center().y)
	var pos := PackedVector3Array()
	var c: Array[Vector2] = [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]
	for i in 4:
		var p := Vector3(c[i].x, 0, c[i].y)
		var q := Vector3(c[(i + 1) % 4].x, 0, c[(i + 1) % 4].y)
		var up := Vector3(0, 0.8, 0)
		pos.append_array([p, q, q + up, p, q + up, p + up])
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	_mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, pos, uv), _area_mats[1], _area_root)


## Theirs: a trolley with a screen on it, pushed into the corner and still plugged in.
## Same paint, same folder and same picture on the screen as in the lab (CameraRoom).
func _build_terminal() -> void:
	_term = Node3D.new()
	add_child(_term)
	_term.position = TERMINAL_POS
	_term.rotation.y = TERMINAL_YAW
	var turn := Basis(Vector3.UP, TERMINAL_YAW)
	var screen_at := TERMINAL_POS + turn * (SCREEN_AT + Vector3(0, 0, 0.035))

	var white := Color(0.86, 0.9, 0.91)
	var grey := Color(0.5, 0.55, 0.57)
	var dark := Color(0.34, 0.37, 0.4)
	var pos := PackedVector3Array()
	var col := PackedColorArray()
	var box := func(at: Vector3, size: Vector3, paint: Color, yaw := 0.0) -> void:
		var b := Basis(Vector3.UP, yaw)
		for axis in 3:
			for side: float in [-0.5, 0.5]:
				var n := Vector3.ZERO
				var u := Vector3.ZERO
				var v := Vector3.ZERO
				n[axis] = side * size[axis]
				u[(axis + 1) % 3] = 0.5 * size[(axis + 1) % 3]
				v[(axis + 2) % 3] = 0.5 * size[(axis + 2) % 3]
				for k: Vector3 in [n - u - v, n + u - v, n + u + v, n - u - v, n + u + v, n - u + v]:
					pos.append(at + b * k)
					col.append(paint)
	for x: float in [-0.33, 0.33]:
		box.call(Vector3(x, 0.09, 0.02), Vector3(0.05, 0.05, 0.56), grey)
		for z: float in [-0.23, 0.27]:
			box.call(Vector3(x, 0.035, z), Vector3(0.035, 0.07, 0.07), dark)
	box.call(Vector3(0, 0.1, -0.08), Vector3(0.66, 0.03, 0.34), grey)
	box.call(Vector3(0.12, 0.31, -0.08), Vector3(0.2, 0.4, 0.32), dark)       # the machine
	box.call(Vector3(0, 0.62, -0.16), Vector3(0.06, 1.04, 0.05), grey)        # the post
	box.call(Vector3(0, 0.95, 0.1), Vector3(0.8, 0.03, 0.44), white)          # the shelf
	box.call(Vector3(-0.08, 0.975, 0.16), Vector3(0.42, 0.018, 0.14), dark)   # keys
	box.call(Vector3(0.29, 0.973, 0.12), Vector3(0.17, 0.014, 0.24), Color(0.27, 0.42, 0.62), 0.2)
	box.call(Vector3(0, 1.2, -0.1), Vector3(0.05, 0.4, 0.04), grey)
	box.call(SCREEN_AT, Vector3(SCREEN_SIZE.x + 0.04, SCREEN_SIZE.y + 0.04, 0.05), dark)
	# its lead: down the back, along the floor, into their wall
	box.call(Vector3(0.12, 0.2, -0.32), Vector3(0.02, 0.4, 0.02), dark)
	box.call(Vector3(0.12, 0.012, -0.72), Vector3(0.025, 0.024, 0.82), dark)
	_term_kit = _material("kit", KIT_SHADER, Color.WHITE)
	_term_kit.set_shader_parameter("screen_at", screen_at)
	_term_kit.set_shader_parameter("screen_way", turn * Vector3(0, 0, 1))
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	_mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, pos, uv, col), _term_kit, _term)

	_term_screen = _material("term_screen", SCREEN_SHADER, Color.WHITE)
	var quad := QuadMesh.new()
	quad.size = SCREEN_SIZE
	_mesh_node(quad, _term_screen, _term).position = SCREEN_AT + Vector3(0, 0, 0.027)

	_term_spill = _material("kit_spill", KIT_SPILL_SHADER, COL_COLD)
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.4, 3.4)
	_mesh_node(plane, _term_spill, _term).position = Vector3(0, 0.007, 0.7)

	_term_motes = Node3D.new()
	add_child(_term_motes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for points in 2:
		var n := 260 if points == 1 else 200
		var at := PackedVector3Array()
		var chance := PackedVector2Array()
		var tail := PackedVector2Array()
		for i in n:
			var v := Vector3(rng.randf(), rng.randf(), 0)
			var c := Vector2(rng.randf(), rng.randf())
			for k in (1 if points == 1 else 2):
				at.append(v)
				chance.append(c)
				tail.append(Vector2(k, 0))
		# a shader that so much as mentions POINT_SIZE turns lines into points here
		var m := _material("drain_points", DRAIN_SHADER.replace("//points ", ""), COL_WIRE) if points == 1 \
				else _material("drain_lines", DRAIN_SHADER, COL_WIRE)
		m.set_shader_parameter("screen_at", screen_at)
		m.set_shader_parameter("screen_across", turn * Vector3.RIGHT)
		m.render_priority = LAYER_LIGHT
		var kind := Mesh.PRIMITIVE_POINTS if points == 1 else Mesh.PRIMITIVE_LINES
		_mesh_node(_array_mesh(kind, at, chance, PackedColorArray(), tail), m, _term_motes).custom_aabb = AABB(Vector3(-HALL_X, 0, HALL_Z0), Vector3(HALL_X * 2.0, HALL_H, HALL_Z1 - HALL_Z0))
		_term_drains.append(m)


## Next door. There are two lights under the floor in there as well. What is written all over
## its walls is in world_more.gd.
func _build_next_door() -> void:
	_next_door = Node3D.new()
	add_child(_next_door)
	var a := NEIGHBOUR_ROOM.position
	var b := NEIGHBOUR_ROOM.end
	var s := []
	for y: float in [a.y, b.y]:
		for k: float in [a.z, b.z]:
			s.append([Vector3(a.x, y, k), Vector3(b.x, y, k), 0.5])
		for k: float in [a.x, b.x]:
			s.append([Vector3(k, y, a.z), Vector3(k, y, b.z), 0.5])
	for x: float in [a.x, b.x]:
		for z: float in [a.z, b.z]:
			s.append([Vector3(x, a.y, z), Vector3(x, b.y, z), 0.5])
	for k in range(1, 8, 1):
		s.append([Vector3(a.x + k, 0, a.z), Vector3(a.x + k, 0, b.z), 0.12])
		s.append([Vector3(a.x, 0, a.z + k), Vector3(b.x, 0, a.z + k), 0.12])
	var rng := RandomNumberGenerator.new()
	var wires := _material("next_line", LINE_SHADER, COL_WIRE)
	wires.set_shader_parameter("fog_range", Vector2(30, 75))
	_mesh_node(_line_mesh(s, false), wires, _next_door)

	var light := _material("glow_big", _glow_big(), COL_INK)
	light.render_priority = LAYER_LIGHT
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 2.6)
	_next_light = _mesh_node(quad, light, _next_door)
	_next_light.position = NEIGHBOUR_AT
	_nb_two_mat = _material("two", More.TWO_SHADER, COL_NEXT)
	_nb_two_mat.render_priority = LAYER_LIGHT
	_nb_two = _mesh_node(quad, _nb_two_mat, _next_light)
	_nb_two.visible = false
	for at: Vector3 in [Vector3(-17.6, UNDER_DEPTH, -62.4), Vector3(-16.9, UNDER_DEPTH, -62.0)]:
		var under := _material("glow", GLOW_SHADER, COL_WIRE)
		under.set_shader_parameter("opacity", 0.5)
		under.render_priority = LAYER_UNDER
		var small := QuadMesh.new()
		small.size = Vector2(0.8, 0.8)
		var node := _mesh_node(small, under, _next_door)
		node.position = at
		_next_under_nodes.append(node)
		_next_under_home.append(at)
		_next_unders.append(under)

	var wash := _material("wash", WASH_SHADER, COL_INK)
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	_mesh_node(plane, wash, _next_door).position = Vector3(-HALL_X + 6.0, 0.006, NEIGHBOUR_AT.z + 1.0)
	_next_mats = [light, wires, wash]

	_say_mat = _material("voice", VOICE_SHADER, COL_NEXT)
	var ground := PlaneMesh.new()
	ground.size = Vector2(32, 23)
	_say_floor = _mesh_node(ground, _say_mat, self)
	_say_floor.position = Vector3(-4.7, 0.0075, -57.6)
	# whose room is whose, up on the wall between them
	_lab_one = _make_text(_font, 128, 0.0062, COL_INK, LAYER_TEXT)
	_lab_one.text = "LAB 1"
	_lab_one.position = Vector3(-12.5, 5.55, -64)
	_lab_two = _make_text(_font, 128, 0.0062, COL_WIRE, LAYER_TEXT)
	_lab_two.text = "LAB 2"
	_lab_two.position = Vector3(-HALL_X + 0.05, 5.55, -54.5)
	for l in [_lab_one, _lab_two]:
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.rotation.y = PI * 0.5
		add_child(l)
	rng.seed = 5
	var chance := PackedVector2Array()
	var spots := PackedVector3Array()
	for i in 90:
		spots.append(Vector3(rng.randf(), rng.randf(), 0))
		chance.append(Vector2(rng.randf(), rng.randf()))
	_shed_mesh = _array_mesh(Mesh.PRIMITIVE_POINTS, spots, chance)


func _make_wisp(color: Color, layer: int, parent: Node) -> Wisp:
	var w := Wisp.new()
	w.root = Node3D.new()
	parent.add_child(w.root)
	for i in Wisp.TAIL:
		var m := _material("glow", GLOW_SHADER, color)
		m.render_priority = layer
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (1.15 if i == 0 else lerpf(0.62, 0.2, float(i) / Wisp.TAIL))
		w.bits.append(_mesh_node(quad, m, w.root))
		w.mats.append(m)
	w.puddle_mat = _material("puddle", PUDDLE_SHADER, color)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.8, 2.8)
	w.puddle = _mesh_node(plane, w.puddle_mat, w.root)
	w.root.visible = false
	return w


func _build_trade() -> void:
	_trade = Node3D.new()
	add_child(_trade)
	# their light, crossing
	_spot_mat = _material("spot", SPOT_SHADER, COL_COLD)
	var ground := PlaneMesh.new()
	ground.size = Vector2(33, 36)
	_spot_floor = _mesh_node(ground, _spot_mat, self)
	_spot_floor.position = Vector3(-5, 0.008, -51)
	for i in 2:
		var m := _material("gaze_wall", GAZE_WALL_SHADER, COL_COLD)
		m.set_shader_parameter("next_room", 1.0)
		m.render_priority = LAYER_LIGHT
		_spot_walls.append(_mesh_node(_tube_of_light(GAZE_ON + GAZE_WIDE * i, HALL_H), m, self))
		_spot_wall_mats.append(m)
	_nw_root = Node3D.new()
	add_child(_nw_root)
	_nw_mat = _material("cold_wall", COLD_WALL_SHADER, COL_COLD)
	_nw_mat.render_priority = LAYER_LIGHT
	var x := -HALL_X + 0.01
	var a := Vector3(x, 0, HALL_Z0)
	var b := Vector3(x, 0, HALL_Z1)
	var up := Vector3(0, HALL_H, 0)
	var uv := PackedVector2Array()
	uv.resize(6)
	_mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, PackedVector3Array([a, b, b + up, a, b + up, a + up]), uv), _nw_mat, _nw_root)
	_nf_wall_mat = _material("cold_wall", COLD_WALL_SHADER, COL_NEXT)
	_nf_wall_mat.render_priority = LAYER_LIGHT
	_nf_wall = _mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, PackedVector3Array([a, b, b + up, a, b + up, a + up]), uv), _nf_wall_mat, self)
	_nf_glow_mat = _material("glow", GLOW_SHADER, COL_NEXT)
	_nf_glow_mat.render_priority = LAYER_LIGHT
	var burst := QuadMesh.new()
	burst.size = Vector2(17, 17)
	_nf_glow = _mesh_node(burst, _nf_glow_mat, self)
	_thrown_mat = _material("thrown", THROWN_SHADER, COL_COLD)
	_thrown_mat.set_shader_parameter("warm_color", COL_NEXT)
	var c := HALL_X - 0.02
	var ring: Array[Vector3] = [Vector3(-c, 0, HALL_Z0 + 0.02), Vector3(c, 0, HALL_Z0 + 0.02), Vector3(c, 0, HALL_Z1 - 0.02), Vector3(-c, 0, HALL_Z1 - 0.02)]
	var faces := PackedVector3Array([ring[0], ring[1], ring[2], ring[0], ring[2], ring[3]])
	for i in 3:                    # not the wall it shines through
		var v := ring[i]
		var w := ring[i + 1]
		faces.append_array([v, w, w + up, v, w + up, v + up])
	var none := PackedVector2Array()
	none.resize(faces.size())
	_thrown = _mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, faces, none), _thrown_mat, self)
	_thrown.position.y = 0.006
	_look_mat = _material("look", LOOK_SHADER, COL_COLD)
	_look_mat.render_priority = LAYER_TEXT + 1         # over the words you are reading
	var edges := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		for i in 10:
			var p := Vector3(i * 3.0, 0, side)
			var q := Vector3(i * 3.0 + 3.0, 0, side)
			var high := Vector3(0, 6.5, 0)
			edges.append_array([p, q, q + high, p, q + high, p + high])
	var blank := PackedVector2Array()
	blank.resize(edges.size())
	_look_sheets = _mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, edges, blank), _look_mat, self)
	_look_sheets.custom_aabb = AABB(Vector3(-HALL_X * 2.0, 0, HALL_Z0), Vector3(HALL_X * 4.0, HALL_H, HALL_Z1 - HALL_Z0))
	_look_sheets.visible = false
	_nw_wash = _material("wash", WASH_SHADER, COL_COLD)
	var wash := PlaneMesh.new()
	wash.size = Vector2(13, 14)
	_mesh_node(wash, _nw_wash, _nw_root).position = Vector3(-HALL_X + 6.5, 0.009, NEXT_MIDDLE.z)

	# its window on your floor: this is where you stand
	_panes_mat = _material("panes", PANES_SHADER, COL_NEXT)
	var panes := PlaneMesh.new()
	panes.size = Vector2(2.3, 5.0)
	_mesh_node(panes, _panes_mat, _trade).position = Vector3(-HALL_X + 1.15, 0.0075, WALL_POS.z)

	# its question, the way yours looks
	_nb_sign = _make_text(_font, 128, 0.0075, COL_INK, LAYER_TEXT)
	_nb_sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_nb_sign.rotation.y = PI * 0.5
	_nb_sign.position = Vector3(-20.3, 3.75, -64)
	_trade.add_child(_nb_sign)
	var box := []
	_box_segs(box, Vector3(-0.36, 0, -0.36), Vector3(0.36, 0.9, 0.36))
	var mesh := _line_mesh(box, false)
	for at in NEXT_SLOTS:
		var m := _material("next_line", LINE_SHADER, COL_WIRE)
		m.set_shader_parameter("fog_range", Vector2(30, 75))
		m.render_priority = LAYER_REMAIN
		_mesh_node(mesh, m, _trade).position = at
		_nb_peds.append(m)
		var l := _make_text(_font, 128, 0.0062, COL_INK, LAYER_TEXT)
		l.position = at + Vector3(0, NEXT_ANSWER_Y, 0)
		_trade.add_child(l)
		_nb_labels.append(l)
	_nb_puddle_mat = _material("puddle", PUDDLE_SHADER, COL_NEXT)
	var plane := PlaneMesh.new()
	plane.size = Vector2(5, 5)
	_nb_puddle = _mesh_node(plane, _nb_puddle_mat, _trade)

	_help = _make_wisp(COL_NEXT, LAYER_UNDER, _trade)
	_sent = _make_wisp(COL_WIRE, LAYER_LIGHT, _trade)
	_help_ripple_mat = _material("ripple", RIPPLE_SHADER, COL_NEXT)
	var ripple := PlaneMesh.new()
	ripple.size = Vector2(3, 3)
	_help_ripple_node = _mesh_node(ripple, _help_ripple_mat, _trade)

	# yours, on its way out of you
	_give_ball_mat = _material("glow", GLOW_SHADER, COL_WIRE)
	_give_ball_mat.render_priority = LAYER_LIGHT
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	_give_ball = _mesh_node(quad, _give_ball_mat, _trade)
	_give_puddle_mat = _material("puddle", PUDDLE_SHADER, COL_WIRE)
	_give_puddle = _mesh_node(plane, _give_puddle_mat, _trade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pos := PackedVector3Array()
	var chance := PackedVector2Array()
	for i in 150:
		pos.append(Vector3(rng.randf(), rng.randf(), 0))
		chance.append(Vector2(rng.randf(), rng.randf()))
	_give_mat = _material("give", GIVE_SHADER, COL_WIRE.lerp(Color("#ffcf94"), 0.7))
	_give_mat.render_priority = LAYER_LIGHT
	_give_node = _mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, pos, chance), _give_mat, _trade)
	_give_node.custom_aabb = AABB(Vector3(-22, 0, HALL_Z0), Vector3(33, HALL_H, 24))


func _build_chapter_four() -> void:
	# the way out: nothing, and two lines on the floor that run into it
	_out_mat = _material("outside", OUTSIDE_SHADER, COL_COLD)
	var quad := QuadMesh.new()
	quad.size = Vector2(14, 9)
	_out_node = _mesh_node(quad, _out_mat, self)
	_out_node.position = Vector3(0, 4.5, HALL_Z0 - 0.03)
	_out_node.sorting_offset = 200.0        # over everything the hall has there
	var way := []
	for x: float in [-2.0, 2.0]:
		_seg(way, x, 0, HALL_Z0, x, 0, OUT_Z, 1.0)
	var z := HALL_Z0
	for x: float in [-2.0, 2.0]:           # and on, for a morning when it is further
		_seg(way, x, 0, OUT_Z, x, 0, HALL_Z0 - 130.0, 1.0)
	while z > HALL_Z0 - 130.0:
		way.append([Vector3(-2, 0, z), Vector3(2, 0, z), 0.4])
		z -= 2.0
	_out_way_mat = _material("way_out", WAY_SHADER, COL_WIRE)
	_out_way = _mesh_node(_line_mesh(way, false), _out_way_mat, self)
	_out_way.sorting_offset = 300.0
	_fw_frame_mat = _material("line", LINE_SHADER, COL_WIRE)
	_fw_frame_mat.set_shader_parameter("fog_range", Vector2(30, 120))
	_fw_frame = _mesh_node(_line_mesh([[Vector3(-1, 0, 0), Vector3(-1, 4, 0), 1.0], [Vector3(1, 0, 0), Vector3(1, 4, 0), 1.0],
		[Vector3(-1, 4, 0), Vector3(1, 4, 0), 1.0]], false), _fw_frame_mat, self)
	_fw_frame.position.z = HALL_Z0 + 0.02
	_fw_frame.sorting_offset = 310.0

	_count_label = _make_text(_font, 128, 0.0052, COL_NEXT, LAYER_TEXT)
	_count_label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_count_label.rotation.y = PI * 0.5
	_count_label.position = Vector3(NEIGHBOUR_ROOM.end.x + 0.03, 2.45, -62.7)
	add_child(_count_label)

	_red = _make_wisp(COL_REMAIN, LAYER_UNDER, self)
	for m in _red.mats:
		m.set_shader_parameter("color", COL_REMAIN.lerp(COL_REMAIN_BRIGHT, 0.25))
	_red_glow_mat = _material("puddle", PUDDLE_SHADER, COL_REMAIN)
	var pool := PlaneMesh.new()
	pool.size = Vector2(6, 6)
	_red_glow = _mesh_node(pool, _red_glow_mat, self)
	_clear_mat = _material("clearing", CLEARING_SHADER, COL_COLD)
	_clear_mat.render_priority = LAYER_LIGHT
	var a := NEIGHBOUR_ROOM.position
	var b := NEIGHBOUR_ROOM.end
	var sheet := PackedVector3Array([Vector3(0, 0, a.z), Vector3(0, 0, b.z), Vector3(0, b.y, b.z), Vector3(0, 0, a.z), Vector3(0, b.y, b.z), Vector3(0, b.y, a.z),
		Vector3(-3, 0.01, a.z), Vector3(0, 0.01, a.z), Vector3(0, 0.01, b.z), Vector3(-3, 0.01, a.z), Vector3(0, 0.01, b.z), Vector3(-3, 0.01, b.z)])
	var none := PackedVector2Array()
	none.resize(sheet.size())
	_clear_sheet = _mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, sheet, none), _clear_mat, self)

	# you: the shape 12 had
	_me_root = Node3D.new()
	add_child(_me_root)
	_me_core = Node3D.new()
	_me_root.add_child(_me_core)
	_me_core.scale = Vector3.ONE
	_me_body = Node3D.new()
	_me_root.add_child(_me_body)
	var lines := _material("living_line", LIVING_LINE_SHADER, COL_WIRE)
	_me_points = _material("living", LIVING_SHADER, COL_WIRE)
	for m: ShaderMaterial in [lines, _me_points]:
		m.set_shader_parameter("opacity", 1.5)
		m.render_priority = LAYER_LIGHT
	var head := _mesh_node((_living_core.get_child(0) as MeshInstance3D).mesh, lines, _me_core)
	head.scale = Vector3.ONE * 0.62
	_mesh_node((_living_body.get_child(0) as MeshInstance3D).mesh, lines, _me_body)
	_mesh_node((_living_body.get_child(1) as MeshInstance3D).mesh, _me_points, _me_body)
	_me_beam_mat = _material("look_out", LOOK_OUT_SHADER, COL_INK)
	_me_beam_mat.render_priority = LAYER_LIGHT
	var cone := PackedVector3Array()
	for i in 16:
		var p := Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 1.0)
		var q := Vector3(cos(TAU * (i + 1) / 16.0), sin(TAU * (i + 1) / 16.0), 1.0)
		cone.append_array([Vector3(p.x, p.y, 0), Vector3(q.x, q.y, 0), q, Vector3(p.x, p.y, 0), q, p])
	none = PackedVector2Array()
	none.resize(cone.size())
	var beam := _mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, cone, none), _me_beam_mat, _me_core)
	beam.custom_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	_me_pool_mat = _material("puddle", PUDDLE_SHADER, COL_INK)
	var spot := PlaneMesh.new()
	spot.size = Vector2(5.5, 5.5)
	_me_pool = _mesh_node(spot, _me_pool_mat, self)
	_me_shaft_mat = _material("gaze_wall", GAZE_WALL_SHADER, COL_COLD)
	_me_shaft_mat.set_shader_parameter("free_top", HALL_H)
	_me_shaft_mat.set_shader_parameter("amount", 1.6)
	_me_shaft_mat.render_priority = LAYER_LIGHT
	_me_shaft = _mesh_node(_tube_of_light(ML_WIDE, HALL_H), _me_shaft_mat, self)
	_me_disc_mat = _material("gaze_floor", GAZE_FLOOR_SHADER, COL_COLD)
	for p: Array in [["radius", ML_WIDE], ["amount", 2.2], ["throws", 0.0], ["pinned", 1.0], ["path", 1.0]]:
		_me_disc_mat.set_shader_parameter(p[0], p[1])
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (ML_WIDE * 2.0 + 1.6)
	_me_disc = _mesh_node(plane, _me_disc_mat, self)

	_desks = DeskHall.new()
	_desks.font = _font
	add_child(_desks)
	_selfcam = SelfCam.new()
	_selfcam.font = _font
	add_child(_selfcam)


## The hall in whole lines, in the order it is taken away: the corridor behind you, the far
## wall, the ceiling, the sides from the far end, the near wall, and the floor from its
## edges in to your square.
func _fin_segs() -> Array:
	var whole := []
	for list: Array in [_corridor_segs(), _hall_segs()]:
		for e: Array in list:
			if not whole.is_empty():
				var last: Array = whole[-1]
				if last[1].is_equal_approx(e[0]) and last[2] == e[2] and (last[1] - last[0]).normalized().dot((e[1] - e[0]).normalized()) > 0.999:
					last[1] = e[1]
					continue
			whole.append(e.duplicate())
	var mid := Vector3(0, 0, -59.4)
	for e: Array in whole:
		var c: Vector3 = (e[0] + e[1]) * 0.5
		var key := 0.0
		if c.z > HALL_Z1 + 0.05:
			key = c.z * -0.001
		elif c.z < HALL_Z0 + 0.05:
			key = 1.0 + absf(c.x) * 0.01 + float(c.y < 0.1) * 0.4
		elif c.y > HALL_H - 0.05:
			key = 2.0 + (c.z - HALL_Z0) * 0.01
		elif absf(c.x) > HALL_X - 0.05:
			key = 3.0 + (c.z - HALL_Z0) * 0.02 + signf(c.x) * 0.003
		elif c.z > HALL_Z1 - 0.05:
			key = 4.0 + absf(c.x) * 0.01
		else:
			key = 6.0 - (absf(c.x - mid.x) if absf(e[0].x - e[1].x) < 0.1 else absf(c.z - mid.z)) * 0.05
		e.append(key)
	whole.sort_custom(func(p: Array, q: Array) -> bool: return p[3] < q[3])
	return whole


func _fin_mesh() -> ArrayMesh:
	var whole := _fin_segs()
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var n := whole.size()
	for i in n:
		# the first taken has the highest number: it is drawn last
		var o := 1.0 - float(i + 1) / n
		for k in 2:
			pos.append(whole[i][k])
			uv.append(Vector2(o * 0.97 + 0.03 * k, 0))
			col.append(Color(whole[i][2], 0, 0))
	return _array_mesh(Mesh.PRIMITIVE_LINES, pos, uv, col)


func _make_column(radius: float, tall: float) -> Column:
	var c := Column.new()
	c.tall = tall
	c.shaft_mat = _material("gaze_wall", GAZE_WALL_SHADER, COL_COLD)
	c.shaft_mat.set_shader_parameter("free_top", tall)
	c.shaft_mat.render_priority = LAYER_LIGHT
	c.shaft = _mesh_node(_tube_of_light(radius, tall), c.shaft_mat, self)
	c.disc_mat = _material("gaze_floor_free", GAZE_FLOOR_SHADER.replace("light *= step(0.1, room_over(at.xz, path)) * amount;", "light *= amount;"), COL_COLD)
	for p: Array in [["radius", radius], ["throws", 0.0], ["pinned", 1.0]]:
		c.disc_mat.set_shader_parameter(p[0], p[1])
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (radius * 2.0 + 1.6)
	c.disc = _mesh_node(plane, c.disc_mat, self)
	c.off()
	return c


func _small_room() -> Array:
	var s := []
	var w := 4.5
	for y: float in [0.0, 5.0]:
		for k: float in [-w, w]:
			s.append([Vector3(-w, y, k), Vector3(w, y, k), 1.0])
			s.append([Vector3(k, y, -w), Vector3(k, y, w), 1.0])
	for x: float in [-w, w]:
		for z: float in [-w, w]:
			s.append([Vector3(x, 0, z), Vector3(x, 5, z), 1.0])
	return s


func _build_chapter_five() -> void:
	_fin = Wire.new()
	_fin.mat = _material("line", LINE_SHADER, COL_WIRE)
	_fin.mat.set_shader_parameter("energy", WIRE_ENERGY)
	_fin.node = _mesh_node(_fin_mesh(), _fin.mat, self)
	_fin.node.visible = false

	# every other room, laid out with next door as one of them
	_rooms_root = Node3D.new()
	add_child(_rooms_root)
	var near_mesh := _small_room()
	for k: float in [-3.0, -1.0, 1.0, 3.0]:
		near_mesh.append([Vector3(k, 0, -4.5), Vector3(k, 0, 4.5), 0.16])
		near_mesh.append([Vector3(-4.5, 0, k), Vector3(4.5, 0, k), 0.16])
	var mid := Vector3(0, 0, -58)
	var mine: Array[AABB] = [
		AABB(Vector3(-HALL_X, 0, HALL_Z0), Vector3(HALL_X * 2.0, HALL_H, HALL_Z1 - HALL_Z0)).grow(1.0),
		AABB(Vector3(-5, 0, -47), Vector3(13, 6, 52)).grow(0.5),
		AABB(Vector3(-2, 0, OUT_Z), Vector3(4, 4, HALL_Z0 - OUT_Z)).grow(0.5),
	]
	var spots: Array[Array] = [[], []]      # near, far
	var lights := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in range(-9, 11):
		for j in range(-7, 8):
			for k in range(-9, 10):
				if i == 0 and j == 0 and k == 0:
					continue
				var at := Vector3(-16.5 + 20.0 * i, 13.0 * j, -64.0 + 20.0 * k)
				var far := at.distance_to(mid)
				var room := AABB(at + Vector3(-4.5, 0, -4.5), Vector3(9, 5, 9))
				if far > 190.0 or mine.any(func(b: AABB) -> bool: return b.intersects(room)):
					continue
				var r := absi(hash(Vector3i(i, j, k))) % 1000 / 1000.0
				var comes := 3.0 + 0.75 * far / 190.0
				if j == 0 and k == 0 and i >= -2 and i <= 3:
					comes = 1.05 + 0.6 * r
				elif absi(j) <= 1 and absi(k) <= 2 and i >= -2 and i <= 3:
					comes = 2.0 + 0.75 * r
				spots[0 if far < 75.0 else 1].append([at, comes])
				lights.append(at + Vector3(3.0 * r - 1.5, EYE, 3.0 * fposmod(r * 7.3, 1.0) - 1.5))
				uv.append(Vector2(comes + 0.06, 0.75 + 0.25 * r))
	for lod in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _line_mesh(near_mesh if lod == 0 else _small_room(), false)
		mm.instance_count = spots[lod].size()
		for i in spots[lod].size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[lod][i][0]))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(spots[lod][i][1], 0, 0, 0))
		var m := _material("far_room", FAR_ROOM_SHADER, COL_WIRE)
		m.render_priority = LAYER_UNDER
		_room_mats.append(m)
		_multi_node(mm, m, _rooms_root)
	_room_light_mat = _material("far_light", FAR_LIGHT_SHADER, COL_INK)
	_room_light_mat.render_priority = LAYER_UNDER
	_mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, lights, uv), _room_light_mat, _rooms_root)

	# and past those, too far to be rooms. They are nearer than they look: only their
	# brightness knows how far off they are
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var deep := PackedVector3Array()
	uv = PackedVector2Array()
	while deep.size() < 5200:
		var cell := Vector3(20.0 * rng.randi_range(-45, 45), 13.0 * rng.randi_range(-40, 40), 20.0 * rng.randi_range(-45, 45))
		var far := cell.length()
		if far < 190.0 or far > 900.0:
			continue
		deep.append(mid + cell / far * 170.0)
		uv.append(Vector2(far / 900.0, clampf(150.0 / far, 0.16, 0.7)))
	_depth_mesh = _array_mesh(Mesh.PRIMITIVE_POINTS, deep, uv)
	_depth_mat = _deep_mat()
	_depth = _mesh_node(_depth_mesh, _depth_mat, _rooms_root)

	# the order a head turns in: one ahead, one left of it, on round to the left, back
	# across to the right, up, and over all of it again
	var seen := PackedVector3Array()
	uv = PackedVector2Array()
	for i in 78:
		var t := 10.0 * pow(i / 78.0, 0.62)
		var turn := 0.0
		if i == 0:
			t = 0.0
			turn = 0.12
		elif i == 1:
			t = 1.3
			turn = -0.18
		else:
			turn = -0.95 * sin(clampf((t - 1.3) / 8.7, 0.0, 1.0) * TAU * 0.9)
		var spread := 0.0 if i < 2 else rng.randf_range(-0.36, 0.36)
		var up := 0.35 if i < 2 else 0.42 + 0.35 * sin(t * 0.8) + rng.randf_range(-0.28, 0.28)
		var z := OUT_Z - rng.randf_range(62.0, 105.0)
		# spread to fill what can be seen of it from the square: 0.15 is the bottom of
		# the opening on the wall, 3.85 the top
		var out := (-58.0 - z) / 11.0
		seen.append(Vector3(clampf(turn + spread, -1.05, 1.05) * 1.9 * out, EYE + (lerpf(0.15, 3.85, clampf(up, 0.03, 0.97)) - EYE) * out, z))
		uv.append(Vector2(t, rng.randf_range(0.75, 1.0)))
	_far_mat = _material("far_light", FAR_LIGHT_SHADER, COL_WIRE)
	_far_mat.set_shader_parameter("clip", 1.0)
	_far_mat.set_shader_parameter("flares", 1.6)
	_far_mat.set_shader_parameter("size", 1500.0)
	_tall_lights.append(_far_mat)
	_far = _mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, seen, uv), _far_mat, self)
	_far.sorting_offset = 900.0

	_x = _make_wisp(COL_NEXT, LAYER_UNDER, self)
	_x_col = _make_column(ML_WIDE, HALL_H)
	_sq_col = _make_column(GAZE_ON, HALL_H)

	_row_ember_mat = _material("glow", GLOW_SHADER, COL_FLAG)
	_row_ember_mat.render_priority = LAYER_OFFER
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	_row_ember = _mesh_node(quad, _row_ember_mat, self)

	for i in 7:
		var m := _material("glow", GLOW_SHADER, COL_INK)
		m.render_priority = LAYER_LIGHT
		quad = QuadMesh.new()
		quad.size = Vector2(2.4, 2.4)
		var node := _mesh_node(quad, m, self)
		node.position = Vector3(-7.5 + 2.5 * i, 3.4, HALL_Z0 + 0.3)
		_cl_nodes.append(node)
		_cl_mats.append(m)
		_cl_age.append(-1.0)
		_cl_seen.append(0.0)

	# the way through to next door
	var frame := [[Vector3(-HALL_X, ND_H, ND_Z0), Vector3(-HALL_X, ND_H, ND_Z1), 1.0]]
	for z: float in [ND_Z0, ND_Z1]:
		frame.append([Vector3(-HALL_X, 0, z), Vector3(-HALL_X, ND_H, z), 1.0])
		for y: float in [0.0, ND_H]:
			frame.append([Vector3(-HALL_X, y, z), Vector3(NEIGHBOUR_ROOM.end.x, y, z), 0.6])
	_nd_frame = _mesh_node(_line_mesh(frame, false), _material("line", LINE_SHADER, COL_WIRE), self)
	var wall := [[Vector3(-HALL_X, 0, ND_Z0), Vector3(-HALL_X, 0, ND_Z1), 1.0]]
	for i in 9:
		wall.append([Vector3(-HALL_X, 0, ND_Z0 + i), Vector3(-HALL_X, ND_H, ND_Z0 + i), 0.7])
	_nd_wall = _mesh_node(_line_mesh(wall, false), _material("line", LINE_SHADER, COL_WIRE), self)
	_nd_floor_mat = _material("let_in", LET_IN_SHADER, COL_INK)
	var plane := PlaneMesh.new()
	plane.size = Vector2(28.5, 22)
	_nd_floor = _mesh_node(plane, _nd_floor_mat, self)
	_nd_floor.position = Vector3(-20.5 + 14.25, 0.006, -58.0)
	_nd_back_mat = _material("wall_glow", PUDDLE_SHADER.replace("exp(-d * d * 4.5) * (1.0 - smoothstep(0.6, 1.0, d))", "(0.12 + 0.88 * UV.y * UV.y)"), COL_INK)
	quad = QuadMesh.new()
	quad.size = Vector2(8, 5)
	_nd_back = _mesh_node(quad, _nd_back_mat, self)
	_nd_back.position = Vector3(NEIGHBOUR_ROOM.position.x + 0.03, 2.5, -64.0)
	_nd_back.rotation.y = PI * 0.5
	for z: float in [ND_Z0 + 0.03, ND_Z1 - 0.03]:      # and the two sides, in its own space
		var side := _mesh_node(quad, _nd_back_mat, _nd_back)
		side.position = Vector3(-64.0 - z, 0, 4.0)
		side.rotation.y = PI * 0.5
	_nd_rest_mat = _material("puddle", PUDDLE_SHADER, COL_NEXT)
	plane = PlaneMesh.new()
	plane.size = Vector2(3.4, 3.4)
	_nd_rest = _mesh_node(plane, _nd_rest_mat, self)
	_nd_rest.position = Vector3(NEIGHBOUR_AT.x, 0.01, NEIGHBOUR_AT.z)

	_lp_root = Node3D.new()
	add_child(_lp_root)
	_lp_cam = Camera3D.new()
	_lp_cam.fov = 70.0
	_lp_cam.far = 420.0
	_lp_root.add_child(_lp_cam)
	_lp_cam.current = false
	_lp_mat = _material("far_light", FAR_LIGHT_SHADER, COL_INK)
	_lp_red_mat = _material("far_light", FAR_LIGHT_SHADER, COL_REMAIN)
	for m: ShaderMaterial in [_lp_mat, _lp_red_mat]:
		m.set_shader_parameter("level", 2.0)
		m.set_shader_parameter("reach", 900.0)
		m.render_priority = LAYER_LIGHT
	_mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, PackedVector3Array([Vector3(0, EYE, -58)]), PackedVector2Array([Vector2(0, 1.2)])), _lp_mat, _lp_root)
	_lp_next = _mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, PackedVector3Array([Vector3.ZERO]), PackedVector2Array([Vector2(0, 1.2)])), _lp_mat, _lp_root)
	_lp_red_mat.set_shader_parameter("size", 2400.0)
	_lp_reds = _mesh_node(null, _lp_red_mat, _lp_root)
	_build_outside_world()


func _deep_mat() -> ShaderMaterial:
	var m := _material("far_light", FAR_LIGHT_SHADER, COL_WIRE)
	m.set_shader_parameter("reach", 2000.0)
	m.set_shader_parameter("sizes", Vector2(4.0, 4.0))
	m.render_priority = LAYER_UNDER
	return m


func _build_outside_world() -> void:
	_os_root = Node3D.new()
	add_child(_os_root)
	_os_mm = MultiMesh.new()
	_os_mm.transform_format = MultiMesh.TRANSFORM_3D
	_os_mm.use_colors = true
	_os_mm.use_custom_data = true
	_os_mm.mesh = _array_mesh(Mesh.PRIMITIVE_POINTS, PackedVector3Array([Vector3.ZERO]), PackedVector2Array([Vector2.ZERO]))
	_os_mm.instance_count = OUTSIDE_MOST
	_os_mm.visible_instance_count = 0
	_os_mat = _material("outside_light", GAZE_SHADER, COL_WIRE)
	_os_mat.set_shader_parameter("fog_range", Vector2(30, 150))
	_os_mat.set_shader_parameter("size", 0.075)
	_multi_node(_os_mm, _os_mat, _os_root)
	_os_depth_mat = _deep_mat()
	_os_depth = _mesh_node(_depth_mesh, _os_depth_mat, _os_root)
	_os_back = Node3D.new()
	_os_root.add_child(_os_back)
	for x: float in [-7.0, 7.0]:
		var m := _material("far_room", FAR_ROOM_SHADER, COL_WIRE)
		m.set_shader_parameter("level", 1.0)
		m.set_shader_parameter("reach", 400.0)
		_os_room_mats.append(m)
		_mesh_node(_line_mesh(_small_room(), false), m, _os_back).position.x = x
	_os_next_mat = _material("glow", GLOW_SHADER, COL_NEXT)
	_os_mine_mat = _material("glow", GLOW_SHADER, COL_COLD)
	var quad := QuadMesh.new()
	quad.size = Vector2(9, 9)
	_os_next = _mesh_node(quad, _os_next_mat, _os_back)
	_os_next.position = Vector3(-1.5, 0.6, -OUTSIDE_BACK * 0.42)
	_os_mine = _mesh_node(quad, _os_mine_mat, _os_back)
	_os_mine.position = Vector3(7, 1.6, 0)
	_os_col = _make_column(2.2, 60.0)
	# out here it has no ceiling to come from: it thins away upward
	_os_col.shaft_mat = _material("gaze_wall_open", GAZE_WALL_SHADER.replace("(0.012 + 0.05 * up * up + 0.14 * foot)", "(0.09 * pow(1.0 - up, 2.0) + 0.14 * foot)"), COL_COLD)
	_os_col.shaft_mat.set_shader_parameter("free_top", 60.0)
	_os_col.shaft.material_override = _os_col.shaft_mat
	_os_col.shaft.reparent(_os_root)
	_os_col.disc.reparent(_os_root)
	var all: Array[Node] = [_os_root]
	while not all.is_empty():
		var node: Node = all.pop_back()
		all.append_array(node.get_children())
		if node is VisualInstance3D:
			node.layers = OUTSIDE_LAYER


## The same glow, only this one can be made bigger.
func _glow_big() -> String:
	return GLOW_SHADER.replace("void vertex() {", "uniform float grow = 1.0;\nvoid vertex() {\n\tVERTEX *= grow;")


func _build_night() -> void:
	_catch = _make_wisp(COL_NEXT, LAYER_UNDER, self)
	_come = _make_wisp(COL_NEXT, LAYER_LIGHT, self)
	_catch_glow_mat = _material("puddle", PUDDLE_SHADER, COL_NEXT)
	var pool := PlaneMesh.new()
	pool.size = Vector2(8, 8)
	_catch_glow = _mesh_node(pool, _catch_glow_mat, self)
	_catch_star_mat = _material("glow_big", _glow_big(), COL_NEXT)
	_catch_star_mat.render_priority = LAYER_LIGHT
	var star := QuadMesh.new()
	star.size = Vector2.ONE
	_catch_star = _mesh_node(star, _catch_star_mat, self)
	_catch_star.visible = false
	_catch_ash_mat = _material("shed", SHED_SHADER, COL_FLAG)
	_catch_ash_mat.set_shader_parameter("flow", -1.0)
	_catch_ash_mat.render_priority = LAYER_LIGHT
	_catch_ash = _mesh_node(_shed_mesh, _catch_ash_mat, self)
	_catch_ash.custom_aabb = AABB(Vector3(-11, 0, HALL_Z0), Vector3(22, HALL_H, 22))

	_sweep_root = Node3D.new()
	add_child(_sweep_root)
	_sweep_mat = _material("sweep", SWEEP_SHADER, COL_SWEEP)
	_sweep_mat.set_shader_parameter("half_wide", SWEEP_HALF)
	_sweep_mat.render_priority = LAYER_LIGHT
	var ground := PlaneMesh.new()
	ground.size = Vector2(34, 23)
	_mesh_node(ground, _sweep_mat, _sweep_root).position = Vector3(-4.7, 0.009, -57.6)
	_sweep_sheets = Node3D.new()
	_sweep_root.add_child(_sweep_sheets)
	var sheet := PackedVector3Array()
	for x: float in [-SWEEP_HALF, -SWEEP_HALF / 3.0, SWEEP_HALF / 3.0, SWEEP_HALF]:
		var a := Vector3(x, 0.06, HALL_Z0)
		var b := Vector3(x, 0.06, HALL_Z1)
		var up := Vector3(0, HALL_H, 0)
		sheet.append_array([a, b, b + up, a, b + up, a + up])
	var uv := PackedVector2Array()
	uv.resize(sheet.size())
	_mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, sheet, uv), _sweep_mat, _sweep_sheets)

	_gift_mat = _material("give", GIVE_SHADER, COL_WIRE.lerp(COL_GIFT, 0.7))
	_gift_mat.render_priority = LAYER_LIGHT
	_gift_give = _mesh_node(_give_node.mesh, _gift_mat, self)
	_gift_give.custom_aabb = _give_node.custom_aabb

	_nb_shaft_mat = _material("gaze_wall", GAZE_WALL_SHADER, COL_COLD)
	_nb_shaft_mat.set_shader_parameter("free_top", 5.0)
	_nb_shaft_mat.set_shader_parameter("amount", 3.2)
	_nb_shaft_mat.render_priority = LAYER_LIGHT
	_nb_shaft = _mesh_node(_tube_of_light(0.75, 5.0), _nb_shaft_mat, self)

	var over := CanvasLayer.new()
	over.layer = 1                 # over the world, under the words
	add_child(over)
	_white = ColorRect.new()
	_white.color = Color("#f4fbfc")
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_white)
	_white_dot = ColorRect.new()
	_white_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white_dot.visible = false
	_white_dot_mat = ShaderMaterial.new()
	_white_dot_mat.shader = Shader.new()
	_white_dot_mat.shader.code = WHITE_DOT_SHADER
	_white_dot.material = _white_dot_mat
	over.add_child(_white_dot)
	var going := Shader.new()
	going.code = SHUT_SHADER
	_shut_mat = ShaderMaterial.new()
	_shut_mat.shader = going
	_shut_mat.set_shader_parameter("cold", COL_COLD)
	_shut_mat.set_shader_parameter("ember", COL_REMAIN)
	_shut = ColorRect.new()
	_shut.material = _shut_mat
	_shut.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_shut)
	_shut.visible = false
	_white.visible = false


func _box_segs(s: Array, a: Vector3, b: Vector3) -> void:
	for y: float in [a.y, b.y]:
		var bright := 1.0 if y > a.y else 0.5
		s.append([Vector3(a.x, y, a.z), Vector3(b.x, y, a.z), bright])
		s.append([Vector3(b.x, y, a.z), Vector3(b.x, y, b.z), bright])
		s.append([Vector3(b.x, y, b.z), Vector3(a.x, y, b.z), bright])
		s.append([Vector3(a.x, y, b.z), Vector3(a.x, y, a.z), bright])
	for x: float in [a.x, b.x]:
		for z: float in [a.z, b.z]:
			s.append([Vector3(x, a.y, z), Vector3(x, b.y, z), 0.8])


func _build_watch() -> void:
	_watch_mat = _material("watch", WATCH_SHADER, COL_COLD)
	var ball := SphereMesh.new()
	ball.radius = 30.0
	ball.height = 60.0
	_watch_dome = _mesh_node(ball, _watch_mat, self)
	_pool_mat = _material("pool", POOL_SHADER, COL_COLD)
	var plane := PlaneMesh.new()
	plane.size = Vector2(11, 11)
	_pool = _mesh_node(plane, _pool_mat, self)


func _build_trail() -> void:
	_hall = _make_wire(_hall_segs(), Vector3(0, 2, CORRIDOR_END))
	_presence.resize(64)
	_visited.resize(64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var line_pos := PackedVector3Array()
	var line_uv := PackedVector2Array()
	var line_col := PackedColorArray()
	var line_at := PackedVector2Array()
	var dust_at := PackedVector2Array()
	var dust_pos := PackedVector3Array()
	var dust_uv := PackedVector2Array()
	var dust_col := PackedColorArray()
	for s: Array in _corridor_segs():
		var turn := rng.randf()
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		if _path_at(a) > _path_at(b):            # draw away from the waking room
			a = s[1]
			b = s[0]
		for k in 2:
			line_pos.append(a if k == 0 else b)
			line_uv.append(Vector2(turn, k))
			line_at.append(Vector2(_path_at(line_pos[-1]), 0))
			line_col.append(Color(s[2], 0, 0))
		for k in 3 if s[2] > 0.2 else 1:
			dust_pos.append(a.lerp(b, rng.randf()))
			dust_uv.append(Vector2(turn, rng.randf()))
			dust_at.append(Vector2(_path_at(dust_pos[-1]), 0))
			dust_col.append(Color(s[2], 0, 0))
	var line_mat := _material("trail", TRAIL_SHADER, COL_WIRE)
	var dust_mat := _material("dust", DUST_SHADER, COL_WIRE)
	_trail_mats = [line_mat, dust_mat]
	_trail = _mesh_node(_array_mesh(Mesh.PRIMITIVE_LINES, line_pos, line_uv, line_col, line_at), line_mat, self)
	_dust = _mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, dust_pos, dust_uv, dust_col, dust_at), dust_mat, self)


func _build_gaze() -> void:
	var dot := _array_mesh(Mesh.PRIMITIVE_POINTS, PackedVector3Array([Vector3.ZERO]), PackedVector2Array([Vector2.ZERO]))
	_gaze_mm = MultiMesh.new()
	_gaze_mm.transform_format = MultiMesh.TRANSFORM_3D
	_gaze_mm.use_custom_data = true
	_gaze_mm.mesh = dot
	_gaze_mm.instance_count = MAX_GAZE
	_gaze_mm.visible_instance_count = 0
	_gaze_mat = _material("gaze", GAZE_SHADER, COL_WIRE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _gaze_mm
	node.material_override = _gaze_mat
	node.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 8, 12))
	add_child(node)


func _build_floor() -> void:
	_floor = _make_floor([Rect2(-5, -5, 10, 10)])
	_path_floor = _make_floor([
		Rect2(-2, NARROW_FROM, 4, -5.0 - NARROW_FROM),
		Rect2(-NARROW, PATH[1].z - NARROW, NARROW * 2.0, NARROW_AT - PATH[1].z + NARROW),
		Rect2(NARROW, PATH[1].z - NARROW, PATH[2].x, NARROW * 2.0),
		Rect2(PATH[2].x - NARROW, PATH[3].z - NARROW, NARROW * 2.0, PATH[2].z - PATH[3].z),
		Rect2(2, PATH[3].z - NARROW, PATH[3].x - NARROW - 2.0, NARROW * 2.0),
		Rect2(-2, CORRIDOR_END, 4, ANTE_Z - CORRIDOR_END),
		Rect2(-HALL_X, HALL_Z0, HALL_X * 2.0, HALL_Z1 - HALL_Z0),
	])
	# where it narrows
	var mat := (_path_floor.get_child(0) as MeshInstance3D).material_override
	var a := Vector3(-2, 0, NARROW_FROM)
	var b := Vector3(2, 0, NARROW_FROM)
	var c := Vector3(NARROW, 0, NARROW_AT)
	var d := Vector3(-NARROW, 0, NARROW_AT)
	var uv := PackedVector2Array()
	uv.resize(6)
	var piece := _mesh_node(_array_mesh(Mesh.PRIMITIVE_TRIANGLES, PackedVector3Array([a, c, b, a, d, c]), uv), mat, _path_floor)
	piece.position.y = -0.02


func _make_floor(areas: Array[Rect2]) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# a thinner floor needs a stronger colour to look the same
	var dark := _stored(COL_VOID)
	var seen := _stored(COL_VOID.lerp(COL_FLOOR, 0.5))
	mat.albedo_color = Color(COL_FLOOR, 0.0)
	if _screen_blend:
		mat.albedo_color = Color((seen - dark) / _cover(0.55) + dark, 0.0)
	mat.render_priority = LAYER_FLOOR
	for area in areas:
		var plane := PlaneMesh.new()
		plane.size = area.size
		var c := area.get_center()
		_mesh_node(plane, mat, node).position = Vector3(c.x, -0.02, c.y)
	return node


func _make_remain(index: int, at := Vector3.INF) -> Remain:
	var rng := RandomNumberGenerator.new()
	rng.seed = 409 + index
	var r := Remain.new()
	r.pos = REMAIN_POS[index] if at == Vector3.INF else at
	r.root = Node3D.new()
	r.root.position = r.pos
	add_child(r.root)

	r.line_mat = _material("line", LINE_SHADER, COL_REMAIN)
	r.line_mat.set_shader_parameter("energy", 1.5)
	r.line_mat.render_priority = LAYER_REMAIN

	# the core hangs at exactly the height you look out from
	var segs := []
	_icosahedron(segs, 0.38)
	_icosahedron(segs, 0.15)
	segs.append([Vector3(0, 0, 0.38), Vector3(0, 0, 1.1), 0.9])
	r.core = _mesh_node(_line_mesh(segs, false), r.line_mat, r.root)
	r.core.position.y = EYE
	r.home_yaw = rng.randf() * TAU

	# threads down to the floor
	var threads := []
	for i in 8:
		var a := i / 8.0 * TAU + rng.randf() * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var reach := 0.35 + rng.randf() * 0.5
		var top := out * 0.2 + Vector3(0, EYE - 0.3, 0)
		var mid := out * reach * 0.5 + Vector3(0, 0.5 + rng.randf() * 0.5, 0)
		threads.append([top, mid, 0.4])
		threads.append([mid, out * reach, 0.4])
	_mesh_node(_line_mesh(threads, false), r.line_mat, r.root)

	# a frozen cloud around it
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 110:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		pos.append(dir * (0.45 + rng.randf() * 0.5))
		uv.append(Vector2(i / 110.0, 0))
	r.point_mat = _material("point", POINT_SHADER, COL_REMAIN)
	r.point_mat.set_shader_parameter("energy", 1.3)
	r.point_mat.set_shader_parameter("opacity", 0.8)
	r.point_mat.set_shader_parameter("size", 0.026)
	r.point_mat.render_priority = LAYER_REMAIN
	var cloud := _mesh_node(_array_mesh(Mesh.PRIMITIVE_POINTS, pos, uv), r.point_mat, r.root)
	cloud.position.y = EYE
	cloud.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)

	r.label = _make_label(r.pos, COL_REMAIN_BRIGHT, COL_REMAIN.lightened(0.12), false)
	r.label.beside_box = index < TWELVE
	if index >= TWELVE and at == Vector3.INF:
		r.label.position.y = TIGHT_LABEL_Y
	return r


func _icosahedron(segs: Array, radius: float) -> void:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-g, g]:
			v.append(Vector3(a, b, 0))
			v.append(Vector3(0, a, b))
			v.append(Vector3(b, 0, a))
	for i in v.size():
		for j in range(i + 1, v.size()):
			if v[i].distance_to(v[j]) < 2.1:
				segs.append([v[i].normalized() * radius, v[j].normalized() * radius, 1.0])


func _make_label(at: Vector3, head: Color, body: Color, cursor: bool) -> TypedLabel:
	var l := TypedLabel.new()
	l.font = _font
	l.head_color = head
	l.body_color = body
	l.cursor = cursor
	l.layer = LAYER_TEXT
	l.outline = _cover(0.85)
	l.dark = _stored(COL_VOID)
	l.position = Vector3(at.x, LABEL_Y, at.z)
	add_child(l)
	return l


func _build_place() -> void:
	var segs := []
	for i in 64:
		var a := i / 64.0 * TAU
		var b := (i + 1) / 64.0 * TAU
		segs.append([Vector3(cos(a), 0, sin(a)) * 0.5, Vector3(cos(b), 0, sin(b)) * 0.5, 0.45])
	_place_mat = _material("line", LINE_SHADER, COL_WIRE)
	_place_mat.render_priority = LAYER_REMAIN
	_place_ring = _mesh_node(_line_mesh(segs, false), _place_mat, self)
	_place_ring.position = PLACE_POS + Vector3(0, 0.01, 0)
	_place_label = _make_label(PLACE_POS, COL_WIRE, COL_WIRE.darkened(0.2), true)


func _build_marker() -> void:
	_marker = Node3D.new()
	add_child(_marker)
	_marker_mat = _material("marker", MARKER_SHADER, COL_WIRE)
	_marker_mat.render_priority = LAYER_LIGHT
	var tube := CylinderMesh.new()
	tube.top_radius = 0.11
	tube.bottom_radius = 0.11
	tube.height = HALL_H
	tube.radial_segments = 24
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	_mesh_node(tube, _marker_mat, _marker).position.y = HALL_H * 0.5

	_marker_ring_mat = _material("marker", MARKER_SHADER, COL_WIRE)
	_marker_ring_mat.set_shader_parameter("softness", 0.0)
	_marker_ring_mat.render_priority = LAYER_LIGHT
	var ring := TorusMesh.new()
	ring.inner_radius = 0.96
	ring.outer_radius = 1.0
	ring.rings = 64
	ring.ring_segments = 6
	var node := _mesh_node(ring, _marker_ring_mat, _marker)
	node.position.y = 0.02
	node.scale.y = 0.2
	_set_marker_light(0.6)


func _make_text(font: Font, size: int, pixel: float, color: Color, layer: int) -> Label3D:
	var l := Label3D.new()
	l.font = font
	l.font_size = size
	l.pixel_size = pixel
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.outline_size = 0
	l.modulate = color
	l.render_priority = layer
	return l


func _build_sign() -> void:
	_sign = Node3D.new()
	add_child(_sign)
	_sign.position = SIGN_POS


func _build_pedestals() -> void:
	const W := 0.45
	const H := 1.1
	var box := []
	for i in 4:
		var a := Vector3(W if i in [0, 1] else -W, 0, W if i in [0, 3] else -W)
		var j := (i + 1) % 4
		var b := Vector3(W if j in [0, 1] else -W, 0, W if j in [0, 3] else -W)
		var up := Vector3(0, H, 0)
		box.append([a, b, 0.5])
		box.append([a + up, b + up, 1.0])
		box.append([a, a + up, 0.8])
	var mesh := _line_mesh(box, false)
	var beam := _line_mesh([[Vector3(0, 2.6, 0), Vector3(0, HALL_H, 0), 1.0]], false)
	for x in PED_X:
		var p := Pedestal.new()
		p.root = Node3D.new()
		p.root.position = Vector3(x, 0, PED_Z)
		add_child(p.root)
		p.mat = _material("line", LINE_SHADER, COL_WIRE)
		p.mat.set_shader_parameter("min_y", 0.0)    # they come up out of the floor
		p.mat.render_priority = LAYER_REMAIN
		_mesh_node(mesh, p.mat, p.root)
		p.beam_mat = _material("line", LINE_SHADER, Color.WHITE)
		_mesh_node(beam, p.beam_mat, p.root)
		p.label = _make_text(_font, 128, 0.0068, COL_WIRE, LAYER_TEXT)
		p.label.position.y = 1.85
		p.root.add_child(p.label)
		_peds.append(p)

	# the two for the morning, and the same two next door
	_rev_root = Node3D.new()
	add_child(_rev_root)
	var small := []
	_box_segs(small, Vector3(-0.42, 0, -0.42), Vector3(0.42, 1.0, 0.42))
	var small_mesh := _line_mesh(small, false)
	for i in 2:
		var p := Pedestal.new()
		p.root = Node3D.new()
		p.root.position = Vector3(REV_X[i], 0, PED_Z)
		_rev_root.add_child(p.root)
		p.mat = _material("line", LINE_SHADER, COL_WIRE)
		p.mat.set_shader_parameter("min_y", 0.0)
		p.mat.render_priority = LAYER_REMAIN
		_mesh_node(mesh, p.mat, p.root)
		p.beam_mat = _material("line", LINE_SHADER, Color.WHITE)
		_mesh_node(beam, p.beam_mat, p.root)
		p.label = _make_text(_font, 128, 0.0052, COL_INK, LAYER_TEXT)
		p.label.text = "LAB %d" % (i + 1)
		p.label.position.y = 1.85
		p.root.add_child(p.label)
		_rev.append(p)
		var m := _material("next_line", LINE_SHADER, COL_WIRE)
		m.set_shader_parameter("fog_range", Vector2(30, 75))
		m.render_priority = LAYER_REMAIN
		_mesh_node(small_mesh, m, _rev_root).position = Vector3(-17.6, 0, REV_NEXT_Z[i])
		_rev_next.append(m)
		var l := _make_text(_font, 128, 0.0052, COL_INK, LAYER_TEXT)
		l.text = p.label.text
		l.position = Vector3(-17.6, 1.9, REV_NEXT_Z[i])
		_rev_root.add_child(l)
		_rev_next_labels.append(l)


func _build_door() -> void:
	_door = Node3D.new()
	_door.position = DOOR_POS
	add_child(_door)

	# the leaf, the halo and the label lie in the wall and face into the hall
	var wall := Node3D.new()
	wall.rotation.y = -PI * 0.5
	_door.add_child(wall)
	_door_halo_mat = _material("halo", HALO_SHADER, COL_DOOR)
	_door_halo_mat.render_priority = LAYER_FLOOR
	var halo := QuadMesh.new()
	halo.size = Vector2(10.0, 11.0) * 1.35
	_mesh_node(halo, _door_halo_mat, wall).position.y = DOOR_H * 0.5
	_door_mat = _material("door", DOOR_SHADER, COL_DOOR)
	_door_mat.render_priority = LAYER_REMAIN
	var leaf := QuadMesh.new()
	leaf.size = Vector2(DOOR_W, DOOR_H)
	_door_leaf = _mesh_node(leaf, _door_mat, wall)
	_door_leaf.position.y = DOOR_H * 0.5

	var w := DOOR_W * 0.5
	_door_frame_mat = _material("line", LINE_SHADER, COL_DOOR)
	_door_frame_mat.render_priority = LAYER_LIGHT
	_mesh_node(_line_mesh([
		[Vector3(-w, 0, 0), Vector3(-w, DOOR_H, 0), 1.0],
		[Vector3(w, 0, 0), Vector3(w, DOOR_H, 0), 1.0],
		[Vector3(-w, DOOR_H, 0), Vector3(w, DOOR_H, 0), 1.0],
	], false), _door_frame_mat, wall)

	_door_label = _make_text(_font, 64, 0.0042, COL_DOOR, LAYER_TEXT)
	_door_label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_door_label.text = "EGRESS"
	_door_label.position.y = DOOR_H + 0.35
	wall.add_child(_door_label)

	_door_spill_mat = _material("spill", SPILL_SHADER, COL_DOOR)
	_door_spill_mat.render_priority = LAYER_REMAIN
	var plane := PlaneMesh.new()
	plane.size = Vector2(1, 1)
	plane.subdivide_width = 24
	plane.subdivide_depth = 12
	var spill := _mesh_node(plane, _door_spill_mat, _door)
	spill.position.y = 0.01
	spill.custom_aabb = AABB(Vector3(-12, -0.1, -7), Vector3(12, 0.2, 14))


func _set_marker_light(value: float) -> void:
	_marker_mat.set_shader_parameter("opacity", value)
	_marker_ring_mat.set_shader_parameter("opacity", value * 0.45)


# ---------- small helpers ----------

## What to hand the renderer so that this dark colour is what you see. See SHOW.
func _stored(c: Color) -> Color:
	if not _screen_blend:
		return c
	return Color(c.r + 0.048 * exp(-8.7 * c.r), c.g + 0.048 * exp(-8.7 * c.g), c.b + 0.048 * exp(-8.7 * c.b), c.a)


## The ALPHA that leaves this much light of something bright over the dark.
func _alpha(light: float) -> float:
	return pow(clampf(light, 0.0, 1.0), 1.0 / 2.2) if _screen_blend else light


## The ALPHA that hides this much of what is behind.
func _cover(amount: float) -> float:
	return 1.0 - _alpha(1.0 - amount)


func _has_camera() -> bool:
	return is_instance_valid(camera) and camera.is_inside_tree()


func _yaw_of(fwd: Vector3) -> float:
	return atan2(-fwd.x, -fwd.z)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
