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
	theme = Quill.THEME
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(250, 21)
	for look: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())
	for look: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(look, Color.TRANSPARENT)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var colour := Quill.CHOSEN if has_focus() else Quill.INK
	Quill.write(self, text, box, HORIZONTAL_ALIGNMENT_LEFT if value else HORIZONTAL_ALIGNMENT_CENTER, colour)
	if value:
		Quill.write(self, value, box, HORIZONTAL_ALIGNMENT_RIGHT, colour)
	if has_focus():
		var x := -12.0 if value else roundf((size.x - Quill.width(text)) / 2.0) - 14.0
		var at := Vector2(x, roundf(size.y / 2.0) + 2.0)
		draw_colored_polygon([at + Vector2(-5, 0), at + Vector2(0, -3), at + Vector2(6, 0), at + Vector2(0, 3)], Quill.CHOSEN)
