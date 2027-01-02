class_name Controls
## Key and button names for hints, and remapping. Hints follow whichever device
## was touched last.

const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"brake", &"kick", &"look_down", &"retry"]
const TITLES: Dictionary[StringName, String] = {
	&"move_left": "left", &"move_right": "right", &"jump": "jump", &"look_down": "look down",
	&"brake": "glide", &"kick": "dash / take", &"retry": "back to nest",
}
const BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}
## Keys that menus need. They cannot be given to an action.
const RESERVED: Array[int] = [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_META]

static var using_pad := false
## Where the mouse is on the screen. Infinite until it first moves.
static var pointer := Vector2.INF
## Goes up whenever a hint might need new wording.
static var revision := 0


## Call with every input event.
static func notice(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = event.position
	var pad := using_pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if pad != using_pad:
		using_pad = pad
		revision += 1


## Which way the player is pointing from `node`: at the mouse, or along a stick.
## Without either, the held direction leans it halfway over.
static func aim(node: Node2D) -> Vector2:
	if using_pad:
		for stick: Vector2 in [
				Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)),
				Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))]:
			if stick.length() > 0.4:
				return stick
	elif pointer.is_finite():
		return pointer - node.get_global_transform_with_canvas().origin
	return Vector2(signf(Input.get_axis("move_left", "move_right")), -1.0)


## Replaces {jump}, {move} and so on with the names of the player's own keys.
static func fill(text: String) -> String:
	if not "{" in text:
		return text
	var move := "Stick" if using_pad else "%s / %s" % [title(&"move_left"), title(&"move_right")]
	text = text.replace("{move}", move).replace("{pointer}", "stick" if using_pad else "cursor")
	text = text.replace("{dash}", title(&"kick") if using_pad else title(&"kick") + " or click")
	for action in ACTIONS:
		text = text.replace("{%s}" % action, title(action))
	return text


## Name of the first key or button for `action` on the current device.
static func title(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if using_pad and event is InputEventJoypadButton:
			return BUTTONS.get(event.button_index, "button %d" % event.button_index)
		if not using_pad and event is InputEventKey:
			return key_name(event.physical_keycode)
	return "unset"


static func key_name(physical: Key) -> String:
	# Names follow the player's layout, while positions stay the same.
	var local := KEY_NONE
	if DisplayServer.get_name() != "headless":
		local = DisplayServer.keyboard_get_keycode_from_physical(physical)
	return OS.get_keycode_string(local if local != KEY_NONE else physical)


static func restore_defaults() -> void:
	InputMap.load_from_project_settings()
	# Godot's own menu actions have no pad buttons for yes and no.
	_add(&"ui_accept", InputEventJoypadButton.new(), JOY_BUTTON_A)
	_add(&"ui_cancel", InputEventJoypadButton.new(), JOY_BUTTON_B)
	_add(&"ui_up", InputEventKey.new(), KEY_W)
	_add(&"ui_down", InputEventKey.new(), KEY_S)
	revision += 1


## True if the event was accepted. If another action used it, the two swap, so
## nothing is ever left without a control.
static func rebind(action: StringName, event: InputEvent) -> bool:
	if event is InputEventKey:
		if event.physical_keycode in RESERVED or event.physical_keycode == KEY_NONE:
			return false
	elif event is InputEventJoypadButton:
		if event.button_index == JOY_BUTTON_START:
			return false
	else:
		return false
	var wanted := _code(event)
	var pad := event is InputEventJoypadButton
	var mine := _codes(action, pad)
	var old: int = mine[0] if mine else 0
	for other in ACTIONS:
		var codes := _codes(other, pad)
		if other == action or not wanted in codes:
			continue
		var at := codes.find(wanted)
		codes.remove_at(at)
		if codes.is_empty():
			codes.append(old)
			mine.erase(old)
		_set_codes(other, pad, codes)
	mine.erase(wanted)
	if old in mine:
		mine.erase(old)
	mine.push_front(wanted)
	_set_codes(action, pad, mine)
	revision += 1
	return true


static func keys_data() -> Dictionary:
	return _data(false)


static func buttons_data() -> Dictionary:
	return _data(true)


## Ignores anything that is not a usable control.
static func from_data(keys: Variant, buttons: Variant) -> void:
	for pad: bool in [false, true]:
		var data: Variant = buttons if pad else keys
		if not data is Dictionary:
			continue
		for action in ACTIONS:
			var listed: Variant = data.get(String(action))
			if not listed is Array:
				continue
			var codes: Array[int] = []
			for code: Variant in listed:
				if code is int and (code >= 0 if pad else code > 0) and not code in codes:
					codes.append(code)
			if codes:
				_set_codes(action, pad, codes)
	revision += 1


static func _data(pad: bool) -> Dictionary:
	var data := {}
	for action in ACTIONS:
		data[String(action)] = _codes(action, pad)
	return data


static func _code(event: InputEvent) -> int:
	return event.button_index if event is InputEventJoypadButton else event.physical_keycode


static func _codes(action: StringName, pad: bool) -> Array[int]:
	var codes: Array[int] = []
	for event in InputMap.action_get_events(action):
		if (event is InputEventJoypadButton) if pad else (event is InputEventKey):
			codes.append(_code(event))
	return codes


static func _set_codes(action: StringName, pad: bool, codes: Array[int]) -> void:
	for event in InputMap.action_get_events(action):
		if (event is InputEventJoypadButton) if pad else (event is InputEventKey):
			InputMap.action_erase_event(action, event)
	for code in codes:
		_add(action, InputEventJoypadButton.new() if pad else InputEventKey.new(), code)


static func _add(action: StringName, event: InputEvent, code: int) -> void:
	if event is InputEventJoypadButton:
		event.button_index = code
	else:
		event.physical_keycode = code
	event.device = -1
	InputMap.action_add_event(action, event)
