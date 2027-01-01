extends Node2D
## Visuals only. Instance immediately after Terrain at the World origin.
## All positions are in the game's original 720 x 405 pixel coordinates.

var elapsed := 0.0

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
    $Birds.position = top + Vector2(770 - dx * 0.37 + 22 * sin(elapsed * 0.21), 55 + dy * 0.26 + 3 * sin(elapsed)).round()
    # Two short gusts in a long cycle. No input, forces or physics nodes.
    var phase := fposmod(elapsed + 0.4, 13.0)
    var second := phase >= 7.6
    var u := (phase - (7.6 if second else 0.0)) / 2.8
    $Breeze.visible = u < 1.0
    if $Breeze.visible:
        $Breeze.position = top + Vector2(lerpf(-195, 735, u), (63 if second else 118) - 25 * u + 6 * sin(7 * u)).round()
        $Breeze.modulate.a = 0.87 * smoothstep(0, 0.22, u) * (1.0 - smoothstep(0.75, 1, u))
