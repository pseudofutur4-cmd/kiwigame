class_name Kiwi
extends CharacterBody2D
## Movement only. Visuals read `state`, `facing` and `velocity`, and listen to
## the signals below. Nothing here depends on how the kiwi looks.

signal hurt
signal jumped
signal wall_jumped(away: float)
signal dashed
signal climbed
## `speed` is the fall speed at impact.
signal landed(speed: float)
signal respawned
signal unlocked(ability: Ability)
signal stepped(at: Vector2, floor_body: Object)

enum State { IDLE, RUN, RISE, FALL, BRAKE, DASH, WALL }
enum Ability { BRAKE, DASH, CLAWS }

const HALF_HEIGHT := 7.0

@export_group("Run")
@export var run_speed := 130.0
@export var ground_accel := 1100.0
@export var ground_friction := 1500.0

@export_group("Jump")
@export var jump_speed := 289.0
@export var rise_gravity := 802.0
@export var fall_gravity := 1000.0
## Share of upward speed kept when jump is released early.
@export var jump_cut := 0.45
@export var coyote_time := 0.1
@export var jump_buffer := 0.12
## Gravity is lighter near the top of a held jump, for finer aim.
@export var apex_speed := 40.0
@export var apex_gravity := 0.5
## How far a jump may slide sideways to clear a corner overhead.
@export var corner_nudge := 5
## A ledge missed by this much is climbed.
@export var climb_height := 10

@export_group("Air, shallow to deep")
@export var air_speed := Vector2(130, 213)
@export var air_accel := Vector2(650, 1567)
@export var max_fall := Vector2(360, 260)
## Fall speed multiplier while diving.
@export var dive := 1.5

@export_group("Brake")
@export var brake_time := 0.7
@export var brake_fall_speed := 45.0
@export var brake_decel := 2400.0

@export_group("Dash")
@export var dash_speed := 420.0
@export var dash_time := 0.2
@export var dash_buffer := 0.08
## Fire stays harmless for this long after a dash.
@export var dodge_grace := 0.05
@export var respawn_grace := 0.3

@export_group("Claws")
@export var slide_speed := 70.0
@export var wall_jump := Vector2(180, -270)
## Steering pauses this long, so a wall jump always leaves the wall.
@export var wall_jump_lock := 0.15
## A wall this close still counts.
@export var wall_reach := 3.0

## 0 near the surface, 1 at the bottom. The world sets this from depth.
var flight := 0.0
var state := State.IDLE
var facing := 1.0
var abilities: Dictionary[Ability, bool] = {}
var brake_left := 0.0
var dash_ready := false

var _coyote := 0.0
var _buffer := 0.0
var _dashing := 0.0
var _jumping := false
var _stride := 0.0
var _untouchable := 0.0
var _air_time := 0.0
var _dash_buffer := 0.0
var _steer_lock := 0.0
# The same wall cannot be used twice in a row, so one wall is no ladder.
var _last_wall := 0.0


func _physics_process(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	if axis != 0.0 and _dashing <= 0.0:
		facing = signf(axis)

	_coyote -= delta
	_buffer -= delta
	_untouchable -= delta
	_air_time += delta
	_dash_buffer -= delta
	_steer_lock -= delta
	if is_on_floor():
		_last_wall = 0.0
		_air_time = 0.0
		_coyote = coyote_time
		_jumping = false
		refresh_air_moves()
	if Input.is_action_just_pressed("jump"):
		_buffer = jump_buffer

	if Input.is_action_just_pressed("dash"):
		_dash_buffer = dash_buffer

	if _wants_dash():
		dash_ready = false
		_dash_buffer = 0.0
		_steer_lock = 0.0
		_dashing = dash_time
		_untouchable = dash_time + dodge_grace
		_coyote = 0.0
		_jumping = false
		dashed.emit()

	var braking := false
	var side := wall_side()
	if _dashing > 0.0:
		_dash(delta)
	else:
		_steer(axis, delta)
		if _buffer > 0.0 and _coyote > 0.0:
			_jump()
		elif _buffer > 0.0 and side != 0.0 and side != _last_wall:
			_jump_off_wall(side)
		else:
			braking = _fall(delta)

	_slip_past_corner(delta)
	var x_before := position.x
	var fall_speed := velocity.y
	var was_airborne := not is_on_floor()
	move_and_slide()
	if was_airborne and is_on_floor():
		landed.emit(fall_speed)
	if is_on_wall() and not _climb_ledge(axis):
		_dashing = 0.0
	_update_state(braking)
	_touch_floor(absf(position.x - x_before))


## Which side has a wall the claws can use: -1, 1, or 0 for none.
func wall_side() -> float:
	if not has(Ability.CLAWS) or is_on_floor():
		return 0.0
	for side: float in [facing, -facing]:
		if test_move(global_transform, Vector2(side * wall_reach, 0.0)):
			return side
	return 0.0


## True while dashing. Fire respects this; thorns do not.
func is_untouchable() -> bool:
	return _untouchable > 0.0


func needs_refresh() -> bool:
	return not dash_ready or brake_left < brake_time


func has(ability: Ability) -> bool:
	return abilities.get(ability, false)


func unlock(ability: Ability) -> void:
	if has(ability):
		return
	abilities[ability] = true
	refresh_air_moves()
	unlocked.emit(ability)


## Puts the kiwi's feet at `at`, at rest. Abilities are kept.
func respawn(at: Vector2) -> void:
	global_position = at - Vector2(0, HALF_HEIGHT)
	velocity = Vector2.ZERO
	state = State.IDLE
	_coyote = 0.0
	_buffer = 0.0
	_dashing = 0.0
	_untouchable = respawn_grace
	_dash_buffer = 0.0
	_steer_lock = 0.0
	_last_wall = 0.0
	_jumping = false
	refresh_air_moves()
	reset_physics_interpolation()
	respawned.emit()


func refresh_air_moves() -> void:
	brake_left = brake_time
	dash_ready = true


func _wants_dash() -> bool:
	return (_dash_buffer > 0.0 and has(Ability.DASH)
			and dash_ready and _dashing <= 0.0 and not is_on_floor())


func _dash(delta: float) -> void:
	_dashing -= delta
	velocity = Vector2(facing * dash_speed, 0.0)
	if _dashing <= 0.0:
		velocity.x = facing * _by_depth(air_speed)


func _steer(axis: float, delta: float) -> void:
	if _steer_lock > 0.0:
		return
	if is_on_floor():
		var rate := ground_accel if axis != 0.0 else ground_friction
		velocity.x = move_toward(velocity.x, axis * run_speed, rate * delta)
	else:
		velocity.x = move_toward(
				velocity.x, axis * _by_depth(air_speed), _by_depth(air_accel) * delta)


func _jump() -> void:
	velocity.y = -jump_speed
	_buffer = 0.0
	_coyote = 0.0
	_jumping = true
	jumped.emit()
	# A buffered tap that was already released is still a short hop.
	if not Input.is_action_pressed("jump"):
		_cut_jump()


func _jump_off_wall(side: float) -> void:
	velocity = Vector2(-side * wall_jump.x, wall_jump.y)
	facing = -side
	_last_wall = side
	_steer_lock = wall_jump_lock
	_buffer = 0.0
	_jumping = true
	wall_jumped.emit(-side)


func _cut_jump() -> void:
	velocity.y *= jump_cut
	_jumping = false


## Applies gravity and the brake. Returns true while braking.
func _fall(delta: float) -> bool:
	if _jumping and velocity.y < 0.0 and not Input.is_action_pressed("jump"):
		_cut_jump()
	if (velocity.y >= 0.0 and not is_on_floor() and brake_left > 0.0
			and has(Ability.BRAKE) and Input.is_action_pressed("brake")):
		brake_left -= delta
		var rate := fall_gravity if velocity.y < brake_fall_speed else brake_decel
		velocity.y = move_toward(velocity.y, brake_fall_speed, rate * delta)
		return true
	var gravity := rise_gravity if velocity.y < 0.0 else fall_gravity
	if _jumping and absf(velocity.y) < apex_speed:
		gravity *= apex_gravity
	var limit := _by_depth(max_fall)
	if _is_sliding():
		velocity.y = move_toward(velocity.y, slide_speed,
				(fall_gravity if velocity.y < slide_speed else brake_decel) * delta)
		return false
	if velocity.y > 0.0 and Input.is_action_pressed("dive"):
		gravity *= dive
		limit *= dive
	# After a dive, ease back to normal speed instead of snapping.
	if velocity.y > limit:
		velocity.y = move_toward(velocity.y, limit, gravity * delta)
	else:
		velocity.y = minf(velocity.y + gravity * delta, limit)
	return false


## Leaning into a wall while falling slows the fall. Diving lets go.
func _is_sliding() -> bool:
	var axis := signf(Input.get_axis("move_left", "move_right"))
	return (velocity.y > 0.0 and axis != 0.0 and wall_side() == axis
			and not Input.is_action_pressed("dive"))


## Shifts a rising kiwi sideways when it would only clip a corner.
func _slip_past_corner(delta: float) -> void:
	var motion := Vector2(0.0, velocity.y * delta)
	if velocity.y >= 0.0 or not test_move(global_transform, motion):
		return
	for i in range(1, corner_nudge + 1):
		for side: float in [facing, -facing]:
			var shift := Vector2(i * side, 0.0)
			if (not test_move(global_transform, shift)
					and not test_move(global_transform.translated(shift), motion)):
				position += shift
				return


## Pulls the kiwi onto a ledge it barely missed.
func _climb_ledge(axis: float) -> bool:
	var into := -signf(get_wall_normal().x)
	var pushing := into == facing if _dashing > 0.0 else into == signf(axis)
	# The short wait lets the kiwi step off a ledge and steer back under it.
	if not pushing or is_on_floor() or velocity.y < 0.0 or _air_time < 0.2:
		return false
	for lift in range(1, climb_height + 1):
		var up := Vector2(0.0, -lift)
		if test_move(global_transform, up):
			return false
		if not test_move(global_transform.translated(up), Vector2(into * 3.0, 0.0)):
			position += Vector2(into * 3.0, -lift)
			velocity = Vector2(into * run_speed, 0.0)
			_dashing = 0.0
			climbed.emit()
			return true
	return false


func _by_depth(limits: Vector2) -> float:
	return lerpf(limits.x, limits.y, flight)


func _update_state(braking: bool) -> void:
	if _dashing > 0.0:
		state = State.DASH
	elif is_on_floor():
		state = State.RUN if absf(velocity.x) > 5.0 else State.IDLE
	elif braking:
		state = State.BRAKE
	elif _is_sliding():
		state = State.WALL
	else:
		state = State.RISE if velocity.y < 0.0 else State.FALL


func _touch_floor(distance: float) -> void:
	if not is_on_floor():
		return
	_stride += distance
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y < -0.7:
			var floor_body := hit.get_collider()
			if floor_body is Crumble:
				floor_body.crumble()
			if _stride >= 9.0:
				_stride = 0.0
				stepped.emit(global_position + Vector2(0, HALF_HEIGHT), floor_body)
			return
