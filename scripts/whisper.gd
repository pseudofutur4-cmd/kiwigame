class_name Whisper
extends Label
## Short text that fades in while the kiwi is near. {jump} and the like become
## the player's own keys.

@export var reach := 150.0
## Hidden until this ability is unlocked. -1 means always available.
@export var needs_ability := -1
## Seconds the kiwi must stay near first. Players who already know move on
## without ever seeing it.
@export var delay := 0.0

var _kiwi: Kiwi
var _words := ""
var _revision := -1
var _near_for := 0.0


func _ready() -> void:
	modulate.a = 0.0
	_words = text
	_kiwi = get_tree().get_first_node_in_group("kiwi")


func _process(delta: float) -> void:
	var near := (_kiwi.global_position.distance_to(global_position + size / 2.0) < reach
			and (needs_ability < 0 or _kiwi.has(needs_ability as Kiwi.Ability)))
	_near_for = _near_for + delta if near else 0.0
	modulate.a = move_toward(modulate.a, 1.0 if near and _near_for >= delay else 0.0, delta * 3.0)
	if _revision != Controls.revision:
		_revision = Controls.revision
		text = Controls.fill(_words)


## The label itself is transparent, and only takes up room.
func _draw() -> void:
	Quill.write(self, text, Rect2(Vector2.ZERO, size))
