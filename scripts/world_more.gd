extends Node3D
## What the second half of the story adds to the world. scripts/world.gd makes one of these, moves
## it on every frame and passes its own public functions through; nothing else should use it.
## Described in docs/PART15_world.md.

const HEAD := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
"
const TAIL := "
	ALPHA = hides(ALBEDO);
	ALBEDO += ALPHA * DARK;
}
"

# Small 0s and 1s, all over next door's walls. UV: in the figure, UV2.x: which one.
const MARKS_SHADER := HEAD + "
uniform float energy = 0.0;
varying float which;
varying float gone;
void vertex() {
	which = UV2.x;
	// close to, you look through the ones on the wall between you, at the others
	gone = smoothstep(3.2, 6.0, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.62, 1.0);
	float aa = fwidth(UV.y) * 0.9;
	const float W = 0.052;
	float zero = abs(length(p / vec2(0.19, 0.38)) - 1.0) * 0.24;
	float stem = max(abs(p.x) - 0.0, abs(p.y) - 0.38);
	vec2 k = p - vec2(-0.07, 0.3);
	float flag = max(abs(dot(k, normalize(vec2(-0.8, 1.0)))), abs(dot(k, normalize(vec2(1.0, 0.8)))) - 0.09);
	float foot = max(abs(p.y + 0.38), abs(p.x) - 0.14);
	float d = which > 0.5 ? min(stem, min(flag, foot)) : zero;
	float a = (1.0 - smoothstep(W, W + aa, d)) * clamp(0.16 / aa, 0.0, 1.0);
	ALBEDO = show(light_of(color) * a * COLOR.r * energy * gone);" + TAIL

# The left wall when it is only a wall. It hides what is behind it, and is not seen itself.
const SOLID_SHADER := "
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float solid = 1.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 c = floor(at.zy / 0.14);
	if (fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453) >= solid * 1.01) discard;
	ALBEDO = color;
}
"

# Yellow light under the wall, and half a metre of it on the floor.
const WALL_LINE_SHADER := HEAD + "
uniform float level = 0.0;
uniform float near = -64.0;         // where the light behind it is
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float ends = smoothstep(-68.0, -67.5, at.z) * smoothstep(-60.0, -60.5, at.z);
	float light;
	if (at.y > 0.02) {
		light = 1.0 * exp(-at.y * 30.0) + 0.1 * exp(-at.y * 7.0);
	} else {
		float d = max(at.x + 11.0, 0.0);
		light = 1.0 * exp(-d * 34.0) + 0.42 * exp(-d * d * 14.0) + 0.05 * exp(-d * 1.6);
	}
	light *= mix(0.6, 1.25, exp(-pow((at.z - near) / 2.0, 2.0)));
	ALBEDO = show(light_of(color) * light * ends * level);" + TAIL

# Next door itself. A light as tall as you: it leans from the foot, and the head goes first.
const TALL_SHADER := HEAD + "
uniform vec3 where = vec3(0.0);
uniform vec2 lean = vec2(0.0);      // how far the head is from over the foot, in metres
uniform float amount = 0.0;
uniform float clock = 0.0;
uniform float breath = 1.0;
uniform float size = 1.0;
uniform float late = 0.0;
uniform vec2 hole = vec2(2.0, 4.0);
varying vec2 q;
varying vec3 at;
varying float aside;
varying float toward;
void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - where;
	to.y = 0.0;
	float far = max(length(to), 0.01);
	vec3 side = vec3(to.z, 0.0, -to.x) / far;
	aside = dot(lean, side.xz);
	toward = clamp(dot(lean, to.xz / far), -0.6, 0.6);
	q = VERTEX.xy;
	// never so small that it is lost between two pixels
	float big = size * max(1.0, far / 46.0);
	VERTEX = where + side * q.x * big + vec3(0.0, q.y * size, 0.0);
	at = VERTEX;
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1.0, 0.0), vec2(12.9, 78.2)), dot(i + vec2(0.0, 1.0), vec2(12.9, 78.2)), dot(i + vec2(1.0, 1.0), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
void fragment() {
	// outside, it is only seen through the way out
	if (at.z < -69.0 && CAMERA_POSITION_WORLD.z > -69.0) {
		vec3 ray = at - CAMERA_POSITION_WORLD;
		vec3 wall = CAMERA_POSITION_WORLD + ray * ((-69.0 - CAMERA_POSITION_WORLD.z) / min(ray.z, -0.001));
		if (abs(wall.x) > hole.x || wall.y > hole.y) discard;
	}
	float tall = 1.9 * (1.0 - 0.25 * abs(toward));
	float h = (q.y - 0.1) / tall;                  // 0 at its foot, 1 at the top of it
	float k = clamp(h, 0.0, 1.0);
	float mid = aside * pow(k, 1.6) + 0.035 * sin(clock * 2.1 - k * 3.4) * k + 0.02 * sin(clock * 3.7 - k * 5.0) * k;
	float x = q.x - mid;
	// narrow below, widest at two thirds, and something round over that
	float wide = mix(0.3, 1.0, smoothstep(0.0, 0.66, k));
	wide *= sqrt(max(0.0, 1.0 - pow(max(0.0, (h - 0.57) / 0.29), 2.0)));
	wide *= 0.24 * breath * (1.0 + 0.7 * toward * k);
	float d = abs(x) / max(wide, 0.004);
	float body = exp(-pow(d, 2.0) * 1.05) * smoothstep(-0.01, 0.24, h) * smoothstep(0.9, 0.74, h);
	float over = length(vec2(x, (h - 0.885) * tall) / (vec2(0.14, 0.175) * breath * (1.0 + 0.5 * toward)));
	body = 1.0 - (1.0 - body) * (1.0 - exp(-pow(over, 2.4) * 0.85));
	// what is left of it for a moment where it has just been has no shape any more
	body = mix(body, exp(-pow(x / 0.24, 2.0)) * smoothstep(0.0, 0.45, h) * smoothstep(1.0, 0.5, h), late);
	float inner = noise(vec2(x * 3.0 + 3.0, q.y * 3.2 - clock * 1.5));
	body *= 0.8 + 0.22 * inner + 0.16 * smoothstep(0.45, 0.8, k) + 0.25 * toward * k;
	vec2 off = vec2(x, (h - clamp(h, 0.1, 0.9)) * tall);
	float round_it = 0.2 * exp(-dot(off, off) * 5.0) * smoothstep(-0.1, 0.35, h + 0.05) + 0.05 * exp(-dot(off, off) * 1.3);
	round_it *= 1.0 - smoothstep(1.0, 1.55, length(off));
	ALBEDO = show(light_of(color) * (body + round_it) * amount * smoothstep(0.25, 0.6, distance(at, CAMERA_POSITION_WORLD)));" + TAIL

# What it lights: seven metres of floor, and the lines on it.
const TALL_FLOOR_SHADER := HEAD + "
uniform vec3 where = vec3(0.0);
uniform float amount = 0.0;
uniform float flood = 0.0;          // for a second the whole square is that colour
uniform float edge = -107.0;
uniform vec2 hole = vec2(2.0, 4.0);
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float box(vec2 p, vec4 r) {
	vec2 d = min(p - r.xy, r.zw - p);
	return step(0.0, min(d.x, d.y));
}
void fragment() {
	vec2 p = at.xz;
	float ground = max(box(p, vec4(-11.0, -69.0, 11.0, -47.0)), box(p, vec4(-20.5, -68.0, -12.5, -60.0)));
	float way = box(p, vec4(-38.0, edge - 90.0, 38.0, -69.0));
	if (way > 0.0 && CAMERA_POSITION_WORLD.z > -69.0) {
		vec3 ray = at - CAMERA_POSITION_WORLD;
		vec3 wall = CAMERA_POSITION_WORLD + ray * ((-69.0 - CAMERA_POSITION_WORLD.z) / min(ray.z, -0.001));
		way *= step(abs(wall.x), hole.x);
	}
	float d = length(p - where.xz);
	float light = (0.42 * exp(-d * d * 0.3) + 0.17 * exp(-d * d * 0.055)) * (1.0 - smoothstep(6.0, 8.0, d)) * amount;
	vec2 g = abs(fract(p + 0.5) - 0.5);
	vec2 w = fwidth(p) + 0.002;
	vec2 l = (1.0 - smoothstep(w * 0.5, w * 1.5, g)) * clamp(0.014 / w, 0.15, 1.0);
	light *= 1.0 + 2.2 * max(l.x, l.y) * ground;       // out there no floor has been drawn
	float square = smoothstep(-0.05, 0.05, min(min(p.x + 8.6, 8.6 - p.x), min(p.y + 63.0, -55.8 - p.y)));
	light = max(light, flood * square * 0.52);
	ALBEDO = show(light_of(color) * light * max(ground, way));" + TAIL

# The light in the opening, on the ground on both sides of the wall.
const DOOR_FLOOR_SHADER := HEAD + "
uniform vec3 lamp = vec3(0.0);
uniform float amount = 0.0;
uniform vec2 hole = vec2(0.0);
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float d = length(at.xz - lamp.xz);
	float light = (0.5 * exp(-d * d * 0.5) + 0.2 * exp(-d * d * 0.05)) * (1.0 - smoothstep(7.0, 9.5, d)) * amount;
	bool out_there = at.z < -69.0;
	// it shines through the opening, and you see through the opening
	vec3 from = out_there ? CAMERA_POSITION_WORLD : lamp;
	if ((from.z < -69.0) != out_there) {
		vec3 ray = at - from;
		float x = from.x + ray.x * ((-69.0 - from.z) / (abs(ray.z) < 0.001 ? 0.001 : ray.z));
		light *= out_there ? step(abs(x), hole.x) : 1.0 - smoothstep(hole.x - 0.25, hole.x + 0.05, abs(x));
	}
	light *= out_there ? 1.0 : step(abs(at.x), 11.0);
	vec2 g = abs(fract(at.xz + 0.5) - 0.5);
	vec2 w = fwidth(at.xz) + 0.002;
	vec2 l = (1.0 - smoothstep(w * 0.5, w * 1.5, g)) * clamp(0.014 / w, 0.15, 1.0);
	light *= 1.0 + 2.2 * max(l.x, l.y) * float(!out_there);
	ALBEDO = show(light_of(color) * light);" + TAIL

# And in the opening itself, so that the whole of it is lit.
const DOOR_AIR_SHADER := HEAD + "
uniform vec3 lamp = vec3(0.0);
uniform float amount = 0.0;
varying vec2 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}
void fragment() {
	float d = length((at - lamp.xy) * vec2(0.9, 0.75));
	ALBEDO = show(light_of(color) * amount * (0.3 * exp(-d * d * 0.9) + 0.13 * exp(-d * 0.55)));" + TAIL

# Their light under next door's floor, as much of it as gets under the wall: along the foot of
# it, and in long thin blades over your floor. They swing further than it moves.
const SPILL_SHADER := HEAD + "
uniform float where = -64.0;
uniform float swing = 0.0;
uniform float amount = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float light;
	if (at.x > -10.98) {
		float off = at.x + 11.0;
		float across = (at.z - where - swing * off) / (0.7 + 0.24 * off);
		float blades = 0.3 + 0.7 * smoothstep(-0.2, 0.5, sin(across * 9.0) + 0.5 * sin(across * 23.0 + 1.0));
		light = exp(-across * across * 1.6) * blades * (1.05 * exp(-off * 0.12) + 0.6 * exp(-off * 2.2));
		light *= 1.0 - smoothstep(13.0, 18.0, off);
	} else {
		float along = (at.z - where) / 2.4;
		light = exp(-along * along) * 1.1 * exp(-at.y * 5.0);
	}
	light *= step(-68.98, at.z);
	ALBEDO = show(light_of(color) * light * amount);" + TAIL

# Every room there is. CUSTOM: when it comes, when it goes, how bright, spare.
const ROOMS_SHADER := HEAD + "
uniform float level = 0.0;
uniform float gone = -1.0;
uniform float reach = 120.0;
varying float light;
void vertex() {
	light = COLOR.r * INSTANCE_CUSTOM.b * smoothstep(INSTANCE_CUSTOM.r, INSTANCE_CUSTOM.r + 0.2, level) * (1.0 - smoothstep(INSTANCE_CUSTOM.g, INSTANCE_CUSTOM.g + 0.12, gone));
}
void fragment() {
	float far = length(VERTEX);
	ALBEDO = show(light_of(color) * light * max(0.5 * pow(max(1.0 - far / reach, 0.0), 1.6), 0.02) * smoothstep(0.0, 0.25, 1.0 - far / 198.0));" + TAIL

# And the light in the exact middle of each. It never moves.
const ROOM_LIGHT_SHADER := HEAD + "
uniform float level = 0.0;
uniform float gone = -1.0;
uniform float size = 2.0;
uniform float least = 15.0;         // pixels
uniform float power = 1.0;
varying float light;
varying vec2 q;
void vertex() {
	vec3 mid = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float far = max(length(mid), 0.1);
	float pixel = 2.0 * far / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float big = max(size, least * pixel);
	light = INSTANCE_CUSTOM.b * smoothstep(INSTANCE_CUSTOM.r + 0.06, INSTANCE_CUSTOM.r + 0.2, level) * (1.0 - smoothstep(INSTANCE_CUSTOM.g + 0.04, INSTANCE_CUSTOM.g + 0.12, gone));
	light *= power * mix(1.6, 0.7, smoothstep(20.0, 190.0, far));
	q = VERTEX.xy * 2.0;
	POSITION = PROJECTION_MATRIX * vec4(mid + vec3(VERTEX.xy * big, 0.0), 1.0);
}
void fragment() {
	float d = length(q);
	ALBEDO = show(light_of(color) * light * ((0.2 * exp(-d * d * 6.0) + 1.1 * exp(-d * d * 60.0)) * (1.0 - smoothstep(0.75, 1.0, d))));" + TAIL

# A light that can be two colours, one above the other. edge is a height in the world.
const TWO_SHADER := HEAD + "
uniform vec3 above : source_color = vec3(1.0);
uniform float edge = -1000.0;
uniform float opacity = 1.0;
uniform float core = 1.1;
uniform float much = 0.0;
varying float high;
uniform float grow = 1.0;
void vertex() {
	VERTEX *= grow;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	high = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = 0.22 * exp(-d * d * 7.0) + core * exp(-d * d * 130.0);
	vec3 c = light_of(color);
	if (edge > -900.0) {
		// while it is passing, there is enough of it to see which part is which
		a = mix(0.22, 0.62, much) * exp(-d * d * 7.0) + core * exp(-d * d * 130.0);
		c = mix(c, light_of(above), smoothstep(edge - 0.04, edge + 0.04, high));
		a += 0.8 * much * exp(-pow((high - edge) / 0.022, 2.0)) * (1.0 - smoothstep(0.35, 0.75, d));
	} else {
		c = light_of(above);
	}
	ALBEDO = show(c * (a * (1.0 - smoothstep(0.7, 1.0, d)) * opacity));" + TAIL

# Their own writing. No machine: a sheet of it, standing up.
const SHEET_SHADER := HEAD + "
uniform float amount = 0.0;
uniform float open = 0.0;
uniform float clock = 0.0;
uniform float reach = 0.0;
float chance(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y);              // from the bottom left
	const vec2 CELLS = vec2(62.0, 46.0);
	vec2 c = vec2(q.x, 1.0 - q.y) * CELLS;
	vec2 cell = floor(c);
	vec2 f = fract(c);
	// lines of different lengths, words, and now and then an empty line
	float line_end = 34.0 + 26.0 * chance(vec2(cell.y, 3.0));
	float blank = step(0.86, chance(vec2(cell.y, 9.0)));
	float indent = 2.0 + 3.0 * step(0.7, chance(vec2(cell.y, 5.0)));
	float word = step(0.17, chance(vec2(cell.x, cell.y + 0.5)));
	float here = word * (1.0 - blank) * step(indent, cell.x) * step(cell.x, line_end) * step(1.0, cell.y) * step(cell.y, CELLS.y - 2.0);
	// each letter is a few strokes. Nobody is meant to read them
	vec2 bit = floor(vec2(f.x * 4.0, f.y * 6.0));
	float ink = step(0.42, chance(cell + bit * 7.31)) * step(bit.x, 2.5) * step(0.5, bit.y) * step(bit.y, 4.5);
	float small = max(fwidth(c.x) , fwidth(c.y) * 1.2);
	float row = smoothstep(0.1, 0.25, f.y) * (1.0 - smoothstep(0.75, 0.9, f.y));
	float light = here * mix(ink * 0.95, 0.34 * mix(row, 0.55, smoothstep(0.4, 1.0, small)), smoothstep(0.12, 0.36, small));
	// it clears from the middle out
	vec2 m = abs(q - 0.5) * 2.0;
	float out_by = max(m.x, m.y) + 0.12 * chance(cell);
	light *= 1.0 - smoothstep(out_by - 0.12, out_by, open * 1.25);
	light *= 0.94 + 0.06 * chance(vec2(floor(clock * 9.0), cell.y));
	// the sheet itself: hardly there, and lit
	vec2 e = min(q, 1.0 - q) * vec2(1.3, 1.9);
	float rim = 1.0 - smoothstep(0.004, 0.004 + fwidth(e.x) * 1.5, min(e.x, e.y));
	light += (0.03 + 0.03 * open) + 0.1 * rim;
	vec3 c3 = light_of(color) * light;
	// what comes out of you pools in the middle of it and spreads
	float r = length((q - 0.5) * vec2(1.3, 1.9));
	float full = (1.0 - smoothstep(reach * reach * 1.0, reach * reach * 1.25 + 0.03, r)) * step(0.001, reach);
	c3 = mix(c3, vec3(0.42, 0.75, 1.0) * mix(0.3, 0.9, reach) * (0.8 + 0.2 * sin(r * 40.0 - clock * 12.0)), full * 0.85);
	ALBEDO = show(c3 * amount);" + TAIL

# One thin line under your floor, as wide as the hall.
const CREEP_SHADER := HEAD + "
uniform float line = -69.0;
uniform float amount = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float d = at.z - line;
	float w = max(0.035, fwidth(d) * 0.8);
	float light = 1.9 * (1.0 - smoothstep(w, w * 1.7, abs(d))) + 0.4 * exp(-abs(d) * 4.5) + 0.07 * step(d, 0.0) * exp(d * 0.35);
	light *= smoothstep(11.0, 10.8, abs(at.x));
	ALBEDO = show(light_of(color) * light * amount);" + TAIL

# Their light going down through the floor: a pipe of it, with a bright end.
const SINK_SHADER := HEAD + "
uniform float deep = 0.0;
uniform float amount = 0.0;
varying float down;
void vertex() {
	VERTEX.y = (VERTEX.y - 0.5) * deep;
	down = -VERTEX.y;
}
void fragment() {
	float light = 0.05 + 0.5 * exp(-(deep - down) * 2.2) + 0.1 * exp(-down * 0.6);
	ALBEDO = show(light_of(color) * light * amount);" + TAIL

const SINK_END_SHADER := HEAD + "
uniform float amount = 0.0;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float aa = fwidth(d) + 0.004;
	float light = 0.4 * (1.0 - smoothstep(0.9 - aa, 0.9, d)) + 0.9 * smoothstep(0.84, 0.88, d) * (1.0 - smoothstep(0.95, 1.0, d));
	ALBEDO = show(light_of(color) * light * amount);" + TAIL

# The dark over your head, when their light presses: it takes away, and adds nothing.
const LID_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled, depth_draw_never, cull_disabled, depth_test_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;
uniform float low = 9.0;            // how low it hangs
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// a ball round you: everything seen above a certain height is behind the dark
	vec3 ray = normalize(at - CAMERA_POSITION_WORLD);
	float far = 7.0;
	float high = CAMERA_POSITION_WORLD.y + ray.y / max(length(ray.xz), 0.05) * far;
	ALBEDO = color;
	ALPHA = amount * smoothstep(low, low + 2.6, high);
}
"

# Their light on one room a long way off.
const FAR_BEAM_SHADER := HEAD + "
uniform float amount = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z, 0.0), vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float y = 1.0 - UV.y;
	float light = (0.3 * pow(1.0 - y, 2.0) + 0.45 * exp(-y * 30.0)) * (1.0 - smoothstep(0.82, 0.96, x));
	light += 0.35 * pow(1.0 - y, 2.0) * exp(-pow((x - 0.88) / 0.05, 2.0));
	ALBEDO = show(light_of(color) * light * amount);" + TAIL

const TALL_OVER := 1.5                     # metres too far
const TALL_STEP := 1.9                     # one step
const ROOM_MID := Vector3(-16.5, 2.5, -64)  # the exact middle of next door's room
const ORANGE := Color("#ffb65c")
const SHEET_SIZE := Vector2(1.3, 1.9)
const SHEET_READS := 2.5
const SHEET_COLUMNS := 16
const ANSWER_AT: Array[Vector3] = [Vector3(-7.4, 0, -62.2), Vector3(-7.4, 0, -58.8)]
const LINE_STOPS := 0.85                    # one step from the yellow one
const ROWS_FAR := 92.0
const ROWS_WIDE := 14                        # to either side
const ROWS_HIGH := 11
const FIRST_MOST := 900

var w: Node3D                              # the world
var clock := 0.0
var token := 0                             # one for every new thing asked of the tall light

# next door's walls, the wall between, the light under it
var warm: Node3D
var warm_frames := 0
var marks: MeshInstance3D
var marks_mat: ShaderMaterial
var marks_on := true
var marks_p := 1.0
var marks_rate := 1.0
var solid := 0.0
var solid_to := 0.0
var solid_rate := 1.0
var solid_node: MeshInstance3D
var solid_mat: ShaderMaterial
var line := 0.0
var line_to := 0.0
var line_rate := 1.0
var line_node: MeshInstance3D
var line_mat: ShaderMaterial
var under_on := false
var under_t := 0.0
var under_for := 1.0
var under_from := Vector3.ZERO
var under_node: MeshInstance3D
var under_mat: ShaderMaterial

# the tall light
var tall_now := ""                         # "", "come", "past", "to", "turn", "back", "edge", "go", "stand"
var tall_t := 0.0
var tall_for := 1.0
var tall_a := Vector3.ZERO
var tall_b := Vector3.ZERO
var tall_over := Vector3.ZERO
var tall_p := Vector3.ZERO                 # where it is going, without the swaying
var tall_at := Vector3.ZERO                # where it is
var tall_lean := Vector2.ZERO
var tall_lean_v := Vector2.ZERO
var tall_want := Vector2.ZERO
var tall_vel := Vector3.ZERO
var tall_light := 0.0
var tall_calm := 1.0
var tall_you := Vector3(0, 0, -58)         # where you stood when it came
var tall_beside := Vector3.ZERO            # part 0
var tall_flood := 0.0
var tall_nodes: Array[MeshInstance3D] = []
var tall_mats: Array[ShaderMaterial] = []
var tall_late: Array[Vector3] = []
var tall_floor: MeshInstance3D
var tall_floor_mat: ShaderMaterial
var spill_mat: ShaderMaterial
var spill_node: MeshInstance3D
var door_light := 0.0                      # how much of the small light falls on the opening
var door_floor: MeshInstance3D
var door_floor_mat: ShaderMaterial
var door_air: MeshInstance3D
var door_air_mat: ShaderMaterial

# all the rooms
var rooms_level := 0.0
var rooms_to := 0.0
var rooms_rate := 1.0
var rooms_gone := -1.0
var rooms_gone_rate := 0.0
var rooms_mm: MultiMesh
var rooms_lights: MultiMesh
var rooms_spots: Array[Array] = []         # where, when it comes, has it a light
var rooms_mat: ShaderMaterial
var rooms_light_mat: ShaderMaterial
var rooms_node: Node3D

# LAB 1 and LAB 2 at the wall
var answers_on := false
var answers_rise := 0.0
var answers_rate := 1.0 / 1.3
var answers: Array = []                    # [root, box, beam, label, small label]

# their screen
var sheet_on := false
var sheet_shown := 0.0
var sheet_rate := 1.0
var sheet_opening := false
var sheet_p := 0.0
var sheet_open_rate := 1.0
var sheet_root: Node3D
var sheet_mat: ShaderMaterial
var sheet_spill: ShaderMaterial
var sheet_words: Array[Label3D] = []

# the line under the floor
var creep_now := ""                        # "", "come", "stand", "back"
var creep_z := -69.0
var creep_from := -69.0
var creep_to := -69.0
var creep_t := 0.0
var creep_for := 1.0
var creep_light := 0.0
var creep_wait := 0.0                      # seconds more they are dark for it, before it comes
var creep_hold := 0.0                      # how much the hidden lights are waiting for it
var creep_node: MeshInstance3D
var creep_mat: ShaderMaterial

# lights coming up past you, and words going down
var risen: Array[Dictionary] = []
var downs: Array[Dictionary] = []

# their light: how it presses, and where else it can be
var press := 0.0
var press_from := 0.0
var press_to := 0.0
var press_t := 1.0
var press_for := 1.0
var lift := 0.0                            # it is getting off you
var lift_to := 0.0
var lid: MeshInstance3D
var lid_mat: ShaderMaterial
var word_col: Object
var word_t := -1.0
var word_for := 1.0
var word_left := 0.0
var word_at := Vector3.ZERO
var down_t := -1.0
var down_for := 8.0
var down_at := Vector3.ZERO
var down_pipe: MeshInstance3D
var down_pipe_mat: ShaderMaterial
var down_end: MeshInstance3D
var down_end_mat: ShaderMaterial

# outside: all of them again
var rows_on := false
var rows_t := 0.0
var rows_for := 3.0
var rows_yaw := 0.0
var rows_root: Node3D
var rows_mm: MultiMesh
var rows_lights: MultiMesh
var rows_mat: ShaderMaterial
var rows_light_mat: ShaderMaterial
const ROWS_NEXT := 1.8
var rows_one := 0                          # which is next door
var rows_comes := 0.0
var rows_mid := Vector3.ZERO
var rows_look := 0.0
var rows_node: MeshInstance3D              # its light, while it is not one of the others
var rows_node_mat: ShaderMaterial
var rows_glow: MeshInstance3D
var rows_glow_mat: ShaderMaterial
var rows_beam: MeshInstance3D
var rows_beam_mat: ShaderMaterial
var rows_beam_on := false
var rows_beam_p := 0.0
var rows_box: MeshInstance3D               # its room again, over itself, while their light is on it
var rows_box_mat: ShaderMaterial
var rows_flare_t := -1.0
var rows_edge_t := -1.0
var rows_edge_for := 3.5
var rows_mid_t := -1.0
var rows_mid_for := 2.0
var rows_mid_from := Vector3.ZERO
var rows_done := false                     # and now it is one of the others

# the first minute again
var first_on := false
var first_rate := 6.0
var first_mm: MultiMesh
var first_node: Node3D
var first_mat: ShaderMaterial
var first_seen := {}
var first_born := PackedFloat32Array()
var first_settled := 0
var first_acc := 0.0
var first_dup := 0
var first_view := Quaternion.IDENTITY
var first_mid := Vector3.ZERO
var first_clock := 0.0
var first_wait := 0.0
var first_mask := 0
var held := false
var last_t := -1.0
var last_for := 2.6
var last_node: MeshInstance3D
var last_mat: ShaderMaterial
var last_view := Basis.IDENTITY
var last_side := 1.0


func eye() -> Vector3:
	return w.camera.global_position if w._has_camera() else Vector3(0, 1.6, -58)


func ahead() -> Vector3:
	return -w.camera.global_basis.z if w._has_camera() else Vector3.FORWARD


# ---------------------------------------------------------------- building

func build(world: Node3D) -> void:
	w = world
	_build_marks()
	_build_wall()
	_build_tall()
	_build_opening()
	_build_rooms()
	_build_answers()
	_build_sheet()
	_build_light()
	_build_rows()
	_build_first()
	_build_warm()


## A browser stops for a moment the first time it draws something new, and here that would be on
## a cut. So everything new is drawn once at the very beginning, a long way under the world.
func _build_warm() -> void:
	warm = Node3D.new()
	warm.position = Vector3(0, -900, 0)
	add_child(warm)
	var one := _quad(Vector2.ONE)
	var shaders: Array[Shader] = [solid_mat.shader, lid_mat.shader]
	for key: String in ["marks", "wall_line", "tall", "tall_floor", "door_floor", "door_air", "wall_spill", "two", "sheet", "creep", "sink", "sink_end", "far_beam", "far_room", "glow_big", "glow", "glow_over", "kit_spill", "puddle", "gaze_wall", "gaze_floor_free"]:
		if w._shaders.has(key):
			shaders.append(w._shaders[key])
	for sh in shaders:
		var m := ShaderMaterial.new()
		m.shader = sh
		w._mesh_node(one, m, warm).extra_cull_margin = 16384.0
	for key: String in ["more_rooms", "more_room_lights", "outside_light"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = one
		mm.instance_count = 1
		var m := ShaderMaterial.new()
		m.shader = w._shaders[key]
		w._multi_node(mm, m, warm)
		(warm.get_child(-1) as GeometryInstance3D).extra_cull_margin = 16384.0
	# and the letters of the few big words
	var letters: Label3D = w._make_text(w._serif, w.OFFER_FONT, 0.004, w.COL_INK, w.LAYER_OFFER)
	letters.text = "Us. next door"
	letters.extra_cull_margin = 16384.0
	warm.add_child(letters)


func _build_marks() -> void:
	var a: Vector3 = w.NEIGHBOUR_ROOM.position
	var b: Vector3 = w.NEIGHBOUR_ROOM.end
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var in_by := 0.03
	# each wall: where a row starts, which way it runs, so that it reads right from the hall
	var walls := [
		[Vector3(b.x - in_by, 0, b.z), Vector3(0, 0, -1), 1.0],
		[Vector3(a.x + in_by, 0, b.z), Vector3(0, 0, -1), 0.75],
		[Vector3(a.x, 0, a.z + in_by), Vector3(1, 0, 0), 0.6],
		[Vector3(b.x, 0, b.z - in_by), Vector3(-1, 0, 0), 0.6],
	]
	for wall: Array in walls:
		var y := 0.55
		while y < 4.3:
			var x := rng.randf_range(0.35, 0.9)
			var last := 7.7 - 1.6 * pow(rng.randf(), 2.0)
			var tilt := rng.randf_range(-0.006, 0.006)
			while x < last:
				if rng.randf() < 0.07:
					x += rng.randf_range(0.18, 0.42)
				var high := 0.12 * rng.randf_range(0.92, 1.06)
				var wide := high * 0.62
				var at: Vector3 = wall[0] + wall[1] * x + Vector3(0, y + tilt * x + rng.randf_range(-0.014, 0.014), 0)
				var which := float(rng.randf() < 0.5)
				var bright: float = wall[2] * rng.randf_range(0.6, 1.0)
				for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					pos.append(at + wall[1] * (c.x * wide) + Vector3(0, c.y * high, 0))
					uv.append(c)
					uv2.append(Vector2(which, 0))
					col.append(Color(bright, 0, 0))
				x += 0.105 + rng.randf_range(0.0, 0.02)
			y += 0.235 + rng.randf_range(-0.012, 0.02)
	marks_mat = w._material("marks", MARKS_SHADER, w.COL_WIRE)
	marks = w._mesh_node(w._array_mesh(Mesh.PRIMITIVE_TRIANGLES, pos, uv, col, uv2), marks_mat, w._next_door)


func _quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q


func _plane(size: Vector2) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = size
	return p


func _build_wall() -> void:
	# opaque, and drawn before everything that is only light, so what is behind it is not there
	solid_mat = ShaderMaterial.new()
	solid_mat.shader = Shader.new()
	solid_mat.shader.code = SOLID_SHADER
	solid_mat.set_shader_parameter("color", w._env.background_color)
	solid_node = w._mesh_node(_quad(Vector2(24, 11.5)), solid_mat, self)
	solid_node.position = Vector3(-11.04, 4.2, -58.0)
	solid_node.rotation.y = PI * 0.5
	line_mat = w._material("wall_line", WALL_LINE_SHADER, w.COL_NEXT)
	var a := Vector3(-10.985, 0.021, -68)
	var b := Vector3(-10.985, 0.021, -60)
	var up := Vector3(0, 0.8, 0)
	var c := Vector3(-11.0, 0.0079, -68)
	var d := Vector3(-11.0, 0.0079, -60)
	var to := Vector3(1.6, 0, 0)
	var pos := PackedVector3Array([a, b, b + up, a, b + up, a + up, c, d, d + to, c, d + to, c + to])
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	line_node = w._mesh_node(w._array_mesh(Mesh.PRIMITIVE_TRIANGLES, pos, uv), line_mat, self)
	under_mat = w._material("glow", w.GLOW_SHADER, w.COL_NEXT)
	under_node = w._mesh_node(_quad(Vector2(1.1, 1.1)), under_mat, w._next_door)


func _build_tall() -> void:
	var box := QuadMesh.new()
	box.size = Vector2(3.4, 3.4)
	box.center_offset = Vector3(0, 1.3, 0)
	for i in 4:
		var m: ShaderMaterial = w._material("tall", TALL_SHADER, w.COL_NEXT)
		m.render_priority = w.LAYER_LIGHT
		var node: MeshInstance3D = w._mesh_node(box, m, self)
		node.custom_aabb = AABB(Vector3(-200, -5, -260), Vector3(400, 20, 400))
		tall_nodes.append(node)
		m.set_shader_parameter("late", 0.0 if i == 0 else 1.0)
		tall_mats.append(m)
		tall_late.append(Vector3.ZERO)
	tall_floor_mat = w._material("tall_floor", TALL_FLOOR_SHADER, w.COL_NEXT)
	tall_floor = w._mesh_node(_plane(Vector2(76, 200)), tall_floor_mat, self)
	tall_floor.position = Vector3(0, 0.0074, -147.0)
	tall_floor.sorting_offset = 500.0      # out there it lies on what is black


func _build_opening() -> void:
	door_floor_mat = w._material("door_floor", DOOR_FLOOR_SHADER, w.COL_NEXT)
	door_floor = w._mesh_node(_plane(Vector2(22, 20)), door_floor_mat, self)
	door_floor.position = Vector3(0, 0.0073, w.HALL_Z0)
	door_floor.sorting_offset = 490.0
	door_air_mat = w._material("door_air", DOOR_AIR_SHADER, w.COL_NEXT)
	door_air = w._mesh_node(_quad(Vector2(1, 4)), door_air_mat, self)
	door_air.position = Vector3(0, 2.0, w.HALL_Z0 - 0.02)
	door_air.sorting_offset = 480.0
	door_floor.visible = false
	door_air.visible = false
	spill_mat = w._material("wall_spill", SPILL_SHADER, w.COL_COLD)
	var a := Vector3(-10.985, 0.0, -69.0)
	var b := Vector3(-10.985, 0.0, -50.0)
	var up := Vector3(0, 1.2, 0)
	var c := Vector3(-10.98, 0.0078, -69.0)
	var d := Vector3(-10.98, 0.0078, -47.0)
	var to := Vector3(18.0, 0, 0)
	var pos := PackedVector3Array([a, b, b + up, a, b + up, a + up, c, d, d + to, c, d + to, c + to])
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	spill_node = w._mesh_node(w._array_mesh(Mesh.PRIMITIVE_TRIANGLES, pos, uv), spill_mat, self)
	spill_node.visible = false


func spill(z: float, amount: float) -> void:
	if spill_node == null:
		return
	spill_node.visible = amount > 0.0 and solid <= 0.0
	spill_mat.set_shader_parameter("where", z)
	spill_mat.set_shader_parameter("swing", (z + 64.6) * 0.11 - 0.1)
	spill_mat.set_shader_parameter("amount", amount)


## The small light is near the opening, on its way through or waiting there.
func door_lamp(at: Vector3, light: float, tint: Color) -> void:
	var hole: Vector2 = w._hole
	var near := 1.0 - smoothstep(0.8, 6.0, absf(at.z - w.HALL_Z0))
	door_light = near * minf(light, 1.3) * smoothstep(0.0, 0.6, hole.x)
	door_floor.visible = door_light > 0.0
	door_air.visible = door_light > 0.0
	if door_light <= 0.0:
		return
	for m: ShaderMaterial in [door_floor_mat, door_air_mat]:
		m.set_shader_parameter("lamp", Vector3(at.x, 0.2, at.z))
		m.set_shader_parameter("amount", door_light)
		m.set_shader_parameter("color", tint)
	door_floor_mat.set_shader_parameter("hole", hole)
	door_air.scale.x = maxf(hole.x * 2.0, 0.01)


func _build_rooms() -> void:
	rooms_node = Node3D.new()
	add_child(rooms_node)
	var s := []
	w._box_segs(s, Vector3(-4, -2.5, -4), Vector3(4, 2.5, 4))
	for k: float in [-2.0, 0.0, 2.0]:
		s.append([Vector3(k, -2.5, -4), Vector3(k, -2.5, 4), 0.14])
		s.append([Vector3(-4, -2.5, k), Vector3(4, -2.5, k), 0.14])
	# hers is one of them, on the left, so everything is laid out from there. Never one in
	# front of the way out, and none under the floor: what is down there is yours
	for y in 3:
		for side: float in [-1.0, 1.0]:
			for i in 13:
				for k in range(-13, 12):
					var at := Vector3(side * (16.5 + 13.0 * i), 2.5 + 9.0 * y, -64.0 + 13.0 * k)
					var far := Vector3(at.x, 0, at.z + 58.0).length()
					if far > 172.0 or i == 0 and k == 0 and y == 0 and side < 0.0:
						continue
					var comes := 2.0 + 0.78 * far / 172.0
					if k == 0 and y == 0 and i == 0:
						comes = 0.3
					elif k == 0 and y == 0 and i == 1:
						comes = 1.3
					rooms_spots.append([at, comes])
	rooms_mm = MultiMesh.new()
	rooms_lights = MultiMesh.new()
	for mm: MultiMesh in [rooms_mm, rooms_lights]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
	rooms_mm.mesh = w._line_mesh(s, false)
	rooms_lights.mesh = _quad(Vector2.ONE)
	for mm: MultiMesh in [rooms_mm, rooms_lights]:
		mm.instance_count = rooms_spots.size()
		for i in rooms_spots.size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, rooms_spots[i][0]))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(rooms_spots[i][1], 5.0, 1.0, 0.0))
	rooms_mat = w._material("more_rooms", ROOMS_SHADER, w.COL_WIRE)
	rooms_mat.render_priority = w.LAYER_UNDER
	rooms_light_mat = w._material("more_room_lights", ROOM_LIGHT_SHADER, w.COL_INK)
	rooms_light_mat.render_priority = w.LAYER_UNDER
	w._multi_node(rooms_mm, rooms_mat, rooms_node)
	w._multi_node(rooms_lights, rooms_light_mat, rooms_node)


func _build_answers() -> void:
	var box := []
	w._box_segs(box, Vector3(-0.45, 0, -0.45), Vector3(0.45, 1.1, 0.45))
	var mesh: ArrayMesh = w._line_mesh(box, false)
	var beam: ArrayMesh = w._line_mesh([[Vector3(0, 2.6, 0), Vector3(0, w.HALL_H, 0), 1.0]], false)
	for i in 2:
		var root := Node3D.new()
		root.position = ANSWER_AT[i]
		add_child(root)
		var m: ShaderMaterial = w._material("line", w.LINE_SHADER, w.COL_WIRE)
		m.set_shader_parameter("min_y", 0.0)
		m.render_priority = w.LAYER_REMAIN
		w._mesh_node(mesh, m, root)
		var up: ShaderMaterial = w._material("line", w.LINE_SHADER, Color.WHITE)
		w._mesh_node(beam, up, root)
		var l: Label3D = w._make_text(w._font, 128, 0.0036, w.COL_INK, w.LAYER_TEXT)
		l.text = "LAB %d" % (i + 1)
		l.position.y = 1.86
		root.add_child(l)
		var small: Label3D = w._make_text(w._font, 64, 0.0036, w.COL_INK, w.LAYER_TEXT)
		small.text = ["next door", "me"][i]
		small.position.y = 1.5
		root.add_child(small)
		answers.append([root, m, up, l, small])


func _build_sheet() -> void:
	sheet_root = Node3D.new()
	add_child(sheet_root)
	sheet_root.position = w.TERMINAL_POS
	sheet_root.rotation.y = w.TERMINAL_YAW
	sheet_mat = w._material("sheet", SHEET_SHADER, ORANGE)
	sheet_mat.render_priority = w.LAYER_REMAIN
	w._mesh_node(_quad(SHEET_SIZE), sheet_mat, sheet_root).position.y = SHEET_SIZE.y * 0.5 + 0.08
	sheet_spill = w._material("kit_spill", w.KIT_SPILL_SHADER, ORANGE)
	w._mesh_node(_plane(Vector2(3.4, 3.4)), sheet_spill, sheet_root).position = Vector3(0, 0.007, 0.7)
	sheet_root.visible = false


func _build_light() -> void:
	creep_mat = w._material("creep", CREEP_SHADER, w.COL_COLD)
	creep_mat.render_priority = w.LAYER_UNDER
	creep_node = w._mesh_node(_plane(Vector2(22, 26)), creep_mat, self)
	creep_node.position = Vector3(0, w.UNDER_DEPTH - 0.04, -58.0)

	lid_mat = ShaderMaterial.new()
	lid_mat.shader = Shader.new()
	lid_mat.shader.code = LID_SHADER
	lid_mat.set_shader_parameter("color", w._stored(w.COL_VOID))
	lid_mat.render_priority = w.LAYER_REMAIN
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	lid = w._mesh_node(ball, lid_mat, self)

	word_col = w._make_column(1.15, w.HALL_H)

	down_pipe_mat = w._material("sink", SINK_SHADER, w.COL_COLD)
	down_pipe_mat.render_priority = w.LAYER_UNDER
	down_pipe = w._mesh_node(w._tube_of_light(1.0, 1.0), down_pipe_mat, self)
	down_pipe.custom_aabb = AABB(Vector3(-2, -40, -2), Vector3(4, 41, 4))
	down_end_mat = w._material("sink_end", SINK_END_SHADER, w.COL_COLD)
	down_end_mat.render_priority = w.LAYER_UNDER
	down_end = w._mesh_node(_plane(Vector2(2, 2)), down_end_mat, self)


func _build_rows() -> void:
	rows_root = Node3D.new()
	add_child(rows_root)
	rows_mm = MultiMesh.new()
	rows_lights = MultiMesh.new()
	var s := []
	w._box_segs(s, Vector3(-4, -2.5, -4), Vector3(4, 2.5, 4))
	for mm: MultiMesh in [rows_mm, rows_lights]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = w._line_mesh(s, false) if mm == rows_mm else _quad(Vector2.ONE)
		mm.instance_count = (ROWS_WIDE * 2 + 1) * ROWS_HIGH
	var i := 0
	for up in ROWS_HIGH:
		for across in range(-ROWS_WIDE, ROWS_WIDE + 1):
			var a := deg_to_rad(6.4 * across)
			var e := deg_to_rad(1.2 + 3.7 * up)
			var way := Vector3(sin(a), 0, -cos(a))
			var at := way * ROWS_FAR * cos(e) + Vector3(0, ROWS_FAR * sin(e), 0)
			var turn := Basis(Vector3.UP, -a)
			var comes := 0.75 * absi(hash(Vector2i(across, up))) / 4294967295.0
			if across == 1 and up == 3:
				rows_one = i
				rows_mid = at
				rows_comes = comes
			for mm: MultiMesh in [rows_mm, rows_lights]:
				mm.set_instance_transform(i, Transform3D(turn, at))
				mm.set_instance_color(i, Color.WHITE)
				mm.set_instance_custom_data(i, Color(comes, 5.0, 1.0, 0.0))
			i += 1
	rows_mat = w._material("more_rooms", ROOMS_SHADER, w.COL_WIRE)
	rows_mat.set_shader_parameter("reach", 190.0)
	rows_light_mat = w._material("more_room_lights", ROOM_LIGHT_SHADER, w.COL_INK)
	for m: ShaderMaterial in [rows_mat, rows_light_mat]:
		m.render_priority = w.LAYER_FLOOR
	w._multi_node(rows_mm, rows_mat, rows_root)
	w._multi_node(rows_lights, rows_light_mat, rows_root)

	# the one that is not like the others: exactly the same drawing, one at a time
	rows_node_mat = w._material("two", TWO_SHADER, w.COL_NEXT)
	rows_node_mat.render_priority = w.LAYER_LIGHT
	rows_node = w._mesh_node(_quad(Vector2(3.4, 3.4)), rows_node_mat, rows_root)
	rows_glow_mat = w._material("glow", w.GLOW_SHADER, w.COL_NEXT)
	rows_glow_mat.render_priority = w.LAYER_LIGHT
	rows_glow = w._mesh_node(_quad(Vector2(60, 60)), rows_glow_mat, rows_root)
	rows_beam_mat = w._material("far_beam", FAR_BEAM_SHADER, w.COL_COLD)
	rows_beam_mat.render_priority = w.LAYER_LIGHT
	var tall := QuadMesh.new()
	tall.size = Vector2(9.6, 70)
	tall.center_offset = Vector3(0, 35, 0)
	rows_beam = w._mesh_node(tall, rows_beam_mat, rows_root)
	rows_beam.position = rows_mid - Vector3(0, 2.5, 0)
	rows_box_mat = w._material("far_room", w.FAR_ROOM_SHADER, w.COL_COLD)
	rows_box_mat.set_shader_parameter("level", 1.0)
	rows_box_mat.set_shader_parameter("reach", 400.0)
	rows_box = w._mesh_node(rows_mm.mesh, rows_box_mat, rows_root)
	rows_box.transform = rows_mm.get_instance_transform(rows_one)
	_only_outside(rows_root)


func _only_outside(from: Node) -> void:
	var all: Array[Node] = [from]
	while not all.is_empty():
		var node: Node = all.pop_back()
		all.append_array(node.get_children())
		if node is VisualInstance3D:
			node.layers = w.OUTSIDE_LAYER


func _build_first() -> void:
	first_node = Node3D.new()
	add_child(first_node)
	first_mm = MultiMesh.new()
	first_mm.transform_format = MultiMesh.TRANSFORM_3D
	first_mm.use_colors = true
	first_mm.use_custom_data = true
	first_mm.mesh = w._array_mesh(Mesh.PRIMITIVE_POINTS, PackedVector3Array([Vector3.ZERO]), PackedVector2Array([Vector2.ZERO]))
	first_mm.instance_count = FIRST_MOST
	first_mm.visible_instance_count = 0
	first_mat = w._material("outside_light", w.GAZE_SHADER, w.COL_WIRE)
	first_mat.set_shader_parameter("fog_range", Vector2(1.5, 28.0))
	w._multi_node(first_mm, first_mat, first_node)
	last_mat = w._material("glow", w.GLOW_SHADER, w.COL_NEXT)
	last_mat.render_priority = w.LAYER_LIGHT
	last_node = w._mesh_node(_quad(Vector2(1.7, 1.7)), last_mat, first_node)
	_only_outside(first_node)


# ---------------------------------------------------------------- everything back to nothing

func clear() -> void:
	token += 1
	marks_on = true
	marks_p = 1.0
	solid = 0.0
	solid_to = 0.0
	line = 0.0
	line_to = 0.0
	under_on = false
	tall_now = ""
	tall_light = 0.0
	tall_flood = 0.0
	rooms_level = 0.0
	rooms_to = 0.0
	rooms_gone = -1.0
	rooms_gone_rate = 0.0
	answers_on = false
	answers_rise = 0.0
	sheet_on = false
	sheet_shown = 0.0
	sheet_opening = false
	sheet_p = 0.0
	creep_now = ""
	creep_light = 0.0
	creep_hold = 0.0
	creep_wait = 0.0
	for r in risen:
		(r.wisp.root as Node3D).queue_free()
	risen.clear()
	for d in downs:
		(d.label as Label3D).queue_free()
	downs.clear()
	press = 0.0
	press_from = 0.0
	press_to = 0.0
	press_t = 1.0
	lift = 0.0
	lift_to = 0.0
	word_t = -1.0
	word_left = 0.0
	down_t = -1.0
	rows_on = false
	first_off()
	held = false
	tick(0.0)


## Everything here, moved on by dt. With 0 it only shows what is already so.
func tick(dt: float) -> void:
	clock += dt
	_tick_wall(dt)
	_tick_tall(dt)
	_tick_rooms(dt)
	_tick_answers(dt)
	_tick_sheet(dt)
	_tick_creep(dt)
	_tick_risen(dt)
	_tick_downs(dt)
	_tick_light(dt)
	_tick_rows(dt)
	_tick_first(dt)
	if warm and dt > 0.0 and w._has_camera():
		warm_frames += 1
		if warm_frames > 3:
			warm.queue_free()
			warm = null


# ---------------------------------------------------------------- the wall between you

func _tick_wall(dt: float) -> void:
	marks_p = move_toward(marks_p, float(marks_on), dt * marks_rate)
	solid = move_toward(solid, solid_to, dt * solid_rate)
	line = move_toward(line, line_to, dt * line_rate)
	solid_node.visible = solid > 0.0
	solid_mat.set_shader_parameter("solid", solid)
	line_node.visible = line > 0.0
	var alive := 1.0 if w._nb_still or w._nb_white else 1.0 + 0.1 * sin(clock * 1.1) + 0.05 * sin(clock * 2.7)
	line_mat.set_shader_parameter("level", line * alive)
	line_mat.set_shader_parameter("near", clampf(w._next_light.position.z, -67.0, -61.0))
	line_mat.set_shader_parameter("color", w._its())
	under_node.visible = under_on
	if under_on:
		under_t += dt
		var k := smoothstep(0.0, 1.0, clampf(under_t / under_for, 0.0, 1.0))
		var rest := Vector3(-14.9, w.UNDER_DEPTH + 0.05 * sin(under_t * 0.9), -62.9)
		var at := under_from.lerp(rest, k)
		under_node.position = at
		under_mat.render_priority = w.LAYER_UNDER if at.y <= 0.0 else w.LAYER_LIGHT
		under_mat.set_shader_parameter("color", w._its())
		under_mat.set_shader_parameter("opacity", smoothstep(0.0, 0.25, under_t if under_for > 0.01 else 1.0) * lerpf(1.0, 1.7, k) * (1.0 - w._nr_dark))


func next_under(on: bool, seconds: float) -> void:
	if on and under_on and seconds > 0.0:
		return
	under_on = on
	under_t = 0.0 if seconds > 0.0 else 1.0
	under_for = maxf(seconds, 0.001)
	under_from = w._next_light.position


# ---------------------------------------------------------------- next door itself

## Out there it keeps to where you see it from your place, in the middle of the way out.
func _edge() -> Vector3:
	return _in_view(w._out_z + 1.2)


func _in_view(z: float) -> Vector3:
	var to_wall := tall_you.z + 69.0
	if to_wall < 2.0:
		return Vector3(0, 0, z)
	return Vector3(clampf(tall_you.x * (1.0 - (tall_you.z - z) / to_wall), -26.0, 26.0), 0, z)


## 0 beside you, 1 at the edge.
func _tall_lane(part: float) -> Vector3:
	var a := tall_beside
	var z := lerpf(a.z, _edge().z, part)
	if z < -69.0:
		return _in_view(z)
	return Vector3(lerpf(a.x, 0.0, smoothstep(0.0, 1.0, (a.z - z) / maxf(a.z + 69.0, 0.1))), 0, z)


func _tall_go(what: String, seconds: float) -> int:
	token += 1
	tall_now = what
	tall_t = 0.0
	tall_for = maxf(seconds, 0.001)
	tall_a = tall_p
	return token


func _tall_wait(what: String, mine: int) -> void:
	while tall_now == what and token == mine and is_inside_tree():
		await get_tree().process_frame


func tall_come(seconds: float) -> void:
	var you := eye()
	you.y = 0.0
	tall_you = you
	tall_p = Vector3(-16.5, 0, -64)
	tall_at = tall_p
	for i in tall_late.size():
		tall_late[i] = tall_p
	tall_lean = Vector2.ZERO
	tall_lean_v = Vector2.ZERO
	tall_calm = 1.0
	# on the side it comes from, and in what you see without turning
	tall_beside = Vector3(clampf(you.x + 1.6, -6.0, 6.0), 0, minf(you.z - 2.9, -59.5))
	var view: float = w._yaw_of(-w.camera.global_basis.z) if w._has_camera() else 0.0
	var side := wrapf(w._yaw_of(Vector3(-11.0 - you.x, 0, -64.0 - you.z)) - view, -PI, PI)
	tall_b = you + Vector3(0, 0, -4.3).rotated(Vector3.UP, view + signf(side) * clampf(absf(side) * 1.4, 0.4, 0.58))
	tall_b = Vector3(clampf(tall_b.x, -9.0, 9.0), 0, clampf(tall_b.z, -67.0, -49.0))
	var mine := _tall_go("come", seconds)
	tall_over = tall_b + (tall_b - tall_a).normalized() * TALL_OVER
	tall_light = 0.0 if seconds > 0.0 else 1.0
	if seconds <= 0.0:
		_tall_there()
		return
	await _tall_wait("come", mine)


func tall_past(seconds: float) -> void:
	if tall_now == "":
		return
	var mine := _tall_go("past", seconds)
	tall_b = tall_beside
	if seconds <= 0.0:
		_tall_there()
		return
	await _tall_wait("past", mine)


func tall_to(part: float, seconds: float) -> void:
	if tall_now == "":
		return
	var mine := _tall_go("to", seconds)
	tall_b = _tall_lane(clampf(part, 0.0, 1.0))
	tall_over = tall_b + (tall_b - tall_a).normalized() * TALL_OVER
	if seconds <= 0.0:
		_tall_there()
		return
	await _tall_wait("to", mine)


func tall_turn() -> void:
	if tall_now == "":
		return
	_tall_go("turn", 1.0)
	tall_b = tall_p


func tall_back() -> void:
	if tall_now == "":
		return
	var you := eye()
	you.y = 0.0
	var far := Vector3(tall_p.x - you.x, 0, tall_p.z - you.z)
	var mine := _tall_go("back", 1.05)
	var on := maxf(minf(far.length(), 2.5 + 0.4), far.length() - 1.6)      # it sways, and still is not nearer than 2.5
	tall_b = you + far.normalized() * on
	await _tall_wait("back", mine)


func tall_edge() -> void:
	if tall_now == "":
		return
	var mine := _tall_go("edge", 4.0)
	tall_b = _edge()
	tall_over = _in_view(tall_b.z - TALL_STEP - 0.6)
	await _tall_wait("edge", mine)


func tall_go(seconds: float) -> void:
	if tall_now == "":
		return
	var mine := _tall_go("go", seconds)
	tall_b = _in_view(tall_p.z - 62.0)
	if seconds <= 0.0:
		_tall_away()
		w._now()
		return
	await _tall_wait("go", mine)


func tall_position() -> Vector3:
	return tall_at + Vector3(tall_lean.x, 1.75, tall_lean.y)


## It is where it was going, in this frame.
func _tall_there() -> void:
	tall_p = tall_b
	tall_at = tall_b
	tall_light = 1.0
	for i in tall_late.size():
		tall_late[i] = tall_b
	tall_now = "stand"
	w._now()


func _tall_away() -> void:
	tall_now = ""
	tall_light = 0.0
	tall_flood = 0.0


func _tick_tall(dt: float) -> void:
	var there := tall_now != ""
	for i in tall_nodes.size():
		tall_nodes[i].visible = there
	tall_floor.visible = there
	if not there:
		return
	tall_t += dt
	var u := clampf(tall_t / tall_for, 0.0, 1.0)
	var you := eye()
	you.y = 0.0
	var was := tall_p
	var calm := 1.0
	var size := 1.0
	var fade := 1.0
	tall_flood = 0.0
	match tall_now:
		"come":
			tall_p = w._too_far(tall_a, tall_over, tall_b, u)
			tall_light = maxf(tall_light, smoothstep(0.0, 0.12, u))
		"past":
			# across in front of you, near enough to touch, and on up the hall
			var near := you + Vector3(-0.15, 0, -0.82)
			var both := (near * 8.0 - tall_a - tall_b) / 3.0
			var across := Vector3(1.5, 0, -0.35)
			var k := u * 0.55 + 0.45 * smoothstep(0.0, 1.0, u)
			tall_p = tall_a.bezier_interpolate(both * 0.5 - across, both * 0.5 + across, tall_b, k)
			# a little too far, and back
			tall_p += Vector3(0.3, 0, -1.0) * sin(PI * smoothstep(0.72, 1.0, u)) * 0.9
			var off := absf(tall_t - tall_for * 0.5)
			tall_flood = 1.0 - smoothstep(0.5, 0.85, off)
		"to":
			tall_p = w._too_far(tall_a, tall_over, tall_b, u)
		"turn":
			calm = 0.45
		"back":
			tall_p = tall_a.lerp(tall_b, 1.0 - pow(1.0 - u, 2.2))
			calm = 0.6
		"edge":
			# all the way, one step too far, a stop, and one step back
			if tall_t < 2.3:
				tall_p = tall_a.lerp(tall_over, 1.0 - pow(1.0 - tall_t / 2.3, 1.8))
			elif tall_t < 2.9:
				tall_p = tall_over
				calm = 0.3
			else:
				tall_p = tall_over.lerp(tall_b, smoothstep(0.0, 1.0, clampf((tall_t - 2.9) / 1.0, 0.0, 1.0)))
				calm = 0.6
		"go":
			tall_p = tall_a.lerp(tall_b, u * u * (1.6 - 0.6 * u))
			size = lerpf(1.0, 0.5, smoothstep(0.2, 1.0, u))
			fade = 1.0 - smoothstep(0.86, 1.0, u)
	if u >= 1.0 and tall_now in ["come", "past", "to", "back", "edge"]:
		tall_now = "stand"
	elif u >= 1.0 and tall_now == "go":
		_tall_away()
		_tick_tall(0.0)
		return
	tall_light = move_toward(tall_light, 1.0, dt / 0.8)
	tall_calm = lerpf(tall_calm, calm, 1.0 - exp(-dt * 3.0))
	# it is never still: two slow swings that never fall in step, and a shorter one
	var c := clock
	var sway := Vector3(0.6 * sin(c * 1.13) + 0.4 * sin(c * 1.93 + 1.0), 0, 0.6 * sin(c * 0.87 + 2.0) + 0.4 * sin(c * 1.61)) * 0.4 * tall_calm
	if tall_now == "past":
		sway *= 0.35                       # it does not go through you
	var old := tall_at
	tall_at = tall_p + sway
	tall_at.y = 0.035 * sin(c * 1.9) * size
	if dt > 0.0:
		var speed := (tall_at - old) / dt
		tall_vel = tall_vel.lerp(speed, 1.0 - exp(-dt * 7.0))
		tall_want = Vector2(tall_vel.x, tall_vel.z) * 0.15
		if tall_now == "turn":
			tall_want += Vector2(you.x - tall_at.x, you.z - tall_at.z).normalized() * 0.42
		elif tall_now == "back":
			tall_want += Vector2(you.x - tall_at.x, you.z - tall_at.z).normalized() * 0.2
		tall_want = tall_want.limit_length(0.55)
		# the head goes first, and is late to stop
		var step := minf(dt, 0.05)
		tall_lean_v += ((tall_want - tall_lean) * 46.0 - tall_lean_v * 6.5) * step
		tall_lean += tall_lean_v * step
		if was.distance_to(tall_p) > 6.0:
			tall_lean = Vector2.ZERO
	var light := tall_light * fade * (0.98 + 0.06 * sin(c * 2.3) + 0.04 * sin(c * 5.1))
	var hole: Vector2 = w._hole
	var last := tall_at
	for i in tall_nodes.size():
		var m := tall_mats[i]
		if i > 0:
			tall_late[i] = tall_late[i].lerp(last, 1.0 - exp(-dt * 11.0))
			last = tall_late[i]
		else:
			tall_late[i] = tall_at
		var off := tall_late[i].distance_to(tall_at)
		tall_nodes[i].visible = i == 0 or off > 0.12
		m.set_shader_parameter("where", tall_late[i])
		m.set_shader_parameter("lean", tall_lean)
		m.set_shader_parameter("clock", fposmod(c - 0.13 * i, 1000.0))
		m.set_shader_parameter("breath", (1.0 + 0.05 * sin(c * 1.45)))
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("hole", hole)
		m.set_shader_parameter("amount", light if i == 0 else light * 0.2 / i * clampf(off * 1.5, 0.0, 1.0))
	tall_floor_mat.set_shader_parameter("where", tall_at)
	tall_floor_mat.set_shader_parameter("amount", light * size)
	tall_floor_mat.set_shader_parameter("flood", tall_flood)
	tall_floor_mat.set_shader_parameter("edge", w._out_z)
	tall_floor_mat.set_shader_parameter("hole", hole)
	# and what it throws on the walls, with you standing in it
	var indoors := smoothstep(-72.0, -66.0, tall_at.z)
	var warm := light * indoors * lerpf(0.1, 1.15, tall_flood)
	if warm > 0.0:
		w._thrown.visible = true
		w._thrown_mat.set_shader_parameter("you", eye())
		w._thrown_mat.set_shader_parameter("warm", Vector4(tall_at.x, 1.3, tall_at.z, warm))


# ---------------------------------------------------------------- the rooms

func rooms(step: int, seconds: float) -> void:
	rooms_to = clampf(step, 0, 3)
	rooms_rate = absf(rooms_to - rooms_level) / maxf(seconds, 0.001)
	if step > 0 and rooms_gone >= 0.0:
		rooms_gone = -1.0
		rooms_gone_rate = 0.0
		rooms_level = 0.0
		rooms_rate = rooms_to / maxf(seconds, 0.001)
	if seconds <= 0.0:
		rooms_level = rooms_to
		w._now()


## Those behind you first, and what is in front of you last.
func rooms_go(seconds: float) -> void:
	if rooms_level <= 0.0:
		return
	if seconds <= 0.0:
		rooms(0, 0.0)
		return
	var from := eye()
	var way := ahead()
	way.y = 0.0
	way = way.normalized() if way.length() > 0.01 else Vector3.FORWARD
	for i in rooms_spots.size():
		var to: Vector3 = rooms_spots[i][0] - from
		to.y = 0.0
		var k := (way.dot(to.normalized()) + 1.0) * 0.5
		var goes := clampf(k * 0.9 + 0.1 * fposmod(i * 0.618, 1.0), 0.0, 1.0) * 0.88
		var data := Color(rooms_spots[i][1], goes, 1.0, 0.0)
		rooms_mm.set_instance_custom_data(i, data)
		rooms_lights.set_instance_custom_data(i, data)
	rooms_gone = 0.0
	rooms_gone_rate = 1.0 / seconds


func _tick_rooms(dt: float) -> void:
	rooms_level = move_toward(rooms_level, rooms_to, dt * rooms_rate)
	if rooms_gone >= 0.0:
		rooms_gone += dt * rooms_gone_rate
		if rooms_gone >= 1.0:
			rooms_gone = -1.0
			rooms_gone_rate = 0.0
			rooms_level = 0.0
			rooms_to = 0.0
	rooms_node.visible = rooms_level > 0.0
	if not rooms_node.visible:
		return
	for m: ShaderMaterial in [rooms_mat, rooms_light_mat]:
		m.set_shader_parameter("level", rooms_level)
		m.set_shader_parameter("gone", rooms_gone)


# ---------------------------------------------------------------- LAB 1, LAB 2

func _tick_answers(dt: float) -> void:
	answers_rise = move_toward(answers_rise, float(answers_on), dt * answers_rate)
	var y := lerpf(-1.4, 0.0, smoothstep(0.0, 1.0, answers_rise))
	var seen := smoothstep(0.7, 1.0, answers_rise)
	for i in answers.size():
		var root: Node3D = answers[i][0]
		root.visible = answers_rise > 0.0
		if not root.visible:
			continue
		root.position.y = y
		var hot: bool = i == w._ped_hot
		var dim := 1.0 if w._ped_hot < 0 or w._ped_hot > 1 or hot else 0.35
		answers[i][1].set_shader_parameter("color", Color.WHITE if hot else w.COL_WIRE)
		answers[i][1].set_shader_parameter("energy", 1.5 if hot else 1.0)
		answers[i][1].set_shader_parameter("opacity", dim)
		answers[i][2].set_shader_parameter("opacity", (0.5 + 0.2 * sin(clock * 3.0)) if hot else 0.0)
		answers[i][3].modulate = Color(Color.WHITE if hot else w.COL_INK, w._alpha(seen * dim))
		answers[i][4].modulate = Color(w.COL_INK, w._alpha(seen * dim * 0.7))
		w._keep_size(answers[i][3], 0.0036, 1.86, 2.6)
		w._keep_size(answers[i][4], 0.0036, 1.5, 2.6)


func answer_looked() -> int:
	if not answers_on or answers_rise < 0.5 or not w._has_camera():
		return -1
	var best := -1
	var least := deg_to_rad(10.0)
	for i in 2:
		var a := ahead().angle_to(ANSWER_AT[i] + Vector3(0, 1.6, 0) - eye())
		if a < least:
			least = a
			best = i
	return best


# ---------------------------------------------------------------- their screen

func sheet(on: bool, lines: PackedStringArray, seconds: float) -> void:
	sheet_on = on
	sheet_rate = 1.0 / maxf(seconds, 0.001)
	if on:
		sheet_opening = false
		sheet_p = 0.0
		_sheet_lines(lines)
		var turn := Basis(Vector3.UP, w.TERMINAL_YAW)
		for m: ShaderMaterial in w._term_drains:
			m.set_shader_parameter("screen_at", w.TERMINAL_POS + turn * Vector3(0, 1.05, 0.05))
	if seconds <= 0.0:
		sheet_shown = float(on)
		w._now()


## One row for each piece between the points, and no row longer than can be read.
func _sheet_lines(lines: PackedStringArray) -> void:
	for l in sheet_words:
		l.queue_free()
	sheet_words.clear()
	var out := PackedStringArray()
	for i in lines.size():
		if i > 0:
			out.append("")
		for piece in lines[i].split(" · "):
			var row := ""
			for word in piece.split(" ", false):
				if row != "" and row.length() + 1 + word.length() > SHEET_COLUMNS:
					out.append(row)
					row = ""
				row += word if row == "" else " " + word
			if row != "":
				out.append(row)
	if out.is_empty():
		return
	var pixel := 0.00151
	var each := minf(0.158, (SHEET_SIZE.y - 0.3) / out.size())
	var y := SHEET_SIZE.y * 0.5 + 0.08 + each * (out.size() - 1) * 0.5
	for text in out:
		if text != "":
			var l: Label3D = w._make_text(w._font, 80, pixel, Color(ORANGE, 0.0), w.LAYER_TEXT)
			l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.text = text
			l.position = Vector3(-SHEET_SIZE.x * 0.5 + 0.07, y, 0.015)
			sheet_root.add_child(l)
			sheet_words.append(l)
		y -= each


func sheet_open(on: bool, seconds: float) -> void:
	sheet_opening = on
	sheet_open_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		sheet_p = float(on)
		w._now()


func sheet_near() -> bool:
	if not sheet_on or not w._has_camera():
		return false
	var mid: Vector3 = w.TERMINAL_POS + Vector3(0, 1.05, 0)
	var flat: float = w._flat_distance(eye(), mid)
	return flat < SHEET_READS and ahead().angle_to(mid - eye()) < deg_to_rad(38.0)


func _tick_sheet(dt: float) -> void:
	sheet_shown = move_toward(sheet_shown, float(sheet_on), dt * sheet_rate)
	sheet_p = move_toward(sheet_p, float(sheet_opening and sheet_on), dt * sheet_open_rate)
	sheet_root.visible = sheet_shown > 0.0
	if not sheet_root.visible:
		return
	var p := smoothstep(0.0, 1.0, sheet_p)
	var night: float = w._night
	var reach: float = w._term_drain
	sheet_mat.set_shader_parameter("amount", smoothstep(0.0, 1.0, sheet_shown) * (1.0 + 0.25 * night))
	sheet_mat.set_shader_parameter("open", p)
	sheet_mat.set_shader_parameter("clock", fposmod(clock, 1000.0))
	sheet_mat.set_shader_parameter("reach", reach)
	sheet_spill.set_shader_parameter("opacity", sheet_shown * (0.06 + 0.1 * night + 0.25 * reach * reach))
	for i in sheet_words.size():
		var shown := smoothstep(0.45, 1.0, p) * sheet_shown * (1.0 - smoothstep(0.3, 0.8, reach))
		sheet_words[i].modulate = Color(ORANGE, w._alpha(shown))


# ---------------------------------------------------------------- under your floor

func search_creep(seconds: float) -> void:
	creep_now = "come"
	creep_wait = 0.0
	creep_t = 0.0
	creep_for = maxf(seconds, 0.001)
	creep_z = -69.0
	creep_from = creep_z
	creep_to = _creep_stop()
	creep_light = 0.0 if seconds > 0.0 else 1.0
	if seconds <= 0.0:
		creep_z = creep_to
		creep_now = "stand"
		w._now()
		return
	while creep_now == "come" and is_inside_tree():
		await get_tree().process_frame


## One step short of the yellow one, or of the one that is nearest to you.
func _creep_stop() -> float:
	var z: float = eye().z - 1.4
	var most := -INF
	for u: Object in w._under:
		if u.yellow:
			return u.root.position.z - LINE_STOPS
		most = maxf(most, u.root.position.z)
	return most - LINE_STOPS if most > -INF else z


func search_back(seconds: float) -> void:
	if creep_now == "":
		return
	creep_now = "back"
	creep_t = 0.0
	creep_for = maxf(seconds, 0.001)
	creep_from = creep_z
	creep_to = -69.0
	if seconds <= 0.0:
		creep_now = ""
		creep_light = 0.0
		w._now()
		return
	while creep_now == "back" and is_inside_tree():
		await get_tree().process_frame


func _tick_creep(dt: float) -> void:
	creep_node.visible = creep_now != ""
	creep_wait = maxf(0.0, creep_wait - dt)
	var held_dark := creep_now != "" or creep_wait > 0.0
	creep_hold = move_toward(creep_hold, float(held_dark), dt / (0.35 if held_dark else 0.7))
	if creep_now == "":
		return
	creep_t += dt
	var u := clampf(creep_t / creep_for, 0.0, 1.0)
	creep_light = move_toward(creep_light, 1.0, dt / 0.5)
	if creep_now == "come":
		creep_to = _creep_stop()
		creep_z = lerpf(creep_from, creep_to, u)       # one speed, and it stops dead
		if u >= 1.0:
			creep_now = "stand"
	elif creep_now == "back":
		creep_z = lerpf(creep_from, creep_to, smoothstep(0.0, 1.0, u))
		if u >= 1.0:
			creep_now = ""
			creep_light = 0.0
			creep_node.visible = false
	creep_mat.set_shader_parameter("line", creep_z)
	creep_mat.set_shader_parameter("amount", creep_light)


## The row in front of you is there for the line: it is dark until that comes.
func creep_waits(on: bool) -> void:
	creep_wait = 3.0 if on else 0.0
	if on and creep_now == "":
		creep_z = -69.0


## How much of a hidden light shows: until the line has passed under it, nothing.
func creep_shows(z: float) -> float:
	return lerpf(1.0, lerpf(0.0, 2.6, smoothstep(z - 0.25, z + 0.35, creep_z)), creep_hold)


## Out of the floor, past your face at half a metre, and gone overhead.
func under_rise(u: Object, seconds: float) -> void:
	var from: Vector3 = u.root.position
	var tint: Color = w._tint_of(u)
	w._under.erase(u)
	w._free_under(u)
	if seconds <= 0.0:
		return
	var you := eye()
	var way := ahead()
	way.y = 0.0
	way = way.normalized() if way.length() > 0.01 else Vector3.FORWARD
	var side := way.cross(Vector3.UP).normalized() * (1.0 if fposmod(from.x + from.z, 0.2) < 0.1 else -1.0)
	var r := {
		"wisp": w._make_wisp(tint, w.LAYER_LIGHT, self), "t": 0.0, "for": seconds, "wet": false,
		"a": from, "b": you + way * 1.5 + side * 0.25 - Vector3(0, 1.1, 0),
		"c": you + way * 0.44 + side * 0.24, "d": you + way * 0.1 + side * 0.9 + Vector3(0, 4.2, 0),
	}
	r.wisp.jump(from)
	risen.append(r)
	while risen.has(r) and is_inside_tree():
		await get_tree().process_frame


func _tick_risen(dt: float) -> void:
	for i in range(risen.size() - 1, -1, -1):
		var r := risen[i]
		r.t += dt
		var u := clampf(r.t / r.for, 0.0, 1.0)
		# up to your face, a moment there, and away
		var at: Vector3
		if u < 0.52:
			var k := smoothstep(0.0, 1.0, u / 0.52)
			at = (r.a as Vector3).bezier_interpolate(r.a + Vector3(0, 0.6, 0), r.b, r.c, k)
		else:
			var k := (u - 0.52) / 0.48
			at = (r.c as Vector3).lerp(r.d, k * k * 0.75 + k * 0.25)
		if not r.wet and at.y > 0.0:
			r.wet = true
			w._ring_at(at, r.wisp.mats[0].get_shader_parameter("color"))
		var near := at.distance_to(eye())
		for m: ShaderMaterial in r.wisp.mats:
			m.render_priority = w.LAYER_UNDER if at.y < 0.0 else w.LAYER_LIGHT
		r.wisp.move(at, dt, 1.0 - smoothstep(0.86, 1.0, u))
		# small up close, or its blue lies over next door and that looks white
		for b: MeshInstance3D in r.wisp.bits:
			var quad := b.mesh as QuadMesh
			if not b.has_meta("wide"):
				b.set_meta("wide", quad.size.x)
			var wide: float = b.get_meta("wide")
			var small := clampf(b.position.distance_to(eye()) / 3.0, 0.16, 1.0)
			quad.size = Vector2.ONE * wide * (small if b == r.wisp.bits[0] else sqrt(small))     # its trail stays one line
		if u >= 1.0:
			(r.wisp.root as Node3D).queue_free()
			risen.remove_at(i)


## A word out of the wall, down through the floor, to the light it belongs to.
func word_down(text: String, u: Object, seconds: float) -> void:
	if seconds <= 0.0:
		if u:
			u.hole = false
		w._now()
		return
	var l: Label3D = w._make_text(w._serif, w.OFFER_FONT, 0.0025, Color(w._its(), 0.0), w.LAYER_OFFER)
	l.text = text
	add_child(l)
	var z := clampf(eye().z, -67.0, -61.0)
	var to: Vector3 = u.root.position if u else Vector3(-10.2, w.UNDER_DEPTH, z)
	var d := {"label": l, "u": u, "t": 0.0, "for": seconds, "a": Vector3(-11.3, 1.62, lerpf(z, to.z, 0.5)), "to": to, "wet": false}
	downs.append(d)
	while downs.has(d) and is_inside_tree():
		await get_tree().process_frame


func _tick_downs(dt: float) -> void:
	for i in range(downs.size() - 1, -1, -1):
		var d := downs[i]
		d.t += dt
		var u := clampf(d.t / d.for, 0.0, 1.0)
		var l: Label3D = d.label
		if d.u and w._under.has(d.u):
			d.to = d.u.root.position
		var out: Vector3 = d.a + Vector3(0.85, 0, 0)
		var k := smoothstep(0.0, 1.0, clampf(u / 0.34, 0.0, 1.0))
		var m := smoothstep(0.0, 1.0, clampf((u - 0.48) / 0.5, 0.0, 1.0))
		var at: Vector3 = (d.a as Vector3).lerp(out, k)
		at = at.lerp(Vector3(lerpf(out.x, d.to.x, minf(1.0, m * 1.5)), lerpf(out.y, d.to.y, m), lerpf(out.z, d.to.z, minf(1.0, m * 1.5))), m)
		if at.y < 0.0 and not d.wet:
			d.wet = true
			w._ring_at(at, w._its())
		l.position = at
		l.render_priority = w.LAYER_UNDER if at.y < 0.0 else w.LAYER_OFFER
		l.pixel_size = 0.0025 * lerpf(1.0, 0.5, m)
		l.modulate = Color(w._its(), w._alpha(smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.9, 1.0, u))))
		if u >= 1.0:
			if d.u:
				d.u.hole = false
				d.u.letters = -1
			l.queue_free()
			downs.remove_at(i)


# ---------------------------------------------------------------- their light

func gaze_press(amount: float, seconds: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	lift_to = 1.0 if amount < 0.3 and amount > 0.0 and amount < press - 0.001 else 0.0
	press_from = press
	press_to = amount
	press_t = 0.0
	press_for = maxf(seconds, 0.001)
	if seconds <= 0.0:
		press = amount
		press_t = press_for
		lift = lift_to
		w._now()


func gaze_word(at: Vector3, seconds: float) -> void:
	word_t = 0.0
	word_for = maxf(seconds, 0.001)
	word_at = Vector3(at.x, 0, at.z)
	word_left = 1.0
	if seconds <= 0.0:
		word_t = word_for
		w._now()


func gaze_down(seconds: float) -> void:
	var you := eye()
	down_at = word_at if word_t >= 0.0 else Vector3(you.x, 0, you.z)      # from where it is
	down_t = 0.0
	down_for = maxf(seconds, 0.001)
	if seconds <= 0.0:
		_light_down()


## It has gone, and it is on nobody up here.
func _light_down() -> void:
	down_t = -1.0
	word_t = -1.0
	press = 0.0
	press_to = 0.0
	press_t = press_for
	w.gaze("away", 0.0)
	w._nw_level = 0.0
	w._nw_to = 0.0


func _tick_light(dt: float) -> void:
	if press_t < press_for:
		press_t += dt
		press = lerpf(press_from, press_to, smoothstep(0.0, 1.0, clampf(press_t / press_for, 0.0, 1.0)))
	lift = move_toward(lift, lift_to, dt / minf(maxf(press_for, 0.05), 1.6))
	var on: bool = w._gaze_pinned > 0.0
	var dark := press * float(on) * (1.0 - lift)
	lid.visible = dark > 0.001
	if lid.visible:
		lid.position = eye()
		lid_mat.set_shader_parameter("amount", 0.86 * smoothstep(0.0, 0.5, dark))
		lid_mat.set_shader_parameter("low", lerpf(8.0, 2.7, dark))
	# on the word
	if word_t >= 0.0:
		word_t += dt
		var k := clampf(word_t / word_for, 0.0, 1.0)
		if down_t >= 0.0:
			word_left = move_toward(word_left, 0.0, dt / 1.2)
			if word_left <= 0.0:
				word_t = -1.0
		word_col.show_at(word_at, 1.25 * word_left, lerpf(w.HALL_H, 0.0, minf(1.0, k * k * 1.02)))
	else:
		word_col.off()
	# and down
	down_pipe.visible = down_t >= 0.0
	down_end.visible = down_t >= 0.0
	if down_t >= 0.0:
		down_t += dt
		var k := clampf(down_t / down_for, 0.0, 1.0)
		var deep := 17.0 * k * k * (1.5 - 0.5 * k)
		var light := smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.82, 1.0, k))
		down_pipe.position = down_at - Vector3(0, 0.03, 0)
		down_pipe_mat.set_shader_parameter("deep", maxf(deep, 0.01))
		down_pipe_mat.set_shader_parameter("amount", 1.2 * light)
		down_end.position = down_at - Vector3(0, deep + 0.04, 0)
		down_end_mat.set_shader_parameter("amount", 1.3 * light)
		if k >= 1.0:
			_light_down()


## How much of their light is still up here, while it goes down.
func light_left() -> float:
	return 1.0 if down_t < 0.0 else 1.0 - smoothstep(0.0, 0.3, down_t / down_for)


# ---------------------------------------------------------------- outside

func rows(yaw: float, seconds: float) -> void:
	rows_on = true
	rows_yaw = yaw
	rows_t = 0.0
	rows_for = maxf(seconds, 0.001)
	rows_look = 0.0
	rows_beam_on = false
	rows_beam_p = 0.0
	rows_flare_t = -1.0
	rows_edge_t = -1.0
	rows_mid_t = -1.0
	rows_done = false
	_rows_mark(0.0)
	if seconds <= 0.0:
		rows_t = rows_for
		w._now()


## Whether the light in that room is drawn with all the others: 0 no, 1 yes, and then it is one of them.
func _rows_mark(with_them: float) -> void:
	rows_lights.set_instance_custom_data(rows_one, Color(rows_comes, 5.0, with_them, 0.0))


func rows_seen() -> bool:
	return rows_on and rows_look >= 0.6


func rows_place() -> Vector3:
	return rows_root.to_global(rows_mid)


func rows_flare() -> void:
	if rows_on and not rows_done:
		rows_flare_t = 0.0


func rows_white(seconds: float) -> void:
	if rows_on and not rows_done:
		rows_edge_t = 0.0 if seconds > 0.0 else 1.0
		rows_edge_for = maxf(seconds, 0.001)
		if seconds <= 0.0:
			w._now()


func rows_middle(seconds: float) -> void:
	if not rows_on or rows_done:
		return
	rows_mid_t = 0.0
	rows_mid_for = maxf(seconds, 0.001)
	rows_mid_from = rows_node.position
	if rows_edge_t < 0.0:
		rows_edge_t = 1.0
	if seconds <= 0.0:
		rows_mid_t = 1.0
		w._now()


func _tick_rows(dt: float) -> void:
	rows_root.visible = rows_on and w._os_on
	if not rows_root.visible:
		return
	rows_t += dt
	var from := eye()
	rows_root.position = Vector3(from.x, 0, from.z)          # as far off as ever
	rows_root.rotation.y = rows_yaw
	var shown := clampf(rows_t / rows_for, 0.0, 1.0)
	for m: ShaderMaterial in [rows_mat, rows_light_mat]:
		m.set_shader_parameter("level", shown * 1.05)
	var off := ahead().angle_to(rows_place() - from)
	rows_look = rows_look + dt if off < deg_to_rad(25.0) and shown > 0.8 else 0.0

	# while it is still somebody
	var still := rows_beam_on or rows_edge_t >= 0.0
	var home := rows_mid + Vector3(-1.1, -1.0, 0.0)
	if not still:
		rows_node.position = home + Vector3(1.1 * sin(clock * 0.9) + 0.5 * sin(clock * 2.1), 0.5 * sin(clock * 1.4), 0)
	var light := smoothstep(0.7, 1.0, shown)
	var flare := 0.0
	if rows_flare_t >= 0.0:
		rows_flare_t += dt
		flare = smoothstep(0.0, 0.1, rows_flare_t) * (1.0 - smoothstep(0.55, 1.5, rows_flare_t))
		if rows_flare_t > 1.5:
			rows_flare_t = -1.0
	var edge := -1000.0
	var much := 0.0
	var big := ROWS_NEXT                   # you can find it, for as long as it is somebody
	var above: Color = w.COL_NEXT
	if rows_edge_t >= 0.0:
		rows_edge_t += dt
		var k := clampf(rows_edge_t / rows_edge_for, 0.0, 1.0)
		above = w.COL_INK
		if k < 1.0:
			edge = rows_node.global_position.y + lerpf(0.95, -0.95, k) * ROWS_NEXT
			much = smoothstep(0.0, 0.1, k)
	if rows_mid_t >= 0.0:
		rows_mid_t += dt
		var k := clampf(rows_mid_t / rows_mid_for, 0.0, 1.0)
		edge = -1000.0
		above = w.COL_INK
		rows_node.position = rows_mid_from.lerp(rows_mid, k)
		big = lerpf(ROWS_NEXT, 1.0, k)
		if k >= 1.0:
			# from here on nothing tells it from the ones next to it
			rows_mid_t = -1.0
			rows_done = true
			_rows_mark(1.0)
	rows_node.visible = not rows_done
	rows_node_mat.set_shader_parameter("above", above)
	rows_node_mat.set_shader_parameter("edge", edge)
	rows_node_mat.set_shader_parameter("much", much)
	rows_node_mat.set_shader_parameter("opacity", light * (lerpf(1.5, 2.2, (big - 1.0) / (ROWS_NEXT - 1.0)) + 1.2 * flare))
	rows_node_mat.set_shader_parameter("grow", big)
	rows_glow.visible = flare > 0.0
	rows_glow.position = rows_node.position
	rows_glow_mat.set_shader_parameter("opacity", 2.6 * flare)
	rows_beam_p = move_toward(rows_beam_p, float(rows_beam_on), dt / (0.12 if rows_beam_on else 0.3))
	rows_beam.visible = rows_beam_p > 0.0
	rows_beam_mat.set_shader_parameter("amount", 0.55 * rows_beam_p)
	rows_box.visible = rows_beam_p > 0.0
	rows_box_mat.set_shader_parameter("light", 0.75 * rows_beam_p)


# ---------------------------------------------------------------- the first minute, again

func first_lights(on: bool, rate: float) -> void:
	if not on:
		first_off()
		w._now()
		return
	first_off()
	first_on = true
	first_rate = maxf(rate, 0.1)
	first_mid = Vector3(roundf(eye().x), 0, roundf(eye().z))
	first_node.position = first_mid
	held = false
	if w._has_camera():
		w._leave_self()
		w.outside_end()
		first_mask = w.camera.cull_mask
		w.camera.cull_mask = w.OUTSIDE_LAYER
		first_view = w.camera.global_basis.get_rotation_quaternion()
	# one, where you are looking
	first_wait = 0.0
	_first_cast(0.0)
	w._now()


func first_off() -> void:
	if first_mask != 0 and is_instance_valid(w.camera):
		w.camera.cull_mask = first_mask
	first_mask = 0
	first_on = false
	last_t = -1.0
	first_seen.clear()
	first_born.clear()
	first_settled = 0
	first_acc = 0.0
	first_dup = 0
	first_clock = 0.0
	first_mm.visible_instance_count = 0


## A light where you look, on the walls of the room you woke up in. They are not drawn.
func _first_cast(spread_by: float) -> void:
	var fwd := ahead()
	var spread := (0.34 + first_dup * 0.12) * spread_by
	var y: float = w._yaw_of(fwd) + randf_range(-1.0, 1.0) * minf(PI, spread * 1.5)
	var p := clampf(asin(clampf(fwd.y, -1.0, 1.0)) + randf_range(-1.0, 1.0) * spread, -1.5, 1.5)
	var d := Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))
	var lo := Vector3(-5, 0, -5)
	var hi := Vector3(5, 6, 5)
	var o := (eye() - first_mid).clamp(lo + Vector3.ONE * 0.1, hi - Vector3.ONE * 0.1)
	var t := INF
	for a in 3:
		if absf(d[a]) > 1e-5:
			t = minf(t, ((hi[a] if d[a] > 0.0 else lo[a]) - o[a]) / d[a])
	var at := Vector3i((o + d * t).round().clamp(lo, hi))
	var n := first_seen.size()
	if first_seen.has(at) or n >= FIRST_MOST:
		first_dup += 1
		return
	first_dup = 0
	first_seen[at] = true
	first_born.append(first_clock)
	first_mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(at)))
	first_mm.set_instance_color(n, Color.WHITE)
	first_mm.set_instance_custom_data(n, Color(0, 0, 0, 0))
	first_mm.visible_instance_count = n + 1


func last_light(seconds: float) -> void:
	if not first_on:
		return
	last_t = 0.0
	last_for = maxf(seconds, 0.001)
	last_view = w.camera.global_basis if w._has_camera() else Basis.IDENTITY
	if seconds <= 0.0:
		last_t = last_for
		w._now()
		return
	while first_on and last_t >= 0.0 and last_t < last_for and is_inside_tree():
		await get_tree().process_frame


func _tick_first(dt: float) -> void:
	first_node.visible = first_on
	if not first_on:
		return
	var move := 0.0 if held else dt
	first_clock += move
	if w._has_camera() and not held and dt > 0.0:
		var view: Quaternion = w.camera.global_basis.get_rotation_quaternion()
		first_acc += first_view.angle_to(view) * first_rate
		first_view = view
		# if you never move, they come all the same. Slowly, and where you can see them
		first_wait += dt
		if first_clock > 0.9:
			first_acc += dt * 0.05 * 0.45 * first_rate
		if first_clock > 0.5:
			var guard := 0
			while first_acc >= 0.05 and guard < 12:
				guard += 1
				first_acc -= 0.05
				_first_cast(1.0)
		first_acc = minf(first_acc, 0.5)
	for i in range(first_settled, first_born.size()):
		var age := first_clock - first_born[i]
		first_mm.set_instance_custom_data(i, Color(minf(age, 4.0), 0, 0, 0))
		if age >= 4.0 and i == first_settled:
			first_settled += 1
	last_node.visible = last_t >= 0.0
	if last_t < 0.0:
		return
	last_t = last_t + move
	var u := clampf(last_t / last_for, 0.0, 1.0)
	if w._has_camera() and not held:
		last_view = last_view.slerp(w.camera.global_basis.orthonormalized(), 1.0 - exp(-dt * 7.0)) if dt > 0.0 and last_t < last_for + 60.0 else last_view
	# from the left, where next door always was. Too far, and back to the middle
	var from := Vector3(-5.2, -1.3, -4.6)
	var over := Vector3(1.35, 0.3, -4.6)
	var mid := Vector3(0, 0, -4.6)
	var at: Vector3 = w._too_far(from, over, mid, u)
	if u >= 1.0 and not held:
		at += Vector3(0.03 * sin(first_clock * 1.7), 0.03 * sin(first_clock * 2.3), 0)
	last_node.position = eye() + last_view * at - first_mid
	last_mat.set_shader_parameter("opacity", smoothstep(0.0, 0.06, u) * (1.0 if held else 1.0 + 0.12 * sin(first_clock * 2.1)) * 1.25)
