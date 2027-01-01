extends Node
## Checks menus, settings, saving and controllers with real input events. Run:
## godot --headless --fixed-fps 60 --path . res://tests/menus.tscn
## Everything is written to user://tests, never to the player's own files.

const FOLDER := "user://tests"

var game: Game
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -10
	_wipe()
	SaveGame.path = FOLDER + "/progress.json"
	Settings.path = FOLDER + "/settings.cfg"
	await _first_start()
	await _pause()
	await _saving()
	await _last_words()
	await _damaged_saves()
	await _settings()
	await _remapping()
	await _pad()
	await _feather()
	_wipe()
	print("RESULT: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(mini(failures, 1))


func _mouse(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	get_viewport().push_input(motion, true)
	await _frames(60)


## In play the stem stays on the mouse while the feather points away from the
## kiwi. In menus the tip is on the mouse, and nothing turns.
func _feather() -> void:
	await _start()
	var cursor: FeatherCursor = game.get_node("FeatherCursor")
	_check(not cursor.visible, "the feather waits for the mouse")
	var feather := cursor._feather.get_image().get_used_rect()
	var cup := cursor._cup.get_image().get_used_rect()
	_check(feather.has_point(Vector2i(FeatherCursor.STEM) * FeatherCursor.DETAIL) and cup.size.x > 0 and cup.end.x < feather.end.x - 40
			and feather.merge(cup).size == FeatherCursor.ART.get_image().get_used_rect().size * FeatherCursor.DETAIL,
			"the feather and its cup come apart whole %s %s" % [feather, cup])
	await _still_pointer(cursor, "on the title")
	await game._begin()
	for round_trip in 2:
		var kiwi := game.world.kiwi
		var at := kiwi.get_canvas_transform() * kiwi.global_position
		var wrong: Array[String] = []
		for way in 8:
			var out := Vector2.from_angle(TAU * way / 8.0)
			await _mouse(at + out * 60.0)
			# The mouse pans the view too, so see where the kiwi is now.
			var away := at + out * 60.0 - kiwi.get_global_transform_with_canvas().origin
			var off := absf(angle_difference(cursor.angle, away.angle()))
			if not cursor.visible or off > 0.05 or cursor._drawing.position.distance_to(at + out * 60.0) > 0.1:
				wrong.append("%d degrees is %.2f off" % [45 * way, off])
		_check(wrong.is_empty(), "the feather points away from the kiwi all round %s" % [wrong])
		if round_trip == 0:
			await _key(KEY_ESCAPE)
			await _frames(30)
			_check(get_tree().paused, "the game is paused")
			await _still_pointer(cursor, "when paused")
			await _key(KEY_ESCAPE)
			await _frames(30)
			_check(not get_tree().paused, "and goes on, with the feather turning again")
	await _button(JOY_BUTTON_DPAD_DOWN)
	_check(not cursor.visible, "a controller puts the feather away")
	await _mouse(Vector2(300, 200))
	_check(cursor.visible, "and the mouse brings it back")
	get_tree().paused = false


func _still_pointer(cursor: FeatherCursor, where: String) -> void:
	var steady := true
	for at: Vector2 in [Vector2(20, 20), Vector2(700, 40), Vector2(600, 390), Vector2(90, 300)]:
		await _mouse(at)
		var tip := cursor._drawing.to_global(cursor.tip)
		var lean := (tip - cursor._drawing.position).angle()
		if tip.distance_to(at) > 0.1 or absf(lean - FeatherCursor.MENU_ANGLE) > 0.001:
			steady = false
	_check(steady, "the feather is a still pointer %s" % where)


func _wipe() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + file)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _start() -> void:
	if game:
		get_tree().paused = false
		game.free()
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await _frames(5)


func _key(code: Key, hold := 2) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(hold if down else 2)


func _button(code: JoyButton, hold := 2) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(hold if down else 2)


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _focus() -> String:
	var row := get_viewport().gui_get_focus_owner()
	return row.text if row else ""


## Walks down the page to the row and presses it.
func _choose(text: String) -> void:
	for i in 12:
		if _focus() == text:
			await _key(KEY_ENTER)
			await _frames(3)
			return
		await _key(KEY_DOWN)
	_check(false, "row '%s' can be reached (stuck on '%s')" % [text, _focus()])


func _first_start() -> void:
	await _start()
	_check(game.menu._page == "title" and _focus() == "begin", "a fresh start offers to begin")
	await _key(KEY_D, 20)
	await _key(KEY_R)
	_check(absf(game.world.kiwi.position.x + 1150) < 1 and game.world.retries == 0, "the kiwi waits behind the title")
	await _key(KEY_SPACE)
	await _frames(20)
	_check(game.playing and not game.menu.is_open(), "space begins")
	_check(game.world.kiwi.is_on_floor() and game.world.kiwi.position.y > -8, "beginning does not also jump")
	await _key(KEY_D, 30)
	_check(game.world.kiwi.position.x > -1110, "then the kiwi runs")
	_check(not FileAccess.file_exists(SaveGame.path), "nothing is saved on the cliff")


func _pause() -> void:
	await _key(KEY_ESCAPE)
	_check(get_tree().paused and game.menu._page == "pause", "escape pauses")
	var at := game.world.kiwi.position
	await _key(KEY_D, 20)
	_check(game.world.kiwi.position == at, "nothing moves while paused")
	await _key(KEY_ESCAPE)
	await _frames(4)
	_check(not get_tree().paused and not game.menu.is_open(), "escape resumes")
	await _key(KEY_ESCAPE)
	await _key(KEY_SPACE)
	await _frames(6)
	_check(not get_tree().paused and game.world.kiwi.is_on_floor(), "going on with space does not jump")
	for i in 12:
		await _key(KEY_ESCAPE, 1)
	await _frames(6)
	_check(get_tree().paused == game.menu.is_open(), "hurried pausing stays in step")
	if game.menu.is_open():
		await _key(KEY_ESCAPE)
		await _frames(4)
	game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	_check(get_tree().paused, "leaving the window pauses")
	await _choose("back to the nest")
	await _frames(40)
	_check(game.world.retries == 1 and not get_tree().paused, "the pause page can return to the nest")
	# Pausing in the middle of a retry must not lose it.
	game.world.retry()
	await _frames(3)
	await _key(KEY_ESCAPE)
	await _frames(40)
	await _key(KEY_ESCAPE)
	await _frames(40)
	_check(game.world.kiwi.is_physics_processing() and not game.world._retrying, "a retry survives a pause")


func _saving() -> void:
	var world := game.world
	world.kiwi.unlock(Kiwi.Ability.BRAKE)
	world.kiwi.unlock(Kiwi.Ability.KICK)
	world.kiwi.respawn(Vector2(100, 4030), 1)
	await _frames(40)
	_check(SaveGame.read().get("nest") == "BigGap", "a nest saves")
	# Move a piece, then save at the next nest.
	world.kiwi.respawn(Vector2(510, 4030), 2)
	await _frames(5)
	await _key(KEY_E)
	await _frames(40)
	world.kiwi.respawn(Vector2(320, 4930), 1)
	await _frames(20)
	var saved := world._saved_pieces.duplicate()
	_check(SaveGame.read().get("nest") == "Crumbling", "a later nest saves too")
	await _start()
	_check(_focus() == "continue", "progress offers to continue first")
	await _key(KEY_ENTER)
	await _frames(90)
	world = game.world
	_check(world.kiwi.position.distance_to(Vector2(320, 4933)) < 2 and world.has_leapt, "continue returns to the nest")
	_check(world.kiwi.weight == 1 and world.kiwi.has(Kiwi.Ability.KICK) and world.kiwi.has(Kiwi.Ability.BRAKE), "with the same weight and moves")
	var match_up := world._pieces().size() == saved.size()
	for i in world._pieces().size():
		match_up = match_up and world._pieces()[i].global_position.distance_to(saved[i]) < 2
	_check(match_up, "and every piece where it lay (%d)" % saved.size())
	_check(world.get_node("Feathers/KickFeather").taken, "found feathers stay found")
	world.retry()
	await _frames(40)
	_check(world.kiwi.position.distance_to(Vector2(320, 4933)) < 2, "a retry after continuing stays there")

	# Leaving for the title, then starting again, asks first and loses nothing.
	await _key(KEY_ESCAPE)
	await _choose("leave for the cliff")
	await _frames(90)
	_check(game.menu._page == "title" and not get_tree().paused, "the title can be reached from a pause")
	await _choose("begin again")
	_check(game.menu._page == "confirm" and _focus() == "stay", "beginning again asks first")
	await _key(KEY_ESCAPE)
	_check(game.menu._page == "title", "and can be refused")
	await _choose("begin again")
	await _choose("begin again")
	await _frames(10)
	_check(game.playing and SaveGame.read().get("nest") == "Crumbling", "old progress is safe until a new nest")
	game.world.kiwi.respawn(Vector2(320, 1000))
	await _frames(90)
	var fresh := SaveGame.read()
	_check(fresh.get("nest") == "FirstLanding" and fresh.abilities.is_empty(), "the new journey saves cleanly")


## The last words must show from where the kiwi lands, not only at the gate.
func _last_words() -> void:
	game.world.restore({"nest": "Gate", "weight": 0, "pieces": [], "layout": 1, "abilities": ["BRAKE", "KICK"]})
	await _frames(520)
	var shown := 0
	for words: Whisper in game.world.get_node("Whispers").get_children():
		shown += int(words.modulate.a > 0.9)
	_check(shown == 3, "the gate says all it has to say (%d lines)" % shown)


func _damaged_saves() -> void:
	var good := FileAccess.get_file_as_string(SaveGame.path)
	var cases := {
		"empty": "", "half": good.substr(0, good.length() / 2), "not a save": "[1, 2]",
		"bad weight": good.replace("\"weight\": 3", "\"weight\": 900"),
		"bad types": good.replace("\"pieces\": [", "\"pieces\": [\"x\","),
		"from the future": good.replace("\"version\": 1", "\"version\": 99"),
	}
	for label: String in cases:
		_wipe()
		_put(SaveGame.path, cases[label])
		await _start()
		_check(_focus() == "begin", "%s save is not offered" % label)
		SaveGame.write({"layout": 1, "nest": "Stones", "weight": 3, "pieces": [], "abilities": []})
		_check(SaveGame.read().get("nest") == "Stones" and FileAccess.get_file_as_string(SaveGame.path + ".unreadable") == cases[label],
				"%s save is set aside, not erased" % label)
	_wipe()
	_put(SaveGame.path, "garbage")
	_put(SaveGame.path + ".bak", good)
	_check(SaveGame.read().get("nest") == "FirstLanding", "the spare save is used when the main one is damaged")
	_put(SaveGame.path, good.replace("FirstLanding", "NoSuchNest"))
	await _start()
	await _key(KEY_ENTER)
	await _frames(90)
	_check(game.playing and game.world.kiwi.position.x < -1100, "an unknown nest starts from the cliff")
	_wipe()
	_put(SaveGame.path, good.replace("\"layout\": 1", "\"layout\": 0"))
	await _start()
	await _key(KEY_ENTER)
	await _frames(90)
	_check(game.world._pieces().size() == 7, "an older layout uses the level's own pieces")
	_wipe()


func _put(file: String, text: String) -> void:
	var out := FileAccess.open(file, FileAccess.WRITE)
	out.store_string(text)
	out.close()


func _click(text: String) -> void:
	for row in game.menu._list.get_children():
		if row is MenuRow and row.text == text:
			var at: Vector2 = row.get_global_transform_with_canvas() * (row.size / 2.0)
			for down: bool in [true, false]:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.position = at
				event.global_position = at
				event.pressed = down
				get_viewport().push_input(event, true)
				await _frames(2)
			return
	_check(false, "row '%s' is there to click" % text)


func _settings() -> void:
	await _start()
	await _click("settings")
	_check(game.menu._page == "settings", "the mouse works too")
	await _click("reduced motion")
	await _click("reduced motion")
	_check(not Settings.reduced_motion and _focus() == "reduced motion", "and keeps its place")
	await _click("back")
	await _choose("settings")
	await _choose("screen shake")
	_check(Settings.screen_shake == 0.5 and _focus() == "screen shake", "a setting changes in place")
	await _choose("reduced motion")
	game.world.camera.shake(10.0)
	_check(game.world.camera._shake == 0.0, "reduced motion stops the shake")
	await _key(KEY_ESCAPE)
	_check(game.menu._page == "title" and _focus() == "settings", "back returns to where it came from")
	Settings.screen_shake = 1.0
	Settings.reduced_motion = false
	Settings.load_file()
	_check(Settings.screen_shake == 0.5 and Settings.reduced_motion, "settings are remembered")
	_put(Settings.path, "!!! [feel\nscreen_shake=\"lots\"")
	Settings.load_file()
	_check(Settings.screen_shake == 1.0 and not Settings.reduced_motion, "damaged settings fall back")


func _remapping() -> void:
	_wipe()
	await _start()
	await _choose("settings")
	await _choose("controls")
	await _choose("kick / take")
	_check(game.menu._waiting_for == &"kick", "a control waits for a key")
	await _key(KEY_F)
	_check(Controls.title(&"kick") == "F" and _focus() == "kick / take", "a new key is taken")
	await _choose("kick / take")
	await _key(KEY_ESCAPE)
	_check(Controls.title(&"kick") == "F" and game.menu._page == "controls", "escape leaves it alone")
	await _choose("back to nest")
	await _key(KEY_F)
	_check(Controls.title(&"retry") == "F" and Controls.title(&"kick") != "F", "one key never does two things")
	for action in Controls.ACTIONS:
		_check(not Controls._codes(action, false).is_empty(), "%s still has a key" % action)
	_check("F returns" in Controls.fill("{retry} returns"), "hints name the new key")
	Controls.restore_defaults()
	Settings.load_file()
	_check(Controls.title(&"retry") == "F", "keys are remembered")
	await _choose("as they were")
	_check(Controls.title(&"retry") == "R" and Controls.title(&"kick") == "E", "keys can be put back")
	for round in 40:
		var event := InputEventKey.new()
		event.physical_keycode = [KEY_A, KEY_D, KEY_SPACE, KEY_E, KEY_R, KEY_S, KEY_X][randi() % 7]
		Controls.rebind(Controls.ACTIONS.pick_random(), event)
	var seen := {}
	var clash := false
	for action in Controls.ACTIONS:
		var codes := Controls._codes(action, false)
		clash = clash or codes.is_empty()
		for code in codes:
			clash = clash or seen.has(code)
			seen[code] = true
	_check(not clash, "forty random changes leave no clash and no gap")
	Controls.restore_defaults()
	Settings.save_file()


func _pad() -> void:
	_wipe()
	await _start()
	await _button(JOY_BUTTON_DPAD_DOWN)
	_check(_focus() == "settings", "the pad moves through menus")
	await _button(JOY_BUTTON_DPAD_UP)
	await _button(JOY_BUTTON_A)
	await _frames(15)
	_check(game.playing and game.world.kiwi.is_on_floor(), "the pad begins without jumping")
	_check(Controls.fill("{move} {jump}") == "Stick A", "hints name pad buttons")
	_stick(JOY_AXIS_LEFT_X, 0.6)
	await _frames(25)
	_check(game.world.kiwi.velocity.x == game.world.kiwi.run_speed, "a half-tilted stick runs at full speed")
	_stick(JOY_AXIS_LEFT_X, 0.1)
	await _frames(15)
	_check(game.world.kiwi.velocity.x == 0.0, "a resting stick stands still")
	await _button(JOY_BUTTON_A, 6)
	_check(game.world.kiwi.velocity.y < 0.0, "the pad jumps")
	await _frames(40)
	await _button(JOY_BUTTON_START)
	_check(get_tree().paused, "start pauses")
	await _button(JOY_BUTTON_START)
	await _frames(4)
	_check(not get_tree().paused, "start resumes")
	game.world.kiwi.respawn(Vector2(320, 600))
	await _frames(20)
	var calm := game.world.kiwi.velocity.y
	_stick(JOY_AXIS_LEFT_Y, 1.0)
	await _frames(20)
	_check(game.world.kiwi.velocity.y > 400.0, "the stick dives (%.0f, %.0f)" % [calm, game.world.kiwi.velocity.y])
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	await _key(KEY_D)
	_check(Controls.fill("{jump}") == "Space", "hints change back for keys")
