class_name Hollow
extends CanvasLayer
## The cavern behind the first rooms, painted by Codex. Looks only.
##
## It lives on its own layer, fixed to the screen, so it cannot lag a frame
## behind the camera. The paintings are larger than the view, and the spare
## margin is all the room there is to move in.

const SHAFT_X := 320.0
## The paintings' size, in the world's pixels.
const ART := Vector2(720, 405)
## World depths. The veil lifts inside the white mist, so nobody sees the
## cavern arrive, and closes again as the violet rooms begin.
const LIFTS := Vector2(700, 1250)
const CLOSES := Vector2(2300, 2800)
## The view sinks through the paintings, from ceiling to lake, between these.
const SINKS := Vector2(1100, 2700)

## Sideways drift against the camera, and how far each layer sinks each way.
@export var sway: Dictionary[NodePath, float] = {^"Mist": 0.03, ^"Lake": 0.1, ^"Falls": 0.13, ^"Rim": 0.4}
@export var sink: Dictionary[NodePath, float] = {^"Mist": 12.0, ^"Lake": 34.0, ^"Falls": 38.0, ^"Rim": 58.0}

var elapsed := 0.0

@onready var _veil: ColorRect = $Veil


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	var centre := camera.get_screen_center_position()
	visible = centre.y > LIFTS.x and centre.y < CLOSES.y
	if not visible:
		return
	if not Settings.reduced_motion:
		elapsed += delta
	var view := get_viewport().get_visible_rect().size
	scale = camera.zoom
	offset = view / 2.0
	var margin := (ART - view / camera.zoom) / 2.0
	var depth := clampf(inverse_lerp(SINKS.x, SINKS.y, centre.y), 0.0, 1.0)
	# Steps of one screen pixel, so that nothing shimmers.
	var pixel := 1.0 / (camera.zoom.x * maxf(get_viewport().get_screen_transform().get_scale().x, 0.01))
	for path in sway:
		var at := Vector2((SHAFT_X - centre.x) * sway[path], lerpf(sink[path], -sink[path], depth))
		if path == ^"Mist":
			at.x += 7.0 * sin(elapsed * 0.13)
		get_node(path).position = at.clamp(-margin, margin).snappedf(pixel)
	$Falls/Water.elapsed = elapsed
	var open := smoothstep(LIFTS.x, LIFTS.y, centre.y) * (1.0 - smoothstep(CLOSES.x, CLOSES.y, centre.y))
	_veil.color = Color(DepthPalette.sky(camera.global_position.y), 1.0 - open)
