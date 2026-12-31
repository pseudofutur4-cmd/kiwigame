@tool
class_name Fire
extends Area2D
## Base for gold dangers. They hurt on contact, but a dash passes through.

const GOLD := Color("ffc23d")

var burning := true


func _ready() -> void:
	reset()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not burning:
		return
	for body in get_overlapping_bodies():
		if body is Kiwi and not body.is_untouchable():
			body.hurt.emit()


## Returns to its starting state. Called on every retry.
func reset() -> void:
	pass
