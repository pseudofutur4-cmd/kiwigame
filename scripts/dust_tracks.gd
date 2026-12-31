class_name DustTracks
extends Node2D
## Footprints left in dusty ground.

const LIMIT := 400

var prints: PackedVector2Array = []


func add(at: Vector2) -> void:
	prints.append(at)
	if prints.size() > LIMIT:
		prints.remove_at(0)
	queue_redraw()


func _draw() -> void:
	for at in prints:
		draw_line(at + Vector2(-2, 1), at + Vector2(2, 1), Color("6b5f4a"), 1.5)
		draw_line(at + Vector2(0, 1), at + Vector2(1, 3), Color("6b5f4a"), 1.0)
