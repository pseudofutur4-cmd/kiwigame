extends Node2D
## Small moving touches over the painted falls and lake, which stay untouched:
## glints running down the falls, drops where they land, light on the lake, and
## a little dust.

const LIGHT := Color("a0b8c0")
## Left edge and top of painted strands of water.
const STRANDS: Array[Vector2] = [
	Vector2(153, 62), Vector2(156, 60), Vector2(160, 58), Vector2(162, 57), Vector2(177, 51),
	Vector2(501, 46), Vector2(503, 45), Vector2(506, 44), Vector2(524, 47), Vector2(542, 53), Vector2(544, 54),
]
const SURFACE := 296.0
const POOLS: Array[Vector2] = [Vector2(165, 24), Vector2(524, 30)]

var elapsed := 0.0:
	set(value):
		if value != elapsed:
			elapsed = value
			queue_redraw()


func _draw() -> void:
	for i in STRANDS.size():
		var top := STRANDS[i].y
		var drop := SURFACE - top
		for k in 3:
			var luck := hash(Vector2i(i, k))
			var at := fposmod(elapsed * (52.0 + luck % 17) + luck % 251, drop + 40.0)
			var from := maxf(at - 9.0 - luck % 8, 0.0)
			var to := minf(at, drop)
			if to > from:
				_dot(Vector2(STRANDS[i].x, top + from), Vector2(1, to - from), 0.55)
	for pool in POOLS:
		for k in 9:
			var luck := hash(Vector2i(int(pool.x), k))
			var life := fposmod(elapsed * 0.9 + (luck % 100) / 100.0, 1.0)
			var turn := int(floorf(elapsed * 0.9 + (luck % 100) / 100.0))
			var x := pool.x + (hash(Vector2i(luck, turn)) % 200 / 100.0 - 1.0) * pool.y
			_dot(Vector2(x, SURFACE - 7.0 * sin(life * PI)), Vector2.ONE, 0.6 * (1.0 - life))
	for k in 16:
		var luck := hash(Vector2i(k, 77))
		var glow := maxf(sin(elapsed * (0.5 + luck % 5 * 0.08) + luck % 63), 0.0)
		_dot(Vector2(130 + luck % 460, 300 + (luck >> 10) % 36), Vector2(3 + luck % 4, 1), 0.45 * glow)
	for k in 12:
		var luck := hash(Vector2i(k, 991))
		var at := Vector2(
				fposmod(luck % 720 + elapsed * (2.0 + luck % 3) + 9.0 * sin(elapsed * 0.3 + k), 720.0),
				fposmod((luck >> 9) % 290 + elapsed * (1.5 + k % 3), 290.0))
		_dot(at, Vector2.ONE, 0.5 * sin(PI * at.y / 290.0))


## Measured from the painting's top-left corner.
func _dot(at: Vector2, size: Vector2, alpha: float) -> void:
	draw_rect(Rect2((at - Hollow.ART / 2.0).round(), size.round()), Color(LIGHT, alpha))
