@tool
class_name Wisp
extends Fire
## Ember that glides back and forth along `travel`.

@export var travel := Vector2(0, 80):
	set(value):
		travel = value
		queue_redraw()
@export var period := 1.9
## Starting point in the cycle, from 0 to 1.
@export var phase := 0.0

var _time := 0.0

@onready var _start := position


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_glide()
	super(delta)


func reset() -> void:
	if Engine.is_editor_hint():
		return
	_time = 0.0
	burning = true
	show()
	_glide()
	reset_physics_interpolation()


func _glide() -> void:
	position = _start + travel * (0.5 - 0.5 * cos(TAU * (_time / period + phase)))


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_line(Vector2.ZERO, travel, Color(GOLD, 0.4), 1.0)
	draw_circle(Vector2.ZERO, 12.0, Color(GOLD, 0.25))
	draw_circle(Vector2.ZERO, 8.0, GOLD)
	draw_circle(Vector2.ZERO, 4.0, Color("fff3c9"))
