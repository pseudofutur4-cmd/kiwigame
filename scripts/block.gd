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
	# One strip of triangles for the whole block. Tall walls have hundreds of
	# bands, and drawing each alone was slow.
	var points: PackedVector2Array = []
	var colours: PackedColorArray = []
	var corners: PackedInt32Array = []
	var strata: PackedVector2Array = []
	var strata_colours: PackedColorArray = []
	var y := 0.0
	while true:
		var colour := DepthPalette.rock(global_position.y + y)
		var i := points.size()
		points.append_array([Vector2(0, y), Vector2(size.x, y)])
		colours.append_array([colour, colour])
		if y >= size.y:
			break
		corners.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
		# Strata make falling speed readable against tall walls.
		if y > 0.0:
			strata.append_array([Vector2(0, y), Vector2(size.x, y)])
			strata_colours.append(colour.lightened(0.08))
		y = minf(y + SLICE, size.y)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners, points, colours)
	if strata:
		draw_multiline_colors(strata, strata_colours, 1.0)
	var edge := DepthPalette.rock(global_position.y).lightened(0.35)
	draw_rect(Rect2(0, 0, size.x, 2), edge)
	if dusty:
		draw_rect(Rect2(0, 0, size.x, 4), edge.lerp(Color("d9cdb4"), 0.7))
