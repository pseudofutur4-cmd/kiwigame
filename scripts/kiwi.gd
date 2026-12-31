class_name Kiwi
extends CharacterBody2D
## Movement only. KiwiVisual reads `state`, `facing` and `velocity` to draw.

signal hurt
signal unlocked(ability: Ability)
signal stepped(at: Vector2, floor_body: Object)

enum State { IDLE, RUN, RISE, FALL, BRAKE, DASH }
enum Ability { BRAKE, DASH }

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

@export_group("Air, shallow to deep")
@export var air_speed := Vector2(130, 180)
@export var air_accel := Vector2(650, 1200)
@export var max_fall := Vector2(360, 300)

@export_group("Brake")
@export var brake_time := 0.7
@export var brake_fall_speed := 45.0
@export var brake_decel := 2400.0

@export_group("Dash")
@export var dash_speed := 420.0
@export var dash_time := 0.2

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


func _physics_process(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	if axis != 0.0 and _dashing <= 0.0:
		facing = signf(axis)

	_coyote -= delta
	_buffer -= delta
	if is_on_floor():
		_coyote = coyote_time
		_jumping = false
		_refresh_air_moves()
	if Input.is_action_just_pressed("jump"):
		_buffer = jump_buffer

	if _wants_dash():
		dash_ready = false
		_dashing = dash_time
		_coyote = 0.0
		_jumping = false

	var braking := false
	if _dashing > 0.0:
		_dash(delta)
	else:
		_steer(axis, delta)
		if _buffer > 0.0 and _coyote > 0.0:
			_jump()
		else:
			braking = _fall(delta)

	var x_before := position.x
	move_and_slide()
	if is_on_wall():
		_dashing = 0.0
	_update_state(braking)
	_leave_steps(absf(position.x - x_before))


func has(ability: Ability) -> bool:
	return abilities.get(ability, false)


func unlock(ability: Ability) -> void:
	if has(ability):
		return
	abilities[ability] = true
	_refresh_air_moves()
	unlocked.emit(ability)


## Puts the kiwi's feet at `at`, at rest. Abilities are kept.
func respawn(at: Vector2) -> void:
	global_position = at - Vector2(0, HALF_HEIGHT)
	velocity = Vector2.ZERO
	state = State.IDLE
	_coyote = 0.0
	_buffer = 0.0
	_dashing = 0.0
	_jumping = false
	_refresh_air_moves()
	reset_physics_interpolation()


func _refresh_air_moves() -> void:
	brake_left = brake_time
	dash_ready = true


func _wants_dash() -> bool:
	return (Input.is_action_just_pressed("dash") and has(Ability.DASH)
			and dash_ready and _dashing <= 0.0 and not is_on_floor())


func _dash(delta: float) -> void:
	_dashing -= delta
	velocity = Vector2(facing * dash_speed, 0.0)
	if _dashing <= 0.0:
		velocity.x = facing * _by_depth(air_speed)


func _steer(axis: float, delta: float) -> void:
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
	# A buffered tap that was already released is still a short hop.
	if not Input.is_action_pressed("jump"):
		_cut_jump()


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
	velocity.y = minf(velocity.y + gravity * delta, _by_depth(max_fall))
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
	else:
		state = State.RISE if velocity.y < 0.0 else State.FALL


func _leave_steps(distance: float) -> void:
	if not is_on_floor():
		return
	_stride += distance
	if _stride < 9.0:
		return
	_stride = 0.0
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y < -0.7:
			stepped.emit(global_position + Vector2(0, HALF_HEIGHT), hit.get_collider())
			return
