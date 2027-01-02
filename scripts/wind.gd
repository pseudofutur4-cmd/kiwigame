@tool
class_name Wind
extends Area2D
## Pushes the kiwi, more the lighter it is. Its origin is the top-left corner.

@export var size := Vector2(100, 200):
	set(value):
		size = value
		_refresh()
## Upward push is an acceleration. Sideways push is a speed.
@export var push := Vector2(0, -2160)

var _time := 0.0


func _ready() -> void:
	_refresh()


func _physics_process(delta: float) -> void:
	_time += delta
	if DepthPalette.on_screen(self, size):
		queue_redraw()
	if Engine.is_editor_hint():
		return
	for body in get_overlapping_bodies():
		if body is Kiwi:
			body.wind += push


func _refresh() -> void:
	if not is_node_ready():
		return
	var rect := RectangleShape2D.new()
	rect.size = size
	var shape: CollisionShape2D = $Shape
	shape.shape = rect
	shape.position = size / 2.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.04))
	var along := push.normalized()
	for i in 9:
		var x := (i + 0.5) / 9.0 * size.x
		var y := fposmod(i * 67.0 + _time * 130.0 * along.y, size.y)
		if absf(along.x) > absf(along.y):
			y = (i + 0.5) / 9.0 * size.y
			x = fposmod(i * 67.0 + _time * 130.0 * along.x, size.x)
		draw_line(Vector2(x, y), Vector2(x, y) - along * 14.0, Color(1, 1, 1, 0.3), 1.0)
