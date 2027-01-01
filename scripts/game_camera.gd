extends Camera2D
## Follows the kiwi on the cliff. In the shaft it centres sideways and looks
## down, so a standing player can see the next landing.

const SHAFT_X := 320.0
const FALL_LOOK := 60.0
## How far ahead to look on the cliff, and at its edge, where the valley opens.
const LEAD := 40.0
const EDGE_LEAD := 150.0

@export var kiwi: Kiwi
@export var left_limit := -1240.0

var _look := 0.0
var _shake := 0.0


func snap() -> void:
	_look = 0.0
	position = _goal()
	reset_physics_interpolation()


## Brief jolt of up to `strength` pixels.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength * Settings.shake_scale())


func _physics_process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, 25.0 * delta)
	offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	var wanted := FALL_LOOK if kiwi.velocity.y > 200.0 else 0.0
	_look = move_toward(_look, wanted * _depth(), 120.0 * delta)
	var goal := _goal()
	position.x = lerpf(position.x, goal.x, 1.0 - exp(-5.0 * delta))
	position.y = lerpf(position.y, goal.y, 1.0 - exp(-10.0 * delta))


func _depth() -> float:
	return smoothstep(0.0, 300.0, kiwi.position.y)


func _goal() -> Vector2:
	var half_width := get_viewport_rect().size.x / 2.0
	var lead := lerpf(LEAD, EDGE_LEAD, smoothstep(-320.0, -40.0, kiwi.position.x))
	var cliff_x := maxf(kiwi.position.x + lead, left_limit + half_width)
	return Vector2(
			lerpf(cliff_x, SHAFT_X, _depth()),
			kiwi.position.y + lerpf(-40.0, 100.0, _depth()) + _look)
