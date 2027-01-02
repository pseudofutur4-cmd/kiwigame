@tool
class_name Crumble
extends Block
## Ledge that gives way shortly after it is stepped on, then returns.

@export var hold_time := 0.42
@export var gone_time := 1.7

var _timer := 0.0
var _shaking := false
var _gone := false


func _physics_process(delta: float) -> void:
	if not (_shaking or _gone):
		return
	_timer -= delta
	queue_redraw()
	if _timer > 0.0:
		return
	if _shaking:
		_shaking = false
		_set_gone(true)
		_timer = gone_time
	elif not _kiwi_inside():
		_set_gone(false)


func crumble() -> void:
	if not (_shaking or _gone):
		_shaking = true
		_timer = hold_time


func reset() -> void:
	_shaking = false
	_set_gone(false)


func is_solid() -> bool:
	return not _gone


func _set_gone(value: bool) -> void:
	_gone = value
	$Shape.set_deferred("disabled", value)
	queue_redraw()


func _kiwi_inside() -> bool:
	var kiwi: Node2D = get_tree().get_first_node_in_group("kiwi")
	return Rect2(global_position, size).grow(8.0).has_point(kiwi.global_position)


func _draw() -> void:
	if _gone:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.12), false, 1.0)
		return
	if _shaking:
		draw_set_transform(Vector2(randf_range(-1.5, 1.5), randf_range(0.0, 1.5)))
	super()
	# Cracks mark it as unsafe before the first step.
	var x := 8.0
	while x < size.x - 4.0:
		draw_polyline(
				[Vector2(x, 0), Vector2(x + 3, size.y * 0.4), Vector2(x - 1, size.y)],
				Color("d9a066"), 1.0)
		x += 14.0
