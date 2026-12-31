extends Node
## Plays the game with simulated input. Run:
## godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn
## Add "-- run" to run one part (moves, retries, nests, dangers, run, rooms1, rooms2,
## claws, sprites).

var world: World
var kiwi: Kiwi
var failures := 0


func _ready() -> void:
	# Run before the kiwi, so it sees this frame's input.
	process_physics_priority = -10
	var parts := {
		"moves": _mechanics, "retries": _leap_retry, "nests": _nests, "dangers": _moves_and_dangers,
		"run": _full_run, "rooms1": _deep_rooms.bind(1), "rooms2": _deep_rooms.bind(2),
		"claws": _claws, "sprites": _sprites,
	}
	# Parts are independent, so they can run side by side in separate processes.
	var chosen := OS.get_cmdline_user_args()
	for part: String in parts:
		if chosen.is_empty() or part in chosen:
			await parts[part].call()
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
	for action: String in ["move_left", "move_right", "jump", "brake", "dash", "dive", "retry"]:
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
	_check(full > 50 and full < 58, "full jump is about 55 px (%.1f)" % full)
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


## Every nest must wake wherever the kiwi stands on its floor, and hold.
func _nests() -> void:
	for side in 2:
		await _new_world()
		world.has_leapt = true
		var missed: Array[String] = []
		for nest: Checkpoint in world.get_node("Checkpoints").get_children():
			var at := nest.global_position
			await _place(at.x + (nest.span.x + 8 if side == 0 else nest.span.y - 8), at.y)
			var woke := nest.active
			world.retry()
			await _frames(30)
			if not woke or absf(kiwi.position.x - at.x) > 2 or absf(kiwi.position.y + 7 - at.y) > 2:
				missed.append(nest.name)
		_check(missed.is_empty(), "nests wake from the %s of their floor %s"
				% ["left" if side == 0 else "right", missed])
	# Hints must stay readable for a kiwi standing at the nearest nest.
	await _place(600, 5620)
	await _frames(60)
	var shown := 0
	var top := world.camera.position.y - world.get_viewport_rect().size.y / 2.0
	for hint: Whisper in world.get_node("Whispers").get_children():
		if hint.modulate.a > 0.9 and hint.global_position.y > top + 4:
			shown += 1
	_check(shown == 2, "fire hint stays on screen after landing (%d lines)" % shown)


func _moves_and_dangers() -> void:
	await _new_world()
	world.has_leapt = true
	# Brake is still locked here, so this is a plain fall.
	var normal := await _fall_speed_with("brake")
	_check(await _fall_speed_with("dive") > normal + 40, "dive is faster than falling")

	# Falling against the stone with feet just under its top.
	kiwi.respawn(Vector2(352, 2150))
	while kiwi.position.y + Kiwi.HALF_HEIGHT < 2179:
		await _frames(1)
	kiwi.velocity.x = 150
	Input.action_press("move_right")
	await _frames(25)
	_release()
	await _frames(5)
	_check(world.retries == 0 and kiwi.is_on_floor() and kiwi.position.x > 353,
			"a barely missed ledge is climbed")

	# Rise into the edge of floor 9's lip: 4 px of overlap should slide past.
	await _place(562, 3545 + 24 + 40)
	kiwi.velocity.y = -280
	await _frames(12)
	_check(kiwi.position.y < 3569, "a clipped corner is slipped past")

	kiwi.unlock(Kiwi.Ability.DASH)
	await _place(430, 5590)
	await _frames(22)
	_check(world.retries == 0, "standing beside fire is safe")
	await _place(420, 5590)
	kiwi.facing = 1.0
	await _tap("dash")
	await _frames(12)
	_check(world.retries == 0 and kiwi.position.x > 486, "a dash passes through fire")
	await _place(440, 5620)
	Input.action_press("move_right")
	await _frames(40)
	_check(world.retries == 1, "walking into fire hurts")
	_release()
	await _frames(40)

	await _place(340, 2216)
	kiwi.facing = 1.0
	await _tap("dash")
	await _frames(20)
	_check(world.retries == 2, "a dash does not beat thorns")
	await _frames(40)

	var ledge: Crumble = world.get_node("Terrain/Crumbling/Crumble")
	await _place(360, 5170)
	await _frames(15)
	_check(ledge.is_solid() and kiwi.is_on_floor(), "crumbling ledge holds briefly")
	await _frames(30)
	_check(not ledge.is_solid(), "crumbling ledge gives way")
	world.retry()
	await _frames(20)
	_check(ledge.is_solid(), "retry restores ledges")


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
	await _leg("", Vector2(230, 2864), {jump = 411, expect_miss = true})
	_check(kiwi.position.y > 2864, "brake lesson cannot be skipped")
	await _needs("brake drop needs the brake", Vector2(200, 2864), Vector2(350, 3110),
			{via = [Vector2(110, 2869)]})
	kiwi.unlock(Kiwi.Ability.BRAKE)
	await _needs("dash jump needs the dash", Vector2(200, 3590), Vector2(515, 3545),
			{jump = 283, brake = true})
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
## (x to jump at), brake (hold it, below brake_y if given), dash (dash once below this y),
## wait_for (flame jets to slide past), bounce (number of wall jumps on the way), dash_again (dash again left of this x), expect_miss, quiet.
func _leg(label: String, to: Vector2, opt := {}) -> bool:
	var via: Array = opt.get("via", []).duplicate()
	var jumped := not opt.has("jump")
	var dashed := not opt.has("dash")
	var bounces: int = opt.get("bounce", 0)
	var heading := 0.0
	var settle := 0
	var start_x := kiwi.position.x
	var retries := world.retries
	for i in 60 * 10:
		var feet := kiwi.position + Vector2(0, Kiwi.HALF_HEIGHT)
		while via and feet.y >= via[0].y:
			via.pop_front()
		var goal: Vector2 = via[0] if via else to
		var dx := goal.x - feet.x
		settle -= 1
		if opt.has("wait_for") and via.is_empty():
			dx = -100.0 if _should_slide(opt.wait_for) else 0.0
		if bounces > 0 and heading != 0.0:
			dx = heading * 100.0
		_hold("move_right", dx > 3)
		_hold("move_left", dx < -3)
		_hold("dash", false)
		if not jumped and (feet.x - opt.jump) * signf(opt.jump - start_x) >= 0:
			jumped = true
			Input.action_press("jump")
		elif kiwi.velocity.y >= 0 and jumped and settle <= 0 and not kiwi.is_on_floor():
			_hold("jump", false)
		if bounces > 0 and jumped and settle <= 0 and kiwi.velocity.y > -80.0:
			var side := kiwi.wall_side()
			if side != 0.0 and side != kiwi._last_wall:
				if Input.is_action_pressed("jump"):
					Input.action_release("jump")
				else:
					Input.action_press("jump")
					# Give the kiwi time to react before judging the next move.
					settle = 3
					bounces -= 1
					heading = -side
		_hold("brake", opt.get("brake", false) and via.is_empty()
				and feet.y > opt.get("brake_y", -INF))
		if (not dashed and via.is_empty() and jumped and not kiwi.is_on_floor()
				and kiwi.velocity.y >= 0 and feet.y > opt.dash):
			dashed = true
			Input.action_press("dash")
		elif dashed and feet.x < opt.get("dash_again", -INF) and kiwi.dash_ready:
			# Once only: pressing again every frame never counts as a new press.
			opt.erase("dash_again")
			Input.action_press("dash")
		await _frames(1)
		if world.retries > retries:
			break
		if (jumped and via.is_empty() and kiwi.is_on_floor()
				and absf(kiwi.position.y + Kiwi.HALF_HEIGHT - to.y) < 2
				and absf(kiwi.position.x - to.x) < 8):
			_release()
			await _frames(8)
			if not opt.get("quiet", false):
				_check(true, label)
			return true
		if opt.get("expect_miss", false) and i > 150 + 250 * int(opt.get("quiet", false)):
			break
	_release()
	if not opt.get("expect_miss", false):
		_check(false, "%s (at %s, retries %d)" % [label, kiwi.position, world.retries - retries])
		# Carry on from the target so one failure does not hide others.
		await _frames(40)
		await _place(to.x, to.y)
	return false


## True when falling freely would meet the next jet while it burns.
func _should_slide(jets: Array) -> bool:
	for jet: FlameJet in jets:
		var top := jet.global_position.y - kiwi.position.y - Kiwi.HALF_HEIGHT
		var bottom := top + jet.size.y + Kiwi.HALF_HEIGHT * 2.0
		if bottom < 0.0:
			continue
		var enter := fposmod(jet._time + maxf(top, 0.0) / 260.0 - 0.05, jet.on_time + jet.off_time)
		return top < 100.0 and enter + (bottom - maxf(top, 0.0)) / 260.0 + 0.1 > jet.off_time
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
	await _leg("brake jump", Vector2(230, 2864), {jump = 411, brake = true})
	await _leg("brake drop", Vector2(350, 3110), {via = [Vector2(110, 2869)], brake = true, brake_y = 2910})
	await _leg("floor 8", Vector2(570, 3340), {via = [Vector2(420, 3115)]})
	await _leg("brake over thorns 1", Vector2(330, 3340), {jump = 496, brake = true})
	await _leg("brake over thorns 2", Vector2(135, 3340), {jump = 301, brake = true})
	await _leg("floor 9", Vector2(50, 3590), {via = [Vector2(80, 3345)]})
	await _leg("dash feather", Vector2(200, 3590))
	_check(kiwi.has(Kiwi.Ability.DASH), "dash unlocked")
	await _leg("dash jump", Vector2(515, 3545), {jump = 283, dash = 0})
	_check(world.get_node("Checkpoints/DashDrop").active, "nest after the dash gap wakes")
	await _leg("dash drop", Vector2(270, 3800), {via = [Vector2(600, 3550)], brake = true, dash = 3690})
	await _leg("floor 11", Vector2(60, 4040), {via = [Vector2(170, 3805)]})
	await _leg("the big gap", Vector2(470, 4040), {jump = 173, brake = true, dash = 0})
	_check(world.retries == 0, "no retries so far")
	await _leg("the long fall", Vector2(320, 4940),
			{via = [Vector2(560, 4045), Vector2(480, 4262), Vector2(350, 4482), Vector2(480, 4702)]})
	await _leg("tired ground", Vector2(600, 5170), {via = [Vector2(560, 4945)]})
	_check(world.retries == 0, "whole route finished without a retry")
	_check(world.tracks.prints.size() == prints, "no tracks after the leap")


func _claws() -> void:
	await _new_world()
	world.has_leapt = true
	# Beside the bare cliff face, well above any floor.
	await _place(20, 700)
	Input.action_press("move_left")
	await _frames(35)
	await _tap("jump")
	_check(kiwi.velocity.y > 200, "walls do nothing before the claws")
	kiwi.unlock(Kiwi.Ability.CLAWS)
	await _place(20, 900)
	Input.action_press("move_left")
	await _frames(25)
	_check(kiwi.state == Kiwi.State.WALL and kiwi.velocity.y <= 71, "leaning on a wall slows a fall")
	Input.action_press("jump")
	await _frames(2)
	_check(kiwi.velocity.y < -200 and kiwi.velocity.x > 100, "a wall jump pushes up and away")
	Input.action_release("jump")
	await _frames(25)
	Input.action_press("jump")
	await _frames(2)
	_check(kiwi.velocity.y > -50, "the same wall cannot be climbed alone")
	_release()

	# A dash pressed just before a mote refills it still counts.
	kiwi.unlock(Kiwi.Ability.DASH)
	await _place(500, 6000)
	kiwi.dash_ready = false
	Input.action_press("dash")
	await _frames(3)
	kiwi.refresh_air_moves()
	await _frames(2)
	_check(kiwi.state == Kiwi.State.DASH, "an early dash press is remembered")
	_release()

	await _new_world()
	world.has_leapt = true
	kiwi.unlock(Kiwi.Ability.BRAKE)
	kiwi.unlock(Kiwi.Ability.DASH)
	await _needs("claw lesson needs the claws", Vector2(375, 7520), Vector2(480, 7520),
			{jump = 380, brake = true, dash = 0})
	kiwi.unlock(Kiwi.Ability.CLAWS)
	await _room("claw lesson", "ClawLesson", [
		[Vector2(375, 7520), {}], [Vector2(480, 7520), {jump = 380, bounce = 2}],
		[Vector2(600, 7760), {via = [Vector2(600, 7525)]}]])
	await _room("chimney", "Chimney", [[Vector2(200, 7760), {jump = 436, bounce = 2}]])
	var jets: Array = world.get_node("Terrain/Claws").get_children().filter(
			func(node: Node) -> bool: return node is FlameJet)
	await _room("slide", "Slide", [
		[Vector2(8, 8300), {via = [Vector2(10, 7800)], wait_for = jets}]])


## Real art is optional. Without it the shapes stay; with it, states map to names.
func _sprites() -> void:
	await _new_world()
	var visual: KiwiVisual = kiwi.get_node("Visual")
	var frames := SpriteFrames.new()
	for title: String in ["idle", "run", "jump", "fall"]:
		frames.add_animation(title)
		frames.add_frame(title, PlaceholderTexture2D.new())
	visual.use_frames(frames)
	await _frames(5)
	_check(visual.sprite.animation == &"idle", "sprite shows idle")
	Input.action_press("move_right")
	await _frames(10)
	_check(visual.sprite.animation == &"run", "sprite shows run")
	_release()
	kiwi.unlock(Kiwi.Ability.DASH)
	await _place(200, 5)
	await _tap("dash")
	await _frames(2)
	_check(visual.sprite.animation == &"fall", "missing dash art falls back to fall")
	_release()
	visual.use_frames(null)
	_check(visual.sprite == null, "shapes return without art")


## Rooms with moving dangers. Each is tried from its nest at several moments,
## so the count is a rough difficulty reading. At least two must succeed.
func _deep_rooms(part: int) -> void:
	await _new_world()
	world.has_leapt = true
	kiwi.unlock(Kiwi.Ability.BRAKE)
	kiwi.unlock(Kiwi.Ability.DASH)
	if part == 1:
		await _upper_rooms()
	else:
		await _lower_rooms()


func _upper_rooms() -> void:
	await _room("crumble run", "CrumbleRun", [
		[Vector2(360, 5170), {jump = 422}], [Vector2(260, 5170), {jump = 336}],
		[Vector2(160, 5170), {jump = 236}], [Vector2(60, 5390), {via = [Vector2(105, 5175)]}]])
	await _room("crumble back", "CrumbleBack", [
		[Vector2(225, 5390), {jump = 104}], [Vector2(375, 5390), {jump = 244}],
		[Vector2(530, 5390), {jump = 394}], [Vector2(600, 5620), {via = [Vector2(600, 5395)]}]])
	await _room("first flame", "FirstFlame", [
		[Vector2(425, 5620), {jump = 575, dash = 0}], [Vector2(240, 5620), {jump = 416, dash = 0}],
		[Vector2(60, 5850), {via = [Vector2(180, 5625)]}]])
	await _room("jets", "Jets", [
		[Vector2(260, 5850), {jump = 134}], [Vector2(430, 5850), {jump = 294}],
		[Vector2(605, 6080), {via = [Vector2(590, 5855)]}]])


func _lower_rooms() -> void:
	await _room("motes", "Motes", [
		[Vector2(130, 6080), {jump = 566, brake = true, dash = 0, dash_again = 300}],
		[Vector2(40, 6310), {via = [Vector2(50, 6085)]}]])
	await _room("cinders", "Cinders", [
		[Vector2(75, 6310), {wait = 50}], [Vector2(175, 6310), {wait = 50}],
		[Vector2(290, 6310), {jump = 180, wait = 50}], [Vector2(455, 6310), {jump = 380, wait = 50}],
		[Vector2(525, 6310), {}]])
	await _room("the plunge", "Plunge", [
		[Vector2(320, 7520), {brake = false, via = [Vector2(590, 6315), Vector2(430, 6562),
			Vector2(230, 6802), Vector2(350, 7042), Vector2(150, 7282)]}]])


func _room(label: String, nest: String, legs: Array) -> void:
	var checkpoint: Checkpoint = world.get_node("Checkpoints/" + nest)
	var wins := 0
	const TRIES := 12
	for attempt in TRIES:
		_release()
		world._spawn = checkpoint.global_position
		world.retry()
		await _frames(40 + attempt * 11)
		var won := true
		for leg: Array in legs:
			var opt: Dictionary = leg[1].duplicate()
			opt.expect_miss = true
			opt.quiet = true
			if not await _leg(label, leg[0], opt):
				if attempt < 3:
					print("      %s try %d stopped at %s" % [label, attempt, kiwi.position])
				won = false
				break
			await _frames(opt.get("wait", 0))
		wins += int(won)
	_check(wins >= 2, "%s: %d of %d simple attempts succeed" % [label, wins, TRIES])
