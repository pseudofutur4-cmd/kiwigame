class_name Settings
## The player's preferences. Saved apart from progress, so either can be lost
## without harming the other.

static var path := "user://settings.cfg"

## 0 to 1. Scales every camera jolt.
static var screen_shake := 1.0
## Stills the screen: no shake, no rushing air, gentler squash.
static var reduced_motion := false
static var fullscreen := false
## Only whole-number scaling. Leaves a border on some screens.
static var even_pixels := false


static func shake_scale() -> float:
	return 0.0 if reduced_motion else screen_shake


## Missing or damaged files leave the defaults in place.
static func load_file() -> void:
	screen_shake = 1.0
	reduced_motion = false
	fullscreen = false
	even_pixels = false
	Controls.restore_defaults()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	var shake: Variant = file.get_value("feel", "screen_shake", 1.0)
	if shake is float or shake is int:
		screen_shake = clampf(shake, 0.0, 1.0)
	reduced_motion = _flag(file, "feel", "reduced_motion")
	fullscreen = _flag(file, "screen", "fullscreen")
	even_pixels = _flag(file, "screen", "even_pixels")
	Controls.from_data(file.get_value("controls", "keys", {}), file.get_value("controls", "buttons", {}))


static func save_file() -> void:
	var file := ConfigFile.new()
	file.set_value("feel", "screen_shake", screen_shake)
	file.set_value("feel", "reduced_motion", reduced_motion)
	file.set_value("screen", "fullscreen", fullscreen)
	file.set_value("screen", "even_pixels", even_pixels)
	file.set_value("controls", "keys", Controls.keys_data())
	file.set_value("controls", "buttons", Controls.buttons_data())
	if file.save(path) != OK:
		push_warning("Settings could not be saved.")


static func apply_to(window: Window) -> void:
	window.content_scale_stretch = (Window.CONTENT_SCALE_STRETCH_INTEGER if even_pixels
			else Window.CONTENT_SCALE_STRETCH_FRACTIONAL)
	var full := window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if full != fullscreen:
		window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


static func _flag(file: ConfigFile, section: String, key: String) -> bool:
	var value: Variant = file.get_value(section, key, false)
	return value if value is bool else false
