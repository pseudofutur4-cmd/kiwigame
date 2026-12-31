class_name KiwiVisual
extends Node2D
## Draws the kiwi. Uses sprites when ART exists, simple shapes otherwise.
## See art/README.md for the animation names and frame layout.

const ART := "res://art/kiwi/kiwi_frames.tres"
const ANIMATIONS: Dictionary[Kiwi.State, StringName] = {
	Kiwi.State.IDLE: &"idle",
	Kiwi.State.RUN: &"run",
	Kiwi.State.RISE: &"jump",
	Kiwi.State.FALL: &"fall",
	Kiwi.State.BRAKE: &"brake",
	Kiwi.State.DASH: &"dash",
	Kiwi.State.WALL: &"wall",
}
## Shown when an animation has not been drawn yet.
const FALLBACK: Dictionary[StringName, StringName] = {
	&"run": &"idle", &"jump": &"idle", &"fall": &"jump",
	&"brake": &"fall", &"dash": &"fall", &"wall": &"fall",
}

const BODY := Color("a97b4e")
const BEAK := Color("e8d3a2")
const EYE := Color("1b1412")
const WING := Color("d3ab78")

var sprite: AnimatedSprite2D

var _time := 0.0
var _squash := Vector2.ONE

@onready var kiwi: Kiwi = get_parent()


func _ready() -> void:
	# Squash and stretch from the feet, so the kiwi never leaves the floor.
	position.y = Kiwi.HALF_HEIGHT
	kiwi.jumped.connect(func() -> void: _squash = Vector2(0.75, 1.3))
	kiwi.wall_jumped.connect(func(_away: float) -> void: _squash = Vector2(0.75, 1.3))
	kiwi.dashed.connect(func() -> void: _squash = Vector2(1.4, 0.7))
	kiwi.climbed.connect(func() -> void: _squash = Vector2(0.85, 1.15))
	kiwi.landed.connect(_on_landed)
	kiwi.hurt.connect(hide)
	kiwi.respawned.connect(_on_respawned)
	if ResourceLoader.exists(ART):
		use_frames(load(ART))


func _process(delta: float) -> void:
	_time += delta
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))
	scale = _squash * Vector2(kiwi.facing, 1.0)
	if sprite:
		_play(ANIMATIONS[kiwi.state])
		return
	var tilt := 0.0
	match kiwi.state:
		Kiwi.State.FALL:
			tilt = 0.35 * clampf(kiwi.velocity.y / 300.0, 0.0, 1.0)
		Kiwi.State.RISE:
			tilt = -0.25
		Kiwi.State.DASH:
			tilt = 0.15
	rotation = lerp_angle(rotation, tilt * kiwi.facing, 1.0 - exp(-14.0 * delta))
	queue_redraw()


## Switches to sprites, or back to shapes when `frames` is null.
func use_frames(frames: SpriteFrames) -> void:
	if sprite:
		sprite.queue_free()
		sprite = null
	if frames:
		sprite = AnimatedSprite2D.new()
		sprite.sprite_frames = frames
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rotation = 0.0
		add_child(sprite)
		_play(&"idle")
	queue_redraw()


func _play(title: StringName) -> void:
	var frames := sprite.sprite_frames
	while not frames.has_animation(title) and FALLBACK.has(title):
		title = FALLBACK[title]
	if not frames.has_animation(title) or frames.get_frame_count(title) == 0:
		return
	if sprite.animation != title or not sprite.is_playing():
		sprite.play(title)
	# The bottom edge of a frame is the ground.
	sprite.offset.y = -frames.get_frame_texture(title, 0).get_height() / 2.0


func _on_landed(speed: float) -> void:
	var weight := clampf(speed / 400.0, 0.0, 1.0)
	_squash = Vector2(1.0 + 0.4 * weight, 1.0 - 0.35 * weight)


func _on_respawned() -> void:
	_squash = Vector2.ONE
	rotation = 0.0
	show()


func _draw() -> void:
	if sprite:
		return
	draw_set_transform(Vector2(0, -Kiwi.HALF_HEIGHT))
	var swing := sin(_time * 22.0) * 3.0 if kiwi.state == Kiwi.State.RUN else 0.0
	draw_line(Vector2(-1, 3), Vector2(-1 + swing, 7), BEAK, 1.5)
	draw_line(Vector2(2, 3), Vector2(2 - swing, 7), BEAK, 1.5)
	var body := BODY.lerp(Color.WHITE, 0.7) if kiwi.state == Kiwi.State.DASH else BODY
	draw_circle(Vector2(-1, 0), 6.0, body)
	draw_circle(Vector2(4, -4), 3.5, body)
	draw_line(Vector2(7, -4), Vector2(13, -2), BEAK, 1.5)
	draw_circle(Vector2(5, -5), 1.0, EYE)
	match kiwi.state:
		Kiwi.State.BRAKE:
			# The wing droops as the brake runs out.
			var strength := kiwi.brake_left / kiwi.brake_time
			var flap := sin(_time * 40.0) * 2.0
			draw_line(Vector2(-2, -1), Vector2(-9, lerpf(3.0, -8.0, strength) + flap), WING, 3.0)
		Kiwi.State.DASH:
			draw_line(Vector2(-2, -1), Vector2(-11, -1), WING, 3.0)
		Kiwi.State.WALL:
			draw_line(Vector2(2, 2), Vector2(7, 0), BEAK, 1.5)
			draw_line(Vector2(2, 4), Vector2(7, 4), BEAK, 1.5)
		_:
			draw_line(Vector2(-2, -1), Vector2(-5, 1), WING, 2.0)
