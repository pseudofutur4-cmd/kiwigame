class_name Quill
## Writes with Codex's Quill fonts: whole pixels, a thin dark edge and a small
## shadow. Bitmap fonts have no outlines of their own.

const THEME := preload("res://scenes/quill_theme.tres")
const TEXT_SIZE := 11
const TITLE_SIZE := 44

const INK := Color("fff1c4")
const CHOSEN := Color("ffbc66")
const SHADE := Color("1b1524")
const TITLE_SHADE := Color("874051")

const EDGE: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]

## Stand-ins for two damaged letters, until the font itself is mended. Each
## row is one line of pixels.
const STAND_INS: Dictionary[String, Array] = {
	"f": ["....", "..##", ".#..", "###.", ".#..", ".#..", ".#..", ".#..", "....", "....", "...."],
	"P": [".....", "####.", "#...#", "#...#", "####.", "#....", "#....", "#....", ".....", ".....", "....."],
}
## A pixel that is only lit while the letter is damaged.
const DAMAGE: Dictionary[String, Vector2i] = {"f": Vector2i(0, 0), "P": Vector2i(1, 8)}

static var _ready := false


static func text_font() -> Font:
	_prepare()
	return THEME.default_font


static func title_font() -> Font:
	_prepare()
	return THEME.get_font("font", "Title")


## Draws `words` inside `box`, one line under another, centred top to bottom.
static func write(item: CanvasItem, words: String, box: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER, colour := INK) -> void:
	var font := text_font()
	var lines := words.split("\n")
	var step := TEXT_SIZE + 3
	var top := roundf(box.get_center().y - (lines.size() * step - 3) / 2.0) + font.get_ascent(TEXT_SIZE)
	for i in lines.size():
		var at := Vector2(_left(font, lines[i], TEXT_SIZE, box, align), top + i * step)
		for edge in EDGE:
			item.draw_string(font, at + edge, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, SHADE)
		item.draw_string(font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, colour)


static func write_title(item: CanvasItem, words: String, box: Rect2) -> void:
	var font := title_font()
	var at := Vector2(_left(font, words, TITLE_SIZE, box, HORIZONTAL_ALIGNMENT_CENTER),
			roundf(box.get_center().y - TITLE_SIZE / 2.0) + font.get_ascent(TITLE_SIZE))
	for drop: Vector2 in [Vector2(1, 1), Vector2(1, 2), Vector2(1, 3)]:
		item.draw_string(font, at + drop, words, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, TITLE_SHADE)
	item.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, INK)


static func width(words: String) -> float:
	return text_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x


static func _left(font: Font, words: String, size: int, box: Rect2, align: HorizontalAlignment) -> float:
	var spare := box.size.x - font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	match align:
		HORIZONTAL_ALIGNMENT_LEFT:
			spare = 0.0
		HORIZONTAL_ALIGNMENT_CENTER:
			spare /= 2.0
	return roundf(box.position.x + spare)


## Letters that Quill lacks, such as accented key names, use Godot's own font.
static func _prepare() -> void:
	if _ready:
		return
	_ready = true
	for font: FontFile in [THEME.default_font, THEME.get_font("font", "Title")]:
		font.fallbacks = [ThemeDB.fallback_font]
	_mend(THEME.default_font)


## Changes the font in memory only. The artwork on disk is left alone, and a
## letter that has been mended there is used as it is.
static func _mend(font: FontFile) -> void:
	var size := Vector2i(TEXT_SIZE, 0)
	for letter in STAND_INS:
		var code := letter.unicode_at(0)
		var page := font.get_glyph_texture_idx(0, size, code)
		var sheet := font.get_texture_image(0, size, page)
		var cell := Rect2i(font.get_glyph_uv_rect(0, size, code))
		if sheet.get_pixelv(cell.position + DAMAGE[letter]).a < 0.5:
			continue
		for y in cell.size.y:
			for x in cell.size.x:
				var lit: bool = STAND_INS[letter][y][x] == "#"
				sheet.set_pixel(cell.position.x + x, cell.position.y + y, Color.WHITE if lit else Color(1, 1, 1, 0))
		font.set_texture_image(0, size, page, sheet)
