class_name Checkpoint
extends Area2D
## A nest. Its origin is on the floor, where the kiwi reappears.

signal reached(checkpoint: Checkpoint)

const HEIGHT := 60.0
const GLOW_TIME := 0.7

## Left and right ends of the floor that wakes this nest, relative to it.
@export var span := Vector2(-30, 30)

var active := false:
	set(value):
		if value and not active:
			_glow = GLOW_TIME
		active = value
		queue_redraw()

var _glow := 0.0


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(span.y - span.x, HEIGHT)
	var shape: CollisionShape2D = $Shape
	shape.shape = rect
	shape.position = Vector2((span.x + span.y) / 2.0, -HEIGHT / 2.0)
	body_entered.connect(func(_body: Node2D) -> void: reached.emit(self))


func _process(delta: float) -> void:
	if _glow > 0.0:
		_glow -= delta
		queue_redraw()


func _draw() -> void:
	var colour := Color("ffd98a") if active else Color("8d8478")
	draw_arc(Vector2(0, -8), 9.0, 0.3, PI - 0.3, 12, colour, 3.0)
	if active:
		draw_circle(Vector2(0, -8), 3.0, colour)
	if _glow > 0.0:
		var t := 1.0 - _glow / GLOW_TIME
		for i in 5:
			var out := Vector2.from_angle(PI + PI * (i + 0.5) / 5.0)
			var from := Vector2(0, -8) + out * lerpf(10.0, 30.0, sqrt(t))
			draw_line(from, from + out * 6.0 * (1.0 - t), Color(colour, 1.0 - t), 2.0)
