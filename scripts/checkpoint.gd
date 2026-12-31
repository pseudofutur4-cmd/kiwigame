class_name Checkpoint
extends Area2D
## A nest. Its origin is on the floor, where the kiwi reappears.

signal reached(checkpoint: Checkpoint)

const HEIGHT := 60.0

## Left and right ends of the floor that wakes this nest, relative to it.
@export var span := Vector2(-30, 30)

var active := false:
	set(value):
		active = value
		queue_redraw()


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(span.y - span.x, HEIGHT)
	var shape: CollisionShape2D = $Shape
	shape.shape = rect
	shape.position = Vector2((span.x + span.y) / 2.0, -HEIGHT / 2.0)
	body_entered.connect(func(_body: Node2D) -> void: reached.emit(self))


func _draw() -> void:
	var colour := Color("ffd98a") if active else Color("8d8478")
	draw_arc(Vector2(0, -8), 9.0, 0.3, PI - 0.3, 12, colour, 3.0)
	if active:
		draw_circle(Vector2(0, -8), 3.0, colour)
