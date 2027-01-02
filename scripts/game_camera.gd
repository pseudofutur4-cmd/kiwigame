extends Camera2D
## Follows the kiwi on the cliff. In the shaft it leans sideways just enough to
## keep the kiwi and most of the room in view, and looks down. Holding look
## down on the ground looks further, to find the next landing.

const SHAFT_X := 320.0
## The shaft runs from wall to wall at SHAFT_X +- SHAFT_HALF.
const SHAFT_HALF := 320.0
## Rock shown past the walls when the kiwi is right beside them.
const WALL_MARGIN := 20.0
const FALL_LOOK := 75.0
## Enough to show a floor 240 below, the widest drop between most rooms.
const PEEK := 80.0
## Furthest the mouse pans the view. Nothing happens near the screen's centre.
const PAN := Vector2(70, 45)
const PAN_DEAD_ZONE := 0.15
## The mouse never pushes the kiwi closer than this to the edges. There is more
## room above, where dashes go.
const KEEP_IN := Vector2(24, 42)
## How far ahead to look on the cliff, and at its edge, where the valley opens.
const LEAD := 27.0
const EDGE_LEAD := 100.0

@export var kiwi: Kiwi
@export var left_limit := -1240.0

var _look := 0.0
var _shake := 0.0
var _pan := Vector2.ZERO
## Where the mouse points, from -1 to 1 each way. Zero when it is not in use.
var _pointer := Vector2.ZERO


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var half := get_viewport_rect().size / 2.0
		_pointer = ((event.position - half) / half).clampf(-1.0, 1.0)
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_pointer = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pointer = Vector2.ZERO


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
	var still := kiwi.is_on_floor() and absf(kiwi.velocity.x) < 10.0
	if still and kiwi.is_physics_processing() and Input.is_action_pressed("look_down"):
		wanted = PEEK
	_look = move_toward(_look, wanted * _depth(), 190.0 * delta)
	var aim := Vector2.ZERO
	if kiwi.is_physics_processing():
		aim = _pointer.normalized() * clampf(inverse_lerp(PAN_DEAD_ZONE, 1.0, _pointer.length()), 0.0, 1.0)
	_pan = _pan.lerp(aim * PAN, 1.0 - exp(-6.0 * delta))
	var goal := _goal()
	position.x = lerpf(position.x, goal.x, 1.0 - exp(-7.0 * delta))
	position.y = lerpf(position.y, goal.y, 1.0 - exp(-13.0 * delta))


func _depth() -> float:
	return smoothstep(0.0, 300.0, kiwi.position.y)


func _goal() -> Vector2:
	var half := get_viewport_rect().size / zoom / 2.0
	var lead := lerpf(LEAD, EDGE_LEAD, smoothstep(-320.0, -40.0, kiwi.position.x))
	var cliff_x := maxf(kiwi.position.x + lead, left_limit + half.x)
	var reach := maxf(SHAFT_HALF + WALL_MARGIN - half.x, 0.0)
	var shaft_x := SHAFT_X + clampf((kiwi.position.x - SHAFT_X) / SHAFT_HALF, -1.0, 1.0) * reach
	var goal := Vector2(
			lerpf(cliff_x, shaft_x, _depth()),
			kiwi.position.y + lerpf(-27.0, 67.0, _depth()) + _look)
	# Pan with the mouse, but not past the walls or so far that the kiwi is lost.
	var left := lerpf(left_limit + half.x, SHAFT_X - reach, _depth())
	var right := lerpf(goal.x + PAN.x, SHAFT_X + reach, _depth())
	var room := half - KEEP_IN
	var away := goal - kiwi.position
	var panned := (away + _pan).clamp(away.min(-room), away.max(room)) + kiwi.position
	panned.x = clampf(panned.x, minf(left, goal.x), maxf(right, goal.x))
	return panned
