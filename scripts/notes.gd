extends CanvasLayer
## Playtest notes.
##
## Press N while playing. The game stops, you type what you think, and Enter saves
## it next to the line that was on screen, then the game carries on.
## Notes are added to the end of playtest_notes.md in the project folder. A built game has no such
## folder to write to, so there the key, its line on the title card and the reminder are gone.

signal closed(saved: bool)

const WIRE := Color("a9dcff")
const INK := Color("eef4fa")
const SECTIONS := {"0": "Title", "1": "Waking", "2": "The trace", "3": "The corridor", "4": "The sequence", "5": "The door", "6": "The update", "7": "Waking again", "8": "The corridor again", "9": "End"}

var story: Node                              # set by main.gd
var path := "res://playtest_notes.md"
var count := 0

var _open := false
var _was_paused := false
var _was_mouse := Input.MOUSE_MODE_CAPTURED
var _heading_written := false
var _root: Control
var _about: Label
var _edit: TextEdit
var _tip: Label


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS      # it has to work while the game is stopped

	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New", "monospace"])
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
	var serif_italic := SystemFont.new()
	serif_italic.font_names = serif.font_names
	serif_italic.font_italic = true

	# the small reminder in the corner
	_tip = Label.new()
	_tip.text = "N   WRITE A NOTE"
	_tip.add_theme_font_override("font", mono)
	_tip.add_theme_font_size_override("font_size", 11)
	_tip.add_theme_color_override("font_color", Color(WIRE, 0.38))
	_tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_tip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tip.position -= Vector2(24, 20)
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	add_child(_tip)

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.016, 0.024, 0.039, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(centre)

	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.027, 0.043, 0.07, 0.97)
	box.border_color = Color(WIRE, 0.45)
	box.set_border_width_all(1)
	box.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", box)
	centre.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := Label.new()
	title.text = "YOUR NOTE  ·  THE GAME IS STOPPED"
	title.add_theme_font_override("font", mono)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(WIRE, 0.7))
	column.add_child(title)

	_about = Label.new()
	_about.add_theme_font_override("font", serif_italic)
	_about.add_theme_font_size_override("font_size", 20)
	_about.add_theme_color_override("font_color", WIRE)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(700, 0)
	column.add_child(_about)

	_edit = TextEdit.new()
	_edit.custom_minimum_size = Vector2(700, 130)
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.placeholder_text = "What did you think here? Say it however you like."
	_edit.add_theme_font_override("font", serif)
	_edit.add_theme_font_size_override("font_size", 20)
	_edit.add_theme_color_override("font_color", INK)
	_edit.add_theme_color_override("font_placeholder_color", Color(WIRE, 0.35))
	_edit.add_theme_color_override("caret_color", INK)
	var field := StyleBoxFlat.new()
	field.bg_color = Color(0.016, 0.024, 0.039, 1.0)
	field.border_color = Color(WIRE, 0.25)
	field.set_border_width_all(1)
	field.set_content_margin_all(12)
	_edit.add_theme_stylebox_override("normal", field)
	_edit.add_theme_stylebox_override("focus", field)
	column.add_child(_edit)

	var help := Label.new()
	help.text = "ENTER  save and carry on          ESC  cancel"
	help.add_theme_font_override("font", mono)
	help.add_theme_font_size_override("font_size", 12)
	help.add_theme_color_override("font_color", Color(WIRE, 0.5))
	column.add_child(help)


## Only when the game runs from the project folder.
static func allowed() -> bool:
	return not OS.has_feature("template")


func is_open() -> bool:
	return _open


func set_tip(on: bool) -> void:
	_tip.visible = on and allowed()


func set_text(text: String) -> void:
	_edit.text = text


func open() -> void:
	if _open or not allowed():
		return
	_open = true
	_was_paused = get_tree().paused
	_was_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_about.text = "About:  %s" % _describe(story.beat if story != null else "")
	_edit.text = ""
	_root.visible = true
	_edit.grab_focus.call_deferred()


func submit() -> void:
	if not _open:
		return
	var text := _edit.text.strip_edges()
	var saved := false
	if text != "":
		saved = _write(text)
		if saved:
			count += 1
	_close(saved)


func cancel() -> void:
	if _open:
		_close(false)


func _close(saved: bool) -> void:
	_open = false
	_root.visible = false
	_edit.release_focus()
	get_tree().paused = _was_paused
	Input.mouse_mode = _was_mouse
	closed.emit(saved)


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			cancel()
		elif (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and not event.shift_pressed:
			get_viewport().set_input_as_handled()
			submit()


## What a numbered line says, for showing and for the notes file.
func _describe(id: String) -> String:
	if story == null or id == "":
		return "the very beginning, before any words"
	if story.lines.has(id):
		return "%s  \"%s\"" % [id, story.T(id).format({"reason": story.T(story.reason_id), "t": "…"})]
	if story.lines.has(id + "a"):
		return "%s  the choice between \"%s\" and \"%s\"" % [id, story.T(id + "a"), story.T(id + "b")]
	return id


func _write(text: String) -> bool:
	var f: FileAccess
	if FileAccess.file_exists(path):
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_string("# Playtest notes\n\nWritten from inside the game by pressing N. The newest playtest is at the bottom.\n")
	if f == null:
		push_error("Could not open the notes file at %s" % path)
		return false

	if not _heading_written:
		_heading_written = true
		f.store_string("\n## Playtest, %s\n\n" % Time.get_datetime_string_from_system(false, true))

	var id: String = story.beat if story != null else ""
	var section: String = SECTIONS.get(id.left(1), "Before the start")
	if story != null and story.checkpoint != 413:
		section = "as 14: " + section
	var seconds: int = int(story.clock) if story != null else 0
	f.store_string("- **%s**  (%s, %d:%02d in)\n" % [id if id != "" else "start", section, seconds / 60, seconds % 60])
	f.store_string("  - On screen: %s\n" % _describe(id))
	if story != null and story.recent.size() > 1:
		var before := PackedStringArray()
		for i in range(story.recent.size() - 2, -1, -1):
			before.append(_describe(story.recent[i]))
		f.store_string("  - Just before: %s\n" % "; ".join(before))
	f.store_string("  - **Note:** %s\n" % text.replace("\r", "").replace("\n", " "))
	f.close()
	return true
