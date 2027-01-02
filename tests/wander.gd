extends Node
## Plays badly on purpose: random moves from every nest, looking for places
## where the kiwi gets out, gets stuck, or gets ahead of its abilities. Run:
## godot --headless --fixed-fps 60 --path . res://tests/wander.tscn -- <seed>

const SECONDS := 14

var failures := 0
var world: World


func _ready() -> void:
	process_physics_priority = -10
	var words := OS.get_cmdline_user_args()
	seed(int(words[0]) if words else 1)
	world = load("res://scenes/world.tscn").instantiate()
	add_child(world)
	await _frames(5)
	var nests := world.get_node("Checkpoints").get_children()
	for first in nests.size():
		await _wander_from(nests[first])
	print("RESULT: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(mini(failures, 1))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _wander_from(nest: Checkpoint) -> void:
	var kiwi := world.kiwi
	var y := nest.global_position.y
	# Only what a player must have found on the way here.
	var known: Array[String] = []
	if y > 2700:
		known.append("BRAKE")
	if y > 3600 or nest.name == "KickDrop":
		known.append("KICK")
	kiwi.abilities.clear()
	for feather: AbilityPickup in world.get_node("Feathers").get_children():
		feather.taken = false
	world._reached = -1
	world.restore({"nest": String(nest.name), "weight": randi_range(0, 3), "pieces": [], "layout": 0, "abilities": known})
	await _frames(30)
	var deepest := y
	var heading := 0
	var keep := 0
	for step in SECONDS * 6:
		# Hold a direction for a while, as people do, or nothing gets explored.
		keep -= 1
		if keep <= 0:
			keep = randi_range(2, 14)
			heading = [-1, 1, -1, 1, 0].pick_random()
		_hold("move_left", heading < 0)
		_hold("move_right", heading > 0)
		for action: String in ["jump", "brake", "kick", "look_down"]:
			var odds: float = {"jump": 0.5, "kick": 0.15, "look_down": 0.15}.get(action, 0.4)
			if randf() < odds:
				Input.action_press(action)
			else:
				Input.action_release(action)
		for i in 10:
			await get_tree().physics_frame
			var at := kiwi.global_position
			deepest = maxf(deepest, at.y)
			if not at.is_finite() or at.x < 4 or at.x > 636 or at.y > 8296:
				_fail("%s: outside the world at %s" % [nest.name, at])
				return
		if kiwi.position.y > 2960 and not kiwi.has(Kiwi.Ability.BRAKE):
			_fail("%s: passed the first feather" % nest.name)
			return
		if kiwi.position.y > 3700 and not kiwi.has(Kiwi.Ability.KICK):
			_fail("%s: passed the second feather" % nest.name)
			return
	for action: String in ["move_left", "move_right", "jump", "brake", "kick", "look_down"]:
		Input.action_release(action)
	# However it ended, one press must put things right.
	await _frames(60)
	world.retry()
	await _frames(45)
	var settled := kiwi.is_on_floor() and kiwi.visible and kiwi.is_physics_processing()
	if not settled or kiwi.global_position.distance_to(world._spawn - Vector2(0, 7)) > 2:
		_fail("%s: a retry did not settle (%s)" % [nest.name, kiwi.global_position])
	elif world._pieces().size() != world._saved_pieces.size() or kiwi.weight != world._saved_weight:
		_fail("%s: a retry lost weight" % nest.name)
	else:
		print("ok    %s: down to %d, now at %s" % [nest.name, deepest, world.get_node("Checkpoints").get_child(world._reached).name])


func _hold(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _fail(what: String) -> void:
	failures += 1
	print("FAIL  ", what)
	for action: String in ["move_left", "move_right", "jump", "brake", "kick", "look_down"]:
		Input.action_release(action)
