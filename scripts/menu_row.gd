class_name MenuRow
extends Button
## One line of a menu. A feather marks the chosen line.

## Shown at the right end, for settings and controls.
var value := "":
	set(new_value):
		value = new_value
		queue_redraw()


func _init() -> void:
	flat = true
	custom_minimum_size = Vector2(250, 21)
	for look: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())
	for look: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(look, Color.TRANSPARENT)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var font := get_theme_font("font")
	var colour := Menu.INK if has_focus() else Menu.FAINT
	var align := HORIZONTAL_ALIGNMENT_LEFT if value else HORIZONTAL_ALIGNMENT_CENTER
	_write(font, text, align, colour)
	if value:
		_write(font, value, HORIZONTAL_ALIGNMENT_RIGHT, colour)
	if has_focus():
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var x := -12.0 if value else (size.x - width) / 2.0 - 14.0
		var at := Vector2(x, size.y / 2.0)
		draw_colored_polygon([at + Vector2(-5, 0), at + Vector2(0, -3), at + Vector2(6, 0), at + Vector2(0, 3)], Color("ffd98a"))


func _write(font: Font, words: String, align: HorizontalAlignment, colour: Color) -> void:
	var at := Vector2(0, 15)
	draw_string_outline(font, at, words, align, size.x, 13, 5, Color(0.05, 0.08, 0.14, 0.75))
	draw_string(font, at, words, align, size.x, 13, colour)
