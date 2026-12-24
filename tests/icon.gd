extends SceneTree
## Draws the icon of the game: the small yellow light on the black of the game. Nothing else, so that it says nothing.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/icon.gd
## Writes icon.png (256) and icon.ico (every size by itself, so that it is still a light at 16).

const BLACK := Color(0.016, 0.024, 0.039)      # as in project.godot
const YELLOW := Color("#f6f0a6")               # next door, as in world.gd
const SIZES := [16, 20, 24, 32, 40, 48, 64, 128, 256]
const FINE := 4                                # this many samples each way for one pixel


func _initialize() -> void:
	var all: Array[Image] = []
	for size: int in SIZES:
		all.append(_draw(size))
	all[-1].save_png("res://icon.png")
	var file := FileAccess.open("res://icon.ico", FileAccess.WRITE)
	file.store_buffer(_ico(all))
	print("icon.png and icon.ico: %s" % str(SIZES))
	quit()


func _draw(size: int) -> Image:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	# the smaller it is, the larger the light in it, or there is nothing to see
	var small := clampf((64.0 - size) / 48.0, 0.0, 1.0)
	var core := lerpf(0.105, 0.22, small)
	var glow := lerpf(0.36, 0.46, small)
	for y in size:
		for x in size:
			var sum := Color(0, 0, 0, 0)
			for sy in FINE:
				for sx in FINE:
					var at := Vector2(x + (sx + 0.5) / FINE, y + (sy + 0.5) / FINE) / size - Vector2(0.5, 0.5)
					var one := _light(at.length(), core, glow)
					one.a = _inside(at)
					sum += Color(one.r * one.a, one.g * one.a, one.b * one.a, one.a)
			var a := sum.a / (FINE * FINE)
			image.set_pixel(x, y, Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a, a) if sum.a > 0.0 else Color(BLACK, 0.0))
	return image


## How it looks this far from the middle.
func _light(far: float, core: float, glow: float) -> Color:
	var halo := exp(-pow(far / (glow * 0.52), 2.0)) * 0.55 * smoothstep(0.5, 0.3, far)
	var heart := smoothstep(core, core * 0.45, far)
	return BLACK.lerp(YELLOW, clampf(halo, 0.0, 1.0)).lerp(YELLOW.lerp(Color.WHITE, 0.15), heart)


## A square with slightly round corners.
func _inside(at: Vector2) -> float:
	var corner := 0.14
	var q := at.abs() - Vector2(0.5 - corner, 0.5 - corner)
	return 1.0 if q.max(Vector2.ZERO).length() <= corner else 0.0


## The large one as PNG, the others the old way, which every part of Windows can read.
func _ico(all: Array[Image]) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u16(0)
	out.put_u16(1)
	out.put_u16(all.size())
	var parts: Array[PackedByteArray] = []
	var at := 6 + 16 * all.size()
	for image in all:
		var size := image.get_width()
		var part := image.save_png_to_buffer() if size >= 256 else _dib(image)
		parts.append(part)
		out.put_u8(size % 256)
		out.put_u8(size % 256)
		out.put_u8(0)
		out.put_u8(0)
		out.put_u16(1)
		out.put_u16(32)
		out.put_u32(part.size())
		out.put_u32(at)
		at += part.size()
	for part in parts:
		out.put_data(part)
	return out.data_array


func _dib(image: Image) -> PackedByteArray:
	var size := image.get_width()
	var mask_row := ceili(size / 32.0) * 4
	var out := StreamPeerBuffer.new()
	for it: int in [40, size, size * 2]:
		out.put_u32(it)
	out.put_u16(1)
	out.put_u16(32)
	for it: int in [0, size * size * 4 + mask_row * size, 0, 0, 0, 0]:
		out.put_u32(it)
	for y in range(size - 1, -1, -1):
		for x in size:
			var c := image.get_pixel(x, y)
			for part: int in [c.b8, c.g8, c.r8, c.a8]:
				out.put_u8(part)
	var none := PackedByteArray()
	none.resize(mask_row * size)
	out.put_data(none)
	return out.data_array
