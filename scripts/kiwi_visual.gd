extends Node2D
## Placeholder shapes. Replace with an AnimatedSprite2D that follows kiwi.state.

const BODY := Color("a97b4e")
const BEAK := Color("e8d3a2")
const EYE := Color("1b1412")
const WING := Color("d3ab78")

var _time := 0.0

@onready var kiwi: Kiwi = get_parent()


func _process(delta: float) -> void:
	_time += delta
	scale.x = kiwi.facing
	var tilt := 0.0
	match kiwi.state:
		Kiwi.State.FALL:
			tilt = 0.35 * clampf(kiwi.velocity.y / 300.0, 0.0, 1.0)
		Kiwi.State.RISE:
			tilt = -0.25
		Kiwi.State.DASH:
			tilt = 0.15
	rotation = lerp_angle(rotation, tilt * kiwi.facing, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	var swing := sin(_time * 22.0) * 3.0 if kiwi.state == Kiwi.State.RUN else 0.0
	draw_line(Vector2(-1, 3), Vector2(-1 + swing, 7), BEAK, 1.5)
	draw_line(Vector2(2, 3), Vector2(2 - swing, 7), BEAK, 1.5)
	var body := BODY.lerp(Color.WHITE, 0.7) if kiwi.state == Kiwi.State.DASH else BODY
	draw_circle(Vector2(-1, 0), 6.0, body)
	draw_circle(Vector2(4, -4), 3.5, body)
	draw_line(Vector2(7, -4), Vector2(13, -2), BEAK, 1.5)
	draw_circle(Vector2(5, -5), 1.0, EYE)
	match kiwi.state:
		Kiwi.State.BRAKE:
			# The wing droops as the brake runs out.
			var strength := kiwi.brake_left / kiwi.brake_time
			var flap := sin(_time * 40.0) * 2.0
			draw_line(Vector2(-2, -1), Vector2(-9, lerpf(3.0, -8.0, strength) + flap), WING, 3.0)
		Kiwi.State.DASH:
			draw_line(Vector2(-2, -1), Vector2(-11, -1), WING, 3.0)
			draw_line(Vector2(-14, 2), Vector2(-26, 2), Color(WING, 0.5), 1.0)
			draw_line(Vector2(-14, -4), Vector2(-22, -4), Color(WING, 0.5), 1.0)
		_:
			draw_line(Vector2(-2, -1), Vector2(-5, 1), WING, 2.0)
