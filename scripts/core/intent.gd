class_name TVIntent
extends RefCounted
## Internal intent object (02 section 5). The validator is the only thing that creates these for the Body.

const FARM_TASKS: Array = ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS"]

var action: String = "NONE"
var target: String = ""
var reply: String = ""
var mood_delta: int = 0
var emote: String = "none"
var source: String = "template"
## True when the player text clearly asked for something (including "stop").
var matched: bool = false
## Template family used for the reply (accept_X, refuse_mood, nothing_to_water, ...).
var family: String = ""


static func make(p_action: String, p_source: String, p_target: String = "") -> TVIntent:
	var it: TVIntent = TVIntent.new()
	it.action = p_action
	it.source = p_source
	it.target = p_target
	it.matched = p_action != "NONE" or p_target == "cancel"
	return it


func is_task() -> bool:
	return action != "NONE" and action != "WANDER"


func is_farm_task() -> bool:
	return FARM_TASKS.has(action)


func copy() -> TVIntent:
	var it: TVIntent = TVIntent.new()
	it.action = action
	it.target = target
	it.reply = reply
	it.mood_delta = mood_delta
	it.emote = emote
	it.source = source
	it.matched = matched
	it.family = family
	return it


func _to_string() -> String:
	return "Intent(%s, target=%s, src=%s, reply=%s)" % [action, target, source, reply]
