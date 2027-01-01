@tool
class_name Door
extends Block
## Solid until its plate is weighed down.

var is_open := false


func set_open(value: bool) -> void:
	if value == is_open or (not value and _kiwi_inside()):
		return
	is_open = value
	$Shape.set_deferred("disabled", value)
	queue_redraw()


func reset() -> void:
	is_open = false
	$Shape.set_deferred("disabled", false)
	queue_redraw()


func _kiwi_inside() -> bool:
	var kiwi: Node2D = get_tree().get_first_node_in_group("kiwi")
	return Rect2(global_position, size).grow(8.0).has_point(kiwi.global_position)


func _draw() -> void:
	var colour := Color("8fa3b8")
	if is_open:
		draw_rect(Rect2(Vector2.ZERO, size), Color(colour, 0.25), false, 1.0)
		return
	super()
	draw_rect(Rect2(Vector2.ZERO, size), colour, false, 2.0)
