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
	Kiwi.State.KICK: &"kick",
}
## Shown when an animation has not been drawn yet.
const FALLBACK: Dictionary[StringName, StringName] = {
	&"run": &"idle", &"jump": &"idle", &"fall": &"jump",
	&"brake": &"fall", &"kick": &"jump",
}

const PALE := preload("res://scripts/kiwi_pale.gdshader")
## Look of a kiwi with no weight left.
const EMPTY_SCALE := Vector2(0.78, 0.88)
const EMPTY_PALENESS := 0.6

## The run loop was drawn for a slower step. This matches feet to ground.
const RUN_PACE := 1.62
## Left alone on the cliff, the kiwi practises: a hop with its wings out.
const PRACTICE_WAIT := 4.5
const PRACTICE_TIME := 0.5
const PRACTICE_HEIGHT := 7.0

const BODY := Color("a97b4e")
const BEAK := Color("e8d3a2")
const EYE := Color("1b1412")
const WING := Color("d3ab78")

var sprite: AnimatedSprite2D

var _time := 0.0
var _squash := Vector2.ONE
var _lightness := 0.0
var _still := 0.0

@onready var kiwi: Kiwi = get_parent()


func _ready() -> void:
	# Squash and stretch from the feet, so the kiwi never leaves the floor.
	position.y = Kiwi.HALF_HEIGHT
	kiwi.jumped.connect(func() -> void: _squeeze(Vector2(0.75, 1.3)))
	kiwi.kicked.connect(func(_at: Vector2, _along: Vector2) -> void: _squeeze(Vector2(0.65, 1.45)))
	kiwi.weight_changed.connect(queue_redraw)
	kiwi.unlocked.connect(func(_ability: Kiwi.Ability) -> void: queue_redraw())
	kiwi.climbed.connect(func() -> void: _squeeze(Vector2(0.85, 1.15)))
	kiwi.landed.connect(_on_landed)
	kiwi.hurt.connect(hide)
	kiwi.respawned.connect(_on_respawned)
	if ResourceLoader.exists(ART):
		use_frames(load(ART))


func _process(delta: float) -> void:
	_time += delta
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))
	scale = _squash * Vector2(kiwi.facing, 1.0)
	_lightness = lerpf(_lightness, kiwi.lightness(), 1.0 - exp(-10.0 * delta))
	if sprite:
		_play(&"fall" if _practise(delta) else ANIMATIONS[kiwi.state])
		sprite.speed_scale = RUN_PACE if kiwi.state == Kiwi.State.RUN else 1.0
		_show_lightness()
		return
	var tilt := 0.0
	match kiwi.state:
		Kiwi.State.FALL:
			tilt = 0.35 * clampf(kiwi.velocity.y / 300.0, 0.0, 1.0)
		Kiwi.State.RISE:
			tilt = -0.25
		Kiwi.State.KICK:
			tilt = -0.4
	rotation = lerp_angle(rotation, tilt * kiwi.facing, 1.0 - exp(-14.0 * delta))
	queue_redraw()


## Returns true while the kiwi is in the air of its own small hop. The hitbox
## stays on the ground, and any real move ends it.
func _practise(delta: float) -> bool:
	_still = _still + delta if kiwi.restless and kiwi.state == Kiwi.State.IDLE else 0.0
	var t := (_still - PRACTICE_WAIT) / PRACTICE_TIME
	if t >= 1.0:
		_still = 0.0
		_squeeze(Vector2(1.2, 0.8))
	var hopping := t > 0.0 and t < 1.0
	position.y = Kiwi.HALF_HEIGHT - (4.0 * t * (1.0 - t) * PRACTICE_HEIGHT if hopping else 0.0)
	return hopping


func _squeeze(amount: Vector2) -> void:
	_squash = Vector2.ONE.lerp(amount, 0.35) if Settings.reduced_motion else amount


## Switches to sprites, or back to shapes when `frames` is null.
func use_frames(frames: SpriteFrames) -> void:
	if sprite:
		sprite.queue_free()
		sprite = null
	if frames:
		sprite = AnimatedSprite2D.new()
		sprite.sprite_frames = frames
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var pale := ShaderMaterial.new()
		pale.shader = PALE
		sprite.material = pale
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


## Thins from the feet up, so the kiwi stays on the ground. The hitbox never changes.
func _show_lightness() -> void:
	sprite.scale = Vector2.ONE.lerp(EMPTY_SCALE, _lightness)
	sprite.material.set_shader_parameter("paleness", EMPTY_PALENESS * _lightness)


func _on_landed(speed: float) -> void:
	var weight := clampf(speed / 400.0, 0.0, 1.0)
	_squeeze(Vector2(1.0 + 0.4 * weight, 1.0 - 0.35 * weight))


func _on_respawned() -> void:
	_squash = Vector2.ONE
	_lightness = kiwi.lightness()
	rotation = 0.0
	# The marks over the head depend on abilities a save may have restored.
	queue_redraw()
	show()


func _draw() -> void:
	if kiwi.has(Kiwi.Ability.KICK):
		_draw_weight()
	if sprite:
		return
	draw_set_transform(Vector2(0, -Kiwi.HALF_HEIGHT))
	var swing := sin(_time * 22.0) * 3.0 if kiwi.state == Kiwi.State.RUN else 0.0
	draw_line(Vector2(-1, 3), Vector2(-1 + swing, 7), BEAK, 1.5)
	draw_line(Vector2(2, 3), Vector2(2 - swing, 7), BEAK, 1.5)
	# The kiwi thins and pales as it gives weight away.
	var body := BODY.lerp(Color("e9dcc3"), 0.6 * kiwi.lightness())
	draw_circle(Vector2(-1, 0), lerpf(6.0, 4.0, kiwi.lightness()), body)
	draw_circle(Vector2(4, -4), 3.5, body)
	draw_line(Vector2(7, -4), Vector2(13, -2), BEAK, 1.5)
	draw_circle(Vector2(5, -5), 1.0, EYE)
	match kiwi.state:
		Kiwi.State.BRAKE:
			# The wing droops as the brake runs out.
			var strength := kiwi.brake_left / kiwi.brake_time
			var flap := sin(_time * 40.0) * 2.0
			draw_line(Vector2(-2, -1), Vector2(-9, lerpf(3.0, -8.0, strength) + flap), WING, 3.0)
		Kiwi.State.KICK:
			draw_line(Vector2(0, 4), Vector2(-1, 13), BEAK, 2.5)
			draw_line(Vector2(-2, -1), Vector2(-9, 4), WING, 2.0)
		_:
			draw_line(Vector2(-2, -1), Vector2(-5, 1), WING, 2.0)


## Three marks over the head: filled for carried, hollow for given away.
func _draw_weight() -> void:
	for i in Kiwi.MAX_WEIGHT:
		var at := Vector2((i - 1) * 6.0, -24.0)
		if i < kiwi.weight:
			draw_circle(at, 2.0, Marrow.COLOUR)
		else:
			draw_arc(at, 2.0, 0.0, TAU, 8, Color(Marrow.COLOUR, 0.5), 1.0)
