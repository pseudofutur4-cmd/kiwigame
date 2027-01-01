class_name FeatherCursor
extends CanvasLayer
## Takes the place of the mouse arrow. In play the stem rests in a cup on the
## exact point the mouse is at, and the feather swings round it to point away
## from the kiwi. In menus it is a still pointer that clicks with its tip.

## Finished artwork is used as soon as both images exist. Each points right,
## with the stem's end at STEM and the feather's tip at TIP. Until then simple
## shapes stand in.
const ART := "res://art/cursor/feather.png"
const CUP_ART := "res://art/cursor/cup.png"
const STEM := Vector2(6, 12)
const TIP := Vector2(24, 12)
## Matches the size of the kiwi's own pixels on screen.
const ART_SCALE := 1.5

## The shapes are drawn larger and shrunk by this. Their tip is at SHAPE_TIP.
const SHAPE_SCALE := 0.8
const SHAPE_TIP := Vector2(34, 0)
## The slant of the Windows arrow, mirrored: up, and a little to the right.
const MENU_ANGLE := deg_to_rad(-67.5)

const FEATHER := Color("fff1c4")
const CUP := Color("ffd98a")
const INK := Color("1b1524")
## Closer than this the direction means little, so the feather holds still.
const TOO_NEAR := 10.0
const TURN_SPEED := 14.0

@export var game: Game

## Angle from the kiwi to the mouse.
var angle := -PI / 4.0
var _time := 0.0
var _art: Texture2D
var _cup_art: Texture2D
var _mouse := Vector2.ZERO
var _in_menu := false

@onready var _drawing := Node2D.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(ART) and ResourceLoader.exists(CUP_ART):
		_art = load(ART)
		_cup_art = load(CUP_ART)
	_drawing.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_drawing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
		_drawing.rotation = MENU_ANGLE
		var tip := (TIP - STEM) * ART_SCALE if _art else SHAPE_TIP * SHAPE_SCALE
		_drawing.position = _mouse - tip.rotated(MENU_ANGLE)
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


## Drawn pointing right, with the end of the stem at the origin.
func _draw_feather() -> void:
	# In play the feather floats a little in and out of its cup.
	var drift := Vector2.ZERO if _in_menu else Vector2(1.2 + 1.2 * sin(_time * 2.6), 0)
	if _art:
		_drawing.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * ART_SCALE)
		if not _in_menu:
			_drawing.draw_texture(_cup_art, -STEM)
		_drawing.draw_texture(_art, -STEM + drift * SHAPE_SCALE / ART_SCALE)
		return
	if not _in_menu:
		_drawing.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * SHAPE_SCALE)
		_draw_cup()
	_drawing.draw_set_transform(drift * SHAPE_SCALE, 0.0, Vector2.ONE * SHAPE_SCALE)
	_draw_shapes()


## Like the nest's, it cradles the stem.
func _draw_cup() -> void:
	var cup := PackedVector2Array()
	for i in 13:
		cup.append(Vector2(3, 0) + Vector2.from_angle(lerpf(PI * 0.42, PI * 1.58, i / 12.0)) * 11.0)
	for i in 13:
		cup.append(Vector2(6, 0) + Vector2.from_angle(lerpf(PI * 1.58, PI * 0.42, i / 12.0)) * 9.5)
	_shape(cup, CUP)


func _draw_shapes() -> void:
	var stem := PackedVector2Array([Vector2(-1, 2), Vector2(3, 0.5), Vector2(10, 0)])
	_drawing.draw_polyline(stem, INK, 4.0)
	_shape(PackedVector2Array([Vector2(9, -4), Vector2(15, -7), Vector2(34, 0), Vector2(15, 7), Vector2(9, 4)]), FEATHER)
	_drawing.draw_polyline(stem, FEATHER, 1.5)
	_drawing.draw_line(Vector2(9, 0), Vector2(28, 0), INK, 1.0)
	for x: float in [13.0, 17.0, 21.0]:
		_drawing.draw_line(Vector2(x, 0), Vector2(x + 3, -3), INK, 1.0)
		_drawing.draw_line(Vector2(x, 0), Vector2(x + 3, 3), INK, 1.0)


func _shape(points: PackedVector2Array, colour: Color) -> void:
	_drawing.draw_colored_polygon(points, colour)
	points.append(points[0])
	_drawing.draw_polyline(points, INK, 1.5)
