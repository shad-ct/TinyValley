class_name TVInteractable
extends Node2D
## Something the player can use with the Interact button: sleep, ship, shop, portal, door, nook, prop, forage.

var kind: String = ""
var label: String = ""
var zone: String = ""
var radius: float = 26.0
var payload: String = ""
var spawn_marker: String = ""
var prop_id: String = ""
var nook_id: int = 0
var enabled: bool = true


func _ready() -> void:
	add_to_group("interactable")


func get_interact_label() -> String:
	return label


func can_interact() -> bool:
	return enabled and visible
