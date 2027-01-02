class_name Kiwi
extends CharacterBody2D
## Movement only. Visuals read `state`, `facing` and `velocity`, and listen to
## the signals below. Nothing here depends on how the kiwi looks.

signal hurt
signal jumped
## The kiwi dashes `along`, and a piece of weight leaves `at` the other way.
## The world turns it into a Marrow.
signal kicked(at: Vector2, along: Vector2)
signal reached_for_weight
signal weight_changed
signal climbed
## `speed` is the fall speed at impact.
signal landed(speed: float)
signal respawned
signal unlocked(ability: Ability)
signal stepped(at: Vector2, floor_body: Object)

enum State { IDLE, RUN, RISE, FALL, BRAKE, KICK }
enum Ability { BRAKE, KICK }

const HALF_HEIGHT := 7.0
const MAX_WEIGHT := 3

@export_group("Run")
@export var run_speed := 156.0
@export var ground_accel := 2200.0
@export var ground_friction := 2600.0
## Used while running against the current motion, for crisp turns.
@export var ground_turn := 4000.0
## Speed above a run, from a dash, fades this slowly while it is steered along.
@export var ground_drag := 500.0
@export var air_drag := 260.0

@export_group("Jump")
@export var jump_speed := 347.0
@export var rise_gravity := 1155.0
@export var fall_gravity := 1440.0
## Share of upward speed kept when jump is released early.
@export var jump_cut := 0.45
@export var coyote_time := 0.1
@export var jump_buffer := 0.12
## Gravity is lighter near the top of a held jump, for finer aim.
@export var apex_speed := 48.0
@export var apex_gravity := 0.5
## How far a jump may slide sideways to clear a corner overhead.
@export var corner_nudge := 5
## A ledge missed by this much is climbed.
@export var climb_height := 10

@export_group("Air, shallow to deep")
@export var air_speed := Vector2(156, 256)
@export var air_accel := Vector2(1000, 2256)
@export var max_fall := Vector2(432, 312)

@export_group("Glide")
@export var brake_time := 0.58
@export var brake_fall_speed := 54.0
@export var brake_decel := 3456.0
## Share of air drag felt while gliding, so a dash can be stretched out.
@export var glide_drag := 0.3

@export_group("Weight")
@export var dash_speed := 430.0
@export var dash_time := 0.1
## Dashes stay within this angle of straight up, so never downwards.
@export_range(0, 90, 0.1, "radians_as_degrees") var dash_arc := PI / 3.0
## Share of upward speed kept when a dash ends. Sideways speed stays.
@export var dash_rise := 0.6
## A kick pressed this early, in a dash or just before leaving the ground,
## still counts.
@export var kick_buffer := 0.1
@export var kick_pose := 0.15
## Share of gravity and fall speed left once every piece is gone.
@export var light_gravity := 0.65
@export var light_fall := 0.6
## At full weight, landing this fast breaks weak floors.
@export var smash_speed := 250.0
## Wind cannot lift the kiwi faster than this.
@export var wind_lift := 204.0

@export_group("Retry")
## Fire stays harmless for this long after a retry.
@export var respawn_grace := 0.3

## 0 near the surface, 1 at the bottom. The world sets this from depth.
var flight := 0.0
## True on the cliff, where a kiwi left alone cannot keep still.
var restless := true
var state := State.IDLE
var facing := 1.0
var abilities: Dictionary[Ability, bool] = {}
var brake_left := 0.0
## Pieces of weight still carried.
var weight := MAX_WEIGHT
## Wind zones add to this every frame. It is spent on the next move.
var wind := Vector2.ZERO

var _dash := Vector2.ZERO
var _dashing := 0.0
var _kick_wish := 0.0

var _coyote := 0.0
var _buffer := 0.0
var _kicking := 0.0
var _jumping := false
var _stride := 0.0
var _untouchable := 0.0
var _air_time := 0.0


func _physics_process(delta: float) -> void:
	# Sticks give full speed too, so a jump always covers the same ground.
	var axis := signf(Input.get_axis("move_left", "move_right"))
	if axis != 0.0:
		facing = axis

	_coyote -= delta
	_buffer -= delta
	_untouchable -= delta
	_air_time += delta
	_kicking -= delta
	_kick_wish -= delta
	if Input.is_action_just_pressed("kick"):
		_kick_wish = kick_buffer
	if is_on_floor():
		_air_time = 0.0
		_coyote = coyote_time
		_jumping = false
		brake_left = brake_time
	if Input.is_action_just_pressed("jump"):
		_buffer = jump_buffer

	var braking := false
	if _dashing > 0.0:
		_carry_dash(delta)
	else:
		_steer(axis, delta)
		if _buffer > 0.0 and _coyote > 0.0:
			_jump()
		elif _wants_kick():
			_kick()
		else:
			braking = _fall(delta)
	if is_on_floor() and Input.is_action_just_pressed("kick"):
		reached_for_weight.emit()
	wind = Vector2.ZERO

	_slip_past_corner(delta)
	var x_before := position.x
	var fall_speed := velocity.y
	var was_airborne := not is_on_floor()
	move_and_slide()
	if was_airborne and is_on_floor():
		_land(fall_speed)
	if is_on_wall():
		_climb_ledge(axis)
	_update_state(braking)
	_touch_floor(absf(position.x - x_before))


## True just after a retry. Fire respects this; thorns do not.
func is_untouchable() -> bool:
	return _untouchable > 0.0


func has(ability: Ability) -> bool:
	return abilities.get(ability, false)


func unlock(ability: Ability) -> void:
	if has(ability):
		return
	abilities[ability] = true
	brake_left = brake_time
	unlocked.emit(ability)


## Puts the kiwi's feet at `at`, at rest. Abilities are kept.
func respawn(at: Vector2, pieces := MAX_WEIGHT) -> void:
	global_position = at - Vector2(0, HALF_HEIGHT)
	velocity = Vector2.ZERO
	state = State.IDLE
	_coyote = 0.0
	_buffer = 0.0
	_kicking = 0.0
	_kick_wish = 0.0
	_dashing = 0.0
	_untouchable = respawn_grace
	wind = Vector2.ZERO
	_jumping = false
	brake_left = brake_time
	set_weight(pieces)
	reset_physics_interpolation()
	respawned.emit()


func set_weight(value: int) -> void:
	value = clampi(value, 0, MAX_WEIGHT)
	if value > weight:
		# The press that took a piece must not also throw it away.
		_kick_wish = 0.0
	if value != weight:
		weight = value
		weight_changed.emit()


## 0 at full weight, 1 with nothing left to give.
func lightness() -> float:
	return 1.0 - float(weight) / MAX_WEIGHT


func _wants_kick() -> bool:
	return _kick_wish > 0.0 and can_dash()


func is_dashing() -> bool:
	return _dashing > 0.0


func can_dash() -> bool:
	return has(Ability.KICK) and weight > 0 and not is_on_floor()


## Where a dash would go now: towards the pointer, held inside the arc.
func dash_direction() -> Vector2:
	var aim := Controls.aim(self)
	var turn := clampf(Vector2.UP.angle_to(aim), -dash_arc, dash_arc)
	return Vector2.UP.rotated(turn)


## Trades one piece of weight for a dash.
func _kick() -> void:
	_kick_wish = 0.0
	set_weight(weight - 1)
	var along := dash_direction()
	_dash = along * dash_speed
	# Speed already carried the same way is never lost.
	if velocity.x * _dash.x > 0.0 and absf(velocity.x) > absf(_dash.x):
		_dash.x = velocity.x
	if absf(along.x) > 0.1:
		facing = signf(along.x)
	velocity = _dash
	_dashing = dash_time
	_coyote = 0.0
	_jumping = false
	_kicking = kick_pose
	kicked.emit(global_position, along)


## A dash runs straight, then hands its speed back to the kiwi.
func _carry_dash(delta: float) -> void:
	_dashing -= delta
	if is_on_ceiling():
		_dash.y = 0.0
	if is_on_wall():
		_dash.x = 0.0
	velocity = _dash
	if _dashing <= 0.0 or is_on_floor():
		_dashing = 0.0
		velocity.y *= dash_rise


func _land(speed: float) -> void:
	landed.emit(speed)
	var floor_body := _floor_body()
	if floor_body is WeakFloor:
		if weight == MAX_WEIGHT and speed >= smash_speed:
			floor_body.smash()
			velocity.y = speed
		else:
			floor_body.knock()


func _steer(axis: float, delta: float) -> void:
	if is_on_floor():
		var rate := ground_accel if axis != 0.0 else ground_friction
		if axis * velocity.x < 0.0:
			rate = ground_turn
		elif axis * velocity.x > run_speed:
			rate = ground_drag
		velocity.x = move_toward(velocity.x, axis * run_speed, rate * delta)
	else:
		var rate := _by_depth(air_accel)
		if axis * velocity.x > _by_depth(air_speed) or axis == 0.0 and absf(velocity.x) > _by_depth(air_speed):
			rate = air_drag * (glide_drag if state == State.BRAKE else 1.0)
		velocity.x = move_toward(
				velocity.x, axis * _by_depth(air_speed) + wind.x * lightness(), rate * delta)


func _jump() -> void:
	velocity.y = -jump_speed
	_buffer = 0.0
	_coyote = 0.0
	_jumping = true
	jumped.emit()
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
	if _jumping and absf(velocity.y) < apex_speed:
		gravity *= apex_gravity
	gravity *= lerpf(1.0, light_gravity, lightness())
	var limit := _by_depth(max_fall) * lerpf(1.0, light_fall, lightness())
	if velocity.y > -wind_lift:
		velocity.y += wind.y * lightness() * delta
	# A kiwi that grows lighter eases to its new speed instead of snapping.
	if velocity.y > limit:
		velocity.y = move_toward(velocity.y, limit, gravity * delta)
	else:
		velocity.y = minf(velocity.y + gravity * delta, limit)
	return false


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
func _climb_ledge(axis: float) -> void:
	var into := -signf(get_wall_normal().x)
	var pushing := into == signf(axis)
	# The short wait lets the kiwi step off a ledge and steer back under it.
	if not pushing or is_on_floor() or velocity.y < 0.0 or _air_time < 0.14:
		return
	for lift in range(1, climb_height + 1):
		var up := Vector2(0.0, -lift)
		if test_move(global_transform, up):
			return
		if not test_move(global_transform.translated(up), Vector2(into * 3.0, 0.0)):
			position += Vector2(into * 3.0, -lift)
			velocity = Vector2(into * run_speed, 0.0)
			climbed.emit()
			return


func _by_depth(limits: Vector2) -> float:
	return lerpf(limits.x, limits.y, flight)


func _update_state(braking: bool) -> void:
	if is_on_floor():
		state = State.RUN if absf(velocity.x) > 5.0 else State.IDLE
	elif braking:
		state = State.BRAKE
	elif _kicking > 0.0:
		state = State.KICK
	else:
		state = State.RISE if velocity.y < 0.0 else State.FALL


func _touch_floor(distance: float) -> void:
	if not is_on_floor():
		return
	_stride += distance
	var floor_body := _floor_body()
	if floor_body is Crumble:
		floor_body.crumble()
	if _stride >= 9.0 and floor_body:
		_stride = 0.0
		stepped.emit(global_position + Vector2(0, HALF_HEIGHT), floor_body)


func _floor_body() -> Object:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y < -0.7:
			return hit.get_collider()
	return null
