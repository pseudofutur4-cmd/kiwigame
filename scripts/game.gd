class_name Game
extends Node
## Joins the world, the menus and the saved progress.

const WORLD := preload("res://scenes/world.tscn")

var world: World
var playing := false

@onready var menu: Menu = $Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.load_file()
	Settings.apply_to(get_window())
	menu.begin.connect(_begin)
	menu.carry_on.connect(func() -> void: menu.cover_while(_carry_on))
	menu.resume.connect(_resume)
	menu.to_nest.connect(_to_nest)
	menu.to_title.connect(func() -> void: menu.cover_while(_open_title))
	menu.quit.connect(get_tree().quit)
	_open_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause()


func _input(event: InputEvent) -> void:
	Controls.notice(event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause()


func pause() -> void:
	if playing and not menu.is_open() and not menu.is_covered():
		get_tree().paused = true
		menu.open_pause()


## The cliff waits behind the title, so beginning is a single step.
func _open_title() -> void:
	_new_world()
	playing = false
	world.held = true
	get_tree().paused = false
	menu.has_progress = SaveGame.exists()
	menu.open_title()


func _begin() -> void:
	menu.close()
	playing = true
	await _let_go_of_keys()
	world.held = false


func _carry_on() -> void:
	# Each readable save names a nest. If this version lacks it, start over.
	world.restore(SaveGame.read())
	world.held = false
	playing = true
	menu.close()


func _resume() -> void:
	menu.close()
	await _let_go_of_keys()
	if not menu.is_open():
		get_tree().paused = false


func _to_nest() -> void:
	menu.close()
	get_tree().paused = false
	world.retry()


## The press that closed a menu must not also make the kiwi jump.
func _let_go_of_keys() -> void:
	for i in 2:
		await get_tree().physics_frame


func _new_world() -> void:
	if world:
		world.free()
	world = WORLD.instantiate()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.progressed.connect(func() -> void: SaveGame.write(world.snapshot()))
	add_child(world)
	move_child(world, 0)
