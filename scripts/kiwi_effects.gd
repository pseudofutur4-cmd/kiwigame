class_name KiwiEffects
extends Node2D
## Dust, kick puffs and retry burst. Kept apart from the kiwi's own sprite.

const DUST := Color("d9cdb4")
const SPARK := Color("fff1c4")
const GRAVITY := 60.0

class Puff:
	var at: Vector2
	var motion: Vector2
	var size: float
	var life: float
	var left: float
	var colour: Color

var _puffs: Array[Puff] = []

@onready var kiwi: Kiwi = get_parent()


func _ready() -> void:
	# Stay in the world instead of moving with the kiwi.
	top_level = true
	global_position = Vector2.ZERO
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	kiwi.jumped.connect(func() -> void: _dust(4, _feet(), 30.0))
	kiwi.landed.connect(_on_landed)
	kiwi.kicked.connect(_on_kicked)
	kiwi.hurt.connect(_burst)


func _process(delta: float) -> void:
	if kiwi.is_dashing():
		_add(kiwi.global_position + Vector2(randf_range(-3, 3), randf_range(-3, 3)), Vector2(0, -20), 4.0, 0.22, Color(SPARK, 0.55))
	if _puffs.is_empty():
		return
	for puff in _puffs:
		puff.left -= delta
		puff.at += puff.motion * delta
		puff.motion.y += GRAVITY * delta
	_puffs = _puffs.filter(func(puff: Puff) -> bool: return puff.left > 0.0)
	queue_redraw()


func _draw() -> void:
	for puff in _puffs:
		var t := puff.left / puff.life
		draw_circle(puff.at, puff.size * t, Color(puff.colour, puff.colour.a * t))


func _feet() -> Vector2:
	return kiwi.global_position + Vector2(0.0, Kiwi.HALF_HEIGHT)


func _on_landed(speed: float) -> void:
	if speed > 100.0:
		_dust(int(remap(minf(speed, 450.0), 100.0, 450.0, 3.0, 12.0)), _feet(), speed * 0.18)


## Dust bursts out behind a dash.
func _on_kicked(at: Vector2, along: Vector2) -> void:
	for i in 10:
		var motion := -along.rotated(randf_range(-0.7, 0.7)) * randf_range(60.0, 170.0)
		_add(at - along * 5.0, motion, randf_range(1.5, 3.0), 0.3, DUST)


func _dust(count: int, at: Vector2, speed: float) -> void:
	for i in count:
		var motion := Vector2(randf_range(-speed, speed), randf_range(-speed * 0.5, 0.0))
		_add(at, motion, randf_range(1.5, 3.0), 0.35, DUST)


func _burst() -> void:
	# Fire reports contact every frame until the retry begins.
	if not kiwi.get_node("Visual").visible and not _puffs.is_empty():
		return
	for i in 12:
		_add(kiwi.global_position, Vector2.from_angle(TAU * i / 12.0) * 130.0, 3.5, 0.3, SPARK)


func _add(at: Vector2, motion: Vector2, size: float, life: float, colour: Color) -> void:
	var puff := Puff.new()
	puff.at = at
	puff.motion = motion
	puff.size = size
	puff.life = life
	puff.left = life
	puff.colour = colour
	_puffs.append(puff)
