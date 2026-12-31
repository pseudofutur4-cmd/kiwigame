class_name Whisper
extends Label
## Short text that fades in while the kiwi is near.

@export var reach := 150.0
## Hidden until this ability is unlocked. -1 means always available.
@export var needs_ability := -1

var _kiwi: Kiwi


func _ready() -> void:
	modulate.a = 0.0
	_kiwi = get_tree().get_first_node_in_group("kiwi")


func _process(delta: float) -> void:
	var near := (_kiwi.global_position.distance_to(global_position + size / 2.0) < reach
			and (needs_ability < 0 or _kiwi.has(needs_ability as Kiwi.Ability)))
	modulate.a = move_toward(modulate.a, 1.0 if near else 0.0, delta * 3.0)
