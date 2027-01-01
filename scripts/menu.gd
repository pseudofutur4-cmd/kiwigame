class_name Menu
extends CanvasLayer
## Title, pause and settings. Asks for things through signals and never touches
## the world itself.

signal begin
signal resume
signal carry_on
signal to_nest
signal to_title
signal quit

const INK := Color("fff6e0")
const FAINT := Color("d8cfc0", 0.88)
const SHADE := Color(0.05, 0.04, 0.08, 0.84)

var has_progress := false

var _page := ""
## Where "back" leads from the settings.
var _home := ""
var _waiting_for: StringName = &""
var _shade: ColorRect
var _cover: ColorRect
var _holder: Control
var _list: VBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = _sheet(SHADE)
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_cover = _sheet(Color.BLACK)
	_cover.modulate.a = 0.0
	close()


func is_open() -> bool:
	return _page != ""


func open_title() -> void:
	_home = "title"
	_show("title")


func open_pause() -> void:
	_home = "pause"
	_show("pause")


func close() -> void:
	_page = ""
	_waiting_for = &""
	_shade.hide()
	_holder.hide()


## Fades to black, runs `change`, and fades back.
func cover_while(change: Callable) -> void:
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_holder.process_mode = Node.PROCESS_MODE_DISABLED
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", 1.0, 0.35)
	tween.tween_callback(change)
	tween.tween_interval(0.1)
	tween.tween_property(_cover, "modulate:a", 0.0, 0.6)
	await tween.finished
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.process_mode = Node.PROCESS_MODE_INHERIT


func is_covered() -> bool:
	return _cover.mouse_filter == Control.MOUSE_FILTER_STOP


func _input(event: InputEvent) -> void:
	if not is_open() or is_covered():
		return
	if _waiting_for:
		_listen(event)
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	match _page:
		"pause":
			resume.emit()
		"controls":
			_show("settings", "controls")
		"settings":
			Settings.save_file()
			_show(_home, "settings")
		"confirm":
			_show("title", "begin again")


func _listen(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var action := _waiting_for
	_waiting_for = &""
	var cancelled := event.is_action("pause")
	if not cancelled and Controls.rebind(action, event):
		Settings.save_file()
	_show("controls", String(action))


## Builds a page. `focus` names the row to start on.
func _show(page: String, focus := "") -> void:
	_page = page
	for child in _holder.get_children():
		child.free()
	_holder.show()
	_shade.visible = page != "title" and not (page == "confirm" and _home == "title")
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 1)
	_list.custom_minimum_size.x = 250
	_holder.add_child(_list)
	match page:
		"title":
			_heading("kiwi", 44)
			if has_progress:
				_row("continue", carry_on.emit)
				_row("begin again", _show.bind("confirm"))
			else:
				_row("begin", begin.emit)
			_row("settings", _show.bind("settings"))
			_row("leave", quit.emit)
		"pause":
			_heading("a moment's rest", 18)
			_row("go on", resume.emit)
			_row("back to the nest", to_nest.emit)
			_row("settings", _show.bind("settings"))
			_row("leave for the cliff", to_title.emit)
			_note("Your last nest is remembered.")
		"confirm":
			_heading("begin again?", 18)
			_note("The nest you reached will be forgotten\nonce you land somewhere new.")
			_row("stay", _show.bind("title", "begin again"))
			_row("begin again", begin.emit)
		"settings":
			_heading("settings", 18)
			_choice("screen", "full" if Settings.fullscreen else "window", func() -> void:
				Settings.fullscreen = not Settings.fullscreen)
			_choice("pixels", "even" if Settings.even_pixels else "fill the screen", func() -> void:
				Settings.even_pixels = not Settings.even_pixels)
			_choice("screen shake", {1.0: "full", 0.5: "half"}.get(Settings.screen_shake, "none"), func() -> void:
				Settings.screen_shake = {1.0: 0.5, 0.5: 0.0}.get(Settings.screen_shake, 1.0))
			_choice("reduced motion", "on" if Settings.reduced_motion else "off", func() -> void:
				Settings.reduced_motion = not Settings.reduced_motion)
			_row("controls", _show.bind("controls"))
			_row("back", _back)
		"controls":
			_heading("controls", 18)
			for action in Controls.ACTIONS:
				_row(Controls.TITLES[action], _ask.bind(action), Controls.title(action), String(action))
			_row("as they were", func() -> void:
				Controls.restore_defaults()
				Settings.save_file()
				_show("controls", "as they were"))
			_row("back", _back)
	# On the title, the words sit in the open sky between the trees.
	_list.reset_size()
	var area := _holder.get_viewport_rect().size
	_list.position = ((area - _list.size) / 2.0).round()
	if page == "title" or (page == "confirm" and _home == "title"):
		_list.position = Vector2(173.0, 30.0)
	_link(focus)


## Joins the rows into a ring for keys and pads, and picks the first one.
func _link(focus: String) -> void:
	var rows: Array[Button] = []
	for child in _list.get_children():
		if child is Button:
			rows.append(child)
	var start := rows[0]
	for i in rows.size():
		var above := rows[i].get_path_to(rows[i - 1])
		var below := rows[i].get_path_to(rows[(i + 1) % rows.size()])
		rows[i].focus_neighbor_top = above
		rows[i].focus_neighbor_bottom = below
		rows[i].focus_previous = above
		rows[i].focus_next = below
		if rows[i].name == focus.validate_node_name():
			start = rows[i]
	start.grab_focus()


func _ask(action: StringName) -> void:
	_show("controls", String(action))
	_waiting_for = action
	var row: MenuRow = _list.get_node(String(action))
	row.value = "press a button" if Controls.using_pad else "press a key"


func _choice(text: String, value: String, change: Callable) -> void:
	var pressed := func() -> void:
		change.call()
		Settings.apply_to(get_window())
		Settings.save_file()
		_show("settings", text)
	_row(text, pressed, value)


func _row(text: String, pressed: Callable, value := "", id := "") -> void:
	var row := MenuRow.new()
	row.name = (id if id else text).validate_node_name()
	row.text = text
	row.value = value
	# Deferred, because a page may free the row that was pressed.
	row.pressed.connect(func() -> void: pressed.call_deferred())
	_list.add_child(row)


func _heading(text: String, size: int) -> void:
	var label := _label(text, size, INK)
	label.custom_minimum_size.y = size * 1.9


func _note(text: String) -> void:
	_label(text, 10, FAINT).custom_minimum_size.y = 34


func _label(text: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.14, 0.75))
	label.add_theme_constant_override("outline_size", 6)
	_list.add_child(label)
	return label


func _sheet(colour: Color) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.color = colour
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	return sheet
