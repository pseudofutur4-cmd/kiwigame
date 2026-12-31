class_name AbilityPickup
extends Area2D
## A lost feather that teaches the kiwi one move.

@export var ability := Kiwi.Ability.BRAKE

var _taken := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Kiwi and not _taken:
		_taken = true
		body.unlock(ability)
		queue_redraw()


func _draw() -> void:
	var colour := Color(Color("fff1c4"), 0.2 if _taken else 1.0)
	draw_colored_polygon(
			[Vector2(0, -12), Vector2(5, 0), Vector2(0, 12), Vector2(-5, 0)], colour)
	draw_line(Vector2(0, 0), Vector2(0, 17), colour, 1.0)
