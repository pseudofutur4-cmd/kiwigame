class_name Mote
extends Area2D
## Drifting down feather. Restores the dash and brake in mid-air.

@export var return_time := 2.5

var _timer := 0.0


func _physics_process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			queue_redraw()
		return
	for body in get_overlapping_bodies():
		if body is Kiwi and body.needs_refresh():
			body.refresh_air_moves()
			_timer = return_time
			queue_redraw()


func reset() -> void:
	_timer = 0.0
	queue_redraw()


func _draw() -> void:
	var ready_now := _timer <= 0.0
	var colour := Color("8fe3e8") if ready_now else Color("8fe3e8", 0.25)
	draw_colored_polygon(
			[Vector2(0, -8), Vector2(6, 0), Vector2(0, 8), Vector2(-6, 0)], colour)
	if ready_now:
		draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 20, Color(colour, 0.5), 1.0)
