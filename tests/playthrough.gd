extends Node
## Plays the game with simulated input. Run:
## godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn

var world: World
var kiwi: Kiwi
var failures := 0


func _ready() -> void:
	# Run before the kiwi, so it sees this frame's input.
	process_physics_priority = -10
	await _mechanics()
	await _leap_retry()
	await _full_run()
	print("RESULT: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(mini(failures, 1))


func _new_world() -> void:
	if world:
		world.queue_free()
		await world.tree_exited
	world = load("res://scenes/world.tscn").instantiate()
	add_child(world)
	kiwi = world.kiwi
	await _frames(10)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _release() -> void:
	for action: String in ["move_left", "move_right", "jump", "brake", "dash", "retry"]:
		Input.action_release(action)


func _place(x: float, y: float) -> void:
	_release()
	kiwi.respawn(Vector2(x, y))
	await _frames(5)


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


## Jump height in pixels when jump is held for `hold` frames.
func _jump_height(hold: int) -> float:
	await _place(-850, 0)
	var start := kiwi.position.y
	var top := start
	Input.action_press("jump")
	for i in 70:
		if i == hold:
			Input.action_release("jump")
		await _frames(1)
		top = minf(top, kiwi.position.y)
	return start - top


func _fall_speed_with(action: String) -> float:
	await _place(320, 5)
	await _frames(20)
	Input.action_press(action)
	await _frames(20)
	var speed := kiwi.velocity.y
	_release()
	return speed


func _mechanics() -> void:
	await _new_world()
	var full := await _jump_height(60)
	var short := await _jump_height(2)
	_check(full > 48 and full < 56, "full jump is about 52 px (%.1f)" % full)
	_check(short < full * 0.5, "tapped jump is shorter (%.1f)" % short)

	# Coyote time: walk off the step, then jump just after leaving it.
	await _place(-950, -24)
	Input.action_press("move_right")
	while kiwi.is_on_floor():
		await _frames(1)
	await _frames(3)
	await _tap("jump")
	_check(kiwi.velocity.y < 0, "coyote jump works")

	# Buffer: press just before landing.
	await _place(-850, -40)
	while kiwi.position.y < -18:
		await _frames(1)
	Input.action_press("jump")
	var rose := false
	for i in 15:
		await _frames(1)
		rose = rose or kiwi.velocity.y < -100
	_check(rose, "buffered jump works")

	_check(await _fall_speed_with("brake") > 300, "brake does nothing before it is unlocked")
	kiwi.unlock(Kiwi.Ability.BRAKE)
	_check(await _fall_speed_with("brake") <= 46, "brake slows a fall")
	await _place(320, 5)
	Input.action_press("brake")
	await _frames(100)
	_check(kiwi.velocity.y > 300, "brake runs out")

	await _place(100, 5)
	Input.action_press("dash")
	await _frames(3)
	_check(absf(kiwi.velocity.x) < 1, "dash does nothing before it is unlocked")
	kiwi.unlock(Kiwi.Ability.DASH)
	await _place(100, 5)
	kiwi.facing = 1.0
	await _tap("dash")
	_check(kiwi.velocity.x > 400 and kiwi.velocity.y == 0, "dash is fast and level")
	await _frames(20)
	await _tap("dash")
	_check(kiwi.velocity.x < 200, "only one dash per fall")
	await _place(-850, 0)
	_check(kiwi.dash_ready and kiwi.brake_left == kiwi.brake_time, "landing refreshes both")
	_release()


func _leap_retry() -> void:
	await _new_world()
	await _tap("retry")
	await _frames(40)
	_check(kiwi.position.x < -1100, "retry on the cliff returns to the start")
	await _place(20, -80)
	while not world.has_leapt:
		await _frames(1)
	await _frames(20)
	await _tap("retry")
	await _frames(40)
	_check(absf(kiwi.position.y - 1693) < 2, "retry mid-leap lands past it")
	kiwi.unlock(Kiwi.Ability.BRAKE)
	kiwi.hurt.emit()
	await _frames(40)
	_check(kiwi.has(Kiwi.Ability.BRAKE), "unlocks survive a retry")
	await _place(330, 2225)
	await _frames(40)
	_check(world.retries == 4 and absf(kiwi.position.y - 1693) < 2, "thorns cause a retry")

	# The first brake gap must need the brake.
	await _new_world()
	world.has_leapt = true
	await _place(520, 2880)
	await _leg("", Vector2(230, 2864), {jump = 401, expect_miss = true})
	_check(kiwi.position.y > 2864, "brake lesson cannot be skipped")
	await _needs("brake drop needs the brake", Vector2(200, 2864), Vector2(350, 3110),
			{via = [Vector2(110, 2869)]})
	kiwi.unlock(Kiwi.Ability.BRAKE)
	await _needs("dash jump needs the dash", Vector2(200, 3590), Vector2(515, 3560),
			{jump = 293, brake = true})
	await _needs("big gap needs more than the brake", Vector2(60, 4040), Vector2(470, 4040),
			{jump = 173, brake = true})
	kiwi.unlock(Kiwi.Ability.DASH)
	await _needs("big gap needs more than the dash", Vector2(60, 4040), Vector2(470, 4040),
			{jump = 173, dash = 0})


## Checks that a leg fails when tried without the full set of moves.
func _needs(what: String, from: Vector2, to: Vector2, opt: Dictionary) -> void:
	await _frames(40)
	await _place(from.x, from.y)
	opt.expect_miss = true
	_check(not await _leg(what + " (crossed without it)", to, opt), what)


## Steers to `to` (feet position). Options: via (points to pass first), jump
## (x to jump at), brake (hold it, below brake_y if given), dash (dash once below this y), expect_miss.
func _leg(label: String, to: Vector2, opt := {}) -> bool:
	var via: Array = opt.get("via", []).duplicate()
	var jumped := not opt.has("jump")
	var dashed := not opt.has("dash")
	var start_x := kiwi.position.x
	var retries := world.retries
	for i in 60 * 10:
		var feet := kiwi.position + Vector2(0, Kiwi.HALF_HEIGHT)
		while via and feet.y >= via[0].y:
			via.pop_front()
		var goal: Vector2 = via[0] if via else to
		var dx := goal.x - feet.x
		_hold("move_right", dx > 3)
		_hold("move_left", dx < -3)
		_hold("dash", false)
		if not jumped and (feet.x - opt.jump) * signf(opt.jump - start_x) >= 0:
			jumped = true
			Input.action_press("jump")
		elif kiwi.velocity.y >= 0 and jumped and not kiwi.is_on_floor():
			_hold("jump", false)
		_hold("brake", opt.get("brake", false) and via.is_empty()
				and feet.y > opt.get("brake_y", -INF))
		if (not dashed and via.is_empty() and jumped and not kiwi.is_on_floor()
				and kiwi.velocity.y >= 0 and feet.y > opt.dash):
			dashed = true
			Input.action_press("dash")
		await _frames(1)
		if world.retries > retries:
			break
		if (jumped and via.is_empty() and kiwi.is_on_floor()
				and absf(kiwi.position.y + Kiwi.HALF_HEIGHT - to.y) < 2
				and absf(kiwi.position.x - to.x) < 8):
			_release()
			await _frames(8)
			_check(true, label)
			return true
		if opt.get("expect_miss", false) and i > 150:
			break
	_release()
	if not opt.get("expect_miss", false):
		_check(false, "%s (at %s, retries %d)" % [label, kiwi.position, world.retries - retries])
		# Carry on from the target so one failure does not hide others.
		await _frames(40)
		await _place(to.x, to.y)
	return false


func _hold(action: String, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not down and Input.is_action_pressed(action):
		Input.action_release(action)


func _full_run() -> void:
	await _new_world()
	await _leg("step up", Vector2(-970, -24), {jump = -1020})
	await _leg("step down", Vector2(-900, 0))
	await _leg("hop the dip", Vector2(-670, 0), {jump = -768})
	await _leg("first ledge", Vector2(-560, -40), {jump = -625})
	await _leg("second ledge", Vector2(-400, -80), {jump = -462})
	await _leg("cliff edge", Vector2(-30, -80))
	await _leg("the leap", Vector2(250, 1700), {via = [Vector2(30, -70)]})
	var prints := world.tracks.prints.size()
	_check(prints > 50, "dust held tracks before the leap (%d)" % prints)
	for at in world.tracks.prints:
		if at.y > 100:
			_check(false, "track found below the cliff")
	await _leg("floor 2", Vector2(450, 1940), {via = [Vector2(515, 1705)]})
	await _leg("floor 3", Vector2(200, 2180), {via = [Vector2(285, 1945)]})
	await _leg("stone 1", Vector2(385, 2180), {jump = 292})
	await _leg("stone 2", Vector2(495, 2180), {jump = 402})
	await _leg("floor 4", Vector2(420, 2420), {via = [Vector2(545, 2185)]})
	await _leg("floor 5", Vector2(300, 2650), {via = [Vector2(320, 2425)]})
	await _leg("nest and feather", Vector2(120, 2650))
	_check(kiwi.has(Kiwi.Ability.BRAKE), "brake unlocked")
	await _leg("floor 6", Vector2(560, 2880), {via = [Vector2(470, 2655)]})
	await _leg("brake jump", Vector2(230, 2864), {jump = 401, brake = true})
	await _leg("brake drop", Vector2(350, 3110), {via = [Vector2(110, 2869)], brake = true, brake_y = 2910})
	await _leg("floor 8", Vector2(570, 3340), {via = [Vector2(420, 3115)]})
	await _leg("brake over thorns 1", Vector2(330, 3340), {jump = 496, brake = true})
	await _leg("brake over thorns 2", Vector2(135, 3340), {jump = 301, brake = true})
	await _leg("floor 9", Vector2(50, 3590), {via = [Vector2(80, 3345)]})
	await _leg("dash feather", Vector2(200, 3590))
	_check(kiwi.has(Kiwi.Ability.DASH), "dash unlocked")
	await _leg("dash jump", Vector2(515, 3560), {jump = 293, dash = 0})
	await _leg("dash drop", Vector2(270, 3800), {via = [Vector2(600, 3565)], brake = true, dash = 3670})
	await _leg("floor 11", Vector2(60, 4040), {via = [Vector2(170, 3805)]})
	await _leg("the big gap", Vector2(470, 4040), {jump = 173, brake = true, dash = 0})
	_check(world.retries == 0, "no retries so far")
	await _leg("the long fall", Vector2(320, 4940),
			{via = [Vector2(560, 4045), Vector2(480, 4262), Vector2(350, 4482), Vector2(480, 4702)]})
	_check(world.retries == 0, "whole route finished without a retry")
	_check(world.tracks.prints.size() == prints, "no tracks after the leap")
