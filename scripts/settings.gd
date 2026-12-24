extends RefCounted
## What you have set yourself, and the file it is kept in. main.gd uses the values.
## A file that is missing, broken or half broken is not an error: whatever cannot be read is as it was made.

const PATH := "user://settings.cfg"
const MOUSE_LEAST := 0.25
const MOUSE_MOST := 3.0

var path := PATH               # a test keeps its own
var keeps := true              # off: the file is neither read nor written (autoplay)

var sound := 1.0               # 0 to 1
var mouse := 1.0               # how far you turn for the same movement of the hand
var full_screen := true

var _written := ""             # what the file says now


func _init() -> void:
	_written = _text()


## Not with ConfigFile: that one reports a broken file, and here nobody needs to hear about it.
func read() -> void:
	if not keeps or not FileAccess.file_exists(path):
		return
	var all := FileAccess.get_file_as_bytes(path).get_string_from_ascii()
	for line in all.split("\n"):
		var name := line.get_slice("=", 0).strip_edges()
		var value := line.get_slice("=", 1).strip_edges() if "=" in line else ""
		match name:
			"sound", "mouse":
				if value.is_valid_float():
					put(name, value.to_float())
			"full_screen":
				if value in ["true", "false"]:
					full_screen = value == "true"
	_written = _text()


## One of the two that have a slider.
func put(what: String, value: float) -> void:
	if not is_finite(value):
		return
	match what:
		"sound":
			sound = clampf(value, 0.0, 1.0)
		"mouse":
			mouse = clampf(value, MOUSE_LEAST, MOUSE_MOST)


## Only if something is different from what is in the file.
func write() -> void:
	var now := _text()
	if not keeps or now == _written:
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(now)
	_written = now


## For the sliders.
func values() -> Dictionary:
	return {"sound": sound, "mouse": mouse}


func _text() -> String:
	return "[settings]\nsound=%.3f\nmouse=%.3f\nfull_screen=%s\n" % [sound, mouse, full_screen]
