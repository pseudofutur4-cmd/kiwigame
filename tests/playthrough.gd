extends Node
## Plays the game with simulated input. Run:
## godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn
## Add "-- run" to run one part (moves, retries, nests, dangers, run, rooms1, rooms2,
## weight, sprites, art, journey). A number after "journey" delays each room's start.

var world: World
var kiwi: Kiwi
var failures := 0
var _untouched: Array[Vector2] = []
## Pieces lying in a fresh world.
var loose := 0


func _ready() -> void:
	# Run before the kiwi, so it sees this frame's input.
	process_physics_priority = -10
	var parts := {
		"moves": _mechanics, "retries": _leap_retry, "nests": _nests, "dangers": _moves_and_dangers,
		"run": _full_run, "rooms1": _deep_rooms.bind(1), "rooms2": _deep_rooms.bind(2),
		"weight": _weight, "dash": _dash, "sprites": _sprites, "art": _art, "hollow": _hollow,
		"journey": _journey,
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
	loose = world._pieces().size()


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _release() -> void:
	for action: String in ["move_left", "move_right", "jump", "brake", "kick", "look_down", "retry"]:
		Input.action_release(action)
	# Nobody is pointing anywhere, so a kick goes straight up.
	Controls.pointer = Vector2.INF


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
	_check(await _fall_speed_with("brake") <= 55, "brake slows a fall")
	await _place(320, 5)
	Input.action_press("brake")
	await _frames(100)
	_check(kiwi.velocity.y > 300, "brake runs out")

	await _place(-850, 0)
	_check(kiwi.brake_left == kiwi.brake_time, "landing refreshes the brake")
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
	await _place(530, 5390)
	await _frames(60)
	var shown := 0
	var view := world.get_viewport_rect().size / world.camera.zoom
	var top := world.camera.position.y - view.y / 2.0
	for hint: Whisper in world.get_node("Whispers").get_children():
		if hint.modulate.a > 0.9 and hint.global_position.y > top + 4:
			shown += 1
	_check(shown == 1, "fire hint stays on screen after landing (%d lines)" % shown)
	# The same at every nest, in both directions.
	var cut := await _cut_off()
	_check(cut.is_empty(), "the kiwi and every hint fit the view at every nest %s" % [cut])
	await _place(250, 1700)
	await _frames(60)
	var before := world.camera.position.y
	Input.action_press("look_down")
	await _frames(60)
	_check(world.camera.position.y + view.y / 2.0 > 1940 + 20, "looking down on the ground shows the next floor")
	_release()
	await _frames(60)
	_check(absf(world.camera.position.y - before) < 2, "and letting go looks back")
	await _mouse_pan()


## Every hint that does not fit the view from its nest. 4 px is the label's
## padding.
func _cut_off() -> Array[String]:
	var view := world.get_viewport_rect().size / world.camera.zoom
	var cut: Array[String] = []
	for nest: Checkpoint in world.get_node("Checkpoints").get_children():
		await _place(nest.global_position.x, nest.global_position.y)
		await _frames(150)
		var seen := Rect2(world.camera.get_screen_center_position() - view / 2.0, view)
		if not seen.grow(-10).has_point(kiwi.position):
			cut.append("kiwi at " + nest.name)
		for hint: Whisper in world.get_node("Whispers").get_children():
			if hint.modulate.a < 0.9:
				continue
			var wide := hint.get_theme_font("font").get_string_size(hint.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, hint.get_theme_font_size("font_size")).x
			var words := Rect2(hint.global_position + Vector2((hint.size.x - wide) / 2.0, 4),
					Vector2(wide, hint.size.y - 8))
			if not seen.encloses(words):
				cut.append("%s: %s" % [nest.name, hint.text])
	return cut


func _point(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = (at + Vector2.ONE) / 2.0 * world.get_viewport_rect().size
	world.get_viewport().push_input(motion, true)


## The view follows the mouse, keeps the kiwi in sight, and comes back.
func _mouse_pan() -> void:
	var view := world.get_viewport_rect().size / world.camera.zoom
	for spot: Vector2 in [Vector2(-600, 0), Vector2(-12, -80), Vector2(250, 1700), Vector2(20, 2180), Vector2(620, 7760)]:
		await _place(spot.x, spot.y)
		_point(Vector2.ZERO)
		await _frames(90)
		var rest := world.camera.position
		var lost := false
		var least := INF
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.ONE, -Vector2.ONE, Vector2(1, -1), Vector2(-1, 1)]:
			_point(way)
			await _frames(60)
			var moved := world.camera.position - rest
			least = minf(least, moved.dot(way))
			if not Rect2(world.camera.position - view / 2.0, view).grow(-15).has_point(kiwi.position):
				lost = true
		_check(not lost and least > -1.0, "mouse pan keeps the kiwi in view at %s" % spot)
		_point(Vector2.ZERO)
		await _frames(90)
		_check(world.camera.position.distance_to(rest) < 1.0, "the view comes back at %s" % spot)
	await _place(320, 1700)
	await _frames(90)
	var middle := world.camera.position
	_point(Vector2.RIGHT)
	await _frames(90)
	_check(world.camera.position.x > middle.x + 60, "the mouse pans the view its way")
	_point(Vector2.DOWN)
	await _frames(90)
	_check(world.camera.position.y > middle.y + 20, "and downwards")
	var above := kiwi.position.y - world.camera.position.y + world.get_viewport_rect().size.y / world.camera.zoom.y / 2.0
	_check(above > 40, "but leaves room over the kiwi to dash into (%d px)" % above)
	_point(Vector2(0.1, 0.05))
	await _frames(90)
	_check(world.camera.position.distance_to(middle) < 1.0, "a mouse near the centre does nothing")
	_point(Vector2.RIGHT)
	await _frames(30)
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_DPAD_UP
	world.get_viewport().push_input(press, true)
	await _frames(120)
	_check(world.camera.position.distance_to(middle) < 1.0, "a controller takes the view back from the mouse")


func _moves_and_dangers() -> void:
	await _new_world()
	world.has_leapt = true
	# Brake is still locked here, so this is a plain fall.
	var normal := await _fall_speed_with("brake")
	_check(absf(await _fall_speed_with("look_down") - normal) < 1, "nothing speeds up a fall")

	# Falling against the stone with feet just under its top.
	kiwi.respawn(Vector2(352, 2150))
	while kiwi.position.y + Kiwi.HALF_HEIGHT < 2179:
		await _frames(1)
	kiwi.velocity.x = 150
	Input.action_press("move_right")
	await _frames(12)
	_release()
	await _frames(5)
	_check(world.retries == 0 and kiwi.is_on_floor() and kiwi.position.x > 353,
			"a barely missed ledge is climbed")

	# Rise into the edge of floor 9's lip: 4 px of overlap should slide past.
	await _place(562, 3545 + 24 + 40)
	kiwi.velocity.y = -336
	await _frames(12)
	_check(kiwi.position.y < 3569, "a clipped corner is slipped past")

	await _place(545, 5620)
	await _frames(40)
	_check(world.retries == 0, "standing beside fire is safe")
	Input.action_press("move_right")
	for i in 30:
		if world.retries == 0:
			await _frames(1)
	_release()
	_check(world.retries == 1, "walking into fire hurts")
	await _frames(40)
	kiwi.unlock(Kiwi.Ability.KICK)
	await _place(600, 5400)
	await _tap("kick")
	await _frames(120)
	_check(world.retries == 1 and kiwi.is_on_floor(), "weight down the shaft chokes the flame")
	await _tap("kick")
	await _frames(30)
	_check(world.retries == 2, "taking it back relights the flame")
	await _frames(40)

	var ember: Wisp = world.get_node("Terrain/Embers/Wisp")
	ember.reset()
	await _place(ember.position.x, ember.position.y - 60)
	await _tap("kick")
	await _frames(20)
	_check(not ember.burning, "a kicked piece puts out a wisp")
	world.retry()
	await _frames(40)
	_check(ember.burning, "retry relights it")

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
	await _needs("kick jump needs the kick", Vector2(200, 3590), Vector2(515, 3545),
			{jump = 283, brake = true})
	await _needs("big gap needs more than the brake", Vector2(60, 4040), Vector2(510, 4040),
			{jump = 173, brake = true})
	kiwi.unlock(Kiwi.Ability.KICK)
	await _needs("big gap needs more than one kick", Vector2(60, 4040), Vector2(510, 4040),
			{jump = 173, kicks = 1})


## Checks that a leg fails when tried without the full set of moves.
func _needs(what: String, from: Vector2, to: Vector2, opt: Dictionary) -> void:
	await _frames(40)
	await _place(from.x, from.y)
	opt.expect_miss = true
	_check(not await _leg(what + " (crossed without it)", to, opt), what)


## Steers to `to` (feet position). Options: via (points to pass first), jump
## (x to jump at), brake (hold it, below brake_y if given), kicks (how many, each at
## the top of a rise, past kick_x if given), aim (where each
## kick throws the kiwi, straight up if not given), wary (jets to slow down for), take (the piece
## lying there), hop (jump at once), tap (frames to hold it), calm (flame jet to wait for), after (cinder to let fall), slack (height allowed on landing), expect_miss, quiet.
func _leg(label: String, to: Vector2, opt := {}) -> bool:
	var via: Array = opt.get("via", []).duplicate()
	var jumped := not opt.has("jump") and not opt.has("hop")
	var kicks: int = opt.get("kicks", 0)
	var settle := 0
	var hop := 0
	_aim(opt.get("aim", Vector2.UP))
	if opt.has("calm"):
		# Be patient: set off just as this jet goes out.
		for i in 240:
			if opt.calm._cycle() < 0.1:
				break
			await _frames(1)
	if opt.has("after"):
		# Look up, and go once this cinder has fallen.
		var cinder: Cinder = world.get_node("Terrain/Embers/" + opt.after)
		for i in 240:
			if cinder._step == Cinder.Step.GONE and cinder._timer > cinder.return_time - 0.1:
				break
			await _frames(1)
	var start_x := kiwi.position.x
	var retries := world.retries
	for i in 60 * 10:
		var feet := kiwi.position + Vector2(0, Kiwi.HALF_HEIGHT)
		while via and feet.y >= via[0].y:
			via.pop_front()
		var goal: Vector2 = via[0] if via else to
		var dx := goal.x - feet.x
		settle -= 1
		_hold("move_right", dx > 3)
		_hold("move_left", dx < -3)
		_hold("kick", false)
		if not jumped and (opt.has("hop")
				or (feet.x - opt.jump) * signf(opt.jump - start_x) >= 0):
			jumped = true
			Input.action_press("jump")
			hop = opt.get("tap", 999)
		elif (kiwi.velocity.y >= 0 or hop <= 0) and jumped and not kiwi.is_on_floor():
			_hold("jump", false)
		hop -= 1
		var wary := false
		for jet: FlameJet in opt.get("wary", []):
			wary = wary or _jet_ahead(jet, feet)
		_hold("brake", wary or opt.get("brake", false) and via.is_empty()
				and kicks <= 0 and settle <= 0 and feet.y > opt.get("brake_y", -INF))
		var in_place: bool = (not opt.has("kick_x")
				or (feet.x - opt.kick_x) * signf(opt.kick_x - start_x) >= 0)
		if (kicks > 0 and settle <= 0 and via.is_empty() and jumped and in_place
				and not kiwi.is_on_floor() and kiwi.velocity.y >= 0):
			kicks -= 1
			# Give the kiwi time to react before judging the next move.
			settle = 3
			Input.action_press("kick")
		_aim(opt.get("aim", Vector2.UP))
		await _frames(1)
		if world.retries > retries:
			break
		if (jumped and via.is_empty() and kiwi.is_on_floor()
				and absf(kiwi.position.y + Kiwi.HALF_HEIGHT - to.y) < opt.get("slack", 2)
				and absf(kiwi.position.x - to.x) < 8):
			_release()
			await _frames(8)
			if opt.get("take", false):
				await _tap("kick")
				await _frames(3)
			if not opt.get("quiet", false):
				_check(true, label)
			return true
		if opt.get("expect_miss", false) and i > 150 + 400 * int(opt.get("quiet", false)):
			break
	_release()
	if not opt.get("expect_miss", false):
		_check(false, "%s (at %s, retries %d)" % [label, kiwi.position, world.retries - retries])
		# Carry on from the target so one failure does not hide others.
		await _frames(40)
		await _place(to.x, to.y)
	return false


## Points the mouse from the kiwi, far enough out to be exact.
func _aim(way: Vector2) -> void:
	Controls.pointer = kiwi.get_global_transform_with_canvas().origin + way.normalized() * 400.0


## True if falling on at this speed meets the jet while it burns.
func _jet_ahead(jet: FlameJet, feet: Vector2) -> bool:
	var drop := jet.global_position.y - feet.y
	if drop < 0.0 or drop > 170.0 or kiwi.velocity.y <= 0.0:
		return false
	var period := jet.on_time + jet.off_time
	var at := fposmod(jet._time + drop / maxf(kiwi.velocity.y, 200.0), period)
	return at > jet.off_time - 0.25 or at < 0.05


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
	await _leg("nest", Vector2(120, 2650))
	await _leg("feather", Vector2(400, 2650))
	_check(kiwi.has(Kiwi.Ability.BRAKE), "brake unlocked")
	await _leg("floor 6", Vector2(560, 2880), {via = [Vector2(470, 2655)]})
	await _leg("brake jump", Vector2(230, 2864), {jump = 411, brake = true})
	await _leg("brake drop", Vector2(350, 3110), {via = [Vector2(110, 2869)], brake = true, brake_y = 2910})
	await _leg("floor 8", Vector2(570, 3340), {via = [Vector2(420, 3115)]})
	await _leg("brake over thorns 1", Vector2(330, 3340), {jump = 496, brake = true})
	await _leg("brake over thorns 2", Vector2(135, 3340), {jump = 301, brake = true})
	await _leg("floor 9", Vector2(50, 3590), {via = [Vector2(80, 3345)]})
	await _leg("kick feather", Vector2(200, 3590))
	_check(kiwi.has(Kiwi.Ability.KICK), "kick unlocked")
	await _leg("kick jump", Vector2(515, 3545), {jump = 283, kicks = 1})
	_check(world.get_node("Checkpoints/KickDrop").active, "nest after the kick gap wakes")
	await _leg("kick drop", Vector2(300, 3800), {via = [Vector2(600, 3550)], brake = true, brake_y = 3690})
	await _leg("floor 11", Vector2(60, 4040), {via = [Vector2(170, 3805)]})
	_check(kiwi.weight == 2, "the first kick is still missing")
	await _leg("loose piece", Vector2(150, 4040), {take = true})
	_check(kiwi.weight == 3, "whole again by fetching")
	await _leg("the big gap", Vector2(510, 4040), {jump = 173, kicks = 2, brake = true})
	_check(world.retries == 0, "no retries so far")
	await _leg("the long fall", Vector2(320, 4940),
			{via = [Vector2(560, 4045), Vector2(480, 4262), Vector2(350, 4482), Vector2(480, 4702)]})
	await _leg("tired ground", Vector2(600, 5170), {via = [Vector2(560, 4945)]})
	_check(world.retries == 0, "whole route finished without a retry")
	_check(world.tracks.prints.size() == prints, "no tracks after the leap")


func _weight() -> void:
	await _new_world()
	world.has_leapt = true
	await _place(320, 600)
	await _tap("kick")
	_check(kiwi.weight == 3 and kiwi.velocity.y > 0, "kicking does nothing before it is unlocked")
	kiwi.unlock(Kiwi.Ability.KICK)
	await _place(320, 600)
	await _frames(20)
	await _tap("kick")
	_check(kiwi.velocity.y < -200 and kiwi.weight == 2, "a kick trades weight for height")
	for i in 3:
		await _frames(4)
		await _tap("kick")
	_check(kiwi.weight == 0 and _pieces() == 3, "only three pieces to give")
	await _frames(90)
	_check(kiwi.velocity.y < 0.65 * kiwi.max_fall.x, "an empty kiwi falls slowly (%.0f)" % kiwi.velocity.y)
	world.retry()
	await _frames(40)
	_check(kiwi.weight == 3 and _pieces() == 0, "a retry makes the kiwi whole")

	# Take one back from the floor.
	await _place(250, 1640)
	await _tap("kick")
	await _frames(70)
	_check(kiwi.weight == 2 and kiwi.is_on_floor(), "the piece stays behind")
	await _tap("kick")
	await _frames(3)
	_check(kiwi.weight == 3 and _pieces() == 0, "a piece underfoot can be taken back")

	# Nests save the weight and the pieces, and give nothing.
	await _place(100, 4040)
	kiwi.set_weight(1)
	world._save_weight()
	await _walk_to(150)
	await _tap("kick")
	await _frames(3)
	_check(kiwi.weight == 2 and _pieces() == -1, "a loose piece can be taken")
	kiwi.respawn(Vector2(510, 4000), 2)
	await _frames(40)
	_check(world.get_node("Checkpoints/LongFall").active and kiwi.weight == 2, "a nest does not mend")
	world.retry()
	await _frames(40)
	_check(kiwi.weight == 2 and _pieces() == -1, "a retry keeps the weight the nest saw")
	await _place(590, 6080)
	kiwi.set_weight(1)
	world._save_weight()
	await _walk_to(580)
	await _tap("kick")
	world.retry()
	await _frames(40)
	_check(kiwi.weight == 1 and _pieces() == -1, "a piece taken after the nest returns on retry")
	kiwi.set_weight(1)
	await _place(545, 6080 - 400)

	# A piece makes thorns safe to stand on.
	var before := world.retries
	await _place(330, 2150)
	await _tap("kick")
	await _frames(70)
	_check(world.retries == before and kiwi.is_on_floor() and absf(kiwi.position.y - 2209) < 2,
			"a piece is a step over thorns (at %s)" % kiwi.position)

	# Weak floors need a whole kiwi.
	var slab: WeakFloor = world.get_node("Terrain/Weight/WeakFloor")
	await _place(50, 7895)
	await _frames(60)
	_check(kiwi.is_on_floor() and slab.is_solid(), "weak floors hold a gentle landing")
	await _place(50, 7780)
	kiwi.set_weight(2)
	await _frames(60)
	_check(slab.is_solid(), "weak floors hold a light kiwi")
	await _place(50, 7780)
	await _frames(40)
	_check(not slab.is_solid(), "a whole kiwi falls through them")
	_release()

	await _new_world()
	world.has_leapt = true
	kiwi.unlock(Kiwi.Ability.BRAKE)
	await _needs("updraft needs a light kiwi", Vector2(150, 7520), Vector2(480, 7520),
			{jump = 330, brake = true})
	await _needs("door needs weight left behind", Vector2(400, 7760), Vector2(180, 7760), {jump = 366})
	kiwi.unlock(Kiwi.Ability.KICK)
	await _room("updraft", "Updraft", 3, [
		[Vector2(480, 7520), {jump = 330, kicks = 2}],
		[Vector2(600, 7760), {via = [Vector2(600, 7525)]}]])
	await _room("updraft", "Updraft", 0, [[Vector2(480, 7520), {}]])
	await _room("scales", "Scales", 0, [
		[Vector2(575, 7760), {take = true}],
		[Vector2(400, 7760), {jump = 563, kicks = 1, kick_x = 455}],
		[Vector2(275, 7760), {jump = 366}], [Vector2(180, 7760), {}]])
	var take_both := [[Vector2(215, 7760), {take = true}], [Vector2(130, 7760), {take = true}]]
	await _room("slabs", "Slabs", 1, take_both + [
		[Vector2(50, 8300), {via = [Vector2(50, 7765)]}]])
	await _room("slabs", "Slabs", 0, take_both + [
		[Vector2(50, 8040), {via = [Vector2(50, 7765)], kicks = 1}],
		[Vector2(50, 8300), {hop = true, kicks = 1}]])


## The dash follows the pointer inside its arc, and never goes down.
func _dash() -> void:
	await _new_world()
	world.has_leapt = true
	await _place(320, 600)
	_aim(Vector2.RIGHT)
	_check(not kiwi.can_dash(), "no dash before it is found")
	kiwi.unlock(Kiwi.Ability.KICK)
	var wrong: Array[String] = []
	for step in 36:
		var way := Vector2.from_angle(TAU * step / 36.0 + 0.03)
		# Or it would land on the last piece, still in the air.
		for piece in world._pieces():
			piece.free()
		await _place(320, 600)
		_aim(way)
		Input.action_press("kick")
		await _frames(2)
		var went := kiwi.velocity.normalized()
		var tilt := rad_to_deg(Vector2.UP.angle_to(went))
		var wanted := clampf(rad_to_deg(Vector2.UP.angle_to(way)), -60.0, 60.0)
		if kiwi.velocity.y >= 0.0 or absf(tilt - wanted) > 2.0:
			wrong.append("%d gave %d" % [wanted, tilt])
		var piece: Marrow = world._pieces()[-1]
		if piece.velocity.y <= 0.0 or piece.velocity.x * went.x > 0.01:
			wrong.append("piece went %s" % piece.velocity)
		_release()
	_check(wrong.is_empty(), "a dash goes to the pointer, 60 degrees from up at most %s" % [wrong])
	for way: Vector2 in [Vector2(-1, 3), Vector2(1, 3)]:
		await _place(320, 600)
		_aim(way)
		_check(signf(kiwi.dash_direction().x) == signf(way.x), "pointing below picks the near side")
	await _place(320, 600)
	_check(kiwi.dash_direction().is_equal_approx(Vector2.UP), "with nothing pointed at, it goes up")

	# Straight up, and as far over as it goes.
	for way: Vector2 in [Vector2.UP, Vector2.RIGHT]:
		await _place(100, 600)
		_aim(way)
		var from := kiwi.position
		var top := from.y
		Input.action_press("kick")
		if way.x:
			Input.action_press("move_right")
		await _frames(2)
		for i in 60:
			await _frames(1)
			top = minf(top, kiwi.position.y)
			if kiwi.position.y > from.y:
				break
		print("      dash %s: %d up, %d across" % [way, from.y - top, kiwi.position.x - from.x])
		_check(from.y - top > (55 if way.y else 15), "a dash gains height")

	await _place(250, 1700)
	await _tap("kick")
	await _frames(10)
	_check(kiwi.weight == 3 and kiwi.is_on_floor(), "no dash while standing")
	# Kick pressed on the ground, jump right after.
	await _place(250, 1700)
	Input.action_press("kick")
	await _frames(2)
	Input.action_press("jump")
	await _frames(5)
	_check(kiwi.weight == 2, "a kick pressed just before a jump still counts")
	# Press again inside a dash.
	await _place(320, 600)
	await _tap("kick")
	await _tap("kick")
	await _frames(8)
	_check(kiwi.weight == 1, "a second press inside a dash follows it")

	# Dash low over the floor, land, jump at once: the speed stays.
	await _place(60, 1690)
	_aim(Vector2.RIGHT)
	Input.action_press("move_right")
	await _tap("kick")
	while not kiwi.is_on_floor():
		await _frames(1)
	Input.action_press("jump")
	await _frames(3)
	_check(kiwi.velocity.x > kiwi.run_speed * 1.4, "a jump on landing keeps a dash's speed (%d)" % kiwi.velocity.x)
	_release()
	await _place(60, 1690)
	_aim(Vector2.RIGHT)
	Input.action_press("move_right")
	await _tap("kick")
	await _frames(70)
	_check(kiwi.velocity.x <= kiwi.run_speed + 1, "and running on loses it (%d)" % kiwi.velocity.x)
	# A glide stretches a dash.
	var reach: Array[float] = []
	kiwi.unlock(Kiwi.Ability.BRAKE)
	for glide: bool in [false, true]:
		await _place(20, 700)
		_aim(Vector2.RIGHT)
		Input.action_press("move_right")
		await _tap("kick")
		if glide:
			Input.action_press("brake")
		while kiwi.position.y < 760:
			await _frames(1)
		reach.append(kiwi.position.x)
	_check(reach[1] > reach[0] + 60, "a glide carries a dash further (%d, then %d)" % reach)
	_release()

	# A lazy way over each gap, to see what aiming opens up.
	kiwi.unlock(Kiwi.Ability.BRAKE)
	for gap: Array in [["big gap, one dash", Vector2(60, 4040), Vector2(510, 4040), {jump = 173, kicks = 1, aim = Vector2(1, -0.6)}],
			["big gap, one dash and a glide", Vector2(60, 4040), Vector2(510, 4040), {jump = 173, kicks = 1, brake = true, aim = Vector2(1, -0.6)}]]:
		await _frames(40)
		await _place(gap[1].x, gap[1].y)
		gap[3].expect_miss = true
		print("      %s: %s" % [gap[0], "crosses" if await _leg("", gap[2], gap[3]) else "falls short at %s" % kiwi.position])


func _walk_to(x: float) -> void:
	for i in 120:
		_hold("move_right", x - kiwi.position.x > 3)
		_hold("move_left", x - kiwi.position.x < -3)
		await _frames(1)
	_release()
	await _frames(10)


func _pieces() -> int:
	return world._pieces().size() - loose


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
	kiwi.unlock(Kiwi.Ability.KICK)
	await _place(200, 5)
	await _tap("kick")
	await _frames(2)
	_check(visual.sprite.animation == &"jump", "missing kick art falls back to jump")
	_release()
	visual.use_frames(null)
	_check(visual.sprite == null, "shapes return without art")


## The delivered kiwi art: loaded by itself, standing on the ground, and
## switching with movement.
func _art() -> void:
	await _new_world()
	var visual: KiwiVisual = kiwi.get_node("Visual")
	if visual.sprite == null:
		print("      no kiwi art yet, skipped")
		return
	var frames := visual.sprite.sprite_frames
	for title in frames.get_animation_names():
		var lowest := 0
		for i in frames.get_frame_count(title):
			var used := frames.get_frame_texture(title, i).get_image().get_used_rect()
			lowest = maxi(lowest, used.end.y)
			_check(used.has_area(), "%s frame %d is drawn %s" % [title, i, used])
		if title != &"fall":
			_check(lowest == 32, "%s feet reach the ground line (%d)" % [title, lowest])
	_check(visual.sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "art stays crisp")

	kiwi.unlock(Kiwi.Ability.BRAKE)
	kiwi.unlock(Kiwi.Ability.KICK)
	await _place(-850, 0)
	await _frames(40)
	_shows(visual, &"idle", "standing")
	var bottom := visual.sprite.to_global(Vector2(0, visual.sprite.offset.y + 16)).y
	_check(absf(bottom) < 0.6, "frame bottom sits on the floor (%.2f)" % bottom)
	kiwi.set_weight(0)
	await _frames(60)
	bottom = visual.sprite.to_global(Vector2(0, visual.sprite.offset.y + 16)).y
	_check(visual.sprite.scale.x < 0.8 and absf(bottom) < 0.6, "an empty kiwi thins but stays grounded")
	kiwi.set_weight(Kiwi.MAX_WEIGHT)
	await _frames(60)
	_check(visual.sprite.scale.x > 0.99, "weight taken back fills it out again")
	Input.action_press("move_left")
	await _frames(12)
	_shows(visual, &"run", "running")
	_check(visual.scale.x < 0, "art flips when running left")
	_release()
	await _frames(12)
	_shows(visual, &"idle", "stopping")
	Input.action_press("jump")
	await _frames(8)
	_shows(visual, _expected(frames, &"jump"), "rising")
	while kiwi.velocity.y <= 0:
		await _frames(1)
	await _frames(3)
	_shows(visual, &"fall", "falling")
	_release()
	while not kiwi.is_on_floor():
		await _frames(1)
	await _frames(3)
	_shows(visual, &"idle", "landing")
	await _place(320, 300)
	await _frames(20)
	Input.action_press("brake")
	await _frames(6)
	_shows(visual, _expected(frames, &"brake"), "braking")
	_release()
	await _tap("kick")
	await _frames(2)
	_shows(visual, _expected(frames, &"kick"), "kicking")


## The cavern must fill the view wherever the camera can go, and the fonts must
## have every letter the game writes.
func _hollow() -> void:
	await _new_world()
	world.has_leapt = true
	world.held = true
	var hollow: Hollow = world.get_node("Hollow")
	var layers: Array[Sprite2D] = [hollow.get_node("Mist"), hollow.get_node("Lake"), hollow.get_node("Falls"), hollow.get_node("Rim")]
	var veil: ColorRect = hollow.get_node("Veil")
	_check(hollow.layer < 0 and hollow.layer > (world.get_node("Sky") as CanvasLayer).layer, "the cavern is behind everything but the sky")
	_check(not hollow.visible, "and nowhere to be seen on the cliff")
	var view := Rect2(Vector2.ZERO, world.get_viewport_rect().size)
	var bare: Array[String] = []
	var apart := 0.0
	var last := 1.0
	var jump := 0.0
	var camera: Camera2D = world.camera
	camera.set_physics_process(false)
	for y in range(500, 3000, 20):
		for x: float in [200.0, 320.0, 440.0]:
			camera.position = Vector2(x, y)
			camera.reset_physics_interpolation()
			await _frames(2)
			if not hollow.visible:
				continue
			for layer in layers + ([veil] as Array[CanvasItem]):
				var box: Rect2 = layer.get_global_transform_with_canvas() * (layer.get_rect() if layer is Sprite2D else Rect2(Vector2.ZERO, veil.size))
				if not box.grow(0.01).encloses(view):
					bare.append("%s at %s" % [layer.name, camera.position])
			apart = maxf(apart, layers[1].position.distance_to(layers[2].position))
		var shut := veil.color.a if hollow.visible else 1.0
		jump = maxf(jump, absf(shut - last))
		last = shut
		if y == 1700:
			_check(shut == 0.0, "it is clear at the first landing")
	_check(bare.is_empty(), "no edge of the paintings ever shows %s" % [bare.slice(0, 4)])
	_check(apart < 9.0, "the falls stay by the lake (%.1f px apart at most)" % apart)
	_check(jump < 0.1, "it comes and goes gradually (%.2f at most in 20 px)" % jump)
	_check(last == 1.0 and not hollow.visible, "and is gone in the violet rooms")
	camera.position = Vector2(320, 1700)
	await _frames(5)
	var before := hollow.elapsed
	await _frames(20)
	_check(hollow.visible and hollow.elapsed > before, "the water moves")
	Settings.reduced_motion = true
	before = hollow.elapsed
	await _frames(20)
	_check(hollow.elapsed == before, "reduced motion stills it")
	Settings.reduced_motion = false
	camera.set_physics_process(true)
	world.held = false

	var font: FontFile = Quill.text_font()
	var size := Vector2i(Quill.TEXT_SIZE, 0)
	var sheet := font.get_texture_image(0, size, 0)
	for letter in Quill.STAND_INS:
		var cell := Rect2i(font.get_glyph_uv_rect(0, size, letter.unicode_at(0)))
		_check(sheet.get_pixelv(cell.position + Quill.DAMAGE[letter]).a < 0.5, "the letter %s is whole" % letter)
	var missing := ""
	for hint: Whisper in world.get_node("Whispers").get_children():
		for letter in hint.text:
			if not font.has_char(letter.unicode_at(0)) and not letter in missing:
				missing += letter
	_check(missing == "", "Quill has every letter of the story '%s'" % missing)
	_check(font.fallbacks.size() > 0 and font.fallbacks[0].has_char("é".unicode_at(0)), "other letters have a stand-in font")
	# Long key names must not push hints off the screen.
	kiwi.unlock(Kiwi.Ability.BRAKE)
	kiwi.unlock(Kiwi.Ability.KICK)
	var long_keys: Array[Key] = [KEY_BACKSPACE, KEY_SCROLLLOCK, KEY_KP_MULTIPLY, KEY_KP_SUBTRACT, KEY_VOLUMEDOWN, KEY_PRINT, KEY_PAGEDOWN]
	for i in Controls.ACTIONS.size():
		var event := InputEventKey.new()
		event.physical_keycode = long_keys[i]
		Controls.rebind(Controls.ACTIONS[i], event)
	await _frames(2)
	var cut := await _cut_off()
	_check(cut.is_empty(), "hints fit with long key names too %s" % [cut])
	Controls.restore_defaults()


func _shows(visual: KiwiVisual, title: StringName, when: String) -> void:
	_check(visual.sprite.animation == title and visual.sprite.is_playing(),
			"%s shows %s (got %s)" % [when, title, visual.sprite.animation])


func _expected(frames: SpriteFrames, title: StringName) -> StringName:
	while not frames.has_animation(title):
		title = KiwiVisual.FALLBACK[title]
	return title


## The whole game in one go: from the title to the gate, with one body of weight
## carried all the way and a retry after every mistake, then a continue.
func _journey() -> void:
	const FOLDER := "user://tests_journey"
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var tag := str(OS.get_process_id())
	SaveGame.path = "%s/%s.json" % [FOLDER, tag]
	Settings.path = "%s/%s.cfg" % [FOLDER, tag]
	if world:
		world.queue_free()
		await world.tree_exited
	var game: Game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await _frames(10)
	var late := 0
	for word in OS.get_cmdline_user_args():
		if word.is_valid_int():
			late = int(word)
	game.menu.begin.emit()
	await _frames(10 + late)
	world = game.world
	kiwi = world.kiwi
	for leg: Array in [
			[Vector2(-970, -24), {jump = -1020}], [Vector2(-900, 0), {}], [Vector2(-670, 0), {jump = -768}],
			[Vector2(-560, -40), {jump = -625}], [Vector2(-400, -80), {jump = -462}], [Vector2(-30, -80), {}],
			[Vector2(250, 1700), {via = [Vector2(30, -70)]}]]:
		await _leg("cliff", leg[0], leg[1])
	_check(world.retries == 0, "the cliff and the leap in one try")
	var flames: Array = world.get_node("Terrain/Flames").get_children().filter(
			func(node: Node) -> bool: return node is FlameJet and node.position.y > 5700)
	var plunge_jet: FlameJet = world.get_node("Terrain/Plunge/FlameJet")
	# Nest, then the legs to the next nest.
	var route := [
		["FirstLanding", [Vector2(450, 1940), {via = [Vector2(515, 1705)]}], [Vector2(200, 2180), {via = [Vector2(285, 1945)]}]],
		["Stones", [Vector2(385, 2180), {jump = 292}], [Vector2(495, 2180), {jump = 402}],
			[Vector2(420, 2420), {via = [Vector2(545, 2185)]}], [Vector2(300, 2650), {via = [Vector2(320, 2425)]}]],
		["BrakeLesson", [Vector2(400, 2650), {}], [Vector2(560, 2880), {via = [Vector2(470, 2655)]}],
			[Vector2(230, 2864), {jump = 411, brake = true}]],
		["BrakeDrop", [Vector2(350, 3110), {via = [Vector2(110, 2869)], brake = true, brake_y = 2910}]],
		["BrakeJumps", [Vector2(570, 3340), {via = [Vector2(420, 3115)]}], [Vector2(330, 3340), {jump = 496, brake = true}],
			[Vector2(135, 3340), {jump = 301, brake = true}], [Vector2(50, 3590), {via = [Vector2(80, 3345)]}]],
		["KickLesson", [Vector2(200, 3590), {}], [Vector2(515, 3545), {jump = 283, kicks = 1}]],
		["KickDrop", [Vector2(300, 3800), {via = [Vector2(600, 3550)], brake = true, brake_y = 3690}],
			[Vector2(60, 4040), {via = [Vector2(170, 3805)]}]],
		["BigGap", [Vector2(150, 4040), {take = true}], [Vector2(510, 4040), {jump = 173, kicks = 2, brake = true}]],
		["LongFall", [Vector2(320, 4940), {via = [Vector2(560, 4045), Vector2(480, 4262), Vector2(350, 4482), Vector2(480, 4702)]}]],
		["Crumbling", [Vector2(600, 5170), {via = [Vector2(560, 4945)]}]],
		["CrumbleRun", [Vector2(360, 5170), {jump = 422}], [Vector2(260, 5170), {jump = 336}],
			[Vector2(160, 5170), {jump = 236}], [Vector2(60, 5390), {via = [Vector2(105, 5175)]}]],
		["CrumbleBack", [Vector2(225, 5390), {jump = 104}], [Vector2(375, 5390), {jump = 244}], [Vector2(530, 5390), {jump = 394}]],
		["FirstFlame", [Vector2(512, 5390), {take = true}],
			[Vector2(600, 5606), {jump = 550, kicks = 1, kick_x = 590, slack = 16}], [Vector2(530, 5620), {}]],
		["Vents", [Vector2(240, 5620), {}], [Vector2(60, 5850), {via = [Vector2(180, 5625)]}]],
		["Jets", [Vector2(115, 5850), {}], [Vector2(260, 5850), {jump = 134, calm = flames[0]}],
			[Vector2(430, 5850), {jump = 294, calm = flames[1]}], [Vector2(605, 6080), {via = [Vector2(590, 5855)]}]],
		["Lighter", [Vector2(580, 6080), {take = true}], [Vector2(140, 6080), {jump = 566, kicks = 1, brake = true}],
			[Vector2(40, 6310), {via = [Vector2(50, 6085)]}]],
		["Cinders", [Vector2(75, 6310), {}], [Vector2(175, 6310), {after = "Cinder"}], [Vector2(290, 6310), {jump = 178, after = "Cinder2"}],
			[Vector2(455, 6310), {jump = 382, after = "Cinder3"}], [Vector2(525, 6310), {after = "Cinder4"}]],
		["Plunge", [Vector2(180, 7520), {wary = [plunge_jet], via = [Vector2(590, 6315), Vector2(430, 6562),
			Vector2(230, 6802), Vector2(350, 7042), Vector2(150, 7282)]}]],
		["Updraft", [Vector2(480, 7520), {jump = 330, kicks = 1}], [Vector2(600, 7760), {via = [Vector2(600, 7525)]}]],
		["Scales", [Vector2(575, 7760), {take = true}], [Vector2(400, 7760), {jump = 563, kicks = 1, kick_x = 455}],
			[Vector2(275, 7760), {jump = 366}], [Vector2(180, 7760), {}]],
		["Slabs", [Vector2(215, 7760), {take = true}], [Vector2(130, 7760), {take = true}],
			[Vector2(50, 8040), {via = [Vector2(50, 7765)], kicks = 1}], [Vector2(50, 8300), {hop = true, kicks = 1}]],
	]
	for room: Array in route:
		var nest: Checkpoint = world.get_node("Checkpoints/" + room[0])
		_check(nest.active, "%s reached with %d weight, %d retries" % [room[0], kiwi.weight, world.retries])
		var through := false
		for attempt in 20:
			through = true
			for leg: Array in room.slice(1):
				var opt: Dictionary = leg[1].duplicate()
				opt.expect_miss = true
				opt.quiet = true
				if room[0] == "Cinders" and kiwi.weight < 2:
					opt.tap = 7
				var before := world.retries
				if not await _leg("", leg[0], opt):
					through = false
					if attempt < 3:
						print("      %s: missed %s from %s, at %s, %s" % [room[0], leg[0], nest.name, kiwi.position, "hurt" if world.retries > before else "late"])
					if world.retries == before:
						world.retry()
					break
				await _frames(opt.get("wait", 0))
			if through:
				break
			await _frames(40 + 13 * attempt)
		if not through:
			_check(false, "%s can be finished (stopped at %s)" % [room[0], kiwi.position])
			return
	_check(world.get_node("Checkpoints/Gate").active, "the gate is reached, %d retries in all" % world.retries)
	_check(SaveGame.read().get("nest") == "Gate", "and saved")
	game.free()
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.menu.carry_on.emit()
	await _frames(90)
	_check(game.world.kiwi.position.distance_to(Vector2(480, 8293)) < 2, "continue returns to the gate")
	game.free()
	world = null
	for file in DirAccess.get_files_at(FOLDER):
		if file.begins_with(tag):
			DirAccess.remove_absolute(FOLDER + "/" + file)


## Rooms with moving dangers. Each is tried from its nest at several moments,
## so the count is a rough difficulty reading. At least two must succeed.
func _deep_rooms(part: int) -> void:
	await _new_world()
	world.has_leapt = true
	kiwi.unlock(Kiwi.Ability.BRAKE)
	kiwi.unlock(Kiwi.Ability.KICK)
	if part == 1:
		await _upper_rooms()
	else:
		await _lower_rooms()


func _upper_rooms() -> void:
	await _room("big gap", "BigGap", 0, [
		[Vector2(150, 4040), {take = true}],
		[Vector2(510, 4040), {jump = 173, kicks = 1, brake = true}]])
	for arrive: int in [3, 0]:
		await _room("crumble run", "CrumbleRun", arrive, [
			[Vector2(360, 5170), {jump = 422}], [Vector2(260, 5170), {jump = 336}],
			[Vector2(160, 5170), {jump = 236}], [Vector2(60, 5390), {via = [Vector2(105, 5175)]}]])
		await _room("crumble back", "CrumbleBack", arrive, [
			[Vector2(225, 5390), {jump = 104}], [Vector2(375, 5390), {jump = 244}],
			[Vector2(530, 5390), {jump = 394}]])
		await _room("vents", "Vents", arrive, [
			[Vector2(240, 5620), {}], [Vector2(60, 5850), {via = [Vector2(180, 5625)]}]])
	var vent: Array = world.get_node("Terrain/Flames").get_children().filter(
			func(node: Node) -> bool: return node is FlameJet and node.position.y > 5700)
	await _room("jets in a hurry", "Jets", 3, [
		[Vector2(260, 5850), {jump = 134}], [Vector2(430, 5850), {jump = 294}]])
	for arrive: int in [3, 0]:
		await _room("patient jets", "Jets", arrive, [
			[Vector2(115, 5850), {}], [Vector2(260, 5850), {jump = 134, calm = vent[0]}],
			[Vector2(430, 5850), {jump = 294, calm = vent[1]}],
			[Vector2(605, 6080), {via = [Vector2(590, 5855)]}]])
	await _room("first flame", "FirstFlame", 0, [
		[Vector2(512, 5390), {take = true}],
		[Vector2(600, 5606), {jump = 550, kicks = 1, kick_x = 590, slack = 16}],
		[Vector2(530, 5620), {}]])


func _lower_rooms() -> void:
	await _room("lighter", "Lighter", 0, [
		[Vector2(580, 6080), {take = true}],
		[Vector2(140, 6080), {jump = 566, kicks = 1, brake = true}],
		[Vector2(40, 6310), {via = [Vector2(50, 6085)]}]])
	for arrive: int in [3, 0]:
		# A light kiwi jumps high enough to meet a cinder that still hangs.
		var tap := 999 if arrive else 7
		await _room("cinders", "Cinders", arrive, [
			[Vector2(75, 6310), {}], [Vector2(175, 6310), {after = "Cinder"}],
			[Vector2(290, 6310), {jump = 178, after = "Cinder2"}], [Vector2(455, 6310), {jump = 382, after = "Cinder3", tap = tap}],
			[Vector2(525, 6310), {after = "Cinder4"}]])
		await _room("the plunge, watching the fire", "Plunge", arrive, [
			[Vector2(180, 7520), {wary = [world.get_node("Terrain/Plunge/FlameJet")], via = [Vector2(590, 6315), Vector2(430, 6562),
				Vector2(230, 6802), Vector2(350, 7042), Vector2(150, 7282)]}]])


## `arrive` is the weight carried in. 0 proves a room is never a dead end.
func _room(label: String, nest: String, arrive: int, legs: Array) -> void:
	var checkpoint: Checkpoint = world.get_node("Checkpoints/" + nest)
	label += " arriving with %d" % arrive
	if _untouched.is_empty():
		var fresh: Node = load("res://scenes/world.tscn").instantiate()
		for piece: Node2D in fresh.get_node("LooseWeight").get_children():
			_untouched.append(piece.position)
		fresh.free()
	var wins := 0
	const TRIES := 12
	for attempt in TRIES:
		_release()
		world._spawn = checkpoint.global_position
		world._reached = checkpoint.get_index()
		world._saved_weight = arrive
		world._saved_pieces = _untouched.duplicate()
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
