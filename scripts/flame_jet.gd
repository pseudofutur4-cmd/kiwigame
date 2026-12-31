@tool
class_name FlameJet
extends Fire
## Flame that switches on and off. Its origin is the top-left corner.

const WARNING := 0.4

@export var size := Vector2(24, 80):
	set(value):
		size = value
		_refresh()
@export var on_time := 0.9
## 0 burns without a break.
@export var off_time := 1.1
## Seconds into the cycle at the start. The cycle begins with the flame off.
@export var offset := 0.0

var _time := 0.0


func _ready() -> void:
	_refresh()
	super()


func _physics_process(delta: float) -> void:
	_time += delta
	burning = off_time <= 0.0 or _cycle() >= off_time
	queue_redraw()
	super(delta)


func reset() -> void:
	_time = offset
	burning = off_time <= 0.0


func _cycle() -> float:
	return fposmod(_time, on_time + off_time)


func _refresh() -> void:
	if not is_node_ready():
		return
	var rect := RectangleShape2D.new()
	rect.size = (size - Vector2(4, 4)).maxf(2.0)
	var shape: CollisionShape2D = $Shape
	shape.shape = rect
	shape.position = size / 2.0
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	if burning or Engine.is_editor_hint():
		draw_rect(box, Color(GOLD, 0.75 + 0.15 * sin(_time * 40.0)))
		draw_rect(box.grow_individual(-size.x * 0.25, -size.y * 0.25,
				-size.x * 0.25, -size.y * 0.25), Color("fff3c9"))
	elif _cycle() > off_time - WARNING:
		draw_rect(box, Color(GOLD, 0.35), false, 2.0)
	else:
		draw_rect(box, Color(GOLD, 0.12), false, 1.0)
