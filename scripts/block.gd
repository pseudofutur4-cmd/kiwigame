@tool
class_name Block
extends StaticBody2D
## Solid rectangle. Its origin is the top-left corner.

const SLICE := 40.0

@export var size := Vector2(100, 24):
	set(value):
		size = value
		_refresh()
## Draws a layer of dust that can hold footprints.
@export var dusty := false:
	set(value):
		dusty = value
		queue_redraw()


func _ready() -> void:
	_refresh()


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
	var y := 0.0
	while y < size.y:
		var bottom := minf(y + SLICE, size.y)
		var a := DepthPalette.rock(global_position.y + y)
		var b := DepthPalette.rock(global_position.y + bottom)
		draw_polygon(
			[Vector2(0, y), Vector2(size.x, y), Vector2(size.x, bottom), Vector2(0, bottom)],
			[a, a, b, b])
		# Strata make falling speed readable against tall walls.
		if y > 0.0:
			draw_line(Vector2(0, y), Vector2(size.x, y), a.lightened(0.08), 1.0)
		y = bottom
	var edge := DepthPalette.rock(global_position.y).lightened(0.35)
	draw_rect(Rect2(0, 0, size.x, 2), edge)
	if dusty:
		draw_rect(Rect2(0, 0, size.x, 4), edge.lerp(Color("d9cdb4"), 0.7))
