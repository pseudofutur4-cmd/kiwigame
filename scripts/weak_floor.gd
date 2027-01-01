@tool
class_name WeakFloor
extends Block
## Breaks under a whole, diving kiwi or a kicked piece of weight.

const SHARD_TIME := 0.5

var _broken := false
## Counts down while the floor shows that it felt a landing but held.
var _knocked := 0.0
var _shards := 0.0


func _process(delta: float) -> void:
	if _knocked <= 0.0 and _shards <= 0.0:
		return
	_knocked -= delta
	_shards -= delta
	queue_redraw()


## A landing too light or too slow to break it.
func knock() -> void:
	_knocked = 0.35


func smash() -> void:
	_shards = SHARD_TIME
	_set_broken(true)


func reset() -> void:
	_shards = 0.0
	_set_broken(false)


func is_solid() -> bool:
	return not _broken


func _set_broken(value: bool) -> void:
	_broken = value
	$Shape.set_deferred("disabled", value)
	queue_redraw()


func _draw() -> void:
	if _broken:
		_draw_shards()
		return
	if _knocked > 0.0:
		draw_set_transform(Vector2(0.0, 2.0 * sin(_knocked * 50.0) * _knocked / 0.35))
	super()
	# Dashed seams set it apart from solid ground.
	var x := 4.0
	while x < size.x - 6.0:
		draw_line(Vector2(x, size.y / 2.0), Vector2(x + 6.0, size.y / 2.0), Color("fff1c4") if _knocked > 0.0 else Color("b9a58a"), 2.0)
		x += 12.0


func _draw_shards() -> void:
	if _shards <= 0.0:
		return
	var t := SHARD_TIME - _shards
	var colour := Color(DepthPalette.rock(global_position.y).lightened(0.35), _shards / SHARD_TIME)
	for i in int(size.x / 12.0):
		var side := (i * 37 % 11 - 5) * 9.0
		var at := Vector2(i * 12.0 + 6.0 + side * t, size.y / 2.0 + (i * 53 % 7) * 12.0 * t + 420.0 * t * t)
		draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), colour)
