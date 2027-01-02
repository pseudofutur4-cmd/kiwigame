extends Node2D
## Shows where a dash would go, whenever one is possible. The faint arc is
## everywhere a dash can go.

const RADIUS := 31.0
const COLOUR := Color("fff1c4")

var _shown := 0.0

@onready var kiwi: Kiwi = get_parent()


func _process(delta: float) -> void:
	var was := _shown
	_shown = move_toward(_shown, 1.0 if kiwi.visible and kiwi.can_dash() else 0.0, delta * 10.0)
	if _shown > 0.0 or was > 0.0:
		queue_redraw()


func _draw() -> void:
	if _shown <= 0.0:
		return
	var arc := kiwi.dash_arc
	draw_arc(Vector2.ZERO, RADIUS, -PI / 2.0 - arc, -PI / 2.0 + arc, 24, Color(COLOUR, 0.22 * _shown), 1.0)
	var along := kiwi.dash_direction()
	var tip := along * (RADIUS + 5.0)
	var side := along.orthogonal() * 4.0
	draw_colored_polygon([tip, tip - along * 7.0 + side, tip - along * 7.0 - side], Color(COLOUR, 0.9 * _shown))
