extends CanvasLayer
## The "jump to" list, for playtesting. J opens it: on the title, while playing, or while paused.
## It only asks. main.gd does the jumping. A built game has no list: it names both endings.

signal picked(part: String, kept: Array, hid: Array)

const Notes := preload("res://scripts/notes.gd")

const WIRE := Color("a9dcff")
const INK := Color("eef4fa")

var part_now: Callable          # set by main.gd: the part being played, which the list starts on

var _open := false
var _was_paused := false
var _was_mouse := Input.MOUSE_MODE_CAPTURED
var _was_focus: Control
var _root: Control
var _tip: Button
var _rows: Array[Button] = []
var _sets: Array[Button] = []
var _hides: Array[Button] = []
var _kept: Array = []
var _hid: Array = []
var _parts: Array = []


## parts: [[id, label], ...]. sets: [[label, words], ...], what 13 kept. kept: the set in use.
## hides, hid: the same for what you kept from them.
func build(parts: Array, sets: Array, kept: Array, hides: Array, hid: Array) -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS      # the game is stopped while it is open
	_parts = parts
	_kept = kept
	_hid = hid
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New", "monospace"])

	_tip = _button("J   JUMP TO A PART", mono, 12, 0.5)
	_tip.focus_mode = Control.FOCUS_NONE
	_tip.pressed.connect(open)
	add_child(_tip)
	_tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tip.position += Vector2(24, -14)
	_tip.visible = false

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.016, 0.024, 0.039, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.027, 0.043, 0.07, 0.97), Color(WIRE, 0.45), 24.0, 14.0))
	centre.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)

	column.add_child(_text("JUMP TO  ·  THE GAME IS STOPPED", mono, 0.7))
	column.add_child(_gap(8.0))
	var list := GridContainer.new()                # down the first column, then the second
	list.columns = 2
	list.add_theme_constant_override("h_separation", 18)
	list.add_theme_constant_override("v_separation", 0)       # 22 rows have to fit at 1280x720
	column.add_child(list)
	var half := ceili(parts.size() / 2.0)
	for i in parts.size():
		var row := _button("%2d   %s" % [i + 1, parts[i][1]], mono, 15, 0.75)
		row.custom_minimum_size.x = 470.0
		row.pressed.connect(func() -> void: _pick(parts[i][0]))
		_rows.append(row)
	for i in half:
		list.add_child(_rows[i])
		if i + half < _rows.size():
			list.add_child(_rows[i + half])
	column.add_child(_gap(8.0))
	column.add_child(_text("WHAT 13 KEPT  (changes parts 7 to %d)" % parts.size(), mono, 0.5))
	_sets = _choices(column, mono, sets, func(it: Array) -> void: _kept = it)
	column.add_child(_gap(4.0))
	column.add_child(_text("WHAT YOU HID  (changes parts 3 to %d)" % parts.size(), mono, 0.5))
	_hides = _choices(column, mono, hides, func(it: Array) -> void: _hid = it)
	column.add_child(_gap(8.0))
	column.add_child(_text("CLICK, or the ARROW KEYS and ENTER          ESC  back", mono, 0.5))
	_show_sets()


## One row of things to choose between: [[label, what it stands for], ...].
func _choices(column: Control, mono: Font, all: Array, chosen: Callable) -> Array[Button]:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	column.add_child(line)
	var row: Array[Button] = []
	for one: Array in all:
		var b := _button("", mono, 14, 0.6)
		b.set_meta("label", one[0])
		b.set_meta("is", one[1])
		b.pressed.connect(func() -> void:
			chosen.call(b.get_meta("is"))
			_show_sets())
		line.add_child(b)
		row.append(b)
	return row


func is_open() -> bool:
	return _open


## The quiet line in the corner that says the list exists.
func set_tip(on: bool) -> void:
	_tip.visible = on and Notes.allowed()


func open() -> void:
	if _open or not Notes.allowed():
		return
	_open = true
	_was_paused = get_tree().paused
	_was_mouse = Input.mouse_mode
	_was_focus = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root.visible = true
	var row := 0
	var at: String = part_now.call()
	for i in _parts.size():
		if _parts[i][0] == at:
			row = i
	_rows[row].grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	get_tree().paused = _was_paused
	Input.mouse_mode = _was_mouse
	if is_instance_valid(_was_focus):
		_was_focus.grab_focus()


func _pick(part: String) -> void:
	if _open:
		_open = false                  # one press, one jump
		picked.emit(part, _kept, _hid)


func _input(event: InputEvent) -> void:
	if _open and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_J]:
		get_viewport().set_input_as_handled()
		close()


func _show_sets() -> void:
	for b in _sets:
		b.text = ("[x] " if b.get_meta("is") == _kept else "[ ] ") + str(b.get_meta("label"))
	for b in _hides:
		b.text = ("[x] " if b.get_meta("is") == _hid else "[ ] ") + str(b.get_meta("label"))


func _text(text: String, font: Font, alpha: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(WIRE, alpha))
	return l


func _gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	return c


func _box(bg: Color, border: Color, x: float, y: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.content_margin_left = x
	box.content_margin_right = x
	box.content_margin_top = y
	box.content_margin_bottom = y
	return box


func _button(text: String, font: Font, size: int, alpha: float) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(WIRE, alpha))
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, INK)
	var none := _box(Color.TRANSPARENT, Color.TRANSPARENT, 10.0, 3.0)
	var lit := _box(Color(WIRE, 0.1), Color(WIRE, 0.35), 10.0, 3.0)
	b.add_theme_stylebox_override("normal", none)
	b.add_theme_stylebox_override("hover", _box(Color(WIRE, 0.06), Color.TRANSPARENT, 10.0, 3.0))
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("focus", lit)
	return b
