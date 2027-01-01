class_name FeatherCursor
extends CanvasLayer
## Takes the place of the mouse arrow. In play the stem rests in a cup on the
## exact point the mouse is at, and the feather swings round it to point away
## from the kiwi. In menus it is a still pointer that clicks with its tip.

## The artwork points right, with the stem's end at STEM. The feather and its
## cup must not touch, so that they can be told apart.
const ART := preload("res://art/cursor/feather.png")
const STEM := Vector2(8, 16)
const ART_SCALE := 1.0
## Each pixel is enlarged this much before turning, then drawn smoothly at its
## real size. Pixels stay square and crisp, but slanted edges do not crawl.
const DETAIL := 4

## The slant of the Windows arrow, mirrored: up, and a little to the right.
const MENU_ANGLE := deg_to_rad(-67.5)

## Closer than this the direction means little, so the feather holds still.
const TOO_NEAR := 10.0
const TURN_SPEED := 14.0

@export var game: Game

## Angle from the kiwi to the mouse.
var angle := -PI / 4.0
var _time := 0.0
## From the stem's end to the feather's tip, as drawn.
var tip := Vector2.ZERO
var _feather: Texture2D
var _cup: Texture2D
var _mouse := Vector2.ZERO
var _in_menu := false

@onready var _drawing := Node2D.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_split_art()
	_drawing.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_drawing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_drawing.draw.connect(_draw_feather)
	add_child(_drawing)
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
		if not visible:
			angle = _wanted_angle()
			show()
		_place()
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		hide()


func _process(delta: float) -> void:
	if not visible:
		return
	if not Settings.reduced_motion:
		_time += delta
	if _in_menu and not game.menu.is_open():
		angle = _wanted_angle()
	angle = lerp_angle(angle, _wanted_angle(), 1.0 - exp(-TURN_SPEED * delta))
	_place()
	_drawing.queue_redraw()


func _place() -> void:
	_in_menu = game.menu.is_open()
	if _in_menu:
		_drawing.rotation = MENU_ANGLE - tip.angle()
		_drawing.position = _mouse - tip.rotated(_drawing.rotation)
	else:
		_drawing.rotation = angle + 0.06 * sin(_time * 1.7)
		_drawing.position = _mouse


func _wanted_angle() -> float:
	if not is_instance_valid(game.world):
		return angle
	var kiwi := game.world.kiwi
	var seen_at := kiwi.get_global_transform_with_canvas().origin
	var away := _mouse - seen_at
	return away.angle() if away.length() > TOO_NEAR else angle


## Lifts the feather out of the artwork, from the stem outwards. What is left
## is the cup.
func _split_art() -> void:
	# A copy, since the artwork itself may be shared.
	var cup: Image = ART.get_image().duplicate()
	cup.convert(Image.FORMAT_RGBA8)
	var feather := Image.create(cup.get_width(), cup.get_height(), false, Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, cup.get_size())
	var next: Array[Vector2i] = [Vector2i(STEM)]
	while not next.is_empty():
		var at: Vector2i = next.pop_back()
		if not whole.has_point(at) or cup.get_pixelv(at).a == 0.0:
			continue
		feather.set_pixelv(at, cup.get_pixelv(at))
		cup.set_pixelv(at, Color.TRANSPARENT)
		var reach := Vector2(at) + Vector2(0.5, 0.5) - STEM
		if reach.length() > tip.length():
			tip = reach
		for x in range(-1, 2):
			for y in range(-1, 2):
				next.append(at + Vector2i(x, y))
	tip *= ART_SCALE
	for part: Image in [feather, cup]:
		part.resize(part.get_width() * DETAIL, part.get_height() * DETAIL, Image.INTERPOLATE_NEAREST)
	_feather = ImageTexture.create_from_image(feather)
	_cup = ImageTexture.create_from_image(cup)


func _draw_feather() -> void:
	_drawing.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * ART_SCALE / DETAIL)
	if _in_menu:
		_drawing.draw_texture(_feather, -STEM * DETAIL)
		return
	_drawing.draw_texture(_cup, -STEM * DETAIL)
	# The feather floats a little in and out of its cup.
	_drawing.draw_texture(_feather, (-STEM + Vector2(1.0 + sin(_time * 2.6), 0)) * DETAIL)
