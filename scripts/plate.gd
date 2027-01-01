class_name Plate
extends Area2D
## Holds its door open while the kiwi or a piece of weight rests on it.

@export var door: Door

var _pressed := false


func _physics_process(_delta: float) -> void:
	var pressed := has_overlapping_bodies()
	if door:
		door.set_open(pressed)
	if pressed != _pressed:
		_pressed = pressed
		queue_redraw()


func _draw() -> void:
	var height := 2.0 if _pressed else 5.0
	draw_rect(Rect2(-18, -height, 36, height), Color("8fa3b8"))
