@tool
class_name Cinder
extends Fire
## Burning rock that shakes, then drops when the kiwi comes near below.

enum Step { HANG, SHAKE, DROP, GONE }

@export var drop := 140.0
@export var trigger_width := 100.0
@export var shake_time := 0.27
@export var return_time := 1.25
@export var fall_gravity := 1296.0

var _step := Step.HANG
var _timer := 0.0
var _speed := 0.0

@onready var _start := position


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_timer -= delta
	match _step:
		Step.HANG:
			if _kiwi_below():
				_step = Step.SHAKE
				_timer = shake_time
		Step.SHAKE:
			queue_redraw()
			if _timer <= 0.0:
				_step = Step.DROP
				_speed = 0.0
		Step.DROP:
			_speed += fall_gravity * delta
			position.y += _speed * delta
			if position.y >= _start.y + drop:
				_step = Step.GONE
				_timer = return_time
				burning = false
				hide()
		Step.GONE:
			if _timer <= 0.0:
				reset()
	super(delta)


func reset() -> void:
	if Engine.is_editor_hint():
		return
	_step = Step.HANG
	position = _start
	burning = true
	show()
	queue_redraw()
	reset_physics_interpolation()


func _smother(touched: bool) -> void:
	if touched and burning:
		super(touched)
		_step = Step.GONE
		_timer = return_time


func _kiwi_below() -> bool:
	var kiwi: Node2D = get_tree().get_first_node_in_group("kiwi")
	var away := kiwi.global_position - global_position
	return absf(away.x) < trigger_width and away.y > 0.0 and away.y < drop + 20.0


func _draw() -> void:
	var at := Vector2(randf_range(-2.0, 2.0), 0.0) if _step == Step.SHAKE else Vector2.ZERO
	draw_circle(at, 9.0, GOLD)
	draw_circle(at, 6.0, Color("5a2a1a"))
