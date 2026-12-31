class_name World
extends Node2D
## Depth, checkpoints, retries, and what changes once the kiwi has leapt.

const FADE_OUT := 0.12
const FADE_IN := 0.18

## Below this height the kiwi has left the cliff for good.
@export var leap_y := 120.0
@export var flight_top := 2000.0
@export var flight_bottom := 7000.0
## Mist thickens from x to y, then clears from z to w.
@export var mist := Vector4(350, 700, 1050, 1400)
@export var first_landing: Checkpoint

var has_leapt := false
var retries := 0

var _spawn := Vector2.ZERO
var _reached := -1
var _retrying := false

@onready var kiwi: Kiwi = $Kiwi
@onready var camera: Camera2D = $Camera
@onready var tracks: DustTracks = $DustTracks
@onready var _sky: ColorRect = $Sky/Colour
@onready var _mist: ColorRect = $Mist/Colour
@onready var _fade: ColorRect = $Fade/Colour


func _ready() -> void:
	_spawn = kiwi.global_position + Vector2(0, Kiwi.HALF_HEIGHT)
	kiwi.hurt.connect(retry)
	kiwi.stepped.connect(_on_stepped)
	kiwi.landed.connect(_on_landed)
	for checkpoint: Checkpoint in $Checkpoints.get_children():
		checkpoint.reached.connect(_on_checkpoint_reached)
	camera.snap()


func _physics_process(_delta: float) -> void:
	var y := kiwi.global_position.y
	kiwi.flight = clampf(inverse_lerp(flight_top, flight_bottom, y), 0.0, 1.0)
	if not has_leapt and y > leap_y:
		has_leapt = true
		# A retry from here on never replays the leap.
		_on_checkpoint_reached(first_landing)
	if Input.is_action_just_pressed("retry"):
		retry()


func _process(_delta: float) -> void:
	var y := camera.global_position.y
	_sky.color = DepthPalette.sky(y)
	_mist.color.a = smoothstep(mist.x, mist.y, y) * (1.0 - smoothstep(mist.z, mist.w, y))


func retry() -> void:
	if _retrying:
		return
	_retrying = true
	camera.shake(4.0)
	retries += 1
	# Deferred because hazards report from inside a physics callback.
	kiwi.set_physics_process.call_deferred(false)
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, FADE_OUT)
	tween.tween_callback(_return_to_checkpoint)
	tween.tween_property(_fade, "color:a", 0.0, FADE_IN)


func _return_to_checkpoint() -> void:
	kiwi.respawn(_spawn)
	# Every try meets the same room with the same timing.
	get_tree().call_group("resets", "reset")
	camera.snap()
	kiwi.set_physics_process(true)
	_retrying = false


func _on_checkpoint_reached(checkpoint: Checkpoint) -> void:
	# Nests are listed in route order, since the route sometimes climbs.
	if _retrying or checkpoint.get_index() <= _reached:
		return
	_reached = checkpoint.get_index()
	_spawn = checkpoint.global_position
	for other: Checkpoint in $Checkpoints.get_children():
		other.active = other == checkpoint


func _on_landed(speed: float) -> void:
	# Only heavy landings, such as after a dive.
	if speed > 340.0:
		camera.shake(2.0)


func _on_stepped(at: Vector2, floor_body: Object) -> void:
	# Deliberate and unexplained: dust only takes prints before the leap.
	if not has_leapt and floor_body is Block and floor_body.dusty:
		tracks.add(at)
