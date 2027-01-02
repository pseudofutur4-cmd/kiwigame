class_name World
extends Node2D
## Depth, checkpoints, retries, and what changes once the kiwi has leapt.

## A new nest or ability is worth saving.
signal progressed

## Raise this when rooms or loose pieces move, so old saves fall back to the
## pieces placed in the level.
const LAYOUT := 1

const FADE_OUT := 0.07
const FADE_IN := 0.13
const MARROW := preload("res://scenes/marrow.tscn")
## The kiwi must stand on a piece or right beside it to take it.
const PICK_UP := Vector2(15, 17)

## Below this height the kiwi has left the cliff for good.
@export var leap_y := 120.0
@export var flight_top := 2000.0
@export var flight_bottom := 7000.0
## Mist thickens from x to y, then clears from z to w.
@export var mist := Vector4(350, 700, 1050, 1400)
@export var first_landing: Checkpoint

## Keeps the kiwi waiting, as on the title screen.
var held := false:
	set(value):
		held = value
		kiwi.set_physics_process(not value)
		$Whispers.visible = not value
var has_leapt := false
var retries := 0

var _spawn := Vector2.ZERO
var _reached := -1
var _saved_weight := Kiwi.MAX_WEIGHT
var _saved_pieces: Array[Vector2] = []
var _in_reach: Marrow = null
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
	kiwi.kicked.connect(_on_kicked)
	kiwi.reached_for_weight.connect(_on_reached_for_weight)
	for checkpoint: Checkpoint in $Checkpoints.get_children():
		checkpoint.reached.connect(_on_checkpoint_reached)
	kiwi.unlocked.connect(func(_ability: Kiwi.Ability) -> void: progressed.emit())
	_save_weight()
	camera.snap()


func _physics_process(_delta: float) -> void:
	var y := kiwi.global_position.y
	kiwi.flight = clampf(inverse_lerp(flight_top, flight_bottom, y), 0.0, 1.0)
	if not has_leapt and y > leap_y:
		_leave_cliff()
		# A retry from here on never replays the leap.
		_on_checkpoint_reached(first_landing)
	_mark_piece_in_reach()
	if not held and Input.is_action_just_pressed("retry"):
		retry()


func _process(_delta: float) -> void:
	var y := camera.global_position.y
	_sky.color = DepthPalette.sky(y)
	_mist.color.a = smoothstep(mist.x, mist.y, y) * (1.0 - smoothstep(mist.z, mist.w, y))


func _leave_cliff() -> void:
	has_leapt = true
	kiwi.restless = false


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


## What the last nest remembers, ready for a save file.
func snapshot() -> Dictionary:
	var abilities: Array[String] = []
	for ability in kiwi.abilities:
		abilities.append(Kiwi.Ability.find_key(ability))
	return {
		"layout": LAYOUT,
		"nest": String($Checkpoints.get_child(_reached).name) if _reached >= 0 else "",
		"weight": _saved_weight,
		"pieces": _saved_pieces.map(func(at: Vector2) -> Array: return [at.x, at.y]),
		"abilities": abilities,
	}


## Puts the kiwi back at a saved nest. Returns false if there is no such nest.
func restore(data: Dictionary) -> bool:
	var nest := $Checkpoints.get_node_or_null(NodePath(data.get("nest", "")))
	if not nest is Checkpoint:
		return false
	_leave_cliff()
	for title: String in Kiwi.Ability:
		if title in data.abilities:
			kiwi.abilities[Kiwi.Ability[title]] = true
	for feather: AbilityPickup in $Feathers.get_children():
		feather.taken = kiwi.has(feather.ability)
	_reached = nest.get_index()
	_spawn = nest.global_position
	nest.active = true
	_saved_weight = int(data.weight)
	if int(data.layout) == LAYOUT:
		_saved_pieces.clear()
		for at: Array in data.pieces:
			_saved_pieces.append(Vector2(at[0], at[1]))
	_return_to_checkpoint()
	return true


func _return_to_checkpoint() -> void:
	kiwi.respawn(_spawn, _saved_weight)
	_restore_pieces()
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
	_save_weight()
	for other: Checkpoint in $Checkpoints.get_children():
		other.active = other == checkpoint
	progressed.emit()


## Nests remember what the kiwi carries and where every piece lies. They mend
## nothing, so what was given away must be fetched.
func _save_weight() -> void:
	_saved_weight = kiwi.weight
	_saved_pieces.clear()
	for piece in _pieces():
		_saved_pieces.append(piece.global_position)


func _restore_pieces() -> void:
	for piece in _pieces():
		piece.queue_free()
	for at in _saved_pieces:
		_add_piece(at)


func _pieces() -> Array[Marrow]:
	var found: Array[Marrow] = []
	for piece: Marrow in get_tree().get_nodes_in_group("marrow"):
		if is_ancestor_of(piece) and not piece.is_queued_for_deletion():
			found.append(piece)
	return found


func _add_piece(at: Vector2) -> Marrow:
	var piece: Marrow = MARROW.instantiate()
	piece.position = at
	add_child(piece)
	return piece


func _on_kicked(at: Vector2, along: Vector2) -> void:
	var piece := _add_piece(at)
	piece.throw(-along)
	piece.struck.connect(camera.shake.bind(1.5))


func _mark_piece_in_reach() -> void:
	var nearest: Marrow = null
	if kiwi.is_on_floor() and kiwi.weight < Kiwi.MAX_WEIGHT and kiwi.has(Kiwi.Ability.KICK):
		for piece in _pieces():
			var away := (piece.global_position - kiwi.global_position).abs()
			if away.x > PICK_UP.x or away.y > PICK_UP.y:
				continue
			if not nearest or away.length() < nearest.global_position.distance_to(kiwi.global_position):
				nearest = piece
	if is_instance_valid(_in_reach) and _in_reach != nearest:
		_in_reach.in_reach = false
	_in_reach = nearest
	if nearest:
		nearest.in_reach = true


func _on_reached_for_weight() -> void:
	_mark_piece_in_reach()
	if _in_reach:
		_in_reach.queue_free()
		_in_reach = null
		kiwi.set_weight(kiwi.weight + 1)


func _on_landed(speed: float) -> void:
	# Only heavy landings, after a long fall.
	if speed > 400.0:
		camera.shake(2.0)


func _on_stepped(at: Vector2, floor_body: Object) -> void:
	# Deliberate and unexplained: dust only takes prints before the leap.
	if not has_leapt and floor_body is Block and floor_body.dusty:
		tracks.add(at)
