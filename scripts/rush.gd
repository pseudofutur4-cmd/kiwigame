class_name Rush
extends Node2D
## Thin streaks of air that the kiwi passes in a long fall. They hang still in
## the world, so the fall itself gives them their speed. Looks only.

const CELL := Vector2(90, 150)

@export var kiwi: Kiwi
@export var camera: Camera2D
## Seconds of falling before the air shows at full strength.
@export var build_up := 1.4

var strength := 0.0


func _process(delta: float) -> void:
	var falling := not kiwi.is_on_floor() and kiwi.velocity.y > 200.0 and not Settings.reduced_motion
	var was := strength
	strength = move_toward(strength, 1.0 if falling else 0.0, delta / (build_up if falling else 0.25))
	if strength > 0.0 or was > 0.0:
		queue_redraw()


func _draw() -> void:
	if strength <= 0.0:
		return
	var half := get_viewport_rect().size / camera.zoom / 2.0 + CELL
	var centre := camera.get_screen_center_position()
	var from := ((centre - half) / CELL).floor()
	var to := ((centre + half) / CELL).ceil()
	var length := kiwi.velocity.y * 0.12
	for row in range(int(from.y), int(to.y)):
		for column in range(int(from.x), int(to.x)):
			var luck := hash(Vector2i(column, row))
			if luck % 3 == 0:
				continue
			var at := Vector2(column, row) * CELL + Vector2(luck % 89, (luck >> 8) % 149)
			var faint := 0.05 + 0.13 * ((luck >> 16) % 100) / 100.0
			draw_line(at, at - Vector2(0, length), Color(1, 1, 1, faint * strength), 1.0)
