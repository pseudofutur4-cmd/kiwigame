@tool
class_name Thorns
extends Area2D
## Hazard strip. Always hurts. Weight left on top makes a safe step. Its origin is the top-left corner.

const SPIKE := 10.0
const INSET := Vector2(3, 4)

@export var size := Vector2(100, 14):
	set(value):
		size = value
		_refresh()


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _refresh() -> void:
	if not is_node_ready():
		return
	# Slightly smaller than it looks, so near misses are forgiven.
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size.x - INSET.x * 2.0, size.y - INSET.y)
	var shape: CollisionShape2D = $Shape
	shape.shape = rect
	shape.position = Vector2(size.x / 2.0, INSET.y + rect.size.y / 2.0)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body is Kiwi:
		body.hurt.emit()


func _draw() -> void:
	var count := maxi(1, roundi(size.x / SPIKE))
	var w := size.x / count
	for i in count:
		draw_colored_polygon(
			[Vector2(i * w, size.y), Vector2((i + 0.5) * w, 0), Vector2((i + 1) * w, size.y)],
			Color("e0486a"))
