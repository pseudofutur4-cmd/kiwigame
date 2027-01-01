@tool
class_name Fire
extends Area2D
## Base for gold dangers. They hurt on contact, but kicked weight puts them out.

const GOLD := Color("ffc23d")

var burning := true


func _ready() -> void:
	reset()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var bodies := get_overlapping_bodies()
	_smother(bodies.any(func(body: Node2D) -> bool: return body is Marrow))
	if not burning:
		return
	for body in bodies:
		if body is Kiwi and not body.is_untouchable():
			body.hurt.emit()


## Called every frame with whether a piece of weight is touching the fire.
func _smother(touched: bool) -> void:
	if touched and burning:
		burning = false
		hide()


## Returns to its starting state. Called on every retry.
func reset() -> void:
	pass
