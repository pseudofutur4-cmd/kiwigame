extends Node2D
## Visuals only. Instance immediately after Terrain at the World origin.
## All positions are in the game's original 720 x 405 pixel coordinates.

var elapsed := 0.0

const FORMATION := [Vector2(-55, 9), Vector2(-32, -12), Vector2(0, 0), Vector2(27, 16), Vector2(49, -5)]
const ROWS := [2, 1, 0, 1, 2]
const BEATS := [0.42, 0.51, 0.56, 0.47, 0.44]
var flock: Array[Sprite2D] = []

func _ready() -> void:
    var lead: Sprite2D = $Birds
    lead.hframes = 8
    lead.vframes = 3
    lead.centered = true
    flock.append(lead)
    for i in range(1, FORMATION.size()):
        var bird := Sprite2D.new()
        bird.texture = lead.texture
        bird.z_index = lead.z_index
        bird.hframes = 8
        bird.vframes = 3
        add_child(bird)
        flock.append(bird)
    _process(0.0)

func _fly(top: Vector2, dx: float, dy: float) -> void:
    # Wrap the flock together, outside the visible margins of the camera.
    var x := fposmod(55.0 * elapsed - dx * 0.20 + 55.0, 930.0) - 105.0
    var y := 65.0 + 0.21 * dy + 10.0 * sin(elapsed * 0.44)
    for i in flock.size():
        var t := elapsed + 0.31 * i
        var cycle := fposmod(t / BEATS[i], 4.5)
        var wing := int(fposmod(cycle, 1.0) * 8.0) if cycle < 3.0 else 1
        var drift := Vector2(5 * sin(t * 0.87 + i), 5 * sin(t * 1.3 + i))
        if cycle < 3.0:
            drift.y += 1.1 * cos(TAU * cycle)
        flock[i].frame = ROWS[i] * 8 + wing
        flock[i].position = top + (Vector2(x, y) + FORMATION[i] + drift).round()


func _process(delta: float) -> void:
    var camera := get_viewport().get_camera_2d()
    var center := camera.get_screen_center_position() if camera else Vector2.ZERO
    visible = center.y < 380.0
    if not visible:
        return
    elapsed += delta
    modulate.a = 1.0 - smoothstep(80.0, 380.0, center.y)
    $Clifftop.modulate.a = 1.0 - smoothstep(30.0, 185.0, center.y)
    $Meadow.modulate.a = $Clifftop.modulate.a
    var top := (center - Vector2(360, 202)).round()
    var dx := clampf(center.x + 880.0, 0.0, 1260.0)
    var dy := clampf(-47.0 - center.y, -120.0, 100.0)
    $Dawn.position = top + Vector2(-dx * 0.04, -28 + dy * 0.15).round()
    $Clouds.position = top + Vector2(-32 - dx * 0.215 + 31 * sin(elapsed * 0.105), -4 + dy * 0.18).round()
    $Ranges.position = top + Vector2(-dx * 0.28, -1 + dy * 0.23).round()
    $Valley.position = top + Vector2(-dx * 0.49, dy * 0.31).round()
    _fly(top, dx, dy)
    # Two short gusts in a long cycle. No input, forces or physics nodes.
    var phase := fposmod(elapsed + 0.4, 13.0)
    var second := phase >= 7.6
    var u := (phase - (7.6 if second else 0.0)) / 2.8
    $Breeze.visible = u < 1.0
    if $Breeze.visible:
        $Breeze.position = top + Vector2(lerpf(-195, 735, u), (63 if second else 118) - 25 * u + 6 * sin(7 * u)).round()
        $Breeze.modulate.a = 0.87 * smoothstep(0, 0.22, u) * (1.0 - smoothstep(0.75, 1, u))
