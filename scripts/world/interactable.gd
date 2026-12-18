class_name TVInteractable
extends Node2D
## Something the player can use with the Interact button: sleep, ship, shop, portal.

var kind: String = ""
var label: String = ""
var zone: String = ""
var radius: float = 26.0
var payload: String = ""


func _ready() -> void:
	add_to_group("interactable")


func get_interact_label() -> String:
	return label


func can_interact() -> bool:
	return true
