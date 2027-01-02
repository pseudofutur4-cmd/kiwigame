class_name Marrow
extends CharacterBody2D
## A piece of weight, kicked away or left lying in the level. It flies the way
## it was kicked, falls, and stays.
## Solid only from above, so the kiwi can never be trapped by its own weight.

signal struck

const COLOUR := Color("f3e6c8")
const START_SPEED := 360.0
const MAX_SPEED := 744.0
const PULL := 2016.0

## Shows that the kiwi can take it now.
var in_reach := false:
	set(value):
		if value != in_reach:
			in_reach = value
			queue_redraw()

var _resting := false


## Call before adding a kicked piece. Loose ones just drop.
func throw(along: Vector2) -> void:
	velocity = along * START_SPEED


func _physics_process(delta: float) -> void:
	# Keep falling even at rest, in case the floor below gives way.
	velocity.y = minf(velocity.y + PULL * delta, MAX_SPEED)
	if velocity.x != 0.0 and move_and_collide(Vector2(velocity.x * delta, 0.0)):
		velocity.x = 0.0
	var hit := move_and_collide(Vector2(0.0, velocity.y * delta))
	if not hit:
		_resting = _resting and velocity.y < 60.0
		return
	velocity = Vector2.ZERO
	var floor_body := hit.get_collider()
	if floor_body is WeakFloor:
		floor_body.smash()
		struck.emit()
		queue_free()
		return
	if floor_body is Crumble:
		floor_body.crumble()
	if not _resting:
		_resting = true
		struck.emit()


func _draw() -> void:
	if in_reach:
		draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, Color(COLOUR, 0.8), 1.5)
	# A smooth pale stone. Keep it plain: the player should wonder what it is.
	draw_colored_polygon([
		Vector2(-6, 7), Vector2(-7, 1), Vector2(-5, -6), Vector2(5, -7),
		Vector2(7, -1), Vector2(6, 7),
	], COLOUR)
	draw_line(Vector2(-3, 3), Vector2(3, 4), Color("c9b48c"), 1.5)
