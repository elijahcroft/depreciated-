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
uniform vec3 above : source_color = vec3(1.0);
uniform float edge = 1000.0;        // a height in the world: over it, it is that other colour
uniform float open = 0.0;           // 1: it is not in the hall, and no wall is between you
uniform float foot = 0.0;           // how much of it is hidden from below
uniform float ground = 0.0;         // 1: it stands behind the edge of a floor, and no light of it hangs below that
uniform float thick = 46.0;         // metres
uniform float haze = 1.0;           // the soft light round it
uniform float crisp = 0.0;          // close to you, what is soft would be nothing but fog
uniform float solid = 0.0;          // 1: nothing behind it is seen through the middle of it, only through its soft edge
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
	float big = size * max(1.0, far / thick);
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
	if (open < 0.5 && at.z < -69.0 && CAMERA_POSITION_WORLD.z > -69.0) {
		vec3 ray = at - CAMERA_POSITION_WORLD;
		vec3 wall = CAMERA_POSITION_WORLD + ray * ((-69.0 - CAMERA_POSITION_WORLD.z) / min(ray.z, -0.001));
		if (abs(wall.x) > hole.x || wall.y > hole.y) discard;
	}
	float tall = 1.9 * (1.0 - 0.25 * abs(toward));
	float h = (q.y - 0.1) / tall;                  // 0 at its foot, 1 at the top of it
	float k = clamp(h, 0.0, 1.0);
	float mid = aside * pow(k, 1.6) + (0.035 * sin(clock * 2.1 - k * 3.4) + 0.02 * sin(clock * 3.7 - k * 5.0)) * k * (1.0 - 0.6 * solid);
	float x = q.x - mid;
	// narrow below, widest at two thirds, and something round over that
	float wide = mix(0.3, 1.0, smoothstep(0.0, 0.66, k));
	wide *= sqrt(max(0.0, 1.0 - pow(max(0.0, (h - 0.57) / 0.29), 2.0)));
	wide *= 0.24 * breath * (1.0 + 0.7 * toward * k);
	float d = abs(x) / max(wide, 0.004);
	float body = exp(-pow(d, 2.0 + crisp) * 1.05) * smoothstep(-0.01 + 0.01 * ground, mix(0.24, 0.11, ground), h) * smoothstep(0.9, 0.74, h);
	float over = length(vec2(x, (h - 0.885) * tall) / (vec2(0.14, 0.175) * breath * (1.0 + 0.5 * toward)));
	body = 1.0 - (1.0 - body) * (1.0 - exp(-pow(over, 2.4 + 1.6 * crisp) * 0.85));
	// what is left of it for a moment where it has just been has no shape any more
	body = mix(body, exp(-pow(x / 0.24, 2.0)) * smoothstep(0.0, 0.45, h) * smoothstep(1.0, 0.5, h), late);
	float up = smoothstep(0.15, 0.5, k);           // over its foot the floor is bright: less of it there
	float core = solid * smoothstep(mix(0.38, mix(0.2, 0.42, ground), up), mix(0.9, mix(0.72, 0.9, ground), up), body) * min(amount * 1.3, 1.0) * mix(1.0, smoothstep(0.366, 0.49, k), foot) * mix(1.0, smoothstep(0.12, 0.42, k), ground);
	float inner = noise(vec2(x * 3.0 + 3.0, q.y * 3.2 - clock * 1.5));
	body *= 0.8 + 0.22 * inner + 0.16 * smoothstep(0.45, 0.8, k) + 0.25 * toward * k;
	vec2 off = vec2(x, (h - clamp(h, 0.1, 0.9)) * tall);
	float round_it = 0.2 * exp(-dot(off, off) * 5.0) * smoothstep(-0.1, 0.35, h + 0.05) + 0.05 * exp(-dot(off, off) * 1.3);
	round_it *= haze * (1.0 - smoothstep(1.0, 1.55, length(off)));
	round_it *= mix(1.0, smoothstep(-0.12, 0.12, h), step(0.5, open));
	round_it *= mix(1.0, smoothstep(0.0, 0.4 + 0.9 * abs(x), at.y) * smoothstep(-68.95, -67.6, at.z), ground);
	vec3 c = light_of(color);
	float line = 0.0;
	if (edge < 900.0) {
		c = mix(c, light_of(above), smoothstep(edge - 0.02, edge + 0.02, at.y));
		line = 0.75 * exp(-pow((at.y - edge) / 0.018, 2.0)) * smoothstep(0.02, 0.3, body + round_it);
	}
	body *= 1.0 - foot * (1.0 - smoothstep(0.349, 0.517, k));
	ALBEDO = show(c * (body + round_it + line) * amount * smoothstep(0.25, 0.6, distance(at, CAMERA_POSITION_WORLD)));
	ALPHA = max(hides(ALBEDO), core);
	ALBEDO += ALPHA * DARK;
}
"

# What it lights: seven metres of floor, and the lines on it.
const TALL_FLOOR_SHADER := HEAD + "
uniform vec3 where = vec3(0.0);
uniform float amount = 0.0;
uniform float flood = 0.0;          // for a second the whole square is that colour
uniform float edge = -107.0;
uniform vec2 hole = vec2(2.0, 4.0);
uniform float beside = 1.0;         // on the floor of its own room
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
	float ground = max(box(p, vec4(-11.0, -69.0, 11.0, -47.0)), beside * box(p, vec4(-20.5, -68.0, -12.5, -60.0)));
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
uniform float shown = 1.0;
varying float light;
void vertex() {
	light = shown * COLOR.r * INSTANCE_CUSTOM.b * smoothstep(INSTANCE_CUSTOM.r, INSTANCE_CUSTOM.r + 0.2, level) * (1.0 - smoothstep(INSTANCE_CUSTOM.g, INSTANCE_CUSTOM.g + 0.12, gone));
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
uniform float shown = 1.0;
varying float light;
varying vec2 q;
void vertex() {
	vec3 mid = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float far = max(length(mid), 0.1);
	float pixel = 2.0 * far / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float big = max(size, least * pixel);
	light = INSTANCE_CUSTOM.b * smoothstep(INSTANCE_CUSTOM.r + 0.06, INSTANCE_CUSTOM.r + 0.2, level) * (1.0 - smoothstep(INSTANCE_CUSTOM.g + 0.04, INSTANCE_CUSTOM.g + 0.12, gone));
	light *= shown * power * mix(1.6, 0.7, smoothstep(20.0, 190.0, far));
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

# Everything between you and here is out of the way: only dark, and what is in front of it.
const COVER_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;
void fragment() {
	ALBEDO = color;
	ALPHA = amount;
}
"

# A soft dark patch behind the big word, once it lies on a floor that is lit.
const PATCH_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled, depth_draw_never, cull_disabled, depth_test_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	ALBEDO = color;
	ALPHA = amount * (1.0 - smoothstep(0.3, 1.0, q.x)) * (1.0 - smoothstep(0.2, 1.0, q.y));
}
"

# The letters of the big word. r: how much of a pixel the letter covers. g: how deep inside its stroke that is,
# 0 at the edge and 1 in the middle, whether the stroke is a thick one or a thin one.
const THIN_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled, depth_draw_never, cull_disabled, depth_test_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
uniform sampler2D letter : filter_linear_mipmap, repeat_disable;
uniform float width = 1.0;
uniform float amount = 0.0;
void fragment() {
	vec2 at = texture(letter, UV).rg;
	float from = 1.0 - width;
	float inside = clamp((at.g - from) / max(fwidth(at.g), 0.02) + 0.5, 0.0, 1.0);
	ALBEDO = color;
	// as it stands it is as soft as the label it takes the place of
	float whole = textureLod(letter, UV, mix(0.4, 1.0, smoothstep(0.85, 1.0, width))).r;
	ALPHA = amount * whole * mix(inside, 1.0, smoothstep(0.88, 1.0, width));
}
"

# Yellow light coming up the road: a soft front, and what trails behind it.
const WAY_GLOW_SHADER := HEAD + "
uniform float front = 0.0;
uniform float amount = 0.0;
uniform float edge = -107.0;
uniform vec2 hole = vec2(2.0, 4.0);
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float behind = at.z - front;                 // the front goes toward the edge
	float light = behind < 0.0 ? exp(-behind * behind * 0.55) : exp(-behind * 0.16);
	bool out_there = at.z < -69.0;
	float wide = out_there ? 1.9 : 3.4;
	light *= exp(-pow(at.x / wide, 2.0)) * smoothstep(edge - 1.0, edge + 1.5, at.z);
	if (out_there != (CAMERA_POSITION_WORLD.z < -69.0)) {
		vec3 ray = at - CAMERA_POSITION_WORLD;
		float x = CAMERA_POSITION_WORLD.x + ray.x * ((-69.0 - CAMERA_POSITION_WORLD.z) / (abs(ray.z) < 0.001 ? 0.001 : ray.z));
		light *= step(abs(x), hole.x);
	}
	light *= out_there ? 1.0 : step(abs(at.x), 11.0);
	// the lines of the road take more of it than the ground between them
	vec2 g = vec2(abs(abs(at.x) - 2.0), abs(fract((at.z + 69.0) * 0.5 + 0.5) - 0.5) * 2.0);
	vec2 s = fwidth(at.xz) + 0.002;
	vec2 l = (1.0 - smoothstep(s * 0.6, s * 1.8, g)) * clamp(0.02 / s, 0.25, 1.0);
	light *= 0.5 + 1.6 * max(l.x, l.y * step(abs(at.x), 2.0)) * float(out_there);
	ALBEDO = show(light_of(color) * light * amount);" + TAIL

# What next door lights of its own floor, when its room stands in front of you out there.
const NEAR_FLOOR_SHADER := HEAD + "
uniform vec3 above : source_color = vec3(1.0);
uniform float amount = 0.0;
uniform float white = 0.0;
varying vec2 at;
void vertex() {
	at = VERTEX.xz;
}
void fragment() {
	float d = length(at - vec2(0.0, 3.2));
	float light = 0.42 * exp(-d * d * 0.32) + 0.16 * exp(-d * d * 0.06);
	vec2 e = vec2(4.0) - abs(at);
	light *= smoothstep(0.0, 0.5, min(e.x, e.y + 0.45));
	vec2 g = abs(fract(at + 0.5) - 0.5);
	vec2 s = fwidth(at) + 0.002;
	vec2 l = (1.0 - smoothstep(s * 0.5, s * 1.5, g)) * clamp(0.014 / s, 0.15, 1.0);
	light *= 1.0 + 2.2 * max(l.x, l.y);
	ALBEDO = show(mix(light_of(color), light_of(above), white) * light * amount);" + TAIL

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
const STAND_FULL := 3.4                      # from further off than this it is drawn larger
const STAND_MOST := 1.75
const WALL_FREE := 0.45                      # its middle is so far in front of a wall, at least
const WORD_ASIDE := 0.35                     # you look this far past the way out, and the word comes up where you look (20 degrees)
const THIN_FINE := 2                         # the letters that get thinner are measured this much finer
const LEAN := 0.2                            # metres its head is ahead of its foot when it hurries: 6 degrees
const ONLY_ROOMS := 0.04                     # so much is left of the rooms round the hall while next door is with you
const HERE := 2.1                            # how far off it stops when it has come back to you
const WALL_STAND := -12.95                   # on its own floor, which ends at -12.5, and no nearer
const WALL_LOOKS := 1.53                     # so much nearer it looks: as large as if it stood right at the wall
const WALL_TOP := 0.58                       # and never so large that its head is out of the picture
const LINE_FONT := 48                        # the lines round it
const BACK_FAR := 60.0                       # how far behind you the two rooms are
const BACK_TALL := 6.2                       # and next door in it, so that you know who it is
const BACK_BIG := 5.0                        # and how much larger than they were
const NEAR_WALL := 2.05                      # outside: the wall it stands behind
const NEAR_AT := 2.35                        # and how far off it stands
const NEAR_YELLOW := Color("#ffe887")         # as bright as it can be, and still no other colour
const NEAR_MID := Vector3(0, 2.5, -6.05)     # the exact middle of that room
const AWAY_ACROSS := 40                      # so many of them, in the end
const AWAY_UP := 14
const AWAY_REACH: Array[Vector2i] = [Vector2i(2, 2), Vector2i(4, 4), Vector2i(5, 5), Vector2i(4, 4)]      # how far apart those can be that meet, four times
const LAST_SIZE := 40.0                      # hud.gd's WORD_SIZE: as large as the first "I am." was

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
var tall_clock := 0.0                      # its own: it stops when it goes still
var tall_still := 0.0
var tall_big := 1.0
var tall_hold := 0.0                       # your square is yellow for as long as it stands with you
var tall_near := false                     # it has come back to you
var tall_only := 0.0                       # the lights, rooms and signs round the hall have made way for it, and stay away
var stand_off := 0.0                       # at the wall: how far off it looks
var tall_rise := 0.0                       # how high the small light was that got up
var tall_step := 0.0                       # which step it is in
var tall_speed := 0.0
var stand_v := 0.0
var stand_solid := 0.0
var stand_marks := true
var words_beside := false
var near_where := Vector3.ZERO
var near_size := 1.0
var word_way := Vector3.ZERO           # zero: the word is on the way out
var thin_glyphs := {}                  # letter -> [texture, where its picture lies round the letter's middle], in pixels of OFFER_FONT
var thin_jobs := []
var thin_shader: Shader
var word_patch: MeshInstance3D
var word_patch_mat: ShaderMaterial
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
var last_now := ""                         # "", "mid" the old way, "left", "wait", "come", "stay", "word"
var last_yaw := 0.0
var last_pitch := 0.0
var last_way := Vector3.FORWARD            # from your eye to it, once it has a place
var last_from := Vector3.FORWARD
var last_leash := false                    # it came to you, and stays with you
var last_word_t := -1.0
var last_word_for := 0.5
var last_label: Label3D
var last_dim := {}                         # lights that would lie on the word, and how much of each is hidden
var last_alone_at := Vector3.ZERO

# the lines round it
var round_lines: Array[Dictionary] = []
var round_t := 0.0
var round_go := -1.0
var round_for := 8.0

# yellow light coming up the road
var glows: Array[float] = []
var glow_for: Array[float] = []
var glow_from: Array[float] = []
var glow_nodes: Array[MeshInstance3D] = []
var glow_mats: Array[ShaderMaterial] = []
var way_blocked := false

# two rooms, a long way behind you
var back_on := false
var back_p := 0.0
var back_rate := 1.0
var back_root: Node3D
var back_cover: MeshInstance3D
var back_cover_mat: ShaderMaterial
var back_mats: Array[ShaderMaterial] = []  # yours, next door's
var back_fig: MeshInstance3D
var back_fig_mat: ShaderMaterial
var back_beam: MeshInstance3D
var back_beam_mat: ShaderMaterial
var back_got := -1.0                       # seconds since the light has got to it

# outside: its room, as close as it was at the wall
var near_on := false
var near_t := 0.0
var near_for := 2.0
var near_look := 0.0
var near_root: Node3D
var near_fig: MeshInstance3D
var near_fig_mat: ShaderMaterial
var near_floor: MeshInstance3D
var near_floor_mat: ShaderMaterial
var near_glow: MeshInstance3D
var near_glow_mat: ShaderMaterial
var near_box: MeshInstance3D
var near_box_mat: ShaderMaterial
var near_col: Object
var near_mm: MultiMesh
var near_lights: MultiMesh
var near_mat: ShaderMaterial
var near_light_mat: ShaderMaterial
var near_spots := PackedVector3Array()
var near_comes := PackedFloat32Array()
var near_shows := PackedFloat32Array()     # how much of its light you see at first. 0: next door stands before it
var near_slots := PackedVector3Array()     # where they are in the end: to the side, up, how far
var near_goes := PackedInt32Array()        # which of them each one goes to first
var near_one := 0
var near_up := 0.0                         # how bright it is: 1 as it can be
var near_up_to := 0.0
var near_up_rate := 1.0
var near_edge_t := -1.0
var near_edge_for := 4.0
var near_mid_t := -1.0
var near_mid_for := 2.0
var near_done := false                     # it is one of the others
var near_beam := 1.0
var near_beam_to := 1.0
var away_t := -1.0
var away_for := 7.0
var away_over := false
var away_off := Vector3.ZERO
var away_from := PackedVector3Array()
var away_side := PackedFloat32Array()      # how far each row slides
var away_groups: Array = []                # for each round: [who, from which slots, to which slots, when]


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
	_build_ends()
	_build_near()
	_build_warm()


## A browser stops for a moment the first time it draws something new, and here that would be on
## a cut. So everything new is drawn once at the very beginning, a long way under the world.
func _build_warm() -> void:
	warm = Node3D.new()
	warm.position = Vector3(0, -900, 0)
	add_child(warm)
	var one := _quad(Vector2.ONE)
	var shaders: Array[Shader] = [solid_mat.shader, lid_mat.shader, back_cover_mat.shader, word_patch_mat.shader, thin_shader]
	for key: String in ["marks", "wall_line", "tall", "tall_floor", "door_floor", "door_air", "wall_spill", "two", "sheet", "creep", "sink", "sink_end", "way_glow", "near_floor", "far_beam", "far_room", "glow_big", "glow", "glow_over", "kit_spill", "puddle", "gaze_wall", "gaze_floor_free"]:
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
		m.render_priority = w.LAYER_LIGHT + int(i == 0)      # itself: over every line there is, and under every word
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
	# close to it the air in the opening would be all you see, and then gone from one step to the next
	door_air_mat.set_shader_parameter("amount", door_light * smoothstep(0.5, 6.0, eye().z - w.HALL_Z0))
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


## The word at the very end, the road, and the two rooms behind you.
func _build_ends() -> void:
	last_label = w._make_text(w._serif, w.OFFER_FONT, 0.004, Color(w.COL_NEXT, 0.0), w.LAYER_OFFER)
	last_label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	last_label.no_depth_test = true
	last_label.visible = false
	first_node.add_child(last_label)
	last_label.layers = w.OUTSIDE_LAYER
	first_mat.set_shader_parameter("doorway", 0.0)        # so that one of them can be dark

	thin_shader = Shader.new()
	thin_shader.code = THIN_SHADER
	word_patch_mat = ShaderMaterial.new()
	word_patch_mat.shader = Shader.new()
	word_patch_mat.shader.code = PATCH_SHADER
	word_patch_mat.set_shader_parameter("color", w._stored(w.COL_VOID))
	word_patch_mat.render_priority = w.LAYER_OFFER - 1
	word_patch = w._mesh_node(_quad(Vector2(2.5, 1.3)), word_patch_mat, self)
	word_patch.visible = false

	for i in 2:
		var m: ShaderMaterial = w._material("way_glow", WAY_GLOW_SHADER, w.COL_NEXT)
		var node: MeshInstance3D = w._mesh_node(_plane(Vector2(20, 156)), m, self)
		node.position = Vector3(0, 0.0076, -125.0)
		node.sorting_offset = 510.0             # out there it lies on what is black
		node.visible = false
		glow_mats.append(m)
		glow_nodes.append(node)
		glows.append(-1.0)
		glow_for.append(1.0)
		glow_from.append(0.0)

	back_root = Node3D.new()
	add_child(back_root)
	back_cover_mat = ShaderMaterial.new()
	back_cover_mat.shader = Shader.new()
	back_cover_mat.shader.code = COVER_SHADER
	back_cover_mat.set_shader_parameter("color", w._stored(w.COL_VOID))
	back_cover_mat.render_priority = 7
	back_cover = w._mesh_node(_quad(Vector2(400, 80)), back_cover_mat, self)
	back_cover.position = Vector3(0, 40.0, w.HALL_Z0 - 0.3)
	var s := []
	w._box_segs(s, Vector3(-4, 0, -4), Vector3(4, 5, 4))
	for k: float in [-2.0, 0.0, 2.0]:
		s.append([Vector3(k, 0, -4), Vector3(k, 0, 4), 0.3])
		s.append([Vector3(-4, 0, k), Vector3(4, 0, k), 0.3])
	var box: ArrayMesh = w._line_mesh(s, false)
	for side: float in [1.0, -1.0]:
		var m: ShaderMaterial = w._material("far_room", w.FAR_ROOM_SHADER, w.COL_WIRE if side > 0.0 else w.COL_COLD)
		m.set_shader_parameter("level", 1.0)
		m.set_shader_parameter("reach", 600.0)
		m.render_priority = 8
		var node: MeshInstance3D = w._mesh_node(box, m, back_root)
		node.scale = Vector3.ONE * BACK_BIG
		node.position = Vector3(side * 4.4 * BACK_BIG, 0, 2.0 * BACK_BIG)
		back_mats.append(m)
	back_beam_mat = w._material("far_beam", FAR_BEAM_SHADER, w.COL_COLD)
	back_beam_mat.render_priority = 8
	var tall := QuadMesh.new()
	tall.size = Vector2(2.4 * BACK_TALL, 70)
	tall.center_offset = Vector3(0, 35, 0)
	back_beam = w._mesh_node(tall, back_beam_mat, back_root)
	back_beam.position = Vector3(-4.4 * BACK_BIG, 0, 0)
	back_fig_mat = w._material("tall", TALL_SHADER, w.COL_NEXT)
	back_fig_mat.render_priority = 9
	back_fig_mat.set_shader_parameter("solid", 1.0)
	back_fig = _figure(back_fig_mat, self)
	back_fig_mat.set_shader_parameter("size", BACK_TALL)


## The same figure, by itself, anywhere.
func _figure(m: ShaderMaterial, parent: Node) -> MeshInstance3D:
	var node: MeshInstance3D = w._mesh_node(tall_nodes[0].mesh, m, parent)
	node.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 100, 800))
	m.set_shader_parameter("open", 1.0)
	m.set_shader_parameter("thick", 100000.0)
	node.visible = false
	return node


func _build_near() -> void:
	near_root = Node3D.new()
	add_child(near_root)
	# rooms in rows behind each other, and no two rows alike, so that you see lights between them
	var all := []
	var behind: Array[float] = [0.0, 4.5, 1.9, -2.6, 3.7, -1.2, 4.9, 0.7]
	for k in 8:
		for i in range(-9, 10):
			for j in 7:
				var at := NEAR_MID + Vector3(9.0 * i + behind[k], 6.2 * j, -9.4 * k)
				if absf(rad_to_deg(atan2(at.x, -at.z))) < 84.0:
					all.append([at.length() - 100.0 * float(k == 0 and i == 0 and j == 0), at])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	all.resize(AWAY_ACROSS * AWAY_UP)
	near_mm = MultiMesh.new()
	near_lights = MultiMesh.new()
	for mm: MultiMesh in [near_mm, near_lights]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = rooms_mm.mesh if mm == near_mm else rooms_lights.mesh
		mm.instance_count = all.size()
		for i in all.size():
			mm.set_instance_color(i, Color.WHITE)
	near_one = 0
	for i in all.size():
		var at: Vector3 = all[i][1]
		near_spots.append(at)
		near_comes.append(0.0 if i == 0 else 0.75 * absi(hash(Vector2i(i, 77))) / 4294967295.0)
		# in front of these stands next door
		var x := at.x / -at.z
		var y := (at.y - 1.6) / -at.z
		near_shows.append(0.0 if absf(x) < 0.21 and y < 0.2 else 1.0 - smoothstep(20.0, 42.0, at.length()))
	near_mat = w._material("more_rooms", ROOMS_SHADER, w.COL_WIRE)
	near_mat.set_shader_parameter("reach", 46.0)
	near_light_mat = w._material("more_room_lights", ROOM_LIGHT_SHADER, w.COL_INK)
	for m: ShaderMaterial in [near_mat, near_light_mat]:
		m.render_priority = w.LAYER_FLOOR
	w._multi_node(near_mm, near_mat, near_root)
	w._multi_node(near_lights, near_light_mat, near_root)
	near_box_mat = w._material("far_room", w.FAR_ROOM_SHADER, w.COL_COLD)
	near_box_mat.set_shader_parameter("level", 1.0)
	near_box_mat.set_shader_parameter("reach", 400.0)
	near_box = w._mesh_node(rooms_mm.mesh, near_box_mat, near_root)
	near_box.position = NEAR_MID
	near_floor_mat = w._material("near_floor", NEAR_FLOOR_SHADER, w.COL_NEXT)
	near_floor_mat.set_shader_parameter("above", w.COL_INK)
	near_floor = w._mesh_node(_plane(Vector2(8, 9)), near_floor_mat, near_root)
	near_floor.position = Vector3(0, 0.0, NEAR_MID.z)
	near_glow_mat = w._material("glow", w.GLOW_SHADER, w.COL_NEXT)
	near_glow_mat.set_shader_parameter("core", 0.0)
	near_glow_mat.render_priority = w.LAYER_REMAIN
	near_glow = w._mesh_node(_quad(Vector2(9, 9)), near_glow_mat, near_root)
	near_glow.position = Vector3(0, 1.25, -NEAR_AT)
	near_fig_mat = w._material("tall", TALL_SHADER, w.COL_NEXT)
	near_fig_mat.render_priority = w.LAYER_LIGHT + 1
	near_fig_mat.set_shader_parameter("solid", 1.0)
	near_fig = _figure(near_fig_mat, self)
	near_fig.layers = w.OUTSIDE_LAYER
	near_col = w._make_column(1.15, 5.0)
	near_col.shaft.layers = w.OUTSIDE_LAYER
	near_col.disc.layers = w.OUTSIDE_LAYER
	_only_outside(near_root)
	_build_away()


## Where all of them are in the end: hundreds of directions, none of them the middle, and for each
## room the one that is nearest to where it would be if it only went away.
func _build_away() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 380
	var wide := deg_to_rad(82.0)
	for c in AWAY_ACROSS:
		for r in AWAY_UP:
			var az := lerpf(-wide, wide, (c + 0.5 + 0.5 * float(r % 2) - 0.25 + rng.randf_range(-0.3, 0.3)) / AWAY_ACROSS)
			var up := (r + 0.5 + rng.randf_range(-0.33, 0.33)) / AWAY_UP
			near_slots.append(Vector3(az, deg_to_rad(lerpf(-1.0, 47.0, pow(up, 1.12))), log(rng.randf_range(80.0, 165.0))))
	var order := range(near_spots.size())
	var gone := PackedVector3Array()
	for at in near_spots:
		var far := at + Vector3(0, 0, -34.0)
		gone.append(Vector3(atan2(far.x, -far.z), atan2(far.y - 1.6, Vector2(far.x, far.z).length()), 0))
	order.sort_custom(func(a: int, b: int) -> bool: return gone[a].x < gone[b].x)
	near_goes.resize(near_spots.size())
	for c in AWAY_ACROSS:
		var column := order.slice(c * AWAY_UP, (c + 1) * AWAY_UP)
		column.sort_custom(func(a: int, b: int) -> bool: return gone[a].y < gone[b].y)
		for r in AWAY_UP:
			near_goes[column[r]] = c * AWAY_UP + r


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
	tall_hold = 0.0
	tall_near = false
	tall_only = 0.0
	tall_still = 0.0
	tall_big = 1.0
	words_beside = false
	lines_off()
	for i in glows.size():
		glows[i] = -1.0
	way_blocked = false
	back_off()
	near_off()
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
	_tick_lines(dt)
	_tick_glows(dt)
	_tick_back(dt)
	_tick_near(dt)
	_thin_work(2000)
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
	return tall_at + Vector3(tall_lean.x, 1.75, tall_lean.y) * Vector3(1.0, tall_big, 1.0)


## One step too far, over the edge. Then all the way back, to you.
func tall_return(seconds: float) -> void:
	if tall_now == "" or _stands():
		return
	tall_you = eye() * Vector3(1, 0, 1)
	tall_near = true
	var mine := _tall_go("return", seconds)
	tall_over = _in_view(_edge().z - TALL_STEP - 0.6)
	tall_b = _with_you(HERE)
	if seconds <= 0.0:
		tall_hold = 1.0
		tall_only = 1.0
		tall_calm = 0.2
		_tall_there("here")
		return
	await _tall_wait("return", mine)


## In front of you, on the way out: where the big word is, and behind it. And in front of the wall.
func _with_you(off: float) -> Vector3:
	return tall_you + _word_ahead(tall_you) * off * wall_near(tall_you)


## 1, or less if there is a wall where next door would stand: so much nearer to you it stands, and so much smaller
## it is, and the word with it. In the picture that is all the same.
func wall_near(from: Vector3) -> float:
	var way := _word_ahead(from)
	var room := 100.0
	if absf(way.x) > 0.01:
		room = minf(room, (11.0 * signf(way.x) - from.x) / way.x - WALL_FREE / absf(way.x))
	if absf(way.z) > 0.01:
		room = minf(room, ((w.HALL_Z0 if way.z < 0.0 else -47.0) - from.z) / way.z - WALL_FREE / absf(way.z))
	return clampf(room / HERE, 0.35, 1.0)


## Where the word of word_rise() comes up. The way out, or, for somebody who looks somewhere else, the middle
## of what they see.
func word_place(before_you: bool) -> void:
	word_way = Vector3.ZERO
	if before_you and w._has_camera():
		var look := -w.camera.global_basis.z as Vector3
		look.y = 0.0
		if look.length() > 0.05 and look.angle_to(_way_ahead(eye())) > WORD_ASIDE:
			word_way = look.normalized()


func _word_ahead(from: Vector3) -> Vector3:
	return word_way if word_way != Vector3.ZERO else _way_ahead(from)


## Out there it is where you see it through the way out, and only in here does it go to where it goes.
func _through(p: Vector3) -> Vector3:
	return Vector3(lerpf(_in_view(p.z).x, p.x, smoothstep(-68.5, -63.5, p.z)), p.y, p.z)


## The way from far off to a place beside you, without going through you: straight to where it would touch the
## circle it stands on, and then round. part: 0 far off, 1 there.
func _round_you(far: Vector3, near: Vector3, part: float) -> Vector3:
	var a := far - tall_you
	var b := near - tall_you
	a.y = 0.0
	b.y = 0.0
	var turn := a.signed_angle_to(b, Vector3.UP)
	var r := b.length()
	var straight := acos(clampf(r / maxf(a.length(), r), 0.0, 1.0))
	if absf(turn) <= straight or r < 0.1:
		return _through(far.lerp(near, part))
	var touch := tall_you + a.normalized().rotated(Vector3.UP, signf(turn) * straight) * r
	var first := far.distance_to(touch)
	var second := (absf(turn) - straight) * r
	var gone := part * (first + second)
	if gone < first:
		return _through(far.lerp(touch, gone / first))
	return tall_you + a.normalized().rotated(Vector3.UP, signf(turn) * (straight + (gone - first) / r)) * r


func _way_ahead(from: Vector3) -> Vector3:
	var out := Vector3(-from.x, 0, -69.0 - from.z)
	return out.normalized() if out.length() > 0.5 else Vector3.FORWARD


## How far the big word has made room for it: it sinks, smaller, until all of next door can be seen over it.
func word_low() -> float:
	if not tall_near:
		return 0.0
	return 1.0 - smoothstep(4.5, 15.0, w._flat_distance(tall_at, eye()))


## Next door's light gets up, inside its own room, and comes to the wall.
func next_stands(on: bool, seconds: float) -> void:
	if on:
		if tall_now == "up":
			await _tall_wait("up", token)
			return
		if tall_now != "" and tall_now != "down" or not w._next_on and not w._trade_on:
			return
		if tall_now == "":
			stand_solid = solid_to
			stand_marks = marks_on
		solid_to = 0.0
		solid_rate = 2.0 / maxf(seconds, 0.002)
		marks_on = false
		marks_rate = solid_rate
		tall_you = eye() * Vector3(1, 0, 1)
		var from: Vector3 = w._next_light.position
		var again := tall_now == "down"
		if not again:
			tall_p = Vector3(minf(from.x, WALL_STAND), 0, from.z)
			tall_at = tall_p
			tall_rise = from.y
			tall_light = 0.0
			tall_lean = Vector2.ZERO
			tall_lean_v = Vector2.ZERO
			for i in tall_late.size():
				tall_late[i] = tall_p
		tall_still = 0.0
		stand_v = 0.0
		var mine := _tall_go("up", seconds)
		tall_b = _at_wall()
		if seconds <= 0.0:
			solid = 0.0
			marks_p = 0.0
			_tall_there("wall")
			return
		await _tall_wait("up", mine)
		return
	if not _stands():
		return
	solid_to = stand_solid
	marks_on = stand_marks
	marks_rate = 1.0 / maxf(seconds, 0.001)
	solid_rate = marks_rate
	w._next_light.position = Vector3(tall_at.x, 1.2, tall_at.z)
	var mine := _tall_go("down", seconds)
	if seconds <= 0.0:
		solid = solid_to
		marks_p = float(marks_on)
		_tall_away()
		w._now()
		return
	await _tall_wait("down", mine)


func _stands() -> bool:
	return tall_now in ["up", "wall", "down"]


## Opposite you, as close as the wall lets it.
func _at_wall() -> Vector3:
	return Vector3(WALL_STAND, 0, clampf(eye().z, -67.1, -60.9))


## How much of the small light in there is the figure now.
func stands_light() -> float:
	var u := clampf(tall_t / tall_for, 0.0, 1.0)
	match tall_now:
		"up":
			return smoothstep(0.0, 0.22, u)
		"wall":
			return 1.0
		"down":
			return 1.0 - smoothstep(0.55, 1.0, u)
	return 0.0


## It is where it was going, in this frame.
func _tall_there(now := "stand") -> void:
	tall_p = tall_b
	tall_at = tall_b
	tall_light = 1.0
	for i in tall_late.size():
		tall_late[i] = tall_b
	tall_now = now
	w._now()


func _tall_away() -> void:
	tall_now = ""
	tall_light = 0.0
	tall_flood = 0.0
	tall_hold = 0.0
	tall_near = false
	tall_still = 0.0
	tall_big = 1.0


## Above its head, or beside it if that is not on the screen any more. Never on it.
func by_head(foot: Vector3, size: float, beside := false) -> Vector3:
	var over: Vector3 = w._clear_over(foot + Vector3(0, 1.95 * size, 0))
	if not w._has_camera():
		return over
	var far: float = maxf(w._flat_distance(eye(), foot), 0.3)
	var up := rad_to_deg(atan2(over.y - eye().y, far))
	words_beside = beside or up > (26.0 if words_beside else 30.0)
	if not words_beside:
		return over
	var right: Vector3 = w.camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var side := -1.0 if right.dot(foot - eye()) > 0.15 * far else 1.0
	return foot + Vector3(0, 1.62 * size, 0) + right * side * (0.36 * size + 0.3 * far)


func _tick_tall(dt: float) -> void:
	var there := tall_now != ""
	for i in tall_nodes.size():
		tall_nodes[i].visible = there
	tall_floor.visible = there
	if not there:
		return
	tall_t += dt
	tall_clock += dt * (1.0 - tall_still)
	var u := clampf(tall_t / tall_for, 0.0, 1.0)
	var you := eye()
	you.y = 0.0
	var was := tall_p
	var calm := 1.0
	var size := 1.0
	var fade := 1.0
	var high := 0.0
	var foot := 0.0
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
			var far := tall_a.distance_to(tall_b)
			if far / tall_for > 1.4:
				tall_p = w._too_far(tall_a, tall_over, tall_b, u)
			else:
				# a walk, one step after the other. It is in no hurry to go
				var steps := clampf(roundf(far / 0.62), 1.0, maxf(1.0, tall_for * 1.7))
				var x := u * steps
				tall_p = tall_a.lerp(tall_b, minf(1.0, (floorf(x) + smoothstep(0.0, 1.0, fposmod(x, 1.0) / 0.78)) / steps))
				calm = 0.35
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
		"return":
			# over the edge, a stop, and then it hurries, all the way
			if u < 0.28:
				tall_p = tall_a.lerp(tall_over, 1.0 - pow(1.0 - u / 0.28, 1.8))
			elif u < 0.4:
				tall_p = tall_over
				calm = 0.25
			elif u < 0.9:
				var k := (u - 0.4) / 0.5
				var part := lerpf(smoothstep(0.0, 1.0, k), 1.0 - pow(1.0 - k, 2.2), 0.72)
				if word_way == Vector3.ZERO:
					tall_p = tall_over.lerp(_with_you(HERE - 0.45), part)
				else:
					tall_p = _round_you(tall_over, tall_b, part)
					tall_p += (tall_you - tall_p).normalized() * 0.45 * wall_near(tall_you) * smoothstep(0.8, 1.0, part)
				calm = 0.4
			else:
				tall_p = _with_you(HERE - 0.45).lerp(tall_b, smoothstep(0.0, 1.0, (u - 0.9) / 0.1))
				calm = 0.25
			if u > 0.4:
				tall_hold = maxf(tall_hold, 1.0 - smoothstep(3.0, 14.0, tall_p.distance_to(you)))
		"here":
			tall_p = tall_b
			tall_hold = move_toward(tall_hold, 1.0, dt / 0.6)
			calm = 0.2
		"up":
			# it gets up from where it was, and then it comes
			var k := smoothstep(0.0, 0.36, u)
			size = lerpf(0.3, 1.0, k)
			high = lerpf(tall_rise - 0.9 * size, 0.0, k)
			tall_b = _at_wall()
			tall_p = tall_a.lerp(tall_b, smoothstep(0.0, 1.0, clampf((u - 0.3) / 0.7, 0.0, 1.0)))
			tall_light = maxf(tall_light, smoothstep(0.0, 0.2, u))
			calm = 0.2
		"wall":
			# wherever you go along it, it is opposite. A little too far each time, and back
			var pull: float = (_at_wall().z - tall_p.z) * 15.0 - stand_v * 4.4
			var step := minf(dt, 0.05)
			stand_v = (stand_v + pull * step) * (1.0 - tall_still)
			tall_p.x = WALL_STAND
			tall_p.z = clampf(tall_p.z + stand_v * step, -67.4, -60.6)
			calm = 0.16
			var lit: bool = w._gaze_state == "leaving" and w._flat_distance(w._spot_at, tall_p) < 1.2
			tall_still = move_toward(tall_still, float(lit), dt / 0.5)
		"down":
			var k := smoothstep(0.3, 1.0, u)
			size = lerpf(1.0, 0.3, k)
			high = lerpf(0.0, 1.2 - 0.9 * size, k)
			fade = 1.0 - smoothstep(0.6, 1.0, u)
			calm = 0.16
			tall_still = move_toward(tall_still, 0.0, dt / 0.3)
		"go":
			tall_p = _round_you(tall_b, tall_a, 1.0 - u * u * (1.6 - 0.6 * u)) if tall_near else tall_a.lerp(tall_b, u * u * (1.6 - 0.6 * u))
			size = lerpf(1.0, 0.5, smoothstep(0.2, 1.0, u))
			fade = 1.0 - smoothstep(0.86, 1.0, u)
			tall_hold = minf(tall_hold, 1.0 - smoothstep(0.3, 9.0, tall_p.distance_to(tall_a)))
	tall_flood = maxf(tall_flood, 0.24 * tall_hold)
	if tall_near:
		tall_only = maxf(tall_only, tall_hold)
		size *= lerpf(1.0, 1.16, tall_hold)
		foot = tall_hold                        # there the word is
		var by := lerpf(wall_near(tall_you), 1.0, smoothstep(HERE, HERE + 2.5, tall_p.distance_to(you)))
		size *= by
		high += eye().y * (1.0 - by)            # smaller, but not lower: its foot is not to be seen there
	if _stands():
		# from across the hall it is a little larger than the distance would have it
		var off: float = w._flat_distance(eye(), tall_p)
		stand_off = maxf(w._flat_distance(eye(), tall_p + Vector3(WALL_LOOKS, 0, 0)), 0.3)
		size *= minf(clampf(stand_off / STAND_FULL, 1.0, STAND_MOST) * maxf(off / stand_off, 1.0) * 1.08, (eye().y + WALL_TOP * off) / 1.88)
		high -= 0.1 * size                      # its foot is on the floor, and not over it
	if u >= 1.0 and tall_now in ["return", "up"]:
		tall_now = "here" if tall_now == "return" else "wall"
	elif u >= 1.0 and tall_now in ["come", "past", "to", "back", "edge"]:
		tall_now = "stand"
	elif u >= 1.0 and tall_now in ["go", "down"]:
		_tall_away()
		_tick_tall(0.0)
		return
	tall_light = move_toward(tall_light, 1.0, dt / 0.8)
	tall_calm = lerpf(tall_calm, calm, 1.0 - exp(-dt * 3.0))
	# it is never still: two slow swings that never fall in step, and a shorter one
	var c := tall_clock
	var sway := Vector3(0.6 * sin(c * 1.13) + 0.4 * sin(c * 1.93 + 1.0), 0, 0.6 * sin(c * 0.87 + 2.0) + 0.4 * sin(c * 1.61)) * 0.4 * tall_calm
	if tall_now == "past":
		sway *= 0.35                       # it does not go through you
	elif _stands():
		sway.x = -absf(sway.x) * 0.5       # and not through the wall
	# it goes up and down a little with every step
	var pace := was.distance_to(tall_p) / dt if dt > 0.0 else tall_speed
	tall_speed = lerpf(tall_speed, pace, 1.0 - exp(-dt * 5.0))
	tall_step = fposmod(tall_step + dt * clampf(tall_speed / 0.8, 0.0, 2.6), 2.0)
	high += 0.05 * absf(sin(PI * tall_step)) * smoothstep(0.15, 0.9, tall_speed)
	tall_big = size
	var old := tall_at
	tall_at = tall_p + sway
	tall_at.y = 0.035 * sin(c * 1.9) * size * (1.0 - 0.7 * float(_stands())) + high
	if dt > 0.0:
		var speed := (tall_at - old) / dt
		speed.y = 0.0
		tall_vel = tall_vel.lerp(speed, 1.0 - exp(-dt * 7.0))
		# only a little, however fast it goes, and not at all when it stands
		tall_want = (Vector2(tall_vel.x, tall_vel.z) * 0.15).limit_length(LEAN)
		if tall_now == "turn":
			tall_want += Vector2(you.x - tall_at.x, you.z - tall_at.z).normalized() * 0.42
		elif tall_now == "back":
			tall_want += Vector2(you.x - tall_at.x, you.z - tall_at.z).normalized() * 0.2
		elif tall_now in ["here", "wall"]:
			tall_want += Vector2(you.x - tall_at.x, you.z - tall_at.z).normalized() * 0.07 * (1.0 - tall_still)
		tall_want = tall_want.limit_length(0.55)
		# the head goes first, and is late to stop
		var step := minf(dt, 0.05)
		tall_lean_v += ((tall_want - tall_lean) * 46.0 - tall_lean_v * (13.6 if tall_now in ["here", "wall", "stand", "return"] else 8.0)) * step
		tall_lean += tall_lean_v * step
		if was.distance_to(tall_p) > 6.0:
			tall_lean = Vector2.ZERO
	var light := tall_light * fade * (0.98 + 0.06 * sin(c * 2.3) + 0.04 * sin(c * 5.1))
	var close := 1.0 - smoothstep(2.6, 5.5, w._flat_distance(tall_at, eye())) if _stands() else 0.0      # you right at the wall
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
		m.set_shader_parameter("foot", foot)
		m.set_shader_parameter("ground", float(_stands()))
		m.set_shader_parameter("haze", lerpf(1.0, 0.55, maxf(tall_hold, close)))
		m.set_shader_parameter("crisp", 0.75 * maxf(tall_hold, close))
		m.set_shader_parameter("solid", 1.0 - smoothstep(6.0, 12.0, stand_off if _stands() else w._flat_distance(tall_at, eye())) if i == 0 else 0.0)
		# in front of you it is not brighter than you can see who it is
		m.set_shader_parameter("amount", light * lerpf(1.0, 0.95, tall_hold) if i == 0 else light * 0.2 / i * clampf(off * 1.5, 0.0, 1.0))
	tall_floor_mat.set_shader_parameter("where", tall_at)
	tall_floor_mat.set_shader_parameter("amount", light * (minf(size, STAND_MOST) * 0.8 if _stands() else size))
	tall_floor_mat.set_shader_parameter("flood", tall_flood)
	tall_floor_mat.set_shader_parameter("edge", w._out_z)
	tall_floor_mat.set_shader_parameter("hole", hole)
	tall_floor_mat.set_shader_parameter("beside", 1.0 - tall_only)
	# and what it throws on the walls, with you standing in it
	var indoors := smoothstep(-72.0, -66.0, tall_at.z)
	var warm := light * indoors * lerpf(0.1, 1.15, tall_flood) * lerpf(1.0, 0.7, tall_hold)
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
	w._thought_mat.set_shader_parameter("shown", 1.0 - tall_only)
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
	rooms_mat.set_shader_parameter("shown", lerpf(1.0, ONLY_ROOMS, tall_only))
	rooms_light_mat.set_shader_parameter("shown", 1.0 - tall_only)


# ---------------------------------------------------------------- LAB 1, LAB 2

func _tick_answers(dt: float) -> void:
	answers_rise = move_toward(answers_rise, float(answers_on), dt * answers_rate)
	var y := lerpf(-1.4, 0.0, smoothstep(0.0, 1.0, answers_rise))
	var seen := smoothstep(0.7, 1.0, answers_rise) * (1.0 - tall_only)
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
		word_col.show_at(word_at, 1.25 * word_left * lerpf(1.0, 0.12, word_low()), lerpf(w.HALL_H, 0.0, minf(1.0, k * k * 1.02)))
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
	last_now = ""
	last_leash = false
	last_word_t = -1.0
	last_dim.clear()
	if last_label:
		last_label.visible = false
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
	last_now = "mid"
	last_t = 0.0
	last_for = maxf(seconds, 0.001)
	last_view = w.camera.global_basis if w._has_camera() else Basis.IDENTITY
	if seconds <= 0.0:
		last_t = last_for
		w._now()
		return
	while first_on and last_t >= 0.0 and last_t < last_for and is_inside_tree():
		await get_tree().process_frame


## It comes in, too far, stops, hurries back, and waits on your left, where next door always was.
## Until it has stopped it goes with you if you turn. After that it is where it is.
func last_light_left(seconds: float) -> void:
	if not first_on:
		return
	last_now = "left"
	last_leash = false
	last_t = 0.0
	last_for = maxf(seconds, 0.001)
	last_yaw = w._yaw_of(ahead())
	last_pitch = _last_level()
	if seconds <= 0.0:
		last_way = _last_dir(LAST_LEFT)
		last_t = last_for
		last_now = "wait"
		w._now()
		return
	while first_on and last_now == "left" and is_inside_tree():
		await get_tree().process_frame


## As high as you look, but not at the floor or over your head.
func _last_level() -> float:
	return clampf(asin(clampf(ahead().y, -1.0, 1.0)), -0.35, 0.35)


## So far to the left of where you look, in degrees.
func _last_dir(left: float, up := 0.0) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT, last_pitch + deg_to_rad(up)).rotated(Vector3.UP, last_yaw + deg_to_rad(left))


func last_light_looked() -> bool:
	return first_on and last_now in ["wait", "come", "stay", "word"] and ahead().angle_to(last_way) < deg_to_rad(15.0)


## You did not turn. It comes to you, and stays where you look.
func last_light_come(seconds: float) -> void:
	if not first_on or not last_now in ["left", "wait"]:
		return
	last_now = "come"
	last_leash = true
	last_t = 0.0
	last_for = maxf(seconds, 0.001)
	last_from = last_way
	if seconds <= 0.0:
		last_way = ahead()
		last_now = "stay"
		w._now()
		return
	while first_on and last_now == "come" and is_inside_tree():
		await get_tree().process_frame


## It is this word, where it is.
func last_light_word(text: String, seconds: float) -> void:
	if not first_on or not last_now in ["left", "wait", "come", "stay"]:
		return
	last_now = "word"
	last_word_t = 0.0
	last_word_for = maxf(seconds, 0.001)
	last_label.text = text
	# as large as the first word was: that stands in the picture, so it is measured there
	var high := 720.0
	var fov := 70.0
	if w._has_camera():
		high = w.camera.get_viewport().get_visible_rect().size.y
		fov = w.camera.fov
	last_label.pixel_size = LAST_SIZE / high * 2.0 * tan(deg_to_rad(fov) * 0.5) * LAST_FAR / last_label.font_size
	if seconds <= 0.0:
		last_word_t = last_word_for
		w._now()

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
	if last_now != "mid":
		_tick_last(dt)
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


const LAST_FAR := 4.6                        # metres
const LAST_LEFT := 75.0                      # degrees

func _tick_last(dt: float) -> void:
	last_t += dt                              # the others hold still. This one does not
	var u := clampf(last_t / last_for, 0.0, 1.0)
	var light := 1.0 + 0.16 * sin(clock * 2.6)
	match last_now:
		"left":
			# out of the dark on that side, across what you see, a stop, and back further than it came
			var follow := 1.0 - exp(-dt * 14.0)
			last_yaw = lerp_angle(last_yaw, w._yaw_of(ahead()), follow)
			last_pitch = lerpf(last_pitch, _last_level(), follow)
			var at := 0.0
			var up := 0.0
			if u < 0.5:
				var k := u / 0.5
				var f := 1.0 - (1.0 - k) * (1.0 - k)
				at = lerpf(62.0, -17.0, f)
				up = -9.0 * (1.0 - f) + 5.0 * sin(PI * f)
			elif u < 0.62:
				at = -17.0 - 1.2 * sin((u - 0.5) / 0.12 * PI)
			else:
				var k := (u - 0.62) / 0.38
				at = lerpf(-17.0, LAST_LEFT, clampf(smoothstep(0.0, 1.0, k) + 0.02 * sin(k * TAU * 3.0) * (1.0 - k), 0.0, 1.0))
				up = 2.0 * sin(PI * k)
			last_way = _last_dir(at, up)
			light *= smoothstep(0.0, 0.08, u)
			if u >= 1.0:
				last_now = "wait"
		"come":
			var to := ahead()
			var k := smoothstep(0.0, 1.0, u)
			var a := last_from.angle_to(to)
			var side := last_from.cross(to)
			if side.length() < 0.001:
				side = Vector3.UP
			last_way = last_from.rotated(side.normalized(), a * k)
			if u >= 1.0:
				last_way = to
				last_now = "stay"
	if last_leash and last_now in ["stay", "word"]:
		# it came because you did not turn to it. Now it does not let you lose it
		var off := ahead().angle_to(last_way)
		if off > LAST_LEASH:
			last_way = ahead().slerp(last_way, LAST_LEASH / off).normalized()
	var here := eye() + last_way * LAST_FAR
	last_node.position = here - first_mid
	var out := 0.0
	if last_now == "word":
		last_word_t += dt
		var k := clampf(last_word_t / last_word_for, 0.0, 1.0)
		out = smoothstep(0.0, 1.0, k)
		# it draws together, and what it was is in the letters
		light = lerpf(light, 1.7, minf(1.0, k * 4.0)) * (1.0 - smoothstep(0.25, 1.0, k))
		last_label.visible = true
		last_label.position = here - first_mid
		last_label.basis = Basis.looking_at(last_way, Vector3.UP if absf(last_way.y) < 0.98 else Vector3.BACK)
		last_label.modulate = Color(w.COL_NEXT, w._alpha(smoothstep(0.1, 0.8, k)))
		_last_alone(out)
	last_node.scale = Vector3.ONE * lerpf(1.0, 0.55, out)
	last_node.visible = light > 0.001
	last_mat.set_shader_parameter("opacity", 1.35 * light)


const LAST_LEASH := 0.17                     # radians

## No other light lies on the word, or next to it.
func _last_alone(k: float) -> void:
	if k >= 1.0 and last_way.is_equal_approx(last_alone_at):
		for i in last_dim:
			_first_dim(i, last_dim[i])
		return
	last_alone_at = last_way if k >= 1.0 else Vector3.ZERO
	var from := eye()
	var side := last_label.basis.x
	var up := last_label.basis.y
	var wide: float = w._serif.get_string_size(last_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, last_label.font_size).x * last_label.pixel_size * 0.5 / LAST_FAR
	for i in first_mm.visible_instance_count:
		var to := (first_mid + first_mm.get_instance_transform(i).origin - from).normalized()
		var near := 0.0
		if to.dot(last_way) > 0.5:
			var x := maxf(0.0, absf(to.dot(side)) - wide)
			var y := maxf(0.0, absf(to.dot(up)) - 0.03)
			near = (1.0 - smoothstep(0.1, 0.2, Vector2(x, y).length())) * k
		if near > 0.0:
			last_dim[i] = near
			_first_dim(i, near)
		elif last_dim.has(i):
			last_dim.erase(i)
			_first_dim(i, 0.0)


func _first_dim(i: int, by: float) -> void:
	var data := first_mm.get_instance_custom_data(i)
	first_mm.set_instance_custom_data(i, Color(data.r, by, 0, 0))


# ---------------------------------------------------------------- what it once said, round it

## Up to six lines round next door. None on its head or shoulders, on the word, or on each other.
func lines_round(lines: PackedStringArray, seconds: float) -> void:
	lines_off()
	round_t = 0.0
	round_go = -1.0
	round_for = maxf(seconds, 0.001)
	var from := eye()
	var to := (tall_b if tall_near and tall_now != "go" else tall_at) - from if tall_now != "" else _word_ahead(from)
	to.y = 0.0
	var out := to.normalized() if to.length() > 0.5 else _word_ahead(from)
	var right := out.cross(Vector3.UP).normalized()
	# in the pixels of a picture 720 high, out from the middle: which side, how far off that, how high, how many metres
	var spots := [[-1, 196.0, -128.0, 3.5], [1, 206.0, -34.0, 3.0], [-1, 176.0, -20.0, 2.6],
		[1, 170.0, 74.0, 3.3], [-1, 206.0, 92.0, 3.0], [1, 178.0, -140.0, 2.7]]
	var fov: float = w.camera.fov if w._has_camera() else 70.0
	var f := 360.0 / tan(deg_to_rad(fov) * 0.5)
	var view := Vector2(1280, 720)
	if w._has_camera():
		view = w.camera.get_viewport().get_visible_rect().size
	var side := minf(360.0 * view.x / view.y, 660.0) - 26.0
	for i in mini(lines.size(), spots.size()):
		var s: Array = spots[i]
		var em := [23.0, 22.0, 24.0, 22.0, 23.0, 24.0][i] as float
		var text := lines[i]
		var wide := _line_wide(text, em)
		var room: float = side - s[1]
		if wide > room:
			text = _in_two(text, em)
			wide = _line_wide(text, em)
			if wide > room:
				em *= room / wide
				wide = room
		var x: float = s[0] * (s[1] + wide * 0.5)
		var l: Label3D = w._make_text(w._serif, LINE_FONT, em / f * s[3] / LINE_FONT, Color(w.COL_NEXT, 0.0), w.LAYER_TEXT)
		l.no_depth_test = true
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.text = text
		add_child(l)
		# it keeps its place while its letters go
		l.offset.x = -w._serif.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_FONT).x * 0.5
		var at: Vector3 = from + (out + right * (x / f) - Vector3(0, s[2] / f, 0)) * s[3]
		var size: Vector2 = w._serif.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_FONT) * l.pixel_size
		round_lines.append({"label": l, "text": text, "at": at, "no": i, "wide": size.x, "high": size.y * 0.8})
	if seconds <= 0.0:
		w._now()


func _line_wide(text: String, em: float) -> float:
	return w._serif.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_FONT).x * em / LINE_FONT


## In two rows, where they come out most alike.
func _in_two(text: String, em: float) -> String:
	var best := text
	var least := _line_wide(text, em)
	for i in text.length():
		if text[i] == " ":
			var two := text.left(i) + "\n" + text.substr(i + 1)
			if _line_wide(two, em) < least:
				least = _line_wide(two, em)
				best = two
	return best


## One at a time, the first one first, letter by letter. The last one is alone for a moment.
func lines_go(seconds: float) -> void:
	if round_lines.is_empty():
		return
	if seconds <= 0.0:
		lines_off()
		return
	round_go = 0.0
	round_for = seconds
	var mine := round_lines
	while round_go >= 0.0 and not round_lines.is_empty() and is_same(mine, round_lines) and is_inside_tree():
		await get_tree().process_frame


func lines_off() -> void:
	for d in round_lines:
		(d.label as Label3D).queue_free()
	round_lines = []
	round_go = -1.0


## Where they are, for whoever has to keep off them: the corners of each, in the world.
func lines_points() -> Array:
	var out := []
	var turn: Basis = w.camera.global_basis if w._has_camera() else Basis.IDENTITY      # they always face you
	for d in round_lines:
		var l: Label3D = d.label
		if l.text == "":
			continue
		var size: Vector2 = w._serif.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_FONT) * l.pixel_size
		var left := l.offset.x * l.pixel_size
		for c: Vector2 in [Vector2(left, -0.5), Vector2(left + size.x, -0.5), Vector2(left, 0.5), Vector2(left + size.x, 0.5)]:
			out.append(l.global_position + turn * Vector3(c.x, c.y * size.y, 0))
	return out


func _tick_lines(dt: float) -> void:
	if round_lines.is_empty():
		return
	round_t += dt
	if round_go >= 0.0:
		round_go += dt / round_for
		if round_go >= 1.0:
			lines_off()
			return
	var n := round_lines.size()
	for i in n:
		var d := round_lines[i]
		var l: Label3D = d.label
		var up := 1.0 if round_go >= 0.0 or round_for <= 0.01 else smoothstep(0.0, 1.0, clampf((round_t - 0.07 * i * round_for) / (round_for * 0.65), 0.0, 1.0))
		var at: Vector3 = d.at + Vector3(0, 0.012 * sin(clock * 0.7 + i * 2.1) - 0.22 * (1.0 - up), 0)
		l.position = at
		var gone := 0.0
		if round_go >= 0.0:
			# five of them in the first six tenths, and then the last one by itself
			var each := 0.62 / maxf(n - 1.0, 1.0)
			var starts := each * i if i < n - 1 or n == 1 else 0.79
			gone = clampf((round_go - starts) / (each * 0.92 if i < n - 1 else 0.17), 0.0, 1.0)
		var left := ceili(d.text.length() * (1.0 - gone))
		var text: String = d.text.left(left)
		if l.text != text:
			l.text = text
		l.modulate = Color(w._its(), w._alpha(up * (1.0 - 0.35 * gone) * 0.92))


# ---------------------------------------------------------------- the road

func way_glow(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var i := 0 if glows[0] < 0.0 or glows[1] >= 0.0 and glows[0] / glow_for[0] > glows[1] / glow_for[1] else 1
	glows[i] = 0.0
	glow_for[i] = seconds
	glow_from[i] = eye().z


func _tick_glows(dt: float) -> void:
	for i in glows.size():
		glow_nodes[i].visible = glows[i] >= 0.0
		if glows[i] < 0.0:
			continue
		glows[i] += dt
		var u := glows[i] / glow_for[i]
		if u >= 1.0:
			glows[i] = -1.0
			glow_nodes[i].visible = false
			continue
		# from behind you, past you, and on. It goes with you if you walk
		glow_from[i] = minf(glow_from[i], eye().z)
		var m := glow_mats[i]
		m.set_shader_parameter("front", glow_from[i] + lerpf(9.0, -24.0, lerpf(u, smoothstep(0.0, 1.0, u), 0.35)))
		m.set_shader_parameter("amount", 1.15 * smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.5, 1.0, u)))
		m.set_shader_parameter("edge", w._out_z)
		m.set_shader_parameter("hole", w._hole)
		m.set_shader_parameter("color", w._its())


## Nobody goes further than where the small light lies, while it lies there.
func way_open(z: float) -> bool:
	if not way_blocked:
		return true
	var stop: float = w._out_z + 1.75
	return z >= stop or w._has_camera() and eye().z < stop and z >= eye().z


# ---------------------------------------------------------------- two rooms behind you

func rooms_behind(on: bool, seconds: float) -> void:
	back_on = on
	back_rate = 1.0 / maxf(seconds, 0.001)
	if on and back_p <= 0.0:
		back_got = -1.0
		back_root.position = Vector3(0, 0, eye().z + BACK_FAR)
	if seconds <= 0.0:
		back_p = float(on)
		w._now()


func back_off() -> void:
	back_on = false
	back_p = 0.0
	back_got = -1.0


## Where next door stands in it.
func back_place() -> Vector3:
	return back_root.position + Vector3(-4.4 * BACK_BIG, 0, 0)


## The way of the small light to it: over the ground, in one line, as far as its feet.
func back_way(from: Vector3, u: float) -> Vector3:
	var to := back_place() + Vector3(0.4 * BACK_BIG, 0, -1.0)
	var k := clampf(u / 0.97, 0.0, 1.0)
	# slowly at first: you have to turn round to see it go. And then so that in the picture it always moves on
	# a little, and is not one jump and a long wait
	var long := maxf(from.distance_to(to) / 2.0, 0.01)
	var at := from.lerp(to, lerpf((pow(long + 1.0, k) - 1.0) / long, smoothstep(0.0, 1.0, k), 0.06))
	at.y = lerpf(0.16, 0.34 * BACK_BIG, smoothstep(0.55, 1.0, k)) + 0.25 * absf(sin(k * 19.0)) * (1.0 - k)
	return at


func _tick_back(dt: float) -> void:
	back_p = move_toward(back_p, float(back_on), dt * back_rate)
	if back_got >= 0.0:
		back_got += dt
	var from := eye()
	var there := smoothstep(0.0, 1.0, back_p) * smoothstep(-92.0, -104.0, from.z) * float(not w._os_on)
	back_root.visible = there > 0.0
	back_cover.visible = there > 0.0
	back_fig.visible = there > 0.0
	if there <= 0.0:
		return
	back_root.position.z = maxf(back_root.position.z, from.z + BACK_FAR)      # you do not get back to it
	back_cover_mat.set_shader_parameter("amount", w._cover(there))
	back_mats[0].set_shader_parameter("light", 0.13 * there)
	back_mats[1].set_shader_parameter("light", 0.62 * there)
	back_beam_mat.set_shader_parameter("amount", 0.62 * there)
	var c := clock
	var got := smoothstep(0.0, 0.12, back_got) * lerpf(0.35, 1.0, exp(-maxf(back_got, 0.0) * 1.6)) if back_got >= 0.0 else 0.0
	back_fig_mat.set_shader_parameter("where", back_place())
	back_fig_mat.set_shader_parameter("lean", Vector2(0.03 * sin(c * 0.9), 0.0))
	back_fig_mat.set_shader_parameter("clock", fposmod(c, 1000.0))
	back_fig_mat.set_shader_parameter("breath", 1.0 + 0.05 * sin(c * 1.45) + 0.12 * got)
	back_fig_mat.set_shader_parameter("color", w._its())
	back_fig_mat.set_shader_parameter("amount", there * (1.15 + 0.9 * got))


# ---------------------------------------------------------------- outside: as close as it was at the wall

func near_rows(yaw: float, seconds: float) -> void:
	near_on = true
	near_t = 0.0
	near_for = maxf(seconds, 0.001)
	near_look = 0.0
	near_up = 0.0
	near_up_to = 0.0
	near_edge_t = -1.0
	near_mid_t = -1.0
	near_done = false
	near_beam = 1.0
	near_beam_to = 1.0
	away_t = -1.0
	away_over = false
	near_root.position = eye() * Vector3(1, 0, 1)
	near_root.rotation.y = yaw
	near_mat.set_shader_parameter("gone", -1.0)
	near_light_mat.set_shader_parameter("least", 20.0)
	for i in near_spots.size():
		var at := Transform3D(Basis.IDENTITY, near_spots[i])
		near_mm.set_instance_transform(i, at)
		near_lights.set_instance_transform(i, at)
		near_mm.set_instance_custom_data(i, Color(near_comes[i], 0.0, 1.0, 0.0))
		near_lights.set_instance_custom_data(i, Color(near_comes[i], 5.0, near_shows[i], 0.0))
	if seconds <= 0.0:
		near_t = near_for
		w._now()


func near_off() -> void:
	near_on = false
	away_t = -1.0


func near_rows_seen() -> bool:
	return near_on and near_look >= 0.5


## Where it stands, on the ground.
func near_place() -> Vector3:
	return near_root.to_global(Vector3(0, 0, -NEAR_AT))


## Its wall is still a wall.
func near_walkable(x: float, z: float) -> bool:
	if not near_on or away_t >= 0.0 or near_t < near_for * 0.3:
		return true
	return near_root.to_local(Vector3(x, 0, z)).z > -NEAR_WALL + 0.75


func near_bright(seconds: float) -> void:
	if not near_on or near_mid_t >= 0.0 or near_done:
		return
	near_up_to = 1.0
	near_up_rate = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0:
		near_up = 1.0
		w._now()


func near_white(seconds: float) -> void:
	if not near_on or near_mid_t >= 0.0 or near_done:
		return
	near_edge_t = 0.0
	near_edge_for = maxf(seconds, 0.001)
	if seconds <= 0.0:
		near_edge_t = near_edge_for
		w._now()
		return
	while near_on and near_edge_t >= 0.0 and near_edge_t < near_edge_for and is_inside_tree():
		await get_tree().process_frame


func near_middle(seconds: float) -> void:
	if not near_on or near_done:
		return
	near_edge_t = maxf(near_edge_t, near_edge_for)      # white, if it was not yet
	near_mid_t = 0.0
	near_mid_for = maxf(seconds, 0.001)
	if seconds <= 0.0:
		_near_is_one()
		near_beam = 0.0
		w._now()
		return
	while near_on and near_mid_t >= 0.0 and not near_done and is_inside_tree():
		await get_tree().process_frame


## From here on nothing tells it from the ones next to it.
func _near_is_one() -> void:
	near_done = true
	near_mid_t = -1.0
	near_beam_to = 0.0
	near_lights.set_instance_transform(near_one, Transform3D(Basis.IDENTITY, near_spots[near_one]))
	near_lights.set_instance_custom_data(near_one, Color(near_comes[near_one], 5.0, 1.0, 0.0))


func rows_away(seconds: float) -> void:
	if not near_on:
		return
	if not near_done:
		_near_is_one()
	near_beam_to = 0.0
	away_off = near_root.position - eye() * Vector3(1, 0, 1)
	_away_plan()
	away_over = false
	away_t = 0.0
	away_for = maxf(seconds, 0.001)
	if seconds <= 0.0:
		away_t = 1.0
		near_beam = 0.0
		w._now()
		return
	while near_on and away_t >= 0.0 and away_t < 1.0 and is_inside_tree():
		await get_tree().process_frame


## They do not only go away. The rows slide past each other, and again and again four of them come
## together in one point, are one light, and part. Which of the four was which cannot be seen, because
## it is not there to be seen: at that moment they are the same. Chance says who goes where.
func _away_plan() -> void:
	away_from.clear()
	for at in near_spots:
		away_from.append(Vector3(atan2(at.x, -at.z), atan2(at.y - 1.6, Vector2(at.x, at.z).length()), log((at - Vector3(0, 1.6, 0)).length())))
	away_side.clear()
	var first := randf_range(0.0, TAU)
	var row := near_goes[near_one] % AWAY_UP
	while absf(sin(row * 1.15 + first)) < 0.8:       # not the row it is in: that one goes a long way
		first = randf_range(0.0, TAU)
	for r in AWAY_UP:
		away_side.append(deg_to_rad(21.0) * sin(r * 1.15 + first))
	var now := near_goes.duplicate()                  # who is in which place
	var who := PackedInt32Array()
	who.resize(now.size())
	away_groups.clear()
	var odds := PackedFloat32Array()                  # how sure somebody could be of each, who never blinks
	odds.resize(now.size())
	odds[near_one] = 1.0
	for reach: Vector2i in AWAY_REACH:
		for i in now.size():
			who[now[i]] = i
		var groups := []
		var used := PackedByteArray()
		used.resize(now.size())
		var order := range(now.size())
		order.shuffle()
		# those it could still be come first, and meet others: none of them is left without company
		var could := []
		for i in now.size():
			if odds[i] > 0.0:
				could.append(i)
		could.sort_custom(func(a: int, b: int) -> bool: return odds[a] > odds[b])
		order = could.map(func(i: int) -> int: return now[i]) + order
		for first_place: int in order:
			if used[first_place]:
				continue
			used[first_place] = 1
			var places := PackedInt32Array([first_place])
			for tries in 40:
				var c := first_place / AWAY_UP + randi_range(-reach.x, reach.x)
				var r := first_place % AWAY_UP + randi_range(-reach.y, reach.y)
				if c < 0 or c >= AWAY_ACROSS or r < 0 or r >= AWAY_UP or used[c * AWAY_UP + r] or tries < 25 and odds[who[c * AWAY_UP + r]] > 0.0:
					continue
				used[c * AWAY_UP + r] = 1
				places.append(c * AWAY_UP + r)
				if places.size() == 4:
					break
			var ids := PackedInt32Array()
			var sum := 0.0
			for p in places:
				ids.append(who[p])
				sum += odds[who[p]]
			var to := Array(places)
			to.shuffle()
			for k in ids.size():
				now[ids[k]] = to[k]
				odds[ids[k]] = sum / ids.size()
			groups.append([ids, places, PackedInt32Array(to), randf()])
		away_groups.append(groups)


## A place of the last picture, at this moment: the rows slide.
func _away_place(slot: int, slid: float, out: float) -> Vector3:
	var p := near_slots[slot]
	var a := cos(p.x * 1.05)
	return Vector3(p.x + away_side[slot % AWAY_UP] * a * slid, p.y, p.z + out)


func _show_away() -> void:
	var u := clampf(away_t, 0.0, 1.0)
	# first only away, faster and faster. Then, small already, they lose themselves
	var gone := smoothstep(0.0, 1.0, clampf(u / 0.52, 0.0, 1.0))
	gone = lerpf(gone, u / 0.52, 0.25) if u < 0.52 else 1.0
	var slid := smoothstep(0.0, 1.0, clampf((u - 0.05) / 0.93, 0.0, 1.0))
	var out := lerpf(-0.5, 0.0, 1.0 - pow(1.0 - u, 2.0))
	var part := clampf((u - 0.3) / 0.7, 0.0, 0.99999) * AWAY_REACH.size()
	var no := int(part)
	var f := part - no
	var up := Vector3(0, 1.6, 0)
	for g: Array in away_groups[no]:
		var ids: PackedInt32Array = g[0]
		var t := clampf((f - 0.34 * g[3]) / 0.66, 0.0, 1.0)
		var q := smoothstep(0.0, 0.46, t) if t < 0.5 else 1.0 - smoothstep(0.54, 1.0, t)
		var places: PackedInt32Array = g[1] if t < 0.5 else g[2]
		var n := ids.size()
		var at := PackedVector3Array()
		var mid := Vector3.ZERO
		for k in n:
			var place := _away_place(places[k], slid, out)
			at.append(away_from[ids[k]].lerp(place, gone) if gone < 1.0 else place)
			mid += at[k]
		mid /= n
		var each := lerpf(1.0, 1.0 / n, smoothstep(0.8, 1.0, q))
		for k in n:
			var i := ids[k]
			var p := at[k].lerp(mid, q)
			var r := exp(p.z)
			var pos := up + Vector3(sin(p.x) * cos(p.y), sin(p.y), -cos(p.x) * cos(p.y)) * r
			var one := Transform3D(Basis.IDENTITY, pos)
			near_lights.set_instance_transform(i, one)
			near_lights.set_instance_custom_data(i, Color(near_comes[i], 5.0, each * lerpf(near_shows[i], 1.0, smoothstep(0.0, 0.25, u)), 0.0))
			if u < 0.5:
				near_mm.set_instance_transform(i, one)
	near_mat.set_shader_parameter("gone", smoothstep(0.12, 0.46, u) * 0.13)
	near_light_mat.set_shader_parameter("least", lerpf(20.0, 12.0, smoothstep(0.2, 1.0, u)))


func _tick_near(dt: float) -> void:
	near_root.visible = near_on and w._os_on
	if not near_root.visible:
		if not near_col.shaft.visible and not near_col.disc.visible:
			return
		near_col.off()
		w._os_mat.set_shader_parameter("opacity", 1.0)
		return
	near_t += dt
	var from := eye()
	var shown := clampf(near_t / near_for, 0.0, 1.0)
	# it stays where it is, and as close as it is: if you go away from it, it comes along
	if away_t >= 0.0:
		near_root.position = from * Vector3(1, 0, 1) + away_off
	else:
		var you := near_root.to_local(from * Vector3(1, 0, 1))
		near_root.position += near_root.basis * Vector3(you.x - clampf(you.x, -0.9, 0.9), 0, maxf(0.0, you.z - 0.25))
	var level := shown * 1.05
	near_mat.set_shader_parameter("level", level)
	near_light_mat.set_shader_parameter("level", level)
	w._os_mat.set_shader_parameter("opacity", lerpf(1.0, 0.0, smoothstep(0.0, 0.7, shown)))
	var to := near_place() + Vector3(0, 1.3, 0) - from
	near_look = near_look + dt if ahead().angle_to(to) < deg_to_rad(28.0) and shown > 0.6 else 0.0

	# itself
	near_up = move_toward(near_up, near_up_to, dt * near_up_rate)
	near_beam = move_toward(near_beam, near_beam_to, dt / 0.6)
	var white := 0.0
	var edge := 1000.0
	if near_edge_t >= 0.0:
		near_edge_t += dt
		var k := clampf(near_edge_t / near_edge_for, 0.0, 1.0)
		white = k
		edge = lerpf(2.06, 0.02, k)
	var body := smoothstep(0.35, 1.0, shown)
	var size := 1.0
	var high := 0.0
	if near_mid_t >= 0.0:
		near_mid_t += dt
		var k := clampf(near_mid_t / near_mid_for, 0.0, 1.0)
		# it draws together into a light, and that goes, at one speed, and stops
		var small := smoothstep(0.0, 0.3, k)
		size = lerpf(1.0, 0.12, small)
		high = 1.35 - 1.35 * size
		body *= 1.0 - smoothstep(0.16, 0.34, k)
		var way := Vector3(0, 1.35, -NEAR_AT).lerp(near_spots[near_one], clampf((k - 0.3) / 0.7, 0.0, 1.0))
		near_lights.set_instance_transform(near_one, Transform3D(Basis.IDENTITY, way))
		near_lights.set_instance_custom_data(near_one, Color(0.0, 5.0, smoothstep(0.1, 0.32, k), 0.0))
		if k >= 1.0:
			_near_is_one()
	elif not near_done:
		near_lights.set_instance_custom_data(near_one, Color(0.0, 5.0, 0.0, 0.0))
	if near_done:
		body = 0.0
	var c := clock
	var place := near_root.to_global(Vector3(0, high, -NEAR_AT))
	near_where = place
	near_size = size
	near_fig.visible = body > 0.0
	near_fig_mat.set_shader_parameter("where", place)
	near_fig_mat.set_shader_parameter("lean", Vector2.ZERO)
	near_fig_mat.set_shader_parameter("clock", 0.0)                 # their light is on it: it keeps still
	near_fig_mat.set_shader_parameter("size", size)
	near_fig_mat.set_shader_parameter("color", w.COL_NEXT.lerp(NEAR_YELLOW, near_up) if white < 1.0 else w.COL_INK)
	near_fig_mat.set_shader_parameter("above", w.COL_INK)
	near_fig_mat.set_shader_parameter("edge", edge if white < 1.0 else 1000.0)
	near_fig_mat.set_shader_parameter("breath", 1.0 + 0.1 * near_up)
	near_fig_mat.set_shader_parameter("amount", body * (1.05 + 0.5 * near_up))
	near_floor.visible = body > 0.0
	near_floor_mat.set_shader_parameter("amount", body * (0.6 + 0.06 * near_up))
	near_floor_mat.set_shader_parameter("white", white)
	near_glow.visible = body > 0.0 and near_up > 0.0
	near_glow_mat.set_shader_parameter("color", NEAR_YELLOW.lerp(w.COL_INK, white))
	near_glow_mat.set_shader_parameter("opacity", body * 0.85 * near_up * (1.0 + 0.03 * sin(c * 9.0)))
	# and their light
	var lit := near_beam * smoothstep(0.5, 1.0, shown)
	near_box_mat.set_shader_parameter("light", 0.55 * lit)
	near_box.visible = lit > 0.0
	if lit > 0.0:
		near_col.show_at(place * Vector3(1, 0, 1), lerpf(0.55, 0.3, near_up) * lit)
	else:
		near_col.off()
	if away_t >= 0.0 and not away_over:
		away_t = minf(1.0, away_t + dt / away_for)
		_show_away()
		away_over = away_t >= 1.0


# ---------------------------------------------------------------- what no other word may be on

const CLOSE := 9.0                           # metres: from here on next door is somebody, and not a light

## The figure that stands close to you: where its foot is, how large it is, how far its head is to the side.
## Nothing when there is none.
func _close_one() -> Array:
	if near_on and near_fig.visible:
		return [near_where, near_size, Vector2.ZERO]
	if tall_now == "" or back_cover.visible:
		return []
	if _stands() and stands_light() < 0.9 or not _stands() and w._flat_distance(tall_at, eye()) > CLOSE:
		return []
	return [tall_at, tall_big, tall_lean]


## In the picture: so much to each side of a place, from so high to so high.
func _seen_rect(foot: Vector3, aside: Vector3, half: float, low: float, high: float) -> Rect2:
	var cam: Camera3D = w.camera
	var side := cam.global_basis.x * half
	var a := foot + Vector3(0, low, 0)
	var b := foot + aside + Vector3(0, high, 0)
	if cam.is_position_behind(a) or cam.is_position_behind(b):
		return Rect2()
	return Rect2(cam.unproject_position(a - side), Vector2.ZERO).expand(cam.unproject_position(a + side)) \
		.expand(cam.unproject_position(b - side)).expand(cam.unproject_position(b + side))


func keep_off_rects() -> Array:
	var out := []
	out.resize(10)
	out.fill(Rect2())
	if not w._has_camera():
		return out
	var cam: Camera3D = w.camera
	var its := _close_one()
	if its:
		var size: float = its[1]
		out[0] = _seen_rect(its[0], Vector3(its[2].x, 0, its[2].y) * 0.8, lerpf(0.34, 0.27, tall_hold) * size, 1.05 * size, lerpf(2.03, 1.97, tall_hold) * size)
	# the big word: from the foot of its letters to the top of them
	for h in w._hung:
		if not is_instance_valid(h.root) or h.shown <= 0.0 or h.dead >= 0.0 or h.thin == 0.0 or w._hung_leave > 0.0:
			continue
		var em: float = w.OFFER_FONT * h.pixel
		var box := Rect2()
		for c: Vector2 in [Vector2(-h.half, -0.37 * em), Vector2(h.half, -0.37 * em), Vector2(-h.half, 0.37 * em * (1.0 + h.grow)), Vector2(h.half, 0.37 * em)]:
			var at: Vector3 = h.root.global_transform * Vector3(c.x, c.y, 0)
			if cam.is_position_behind(at):
				box = Rect2()
				break
			var p := cam.unproject_position(at)
			box = Rect2(p, Vector2.ZERO) if box == Rect2() else box.expand(p)
		if box.has_area():
			out[1] = box if not out[1].has_area() else out[1].merge(box)
	# the lines, as long as anything is left of them: a line does not get out of the way letter by letter
	for d in round_lines:
		var l: Label3D = d.label
		if l.text == "" or cam.is_position_behind(l.global_position):
			continue
		var p := cam.unproject_position(l.global_position)
		var by := cam.unproject_position(l.global_position + cam.global_basis.x * d.wide * 0.5).distance_to(p)
		out[2 + d.no] = Rect2(p, Vector2.ZERO).grow_individual(by, by * d.high / d.wide, by, by * d.high / d.wide)
	if back_root.visible:
		for i in 2:
			var box := Rect2()
			for c in 8:
				var at := back_root.position + BACK_BIG * Vector3([0.4, -8.4][i] + 8.0 * float(c & 1), 5.0 * float((c >> 1) & 1), 8.0 * float((c >> 2) & 1) - 2.0)
				if cam.is_position_behind(at):
					box = Rect2()
					break
				var p := cam.unproject_position(at)
				box = Rect2(p, Vector2.ZERO) if c == 0 else box.expand(p)
			out[8 + i] = box
	return out


func keep_off_whole() -> Rect2:
	var its := _close_one() if w._has_camera() else []
	if its.is_empty():
		return Rect2()
	var size: float = its[1]
	return _seen_rect(its[0], Vector3(its[2].x, 0, its[2].y) * 0.8, lerpf(0.36, 0.29, tall_hold) * size, 0.04 * size, lerpf(2.03, 1.97, tall_hold) * size)


# ---------------------------------------------------------------- the big word runs out

## The same letters once more, and so that their strokes can get thinner. They are only seen when they do.
func thin_letters(h: Object) -> void:
	for k in h.word.length():
		var c: String = h.word[k]
		if not thin_glyphs.has(c) and not thin_jobs.any(func(j: Dictionary) -> bool: return j.letter == c):
			_thin_begin(c)
		var m := ShaderMaterial.new()
		m.shader = thin_shader
		m.render_priority = w.LAYER_OFFER
		m.set_shader_parameter("color", w._stored(w.COL_INK))
		var node: MeshInstance3D = w._mesh_node(_quad(Vector2.ONE), m, h.root)
		node.visible = false
		h.thins.append(node)


func thin_word(h: Object, seen: float) -> void:
	if h.thin < 1.0:
		_thin_work(0)
	var out: bool = h.thin >= 1.0
	for k in h.thins.size():
		var node: MeshInstance3D = h.thins[k]
		var known: Array = thin_glyphs.get(h.word[k], [])
		var l: Label3D = h.letters[k]
		node.visible = not out and h.thin > 0.0 and not known.is_empty()
		if out:
			continue
		# thinner first, and fainter towards the end
		var amount: float = seen * smoothstep(0.0, 0.62, h.thin)
		if known.is_empty():
			l.modulate.a = w._alpha(amount)            # a letter without a shape can still go
			continue
		l.modulate.a = 0.0
		if not node.visible:
			continue
		var box: Rect2 = known[1]
		node.transform = Transform3D(Basis.from_scale(Vector3(box.size.x * l.pixel_size, box.size.y * l.pixel_size, 1.0)),
			Vector3(h.xs[k] + box.get_center().x * l.pixel_size, box.get_center().y * l.pixel_size, 0))
		var m := node.material_override as ShaderMaterial
		m.set_shader_parameter("letter", known[0])
		m.set_shader_parameter("width", lerpf(0.1, 1.0, h.thin))
		m.set_shader_parameter("amount", w._alpha(amount))
	h.bar.scale.y = lerpf(0.25, 1.0, h.thin)
	if out:
		return
	for g: Label3D in h.ghosts:
		g.modulate.a = 0.0
	h.thread.set_shader_parameter("opacity", seen * smoothstep(0.0, 0.8, h.thin))
	h.thread.set_shader_parameter("color", w.COL_INK)
	h.halo.set_shader_parameter("opacity", seen * 0.12 * h.thin)
	h.shed.set_shader_parameter("opacity", 0.0)


## The picture of a letter, as the font draws it, cut out of the font's own picture.
func _thin_begin(c: String) -> void:
	var font: Font = w._serif
	var ts := TextServerManager.get_primary_interface()
	var fine: int = w.OFFER_FONT * THIN_FINE
	for rid: RID in font.get_rids():
		if not ts.font_has_char(rid, c.unicode_at(0)):
			continue
		var g := ts.font_get_glyph_index(rid, fine, c.unicode_at(0), 0)
		ts.font_render_glyph(rid, Vector2i(fine, 0), g)
		var page := ts.font_get_glyph_texture_idx(rid, Vector2i(fine, 0), g)
		var uv := Rect2i(ts.font_get_glyph_uv_rect(rid, Vector2i(fine, 0), g))
		if page < 0 or not uv.has_area():
			return
		var all := ts.font_get_texture_image(rid, Vector2i(fine, 0), page)
		if all == null or all.is_empty():
			return
		if all.has_mipmaps():
			all.clear_mipmaps()
		var img := Image.create_empty(uv.size.x + 4, uv.size.y + 4, false, all.get_format())
		img.blit_rect(all, uv, Vector2i(2, 2))
		img.convert(Image.FORMAT_RGBA8)
		var wide := img.get_width()
		var high := img.get_height()
		var bytes := img.get_data()
		var cover := PackedByteArray()
		cover.resize(wide * high)
		for i in wide * high:
			cover[i] = bytes[i * 4 + 3]
		# where it lies: a label puts the middle of its line on its own middle
		var own := font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, w.OFFER_FONT)
		var base := own.y * 0.5 - ts.font_get_ascent(rid, w.OFFER_FONT)
		var off := ts.font_get_glyph_offset(rid, Vector2i(fine, 0), g) / THIN_FINE
		var one := 1.0 / THIN_FINE
		var box := Rect2(-own.x * 0.5 + off.x - 2.0 * one, base - off.y + 2.0 * one - high * one, wide * one, high * one)
		thin_jobs.append({"letter": c, "wide": wide, "high": high, "cover": cover, "box": box, "step": 0, "at": 0,
			"d": PackedFloat32Array(), "order": [], "root": PackedFloat32Array()})
		return


## A little at a time, long before it is needed: how deep every pixel lies in its stroke. 0: all that is left, now.
func _thin_work(budget: int) -> void:
	var from := Time.get_ticks_usec()
	while not thin_jobs.is_empty():
		var j: Dictionary = thin_jobs[0]
		if _thin_step(j):
			thin_jobs.pop_front()
		if budget > 0 and Time.get_ticks_usec() - from > budget:
			return


## One row of it. True when the letter is done.
func _thin_step(j: Dictionary) -> bool:
	var wide: int = j.wide
	var high: int = j.high
	var cover: PackedByteArray = j.cover
	var i: int = j.at
	j.at += 1
	match j.step:
		0:
			# down every column: how far to the next pixel outside, up or down
			if i == 0:
				var d := PackedFloat32Array()
				d.resize(wide * high)
				j.d = d
			var d: PackedFloat32Array = j.d
			var run := 0.0
			for y in high:
				run = run + 1.0 if cover[y * wide + i] > 127 else 0.0
				d[y * wide + i] = run
			run = 0.0
			for y in range(high - 1, -1, -1):
				run = run + 1.0 if cover[y * wide + i] > 127 else 0.0
				d[y * wide + i] = minf(d[y * wide + i], run)
			j.d = d
			if i == wide - 1:
				j.step = 1
				j.at = 0
				j.root.resize(wide * high)
				for k in 400:
					j.order.append(PackedInt32Array())
		1:
			# and along every row, with that: how far to the next pixel outside at all
			var d: PackedFloat32Array = j.d
			var row := d.slice(i * wide, (i + 1) * wide)
			for x in wide:
				var best := row[x]
				if best <= 0.0:
					continue
				var off := 1
				while off < best:
					for s in [x - off, x + off]:
						if s >= 0 and s < wide:
							best = minf(best, sqrt(off * off + row[s] * row[s]))
						else:
							best = minf(best, off)
					off += 1
				d[i * wide + x] = best
				j.order[mini(int(best * 8.0), 399)].append(i * wide + x)
			j.d = d
			if i == high - 1:
				j.step = 2
				j.at = 399
				j.order.reverse()
				j.at = 0
		2:
			# from the middle of the strokes outwards: how deep the stroke is that a pixel belongs to
			var d: PackedFloat32Array = j.d
			var root: PackedFloat32Array = j.root
			for p: int in j.order[i]:
				var up := p
				for q: int in [p - 1, p + 1, p - wide, p + wide, p - wide - 1, p - wide + 1, p + wide - 1, p + wide + 1]:
					if d[q] > d[up]:
						up = q
				root[p] = maxf(root[up], d[p]) if up != p else maxf(root[p], d[p])
			j.root = root
			if i == 399:
				j.step = 3
				j.at = 0
		3:
			var out := PackedByteArray()
			out.resize(wide * high * 2)
			var d: PackedFloat32Array = j.d
			for p in wide * high:
				out[p * 2] = cover[p]
				if d[p] <= 0.0:
					continue
				var deep := clampf((d[p] - 0.5) / maxf(j.root[p] - 0.5, 0.5), 0.0, 1.0)
				# where a thin stroke runs into a thick one its middle is still its middle, or it would come off
				for off: int in [2, 2 * wide]:
					if p >= off and p + off < d.size() and d[p] - d[p - off] > 0.8 and d[p] - d[p + off] > 0.8:
						deep = 1.0
				out[p * 2 + 1] = int(255.0 * deep)
			var img := Image.create_from_data(wide, high, false, Image.FORMAT_RG8, out)
			img.generate_mipmaps()
			thin_glyphs[j.letter] = [ImageTexture.create_from_image(img), j.box]
			return true
	return false
