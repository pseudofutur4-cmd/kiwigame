class_name AbilityPickup
extends Area2D
## A lost feather that teaches the kiwi one move.

@export var ability := Kiwi.Ability.BRAKE

var taken := false:
	set(value):
		taken = value
		queue_redraw()


var _time := 0.0
var _taken_for := 0.0


func _process(delta: float) -> void:
	if taken and _taken_for > 1.0:
		return
	_time += delta
	_taken_for = _taken_for + delta if taken else 0.0
	queue_redraw()


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Kiwi and not taken:
		taken = true
		body.unlock(ability)


func _draw() -> void:
	if taken and _taken_for < 1.0:
		draw_arc(Vector2.ZERO, lerpf(8.0, 60.0, sqrt(_taken_for)), 0.0, TAU, 40,
				Color(Color("fff1c4"), 1.0 - _taken_for), 1.5)
	if not taken and not Settings.reduced_motion:
		# It never quite lies still, as if still falling.
		draw_set_transform(Vector2(0.0, 2.5 * sin(_time * 2.0)), 0.18 * sin(_time * 1.3))
	var colour := Color(Color("fff1c4"), 0.2 if taken else 1.0)
	draw_colored_polygon(
			[Vector2(0, -12), Vector2(5, 0), Vector2(0, 12), Vector2(-5, 0)], colour)
	draw_line(Vector2(0, 0), Vector2(0, 17), colour, 1.0)
