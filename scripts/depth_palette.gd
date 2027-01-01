class_name DepthPalette
## Colours by world depth: pale morning at the top, embers at the bottom.

const DEPTHS: Array[float] = [-200.0, 1600.0, 2700.0, 3700.0, 5000.0, 7200.0]
const SKY: Array[Color] = [
	Color("a9c9d8"), Color("8a9aa8"), Color("4d4a66"), Color("3d2138"), Color("3a0f14"), Color("5c160c"),
]
const ROCK: Array[Color] = [
	Color("5d6b58"), Color("4c5560"), Color("2f2b42"), Color("1f1020"), Color("140508"), Color("0d0304"),
]


static func sky(y: float) -> Color:
	return _sample(SKY, y)


## True if a box at `node` could be seen now. Saves redrawing what cannot.
static func on_screen(node: CanvasItem, size: Vector2) -> bool:
	if Engine.is_editor_hint():
		return true
	var corner: Vector2 = node.get_global_transform_with_canvas().origin
	return node.get_viewport_rect().grow(40.0).intersects(Rect2(corner, size))


static func rock(y: float) -> Color:
	return _sample(ROCK, y)


static func _sample(colours: Array[Color], y: float) -> Color:
	for i in range(1, DEPTHS.size()):
		if y < DEPTHS[i]:
			var t := clampf(inverse_lerp(DEPTHS[i - 1], DEPTHS[i], y), 0.0, 1.0)
			return colours[i - 1].lerp(colours[i], t)
	return colours[-1]
