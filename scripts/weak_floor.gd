@tool
class_name WeakFloor
extends Block
## Breaks under a whole, diving kiwi or a kicked piece of weight.

var _broken := false


func smash() -> void:
	_set_broken(true)


func reset() -> void:
	_set_broken(false)


func is_solid() -> bool:
	return not _broken


func _set_broken(value: bool) -> void:
	_broken = value
	$Shape.set_deferred("disabled", value)
	queue_redraw()


func _draw() -> void:
	if _broken:
		return
	super()
	# Dashed seams set it apart from solid ground.
	var x := 4.0
	while x < size.x - 6.0:
		draw_line(Vector2(x, size.y / 2.0), Vector2(x + 6.0, size.y / 2.0), Color("b9a58a"), 2.0)
		x += 12.0
